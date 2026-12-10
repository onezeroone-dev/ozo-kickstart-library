# Session log

Newest first. Use 3–6 lines per session.

## 2026-12-09 (merge to main, published examples only)

- Agents: the consultant (merge-release).
- Squash-merged PR #6 into `main` (6b7f1c8, "Hold published examples only; check SSH and %post safety"); no release, by the human's choice. `development` rebuilt from the new `main`.

## 2026-12-09 (published examples only)

- Agents: the consultant, Linny, Commela, PaulBlart, Contesta.
- The lab kickstart and its tests moved to OZO-Lab (D24). Commela's full pass; PaulBlart: safe to merge; Linny closed L2 (password SSH opt-in), L3 (`set -e`) and a false green (a self-test that ended early passed).
- Linny verified on nested guests: a failing `%post` stops the install, and the README's keys-only SSH steps work.
- Contesta: green, OK to merge (119/119). Follow-ups in STATUS step 1.

## 2026-12-09 (merge to main)

- Agents: the consultant (merge-release).
- Squash-merged PR #5 into `main` (6c1208b, "Record that the library holds lab and example kickstarts only"); no release, by design. `development` rebuilt from the new `main`.

## 2026-12-09 (production moves out, D23)

- Agents: the consultant.
- Recorded D23: this library holds lab and example kickstarts only; production kickstarts go into private ISOs in ozo-customize-linux-isos (from PaulBlart's review of a production preseed in ozo-preseed-library). No code changed; no tests run.

## 2026-12-09 (merge to main)

- Agents: the consultant (merge-release).
- Added `SECURITY.md`, then squash-merged PR #4 into `main` (2bd462d, "Lab kickstart installs test tooling, MariaDB, ZFS and libvirt"); no release, by design. `development` rebuilt from the new `main`.
- The web server hadn't pulled the new `main` yet at 01:11 MST; the human confirms.

## 2026-12-08 (lab improvements, reviews and hardening)

- Agents: consultant, Linny, Commela, Lawra, PaulBlart, Contesta
- Commela updated the README for the lab tooling; Lawra passed it for merge
  (GPL-2.0-only wording, D20; ZFS/CDDL sentence).
- PaulBlart: no critical/high; Linny pinned the zfs-release RPM by hash,
  turned on repo_gpgcheck and pinned the bats commits (D21); nested install
  proved a wrong hash stops %post.
- Contesta audited three times; Linny closed her gaps (171 to 200 cases).
  Final: Green and sound, OK to merge; K65/K66 are Known limits (D22).

## 2026-12-07 (merge to main)

Agents: the consultant (merge-release).

- Squash-merged PR #3 into `main` (d6ecb0c, "Guest kickstarts install on BIOS and UEFI guests (reqpart)"); no GitHub release, by the human's choice (the library is unversioned). `development` rebuilt from the new `main`.
- The web server serves `main`; the human confirms when it has pulled it.

## 2026-12-07, later (the human's answers to the open questions; consultant's handoff)

Agents: the consultant (coordination, commits, package reruns), Linny (fix, tests, live installs via ozo-virt-install), Commela (docs and comments), Contesta (audit and official run).

- Done: the human's decision to fix the UEFI-only guests (D17): `reqpart` in both guest kickstarts and a new firmware check.
- Contesta: Green and sound (160/160, kscheck mutations 6/6 killed, UEFI + qcow2 full install).
- Nothing merged or released; open questions for the human are in STATUS.md.

## 2026-12-05 (OZO Linux Lab ready)

Agents: the consultant.

- Linny's lab-VM SSH key was put on both lab VMs, and the human declared the OZO Linux Lab ready. The consultant verified key login as root and that a password is refused. The first-install checks in STATUS.md are now unblocked, for Linny in another session.
- The human decided not to bake Linny's key into the lab kickstart or preseed (see DECISIONS.md).

## 2026-12-05 (later)

- Agents: consultant
- The human merged to `main` and reinstalled `OZO Linux Lab AlmaLinux` from the live kickstart. The consultant confirmed that the VM runs, the ISO was ejected and SSH answers on 172.16.1.3. Ping from the host gets no reply. Root has no SSH key yet, so the post-install checks wait for Linny's access.
- A fresh `development` branch was created from `main` and published.

## 2026-12-05

- Agents: consultant, Linny, Pshelly, Commela, Lawra, Contesta
- Parity with the new ozo-preseed-library. The consultant created a fresh `development` branch from `main` (the old one had been merged and deleted) and added the copyright line `Copyright (C) 2025-2026 Andy Lievertz` (D12).
- Linny made the lab kickstart apply all updates and never reboot (D13), and added a `%pre --erroronfail` disk guard (D14). He rewrote `kscheck.py` with a tokenizer, lab pins, SSH, update and guard checks, and closed Contesta's round-2 notes. The self-test went from 44 to 110 to 154 cases.
- Pshelly fixed the wrapper's comments, in step with the preseed copy. Commela rewrote the README to match the preseed's. Lawra passed the licence and disclosure wording.
- Contesta's final official run: exit 0, 154/154, 138.8 s; green and sound, fit to report at merge. No real install yet.

## 2026-12-04 (late evening)

- Agents: consultant, Linny, Commela, Pshelly, Contesta, Lawra
- Linny moved validation into `tests/` (run-tests.sh, kscheck.py), closed Contesta's round-1 gaps, and added a 44-case self-test. Pshelly wrote `tests/run-tests.ps1`. Contesta's round-2 verdict: green and sound.
- Commela rewrote the README. Lawra reviewed its disclosure and disclaimers, and Commela applied her must-fixes (separate original work from the AI revision; guest SSH warning). The human corrected the licence to GPL-2.0 and declined a copyright line and SPDX headers.
- Live URL confirmed: `https://repositories.onezeroone.dev/ks/<file>`. Lab VM IP set to static 172.16.1.3. Committed and pushed to `development`; not merged.

## 2026-12-04 (evening)

- Agents: consultant, Linny
- The human removed the `za-*` kickstarts and decided M5: `chage -d 0` for the account with the dictionary password; root stays locked in the guests.
- Linny wrote `ozo-linux-lab-almalinux-10-vm.cfg` (Hyper-V Gen 2, no user, static 172.16.1.3, key-only root SSH, download-only updates). He fixed the guests' duplicate `network` and `services` lines, the invalid `firewall-offline-cmd --permanent`, the AppStream URL, HTTP, and open-vm-tools.
- The human set up WSL `AlmaLinux-10`. All three files pass `ksvalidator -e` and shellcheck (re-run by the consultant). No real install yet. OEMDRV idea moved to OZO-Linux-Lab-Install-VMs.

## 2026-12-04

- Agents: consultant, Linny
- Onboarding: Linny read all six kickstarts and how `ozo-virt-install` uses them, and created `agents-documentation/` and the onboarding plan.
- Found: well-known plaintext user, root and LUKS passwords in a public repo (critical); AppStream repo lines pointing at BaseOS; `firewall-cmd` in chroot; EOL 9.5 pins; personal details in public files. No automated tests (critical).
- No code changed. Next: show the human the credentials finding, then M2.
