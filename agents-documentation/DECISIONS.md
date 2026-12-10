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
- **Update 2026-12-04:** the caveat is resolved by D3. The LUKS case went away with `za-u500h`.

## D3: Expire the dictionary password with chage (2026-12-04)

- **Decision:** Every kickstart runs `chage -d 0 <account>` in `%post` for the account that has the password `password`. In the two KVM guests that's `user`, and root stays locked (`rootpw --lock`). The lab VM has no regular user, so it's root.
- **Alternatives:** `passwd -e`; unlocking root in the guests too.
- **Why:** Decided by the human on 2026-12-04. It completes D2. Root stays locked in the guests because unlocking it would add a second way in for no benefit.
- **Revisit if:** A kickstart gains another account with a password.

## D4: Remove the za-* kickstarts (2026-12-04)

- **Decision:** `za-k8s-control`, `za-k8s-w01`, `za-k8s-w02` and `za-u500h` are deleted.
- **Why:** The human judged them problematic and no longer needed. This also closes the personal-details and AlmaLinux 9.5 questions from onboarding.

## D5: The OZO Linux Lab AlmaLinux VM kickstart (2026-12-04)

- **Decision:** `ozo-linux-lab-almalinux-10-vm.cfg` is "generalized": no regular user, no hostname. It uses a static IP 172.16.1.3/24, gateway 172.16.1.1, DNS 1.1.1.1 only, so it works without the AD lab DC (DHCP). Root logs in first at the console; SSH allows root by key only. dnf-automatic only downloads updates.
- **Alternatives:** DHCP with a reservation on the DC (Linny's first suggestion); `rootpw --allow-ssh`; applying updates automatically.
- **Why:** Static IP, no user and the 172.16.1.3 address were chosen by the human. Key-only SSH: Linny, so a published root password isn't accepted over SSH. Download-only: Linny's finding, accepted by the human, because an automatic kernel update can leave the ZFS kmod unloadable.
- **Revisit if:** The lab needs domain-join tests (DNS must then include the DC, 172.16.1.2).

## D6: Validate in WSL AlmaLinux 10 (2026-12-04)

- **Decision:** Validation runs in the WSL distro `AlmaLinux-10` with EL packages (`pykickstart`, EPEL `ShellCheck`), as root from Windows: `wsl.exe -d AlmaLinux-10 -u root -- <cmd>`.
- **Alternatives:** A container (no runtime installed); PyPI pykickstart in a venv (used once as a stopgap).
- **Why:** Offered by the human on 2026-12-04. It's the target distro's own pykickstart, and it persists for the test suite.

## D7: OEMDRV automation lives elsewhere (2026-12-04)

- **Decision:** Linny's idea of an `OEMDRV` disk for unattended Hyper-V installs belongs in the OZO-Linux-Lab-Install-VMs repo, not here.
- **Why:** Decided by the human; this repo holds kickstarts only.

## D8: GPL-2.0, no copyright line, no per-file licence headers (2026-12-04)

_The copyright part is superseded by D12 (2026-12-05). The rest stands._

- **Decision:** The repo is licensed under GPL-2.0, like the other OZO repos. The GPL-3.0 LICENSE was a mistake, and it was replaced with the GPL-2.0 text. The README has no copyright line. The `.cfg` and test files get no SPDX or licence headers.
- **Alternatives:** Lawra's review (2026-12-04) suggested stating "only" or "or later", adding a copyright line, and adding SPDX headers to each `.cfg`, because the files are fetched one at a time.
- **Why:** Decided by the human: match the other repos; LICENSE in the repo makes the terms clear.
- **Revisit if:** Files are distributed outside the repo in a way that separates them from LICENSE.

## D9: Guest SSH hardening deferred (2026-12-04)

- **Decision:** The KVM guests' password-SSH first-login gap (anyone who reaches a fresh guest can claim `user`) is documented in the README for now. PaulBlart's review is deferred to a future session.
- **Why:** Decided by the human; the focus is the Linux Lab kickstart, which isn't affected (key-only SSH).
- **Revisit if:** The AlmaLinux 9 guest is updated (planned with its blog post), or anyone uses the guests outside a controlled network.

## D10: Keep guest.onezeroone.dev-ks.cfg on AlmaLinux 9 for now (2026-12-04)

- **Decision:** The AlmaLinux 9 guest stays on 9 and keeps its file name. It got only the D3 expiry, the fixes, a `%post` and header text.
- **Alternatives:** Delete it; retarget it to AlmaLinux 10 now.
- **Why:** Decided by the human: blog posts link to it. The human doesn't want new AlmaLinux 9 kickstarts, and plans to bring this one up to 10 with Linny while staging the blog post update.
- **Revisit if:** That future session happens (PLAN.md M8).

## D11: Test suite design (2026-12-04)

- **Decision:** Tests run in the WSL distro `AlmaLinux-10` (D6), driven by `tests/run-tests.sh`, with a PowerShell wrapper `tests/run-tests.ps1` for convenience (Pshelly). The wrapper has a minimal comment header and no tests of its own, at the human's request. Every `*.cfg` is discovered automatically, and the release comes from the `# Version` header, cross-checked against every install source. The self-test builds broken copies at run time; no broken `.cfg` is ever committed.
- **Alternatives:** Committed bad-kickstart fixtures (rejected: the server would publish installable kickstarts with an unexpired password, and discovery would pick them up); a container (no runtime installed).
- **Why:** Contesta's recommendation, accepted by the human; the rest is Linny's design.
- **Revisit if:** The repo stops being served as a web directory, or CI is added.

## D12: Copyright line added; supersedes the copyright part of D8 (2026-12-05)

_The licence-wording part is superseded by D20 (2026-12-08)._

- **Decision:** The README has `Copyright (C) 2025-2026 Andy Lievertz` above the licence statement. 2025 is the year of the repo's first commit (2025-08-04). The licence wording stays "version 2 (GPL-2.0)", and there are still no SPDX or per-file headers.
- **Why:** Decided by the human. Their D8 choice rested on a misunderstanding of how copyright relates to the GPL: the GPL is a copyright licence, granted by the copyright holder, and the line names that holder. The holder is the human's legal name, because "One Zero One" isn't a legal entity. The general rule, including year ranges, is in the Orchestrator `claude/CLAUDE.md`, "Copyright notices".
- **Revisit if:** The project changes in a later year: extend the range.

## D13: Lab VM applies all updates, never reboots (2026-12-05)

- **Decision:** `ozo-linux-lab-almalinux-10-vm.cfg` writes `/etc/dnf/automatic.conf` (`upgrade_type = default`, `apply_updates = yes`, `reboot = never`) and enables `dnf-automatic.timer`. That replaces the download-only timer from D5.
- **Alternatives:** Download-only (the earlier choice, because of ZFS); excluding kernels.
- **Why:** Decided by the human: a timed reboot would interrupt use of the lab VM, and it gets power-cycled often enough for kernels to take effect. The same policy is used in ozo-preseed-library (D4 there). The ZFS risk is handled by KNOWLEDGE.md.
- **Not changed:** The guest kickstarts' update settings. The human decided on 2026-12-05 to leave them alone.

## D14: Lab VM disk guard aborts with %pre --erroronfail (2026-12-05)

- **Decision:** A `%pre --erroronfail` section run by sh reads `/sys/block/sda/size` and exits 1 with an `ozo-disk-guard:` message if `sda` is missing or under 70 GiB. The header has `# OS disk : /dev/sda, at least 70 GiB`. The suite runs the guard sandboxed against a fake /sys, and checks that the minimum isn't below the layout.
- **Alternatives:** Rely on Anaconda's storage check (the earlier state); wait forever, as the Debian guard must.
- **Why:** Requested by the human for parity with ozo-preseed-library. Linny's design choice: Anaconda aborts cleanly on a failed `%pre --erroronfail` before any storage action, whereas d-i carries on after a failed command.
- **Revisit if:** The first real install shows the dialog doesn't display the reason.

## D15: Parity with ozo-preseed-library; test scope (2026-12-05)

- **Decision:** Keep this library at parity with ozo-preseed-library: wrapper, test-rule structure, pins by file name, disk guard, automatic updates, copyright and README structure. Differences must be deliberate (EL versus Debian). The checks guard against honest mistakes and fail closed on shell they can't follow. Adversarial bypasses are listed in README Known limits instead of being chased.
- **Why:** Parity was requested by the human. The scope is the consultant's judgement after Contesta's third audit round (an arms race a heuristic can't win).
- **Revisit if:** The library takes contributions from people who aren't trusted.

## D16: Don't bake Linny's SSH key into the lab kickstart (2026-12-05)

- **Decision:** `ozo-linux-lab-almalinux-10-vm.cfg` installs no SSH key for root. After each install, Linny's lab-VM key is added by hand (`~/Git/Orchestrator/claude/labs/ozo-linux-lab.md`, "Putting the key on a lab VM").
- **Alternatives:** install `linny-lab-vms_ed25519.pub` for root from the kickstart, so a rebuilt VM trusts Linny from first boot (the consultant's suggestion).
- **Why:** Decided by the human. The OZO Linux Lab is meant to be useful to other people too, and giving Linny keys is a One Zero One arrangement just for the human, the consultant and Linny.
- **Revisit if:** the lab files gain a way to add operator-supplied keys that others can use too.

## D17: Guest kickstarts install on BIOS and UEFI with `reqpart` (2026-12-07)

- **Decision:** `ozo-almalinux-10-guest-ks.cfg` and `guest.onezeroone.dev-ks.cfg` replace their fixed `part /boot/efi` with `reqpart`, so the installer adds an EFI system partition on UEFI guests and a 1 MiB `biosboot` partition on BIOS guests. The suite enforces it for every non-lab kickstart with its own layout (`firmware:` checks, self-test cases f01-f05 and p19). The lab file keeps its fixed `/boot/efi`: Hyper-V Generation 2 is always UEFI.
- **Alternatives:** A UEFI-only option in ozo-virt-install alone; a separate BIOS copy of each guest.
- **Why:** Decided by the human on 2026-12-07 ("fix both sides"): virt-install 5.1 makes BIOS guests by default, and the UEFI-only layout stopped ozo-virt-install's full install at "needs a 1MiB biosboot partition". ozo-virt-install also gains `VM_BOOT="uefi"` (its D5). The AlmaLinux 9 guest had the same layout and got the same fix; its blog-linked file name is unchanged (D10).
- **Note:** The library has no version numbers, so there was nothing to bump for this fix. Merging to `main` publishes it within minutes.
- **Revisit if:** A guest needs a specific EFI partition size or mount options (`reqpart` uses the installer's defaults).

## D18: Lab improvements plan approved (2026-12-08)

- **Decision (the human, 2026-12-08):** approve
  [plans/ozo-kickstart-library-lab-improvements-plan-1.md](plans/ozo-kickstart-library-lab-improvements-plan-1.md): move the general parts of the lab
  toolchain into `ozo-linux-lab-almalinux-10-vm.cfg`. Linny may revise the plan first, using the
  evidence from his 2026-12-08 hand restore of the rebuilt lab VMs (the
  human had reinstalled both from the unchanged cfg files).
- **Still applies:** the plan's scope rule (general only; no agent or
  personal keys, no inter-VM keys, no One Zero One repos or packages), and
  the change reaches `main` only through merge-release without a release,
  after a test install.
- **Why:** the 2026-12-08 rebuild showed how much hand work a rebuild costs.

## D19: Answers to the lab plan's open questions (2026-12-08)

- **Decision (the human, 2026-12-08):** keep the bats helpers fetched from
  GitHub at pinned tags (kickstart Q1); keep podman (kickstart Q3); **set
  the host names in the lab cfg files**, `ozo-lab-alma10` and
  `ozo-lab-debian13` (kickstart Q2, preseed Q2); **add the optional Debian
  packaging tools** to the Debian lab VM now (preseed Q1).
- **Why:** the lab doc and SSH aliases rely on the names, so a rebuild
  should need no hand step; the packaging tools prepare for future `.deb`
  work. The kickstart already carries the RPM tools, so parity holds (D6).

## D20: Licence wording "version 2 only (GPL-2.0-only)" (2026-12-08)

- **Decision:** the README states "GNU General Public License, version 2 only (GPL-2.0-only)". Supersedes the wording part of D12.
- **Why:** the global rule (Orchestrator `claude/CLAUDE.md`, "Copyright notices", recorded after D12) sets this wording for every OZO project. The licence is unchanged: under GPLv2 section 9, naming version 2 without "any later version" already meant version 2 only; `GPL-2.0` is a deprecated SPDX identifier (Lawra, 2026-12-08).

## D21: Pinned downloads and stricter lab checks (2026-12-08)

- **Decision:** after PaulBlart's supply-chain review (nothing critical or high), the lab kickstart downloads `zfs-release-3-0.el10` with curl, checks its SHA-256 (`c2527e7d...efbc992`) before installing (dnf 4.20 checks no signature on a URL or local install), sets `repo_gpgcheck=1` on zfs-kmod (plain-HTTP repo with signed metadata), and clones the bats helpers through `clone_pinned`, which compares the commit. No separate gpg fingerprint check: the hash pins the RPM that carries the key. The checker enforces all of it (`check_lab_pins`), reads the last value in name order for my.cnf.d and modprobe.d, counts only top-level writes, accepts versioned MariaDB groups only for `MARIADB_SERIES = "10.11"` (update when EL ships another series), and requires an ARC cap of at least 64 MiB (zfs(4)).
- **Why:** PaulBlart's F1-F3 and Contesta's mutants; each rule has self-test cases the old checker misses. A changed upstream file now stops `%post`, and the pin must be updated (README "Pinned downloads").
- **Revisit if:** upstream moves the zfs-release file or the bats tags.

## D22: Two signature-rule gaps left as Known limits (2026-12-08)

- **Decision:** `dnf install --enablerepo=zfs-kmod` isn't seen as enabling (K65), and the repo_gpgcheck rule covers only zfs-kmod, not the DKMS `zfs` repo (K66). Both are README Known limits; the README tells readers who switch to DKMS to set `zfs.repo_gpgcheck=1` themselves.
- **Why:** neither affects the shipped file, and each checker round needed another full rerun. Consultant's call under the human's "use good judgement" (2026-12-08). Linny can close them in the next pass.

## D23: The library holds lab and example kickstarts only (2026-12-09)

- **Decision:** this public library holds lab and published example kickstarts only. A production server's kickstart is baked into a private installer ISO in the private repo ozo-customize-linux-isos and is never fetched from here. Branch protection on `main` isn't needed for that reason.
- **Why:** PaulBlart's review of a production preseed in ozo-preseed-library (2026-12-09, H1): whoever can get a commit onto a public, auto-served `main` decides what runs as root during an install. The lab VMs that still fetch from here are disposable. The README already says no file here is meant for production. The human, 2026-12-09; same as ozo-preseed-library D14.

## D24: Published examples only; the lab kickstart moves to OZO-Lab (2026-12-09)

- **Decision (the human):** this library holds published examples only. The lab kickstart moved to OZO-Lab (`Builds/AlmaLinux`), to be baked into a customized ISO by OZO-Lab-Customize-ISOs; the web server has no part in the lab any more. Supersedes the lab part of D23, and D5, D13, D14, D16, D18, D19, D21 and D22 now concern OZO-Lab.
- **Why:** everything the lab needs sits in one repo, and the library is simpler for strangers.
- **Also accepted (the human, 2026-12-09):** the example guests allow SSH with the published password `password` until the first login, given clear warnings (PaulBlart M2: whoever logs in first takes the guest over). "The intent is they will be a starting point for someone to write their own [more secure] preseed." `SECURITY.md` says the published password alone isn't a vulnerability. This closes D9's question.
- **Also:** `kscheck.py` requires password SSH to be opted in by file name (`PASSWORD_SSH`), and `set -e` in any `%post` with several commands (PaulBlart L2, L3).
- **Revisit if:** an example needs a lab to test it.
