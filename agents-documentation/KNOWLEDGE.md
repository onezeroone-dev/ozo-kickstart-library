# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **No automated tests exist.** There is no test command yet; PLAN.md M4 proposes one. **Verified** (2026-12-04): no test files.
- Validation tool: `ksvalidator` from `pykickstart` (`dnf install pykickstart` on EL/Fedora, `pip install pykickstart` elsewhere), run as `ksvalidator -v RHEL9 file.cfg` or `-v RHEL10`. Not installed on the Windows workstation or its WSL Debian 13 instance. **Verified** (2026-12-04) for the absence; usage from pykickstart docs.

## Architecture and key facts

- The repo is public: an anonymous HTTPS request to its GitHub page returned 200 on 2026-12-04. **Verified**.
- **`main` is live.** The repo is cloned to a live web server on a short interval, so changes merged and pushed to `main` are publicly served within a few minutes. **Verified**: stated by the human, 2026-12-04.
- Some kickstarts are examples referenced in blog posts on onezeroone.dev; others are for lab setups with no private or sensitive data. Renaming or removing a file can break a blog link. **Verified**: stated by the human, 2026-12-04.
- Licence GPL-3.0. **Verified**: LICENSE.
- Files and targets (from their header comments and `url` lines): **Verified**
  - `guest.onezeroone.dev-ks.cfg`: AlmaLinux 9 KVM guest, DHCP, VG `almalinux` (header says `guestvg`).
  - `ozo-almalinux-10-guest-ks.cfg`: AlmaLinux 10 KVM guest, DHCP, EPEL + `dnf-automatic` with `apply_updates = yes`.
  - `za-k8s-control-ks.cfg`, `za-k8s-w02-ks.cfg`: AlmaLinux 9.5, static IPs, OpenSCAP CIS profile, Kubernetes setup commented out.
  - `za-k8s-w01-ks.cfg`: AlmaLinux 10, static IP, Docker CE from download.docker.com.
  - `za-u500h-ks.cfg`: AlmaLinux 10 bare metal (`sda`), LUKS1-encrypted LVM PV of 64000 MiB (header says RHEL9).
- All use the same LVM layout (separate `/var`, `/var/log`, `/var/log/audit`, `/tmp`, `/var/tmp`, `/home`, `/srv`, 4 GiB swap), SELinux enforcing, firewalld with SSH, chrony, `clearpart --all` and `zerombr` on the one disk. **Verified**.
- `ozo-virt-install` passes `inst.ks=<URL>` and the network via `ip=`; these kickstarts use DHCP or their own static `network` lines. **Verified**: both repos.

## Pitfalls and fixes

- **Dictionary passwords are intentional** (DECISIONS.md D2): `user --password=password` in all six files (a `wheel` member); `rootpw password` twice each in `za-k8s-control` and `za-k8s-w02`, and once in `za-k8s-w01`; `--passphrase=password` for LUKS in `za-u500h`. Root is locked later in `%post` for the k8s files. **Verified**: file text. **Gap:** nothing forces the change the decision relies on: no `chage -d 0` or `passwd -e` in any file, and `guest.onezeroone.dev-ks.cfg` has no `%post`. **Verified** (2026-12-04, grep). Tracked as PLAN.md M5. The LUKS passphrase can't be expired this way; changing it needs `cryptsetup luksChangeKey` after install.
- `repo --name="AppStream"` points at the **BaseOS** URL in `guest.onezeroone.dev`, `ozo-almalinux-10-guest`, `za-k8s-w01` and `za-u500h`, so AppStream packages aren't available during install. **Verified**: file text.
- `za-k8s-control` and `za-k8s-w02` pin `almalinux/9.5`, which is no longer the current 9.x minor; old minors move to the vault, so these installs probably fail now. **Hypothesis**: check the URL.
- `za-k8s-control` and `za-k8s-w02` run `firewall-cmd` in `%post`, where firewalld isn't running; the others correctly use `firewall-offline-cmd`. **Verified** (text); effect inferred: the changes silently don't apply.
- `%post` uses `--erroronfail` but no `set -e`, so only the last command's exit status counts. **Inferred** from Anaconda behaviour.
- `guest.onezeroone.dev-ks.cfg` uses plain HTTP for `url`. `guest.onezeroone.dev-ks.cfg` and `ozo-almalinux-10-guest-ks.cfg` install `open-vm-tools` on KVM guests (`qemu-guest-agent` is the KVM equivalent). **Verified**.
- Header comments disagree with contents (U500H says RHEL9, w02 header says "control", guest VGName). `-httpd` appears twice in the CIS package lists. `guest.onezeroone.dev-ks.cfg` lacks a final newline. **Verified**.
- The `za-*` files publish the human's full name and personal username, and the home lab's address plan (10.42.24.0/24). **Verified**. Privacy and exposure question for Lawra and PaulBlart.

## Developed expertise

- A kickstart in a public repo is a published credential set if it contains passwords, hashed or not; hashes can be cracked offline. Prefer locked accounts with `sshkey`. **Inferred** from standard practice.

## Hypotheses to test

- Each file passes `ksvalidator` for its stated release. **Hypothesis**: run in an `almalinux:10` container.
