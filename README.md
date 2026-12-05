# OZO Kickstart Library

The OZO Kickstart Library is a small collection of Anaconda kickstart files for unattended AlmaLinux installs. A kickstart file answers every question the AlmaLinux installer (Anaconda) would otherwise ask, so a machine installs from start to finish without anyone at the keyboard.

The files are examples and lab builds. Some are linked from posts on [the One Zero One website](https://onezeroone.dev); others build machines for the OZO Linux Lab. None of them is meant to build a production server as it stands. Read a file before you use it, and copy and adapt it for your own needs.

## Kickstarts

| File | Target | Purpose |
| --- | --- | --- |
| `guest.onezeroone.dev-ks.cfg` | AlmaLinux 9 KVM guest | A minimal, generic virtual machine on a Linux KVM host. It stays on AlmaLinux 9 on purpose, because blog posts on onezeroone.dev link to it. |
| `ozo-almalinux-10-guest-ks.cfg` | AlmaLinux 10 KVM guest | The same minimal guest on AlmaLinux 10, with the Extra Packages for Enterprise Linux (EPEL) repository and automatic updates. |
| `ozo-linux-lab-almalinux-10-vm.cfg` | AlmaLinux 10 Hyper-V Generation 2 VM | The OZO Linux Lab's AlmaLinux virtual machine, with a static address and SSH by key only. |

All three use the same disk layout: Logical Volume Manager (LVM) with separate volumes for `/home`, `/srv`, `/tmp`, `/var`, `/var/log`, `/var/log/audit` and `/var/tmp`, and 4 GiB of swap. All three run SELinux in enforcing mode and a firewall that allows SSH. Each file starts with a header that lists its hostname, network, storage and address settings.

**Warning:** every kickstart erases the disk it installs to (`clearpart --all` and `zerombr`). Check which disk a kickstart will erase before you boot it. These files are provided as they are, without any warranty; see sections 11 and 12 of [the LICENSE file](LICENSE).

## Prerequisites

- An AlmaLinux installer for the matching release (9 or 10): an ISO image, or a network install source.
- Network access from the installer to `https://repositories.onezeroone.dev` and `https://repo.almalinux.org`, because the files install packages from the AlmaLinux mirrors.
- For the KVM guests: a virtual disk named `vda` of at least 22 GiB (the fixed partitions total 21,910 MiB).
- For the lab VM: a Hyper-V Generation 2 VM with its OS disk at SCSI LUN 0 (at least 70 GiB), Secure Boot off (or set to the `MicrosoftUEFICertificateAuthority` template), and the `OZO AD Lab NAT` virtual switch. The full list is in the file's header.

## Usage

Point the installer at a kickstart by adding `inst.ks=` and the file's URL to the installer's kernel command line:

```text
inst.ks=https://repositories.onezeroone.dev/ks/<file>
```

### Install a KVM guest

The two guests get their network settings from DHCP, so `inst.ks=` is all they need. For example, to install the AlmaLinux 10 guest:

```text
inst.ks=https://repositories.onezeroone.dev/ks/ozo-almalinux-10-guest-ks.cfg
```

On a KVM host, pass the argument with `virt-install --extra-args`, or use [the ozo-virt-install project](https://github.com/onezeroone-dev/ozo-virt-install), which creates a guest from a configuration file that names the kickstart.

### Install the OZO Linux Lab VM

The installer downloads the kickstart before it reads the kickstart's own network settings, so the lab VM also needs its static address on the kernel command line. Add all three arguments:

```text
inst.ks=https://repositories.onezeroone.dev/ks/ozo-linux-lab-almalinux-10-vm.cfg ip=172.16.1.3::172.16.1.1:255.255.255.0:::none nameserver=1.1.1.1
```

To add them:

1. Boot the VM from the AlmaLinux 10 ISO.
2. In the boot menu, highlight **Install AlmaLinux 10** and press `e`.
3. Go to the end of the line that starts with `linux`, keep what's already there, and type a space and the three arguments above.
4. Press `Ctrl+X` to start the install.

The interface field in `ip=` (between the last two colons before `none`) is left empty on purpose, so the address applies to whatever name the Hyper-V network adapter gets. The static address means the lab's domain controller doesn't need to be running during the install.

The lab VM uses Cloudflare's public resolver (1.1.1.1) for DNS. To use another resolver, change `nameserver=` on the GRUB line and `--nameserver` in the kickstart's `network` line (in your own copy), or change it after the install with `nmcli`.

This kickstart passes the test suite but hasn't yet been used for a real install.

### Passwords and first login

The kickstarts are public, so they use the well-known password `password` on purpose. A real password would be published too, and even a hashed password can be cracked offline. Every kickstart therefore expires that password during the install, so the first login must change it:

- **KVM guests:** the account `user` (a member of `wheel`, so it can use `sudo`) has the password `password`. The root account is locked.
- **Lab VM:** there is no regular user. The root account has the password `password`. SSH accepts root logins by key only, never by password.

**Warning for the KVM guests:** the guests accept password logins over SSH. Until the password is changed, anyone who can reach a freshly installed guest over SSH can log in as `user` with the password `password` and set their own password. Install the guests only on a network you control, and change the password as soon as the install finishes.

The lab VM isn't affected: SSH accepts keys only, and its first login is at the console. An expired password also blocks SSH logins that use a key, so log in to the lab VM first at the Hyper-V console (VMConnect), change the password, and then add your public key to `/root/.ssh/authorized_keys`.

Don't use these files unchanged for any machine that holds private data or can be reached from the internet.

### How the server answers

The `main` branch of this repository is published at `https://repositories.onezeroone.dev/ks/` a few minutes after each change. Type the URL exactly:

- A correct file name returns the kickstart.
- A wrong file name under `/ks/` returns `404 Not Found`.
- Any other wrong path, or `/ks/` with no file name, returns an HTML page instead (a redirect to onezeroone.dev, or the directory's index page). The installer then reports a kickstart parse error rather than "not found", so check the URL first when you see one.

## Running the tests

The test suite checks every kickstart in the repository: every file whose name ends in `.cfg`, in upper or lower case, including symbolic links and files in subfolders. For each one, it:

1. reads the AlmaLinux release from the `# Version : RHELn` header line, and checks it against the install sources;
2. validates the file with `ksvalidator`, treating deprecated options as errors;
3. checks each shell script section (such as `%post`) with ShellCheck;
4. checks the password policy above, and guards against bugs fixed earlier.

Together, these checks mean every kickstart must meet these rules:

- **Header and release.** The file has a `# Version : RHELn` header line, such as `# Version : RHEL10`. It has a `url` line whose URL names a release, and that release and the release in every `repo` line match the header. A URL that uses `$releasever` is accepted. Kickstarts that install only from `cdrom` or another local source fail, because the release can't be checked.
- **Valid kickstart and shell.** `ksvalidator` accepts the file with no errors or deprecations, and ShellCheck finds no problems in its `bash` or `sh` script sections.
- **Password expiry.** Every account that has a password (from `rootpw` or `user`) is expired with `chage -d 0 <account>`. That line must be a top-level command, not inside an `if`, a loop or a here-document, in a `%post` section that runs in the installed system, is run by `bash` or `sh`, and has `--erroronfail`. It must also be the last command in that section, or come after `set -e`, so a failed `chage` stops the install.
- **No other way to set a password.** No script sets a password with `chpasswd`, `passwd --stdin`, `usermod -p` or `useradd -p`. Use the `user` or `rootpw` command and `chage -d 0` instead.
- **HTTPS only.** Every `url` and `repo` source uses HTTPS.
- **The right AppStream repository.** A `repo` named `AppStream` points at an AppStream URL, not BaseOS.
- **Firewall commands that work during the install.** No script runs `firewall-offline-cmd --permanent` (there is no such option), and no `%post` runs `firewall-cmd` (the firewall service isn't running yet).
- **No duplicate settings.** There is only one `services` line, and only one `network` line without `--device`, because a later line silently replaces an earlier one.

When the suite tests the repository (with no folder argument), it then runs a self-test, `tests/self-test.sh`. The self-test proves the checks still catch the bugs they're meant to catch: it copies the real kickstarts into a temporary folder, breaks each copy in one known way, and confirms the suite fails it with the expected message. Nothing broken is ever saved in the repository. The self-test adds about 25 seconds, and it's skipped when you test another folder. To run it on its own, from the repository root:

```sh
sh tests/self-test.sh
```

Run on its own, the self-test exits 0 if every case passes, 1 if any case fails, and 2 if a case couldn't be built (for example, because a kickstart changed and a known bug can no longer be inserted). When the full suite runs it, any self-test failure makes the suite exit 1.

The tests need an Enterprise Linux (EL) 10 system, such as AlmaLinux 10, with the `pykickstart` package and the `ShellCheck` package from EPEL:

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

## License

This project is licensed under the GNU General Public License, version 2 (GPL-2.0). See [the LICENSE file](LICENSE) for the full text.

## Acknowledgements

The maintainer wrote the original kickstarts. The 2026 revision (the OZO Linux Lab kickstart, fixes, the test suite and this documentation) was made with AI assistance. Claude, an AI model by Anthropic, was used through Claude Code as a consultant coordinating AI agents: Linny (server engineering: the OZO Linux Lab kickstart, fixes, validation and the test suite), Commela (documentation), Pshelly (the PowerShell test wrapper), Contesta (test audit) and Lawra (licensing review). The maintainer directed and reviewed this work and remains responsible for it.

Please visit [One Zero One](https://onezeroone.dev) to learn more about the maintainer's other work.
