# Status: resume here

Last handoff: 2026-12-08

The library has three kickstarts: `guest.onezeroone.dev-ks.cfg` (AlmaLinux 9
KVM guest, stays on 9 because blog posts link to it, D10),
`ozo-almalinux-10-guest-ks.cfg` (AlmaLinux 10 KVM guest) and
`ozo-linux-lab-almalinux-10-vm.cfg` (the OZO Linux Lab's Hyper-V VM, D5).

The **lab improvements** (D18-D22) were **merged to `main` on 2026-12-09**
(PR #4, `2bd462d`, no release), with a new `SECURITY.md`. The lab kickstart now installs the
test tooling, MariaDB on localhost, ZFS (kABI kmod, ARC 2 GiB) and libvirt,
sets the host name `ozo-lab-alma10`, and pins its downloads (zfs-release by
SHA-256, `repo_gpgcheck=1` on zfs-kmod, bats helpers by commit) after
PaulBlart's review. Nested installs on `ozo-lab-alma10` passed, and a wrong
hash stops `%post`. Commela updated the README (with Lawra's ZFS/CDDL
sentence and GPL-2.0-only wording, D20); Lawra passed it for merge.
Contesta's final official run: **Green and sound, OK to merge**:
`pwsh tests/run-tests.ps1` exit 0, self-test 200/200, 3 kickstarts, 200 s.
Her mutants are listed in [KNOWLEDGE.md](KNOWLEDGE.md).

Test command (PowerShell, repo root): `pwsh tests/run-tests.ps1` (needs WSL
`AlmaLinux-10`).

## Blocker

None.

## Next steps

1. **After the 2026-12-09 merge** (tracked as OZO Lab to-dos in the
   Orchestrator's `claude/global-projects/ozo-lab/STATUS.md`, "Linux lab";
   private reporting is on): the human confirms the web server has pulled
   `main`. At 01:11 MST on 2026-12-09,
   `https://repositories.onezeroone.dev/ks/ozo-linux-lab-almalinux-10-vm.cfg`
   still served the previous `main`; compare it with `git show
   origin/main:ozo-linux-lab-almalinux-10-vm.cfg`. Then the human rebuilds `OZO Linux Lab AlmaLinux` from the live URL (or the next lab
   rebuild picks it up), and Linny checks the installed VM: tooling,
   MariaDB on 127.0.0.1 only (`ss -ltnp`), ZFS loaded with the ARC cap,
   `dnf repolist` with zfs-kmod, host name.
2. **Checker follow-ups (Linny), not blocking:** K65 (`dnf install
   --enablerepo=zfs-kmod` isn't seen as enabling) and K66 (the repo_gpgcheck
   rule covers only zfs-kmod, not the DKMS `zfs` repo), now README Known
   limits (D22); `rpm --import http://` fails with the "installs a package"
   message (right outcome, wrong words). Each change needs Contesta's rerun.
3. **Older test-suite follow-ups (Linny)** from Contesta's 2026-12-05 audit:
   self-test cases for `--interpreter=/usr/bin/bash` on the guard, a run-time
   command name, the exact one-sector boundary (`-ge 146800639`); tighten
   g05 and a20 messages; `layout_mib` counts 71,257 MiB vs. the docs'
   71,256. (F1, the guard's PATH bypass, is a README Known limit.)
4. **First real install checks** of the 2026-12-05 install are superseded
   by step 1's reinstall; still worth checking then: the `ip=` network with
   the AD lab DC off, OS on `sda` and data disks untouched, console login
   forces the password change, `dnf-automatic.timer` with `reboot = never`.
   Then remove the README's "hasn't yet been used for a real install".
5. **Guest kickstarts (the human, with Linny, later):** bring
   `guest.onezeroone.dev-ks.cfg` to AlmaLinux 10 with its blog post (D10);
   PaulBlart reviews the guests' password-SSH first-login gap (D9).

## Done but unverified

- The `%pre` guard's message in Anaconda's error dialog; the GRUB `ip=` line
  with an empty interface field.
- The bats `^{}` advice for annotated tags in README "Pinned downloads"
  (Commela, from general git knowledge; Linny used it successfully).

## Open questions

- The `za-*` files stay in public git history. Lawra would rewrite history
  only if the human considers their details sensitive.
- Per-file copyright/SPDX headers in the published cfgs (Lawra, optional):
  a downloaded cfg carries no licence notice; the human declined headers in
  2026-12 (D8), and D8's "revisit if" has arguably fired. Lawra's suggested
  block: `# Copyright (C) 2025-2026 Andy Lievertz` /
  `# SPDX-License-Identifier: GPL-2.0-only` / `# Source and licence: <repo URL>`.
