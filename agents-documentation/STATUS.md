# Status: resume here

Last handoff: 2026-12-04

The library has three kickstarts:

- `guest.onezeroone.dev-ks.cfg`: AlmaLinux 9 KVM guest. It stays on 9 on purpose because blog posts link to it (D10).
- `ozo-almalinux-10-guest-ks.cfg`: AlmaLinux 10 KVM guest.
- `ozo-linux-lab-almalinux-10-vm.cfg`: AlmaLinux 10 for the OZO Linux Lab's Hyper-V VM (D5).

Every account with the dictionary password is expired with `chage -d 0` (D3). The repo has an automated test suite with a 44-case self-test. Contesta audited it twice on 2026-12-04, and her round-2 verdict is **green and sound**: exit 0 on stable files. The README documents the kickstarts, how to use them, the password policy and the tests. LICENSE is GPL-2.0 (D8). All of this is on the `development` branch. Merging to `main` publishes within minutes (README.md, Project handoff rules), and that's when the lab kickstart becomes fetchable at `https://repositories.onezeroone.dev/ks/ozo-linux-lab-almalinux-10-vm.cfg`.

Test command (PowerShell, repo root): `pwsh tests/run-tests.ps1`. Details in KNOWLEDGE.md.

## Blocker

None. The first real install needs the human to merge to `main`.

## Next steps

1. **First real install of the lab VM**, after the human merges to `main`. The VM `OZO Linux Lab AlmaLinux` already exists (created by OZO-Linux-Lab-Create-VMs; see `~/Git/Orchestrator/claude/labs/ozo-linux-lab.md`).
   - Boot the ISO, press `e` at GRUB, and append the line from the kickstart's header to the `linux` line: `inst.ks=https://repositories.onezeroone.dev/ks/ozo-linux-lab-almalinux-10-vm.cfg ip=172.16.1.3::172.16.1.1:255.255.255.0:::none nameserver=1.1.1.1`. Then press Ctrl+X.
   - Check each of these, and record the results in KNOWLEDGE.md:
     - the `ip=` network works with the AD lab DC off;
     - the OS lands on `sda` and leaves the 4 data disks alone;
     - `reboot --eject` ejects the ISO;
     - console login forces root's password change;
     - SSH as root works with a key and refuses a password.
   - The lab notes say the ISO is `AlmaLinux-10.3-x86_64-boot.iso` (network install); that's fine with this kickstart's `url`. The ISO label in the header's example (`inst.stage2=hd:LABEL=...`) is a guess; correct it from the real GRUB line.
   - Then remove the "hasn't yet been used for a real install" sentence from README.md.
2. **Test suite refinements (Linny).** These are Contesta's round-2 notes; none blocks anything:
   - Four self-test cases (`tests/self-test.sh:174,177,184,189`) assert text that also matches `ok:` lines. Assert `FAIL: ...` instead.
   - False positives in `release_of()` (`tests/kscheck.py:97-100`): repos without a `/N/` segment fail, for example ELRepo `el10`, the EPEL metalink `epel-10` and `pkgs.k8s.io`. Recognise these forms or skip third-party repos, and add positive (exit 0) cases.
   - `PASSWORD_SETTERS` matches any later `-p` on the line (`useradd -r svc && mkdir -p ...`).
   - `commands()` false positives: `$((1<<2))`, `<<END-OF`, `set -x -e`.
   - Holes in the chage rule: `set +e` after `set -e`; a multi-line `( chage ... ) || true`; `passwd -d` / `usermod -U`.
   - No committed test for the silent-lint branch (`tests/run-tests.sh:136-138`). A probe showed it works.
   - Contesta re-audits afterwards. Take her official run only while nobody is editing `tests/`.
3. **Guest kickstart follow-ups** (the human, with Linny, in a future session):
   - Bring `guest.onezeroone.dev-ks.cfg` up to AlmaLinux 10 while the human updates its blog post (D10).
   - PaulBlart reviews the guests' password-SSH first-login gap (D9).
   - Open findings: `ozo-almalinux-10-guest-ks.cfg` `%post` has no `set -e`; the AlmaLinux 9 guest leaves cockpit and dhcpv6-client open; it sets `crashkernel=` alongside the kdump addon.
4. **ozo-virt-install** (other repo): `ozo-virt-install-guest-example.conf:3` points at `/ks/almalinux-10.0-minimal.cfg`, which returns 404. It should probably be `ozo-almalinux-10-guest-ks.cfg`.

## Done but unverified

- No kickstart has been installed for real since the 2026-12-04 changes. Validation is ksvalidator, shellcheck and the policy checks only.
- The GRUB `ip=` line with an empty interface field is based on NetworkManager source; it hasn't been run.
- `--asprimary` was dropped from the guests on the inference that they're UEFI/GPT (they have EFI partitions).
- Whether Anaconda follows the server's 302 redirect for a wrong path, and how it reports a 404, is untested.

## Open questions

- `ozo-almalinux-10-guest-ks.cfg` still has `apply_updates = yes`. Keep it? (The lab VM is download-only because of ZFS.)
- The `za-*` files stay in public git history after the merge. Lawra would rewrite history only if the human considers their details (LUKS passphrase `password`, 10.42.24.0/24, hostnames, name) sensitive.
