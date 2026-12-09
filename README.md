# OZO Kickstart Library

The OZO Kickstart Library is a small collection of Anaconda kickstart files for unattended AlmaLinux installs. A kickstart file answers every question the AlmaLinux installer (Anaconda) would otherwise ask, so a machine installs from start to finish without anyone at the keyboard. It's the AlmaLinux counterpart of [the OZO Preseed Library](https://github.com/onezeroone-dev/ozo-preseed-library), which does the same for Debian.

The files are examples and lab builds. Some are linked from posts on [the One Zero One website](https://onezeroone.dev); others build machines for the OZO Linux Lab. None of them is meant to build a production server as it stands. Read a file before you use it, and copy and adapt it for your own needs.

## Kickstarts

| File | Target | Purpose |
| --- | --- | --- |
| `guest.onezeroone.dev-ks.cfg` | AlmaLinux 9 KVM guest | A minimal, generic virtual machine on a Linux KVM host. It stays on AlmaLinux 9 on purpose, because blog posts on onezeroone.dev link to it. |
| `ozo-almalinux-10-guest-ks.cfg` | AlmaLinux 10 KVM guest | The same minimal guest on AlmaLinux 10, with the Extra Packages for Enterprise Linux (EPEL) repository and automatic updates. |
| `ozo-linux-lab-almalinux-10-vm.cfg` | AlmaLinux 10 Hyper-V Generation 2 VM | The OZO Linux Lab's AlmaLinux virtual machine, `ozo-lab-alma10`, with a static address, SSH by key only, automatic updates and the lab's test tools (see [What the lab VM installs](#what-the-lab-vm-installs)). |

All three use the same disk layout: Logical Volume Manager (LVM) with separate volumes for `/home`, `/srv`, `/tmp`, `/var`, `/var/log`, `/var/log/audit` and `/var/tmp`, and 4 GiB of swap. The two KVM guest kickstarts install on BIOS and UEFI guests alike: their `reqpart` line lets the installer add the partition the firmware needs (an EFI system partition for UEFI, or a 1 MiB `biosboot` partition for BIOS). The lab VM is always UEFI (Hyper-V Generation 2), so its kickstart has a fixed `/boot/efi` partition. All three run SELinux in enforcing mode and a firewall that allows SSH. Each file starts with a header that lists its hostname, network, storage and address settings.

**Warning:** every kickstart erases the disk it installs to (`clearpart --all` and `zerombr`). The lab VM kickstart stops before writing anything if `/dev/sda` is missing or smaller than 70 GiB (see [Troubleshooting](#troubleshooting)). Check which disk a kickstart will erase before you boot it. These files are provided as they are, without any warranty; see sections 11 and 12 of [the LICENSE file](LICENSE).

The lab VM kickstart passes the test suite but hasn't yet been used for a real install.

## Prerequisites

- An AlmaLinux installer for the matching release (9 or 10): an ISO image, or a network install source.
- Network access from the installer to `https://repositories.onezeroone.dev` and `https://repo.almalinux.org`, because the files install packages from the AlmaLinux mirrors. The lab VM and the AlmaLinux 10 guest also install packages from the EPEL mirrors, and the lab VM downloads from `https://zfsonlinux.org` (OpenZFS, whose `zfs-kmod` repository is served over plain HTTP) and `https://github.com` (the bats helper libraries).
- For the KVM guests: a virtual disk named `vda` of at least 22 GiB (the fixed partitions total 21,433 MiB, plus the firmware partition `reqpart` adds), on BIOS or UEFI firmware.
- For the lab VM: a Hyper-V Generation 2 VM with its OS disk at SCSI LUN 0 (at least 70 GiB; a missing or smaller disk stops the install with an error), Secure Boot off (or set to the `MicrosoftUEFICertificateAuthority` template), and the `OZO Lab NAT` virtual switch (named `OZO AD Lab NAT` on hosts set up before 5 December 2026). The full list is in the file's header.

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

The kickstart's `network` line sets the host name `ozo-lab-alma10`, so it doesn't need to be on the GRUB line.

The lab VM uses Cloudflare's public resolver (1.1.1.1) for DNS. To use another resolver, change `nameserver=` on the GRUB line and `--nameserver` in the kickstart's `network` line (in your own copy), or change it after the install with `nmcli`.

### Passwords and first login

The kickstarts are public, so they use the well-known password `password` on purpose. A real password would be published too, and even a hashed password can be cracked offline. Every kickstart therefore expires that password during the install, so the first login must change it:

- **KVM guests:** the account `user` (a member of `wheel`, so it can use `sudo`) has the password `password`. The root account is locked.
- **Lab VM:** there is no regular user. The root account has the password `password`. SSH accepts root logins by key only (`PermitRootLogin prohibit-password`), never by password.

**Warning for the KVM guests:** the guests accept password logins over SSH. Until the password is changed, anyone who can reach a freshly installed guest over SSH can log in as `user` with the password `password` and set their own password. Install the guests only on a network you control, and change the password as soon as the install finishes.

The lab VM isn't affected: SSH accepts keys only, and its first login is at the console. An expired password also blocks SSH logins that use a key, so log in to the lab VM first at the Hyper-V console (VMConnect), change the password, and then add your public key to `/root/.ssh/authorized_keys`.

Don't use these files unchanged for any machine that holds private data or can be reached from the internet.

### What the lab VM installs

The lab VM is built for testing the OZO projects, so it installs more than a base system. The install takes several minutes longer than a minimal one.

- **Host name and clock:** the host name is `ozo-lab-alma10`. The time zone is UTC, and the hardware clock is kept in UTC, because Hyper-V's virtual clock reads UTC.
- **Test tools:** `git`, `rsync`, `tar`, `acl`, `attr`, ShellCheck, `bats`, `rdiff-backup`, `rpm-build`, `rpmdevtools`, `rpmlint`, `pykickstart` (for `ksvalidator`) and `podman`, plus `joe` and `screen`. ShellCheck, `bats`, `rdiff-backup`, `rpmlint`, `joe` and `screen` come from the Extra Packages for Enterprise Linux (EPEL) repository.
- **bats helper libraries:** `bats-support`, `bats-assert` and `bats-file`, which EPEL 10 doesn't package. They're cloned from their pinned GitHub release tags into `/usr/local/lib/bats`, and linked from `/usr/lib/bats`, where `bats` looks for them. The install stops if a tag no longer points to the commit recorded in the kickstart (see [Pinned downloads](#pinned-downloads)).
- **MariaDB:** `mariadb-server`, enabled and listening on 127.0.0.1 only (set in `/etc/my.cnf.d/zz-ozo-linux-lab.cnf`). Root logs in to MariaDB through its local socket, so it has no database password.
- **OpenZFS:** from OpenZFS's kABI-tracking kmod repository (`zfs-kmod`), with the ARC (ZFS's memory cache) capped at 2 GiB in `/etc/modprobe.d/zfs.conf`, and the module loaded at boot from `/etc/modules-load.d/zfs.conf`. The repository is set up by the `zfs-release` package (version 3-0), which the install downloads from zfsonlinux.org and installs only if its SHA-256 checksum matches the one in the kickstart (see [Pinned downloads](#pinned-downloads)). The repository is served over plain HTTP, so dnf also checks the signature of its metadata (`repo_gpgcheck=1`).

  OpenZFS is licensed under the Common Development and Distribution License (CDDL), and the Linux kernel under the GNU General Public License, version 2. The two licences are generally considered incompatible within one binary, so the installed VM builds or installs the ZFS module separately. Before you share a disk image or export of an installed lab VM, check what these licences require.
- **Virtual machines:** QEMU/KVM, `libvirt` and `virt-install`, with libvirt's daemons turned on, for guests nested inside the lab VM.

Two notes for the lab VM's users:

- **ZFS test pools on files:** run `zpool labelclear -f <file>` before you delete a file used as a pool device. Labels left behind in freed space can make `blkid` see two signatures on a volume; the volume then gets no `/dev/disk/by-uuid` link, and the next boot stops in emergency mode.
- **Nested guests:** under KVM nested in Hyper-V, a guest hangs early in boot unless its processor has the TSC deadline timer turned off, for example with `virt-install --cpu host-passthrough,disable=tsc-deadline`. It's a setting for each guest; libvirt has no default for the whole host.

### Pinned downloads

The lab VM's `%post` downloads two kinds of file from outside the AlmaLinux and EPEL repositories, and checks each against a value recorded in the kickstart on 8 December 2026. The "Pinned downloads" paragraph in the file's header says the same.

| Download | Pinned to | Where the pin is in `%post` |
| --- | --- | --- |
| `zfs-release-3-0.el10.noarch.rpm`, from zfsonlinux.org | Its SHA-256 checksum | The `zfs_release=`, `curl` and `sha256sum -c` lines |
| `bats-support` v0.3.0, `bats-assert` v2.1.0 and `bats-file` v0.4.0, from GitHub | The commit each release tag pointed to | The three `clone_pinned` lines |

When upstream publishes a new `zfs-release` (or removes the old one), or moves a tag to another commit, the check fails and `%post` stops, so the install stops with an error rather than install something unchecked. A bats helper's message starts with `ozo-pin:`; a `zfs-release` mismatch is reported by `sha256sum`. `%post` logs to `/root/ks-post-chroot.log`. Like the disk guard, this hasn't yet been seen on a real install.

To update a pin in your own copy:

1. **zfs-release:** download the new package and check it before you trust it, for example that its signing keys' fingerprints match the ones in the OpenZFS documentation. Then get its checksum with `sha256sum <file>`, and replace the file name and the checksum in `%post`. Keep the download-then-check steps: installing the package straight from its URL with `dnf install https://…` skips every check, and the tests fail it (see [What the tests check](#what-the-tests-check)).
2. **bats helpers:** find the commit a tag points to now, for example:

   ```sh
   git ls-remote https://github.com/bats-core/bats-assert.git 'refs/tags/v2.1.0*'
   ```

   For an annotated tag, use the commit on the line that ends in `^{}`. Find out why the tag moved before you trust it, then replace the commit (or, for a new release, the tag and the commit) in that `clone_pinned` line.
3. Update the date in the header's "Pinned downloads" paragraph and in the comments beside the pins, and run the tests.

### Automatic updates

The lab VM installs every update automatically, once a day, with DNF Automatic (`dnf-automatic`): all updates, not only security updates. It never restarts by itself: a new kernel takes effect the next time the VM is turned off and on, which in the lab happens often enough. The settings are in `/etc/dnf/automatic.conf` (`apply_updates = yes`, `upgrade_type = default` and `reboot = never`), and `dnf-automatic.timer` runs it daily.

The AlmaLinux 10 guest also installs updates daily: it turns on `apply_updates` in the package's own `/etc/dnf/automatic.conf` and enables `dnf-automatic.timer`. The AlmaLinux 9 guest installs `dnf-automatic` but doesn't turn it on.

**ZFS and new kernels:** ZFS's kernel module must match the kernel it runs on. The lab VM uses OpenZFS's kABI-tracking kmod packages, whose module also works with later kernels of the same minor release. The first kernel of a new minor release (for example, AlmaLinux 10.3 to 10.4) can arrive before a module built for it, and DNF Automatic installs it unattended; after the next restart, the VM runs the new kernel without ZFS and the pools don't import. No data is lost: older kernels stay installed, so choose the previous kernel in the GRUB menu and wait for a rebuilt module. To avoid the gap, switch to OpenZFS's DKMS repository (`zfs`) and install `kernel-devel`, so the module is rebuilt for every new kernel. If you switch, also turn on the metadata signature check for that repository yourself with `dnf config-manager --save --setopt=zfs.repo_gpgcheck=1`, as the kickstart does for `zfs-kmod`, because the tests don't check it for `zfs`. Keep a Hyper-V checkpoint to fall back on.

### Troubleshooting

- **The lab VM install stops with an error before anything is written.** The disk guard found that `/dev/sda` is missing or smaller than 70 GiB, which usually means the disks were detected in a different order. Nothing was written. The guard's message starts with `ozo-disk-guard:`. Turn off the VM and check that the OS disk is at SCSI LUN 0. The kickstart hasn't yet been used for a real install, so nobody has yet seen whether Anaconda's error dialog shows the guard's message.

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

A full run, with the self-test, takes about three minutes.

To test the kickstarts in another folder instead, without the self-test, pass that folder as an argument. A lab file there needs its own entry in `LAB_PINS` too (see [What the tests check](#what-the-tests-check)). On an EL host, the argument is a Linux path:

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
- **Pinned requirements (lab files).** A lab file's required values are listed under its file name in `LAB_PINS` in `tests/kscheck.py`. For the lab VM, they are the static address 172.16.1.3, netmask 255.255.255.0, gateway 172.16.1.1 and name server 1.1.1.1, in the header fields, in the single static `network` line and in every `ip=` and `nameserver=` on the header's boot lines; the host name `ozo-lab-alma10`, in the header's Hostname field and the `network` line's `--hostname`; and the disk `sda`, in the header's Storage line, `ignoredisk --only-use`, `clearpart --drives`, every `--ondisk` and `bootloader --boot-drive`. A change to one of these fails even when it's made consistently everywhere in the file. A lab file is one whose file name or header URL starts with `ozo-linux-lab-`, or whose first header line names the OZO Linux Lab. A lab file with no entry in `LAB_PINS` fails, including when you test another folder, so a renamed copy can't drop the requirements; the SSH and update checks still apply to it. Other files need no entry.
- **Password expiry.** Every account that has a password (from `rootpw` or `user`) is expired with `chage -d 0 <account>`; `-d0`, `--lastday 0` and `--lastday=0` count too. That command must be at the top level: not inside an `if`, a loop or a here-document, not negated with `!`, not run in the background, and not joined to another command with `&&`, `||` or `|`. It must be in a `%post` section that runs in the installed system, is run by `bash` or `sh`, and has `--erroronfail`, and it must either be the last command or come after a top-level `set -e` (forms such as `set -x -e` and `set -euo pipefail` count), so a failed `chage` stops the install; `set -- -e` doesn't count as `set -e`. Before it, nothing turns `set -e` off (`set +e`, `set +o errexit` or `command set +e`, at any depth), and no `exit`, `return`, `logout` or `exec` ends the script. After it, in the same section and in any later `%post` section, no command changes a password or its ageing (`passwd`, `chage`, `chpasswd`, `chgpasswd`, `usermod`, `useradd`, `newusers`, `lpasswd`, `lchage`, `lusermod`, `pwconv`, `pwunconv`, `vipw` or `pwck`, including through a wrapper such as `sudo` or `chroot`), touches `/etc/shadow` or `/etc/gshadow`, or runs code the checks can't read (such as `sh`, `bash`, `eval`, `source`, `su`, `xargs`, `python` or `perl`). A later section that isn't a shell script, or can't be followed, fails.
- **No other way to set a password.** No script sets, removes or unlocks a password with `chpasswd`, `newusers`, `passwd --stdin`, `passwd -d`, `passwd -u`, `useradd -p`, `usermod -p` or `usermod -U` (or their long forms), whether written with a full path or with the flag's value attached. Use the `user` or `rootpw` command and `chage -d 0` instead.
- **HTTPS only.** Every `url` and `repo` source uses HTTPS.
- **The right AppStream repository.** A `repo` named `AppStream` points at an AppStream URL, not BaseOS.
- **Published URL.** The header URL is the file's published URL, `https://repositories.onezeroone.dev/ks/` followed by the file name, and every `inst.ks=` in the header matches it.
- **Shell script sections (lab files).** Every script section in a lab file must be run by `bash` or `sh`. Another interpreter fails, because the SSH and update checks can't read it. Those checks' "no other command may" rules apply only to shell sections.
- **Disk guard (lab files).** The header names the disk and its minimum size, as in `# OS disk : /dev/sda, at least 70 GiB`, and the minimum may not be smaller than the partition layout, which for the lab VM is 71,256 MiB. A `%pre --erroronfail` section, run by `sh`, reads the disk's size from `/sys/block/sda/size`; run against a simulated `/sys`, it must stop for a missing disk, a 10 GiB disk and a disk one sector under the minimum, and let a disk of the minimum size through. The guard runs in a sandbox: as the user `nobody` when the suite runs as root, with an empty environment, a minimal `PATH`, a 10-second limit and, where `unshare` works, no network. It may use only `logger`, the shell's built-ins and `cat`, `cut`, `expr`, `grep`, `head`, `sed`, `tail`, `tr` and `wc`, called by name. A command named by its path, or worked out at run time, fails without running the guard. A command the shell reports as not found fails, even if `|| true` hides its exit code 127. A guard that waits instead of exiting fails. The guard stops the install by exiting, not by waiting, because Anaconda stops on a failed `%pre --erroronfail` before it writes anything, and shows an error; the debian-installer carries on after a failed command, so the OZO Preseed Library's guard waits instead.
- **SSH by key only (lab files).** A `%post` writes an SSH drop-in with `cat > /etc/ssh/sshd_config.d/<name>.conf <<'EOF'` (a quoted delimiter, and `>` rather than `>>`), with a name that sorts before `50-redhat.conf`, so sshd reads it first. The drop-in sets `PermitRootLogin prohibit-password` (or its old name `without-password`, or `no`), `PasswordAuthentication no` and `KbdInteractiveAuthentication no`. `ChallengeResponseAuthentication` counts as `KbdInteractiveAuthentication`, and as in sshd, the first value set wins. `Match` and `Include` fail. No other command names `/etc/ssh` or `sshd_config`, except `chmod`, `chown` or `restorecon` of the drop-in and `mkdir` of `sshd_config.d`, and `rootpw --allow-ssh` fails.
- **Automatic updates.** No kickstart sets DNF Automatic's `reboot` to `when-changed` or `when-needed`. For the lab VM, `dnf-automatic` is in `%packages`, and `/etc/dnf/automatic.conf` is written exactly once, with a quoted here-document, setting `apply_updates` on, `upgrade_type = default` and `reboot = never`, with no key set twice and no `exclude` in `[base]`. A top-level, unconditional `systemctl enable dnf-automatic.timer` (or `dnf-automatic-install.timer`, or `services --enabled`) turns it on. Enabling the download-only or notify-only timer fails, as does disabling it with `services --disabled`, and so does any other command that names DNF Automatic or its configuration file.
- **Lab tooling (lab files).** The `timezone` line has `--utc`, so the hardware clock is read as UTC. Package names count with an architecture or version attached (such as `zfs.x86_64` or `mariadb-server-10.11.19`), and a script's `dnf` or `yum` counts with any subcommand that installs (such as `install`, `localinstall`, `reinstall` or `upgrade`).
  - **MariaDB.** If the file installs `mariadb-server` (in `%packages`, or with `dnf` or `yum` in a script), the top-level `cat > /etc/my.cnf.d/<name>.cnf <<'EOF'` writes (a quoted delimiter, and `>` rather than `>>`) leave `bind-address` set to `127.0.0.1`, `localhost` or `::1`. The checks read those files as MariaDB does: in file-name order, only in the option groups the server reads (`[mysqld]`, `[server]`, `[mariadb]`, `[mariadbd]`, `[client-server]` and `[galera]`), with the last value winning. The option counts in any of MariaDB's spellings: `bind_address`, a `loose-` prefix, or an unambiguous abbreviation such as `bind=`. A setting under `[client]` doesn't count, and a localhost address in a versioned group (such as `[mariadb-11.4]`) counts only for the series AlmaLinux 10 ships, 10.11, because the server ignores other series' groups. Otherwise the message starts with `mariadb: mariadb-server is installed, but`.
  - **ZFS.** If the file installs `zfs`, `zfs-dkms` or `kmod-zfs` (in `%packages`, or with `dnf` or `yum` in a script), the top-level `cat > /etc/modprobe.d/<name>.conf <<'EOF'` writes, read in file-name order as modprobe does, leave `options zfs zfs_arc_max=` at least 64 MiB (67,108,864 bytes) as the last value, because OpenZFS ignores a smaller cap; and a `cat > /etc/modules-load.d/<name>.conf <<'EOF'` lists `zfs`, so the module loads in time to import the pools. A `zfs.zfs_arc_max=` on the kernel command line (the `bootloader` line or a script) overrides `modprobe.d`, so it must also be at least 64 MiB.
  - **Which writes count.** A later write to the same file replaces an earlier one. A write to one of these folders that appends, uses an unquoted delimiter, or isn't at the top level (it's inside an `if`, a loop or a function, or joined with `&&`, `||` or `|`, so it may not run) fails, because the checks can't vouch for what lands in the file.
- **Pinned downloads (lab files).** Downloads from outside the distribution's signed repositories are checked (see [Pinned downloads](#pinned-downloads)). These messages start with `pin:`.
  - No `dnf` or `yum` install subcommand, and no `rpm` command (including `rpm --import`), is given a URL (`http://`, `https://` or `ftp://`), because neither checks the signature of a package given that way.
  - Every package file that `dnf`, `yum` or `rpm` installs (any `.rpm` path, or a file that `curl` or `wget` downloaded) is checked first by a top-level `echo '<sha256>  <path>' | sha256sum -c` of that path, after the download, with `set -e` in effect. The install itself must be at the top level too.
  - When a script enables the `zfs-kmod` repository, a top-level `dnf config-manager --save --setopt=zfs-kmod.repo_gpgcheck=1` follows before the next install, because the repository's metadata comes over plain HTTP.
  - Nothing turns a signature check off: no `--nogpgcheck`, and no `gpgcheck` or `repo_gpgcheck` set to `0`, `false`, `no`, `off` or `disabled`, in a command or a here-document.
  - Every `git clone` is inside a single `clone_pinned` function, called at the top level as `clone_pinned <name> <tag> <commit>` with a full 40-character commit hash. The function compares `git rev-parse HEAD` with the commit in an `if`, and its branch then runs a failing command (`false`, or `exit` or `return` with a non-zero status), so a moved tag stops `%post`.
- **Firewall commands that work during the install.** No script runs `firewall-offline-cmd --permanent` (there is no such option), and no `%post` runs `firewall-cmd` (the firewall service isn't running yet).
- **No duplicate settings.** There is only one `services` line, and only one `network` line without `--device`, because a later line silently replaces an earlier one.
- **BIOS and UEFI (guests).** A kickstart that isn't a lab file and has its own partitions (rather than `autopart`) has a `reqpart` line, and no fixed `/boot/efi`, `efi` or `biosboot` partition, so it installs on BIOS and UEFI guests alike. `virt-install` makes BIOS guests unless asked for UEFI, and a fixed `/boot/efi` partition stops a BIOS install with the error "needs a 1MiB biosboot partition"; a fixed `biosboot` partition stops a UEFI install in the same way.

### The self-test

When the suite tests the repository (with no folder argument), it then runs a self-test, `tests/self-test.sh`, with 200 cases. The self-test proves the checks still catch the bugs they're meant to catch: it copies the real kickstarts into a temporary folder, breaks each copy in one known way, and confirms the suite fails it with the expected message. Nothing broken is ever saved in the repository. It's skipped when you test another folder. To run it on its own, from the repository root:

```sh
sh tests/self-test.sh
```

Run on its own, the self-test exits 0 if every case passes, 1 if any case fails, and 2 if a case couldn't be built (for example, because a kickstart changed and a known bug can no longer be inserted). When the full suite runs it, any self-test failure makes the suite exit 1.

### Known limits

The checks are heuristics against honest mistakes. They aren't a full shell parser, and they aren't protection against hostile input: someone who sets out to hide a change can get past them. Passing them doesn't prove a kickstart is safe. They don't follow:

- paths held in variables, a `cd` followed by a relative path, or a copy into a folder (such as `cp x /etc/dnf/`);
- functions defined and then called, such as one defined before the `chage` and called after it;
- code run after the `chage` through `find -exec sh -c`, `awk`'s `system()`, `chroot / <<EOF`, or a background job started before or after the `chage`;
- commands that end the install early inside `%post`, such as `kill` or `reboot`;
- files installed by packages that a `%post` installs;
- excludes set in `/etc/dnf/dnf.conf`, or SSH options set through `OPTIONS` in `/etc/sysconfig/sshd`;
- `case` inside `$(...)`, arithmetic such as `(( a << 2 ))`, process substitution and arrays, which either fail closed or are misread;
- the shell's rule that `set -e` is ignored inside functions and conditions;
- variables expanded inside an unquoted here-document, which is why the checked writes must use a quoted delimiter;
- a disk guard command whose "not found" message is hidden with `2>/dev/null`;
- a disk guard that sets its own `PATH` (`PATH=...`) or runs `command -p`, either of which can reach commands outside the sandbox's minimal `PATH`;
- files in `/etc/my.cnf.d` or `/etc/modprobe.d` written or changed by anything other than a top-level `cat > <<'EOF'`, such as `sed -i`, `cp` or `tee`, which the checks don't read (appends, unquoted here-documents and writes that aren't at the top level fail instead);
- MariaDB settings in `/etc/my.cnf` itself, or `my.cnf.d` and `modprobe.d` files written outside the kickstart's scripts (for example by a package);
- the `zfs-kmod` repository enabled by editing `zfs.repo` with `sed`, by a hand-written `.repo` file, or for one command with `dnf install --enablerepo=zfs-kmod`, none of which the `repo_gpgcheck` check sees as enabling it;
- the DKMS repository (`zfs`), which the `repo_gpgcheck` check doesn't cover: it requires `repo_gpgcheck=1` only for `zfs-kmod`;
- a hash check in any form other than `echo '<sha256>  <path>' | sha256sum -c`, which fails instead.

Also:

- The checks require a pin but don't check its value: any 64-character SHA-256 checksum or 40-character commit passes, so a wrong one is caught only at install time.
- `clone_pinned`'s failing command is accepted anywhere in the `if`'s branch, including in an `else` on its own line, where it wouldn't run when the commit differs.
- The ARC cap isn't compared with the VM's memory or with `zfs_arc_min`.
- The MariaDB series is set in `MARIADB_SERIES` in `tests/kscheck.py` (10.11); update it when AlmaLinux ships another series.
- The header's Hostname, IP, GATEWAY, SUBNET MASK and NAMESERVER fields are compared by their first word only, so a Hostname field of `ozo-lab-alma10 (lab VM)` passes.
- The disk guard hasn't yet run on a real install, so it isn't yet confirmed that Anaconda's error dialog shows the guard's message.
- The suite runs each disk guard in a sandbox built to catch mistakes, not to contain hostile code, so test only files you'd be willing to run.

## License

Copyright (C) 2025-2026 Andy Lievertz

This project is licensed under the GNU General Public License, version 2 only (GPL-2.0-only). See [the LICENSE file](LICENSE) for the full text.

## Acknowledgements

The maintainer wrote the original kickstarts. The 2026 revision (the OZO Linux Lab kickstart, fixes, the test suite and this documentation) was made with AI assistance: Claude, an AI model by Anthropic, used through Claude Code. Claude worked as a consultant and as the agents the consultant coordinated, each given its own instructions: Linny (server engineering: the OZO Linux Lab kickstart and its test tooling, pinned downloads, fixes, validation and the test suite), Pshelly (the PowerShell test wrapper), Commela (documentation), Lawra (licensing review), Contesta (test audit) and PaulBlart (supply-chain security review). The maintainer directed and reviewed this work and remains responsible for it.

Please visit [One Zero One](https://onezeroone.dev) to learn more about the maintainer's other work.
