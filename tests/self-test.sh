#!/bin/sh
# Self-test for tests/run-tests.sh: checks that the suite catches what it
# claims to catch.
#
# No broken kickstart is kept in the repo, because the web server would
# publish it and run-tests.sh would test it. Instead, each case copies one of
# the real kickstarts into a temporary folder, breaks it with a text
# substitution, runs run-tests.sh on that folder, and checks both the exit
# code and the expected FAIL message. A substitution that doesn't apply (for
# example because the kickstart changed) stops the self-test with exit 2, so
# a case can't pass by testing an unbroken file.
#
# Cases, by family:
#   baseline  a green run of the real kickstarts
#   x01-x07   a missing tool (exit 2), an empty folder, and a lint or
#             extract step that fails, and a self-test that
#             ends early, fails or passes
#   m01-m22   one broken copy per main check: the header and release,
#             ksvalidator, ShellCheck, the password expiry, HTTPS, the
#             AppStream repo, firewall commands and duplicate lines
#   v01-v02   a repo line for another release
#   c01       CRLF line endings
#   u01       an inst.ks= that differs from the header URL
#   h01-h10   holes found in Contesta's first audit
#   t01-t35   holes found in later audits (password expiry and shell)
#   n01-n03   a lab file, which doesn't belong in this library
#   a14       automatic updates that reboot
#   f01-f05   the guests' firmware: reqpart, no fixed /boot/efi or biosboot
#   p01-p19   copies that must pass
#   e01-e05   a %post that stops at the first failed command
#   ssh01-ssh10  SSH by key only, and the guests' opt-in to passwords
#   d01-d03   discovery: an upper-case extension, a symbolic link, a subfolder
# Expected messages start with "FAIL: " or name a failure only the checks
# print, so an "ok:" line can't satisfy them.
#
# Requirements: the same as run-tests.sh. Run from the repo root, inside the
# WSL distro AlmaLinux-10 or any EL host:
#   sh tests/self-test.sh
# run-tests.sh runs this self-test too when it's called with no folder.
# It exits 0 if every case passes, 1 if any case fails, and 2 if a case
# couldn't be built.

# main function; holds the whole script, so the shell reads all of it before it runs any, and a change to the file during a run can't cut the run short. Its body isn't indented, because some of its strings span lines
main() {
# Treat unset variables as errors
set -u

# Set paths
TESTS_DIR=$(cd "$(dirname "$0")" && pwd) || exit 2
REPO_DIR=$(dirname "$TESTS_DIR")
RUN_TESTS="$TESTS_DIR/run-tests.sh"
G9="$REPO_DIR/guest.onezeroone.dev-ks.cfg"
G10="$REPO_DIR/ozo-almalinux-10-guest-ks.cfg"

# Create a work directory, removed on exit
WORK_DIR=$(mktemp -d) || exit 2
trap 'rm -rf "$WORK_DIR"' EXIT

# Control variables; count the cases
PASSED=0
FAILED=0
CASE_DIR=""
CASE_FILE=""

# new_case function; start a case with a copy of a kickstart (usage: new_case <name> <source> [<file name>])
new_case() {
    CASE_DIR="$WORK_DIR/$1"
    mkdir -p "$CASE_DIR"
    CASE_FILE="$CASE_DIR/${3:-$(basename "$2")}"
    # Copy the kickstart with LF line endings, so substitutions match
    tr -d '\r' < "$2" > "$CASE_FILE"
}

# sub function; replace the first match of <old> with <new> in a file, or stop the self-test; \n in <old> and <new> is a newline (usage: sub <old> <new> [<file>])
sub() {
    # Determine if the substitution fails
    if ! python3 -I -c '
import sys
path, old, new = sys.argv[1], sys.argv[2].replace("\\n", "\n"), sys.argv[3].replace("\\n", "\n")
with open(path, encoding="utf-8") as handle:
    text = handle.read()
if old not in text:
    sys.exit(1)
with open(path, "w", encoding="utf-8", newline="\n") as handle:
    handle.write(text.replace(old, new, 1))
' "${3:-$CASE_FILE}" "$1" "$2"; then
        # Substitution didn't apply; stop, because the case would test an unbroken file
        echo "ERROR: case '$(basename "$CASE_DIR")': '$1' not found in ${3:-$CASE_FILE}" >&2
        exit 2
    fi
}

# suball function; replace every match of <old> with <new> in the case file, or stop the self-test (usage: suball <old> <new>)
suball() {
    # Determine if the substitution fails
    if ! python3 -I -c '
import sys
path, old, new = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path, encoding="utf-8") as handle:
    text = handle.read()
if old not in text:
    sys.exit(1)
with open(path, "w", encoding="utf-8", newline="\n") as handle:
    handle.write(text.replace(old, new))
' "$CASE_FILE" "$1" "$2"; then
        # Substitution didn't apply; stop, because the case would test an unbroken file
        echo "ERROR: case '$(basename "$CASE_DIR")': '$1' not found in $CASE_FILE" >&2
        exit 2
    fi
}

