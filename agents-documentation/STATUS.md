# Status: resume here

Last handoff: 2026-12-05

The library has three kickstarts:

- `guest.onezeroone.dev-ks.cfg`: AlmaLinux 9 KVM guest. It stays on 9 on purpose because blog posts link to it (D10).
- `ozo-almalinux-10-guest-ks.cfg`: AlmaLinux 10 KVM guest.
- `ozo-linux-lab-almalinux-10-vm.cfg`: AlmaLinux 10 for the OZO Linux Lab's Hyper-V VM (D5).

On 2026-12-05 the library was brought to parity with the new sibling ozo-preseed-library (D15):

- The lab kickstart now applies all updates daily and never reboots (D13).
- It has a `%pre --erroronfail` disk guard for `sda` of at least 70 GiB (D14).
- The README has the copyright line `Copyright (C) 2025-2026 Andy Lievertz` (D12, which supersedes part of D8).
- The test suite was rewritten: 154 self-test cases, lab pins, and SSH, update and guard checks.

Contesta's final verdict is **green and sound, fit to report at merge**: exit 0, 138.8 s. Lawra passed the licence and disclosure wording. The guest kickstarts' update settings were deliberately left as they are (the human, 2026-12-05). On 2026-12-05 the human merged to `main` and reinstalled `OZO Linux Lab AlmaLinux` from the live URL; it's running, and SSH answers on 172.16.1.3. The detailed post-install checks are still to do. Merging `development` to `main` publishes within minutes.

Test command (PowerShell, repo root): `pwsh tests/run-tests.ps1` (needs WSL `AlmaLinux-10`). Details in KNOWLEDGE.md.

## Blocker

Linny has no SSH access yet. Root on the VM has no authorized key (the human, 2026-12-05). Ask the human to add one at the VMConnect console, then do step 1.

## Next steps

1. **Verify the first real install** (Linny, over SSH as root: `ssh ozo-lab-alma10`; the lab is ready and his key works, 2026-12-05). The human reinstalled `OZO Linux Lab AlmaLinux` from the live kickstart on 2026-12-05. **Verified** by the consultant that day: the VM is running, the ISO was ejected (so `reboot --eject` worked, or the human removed it), and TCP 22 answers.
   - Ask the human for the real GRUB line they used, and correct the ISO label in the header's example (`inst.stage2=hd:LABEL=...`).
   - Check and record in KNOWLEDGE.md:
     - the `ip=` network works with the AD lab DC off;
     - the OS lands on `sda` and the 4 data disks are untouched;
     - console login forces root's password change;
     - SSH as root works with a key and refuses a password;
     - `dnf-automatic.timer` is enabled and `/etc/dnf/automatic.conf` has `reboot = never`.
   - **Optional guard test:** temporarily attach a disk smaller than 70 GiB as LUN 0. Check that Anaconda aborts and whether its dialog shows the `ozo-disk-guard:` message (KNOWLEDGE.md, Hypotheses). If it doesn't, soften the header comments at `ozo-linux-lab-almalinux-10-vm.cfg:28-30` and `:103-107` (Commela).
   - Then remove the README's "hasn't yet been used for a real install" sentence.
2. **Test-suite follow-ups (Linny)** from Contesta's final audit, 2026-12-05. None blocks the merge:
   - **F1:** the guard's PATH can be bypassed with `PATH=...` or `command -p` (`tests/kscheck.py:1216-1261`; the same in ozo-preseed-library). Fail on both, or add them to README Known limits (Commela).
   - **F2:** add self-test cases:
     - `--interpreter=/usr/bin/bash` on the guard ("must run under sh", `:1401`);
     - a command name worked out at run time (`:1259`);
     - the exact one-sector boundary (`-ge 146800639`, `:1418`).

     Network isolation (`:1265-1296`) has no case; it's Linny's call whether one is worth adding.
   - Tighten the expected messages of g05 (`tests/self-test.sh:575`) and a20.
   - `layout_mib` counts 71,257 MiB (the `--grow` PV at `--size=1`), while the docs say 71,256. Fix the code or the docs.
   - List the g, m, u, c and v case families in the `self-test.sh:13-19` header (Commela).
   - Known limits should say "a background job started before or after the chage" (Commela).
3. **Guest kickstart follow-ups** (the human, with Linny, in a future session):
   - Bring `guest.onezeroone.dev-ks.cfg` up to AlmaLinux 10 together with its blog post (D10).
   - PaulBlart reviews the guests' password-SSH first-login gap (D9).
   - `ozo-almalinux-10-guest-ks.cfg` `%post` has no `set -e`, and its sed on `automatic.conf` fails silently if it doesn't match. The AlmaLinux 9 guest installs dnf-automatic but never enables a timer. Both were left alone on 2026-12-05 by the human's decision (D13).
4. **ozo-virt-install** (other repo): `ozo-virt-install-guest-example.conf:3` points at `/ks/almalinux-10.0-minimal.cfg`, which returns 404. It should probably be `ozo-almalinux-10-guest-ks.cfg`.

## Done but unverified

- The lab kickstart's first real install (2026-12-05), with the post-install checks still to do (step 1). The guests haven't been installed since the 2026-12-04 changes. Validation is ksvalidator, ShellCheck and the policy checks only.
- The `%pre` guard's message in Anaconda's error dialog; the GRUB `ip=` line with an empty interface field; whether an OpenZFS EL10 kmod repo exists.

## Open questions

- The `za-*` files stay in public git history after the merge. Lawra would rewrite history only if the human considers their details sensitive (LUKS passphrase `password`, 10.42.24.0/24, hostnames, name).
