# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **Test command.** From PowerShell in the repo root: `wsl.exe -d AlmaLinux-10 -u root --cd (Get-Location).Path -- sh tests/run-tests.sh`. Inside an EL shell, from the repo root: `sh tests/run-tests.sh` (optional argument: a directory of `*.cfg` files to test instead). Exit 0 means all checks passed, 1 means a check failed, 2 means a tool is missing. It discovers every `*.cfg` and takes the version from the `# Version : RHELn` header. It runs ksvalidator, shellcheck and the D2/D3 password policy, and guards against today's bugs. **Verified** (2026-12-04, Contesta's official run): exit 0 on the repo. On the pre-fix files it exits 1: 30 failures for all six HEAD~1 kickstarts, 12 for the two guests at HEAD. Linny's earlier "21" was a different selection of files. Contesta's verdict, round 1: green and sound, with coverage gaps that Linny then closed. **Round 2 (2026-12-04): green and sound.** Exit 0 on stable files, self-test 44/44, h01–h10 closed, and every check's self-test cases go red when that check is removed. Remaining notes are in STATUS.md. Take official runs only while nobody is editing `tests/`: three runs today hit half-written scripts. Wrapper: `pwsh tests/run-tests.ps1` (Pshelly), with optional `-Path <Windows folder>`; exit 2 also covers a missing WSL, distro or folder.
- **Current state (2026-12-08):** `pwsh tests/run-tests.ps1` exit 0, self-test **169/169** (new: l01-l08 and p20 for the lab tooling rules, `check_lab_tooling` in `kscheck.py`: `timezone --utc`, a localhost `bind-address` whenever `mariadb-server` is installed, and an ARC cap in `/etc/modprobe.d` plus `zfs` in `/etc/modules-load.d` whenever ZFS is installed; a09 and p17 now match the longer `services` line), about 175 s. Linny's run; Contesta hasn't audited the new cases. **Verified** 2026-12-08.
- **State after D19 (2026-12-08):** exit 0, self-test **171/171** (new n14, n15: the lab host name `ozo-lab-alma10` is pinned in `LAB_PINS` and checked on the `network` line and the header). A nested install confirmed `network --hostname` sets it (`hostname`, `hostnamectl --static`, `/etc/hostname`); `/etc/hosts` doesn't list it, and EL resolves its own name through `nss-myhostname`. **Verified**.
- **Nested test install of the lab kickstart** (Linny, 2026-12-08; recipe in the lab improvements plan, "Results 2026-12-08"): on `ozo-lab-alma10`, serve a copy of the committed file over HTTP on `192.168.122.1` (open the port in firewalld's `libvirt` zone for the run), change only its `network` line to the 192.168.122.0/24 default network, and install with `virt-install --location https://repo.almalinux.org/almalinux/10/BaseOS/x86_64/os/ --cpu host-passthrough,disable=tsc-deadline --boot uefi,firmware.feature0.name=secure-boot,firmware.feature0.enabled=no` and the OS disk on virtio-scsi (so it's `sda` for the guard). To log in, the copy needs a test key and `chage -d -1 root`, because the file expires root's password. About 11 minutes. Serial logs must go under `/var/log/libvirt/qemu/` (qemu can't write to `/root`). **Verified**.
- **Current state (2026-12-07):** `pwsh tests/run-tests.ps1` exit 0, self-test **160/160** (new: f01-f05, p19 for the `reqpart` rule, D17), 3 kickstarts, about 150 s (Linny's run; Contesta hasn't audited the new cases). Against the pre-D17 guests the suite exits 1 with 4 `firmware:` failures (2 per guest). **Verified** 2026-12-07.
- **State on 2026-12-05:** `pwsh tests/run-tests.ps1` exit 0, self-test **154/154**, 3 kickstarts, about 140 s (Contesta's final official run: 138.8 s, verdict green and sound, fit to report at merge). The 2026-12-04 history follows.
- **Self-test** (`tests/self-test.sh`, Linny, 2026-12-04): 44 cases (154 since 2026-12-05). Each builds a broken copy of a real kickstart in `mktemp -d` and asserts the exit code **and** the expected FAIL message; a substitution that doesn't apply aborts with exit 2. No broken `.cfg` is ever committed, because the server would publish it. `run-tests.sh` with **no folder argument** runs it too; with a folder (or `-Path`) it doesn't. It takes about 25 s. **Verified**: exit 0.
- Policy rules enforced since 2026-12-04:
  - `chage -d 0 <name>` must be a top-level command in a bash/sh chroot `%post` that has `--erroronfail`, and either be the last command or come after `set -e`.
  - `chpasswd`, `passwd --stdin`, `usermod -p` and `useradd -p` fail outright.
  - Every kickstart needs a `url` with a release, and every `repo` must match the `# Version` header, so `cdrom`-only kickstarts fail by design.
  - Discovery includes `*.CFG` and symlinks.

  The nesting and here-document handling in `kscheck.py` is a heuristic, not a shell parser. **Verified** (self-test).

  Since 2026-12-05 (parity with ozo-preseed-library), `kscheck.py` has a tokenizer (`lex`/`split`) that fails closed (`parse: can't follow`). It also has:
  - lab pins keyed by file name (`LAB_PINS`; a lab file with no entry fails);
  - SSH drop-in, automatic-update and disk-guard checks for lab files;
  - eval, source, `.`, alias and trap failing anywhere;
  - LF and header-URL checks.

  The full rule list and the known limits are in the root README's "What the tests check". The checks guard against honest mistakes, not hostile input (D15).
- `.gitattributes` forces LF for `tests/**` and `*.cfg` (the index was already LF). Without it, `autocrlf=true` checks the shell script out with CRLF, which breaks `sh` in WSL. **Verified**.
- Validation environment: WSL distro `AlmaLinux-10` (10.3) with `pykickstart-3.52.13-1.el10.alma.1`, `epel-release` and `ShellCheck-0.10.0-3.el10_0`. Run as root from Windows with no account: `wsl.exe -d AlmaLinux-10 -u root -- <cmd>`. The repo is at `/mnt/c/Users/aliev/Git/Orchestrator/ozo-kickstart-library`. Run it from PowerShell, because Git Bash mangles `/mnt/...` paths. The distro has no `git`. **Verified** (2026-12-04).
- Checks: `ksvalidator -e -v RHEL9 guest.onezeroone.dev-ks.cfg`, and `-v RHEL10` for the other two. `-e` treats deprecations as errors. Then extract each `%post` with pykickstart's parser and run `shellcheck -s bash` on it. All exit 0 as of 2026-12-04. **Verified**.
- The PyPI pykickstart (3.78) differs from EL's (3.52); use the EL package for real results. **Verified** (versions).

## Architecture and key facts

- The repo is public: an anonymous HTTPS request to its GitHub page returned 200 on 2026-12-04. **Verified**.
- **`main` is live.** The repo is cloned to a live web server on a short interval, so changes merged and pushed to `main` are publicly served within a few minutes, at `https://repositories.onezeroone.dev/ks/<file>`. **Verified**: stated by the human, 2026-12-04.
- Server behaviour: an existing file returns 200 `text/plain`. A wrong file name inside `/ks/` returns 404. Any other wrong path is redirected (302) to `https://onezeroone.dev/`. `/ks/` itself serves the repo's `index.html`, so `tests/` is publicly readable too. A typo in `inst.ks=` can therefore make Anaconda parse HTML and report a confusing parse error. **Verified** by curl, 2026-12-04; Anaconda's reaction **Inferred**.
- Some kickstarts are examples referenced in blog posts on onezeroone.dev; others are for lab setups with no private or sensitive data. Renaming or removing a file can break a blog link. **Verified**: stated by the human, 2026-12-04.
- Licence GPL-2.0, the same text as every other OZO repo (LICENSE copied from ozo-virt-install on 2026-12-04, replacing a GPL-3.0 LICENSE added by mistake; D8). The warranty sections are 11 and 12. **Verified**: LICENSE.
- Files and targets (as of 2026-12-04; the `za-*` files were removed, D4): **Verified**
  - `guest.onezeroone.dev-ks.cfg`: AlmaLinux 9 KVM guest, DHCP, hostname `almalinux`, `qemu-guest-agent`, root locked, `user` expired.
  - `ozo-almalinux-10-guest-ks.cfg`: AlmaLinux 10 KVM guest, DHCP, EPEL + `dnf-automatic` with `apply_updates = yes`, root locked, `user` expired.
  - `ozo-linux-lab-almalinux-10-vm.cfg`: AlmaLinux 10 Hyper-V Gen 2 VM for the OZO Linux Lab (D5). `ignoredisk --only-use=sda` leaves the ZFS data disks alone. `hyperv-daemons`, static 172.16.1.3, root expired, key-only SSH drop-in `/etc/ssh/sshd_config.d/10-ozo-linux-lab.conf`, `reboot --eject`, needs a disk of at least 70 GiB. Since 2026-12-05 it has two more features:
    - a `%pre --erroronfail` disk guard that aborts if `sda` is missing or under 146800640 sectors (70 GiB; the layout needs 71,256 MiB) (D14);
    - dnf-automatic applying all updates daily with `reboot = never` via `dnf-automatic.timer` (D13). The header documents the GRUB line to install it.
- All use the same LVM layout (separate `/var`, `/var/log`, `/var/log/audit`, `/tmp`, `/var/tmp`, `/home`, `/srv`, 4 GiB swap), SELinux enforcing, firewalld with SSH, chrony, `clearpart --all` and `zerombr`. **Verified**.
- Installing the lab VM with the DC off: the installer fetches the kickstart before reading its `network` line, so the GRUB line needs `ip=172.16.1.3::172.16.1.1:255.255.255.0:::none nameserver=1.1.1.1` as well as `inst.ks=`. The empty interface field makes NetworkManager's initrd parser build a connection that isn't bound to an interface name. **Inferred** from NetworkManager source (`nmi-cmdline-reader.c`); not run.
- An expired password also blocks SSH key logins (PAM forces the change), so the lab VM's first root login must be at the console. **Inferred** (Linny).
- `ozo-virt-install` passes `inst.ks=<URL>` and the network via `ip=`; these kickstarts use DHCP or their own static `network` lines. **Verified**: both repos.

## Pitfalls and fixes

- **Dictionary passwords are intentional** (D2), and each one is expired with `chage -d 0` in `%post` (D3). Put `chage` where its failure is noticed: in a `%post` without `set -e`, only the last command's exit status reaches `--erroronfail`. **Verified**: file text.
- Two `network` lines without `--device` make ksvalidator fail: "A network device with the name  has already been defined." Use one line. **Verified** (2026-12-04).
- When `services` appears twice, the last line wins (shown by ksflatten). **Verified**.
- `firewall-offline-cmd` has no `--permanent` option. Prefer the kickstart `firewall --remove-service=` option, which Anaconda applies offline. **Inferred** from the firewalld v2.4.3 source.
- `hyperv-daemons` and `qemu-guest-agent` are in **AppStream**, not BaseOS, on EL9 and EL10. A `repo --name=AppStream` that points at BaseOS (the old bug, fixed 2026-12-04) makes them uninstallable. **Verified**: repo listings.
- `ozo-almalinux-10-guest-ks.cfg` `%post` still has no `set -e`, so EPEL or dnf failures don't stop the install. **Verified** (text). Open for the human.
- Fixed 2026-12-04 in the guest files: HTTP to HTTPS `url`, open-vm-tools to qemu-guest-agent, `--asprimary` dropped (they have EFI partitions, so GPT; **Inferred**), mismatched header comments.
- **A fixed `part /boot/efi` makes a kickstart UEFI-only.** On a BIOS guest (virt-install 5.1's default) Anaconda stops at "Installation Destination: needs a 1MiB biosboot partition" (EL9/EL10 default to GPT on BIOS too). `reqpart` adds whichever the firmware needs; pykickstart exposes it as `handler.reqpart.reqpart`. It can't be combined with `autopart`. Fixed in both guests 2026-12-07 (D17). **Verified**: the failure live on 2026-12-06 (ozo-virt-install's lab test); the fix, see ozo-virt-install's KNOWLEDGE.md and STATUS.md for the 2026-12-07 live installs.

- **EL10 uses dnf 4, not dnf5.** AlmaLinux 10.3 ships `dnf-4.20.0` and `dnf-automatic-4.20.0`. The config is `/etc/dnf/automatic.conf`, `[commands]` `apply_updates`, `upgrade_type` and `reboot` (`never`, `when-changed` or `when-needed`). `dnf-automatic.timer` follows the config; `-download.timer` runs `--no-installupdates`. **Verified** 2026-12-05 (Linny loaded the config through the RPM's `AutomaticConfig` class).
- **ZFS with automatic kernel updates:** a kABI-tracking zfs kmod may not load on a new minor-release kernel (10.3 → 10.4) until OpenZFS rebuilds it, so the pools don't import. No data is lost: boot the previous kernel from GRUB. Prefer the DKMS ZFS packages (they need kernel-devel and gcc). **Inferred** (Linny, 2026-12-05). Whether an OpenZFS EL10 kmod repo exists isn't verified.
- **libvirt's `default` network starts on first use, not at boot**, with the modular daemons: after a restart of `ozo-lab-alma10`, `virbr0` didn't exist (a server bound to 192.168.122.1 failed with "Cannot assign requested address") until a `virsh` call activated `virtnetworkd`, which then autostarted the network. `virt-install` does that itself. **Verified** 2026-12-08.
- **virtio-scsi disk names can change between the installer and the installed system:** in the nested test the 80 GiB OS disk was `sda` in Anaconda (the guard passed) and `sdc` after the first boot. The layout mounts by UUID, so nothing broke. Hyper-V's SCSI LUN order hasn't shown this. **Verified** 2026-12-08 (nested only).
- **Stale ZFS labels stop the boot:** a file vdev deleted without `zpool labelclear` left labels in `/var/tmp`'s freed blocks on the lab VM; `blkid` then saw `xfs` and `zfs_member`, udev made no by-uuid link, and the boot stopped in emergency mode. Details in `claude/labs/ozo-linux-lab.md`. **Verified** 2026-12-08.
- **EL10 openssh-server** ships `40-redhat-crypto-policies.conf` and `50-redhat.conf` in `sshd_config.d`, so the lab drop-in (`10-…`) is read first. `rootpw --allow-ssh` (new in RHEL 10) makes Anaconda add its own PermitRootLogin yes drop-in, so the suite fails it. **Verified** from the RPM, 2026-12-05.

## Developed expertise

- A kickstart in a public repo is a published credential set if it contains passwords, hashed or not; hashes can be cracked offline. Prefer locked accounts with `sshkey`. **Inferred** from standard practice.

## Hypotheses to test

- The lab VM's OS disk (LUN 0) is always `sda` in the installer, and `reboot --eject` ejects the Hyper-V ISO. **Hypothesis**: check at the first install.
- Anaconda's error dialog for a failed `%pre --erroronfail` shows the guard's `ozo-disk-guard:` message. **Hypothesis** (the header comments state it as fact; soften them if the install shows otherwise).
