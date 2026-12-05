"""Helper for tests/run-tests.sh: parses kickstart files with pykickstart.

Subcommands:
  version FILE          Print the ksvalidator version (for example RHEL10)
                        taken from the file's "# Version : RHELn" header,
                        checked against the release in the "url" line and in
                        every "repo" line.
  extract VER FILE DIR  Write each shell script section (%pre, %post and so
                        on) to DIR, one file per section, and print
                        "<shell> <path>" for each; <shell> is "bash", "sh" or
                        "skip" (another interpreter).
  lint VER FILE         Run the policy and regression checks; print one line
                        per failure and exit 1 if there are any.

Run it with "python3 -I" so nothing is imported from the current directory.
"""

import os
import re
import sys
import warnings

from pykickstart.constants import (KS_SCRIPT_ONERROR, KS_SCRIPT_POST,
                                   KS_SCRIPT_PRE, KS_SCRIPT_PREINSTALL,
                                   KS_SCRIPT_TRACEBACK)
from pykickstart.parser import KickstartParser
from pykickstart.version import makeVersion

# Map pykickstart script types to the names used in extracted file names
SCRIPT_NAMES = {
    KS_SCRIPT_PRE: "pre",
    KS_SCRIPT_POST: "post",
    KS_SCRIPT_TRACEBACK: "traceback",
    KS_SCRIPT_PREINSTALL: "pre-install",
    KS_SCRIPT_ONERROR: "onerror",
}

# Commands that set a password outside the user and rootpw commands; they would escape the "chage -d 0" policy
PASSWORD_SETTERS = (
    (r"\bchpasswd\b", "chpasswd"),
    (r"\bpasswd\b[^\n]*--stdin\b", "passwd --stdin"),
    (r"\busermod\b[^\n]*\s(-p|--password)\b", "usermod -p"),
    (r"\buseradd\b[^\n]*\s(-p|--password)\b", "useradd -p"),
)


def read_lines(path):
    """Return the file's lines without line endings (CRLF or LF)."""
    with open(path, encoding="utf-8") as handle:
        return handle.read().splitlines()


def parse(version, path):
    """Parse the kickstart and return its handler.

    Parse errors aren't fatal here, so the checks still run on a file that
    ksvalidator rejects; run-tests.sh reports the ksvalidator failure itself,
    so pykickstart's own warnings are silenced here.
    """
    # Create a parser that collects errors instead of stopping at the first
    parser = KickstartParser(makeVersion(version), errorsAreFatal=False)
    # Silence warnings; read and parse the file
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")
        parser.readKickstart(path)
    return parser.handler


def source_urls(lines):
    """Return (where, url) for each URL in the file's url and repo lines.

    Read from the raw text, because the ksvalidator version isn't known yet.
    """
    # Control variable
    sources = []
    # Iterate over the lines; collect the URLs from url and repo lines
    for line in lines:
        match = re.match(r"^\s*(url|repo)\b(.*)$", line)
        # Determine if the line is not a url or repo line
        if not match:
            # Line is something else; skip it
            continue
        # Name the source: "url", or "repo <name>"
        where = match.group(1)
        name = re.search(r"--name[= ]\"?([^\"\s]+)\"?", match.group(2))
        # Determine if the line is a repo line with a name
        if where == "repo" and name:
            # Repo has a name; add it
            where = "repo " + name.group(1)
        # Iterate over the URL options on the line; keep each URL
        for option in re.finditer(r"--(?:url|baseurl|mirrorlist|metalink)[= ]\"?([^\"\s]+)\"?",
                                  match.group(2)):
            sources.append((where, option.group(1)))
    return sources


def release_of(url):
    """Return the major release in a URL path (for example "10"), or None."""
    # Find the first path segment that is a release number, such as /10/ or /9.5/
    match = re.search(r"/(\d{1,2})(?:\.\d+)?(?=/|$)", url)
    return match.group(1) if match else None


def cmd_version(path):
    """Print the ksvalidator version for the file, or fail."""
    # Control variables
    header = None
    problems = []
    lines = read_lines(path)
    # Iterate over the lines; take the first "# Version : RHELn" header
    for line in lines:
        match = re.match(r"^#\s*Version\s*[:=]\s*(RHEL\d+)\s*$", line)
        # Determine if the line is the header
        if match:
            # Line is the header; keep its version and stop looking
            header = match.group(1)
            break
    # Determine if no header was found
    if header is None:
        # No header found; report it and fail
        print("no '# Version : RHELn' header line", file=sys.stderr)
        return 1
    sources = source_urls(lines)
    # Determine if there's no url source to take the release from (cdrom, harddrive and so on)
    if not [s for s in sources if s[0] == "url"]:
        # No url source; record it
        problems.append("can't derive the release: no url line with --url, --mirrorlist or "
                        "--metalink (cdrom and other install sources aren't supported)")
    # Iterate over the sources; cross-check each one's release against the header
    for where, url in sources:
        release = release_of(url)
        # Determine if the URL follows the installer's release
        if "$releasever" in url:
            # URL follows the installer; nothing to check
            continue
        # Determine if no release is in the URL
        if release is None:
            # No release; record it
            problems.append("can't derive the release from %s '%s'" % (where, url))
        # ElseIf determine if the release differs from the header
        elif release != header[4:]:
            # Releases differ; record it
            problems.append("header says %s but %s is release %s" % (header, where, release))
    # Determine if anything is wrong
    if problems:
        # Something is wrong; report it and fail
        print("; ".join(problems), file=sys.stderr)
        return 1
    # Header is valid; print it
    print(header)
    # Return
    return 0