# wrapped function; run the suite with python3 wrapped so one kscheck.py subcommand fails silently, and check the message (usage: wrapped <name> <subcommand> <message>)
wrapped() {
    CASE_DIR="$WORK_DIR/$1"
    mkdir -p "$CASE_DIR/bin" "$CASE_DIR/ks"
    copy="$CASE_DIR/ks/ozo-almalinux-10-guest-ks.cfg"
    tr -d '\r' < "$G10" > "$copy"
    # Write a python3 that exits 1 with no output for the given subcommand and runs the real one otherwise; the $ is the wrapper's text
    # shellcheck disable=SC2016
    printf '#!/bin/sh\nif [ "$3" = "%s" ]; then exit 1; fi\nexec "%s" "$@"\n' "$2" "$(command -v python3)" > "$CASE_DIR/bin/python3"
    chmod +x "$CASE_DIR/bin/python3"
    PATH="$CASE_DIR/bin:$PATH" sh "$RUN_TESTS" "$CASE_DIR/ks" > "$WORK_DIR/$1.log" 2>&1
    got=$?
    # Determine if the suite exited 1 with the message
    if [ "$got" -eq 1 ] && grep -F -q -e "$3" "$WORK_DIR/$1.log"; then
        # Suite caught it; count the case as passed
        PASSED=$((PASSED + 1))
        echo "  ok: $1"
    else
        # Suite missed it; show its output and count the case as failed
        FAILED=$((FAILED + 1))
        echo "  FAIL: $1: exit $got, expected 1 with '$3'"
        sed 's/^/    | /' "$WORK_DIR/$1.log"
    fi
}

# stubbed function; run the whole suite on a small copy of the repo whose self-test.sh is one command, and check the exit code and message (usage: stubbed <name> <command> <exit code> <message>)
stubbed() {
    CASE_DIR="$WORK_DIR/$1"
    mkdir -p "$CASE_DIR/tests"
    cp "$RUN_TESTS" "$TESTS_DIR/kscheck.py" "$CASE_DIR/tests/"
    copy="$CASE_DIR/$(basename "$G10")"
    tr -d '\r' < "$G10" > "$copy"
    printf '%s\n' "$2" > "$CASE_DIR/tests/self-test.sh"
    sh "$CASE_DIR/tests/run-tests.sh" > "$WORK_DIR/$1.log" 2>&1
    got=$?
    # Determine if the suite gave the expected exit code and message
    if [ "$got" -eq "$3" ] && grep -F -q -e "$4" "$WORK_DIR/$1.log"; then
        # Suite caught it; count the case as passed
        PASSED=$((PASSED + 1))
        echo "  ok: $1"
    else
        # Suite missed it; show its output and count the case as failed
        FAILED=$((FAILED + 1))
        echo "  FAIL: $1: exit $got, expected $3 with \"$4\""
        sed 's/^/    | /' "$WORK_DIR/$1.log"
    fi
}

# expect function; run the suite on the case folder and check its exit code and messages (usage: expect <exit code> [<message>...])
expect() {
    want=$1
    shift
    name=$(basename "$CASE_DIR")
    sh "$RUN_TESTS" "$CASE_DIR" > "$WORK_DIR/$name.log" 2>&1
    got=$?
    problems=""
    # Determine if the exit code is wrong
    if [ "$got" -ne "$want" ]; then
        # Exit code is wrong; record it
        problems="exit $got, expected $want"
    fi
    # Iterate over the expected messages; record any that are missing
    for message in "$@"; do
        # Determine if the message is missing
        if ! grep -F -q -e "$message" "$WORK_DIR/$name.log"; then
            # Message is missing; record it
            problems="$problems; missing '$message'"
        fi
    done
    # Determine if the case passed
    if [ -z "$problems" ]; then
        # Case passed; count it
        PASSED=$((PASSED + 1))
        echo "  ok: $name"
    else
        # Case failed; show the suite's output and count it
        FAILED=$((FAILED + 1))
        echo "  FAIL: $name: ${problems#; }"
        sed 's/^/    | /' "$WORK_DIR/$name.log"
    fi
}

# Build ROOT: the AlmaLinux 10 guest with a root password instead of a user, for the cases that need them
new_case root "$G10"
sub "rootpw --lock" "rootpw --plaintext password"
sub 'user --groups=wheel --name=user --password=password --gecos="Standard User"
' ""
sub "chage -d 0 user" "chage -d 0 root"
ROOT="$CASE_FILE"

# Print the heading
echo "== self-test of tests/run-tests.sh"

# Baseline: the real kickstarts pass
CASE_DIR="$WORK_DIR/baseline"
mkdir -p "$CASE_DIR"
# Iterate over the real kickstarts; copy each with LF line endings
for source in "$G9" "$G10"; do
    copy="$CASE_DIR/$(basename "$source")"
    tr -d '\r' < "$source" > "$copy"
done
expect 0 "SUMMARY: all checks passed for 2 kickstart(s)."

