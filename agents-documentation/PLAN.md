# Plan

## Goal

A public library of kickstarts that are safe to publish (only the
intentional, forced-change dictionary password of DECISIONS.md D2, and no
personal details the human doesn't want public), valid for their target release, consistent with each
other, documented, and checked by an automated test suite.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [~] **M1: Understand the project**: what each kickstart is for and how they're served and used. Reading done 2026-12-04 (see KNOWLEDGE.md); deployment still unknown. Plan: [plans/ozo-kickstart-library-onboarding-plan-1.md](plans/ozo-kickstart-library-onboarding-plan-1.md)
- [ ] **M2: Initial code review**: ksvalidator, shellcheck on `%post` sections, security and consistency review; findings grouped must fix / should fix / consider.
- [ ] **M3: Comments and documentation pass with Commela**: a README that lists each kickstart, its target and how to use it; consistent header comments.
- [ ] **M4: Automated test suite (missing; CRITICAL)**: ksvalidator, a policy check (matching DECISIONS.md D2: the dictionary password is allowed, but only with a forced change), and shellcheck on extracted `%post` scripts; optional live install test on Linny's Linux lab VM once the human has set it up.
- [ ] **M5: Force a password change at first login**: the dictionary password is intentional (D2), but no kickstart expires it today (none runs `chage -d 0` or `passwd -e`; `guest.onezeroone.dev-ks.cfg` has no `%post`). Human to decide whether to add an expiry to every kickstart. Noted 2026-12-04.

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-kickstart-library-onboarding-plan-1.md` | Selected | Only variant; written 2026-12-04 by Linny. |
