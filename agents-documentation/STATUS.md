# Status: resume here

Last handoff: 2026-12-04

The project is being onboarded. Linny read every file on 2026-12-04 and wrote
the onboarding plan; nothing in the project was changed. The repo is **public**,
and `main` is cloned to a live web server on a short interval, so anything
merged to `main` is published within minutes (see README.md, Project handoff
rules). The kickstarts use the dictionary password `password` on purpose
(DECISIONS.md D2): they are blog examples and lab builds, and a throwaway
password meant to be changed is preferred over publishing a real one, even
hashed. **However, no kickstart currently forces that change**: none runs
`chage -d 0` or `passwd -e` (checked 2026-12-04), and `guest.onezeroone.dev-ks.cfg`
has no `%post` at all. PLAN.md M5 tracks this for the human to decide. There is
no automated test suite (critical under the global testing standard).

## Blocker

None for the plan. The password finding needs the human's attention first.

## Next steps

1. Ask the human about PLAN.md M5: should each kickstart expire the default
   passwords in `%post` (for example `chage -d 0 <user>`), so the first login
   forces a change? Lawra can look at the personal details in the `za-*` files
   when convenient.
2. Follow [plans/ozo-kickstart-library-onboarding-plan-1.md](plans/ozo-kickstart-library-onboarding-plan-1.md),
   starting at M2: `ksvalidator -v RHEL9 <file>` / `-v RHEL10 <file>` for each
   kickstart, in a throwaway container with `pykickstart` (not installed on the
   workstation or in WSL Debian as of 2026-12-04; ask the human before installing).
3. Then M3 (Commela) and M4 (test suite).

## Done but unverified

- Nothing changed. Findings come from reading, not from `ksvalidator` or a test install.

## Open questions

- Which URL serves the live clone? The `ozo-virt-install` example config
  points at `https://repositories.onezeroone.dev/ks/` and a file name
  (`almalinux-10.0-minimal.cfg`) that isn't in this repo.
- Linny will have a Linux lab VM on the human's Hyper-V host once the human
  sets it up. Check with the human whether it's available before planning a
  live install test (plan section d, step 4).
- Are the `za-*` files meant to be public examples, or private host builds that
  should move to a private repo?
- Are the Kubernetes lab hosts still in use, and on AlmaLinux 9.5 (now past its
  support window) or upgraded?
