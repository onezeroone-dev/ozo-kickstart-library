# ozo-kickstart-library: lab improvements, plan 1

**Status: Implemented on `development`, live-tested in a nested guest, not
merged** (Linny, 2026-12-08). Drafted 2026-12-06; approved by the human
2026-12-08 (D18) and revised the same day from the hand restore (see
"Revision 2026-12-08"). It reaches `main` only through merge-release without
a release.

## Revision 2026-12-08 (Linny)

The human reinstalled the lab VM from the unchanged kickstart, and Linny
restored the tooling by hand, which re-checked every step below on AlmaLinux
10.3. Changes to the plan from that evidence:

- **`.el10` written out** in the `zfs-release` URL instead of
  `$(rpm --eval '%{dist}')`: it gave `.el10` again on 2026-12-08, the file is
  EL10-only, and it keeps `%` out of the kickstart and the checker's shell
  reader.
- **`acl` and `attr` added** to `%packages`: added to the lab VM on
  2026-12-07 for ozo-rdiff-backup's ACL tests (`setfacl`, `setfattr`).
- **The bats helper loop unrolled** into three plain `git clone` lines, which
  the checker's shell reader can follow. `git` prints "refs/tags/vX is not a
  commit!" for these annotated tags with `--depth 1`; harmless.
- **New step 8: the hardware clock in UTC** (`timezone Etc/GMT --utc`). The
  "RTC in local time" item below is answered: Hyper-V's virtual RTC reads
  UTC (Debian's `LocalRTC=no` agrees, and Alma's RTC equalled UTC), so the
  missing `--utc` was the bug. Linny ran `timedatectl set-local-rtc 0` on the
  VM; the kickstart now sets it at install.
- **Header: ZFS test-pool pitfall.** On 2026-12-08 stale ZFS labels from a
  deleted file vdev in `/var/tmp` stopped the VM's boot in emergency mode;
  the header says to run `zpool labelclear -f <file>` first.
- **The MariaDB file is `zz-ozo-linux-lab.cnf`**, the name used on the VM.
- **libvirt's `default` network:** `libvirt-daemon-config-network` comes with
  `libvirt`, and the network was active and autostarted after a plain
  install. **Verified** 2026-12-08.
- **Tests:** the suite gained the rules this plan suggested (l01-l08, p20);
  the live test is a nested install, not a reinstall of the lab VM (the
  human's instruction, 2026-12-08). Results are in "Results 2026-12-08".
- **Open questions:** answered by the human (D19): bats helpers from
  GitHub and `podman` stay, and the file now sets the host name
  `ozo-lab-alma10` (see "Results 2026-12-08, second round").

## Goal

On 2026-12-06 Linny installed a Linux test toolchain on `OZO Linux Lab
AlmaLinux` by hand (recorded in `~/Git/Orchestrator/claude/labs/ozo-linux-lab.md`,
"Using the lab"). This plan moves every general part of that work into the
lab kickstart, so a rebuilt VM comes up ready for testing with less hand
work.

**Scope rule (the human, 2026-12-06):** general only, so the VM stays useful
to people outside One Zero One. No agent or personal SSH keys (the
2026-12-05 decision in `ozo-linux-lab.md`, "SSH keys", stands), no inter-VM
keys, no One Zero One repositories or packages, no `/root/work`. Those stay
manual steps in the lab notes.

Everything below was checked by hand on AlmaLinux 10.3 on 2026-12-06
(**Verified** on the running VM), except where it says **Untested in
Anaconda**: a command that worked on a running system may still behave
differently in the installer's chroot.

## Changes

### 1. More packages in `%packages` (BaseOS and AppStream)

These come from the repositories the kickstart already declares, so they can
go straight into `%packages`:

```
git
rsync
tar
rpm-build
rpmdevtools
mariadb-server
qemu-kvm
libvirt
virt-install
podman
pykickstart
```

- Versions seen on 2026-12-06: git 2.52.1, rsync 3.5.0, rpm-build 4.19.1.1,
  rpmdevtools 9.6, mariadb-server 10.11.19, qemu-kvm 10.1.0, libvirt 12.5.0,
  virt-install 5.1.0, podman 6.1.4, pykickstart 3.52.13.
- `pykickstart` gives `ksvalidator`, so the VM can check this library's own
  files.
- `podman` is optional; keep it if a rootless-container test is likely.
- Cost: roughly 1 GB more on `/` and `/var`; the layout has room.

### 2. EPEL packages in `%post`

EPEL is only installed in `%post` (the existing `dnf -y install
epel-release`), so its packages go there, after it:

```
dnf -y install ShellCheck bats rdiff-backup rpmlint
```

Versions 2026-12-06: ShellCheck 0.10.0, bats 1.11.1, rdiff-backup 2.2.6,
rpmlint 2.8.0.

Alternative: declare EPEL as a `repo` line
(`repo --name=epel --metalink=https://mirrors.fedoraproject.org/metalink?repo=epel-10&arch=x86_64`)
and list the packages in `%packages`. That's tidier but adds a third-party
repo to the install source; Linny prefers keeping EPEL in `%post` as now.

### 3. bats helper libraries (not packaged in EPEL 10)

`bats-support`, `bats-assert` and `bats-file` aren't in EPEL 10 (checked
2026-12-06; Debian packages them). On the VM they were installed from the
upstream release tags:

