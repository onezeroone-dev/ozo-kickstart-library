# Plan

## Goal

A public library of kickstarts that are safe to publish (only the
intentional, forced-change dictionary password of DECISIONS.md D2, and no
personal details the human doesn't want public), valid for their target
release, consistent with each other, documented, and checked by an automated
test suite.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [x] **M1: Understand the project** (2026-12-04): reading done, see KNOWLEDGE.md. Deployment answered by the human: `main` is served at `https://repositories.onezeroone.dev/ks/`. Plan: [plans/ozo-kickstart-library-onboarding-plan-1.md](plans/ozo-kickstart-library-onboarding-plan-1.md)
- [x] **M2: Initial code review** (2026-12-04): ksvalidator, shellcheck and consistency review by Linny. Must-fix and should-fix findings fixed in the remaining files. The `za-*` files were removed by the human (D4). Three minor findings remain for a future session (STATUS.md step 3).
- [x] **M3: Comments and documentation pass with Commela** (2026-12-04): README rewritten (kickstarts table, usage, password policy, server behaviour, tests, licence, credits). Comment headers made consistent. Lawra reviewed the README's disclosure and disclaimers.
- [x] **M4: Automated test suite** (2026-12-04): `tests/run-tests.sh`, `tests/kscheck.py`, `tests/self-test.sh` (44 cases) by Linny, and the `tests/run-tests.ps1` wrapper by Pshelly. Contesta's round-2 verdict: green and sound. Refinements are listed in STATUS.md step 2. A live install test is part of M7.
- [x] **M5: Force a password change at first login** (2026-12-04): `chage -d 0` in every kickstart's `%post` (D3), enforced by the test suite. Not yet verified by a real login (M7).
- [x] **M6: Hyper-V kickstart for the OZO Linux Lab** (2026-12-04): `ozo-linux-lab-almalinux-10-vm.cfg` by Linny (D5).
- [x] **M7: First real install of the lab kickstart** on `OZO Linux Lab AlmaLinux`: merged to `main` and reinstalled by the human 2026-12-05 from the live URL (VM running, SSH answering on 172.16.1.3). The post-install checks are pending Linny's SSH access (STATUS.md step 1). **Done 2026-12-09:** reinstalled and checked by Linny; the file has since moved to OZO-Lab.
- [x] **M9: Parity with ozo-preseed-library** (2026-12-05): copyright line (D12), lab automatic updates (D13), lab disk guard (D14), test suite hardened (154 cases; Contesta: green and sound, fit to report at merge), README aligned (D15).
- [ ] **M10: Test-suite follow-ups** from Contesta's final audit (STATUS.md step 2).
- [ ] **M8: Update the AlmaLinux 9 guest to AlmaLinux 10**, together with its blog post (D10), including PaulBlart's review of guest SSH (D9).
- [x] **M12: Lab improvements** (2026-12-08, D18-D22): test tooling, MariaDB, ZFS, libvirt, host name; pinned downloads after PaulBlart's review; checker hardened (self-test 200); Contesta Green and sound; Lawra passed. Needs the human's merge to publish. Plan: [plans/ozo-kickstart-library-lab-improvements-plan-1.md](plans/ozo-kickstart-library-lab-improvements-plan-1.md)
- [x] **M11: BIOS and UEFI guests** (done 2026-12-07, D17: `reqpart` in both guest kickstarts, `check_guest_firmware`, self-test 160/160; Contesta Green and sound; not yet published, needs the merge)
- [x] **M13: Published examples only** (2026-12-09, D24): the lab kickstart moved to OZO-Lab; docs pass; Contesta: green, OK to merge.

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-kickstart-library-onboarding-plan-1.md` | Selected | Only variant; written 2026-12-04 by Linny. |
| `plans/ozo-kickstart-library-lab-improvements-plan-1.md` | Draft | Lab kickstart improvements: the general test tooling Linny installed by hand on the AlmaLinux lab VM on 2026-12-06 (packages, EPEL tools, MariaDB on localhost, ZFS kmod with ARC cap, libvirt). Written 2026-12-06 by Linny; three open questions for the human. |
