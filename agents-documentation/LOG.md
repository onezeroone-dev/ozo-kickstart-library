# Session log

Newest first. Use 3–6 lines per session.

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