```
mkdir -p /usr/local/lib/bats /usr/lib/bats
for p in bats-support:v0.3.0 bats-assert:v2.1.0 bats-file:v0.4.0; do
    n=${p%%:*}; t=${p#*:}
    git -c advice.detachedHead=false clone -q --depth 1 --branch "$t" \
        "https://github.com/bats-core/$n.git" "/usr/local/lib/bats/$n"
    rm -rf "/usr/local/lib/bats/$n/.git"
    ln -sfn "/usr/local/lib/bats/$n" "/usr/lib/bats/$n"
done
```

- The symlinks put them on bats's default `BATS_LIB_PATH` (`/usr/lib/bats`),
  the same path Debian's packages use, so `bats_load_library bats-support`
  works the same on both VMs.
- **Question for the human:** this fetches code from GitHub at install time
  with no signature check (pinned tags only), and writes symlinks under
  `/usr/lib` by hand. Acceptable for a disposable lab VM? The alternatives
  are leaving it as a manual step, or having each project's tests vendor the
  helpers. Linny leans to including it, pinned to these tags.
- **Untested in Anaconda** (needs `git` from step 1 and network in `%post`,
  which `%post` already relies on for EPEL).

### 4. MariaDB: enabled, localhost only

In `%post`:

```
cat > /etc/my.cnf.d/zz-lab-localhost.cnf <<'EOF'
# Lab: listen on localhost only
[mysqld]
bind-address=127.0.0.1
EOF
```

and add `mariadb` to the `services --enabled=` line.

- AlmaLinux's packaged `mariadb-server.cnf` leaves `bind-address` commented
  out, so without this MariaDB listens on every address. The firewall only
  allows SSH, but localhost-only is the safer default.
- The file name starts `zz-` so it's read after `mariadb-server.cnf`.
- Root authenticates by unix socket (`mariadb` as root); no password is set,
  so nothing secret goes in the public file.

### 5. ZFS (kABI-tracking kmod) with an ARC cap

