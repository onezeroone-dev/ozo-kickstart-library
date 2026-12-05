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
# Cases: a green baseline of the real kickstarts; a missing tool (exit 2);
# an empty folder; and one broken copy per check, including the holes found
# in Contesta's audit (h01-h10) and the discovery cases (d01-d03).
#
# Requirements: the same as run-tests.sh. Run from the repo root, inside the
# WSL distro AlmaLinux-10 or any EL host:
#   sh tests/self-test.sh
# run-tests.sh runs this self-test too when it's called with no folder.
# It exits 0 if every case passes, 1 if any case fails, and 2 if a case
# couldn't be built.

# Treat unset variables as errors
set -u

# Set paths
TESTS_DIR=$(cd "$(dirname "$0")" && pwd) || exit 2
REPO_DIR=$(dirname "$TESTS_DIR")
RUN_TESTS="$TESTS_DIR/run-tests.sh"
G9="$REPO_DIR/guest.onezeroone.dev-ks.cfg"
G10="$REPO_DIR/ozo-almalinux-10-guest-ks.cfg"
LAB="$REPO_DIR/ozo-linux-lab-almalinux-10-vm.cfg"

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

# Print the heading
echo "== self-test of tests/run-tests.sh"

# Baseline: the real kickstarts pass
CASE_DIR="$WORK_DIR/baseline"
mkdir -p "$CASE_DIR"
# Iterate over the real kickstarts; copy each with LF line endings
for source in "$G9" "$G10" "$LAB"; do
    copy="$CASE_DIR/$(basename "$source")"
    tr -d '\r' < "$source" > "$copy"
done
expect 0 "SUMMARY: all checks passed for 3 kickstart(s)."

# A missing tool: shellcheck is left off PATH
CASE_DIR="$WORK_DIR/x01-missing-tool"
mkdir -p "$CASE_DIR/bin"
# Iterate over every tool except shellcheck; link each into the case's bin folder
for tool in dirname python3 ksvalidator; do
    ln -s "$(command -v "$tool")" "$CASE_DIR/bin/$tool"
done
SH=$(command -v sh)
name=x01-missing-tool
# Run the suite with only that bin folder on PATH
PATH="$CASE_DIR/bin" "$SH" "$RUN_TESTS" "$G10" > "$WORK_DIR/$name.log" 2>&1
got=$?
# Determine if the suite exited 2 and named the missing tool
if [ "$got" -eq 2 ] && grep -F -q "ERROR: 'shellcheck' not found" "$WORK_DIR/$name.log"; then
    # Suite caught the missing tool; count the case as passed
    PASSED=$((PASSED + 1))
    echo "  ok: $name"
else
    # Suite missed the missing tool; show its output and count the case as failed
    FAILED=$((FAILED + 1))
    echo "  FAIL: $name: exit $got, expected 2 with \"ERROR: 'shellcheck' not found\""
    sed 's/^/    | /' "$WORK_DIR/$name.log"
fi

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
new_case h06-mirrorlist-wrong-header "$LAB"
sub "# Version     : RHEL10" "# Version     : RHEL9"
sub 'url --url="https://repo.almalinux.org/almalinux/10/BaseOS/x86_64/os/"' 'url --mirrorlist="https://mirrors.almalinux.org/mirrorlist/10/baseos"'
expect 1 "version: header says RHEL9 but url is release 10"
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
expect 1 "ksvalidator -e -v RHEL10"
new_case m15-deprecated-command "$G9"
sub "text\n" "text\ninstall\n"
expect 1 "ksvalidator -e -v RHEL9"

# ShellCheck on the script sections
new_case m13-shellcheck-bash "$G10"
# The $ is kickstart text, not a shell expansion
# shellcheck disable=SC2016
sub "systemctl enable dnf-automatic.timer" 'systemctl enable dnf-automatic.timer\nrm -rf $TARGET/*'
expect 1 "shellcheck -s bash"
new_case m21-shellcheck-sh "$G10"
# The $ is kickstart text, not a shell expansion
# shellcheck disable=SC2016
sub "%post --interpreter" '%pre\n[[ -n $x ]] && echo hi\n%end\n%post --interpreter'
expect 1 "shellcheck -s sh"

# Policy: the password expiry is missing
POLICY_USER="policy: account 'user' has a password but no chroot bash or sh %post has a top-level 'chage -d 0 user'"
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
expect 1 "$POLICY_USER"
new_case m06-lab-no-chage "$LAB"
sub "chage -d 0 root\n" ""
expect 1 "policy: account 'root' has a password"
new_case m07-lab-iscrypted-no-chage "$LAB"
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
expect 1 "$POLICY_USER"
new_case h08-chage-in-python-post "$G10"
sub "chage -d 0 user\n\n%end" "%end\n%post --interpreter=/usr/bin/python3\nchage -d 0 user\n%end"
expect 1 "$POLICY_USER"

# Policy: a failed expiry could go unnoticed
new_case h03-chage-masked-no-set-e "$G10"
sub "chage -d 0 user\n" "chage -d 0 user\nsystemctl daemon-reload\n"
expect 1 "policy: 'chage -d 0 user' isn't the last command and no 'set -e' comes before it"
new_case h04-no-erroronfail "$G10"
sub " --erroronfail" ""
expect 1 "policy: the %post with 'chage -d 0 user' has no --erroronfail"
new_case h09-exit-after-chage "$G10"
sub "chage -d 0 user" "chage -d 0 user\nexit 0"
expect 1 "policy: 'chage -d 0 user' isn't the last command and no 'set -e' comes before it"
new_case p01-lab-set-e-then-command "$LAB"
sub "chage -d 0 root\n" "chage -d 0 root\nsystemctl daemon-reload\n"
expect 0 "SUMMARY: all checks passed for 1 kickstart(s)."
new_case p05-lab-no-set-e-then-command "$LAB"
sub "set -euo pipefail\n" ""
sub "chage -d 0 root\n" "chage -d 0 root\nsystemctl daemon-reload\n"
expect 1 "policy: 'chage -d 0 root' isn't the last command and no 'set -e' comes before it"

# Policy: a password set outside the user and rootpw commands
new_case h05-chpasswd "$G10"
sub "user --groups=wheel --name=user --password=password" "user --groups=wheel --name=user"
sub "chage -d 0 user\n" "echo 'user:password' | chpasswd\n"
expect 1 "policy: a script sets a password with 'chpasswd'"
new_case p02-passwd-stdin "$G10"
sub "chage -d 0 user" "echo password | passwd --stdin bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'passwd --stdin'"
new_case p03-usermod-p "$G10"
sub "chage -d 0 user" "usermod -p 'x' bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'usermod -p'"
new_case p04-useradd-p "$G10"
sub "chage -d 0 user" "useradd -p 'x' bob\nchage -d 0 user"
expect 1 "policy: a script sets a password with 'useradd -p'"

# HTTPS and the AppStream repo
new_case m11-http-repo "$G10"
sub "--baseurl=https://" "--baseurl=http://"
expect 1 "https: repo AppStream uses 'http://"
new_case m20-http-url "$G9"
sub 'url --url="https://' 'url --url="http://'
expect 1 "https: url uses 'http://"
new_case m12-appstream-baseos "$LAB"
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