# The suite trusts the self-test only if it exits 0 and says that every case passed
stubbed x05-self-test-ends-early "exit 0" 1 "FAIL tests/self-test.sh: it exited 0 without saying that all its cases passed"
stubbed x06-self-test-fails "echo 'SELF-TEST: all 5 case(s) passed.'; exit 1" 1 "FAIL tests/self-test.sh: the suite doesn't catch everything it should"
stubbed x07-self-test-passes "echo 'SELF-TEST: all 5 case(s) passed.'; exit 0" 0 "SUMMARY: all checks passed for 1"

# A missing tool: each required tool in turn is left off PATH
SH=$(command -v sh)
# Iterate over the required tools; leave each one out in turn
for missing in ksvalidator shellcheck python3; do
    name="x01-missing-$missing"
    CASE_DIR="$WORK_DIR/$name"
    mkdir -p "$CASE_DIR/bin"
    # Iterate over the other tools; link each into the case's bin folder
    for tool in dirname ksvalidator shellcheck python3; do
        # Determine if this is the tool left out
        if [ "$tool" != "$missing" ]; then
            ln -s "$(command -v "$tool")" "$CASE_DIR/bin/$tool"
        fi
    done
    # Run the suite with only that bin folder on PATH
    PATH="$CASE_DIR/bin" "$SH" "$RUN_TESTS" "$G10" > "$WORK_DIR/$name.log" 2>&1
    got=$?
    # Determine if the suite exited 2 and named the missing tool
    if [ "$got" -eq 2 ] && grep -F -q "ERROR: '$missing' not found" "$WORK_DIR/$name.log"; then
        # Suite caught the missing tool; count the case as passed
        PASSED=$((PASSED + 1))
        echo "  ok: $name"
    else
        # Suite missed the missing tool; show its output and count the case as failed
        FAILED=$((FAILED + 1))
        echo "  FAIL: $name: exit $got, expected 2 with \"ERROR: '$missing' not found\""
        sed 's/^/    | /' "$WORK_DIR/$name.log"
    fi
done

# An empty folder
CASE_DIR="$WORK_DIR/x02-empty"
mkdir -p "$CASE_DIR"
expect 1 "ERROR: no *.cfg files found"

# Version detection
new_case m09-header-wrong-release "$G10"
sub "# Version     : RHEL10" "# Version     : RHEL9"
expect 1 "header says RHEL9 but url is release 10"
new_case m10-no-header "$G10"
sub "# Version     : RHEL10\n" ""
expect 1 "version: no '# Version : RHELn' header line"
new_case h06-mirrorlist-wrong-header "$ROOT"
sub "# Version     : RHEL10" "# Version     : RHEL9"
sub 'url --url="https://repo.almalinux.org/almalinux/10/BaseOS/x86_64/os/"' 'url --mirrorlist="https://mirrors.almalinux.org/mirrorlist/10/baseos"'
expect 1 "header says RHEL9 but url is release 10"
new_case h07-appstream-wrong-release "$G10"
sub "almalinux/10/AppStream" "almalinux/9/AppStream"
expect 1 "version: header says RHEL10 but repo AppStream is release 9"
new_case h10-cdrom "$G10"
sub "# Version     : RHEL10" "# Version     : RHEL9"
sub 'url --url="https://repo.almalinux.org/almalinux/10/BaseOS/x86_64/os/"' "cdrom"
expect 1 "version: can't derive the release: no url line"
new_case v01-repo-no-release "$G10"
sub "almalinux/10/AppStream" "almalinux/AppStream"
expect 1 "version: can't derive the release from repo AppStream"

# ksvalidator
new_case m14-unknown-command "$G10"
sub "text\n" "text\nfoobarcommand\n"
expect 1 "FAIL: ksvalidator -e -v RHEL10"
new_case m15-deprecated-command "$G9"
sub "text\n" "text\ninstall\n"
expect 1 "FAIL: ksvalidator -e -v RHEL9"

# ShellCheck on the script sections
new_case m13-shellcheck-bash "$G10"
# The $ is kickstart text, not a shell expansion
# shellcheck disable=SC2016
sub "systemctl enable dnf-automatic.timer" 'systemctl enable dnf-automatic.timer\nrm -rf $TARGET/*'
expect 1 "FAIL: shellcheck -s bash"
new_case m21-shellcheck-sh "$G10"
# The $ is kickstart text, not a shell expansion
# shellcheck disable=SC2016
sub "%post --interpreter" '%pre\n[[ -n $x ]] && echo hi\n%end\n%post --interpreter'
expect 1 "FAIL: shellcheck -s sh"