In `%post` (on 2026-12-06 the ZFS packages' dependencies all came from
BaseOS and AppStream, so the order relative to EPEL doesn't matter):

```
dnf -y install "https://zfsonlinux.org/epel/zfs-release-2-8$(rpm --eval '%{dist}').noarch.rpm"
dnf config-manager --disable zfs
dnf config-manager --enable zfs-kmod
dnf -y install zfs

# Cap the ARC (default is half of RAM), so nested guests and MariaDB keep memory
cat > /etc/modprobe.d/zfs.conf <<'EOF'
# Lab: cap the ZFS ARC at 2 GiB
options zfs zfs_arc_max=2147483648
EOF

# Load ZFS at boot. The packaged /usr/lib/modules-load.d/zfs.conf is
# commented out (load on demand); on 2026-12-06 that loaded the module two
# seconds after zfs-import-cache and zfs-mount had been skipped, so pools
# wouldn't have been imported at boot.
echo zfs > /etc/modules-load.d/zfs.conf

dracut -f --regenerate-all
```

- Versions 2026-12-06: zfs-release 2-8, zfs and kmod-zfs 2.2.12 (the stable
  `zfs-kmod` repo; 2.3.x and 2.4.x are only in `zfs-testing-kmod`).
- **Can't be done at install time:** loading the module and checking it.
  `%post` runs in a chroot on the installer's kernel, so `modprobe zfs` there
  would be wrong; the first boot is the test (`lsmod | grep zfs`,
  `cat /sys/module/zfs/parameters/zfs_arc_max`).
- **Caveat (kABI kmod):** the kmod links into later kernels of the same
  minor release through `weak-updates` (it did for 6.12.0-264.24.1). The
  first kernel of a new minor release (10.4) may boot before a matching kmod
  exists; with dnf-automatic applying every update, that can happen
  unattended. The header should say so, with the recovery: boot the previous
  kernel, or switch to the DKMS repo with `kernel-devel`.
- `dracut --regenerate-all` in the chroot: **Untested in Anaconda**. The
  modprobe option matters only if the module is in the initramfs; root isn't
  on ZFS, so if dracut misbehaves in the chroot this line can be dropped and
  the option is still read when the module loads from disk.
- `rpm --eval '%{dist}'` gave `.el10` on 10.3. The quoting keeps `%` away
  from kickstart's own parsing; check `ksvalidator` and the test suite
  accept it.
- The 2 GiB cap suits the 12 GB build sheet; it could be computed from
  `/proc/meminfo` instead if the VM size changes.

### 6. libvirt for nested KVM

Add the modular libvirt sockets to `services --enabled=`:

```
virtqemud.socket,virtnetworkd.socket,virtstoraged.socket,virtnodedevd.socket,virtproxyd.socket
```

- On 2026-12-06 they were already enabled by the package presets after
  `dnf install`, and the `default` network was active and autostarted, so
  this line is belt and braces. **Inferred**: presets apply the same way
  when the packages come from `%packages`.
- **Can't be done at install time:** checking nested KVM (`/dev/kvm`,
  `virt-host-validate qemu`) needs the running VM on Hyper-V with nested
  virtualization on.
- **Can't be set globally:** guests under KVM nested in Hyper-V hang early in
  boot unless their CPU has `tsc-deadline` disabled
  (`virt-install --cpu host-passthrough,disable=tsc-deadline`). That's a
  per-guest setting; libvirt has no host-wide default for it. Document it in
  the file's header so users of the kickstart aren't caught out.

### 7. Header comment

Update the header to list what the VM now has (test tools, MariaDB on
localhost, ZFS kmod with the ARC cap, libvirt), the kmod caveat (step 5) and
the nested-guest CPU caveat (step 6).

### 8. Hardware clock in UTC (added 2026-12-08)

