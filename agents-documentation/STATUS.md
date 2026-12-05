# Status: resume here

Last handoff: 2026-12-04

The project is being onboarded. Linny read every file on 2026-12-04 and wrote
the onboarding plan; nothing in the project was changed. The repo is **public**
on GitHub, and every kickstart sets a well-known plaintext password: a `wheel`
user with password `password` (all six), `rootpw password` (three Kubernetes
files), and LUKS passphrase `password` (`za-u500h-ks.cfg`), with SSH enabled and
open in the firewall. Any host installed from these files and left unchanged is
reachable with published credentials, and the U500H's disk encryption protects
nothing. There is no automated test suite (critical under the global testing standard).

## Blocker

None for the plan. The password finding needs the human's attention first.

## Next steps

1. Show the human the credentials finding (KNOWLEDGE.md, "Plaintext passwords")
   and ask whether any running host still uses them. Suggest PaulBlart reviews
   it (plan section b) and Lawra looks at the personal details in public files.
2. Follow [plans/ozo-kickstart-library-onboarding-plan-1.md](plans/ozo-kickstart-library-onboarding-plan-1.md),
   starting at M2: `ksvalidator -v RHEL9 <file>` / `-v RHEL10 <file>` for each
   kickstart, in a throwaway container with `pykickstart` (not installed on the
   workstation or in WSL Debian as of 2026-12-04; ask the human before installing).
3. Then M3 (Commela) and M4 (test suite).

## Done but unverified

- Nothing changed. Findings come from reading, not from `ksvalidator` or a test install.

## Open questions

- Is this repo deployed to `https://repositories.onezeroone.dev/ks/`? The
  `ozo-virt-install` example config points there, at a file name
  (`almalinux-10.0-minimal.cfg`) that isn't in this repo.
- Are the `za-*` files meant to be public examples, or private host builds that
  should move to a private repo?
- Are the Kubernetes lab hosts still in use, and on AlmaLinux 9.5 (now past its
  support window) or upgraded?