# Policy: the password expiry is missing
POLICY_USER="policy: account 'user' has a password but no chroot bash or sh %post has a top-level 'chage -d 0 user'"
JOINED_USER="policy: 'chage -d 0 user' is nested in a block or joined with &&, ||, | or &"
new_case m01-no-chage "$G10"
sub "chage -d 0 user\n" ""
expect 1 "$POLICY_USER"
new_case m02-chage-commented "$G10"
sub "chage -d 0 user" "# chage -d 0 user"
expect 1 "$POLICY_USER"
new_case m03-chage-nochroot "$G10"
sub "chage -d 0 user\n\n%end" "%end\n%post --nochroot\nchage -d 0 user\n%end"
expect 1 "$POLICY_USER"
new_case m04-chage-in-pre "$G10"
sub "chage -d 0 user\n\n%end" "%end\n%pre\nchage -d 0 user\n%end"
expect 1 "$POLICY_USER"
new_case m05-chage-or-true "$G10"
sub "chage -d 0 user" "chage -d 0 user || true"
expect 1 "$JOINED_USER"
new_case m06-root-no-chage "$ROOT"
sub "chage -d 0 root\n" ""
expect 1 "policy: account 'root' has a password"
new_case m07-root-iscrypted-no-chage "$ROOT"
# The $ is kickstart text, not a shell expansion
# shellcheck disable=SC2016
sub "rootpw --plaintext password" 'rootpw --iscrypted $6$abc$def'
sub "chage -d 0 root\n" ""
expect 1 "policy: account 'root' has a password"
new_case m08-chage-wrong-user "$G10"
sub "chage -d 0 user" "chage -d 0 users"
expect 1 "$POLICY_USER"
new_case m19-new-user-no-chage "$G10"
sub '--gecos="Standard User"' '--gecos="Standard User"\nuser --name=bob --password=password'
expect 1 "policy: account 'bob' has a password"
new_case h01-chage-in-heredoc "$G10"
sub "chage -d 0 user\n" "cat > /dev/null <<'EOF'\nchage -d 0 user\nEOF\n"
expect 1 "$POLICY_USER"
new_case h02-chage-in-if-false "$G10"
sub "chage -d 0 user\n" "if false; then\n  chage -d 0 user\nfi\n"
expect 1 "$JOINED_USER"
new_case h08-chage-in-python-post "$G10"
sub "chage -d 0 user\n\n%end" "%end\n%post --interpreter=/usr/bin/python3\nchage -d 0 user\n%end"
expect 1 "$POLICY_USER"

# Policy: a failed expiry could go unnoticed
new_case h03-chage-masked-no-set-e "$G9"
sub "chage -d 0 user\n" "chage -d 0 user\nsystemctl daemon-reload\n"
expect 1 "policy: 'chage -d 0 user' isn't the last command and 'set -e' isn't in effect before it"
new_case h04-no-erroronfail "$G10"
sub " --erroronfail" ""
expect 1 "policy: the %post with 'chage -d 0 user' has no --erroronfail"
new_case h09-exit-after-chage "$G9"
sub "chage -d 0 user" "chage -d 0 user\nexit 0"
expect 1 "policy: 'chage -d 0 user' isn't the last command and 'set -e' isn't in effect before it"
new_case p01-root-set-e-then-command "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root\nsystemctl daemon-reload\n"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case p05-root-no-set-e-then-command "$ROOT"
sub "set -euo pipefail\n" ""
sub "chage -d 0 root\n" "chage -d 0 root\nsystemctl daemon-reload\n"
expect 1 "policy: 'chage -d 0 root' isn't the last command and 'set -e' isn't in effect before it"

# Policy: a password set outside the user and rootpw commands
new_case h05-chpasswd "$G10"
sub "user --groups=wheel --name=user --password=password" "user --groups=wheel --name=user"
sub "chage -d 0 user\n" "echo 'user:password' | chpasswd\n"
expect 1 "policy: a script sets a password with 'chpasswd'"
new_case t20-passwd-stdin "$G10"
sub "chage -d 0 user" "echo password | passwd --stdin bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'passwd --stdin'"
new_case t21-usermod-p "$G10"
sub "chage -d 0 user" "usermod -p 'x' bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'usermod -p'"
new_case t22-useradd-p "$G10"
sub "chage -d 0 user" "useradd -p 'x' bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'useradd -p'"

# HTTPS and the AppStream repo
new_case m11-http-repo "$G10"
sub "--baseurl=https://" "--baseurl=http://"
expect 1 "https: repo AppStream uses 'http://"
new_case m20-http-url "$G9"
sub 'url --url="https://' 'url --url="http://'
expect 1 "https: url uses 'http://"
new_case m12-appstream-baseos "$ROOT"
sub "10/AppStream/x86_64" "10/BaseOS/x86_64"
expect 1 "appstream: repo AppStream points at"

# Firewall commands
new_case m17-firewall-cmd "$G10"
sub "chage -d 0 user" "firewall-cmd --add-service=http\nchage -d 0 user"
expect 1 "firewall: 'firewall-cmd' in %post"
new_case m18-offline-permanent "$G10"
sub "chage -d 0 user" "firewall-offline-cmd --permanent --add-service=http\nchage -d 0 user"
expect 1 "firewall: 'firewall-offline-cmd --permanent' (no such option)"