`timezone Etc/GMT --utc`, so the installed system reads the RTC as UTC, as
Hyper-V presents it (Debian's preseed already has `clock-setup/utc`). The
suite fails a lab kickstart without `--utc` (l01).

## Not for the kickstart (manual, in the lab notes)

- SSH keys of any kind, including the inter-VM root keys used for ZFS send
  and receive tests.
- `/etc/hosts` names for the other lab VM, and the host name. The kickstart
  sets no host name on purpose ("Generalized"), and the VM came up as
  `localhost.localdomain`; Linny set it by hand to match the SSH alias.
  **Question for the human:** should the lab kickstart set a generic host
  name (for example `almalinux-lab`) with `network --hostname=`? It makes
  logs and prompts clearer, and stays general.
- One Zero One repositories and packages.
- `/root/work`.
- The Hyper-V checkpoint.

## Other things noticed (not part of this plan's changes)

- **RTC in local time:** the installed VM has `LocalRTC=yes` (`timedatectl`
  warns about it), and chrony started 11.7 s off after a reboot until it
  synchronised. Hyper-V presents the RTC in the host's local time, so this
  may be deliberate or Anaconda's choice; **not investigated**. Worth a look
  during the first-install checklist (STATUS.md step 1).
- **Hyper-V file copy** (`Copy-VMFile`) doesn't work: `hyperv-daemons` runs
  only `hypervkvpd` and `hypervvssd`. **Inferred:** on kernel 6.12 the
  file-copy daemon needs a UIO-based setup that isn't done. Not needed, since
  SSH covers it.

## Tests

- The library's suite (`tests/run-tests.sh`) checks every kickstart. The
  changes must keep it green; new rules worth adding: `mariadb` enabled
  implies a localhost `bind-address`, and a ZFS install implies an ARC cap
  and `/etc/modules-load.d/zfs.conf` in the lab kickstart.
- `ksvalidator` for RHEL10 after the edit.
- Live test: reinstall `OZO Linux Lab AlmaLinux` from the `development`
  copy (or after the merge), then check: the package list
  (`rpm -q ...`), `lsmod | grep zfs` and the ARC cap after the first boot,
  `ss -ltn | grep 3306` shows 127.0.0.1 only, `bats --version` and a
  one-line bats test that loads all three helpers, `virt-host-validate qemu`,
  and the nested smoke test from the lab notes. Restore the
  `tools installed 2026-12-06` checkpoint instead if the reinstall isn't
  wanted.

## Results 2026-12-08 (Linny)

- **Suite:** `pwsh tests/run-tests.ps1` exit 0, self-test 169/169 (new
  l01-l08, p20; a09 and p17 adjusted to the longer `services` line), about
  175 s. ksvalidator RHEL10 passes.
- **Live test, nested** (the human's instruction: don't reinstall the lab
  VM): on `ozo-lab-alma10`, `virt-install --location
  https://repo.almalinux.org/almalinux/10/BaseOS/x86_64/os/` with
  `--cpu host-passthrough,disable=tsc-deadline`, UEFI with Secure Boot off,
  4 GiB, 2 vCPUs, an 80 GiB OS disk and two 10 GiB data disks on
  virtio-scsi. The kickstart was the committed `development` file served
  from the VM over HTTP, changed only in the `network` line (192.168.122.3,
  gateway .1; 172.16.1.x doesn't exist in the nested network) and a test
  harness block before `%end` (a test key for root and `chage -d -1 root`, so
  the guest could be checked over SSH; the expiry itself was verified on the
  real VM). The install, with the `%post` downloads and ZFS, took about 11
  minutes and rebooted on its own.
- **Checked in the installed guest, all as planned:** every package in
  steps 1, 2 and 5 at the 2026-12-06 versions; repos `crb`, `epel` and
  `zfs-kmod` (`zfs` off); the three bats helpers linked under `/usr/lib/bats`
  and a test that loads them with `bats_load_library` passes; MariaDB enabled,
  active and listening on 127.0.0.1:3306 only; ZFS loaded at boot,
  `zfs_arc_max` 2147483648, a file-backed pool created, destroyed and
  label-cleared; the five libvirt sockets enabled and the `default` network
  active and autostarted; `ksvalidator`, `rpmlint` 2.8.0, podman 6.1.4,
  ShellCheck 0.10.0; `LocalRTC` no and the clock synchronised; SELinux
  enforcing, firewalld ssh only, `sshd -T` key-only; the data disks blank;
  `/root/ks-post-chroot.log` ends with `Complete!` and has no error lines.
- **Seen in the nested test only:** with three virtio-scsi disks the OS disk
  was `sda` during the install (the guard passed) but `sdc` after the first
  boot. Hyper-V's SCSI LUN order hasn't shown this; the layout uses UUIDs, so
  boot isn't affected.
- **Not checkable nested:** Hyper-V's daemons and nested KVM on Hyper-V
  (`virt-host-validate`); they're unchanged from the running lab VM.
- **Pitfall:** with the modular daemons, libvirt's `default` network starts
  only when `virtnetworkd` is first activated (any `virsh` call), not at
  boot. On the lab VM after a restart, `virbr0` didn't exist until
  `virsh net-list` ran. `virt-install` triggers it, so tests aren't affected.

## Results 2026-12-08, second round (D19)

- **The human's answers (D19):** keep the bats helpers from GitHub and
  podman; **set the host name** `ozo-lab-alma10`. Done with
  `network ... --hostname=ozo-lab-alma10` and the header's `Hostname` field.
- **Suite:** the host name is pinned in `LAB_PINS` like the network; new
  cases n14 (a consistent change everywhere fails) and n15 (no
  `--hostname`). `pwsh tests/run-tests.ps1` exit 0, 171/171, about 177 s.
- **Nested install again** (the same recipe, from the committed
  `development` file): the guest came up as `ozo-lab-alma10` in `hostname`,
  `hostnamectl --static` and `/etc/hostname`. `/etc/hosts` doesn't list it;
  EL resolves its own name through `nss-myhostname`, so that's expected.

## Open questions for the human

All answered by the human on 2026-12-08 (D19); kept below for the record.


1. Fetch the bats helpers from GitHub in `%post` (step 3), or leave them
   manual?
2. Give the lab kickstart a generic host name?
3. Keep `podman`?
