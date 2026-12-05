# Agent documentation: ozo-kickstart-library

ozo-kickstart-library is a collection of Anaconda kickstart files for unattended
AlmaLinux 9 and 10 installs: generic KVM guests, a three-node Kubernetes lab
(`za-k8s-*`) and a Minisforum U500H mini PC. Guests built with `ozo-virt-install`
point their installer at these files. The repo's `index.html` redirects to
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

- [../README.md](../README.md): one-paragraph description.
- [../LICENSE](../LICENSE): GPL-3.0.
- [../index.html](../index.html): redirect page for the web directory.
- The kickstarts: `guest.onezeroone.dev-ks.cfg` (AlmaLinux 9 guest),
  `ozo-almalinux-10-guest-ks.cfg` (AlmaLinux 10 guest), `za-k8s-control-ks.cfg`,
  `za-k8s-w01-ks.cfg`, `za-k8s-w02-ks.cfg` (Kubernetes lab), `za-u500h-ks.cfg` (bare metal, LUKS).

Related repos: `ozo-virt-install` (creates guests from these kickstarts),
`ozo-onezeroone-release` (One Zero One repository; not yet used by any kickstart).

## Project handoff rules

- **`main` is live.** It's cloned to a public web server on a short interval, so a merge to `main` publishes within minutes. Treat merging as publishing, and don't rename or remove a kickstart without checking for blog posts on onezeroone.dev that link to it.

## Contributors

Agents who have worked on this project, with their role. Each handoff adds
anyone new. Commela builds the credits in the repo's root README from this
list, so keep it accurate and don't remove past contributors.

- Claude (consultant): onboarding setup and coordination
- Linny: Senior Server Engineer; onboarding plan