# Duplicate single-instance commands
new_case m16-duplicate-services "$G10"
sub 'services --enabled="chronyd,sshd"' 'services --enabled="chronyd"\nservices --enabled="sshd"'
expect 1 "duplicate: 2 'services' lines"
new_case m22-duplicate-network "$G10"
sub "network --bootproto=dhcp --hostname=almalinux" "network --bootproto=dhcp\nnetwork --hostname=almalinux"
expect 1 "duplicate: 2 'network' lines without --device"

# Discovery: upper-case extension, symbolic link and subfolder
new_case d01-uppercase-extension "$G10" x.CFG
sub "chage -d 0 user\n" ""
expect 1 "FAIL x.CFG: $POLICY_USER"
new_case d02-symbolic-link "$G10" real.txt
sub "chage -d 0 user\n" ""
ln -s real.txt "$CASE_DIR/link.cfg"
expect 1 "FAIL link.cfg: $POLICY_USER"
new_case d03-subfolder "$G10"
mkdir -p "$CASE_DIR/sub"
mv "$CASE_FILE" "$CASE_DIR/sub/x.cfg"
sub "chage -d 0 user\n" "" "$CASE_DIR/sub/x.cfg"
expect 1 "FAIL sub/x.cfg: $POLICY_USER"

# Runner branches: a lint or extract step that fails without saying why
wrapped x03-silent-lint lint "FAIL: policy and regression checks failed with no output"
wrapped x04-extract-fails extract "FAIL: could not extract the script sections"

