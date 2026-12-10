# OZO Kickstart Library

The OZO Kickstart Library is a small collection of Anaconda kickstart files for unattended AlmaLinux installs. A kickstart file answers every question the AlmaLinux installer (Anaconda) would otherwise ask, so a machine installs from start to finish without anyone at the keyboard. It's the AlmaLinux counterpart of [the OZO Preseed Library](https://github.com/onezeroone-dev/ozo-preseed-library), which does the same for Debian.

The files are published examples, for people who run Linux virtual machines (guests) on a KVM host; some are linked from posts on [the One Zero One website](https://onezeroone.dev). **They're examples to learn from and a starting point for your own, more secure kickstart, not finished production files.** Read a file before you use it, and see [Before you use one for real](#before-you-use-one-for-real).

> [!WARNING]
> **Until you log in and change the password, anyone who can reach a new guest over SSH can take it over.** The guests accept the published user name `user` and password `password` over SSH (port 22), and `user` can become root with `sudo`.
>
> - Install only on an isolated network, or one behind network address translation (NAT). A guest bridged to your network may be reachable from the internet over IPv6. Never install one on a cloud or public network.
> - Log in as soon as the install finishes, and don't leave it unattended. If `password` is refused, or you aren't asked to change it, delete the guest and install it again. Being asked to change it doesn't prove that nobody logged in first.
> - If the installer stops with an error, don't use the guest: its password may not have been expired. Delete it and install it again.
> - Password logins over SSH stay on afterwards. Choose a strong password, or [switch SSH to keys only](#switch-ssh-to-keys-only).

> [!CAUTION]
> **Every kickstart erases the guest's disk, `/dev/vda`, without asking** (`clearpart --all` and `zerombr`). Unlike the Debian preseed, these files have no guard that checks the disk first, so check which disk is `/dev/vda` before you boot one. These files are provided as they are, without any warranty; see sections 11 and 12 of [the LICENSE file](LICENSE).

## Before you use one for real

Make your own copy of the file, and at least:

1. **Change the account and password.** Choose your own user name and a strong password, and update the `chage` line that expires it to match. Keep your copy somewhere private, because anyone who can read it can read the password or try to crack its hash.
2. **Add an SSH key and turn off password logins over SSH.** The kickstart's `sshkey` command adds a key during the install; a script in its `%post` section can turn off password logins. Or do both by hand, with the steps in [Switch SSH to keys only](#switch-ssh-to-keys-only).
3. **Check the disk it erases.** The examples erase `/dev/vda` and don't check it first. Change the disk name everywhere it appears, and consider a `%pre` script that stops the install if the disk isn't the one you expect.
4. **Decide how it gets updates.** Plan when the machine restarts, because a kernel fix takes effect only then (see [Automatic updates](#automatic-updates)).

## Kickstarts

| File | Target | Purpose |
| --- | --- | --- |
| `guest.onezeroone.dev-ks.cfg` | AlmaLinux 9 KVM guest | A minimal, generic virtual machine on a Linux KVM host. It stays on AlmaLinux 9 on purpose, because blog posts on onezeroone.dev link to it. It doesn't install updates automatically. |
| `ozo-almalinux-10-guest-ks.cfg` | AlmaLinux 10 KVM guest | The same minimal guest on AlmaLinux 10, with the Extra Packages for Enterprise Linux (EPEL) repository and automatic updates. |

Both use the same disk layout: Logical Volume Manager (LVM) with separate volumes for `/home`, `/srv`, `/tmp`, `/var`, `/var/log`, `/var/log/audit` and `/var/tmp`, and 4 GiB of swap. Both install on BIOS and UEFI guests alike: their `reqpart` line lets the installer add the partition the firmware needs (an EFI system partition for UEFI, or a 1 MiB `biosboot` partition for BIOS). Both run SELinux in enforcing mode and a firewall that allows SSH. Each file starts with a header that lists its hostname, network, storage and address settings.

## Prerequisites

- An AlmaLinux installer for the matching release (9 or 10): an ISO image, or a network install source.
- Network access from the installer to `https://repositories.onezeroone.dev` (for the kickstart) and `https://repo.almalinux.org` (for the packages). The AlmaLinux 10 guest also installs packages from the EPEL mirrors.
- A virtual disk named `vda` of at least 22 GiB (the fixed partitions total 21,433 MiB, plus the firmware partition `reqpart` adds), on BIOS or UEFI firmware.

## Usage

Point the installer at a kickstart by adding `inst.ks=` and the file's URL to the installer's kernel command line. The guests get their network settings from DHCP, so that's all they need. For example, to install the AlmaLinux 10 guest:

```text
inst.ks=https://repositories.onezeroone.dev/ks/ozo-almalinux-10-guest-ks.cfg
```

On a KVM host, pass the argument with `virt-install --extra-args`, or use [the ozo-virt-install project](https://github.com/onezeroone-dev/ozo-virt-install), which creates a guest from a configuration file that names the kickstart.

### Passwords and first login

The kickstarts are public, so they use the well-known password `password` on purpose. A real password would be published too, and even a hashed password can be cracked offline. Every kickstart therefore expires that password during the install, so the first login must change it. Until then, the guest is open to anyone who can reach it over SSH, as the warning at the top of this page explains.

1. As soon as the install finishes, log in as `user` with the password `password`. The account is a member of `wheel`, so it can use `sudo`. The root account is locked.
2. Change the password when you're asked to. If `password` is refused, or you aren't asked, delete the guest and install it again.

Don't use these files unchanged for any machine that holds private data or can be reached from the internet.

### Switch SSH to keys only

Password logins over SSH stay on after the first login. To allow only keys:

1. From your own computer, copy your public key to the guest with `ssh-copy-id user@<guest>`, and check that you can log in with it.
2. On the guest, turn off password logins:

   ```sh
   echo 'PasswordAuthentication no' | sudo tee /etc/ssh/sshd_config.d/10-keys-only.conf
   sudo systemctl reload sshd
   ```

3. Before you close that session, check from another one that the key still works.

### Automatic updates

The AlmaLinux 10 guest installs every update daily: it turns on `apply_updates` in the package's own `/etc/dnf/automatic.conf` and enables `dnf-automatic.timer`. It never restarts by itself, so a kernel update, including a security fix, takes effect only when you restart the guest.

The AlmaLinux 9 guest installs `dnf-automatic` but doesn't turn it on, so update it yourself with `sudo dnf upgrade`.

### How the server answers

The `main` branch of this repository is published at `https://repositories.onezeroone.dev/ks/` within a few minutes of each merge. Type the URL exactly:

- A correct file name returns the kickstart.
- A wrong file name under `/ks/` returns `404 Not Found`.
- Any other wrong path, or `/ks/` with no file name, returns an HTML page instead (a redirect to onezeroone.dev, or the directory's index page). The installer then reports a kickstart parse error rather than "not found", so check the URL first when you see one.

## Running the tests

The tests need an Enterprise Linux (EL) 10 system, such as AlmaLinux 10, with Python 3, the `pykickstart` package and the `ShellCheck` package from EPEL:

```sh
dnf install pykickstart epel-release
dnf install ShellCheck
```

On an EL host, run the suite from the repository root:

```sh
sh tests/run-tests.sh
```

On Windows, the suite runs in the Windows Subsystem for Linux (WSL) distribution `AlmaLinux-10`, with the same packages installed. Run the wrapper script from the repository root with PowerShell 7:

```powershell
pwsh tests/run-tests.ps1
```

In an open PowerShell 7 session, `.\tests\run-tests.ps1` does the same. Windows PowerShell 5.1's default execution policy blocks that form, so in Windows PowerShell 5.1 use:

```powershell
powershell -ExecutionPolicy Bypass -File tests\run-tests.ps1
```

The wrapper checks that WSL and the `AlmaLinux-10` distribution are installed, runs the suite from the repository root, and passes its exit code through.

Alternatively, call WSL directly from PowerShell in the repository root:

```powershell
wsl.exe -d AlmaLinux-10 -u root --cd (Get-Location).Path -- sh tests/run-tests.sh
```

A full run, with the self-test, takes about 90 seconds.

To test the kickstarts in another folder instead, without the self-test, pass that folder as an argument. On an EL host, the argument is a Linux path:

```sh
sh tests/run-tests.sh /path/to/kickstarts
```

With the wrapper, use `-Path` (or give the folder as the first argument). The folder is a Windows path, either absolute or relative to your current folder, not to the repository:

```powershell
pwsh tests/run-tests.ps1 -Path C:\path\to\kickstarts
```

The suite prints a result for each check and a summary, and exits with one of these codes:

| Exit code | Meaning |
| --- | --- |
| 0 | Every check passed. |
| 1 | At least one check or self-test case failed, or no `*.cfg` files were found. |
| 2 | A required tool or input is missing: `ksvalidator`, `shellcheck` or `python3`; or, with the wrapper, WSL, the `AlmaLinux-10` distribution, or a `-Path` folder that doesn't exist or can't be translated to a WSL path. |

### What the tests check

The suite checks every kickstart in the repository: every file whose name ends in `.cfg`, in upper or lower case, including symbolic links and files in subfolders. For each one, it:

1. reads the AlmaLinux release from the `# Version : RHELn` header line, and checks it against the install sources;
2. validates the file with `ksvalidator`, treating deprecated options as errors;
3. checks each shell script section (such as `%post`) with ShellCheck;
4. runs the policy and regression checks in `tests/kscheck.py`, which read the shell script sections with a small tokenizer.

Together, these checks mean every kickstart must meet these rules:

- **Header and release.** The file has a `# Version : RHELn` header line, such as `# Version : RHEL10`. It has a `url` line whose URL names a release, and that release matches the header, as does the release in every `repo` line that points at a distribution mirror. A URL that uses `$releasever` is accepted, and a third-party repository whose URL names no release (such as `pkgs.k8s.io`) is skipped. Kickstarts that install only from `cdrom` or another local source fail, because the release can't be checked.
- **Valid kickstart and line endings.** `ksvalidator` accepts the file with no errors or deprecations, ShellCheck finds no problems in its `bash` or `sh` script sections, and lines end in LF, not CRLF (a carriage return would reach the `%post` interpreter).
- **Shell the checks can follow.** Each script section must be one the checks' tokenizer can follow. It understands quotes, comments, here-documents, `$(...)` and compound commands such as `if`, loops, `case`, `{ }`, `( )` and functions. A section with unbalanced keywords or an unterminated quote fails with `parse: can't follow`, rather than being skipped. `eval`, `source`, `.`, `alias` and `trap` fail in any shell section of any kickstart, because the checks can't vouch for them.
- **No lab files.** A file made for the OZO Linux Lab fails: one whose file name or header URL starts with `ozo-linux-lab-`, or whose first header line names the OZO Linux Lab. Those files are in [the OZO Lab repository](https://github.com/onezeroone-dev/OZO-Lab).
- **Password expiry.** Every account that has a password (from `rootpw` or `user`) is expired with `chage -d 0 <account>`; `-d0`, `--lastday 0` and `--lastday=0` count too. That command must be at the top level: not inside an `if`, a loop or a here-document, not negated with `!`, not run in the background, and not joined to another command with `&&`, `||` or `|`. It must be in a `%post` section that runs in the installed system, is run by `bash` or `sh`, and has `--erroronfail`, and it must either be the last command or come after a top-level `set -e` (forms such as `set -x -e` and `set -euo pipefail` count), so a failed `chage` stops the install; `set -- -e` doesn't count as `set -e`. Before it, nothing turns `set -e` off (`set +e`, `set +o errexit` or `command set +e`, at any depth), and no `exit`, `return`, `logout` or `exec` ends the script. After it, in the same section and in any later `%post` section, no command changes a password or its ageing (`passwd`, `chage`, `chpasswd`, `chgpasswd`, `usermod`, `useradd`, `newusers`, `lpasswd`, `lchage`, `lusermod`, `pwconv`, `pwunconv`, `vipw` or `pwck`, including through a wrapper such as `sudo` or `chroot`), touches `/etc/shadow` or `/etc/gshadow`, or runs code the checks can't read (such as `sh`, `bash`, `eval`, `source`, `su`, `xargs`, `python` or `perl`). A later section that isn't a shell script, or can't be followed, fails.
- **A failed command stops the install.** Every `bash` or `sh` `%post` section with more than one command has a top-level `set -e` before its first other command, and no `set +e` after it. Otherwise `--erroronfail` would notice a failure only in the section's last command.
- **SSH by key only, unless the file is opted in by name.** A `%post` section writes an SSH drop-in, `/etc/ssh/sshd_config.d/<name>.conf`, with `cat > file <<'EOF'`. It sets `PermitRootLogin prohibit-password` (or its old name `without-password`, or `no`), `PasswordAuthentication no` and `KbdInteractiveAuthentication no`, and its name sorts before `50-redhat.conf`, because sshd uses the first value it reads. The two example guests are listed in `PASSWORD_SSH` in `tests/kscheck.py`, so they may accept a user's password and need no drop-in; any drop-in they write is checked all the same. In every file, `PermitRootLogin yes`, `PermitEmptyPasswords yes`, `Match`, `Include`, `rootpw --allow-ssh`, and any other command that touches the SSH configuration fail.
- **No other way to set a password.** No script sets, removes or unlocks a password with `chpasswd`, `newusers`, `passwd --stdin`, `passwd -d`, `passwd -u`, `useradd -p`, `usermod -p` or `usermod -U` (or their long forms), whether written with a full path or with the flag's value attached. Use the `user` or `rootpw` command and `chage -d 0` instead.
- **HTTPS only.** Every `url` and `repo` source uses HTTPS.
- **The right AppStream repository.** A `repo` named `AppStream` points at an AppStream URL, not BaseOS.
- **Published URL.** The header URL is the file's published URL, `https://repositories.onezeroone.dev/ks/` followed by the file name, and every `inst.ks=` in the header matches it.
- **No automatic restarts.** No script sets DNF Automatic's `reboot` to `when-changed` or `when-needed`.
- **Firewall commands that work during the install.** No script runs `firewall-offline-cmd --permanent` (there is no such option), and no `%post` runs `firewall-cmd` (the firewall service isn't running yet).
- **No duplicate settings.** There is only one `services` line, and only one `network` line without `--device`, because a later line silently replaces an earlier one.
- **BIOS and UEFI.** A kickstart that has its own partitions (rather than `autopart`) has a `reqpart` line, and no fixed `/boot/efi`, `efi` or `biosboot` partition, so it installs on BIOS and UEFI guests alike. `virt-install` makes BIOS guests unless asked for UEFI, and a fixed `/boot/efi` partition stops a BIOS install with the error "needs a 1MiB biosboot partition"; a fixed `biosboot` partition stops a UEFI install in the same way.

### The self-test

When the suite tests the repository (with no folder argument), it then runs a self-test, `tests/self-test.sh`, with 119 cases. The self-test proves the checks still catch the bugs they're meant to catch: it copies the real kickstarts into a temporary folder, breaks each copy in one known way, and confirms the suite fails it with the expected message. Nothing broken is ever saved in the repository. It's skipped when you test another folder. To run it on its own, from the repository root:

```sh
sh tests/self-test.sh
```

Run on its own, the self-test exits 0 if every case passes, 1 if any case fails, and 2 if a case couldn't be built (for example, because a kickstart changed and a known bug can no longer be inserted). When the full suite runs it, any self-test failure, or a self-test that ends without saying that every case passed, makes the suite exit 1.

### Known limits

The checks are heuristics against honest mistakes. They aren't a full shell parser, and they aren't protection against hostile input: someone who sets out to hide a change can get past them. Passing them doesn't prove a kickstart is safe. They don't follow:

- paths held in variables, or a `cd` followed by a relative path;
- functions defined and then called, such as one defined before the `chage` and called after it;
- code run after the `chage` through `find -exec sh -c`, `awk`'s `system()`, `chroot / <<EOF`, or a background job started before or after the `chage`;
- commands that end the install early inside `%post`, such as `kill` or `reboot`;
- whether a kickstart installs or starts an SSH server: the SSH rule applies either way;
- files installed by packages that a `%post` installs;
- `case` inside `$(...)`, arithmetic such as `(( a << 2 ))`, process substitution and arrays, which either fail closed or are misread;
- the shell's rule that `set -e` is ignored inside functions and conditions.

## License

Copyright (C) 2025-2026 Andy Lievertz

This project is licensed under the GNU General Public License, version 2 only (GPL-2.0-only). See [the LICENSE file](LICENSE) for the full text.

## Acknowledgements

The maintainer wrote the original kickstarts. The 2026 revision (new and corrected kickstarts, the test suite and this documentation) was made with AI assistance: Claude, an AI model by Anthropic, used through Claude Code. Claude worked as a consultant and as the agents the consultant coordinated, each given its own instructions: Linny (server engineering: the kickstarts, fixes, validation and the test suite), Pshelly (the PowerShell test wrapper), Commela (documentation), Lawra (licensing review), Contesta (test audit) and PaulBlart (security review). The maintainer directed and reviewed this work and remains responsible for it.

Please visit [One Zero One](https://onezeroone.dev) to learn more about the maintainer's other work.
