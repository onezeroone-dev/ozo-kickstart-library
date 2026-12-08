# Status: resume here

Last handoff: 2026-12-07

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

None. (The old "no SSH access" blocker is gone: the agents' key works on both lab VMs since 2026-12-05.) Publishing the `reqpart` fix (step 4) needs the human's merge.

## Next steps

0. **Lab improvements plan (D18): implemented on `development`, not merged**
   (Linny, 2026-12-08). The lab kickstart now installs the test tooling, MariaDB on
   localhost, ZFS (kABI kmod, ARC 2 GiB, loaded at boot) and libvirt, and keeps the
   RTC in UTC; the suite has new l01-l08 and p20 cases (169/169, exit 0). A nested
   install of the committed file on `ozo-lab-alma10` passed every check in the plan
   ("Results 2026-12-08"). The human answered the open questions (D19): the file
   now also sets the host name `ozo-lab-alma10` (pinned; n14, n15; 171/171), and a
   second nested install confirmed it. Next: the consultant runs merge-release
   **without a release**; the next lab VM reinstall then gets it all. Contesta
   hasn't audited the new cases yet.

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
4. **Found by ozo-virt-install's live tests (Linny, 2026-12-06):**
   - ~~The example config pointed at a 404 kickstart.~~ Fixed in ozo-virt-install 1.1.0 (`development`): it now uses `ozo-almalinux-10-guest-ks.cfg` over HTTPS.
   - ~~The guests were UEFI-only.~~ Fixed 2026-12-07 on `development` (D17, the human's decision): both guests use `reqpart`; the suite enforces it (self-test 160/160). Full installs of the working-tree `ozo-almalinux-10-guest-ks.cfg` passed in ozo-virt-install's live test on `ozo-lab-alma10`, BIOS (qcow2) and UEFI (loop device). **Merged to `main` on 2026-12-07** (PR #3, d6ecb0c; no release, by the human's choice): published once the web server pulls `main` (the human confirms). The AlmaLinux 9 guest got the same fix but wasn't installed live. Contesta's official run 2026-12-07: **Green and sound**, `pwsh tests/run-tests.ps1` exit 0, self-test 160/160, kscheck mutations 6 of 6 killed; she also ran a UEFI + qcow2 full install of the working-tree guest (ESP from `reqpart`).
   - **Verified** 2026-12-07: the guest kickstart's `network --bootproto=dhcp --hostname=almalinux` overrides the `VM_IP` and `VM_HOSTNAME` that ozo-virt-install passes (installed guest: `almalinux`, DHCP 192.168.122.248). The human decided on 2026-12-07 that this is fine: the kickstart decides the installed guest's network (ozo-virt-install D9).
   - PaulBlart (2026-12-06) again flagged the guests' wheel account `user`/`password` with password SSH and a forced change at first login: whoever logs in first sets the password. Already tracked as D9 (step 3); with ozo-virt-install the guest's static IP is predictable, which raises it.

## Done but unverified

- The lab kickstart's first real install (2026-12-05), with the post-install checks still to do (step 1). The guests haven't been installed since the 2026-12-04 changes. Validation is ksvalidator, ShellCheck and the policy checks only.
- The `%pre` guard's message in Anaconda's error dialog; the GRUB `ip=` line with an empty interface field; whether an OpenZFS EL10 kmod repo exists.

## Open questions

- The `za-*` files stay in public git history after the merge. Lawra would rewrite history only if the human considers their details sensitive (LUKS passphrase `password`, 10.42.24.0/24, hostnames, name).