# Policy: holes in the password expiry found in Contesta's audits (t cases) and copies that must pass (p cases)
POLICY_ROOT="policy: account 'root' has a password but no chroot bash or sh %post has a top-level 'chage -d 0 root'"
JOINED_ROOT="policy: 'chage -d 0 root' is nested in a block or joined with &&, ||, | or &"
UNSET_ROOT="policy: 'chage -d 0 root' isn't the last command and 'set -e' isn't in effect before it"
new_case t01-chage-after-comment "$ROOT"
sub "chage -d 0 root\n" "true # ; chage -d 0 root\n"
expect 1 "$POLICY_ROOT"
new_case t02-set-plus-e-after-subshell "$ROOT"
# The $ is shell text in the kickstart, not an expansion here
# shellcheck disable=SC2016
sub "chage -d 0 root\n" 'x=$(date); set +e; echo "$x"; chage -d 0 root; true\n'
expect 1 "$UNSET_ROOT"
new_case t03-set-plus-e-in-group "$ROOT"
sub "chage -d 0 root\n" "{ set +e; }\nchage -d 0 root\ntrue\n"
expect 1 "$UNSET_ROOT"
new_case t04-set-plus-o-errexit-in-if "$ROOT"
sub "chage -d 0 root\n" "if true; then set +o errexit; fi\nchage -d 0 root\ntrue\n"
expect 1 "$UNSET_ROOT"
new_case t05-passwd-delete-after "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root\npasswd -d root\n"
expect 1 "policy: 'passwd -d root' after 'chage -d 0 root' could change or undo the expiry"
new_case t06-chage-date-after "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root\nchage -d 2026-01-01 root\n"
expect 1 "policy: 'chage -d 2026-01-01 root' after 'chage -d 0 root' could change or undo the expiry"
new_case t07-chpasswd-full-path-after "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root\necho root:x | /usr/sbin/chpasswd\n"
expect 1 "policy: '/usr/sbin/chpasswd' after 'chage -d 0 root' could change" "FAIL: policy: a script sets a password with 'chpasswd'"
new_case t08-usermod-attached-p "$G10"
sub "chage -d 0 user" "usermod -px bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'usermod -px'"
new_case t09-exit-before-chage "$ROOT"
sub "chage -d 0 root\n" "test -d /x && exit 0\nchage -d 0 root\n"
expect 1 "policy: 'exit 0' comes before 'chage -d 0 root' and could skip it"
new_case t10-multiline-subshell-or-true "$ROOT"
sub "chage -d 0 root\n" "(\n  chage -d 0 root\n) || true\n"
expect 1 "$JOINED_ROOT"
new_case t11-usermod-unlock "$G10"
sub "chage -d 0 user" "usermod -U bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'usermod -U'"
new_case t12-chage-in-dashed-heredoc "$G10"
sub "chage -d 0 user\n" "cat > /dev/null <<END-OF\nchage -d 0 user\nEND-OF\n"
expect 1 "$POLICY_USER"
new_case t13-shadow-after "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root\ncp /tmp/shadow /etc/shadow\n"
expect 1 "policy: 'cp /tmp/shadow /etc/shadow' after 'chage -d 0 root' touches the shadow file"
new_case t14-shell-after "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root\nbash -c true\n"
expect 1 "policy: 'bash -c true' after 'chage -d 0 root' runs code the checks can't read"
new_case t15-python-post-after "$ROOT"
sub "chage -d 0 root\n\n%end" "chage -d 0 root\n\n%end\n%post --interpreter=/usr/bin/python3\nprint(1)\n%end"
expect 1 "runs after 'chage -d 0 root' and can't be checked"
new_case t16-unbalanced-block "$ROOT"
sub "chage -d 0 root\n" "if true; then\nchage -d 0 root\n"
expect 1 "FAIL: parse: can't follow %post (line"
new_case t17-negated-chage "$ROOT"
sub "chage -d 0 root\n" "! chage -d 0 root\n"
expect 1 "$JOINED_ROOT"
new_case t18-background-chage "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root &\n"
expect 1 "$JOINED_ROOT"
new_case t19-passwd-delete-before "$G10"
sub "chage -d 0 user" "passwd -d bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'passwd -d'"
new_case p06-set-x-e-then-command "$G10"
sub "set -euo pipefail" "set -x -e"
sub "chage -d 0 user\n" "chage -d 0 user\nsystemctl daemon-reload\n"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case p07-arithmetic-shift "$ROOT"
# The $ is shell text in the kickstart, not an expansion here
# shellcheck disable=SC2016
sub "chage -d 0 root\n" 'echo "$((1<<2))"\nchage -d 0 root\n'
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case p08-useradd-then-mkdir-p "$ROOT"
sub "chage -d 0 root\n" "useradd -r svc && mkdir -p /srv/svc\nchage -d 0 root\n"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case p10-comment-after-chage "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root # then passwd -d root\n"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case p11-etc-passwd-after-chage "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root\ngrep -q root /etc/passwd\n"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case p13-chage-d0 "$ROOT"
sub "chage -d 0 root\n" "chage -d0 root\n"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case p14-chage-lastday "$ROOT"
sub "chage -d 0 root\n" "chage --lastday 0 root\n"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case t23-gshadow-after "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root\ncp /tmp/gshadow /etc/gshadow\n"
expect 1 "policy: 'cp /tmp/gshadow /etc/gshadow' after 'chage -d 0 root' touches the shadow file"
new_case t24-logout-before "$ROOT"
sub "chage -d 0 root\n" "test -d /x && logout\nchage -d 0 root\n"
expect 1 "policy: 'logout' comes before 'chage -d 0 root' and could skip it"
new_case t25-exec-before "$ROOT"
sub "chage -d 0 root\n" "test -d /x && exec true\nchage -d 0 root\n"
expect 1 "policy: 'exec true' comes before 'chage -d 0 root' and could skip it"
new_case t26-return-before "$ROOT"
sub "chage -d 0 root\n" "test -d /x && return 0\nchage -d 0 root\n"
expect 1 "policy: 'return 0' comes before 'chage -d 0 root' and could skip it"
new_case t27-newusers-after "$ROOT"
sub "chage -d 0 root\n" "chage -d 0 root\nnewusers /tmp/users\n"
expect 1 "policy: 'newusers /tmp/users' after 'chage -d 0 root' could change or undo the expiry" "policy: a script sets a password with 'newusers'"
new_case t28-passwd-unlock-before "$G10"
sub "chage -d 0 user" "passwd -u bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'passwd -u'"
new_case t29-later-post-passwd "$ROOT"
sub "chage -d 0 root\n\n%end" "chage -d 0 root\n\n%end\n%post\npasswd -l root\n%end"
expect 1 "policy: 'passwd -l root' after 'chage -d 0 root' could change or undo the expiry"
new_case t30-eval-before "$ROOT"
sub "chage -d 0 root\n" "eval 'set +e'\nchage -d 0 root\nsystemctl daemon-reload\n"
expect 1 "shell: a script runs 'eval' ('eval set +e'), which the checks can't follow"
new_case t31-source-before "$ROOT"
sub "chage -d 0 root\n" "source /tmp/x\nchage -d 0 root\n"
expect 1 "shell: a script runs 'source' ('source /tmp/x'), which the checks can't follow"
new_case t32-trap-before "$ROOT"
sub "chage -d 0 root\n" "trap 'chage -d 2026-01-01 root' EXIT\nchage -d 0 root\n"
expect 1 "shell: a script runs 'trap'"
new_case t33-trap-in-guest "$G10"
sub "chage -d 0 user" "trap 'chage -d 2026-01-01 user' EXIT\nchage -d 0 user"
expect 1 "shell: a script runs 'trap'"
new_case t34-command-set-plus-e "$ROOT"
sub "chage -d 0 root\n" "command set +e\nchage -d 0 root\ntrue\n"
expect 1 "$UNSET_ROOT"
new_case t35-set-dashdash-e "$ROOT"
sub "set -euo pipefail" "set -- -e"
sub "chage -d 0 root\n" "chage -d 0 root\nsystemctl daemon-reload\n"
expect 1 "$UNSET_ROOT"

