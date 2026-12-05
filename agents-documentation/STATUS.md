# Status: resume here

Last handoff: 2026-12-04

The human removed the four `za-*` kickstarts on 2026-12-04. Three remain:
`guest.onezeroone.dev-ks.cfg` (AlmaLinux 9 KVM guest),
`ozo-almalinux-10-guest-ks.cfg` (AlmaLinux 10 KVM guest) and the new
`ozo-linux-lab-almalinux-10-vm.cfg` (AlmaLinux 10 Hyper-V VM for the OZO Linux
Lab, written by Linny). PLAN.md M5 is done: the two guests expire `user`'s
password with `chage -d 0 user` (root stays locked), and the lab VM expires
root's (it has no other user). Linny also fixed the onboarding findings in the
guest files (see LOG.md). All three pass `ksvalidator -e` and shellcheck on
their `%post`, run in WSL `AlmaLinux-10` on 2026-12-04 by Linny and re-run by
the consultant. Nothing has been installed for real yet.

`main` is live (README.md, Project handoff rules): merging publishes.

## Blocker

None.

## Next steps

1. **Test suite refinements (Linny; Contesta's round-2 notes, 2026-12-04).** The suite is green and sound; these are improvements, not blockers:
   - The four self-test cases at `tests/self-test.sh:174,177,184,189` assert text that also matches `ok:` lines. Assert `FAIL: ...` instead.
   - False positives in `release_of()` (`tests/kscheck.py:97-100`): third-party repos with no `/N/` release segment fail, for example ELRepo `el10`, the EPEL metalink `epel-10` and `pkgs.k8s.io`. Recognise these forms or skip third-party repos, and add positive cases.
   - `PASSWORD_SETTERS` matches any later `-p` on the line (`useradd -r svc && mkdir -p ...`).
   - `commands()` heuristic false positives: `$((1<<2))`, `<<END-OF`, `set -x -e`.
   - Holes in the chage rule: a `set +e` after `set -e`; a multi-line `( chage ... ) || true`; `passwd -d` / `usermod -U`.
   - No committed test for the silent-lint branch (`run-tests.sh:136-138`). It was verified to work by a probe.
2. **First real install** of `ozo-linux-lab-almalinux-10-vm.cfg` on
   `OZO Linux Lab AlmaLinux`, after the human merges to `main`. The GRUB line
   is in the file's header (lines 22–31). Check: the `ip=` network works with
   the DC off; the OS lands on `sda`; `reboot --eject` ejects the ISO; console
   login forces root's password change; SSH by key works afterwards.
3. Remaining findings (Linny, 2026-12-04), for the human to decide:
   - should fix: `ozo-almalinux-10-guest-ks.cfg` `%post` has no `set -e`;
   - consider: `guest.onezeroone.dev-ks.cfg:89` still leaves cockpit and dhcpv6-client open, unlike the AlmaLinux 10 guest;
   - consider: `guest.onezeroone.dev-ks.cfg:98` sets `crashkernel=` beside the kdump addon's `--reserve-mb='auto'` (redundant, possibly conflicting; unverified).
4. M3 with Commela: README listing each kickstart and how to pass `inst.ks=`;
   readability pass on the lab file's header, which is now usage documentation.

## Done but unverified

- All edits are validated by `ksvalidator` and shellcheck only, not by an install.
- `--asprimary` was dropped from the guests because they have an EFI partition, so they're presumably UEFI/GPT. If any real guest boots BIOS, the EFI partition is the real problem. **Inferred**.
- The GRUB `ip=` line with an empty interface field: from NetworkManager source, not run.

## Open questions

- Resolved 2026-12-04: the live clone is served at
  `https://repositories.onezeroone.dev/ks/<file>` (stated by the human; probed by Linny).
- `ozo-virt-install-guest-example.conf:3` in ozo-virt-install points at
  `/ks/almalinux-10.0-minimal.cfg`, which doesn't exist here (404). Probably
  should be `ozo-almalinux-10-guest-ks.cfg`. Found by Commela 2026-12-04.
- Does the AlmaLinux 10 guest still want `apply_updates = yes`? (The lab VM is now download-only because of ZFS.)
