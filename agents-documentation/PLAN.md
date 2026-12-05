# Plan

## Goal

A public library of kickstarts that are safe to publish (no usable credentials
or personal details), valid for their target release, consistent with each
other, documented, and checked by an automated test suite.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [~] **M1: Understand the project**: what each kickstart is for and how they're served and used. Reading done 2026-12-04 (see KNOWLEDGE.md); deployment still unknown. Plan: [plans/ozo-kickstart-library-onboarding-plan-1.md](plans/ozo-kickstart-library-onboarding-plan-1.md)
- [ ] **M2: Initial code review**: ksvalidator, shellcheck on `%post` sections, security and consistency review; findings grouped must fix / should fix / consider.
- [ ] **M3: Comments and documentation pass with Commela**: a README that lists each kickstart, its target and how to use it; consistent header comments.
- [ ] **M4: Automated test suite (missing; CRITICAL)**: ksvalidator, a credentials/policy check, and shellcheck on extracted `%post` scripts; optional live install test.

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozo-kickstart-library-onboarding-plan-1.md` | Selected | Only variant; written 2026-12-04 by Linny. |