# Release detection in third-party repos
APPSTREAM='repo --name="AppStream" --baseurl=https://repo.almalinux.org/almalinux/10/AppStream/x86_64/os'
new_case p09-third-party-repos "$ROOT"
sub "$APPSTREAM" "$APPSTREAM\nrepo --name=\"elrepo\" --baseurl=\"https://elrepo.org/linux/elrepo/el10/x86_64/\"\nrepo --name=\"epel\" --metalink=\"https://mirrors.fedoraproject.org/metalink?repo=epel-10&arch=x86_64\"\nrepo --name=\"k8s\" --baseurl=\"https://pkgs.k8s.io/core:/stable:/v1.31/rpm/\""
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case v02-elrepo-wrong-release "$ROOT"
sub "$APPSTREAM" "$APPSTREAM\nrepo --name=\"elrepo\" --baseurl=\"https://elrepo.org/linux/elrepo/el9/x86_64/\""
expect 1 "version: header says RHEL10 but repo elrepo is release 9"

# Line endings
new_case c01-crlf "$G10"
sub "text\n" "text$(printf '\r')\n"
expect 1 "FAIL: crlf: the file has CR (Windows) line endings"

# Header URL
new_case u01-inst-ks-differs "$G10"
sub "inst.ks=https://repositories.onezeroone.dev/ks/ozo-almalinux-10-guest-ks.cfg" "inst.ks=https://repositories.onezeroone.dev/ks/other.cfg"
expect 1 "url: the header's inst.ks=https://repositories.onezeroone.dev/ks/other.cfg differs from the header URL"

# Lab files don't belong in this library: found by their first header line, file name or header URL
LAB_MESSAGE="looks like an OZO Linux Lab file"
new_case n01-lab-header-line "$G10"
sub "# Kickstart for AlmaLinux 10 KVM Guest" "# Kickstart for the OZO Linux Lab AlmaLinux VM"
expect 1 "lab: 'ozo-almalinux-10-guest-ks.cfg' $LAB_MESSAGE"
new_case n02-lab-file-name "$G10" ozo-linux-lab-x.cfg
suball "ozo-almalinux-10-guest-ks.cfg" "ozo-linux-lab-x.cfg"
expect 1 "lab: 'ozo-linux-lab-x.cfg' $LAB_MESSAGE"
new_case n03-lab-header-url "$G10" x.cfg
suball "ozo-almalinux-10-guest-ks.cfg" "ozo-linux-lab-x.cfg"
expect 1 "lab: 'x.cfg' $LAB_MESSAGE"

# Errors: a %post with several commands keeps "set -e" on from the start, so --erroronfail sees any failure
ERREXIT="FAIL: errexit: %post (line"
new_case e01-no-set-e "$G10"
sub "set -euo pipefail\n" ""
expect 1 "$ERREXIT"
new_case e02-set-e-too-late "$G10"
sub "set -euo pipefail\n" ""
sub "dnf repolist\n" "set -e\ndnf repolist\n"
expect 1 "$ERREXIT"
new_case e03-set-plus-e-before-sed "$G10"
sub "sed -i 's/apply" "set +e\nsed -i 's/apply"
sub "systemctl enable dnf-automatic.timer" "set -e\nsystemctl enable dnf-automatic.timer"
expect 1 "$ERREXIT"
new_case e04-second-post "$G10"
sub "chage -d 0 user\n\n%end" "chage -d 0 user\n\n%end\n%post --erroronfail\ntouch /root/a\ntouch /root/b\n%end"
expect 1 "$ERREXIT"
new_case e05-set-e-in-if "$G10"
sub "set -euo pipefail\n" "if true; then set -e; fi\n"
expect 1 "$ERREXIT"

# SSH: passwords are an opt-in by file name (PASSWORD_SSH), and an opted-in file's drop-ins are still checked
KEY_ONLY="cat > /etc/ssh/sshd_config.d/10-x.conf <<'EOF'\nPermitRootLogin prohibit-password\nPasswordAuthentication no\nKbdInteractiveAuthentication no\nEOF\nchage -d 0 user"
new_case ssh01-not-opted-in "$G10" x.cfg
suball "ozo-almalinux-10-guest-ks.cfg" "x.cfg"
expect 1 "FAIL: ssh: no %post writes a /etc/ssh/sshd_config.d/*.conf drop-in"
new_case ssh02-not-opted-in-key-only "$G10" x.cfg
suball "ozo-almalinux-10-guest-ks.cfg" "x.cfg"
sub "chage -d 0 user" "$KEY_ONLY"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case ssh03-not-opted-in-password-yes "$G10" x.cfg
suball "ozo-almalinux-10-guest-ks.cfg" "x.cfg"
sub "chage -d 0 user" "$KEY_ONLY"
sub "PasswordAuthentication no" "PasswordAuthentication yes"
expect 1 "FAIL: ssh: the drop-ins set PasswordAuthentication to 'yes', expected no"
new_case ssh04-guest-empty-passwords "$G10"
sub "chage -d 0 user" "cat > /etc/ssh/sshd_config.d/10-x.conf <<'EOF'\nPermitEmptyPasswords yes\nEOF\nchage -d 0 user"
expect 1 "FAIL: ssh: the drop-ins set PermitEmptyPasswords to 'yes', expected no"
new_case ssh05-guest-root-yes "$G10"
sub "chage -d 0 user" "cat > /etc/ssh/sshd_config.d/10-x.conf <<'EOF'\nPermitRootLogin yes\nEOF\nchage -d 0 user"
expect 1 "FAIL: ssh: the drop-ins set PermitRootLogin to 'yes'"
new_case ssh06-guest-sed "$G10"
sub "chage -d 0 user" "sed -i 's/no/yes/' /etc/ssh/sshd_config\nchage -d 0 user"
expect 1 "FAIL: ssh: 'sed -i s/no/yes/ /etc/ssh/sshd_config' changes the SSH server configuration"
new_case ssh07-guest-allow-ssh "$G10"
sub "rootpw --lock" "rootpw --lock --allow-ssh"
expect 1 "FAIL: ssh: rootpw --allow-ssh lets root log in over SSH with a password"
new_case ssh08-guest-match "$G9"
sub "chage -d 0 user" "set -e\ncat > /etc/ssh/sshd_config.d/10-x.conf <<'EOF'\nMatch User user\nEOF\nchage -d 0 user"
expect 1 "FAIL: ssh: /etc/ssh/sshd_config.d/10-x.conf has a Match line"
new_case ssh09-guest-python "$G10"
sub "%post --interpreter" "%post --interpreter=/usr/bin/python3\nopen('/etc/ssh/sshd_config.d/00-x.conf', 'w').write('PermitEmptyPasswords yes')\n%end\n%post --interpreter"
expect 1 "FAIL: ssh: %post (line"
new_case ssh10-guest-turns-passwords-off "$G10"
sub "chage -d 0 user" "$KEY_ONLY"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."

