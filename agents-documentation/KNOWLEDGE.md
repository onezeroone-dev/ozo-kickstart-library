# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **Test command.** From PowerShell in the repo root: `wsl.exe -d AlmaLinux-10 -u root --cd (Get-Location).Path -- sh tests/run-tests.sh`. Inside an EL shell, from the repo root: `sh tests/run-tests.sh` (optional argument: a directory of `*.cfg` files to test instead). Exit 0 means all checks passed, 1 means a check failed, 2 means a tool is missing. It discovers every `*.cfg` and takes the version from the `# Version : RHELn` header. It runs ksvalidator, shellcheck and the D2/D3 password policy, and guards against today's bugs. **Verified** (2026-12-04, Contesta's official run): exit 0 on the repo. On the pre-fix files it exits 1: 30 failures for all six HEAD~1 kickstarts, 12 for the two guests at HEAD. Linny's earlier "21" was a different selection of files. Contesta's verdict, round 1: green and sound, with coverage gaps that Linny then closed. **Round 2 (2026-12-04): green and sound.** Exit 0 on stable files, self-test 44/44, h01–h10 closed, and every check's self-test cases go red when that check is removed. Remaining notes are in STATUS.md. Take official runs only while nobody is editing `tests/`: three runs today hit half-written scripts. Wrapper: `pwsh tests/run-tests.ps1` (Pshelly), with optional `-Path <Windows folder>`; exit 2 also covers a missing WSL, distro or folder.
- **Self-test** (`tests/self-test.sh`, Linny, 2026-12-04): 44 cases. Each builds a broken copy of a real kickstart in `mktemp -d` and asserts the exit code **and** the expected FAIL message; a substitution that doesn't apply aborts with exit 2. No broken `.cfg` is ever committed, because the server would publish it. `run-tests.sh` with **no folder argument** runs it too; with a folder (or `-Path`) it doesn't. It takes about 25 s. **Verified**: exit 0.
- Policy rules enforced since 2026-12-04:
  - `chage -d 0 <name>` must be a top-level command in a bash/sh chroot `%post` that has `--erroronfail`, and either be the last command or come after `set -e`.
  - `chpasswd`, `passwd --stdin`, `usermod -p` and `useradd -p` fail outright.
  - Every kickstart needs a `url` with a release, and every `repo` must match the `# Version` header, so `cdrom`-only kickstarts fail by design.
  - Discovery includes `*.CFG` and symlinks.

  The nesting and here-document handling in `kscheck.py` is a heuristic, not a shell parser. **Verified** (self-test).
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
  - `ozo-linux-lab-almalinux-10-vm.cfg`: AlmaLinux 10 Hyper-V Gen 2 VM for the OZO Linux Lab (D5). `ignoredisk --only-use=sda` leaves the ZFS data disks alone. `hyperv-daemons`, static 172.16.1.3, root expired, key-only SSH drop-in `/etc/ssh/sshd_config.d/10-ozo-linux-lab.conf`, `reboot --eject`, needs a disk of at least 70 GiB. The header documents the GRUB line to install it.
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

## Developed expertise

- A kickstart in a public repo is a published credential set if it contains passwords, hashed or not; hashes can be cracked offline. Prefer locked accounts with `sshkey`. **Inferred** from standard practice.

## Hypotheses to test

- The lab VM's OS disk (LUN 0) is always `sda` in the installer, and `reboot --eject` ejects the Hyper-V ISO. **Hypothesis**: check at the first install.
