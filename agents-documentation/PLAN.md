# Plan

## Goal

A public library of kickstarts that are safe to publish (only the
intentional, forced-change dictionary password of DECISIONS.md D2, and no
personal details the human doesn't want public), valid for their target release, consistent with each
other, documented, and checked by an automated test suite.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [~] **M1: Understand the project**: what each kickstart is for and how they're served and used. Reading done 2026-12-04 (see KNOWLEDGE.md); deployment still unknown. Plan: [plans/ozo-kickstart-library-onboarding-plan-1.md](plans/ozo-kickstart-library-onboarding-plan-1.md)
- [~] **M2: Initial code review**: ksvalidator, shellcheck on `%post` sections, security and consistency review; findings grouped must fix / should fix / consider. 2026-12-04: Linny validated and fixed the must-fix and should-fix findings in the remaining files; three findings left for the human (STATUS.md).
- [x] **M6: Hyper-V kickstart for the OZO Linux Lab** (2026-12-04): `ozo-linux-lab-almalinux-10-vm.cfg` by Linny; passes `ksvalidator -e -v RHEL10` and shellcheck. Real install still to do.
- [ ] **M3: Comments and documentation pass with Commela**: a README that lists each kickstart, its target and how to use it; consistent header comments.
- [ ] **M4: Automated test suite (missing; CRITICAL)**: ksvalidator, a policy check (matching DECISIONS.md D2: the dictionary password is allowed, but only with a forced change), and shellcheck on extracted `%post` scripts; optional live install test on Linny's Linux lab VM once the human has set it up.
- [x] **M5: Force a password change at first login** (2026-12-04): `chage -d 0` in every remaining kickstart's `%post` (D3). Verified by text and ksvalidator; not yet by a real login.

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-kickstart-library-onboarding-plan-1.md` | Selected | Only variant; written 2026-12-04 by Linny. |