def shell_of(interp):
    """Return the shellcheck dialect for an interpreter, or "skip"."""
    # Take the interpreter's name; no interpreter means /bin/sh
    name = os.path.basename(interp or "/bin/sh")
    # Determine if the interpreter is bash
    if name == "bash":
        # Interpreter is bash; return bash
        return "bash"
    # Determine if the interpreter is sh
    if name == "sh":
        # Interpreter is sh; return sh
        return "sh"
    # Interpreter is something else; return skip
    return "skip"


def cmd_extract(version, path, outdir):
    """Write each script section to outdir and print its shell and path."""
    handler = parse(version, path)
    base = os.path.basename(path)
    # Iterate over the script sections; write each to its own file with LF endings
    for number, script in enumerate(handler.scripts, start=1):
        shell = shell_of(script.interp)
        out = os.path.join(outdir, "%s-%d-%s.sh"
                           % (base, number, SCRIPT_NAMES.get(script.type, "script")))
        with open(out, "w", encoding="utf-8", newline="\n") as handle:
            handle.write("#!%s\n" % (script.interp or "/bin/sh"))
            handle.write(script.script.replace("\r\n", "\n"))
        print("%s %s" % (shell, out))
    return 0


def script_text(script):
    """Return a script section's text with LF line endings."""
    return script.script.replace("\r\n", "\n")


def commands(text):
    """Return (depth, line) for each command line of a shell script.

    A heuristic, not a shell parser: blank lines, comments and here-document
    bodies are dropped, and depth counts the if, for, while, until, case and
    { blocks the line is inside, so depth 0 is the top level.
    """
    # Control variables
    result = []
    depth = 0
    heredoc = None
    # Iterate over the lines; record each command line with its depth
    for raw in text.split("\n"):
        line = raw.strip()
        # Determine if the line is inside a here-document
        if heredoc is not None:
            # Line is here-document text; determine if it is the delimiter
            if line == heredoc:
                # Line is the delimiter; end the here-document
                heredoc = None
            # Skip the line
            continue
        # Determine if the line is blank or a comment
        if not line or line.startswith("#"):
            # Line is not a command; skip it
            continue
        result.append((depth, line))
        # Determine if the line starts a here-document
        match = re.search(r"(?<!<)<<(?!<)-?\s*['\"]?(\w+)['\"]?", line)
        if match:
            # Line starts a here-document; skip lines until its delimiter
            heredoc = match.group(1)
        # Count the blocks the line opens and closes
        opens = len(re.findall(r"(?:^|[;&|(]\s*)(?:if|while|until|for|case)\b", line))
        closes = len(re.findall(r"(?:^|[;&|]\s*)(?:fi|done|esac)\b", line))
        opens += 1 if line.endswith("{") else 0
        closes += 1 if line.startswith("}") else 0
        depth = max(0, depth + opens - closes)
    return result


def chage_problems(handler, name):
    """Return the problems with how the kickstart expires an account's password.

    The expiry counts only from a top-level "chage -d 0 <name>" line in a
    chroot %post run by bash or sh, with --erroronfail, and either "set -e"
    before it or no command after it, so a failed chage fails the install.
    """
    # Compile patterns for the chage line and for "set -e"
    chage = re.compile(r"^chage\s+(-d\s*0|--lastday[= ]0)\s+%s$" % re.escape(name))
    errexit = re.compile(r"^set\s+(-[a-zA-Z]*e[a-zA-Z]*\b|-o\s+errexit\b)")
    # Control variable; stays None until a chage line is found
    problems = None
    # Iterate over the scripts; check the chroot %post scripts run by bash or sh
    for script in handler.scripts:
        # Determine if the script is something else
        if script.type != KS_SCRIPT_POST or not script.inChroot or shell_of(script.interp) == "skip":
            # Script is something else; skip it
            continue
        lines = commands(script_text(script))
        # Iterate over the top-level command lines; find the chage
        for index, (depth, line) in enumerate(lines):
            # Determine if the line is not a top-level chage for this account
            if depth != 0 or not chage.match(line):
                # Line is something else; skip it
                continue
            # Found the chage; check that its failure would fail the install
            found = []
            # Determine if the script lacks --erroronfail
            if not script.errorOnFail:
                # No --erroronfail; record it
                found.append("the %%post with 'chage -d 0 %s' has no --erroronfail" % name)
            # Find whether the chage is the last command and whether "set -e" comes before it
            last = index == len(lines) - 1
            set_e = any(d == 0 and errexit.match(l) for d, l in lines[:index])
            # Determine if a later command could hide a failed chage
            if not last and not set_e:
                # A later command can hide a failed chage; record it
                found.append("'chage -d 0 %s' isn't the last command and no 'set -e' comes before it"
                             % name)
            # Determine if this chage is good
            if not found:
                # Chage is good; no problems
                return []
            # Chage has problems; keep the first ones found and look for a better chage
            problems = problems or found
    # Determine if no chage was found at all
    if problems is None:
        # No chage found; report it
        return ["account '%s' has a password but no chroot bash or sh %%post has a top-level "
                "'chage -d 0 %s'" % (name, name)]
    # Return
    return problems


