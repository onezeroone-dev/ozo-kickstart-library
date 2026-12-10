# Agent documentation: ozo-kickstart-library

ozo-kickstart-library is a collection of Anaconda kickstart files for unattended
AlmaLinux 9 and 10 KVM guests, published as examples (D24). Guests built with `ozo-virt-install` point their
installer at these files. The repo's `index.html` redirects to
onezeroone.dev, which suggests the repo is served as a web directory.

These files carry project state between sessions. They're written for an
agent, but they're readable by the operator. They're maintained by the
`handoff` skill.

## Reading order for a new session

1. [STATUS.md](STATUS.md): where things stand and what to do next. Start here.
2. [PLAN.md](PLAN.md): goals and milestones, done and pending.
3. [KNOWLEDGE.md](KNOWLEDGE.md): facts, commands, pitfalls and expertise.
4. [DECISIONS.md](DECISIONS.md): why things are the way they are.
5. [SOURCES.md](SOURCES.md): research references.
6. [LOG.md](LOG.md): session history, if you need more context.

Approved plans are kept in [plans/](plans/), named
`<project>-<subject>-plan-<variant>.md`. The current one is
[plans/ozo-kickstart-library-onboarding-plan-1.md](plans/ozo-kickstart-library-onboarding-plan-1.md).

## Other project docs

- [../README.md](../README.md): the kickstarts, usage, password policy, how to run the tests, licence and credits.
- [../LICENSE](../LICENSE): GPL-2.0-only (D20).
- [../index.html](../index.html): redirect page for the web directory.
- The kickstarts: `guest.onezeroone.dev-ks.cfg` (AlmaLinux 9 guest),
  `ozo-almalinux-10-guest-ks.cfg` (AlmaLinux 10 guest). The lab VM's kickstart
  moved to `OZO-Lab` on 2026-12-09.

Sibling library: `ozo-preseed-library` (`~/Git/Orchestrator/ozo-preseed-library`), the Debian preseeds, kept at parity with this one (D15).

Related repos: `ozo-virt-install` (creates guests from these kickstarts),
`ozo-onezeroone-release` (One Zero One repository; not yet used by any kickstart).

## Project handoff rules

- **`main` is live.** It's cloned to a public web server every 5 minutes (the human, 2026-12-09), so a merge to `main` publishes within minutes. Treat merging as publishing, and don't rename or remove a kickstart without checking for blog posts on onezeroone.dev that link to it.
- **Keep parity with ozo-preseed-library.** When a policy, test rule, README section or licence detail changes here, check whether the preseed library needs the same change (and the other way round). Real EL-versus-Debian differences are fine; accidental ones aren't.
- **No lab files.** The suite fails a lab kickstart here (D24); they live in `OZO-Lab`. A file that allows password SSH needs an entry in `PASSWORD_SSH` in `tests/kscheck.py`.

## Contributors

Agents who have worked on this project, with their role. Each handoff adds
anyone new. Commela builds the credits in the repo's root README from this
list, so keep it accurate and don't remove past contributors.

- Claude (consultant): onboarding setup, coordination, copyright line
- Linny: Senior Server Engineer; onboarding plan, Hyper-V lab kickstart (automatic updates, disk guard), fixes, validation and the test suite
- Commela: README and comment headers; documentation pass (2026-12-07)
- Pshelly: PowerShell test wrapper (`tests/run-tests.ps1`)
- Contesta: test audit and official runs
- Lawra: licensing and disclosure review of the README
- Linny (2026-12-08): lab VM test tooling (MariaDB, ZFS, libvirt, host name), pinned downloads, checker rules
- PaulBlart: supply-chain security review of the lab kickstart (2026-12-08)
- Linny, Commela, PaulBlart, Contesta (2026-12-09): published-examples cleanup, docs pass, security review, official run
