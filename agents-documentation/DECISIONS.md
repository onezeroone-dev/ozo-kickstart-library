# Decisions

Append-only. Newest at the bottom. To change a decision, add a new entry that
supersedes the old one, and note that in the old entry.

## D1: Work on branch development for onboarding (2026-12-04)

- **Decision:** Onboarding work (agent documentation, then review and fixes) happens on the `development` branch. Agents don't commit or push; the consultant commits after review.
- **Alternatives:** Working directly on `main`; a separate onboarding branch per agent.
- **Why:** Decided by the human on 2026-12-04. Keeps `main` as the published state while the project is reviewed, and fits the human's habit of squash-merging feature branches.
- **Revisit if:** The human changes branching practice for these repos.

## D2: Publish a dictionary password, not a real one (2026-12-04)

- **Decision:** The kickstarts keep the well-known password `password` for
  their users, root and the U500H's LUKS passphrase. This is deliberate,
  decided by the human.
- **Alternatives:** A strong password, plaintext or `--iscrypted` hash; locked
  accounts with `sshkey`; prompting at install time.
- **Why:** `main` is published on a live server within minutes, and several
  kickstarts are examples referenced in blog posts on onezeroone.dev, or lab
  builds (like OZO-AD-Lab) that hold no private or sensitive data. The human
  judges an obvious password that must be changed at first login to be
  marginally better than publishing a real password, even hashed, because a
  hash can be cracked offline and invites reuse.
- **Caveat:** The "must be changed" part isn't implemented yet: no kickstart
  expires the password (checked 2026-12-04). PLAN.md M5 tracks it.
- **Revisit if:** A kickstart is used for a host that holds private data or is
  reachable from the internet, or the expiry in M5 is ruled out.