def cmd_lint(version, path):
    """Run the policy and regression checks; return 1 on any failure."""
    # Control variable
    failures = []
    handler = parse(version, path)
    lines = read_lines(path)
    post = "\n".join(script_text(s) for s in handler.scripts
                     if s.type == KS_SCRIPT_POST and s.inChroot)
    # Join the command lines of all scripts, without comments or here-document text
    all_commands = "\n".join(line for s in handler.scripts for _, line in commands(script_text(s)))

    # Policy (DECISIONS.md D2, D3): every account with a password expires it; list those accounts
    accounts = []
    # Determine if root has a password and is not locked
    if handler.rootpw.password and not handler.rootpw.lock:
        accounts.append("root")
    # Iterate over the users; add each one with a password that is not locked
    for user in handler.user.userList:
        if user.password and not user.lock:
            accounts.append(user.name)
    # Iterate over the accounts; fail any whose expiry is missing or could fail unnoticed
    for name in accounts:
        for problem in chage_problems(handler, name):
            failures.append("policy: " + problem)
    # Iterate over the password-setting commands; fail any found in a script
    for pattern, command in PASSWORD_SETTERS:
        # Determine if a script uses the command
        if re.search(pattern, all_commands):
            failures.append("policy: a script sets a password with '%s'; use the user or rootpw "
                            "command and 'chage -d 0' instead" % command)

    # Install sources use HTTPS; collect every url and repo source
    urls = [("url", handler.url.url), ("url", handler.url.mirrorlist),
            ("url", handler.url.metalink)]
    for repo in handler.repo.repoList:
        for value in (repo.baseurl, repo.mirrorlist, repo.metalink):
            urls.append(("repo " + repo.name, value))
    # Iterate over the sources; fail any URL that is not HTTPS
    for where, value in urls:
        if value and "://" in value and not value.startswith("https://"):
            failures.append("https: %s uses '%s'" % (where, value))

    # The AppStream repo points at AppStream, not BaseOS; iterate over the repos to check it
    for repo in handler.repo.repoList:
        if repo.name.lower() == "appstream":
            source = repo.baseurl or repo.mirrorlist or repo.metalink or ""
            if "appstream" not in source.lower():
                failures.append("appstream: repo AppStream points at '%s'" % source)

    # Firewall commands: firewall-offline-cmd has no --permanent, and firewalld isn't running in %post
    if re.search(r"firewall-offline-cmd\b[^\n]*--permanent", all_commands):
        failures.append("firewall: 'firewall-offline-cmd --permanent' (no such option)")
    if re.search(r"^\s*firewall-cmd\b", post, re.MULTILINE):
        failures.append("firewall: 'firewall-cmd' in %post (firewalld isn't running; use firewall-offline-cmd)")

    # Single-instance commands that silently replace each other; find duplicate services lines
    services = [n for n, l in enumerate(lines, 1) if re.match(r"^\s*services\b", l)]
    if len(services) > 1:
        failures.append("duplicate: %d 'services' lines (lines %s); only the last is used"
                        % (len(services), ", ".join(map(str, services))))
    # Find duplicate network lines; lines with --device configure separate devices
    networks = [n for n, l in enumerate(lines, 1)
                if re.match(r"^\s*network\b", l) and "--device" not in l]
    if len(networks) > 1:
        failures.append("duplicate: %d 'network' lines without --device (lines %s)"
                        % (len(networks), ", ".join(map(str, networks))))

    # Print each failure, one per line
    for failure in failures:
        print(failure)
    # Return 1 if anything failed
    return 1 if failures else 0


def main(argv):
    """Dispatch the subcommand."""
    # Determine which subcommand was given; run it
    if len(argv) == 3 and argv[1] == "version":
        return cmd_version(argv[2])
    if len(argv) == 5 and argv[1] == "extract":
        return cmd_extract(argv[2], argv[3], argv[4])
    if len(argv) == 4 and argv[1] == "lint":
        return cmd_lint(argv[2], argv[3])
    # No valid subcommand; print the usage and return 2
    print(__doc__, file=sys.stderr)
    return 2


# Run the subcommand when called as a script
if __name__ == "__main__":
    sys.exit(main(sys.argv))
