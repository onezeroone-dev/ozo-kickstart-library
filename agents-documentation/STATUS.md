# Status: resume here

Last handoff: 2026-12-09

The library holds two published example kickstarts (D24):
`guest.onezeroone.dev-ks.cfg` (AlmaLinux 9 KVM guest, stays on 9 because blog
posts link to it, D10) and `ozo-almalinux-10-guest-ks.cfg` (AlmaLinux 10).
They're starting points for people to write their own, more secure, files.
The OZO Linux Lab's kickstart moved to OZO-Lab on 2026-12-09.

Test command (PowerShell, repo root): `pwsh tests/run-tests.ps1` (needs WSL
`AlmaLinux-10`). Contesta's official run on 2026-12-09: **green, OK to
merge**, exit 0, self-test 119/119. Reviews the same day: Commela (docs
pass), PaulBlart (safe to merge; no critical or high).

## Blocker

None.

## Next steps

1. **Test follow-ups (Linny unless noted)**, from Contesta's audit; none
   blocks. Mutant IDs are in [KNOWLEDGE.md](KNOWLEDGE.md).
   - KS-1 hollow: e05 (`tests/self-test.sh`) repeats e02; use `(set -euo
     pipefail)` as the first command and expect the errexit failure.
   - KS-2 missing: SSH rules the README claims lost their self-test cases
     with the lab file. Port old s02, s07, s09, s11, p15, p16 onto the
     not-opted-in G10 plus `KEY_ONLY` copy; also `when-needed` and the wrong
     header URL.
   - KS-3 missing: `set -e | cat`, `cmd || true`, and a second `%post`
     without `--erroronfail` pass. At least require `--erroronfail`.
   - B-1 hollow: n02 changes the header URL as well as the name.
   - B-2: `run-tests.ps1` should require the `SUMMARY: all checks passed`
     line (Pshelly); add a negative control for `expect` and pin the case
     count.
   - Not claimed as tested: SELinux, firewall or sshd off, `ignoredisk` gone,
     or `clearpart` on all drives all pass.
2. **Guest kickstarts (the human, with Linny, later):** bring
   `guest.onezeroone.dev-ks.cfg` to AlmaLinux 10 with its blog post (D10).
3. **Readability (Commela, low):** about 25 `if`/loop lines in `kscheck.py`
   lack a comment above.

## Done but unverified

- "Switch SSH to keys only" (README) was tried on AlmaLinux 10, not 9.

## Open questions

- The `za-*` files stay in public git history. Lawra would rewrite history
  only if the human considers their details sensitive.
- Per-file copyright/SPDX headers in the published cfgs (Lawra, optional): a
  downloaded cfg carries no licence notice; declined in D8.
