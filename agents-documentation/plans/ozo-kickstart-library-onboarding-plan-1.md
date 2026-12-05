# ozo-kickstart-library: onboarding plan (variant 1)

Author: Linny (Senior Server Engineer), 2026-12-04. Status: selected.

## Context

The library holds Anaconda kickstarts for AlmaLinux 9 and 10: two generic KVM
guests, three Kubernetes lab nodes and one bare-metal mini PC. `ozo-virt-install`
creates KVM guests that install from a kickstart URL, and its example points at
`https://repositories.onezeroone.dev/ks/`, so this repo is probably published
there. None of the kickstarts install `onezeroone-release` yet, so guests don't
get One Zero One packages (such as `ozo-znap-and-zhip` or `ozo-rdiff-backup`)
automatically.

## (a) Read and understand

Reading is done (KNOWLEDGE.md). Still to do:

1. Ask the human how and where the repo is published, and which files are live.
2. Ask which hosts were built from the `za-*` files and whether they still carry
   the default credentials (if so, they need changing now, independent of any repo fix).
3. Decide with the human whether host-specific files (`za-*`) belong in a
   public repo, or whether the public library should hold generic templates only.

## (b) Initial code review (Linny)

In a throwaway `almalinux:10` container with `pykickstart` and `shellcheck`:

- `ksvalidator -v RHEL9` / `-v RHEL10` on each file, matched to its `url`.
- Extract each `%post` body and run `shellcheck -s bash` on it.
- Security: credentials, SSH exposure, LUKS handling, HTTP sources, third-party
  repositories (EPEL, Docker CE) and their key import.
- Consistency: header comments, repo lines, release pins, `firewall-cmd` versus
  `firewall-offline-cmd`, guest agent package, duplicated directives.

Findings so far:

**Must fix**
- Well-known plaintext passwords in a public repo: `wheel` user `password` (all
  six), `rootpw password` (three k8s files), LUKS passphrase `password`
  (`za-u500h`). Use locked accounts with `sshkey`, or `--iscrypted` hashes
  supplied outside the repo; never a LUKS passphrase in the file.
- No automated test suite (CRITICAL under the global testing standard). See (d).

**Should fix**
- `repo --name="AppStream"` points at the BaseOS URL in four files.
- `za-k8s-control` and `za-k8s-w02` pin AlmaLinux 9.5 (likely moved to the vault) over plain HTTP, and use `firewall-cmd` in a chroot.
- `%post` has no `set -euo pipefail`, so `--erroronfail` only sees the last command.
- `open-vm-tools` on KVM guests; use `qemu-guest-agent`.
- Plain HTTP `url` in `guest.onezeroone.dev-ks.cfg`.

**Consider**
- Remove personal names, usernames and the internal address plan from public files.
- Header comments that match the contents; drop duplicate `-httpd` and `rootpw` lines.
- `luks2` instead of `luks1` on the U500H (EL default is LUKS2; LUKS1 only matters for GRUB-encrypted `/boot`, which this layout doesn't use).
- A `%post` option to install `onezeroone-release`, tying guests to the One Zero One repository.
- A generic template plus per-host snippets (`%include`) instead of six near-copies.

## (c) Comments and documentation pass with Commela

Commela rewrites the README to list each kickstart with its target release,
hardware, partition layout, what it installs, and how to use it with
`ozo-virt-install` or `inst.ks=`; aligns header comments in the files; and adds
the credits section from `agents-documentation/README.md`.

## (d) Tests

There is no automated test suite: **CRITICAL** per the global testing standard.
Proposed suite, runnable on a development machine in a throwaway container:

1. **Syntax:** `ksvalidator` on every `*.cfg` with the version named in a
   machine-readable header line (for example `# ozo-ks-version: RHEL10`).
2. **Policy (fails today):** no `--password=` without `--iscrypted`, no
   `rootpw` with a plaintext value, no `--passphrase=`, no `http://` sources,
   every `repo` URL's path matches its `--name`.
3. **Post scripts:** extract `%post` bodies and run `shellcheck -s bash`.
4. **Live install (separate, opt-in):** boot one guest kickstart in a disposable
   VM (nested KVM or the human's Hyper-V host, with a test key) and check it
   reaches SSH. Not run by default.

Wrap it as `tests/run.sh` (or Bats) and record the command in the README and KNOWLEDGE.md.

## Teammates

- **PaulBlart:** review the published credentials, SSH exposure and LUKS
  handling, and whether exposed hosts need action now. Critical finding.
- **Lawra:** the public files carry the human's full name, username and home
  network plan; she can advise on what's fine to publish (GPL-3.0 licence is
  otherwise in order).
- **Commela:** M3.
- **Contesta:** once (d) exists.