# Updates: no kickstart reboots by itself
new_case a14-guest-reboot-when-changed "$G10"
sub "systemctl enable dnf-automatic.timer" "sed -i 's/reboot = never/reboot = when-changed/' /etc/dnf/automatic.conf\nsystemctl enable dnf-automatic.timer"
expect 1 "sets dnf-automatic's reboot to 'when-changed'; it must be 'never'"

# Guest firmware: a guest installs on BIOS and UEFI alike, through reqpart (f cases)
new_case f01-guest10-no-reqpart "$G10"
sub "reqpart\n" ""
expect 1 "FAIL: firmware: the file has its own partitions but no 'reqpart'"
new_case f02-guest9-no-reqpart "$G9"
sub "reqpart\n" ""
expect 1 "FAIL: firmware: the file has its own partitions but no 'reqpart'"
new_case f03-guest10-fixed-efi "$G10"
sub "reqpart\n" "reqpart\npart /boot/efi --fstype=\"efi\" --ondisk=vda --size=477 --fsoptions=\"umask=0077,shortname=winnt\"\n"
expect 1 "FAIL: firmware: 'part /boot/efi' (fstype efi) works on only one kind of firmware"
new_case f04-guest9-old-uefi-only-layout "$G9"
sub "reqpart\n" "part /boot/efi --fstype=\"efi\" --ondisk=vda --size=477 --fsoptions=\"umask=0077,shortname=winnt\"\n"
expect 1 "FAIL: firmware: the file has its own partitions but no 'reqpart'" "FAIL: firmware: 'part /boot/efi' (fstype efi)"
new_case f05-guest10-fixed-biosboot "$G10"
sub "reqpart\n" "reqpart\npart biosboot --fstype=\"biosboot\" --ondisk=vda --size=1\n"
expect 1 "FAIL: firmware: 'part biosboot' (fstype biosboot) works on only one kind of firmware"
new_case p19-guest10-autopart "$G10"
sub "reqpart\n" ""
sub 'part /boot --fstype="xfs" --ondisk=vda --size=953\n' ""
sub 'part pv.01 --fstype="lvmpv" --ondisk=vda --size=1 --grow\n' ""
sub 'volgroup almalinux --pesize 4096 pv.01\n' "autopart --type=lvm\n"
CASE_SED_LOGVOLS=$(grep -c '^logvol ' "$CASE_FILE")
python3 -I -c '
import sys
path = sys.argv[1]
with open(path, encoding="utf-8") as handle:
    lines = [l for l in handle if not l.startswith("logvol ")]
with open(path, "w", encoding="utf-8", newline="\n") as handle:
    handle.writelines(lines)
' "$CASE_FILE" || exit 2
[ "$CASE_SED_LOGVOLS" -gt 0 ] || { echo "ERROR: case p19: no logvol lines to remove" >&2; exit 2; }
expect 0

# Print a blank line before the summary
echo
# Determine if any case failed
if [ "$FAILED" -gt 0 ]; then
    # A case failed; print the summary and exit 1
    echo "SELF-TEST: $FAILED of $((PASSED + FAILED)) case(s) failed."
    exit 1
fi
# All cases passed; print the summary and exit 0
echo "SELF-TEST: all $PASSED case(s) passed."
exit 0
}

# Run main, and exit on the same line, so nothing after it is ever read (ShellCheck: main always exits, so the exit is only a safeguard)
# shellcheck disable=SC2317
{ main "$@"; exit; }
