# Sources

| Source | Accessed | What it established | Status |
|---|---|---|---|
| All six `*-ks.cfg` files, `README.md`, `index.html`, `LICENSE` | 2026-12-04 | Targets, layout, credentials and post-install steps of each kickstart | Superseded: four files removed, README and LICENSE replaced on 2026-12-04 |
| `ozo-virt-install/ozo-virt-install.sh` and its example config | 2026-12-04 | How guests consume these kickstarts | Current |
| Anonymous `git ls-remote` against the GitHub repo | 2026-12-04 | Repo is public | Current |
| [Pykickstart documentation](https://pykickstart.readthedocs.io/) | 2026-12-04 (reference for M2) | Command syntax, `ksvalidator`, `--iscrypted`, `sshkey` | Current |
| [RHEL 10: Automatically installing RHEL (kickstart reference)](https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/automatically_installing_rhel/index) | 2026-12-04 (reference for M2) | `%post` behaviour, `--erroronfail`, LUKS options | Current |
| Anonymous `curl` probes of `https://repositories.onezeroone.dev/ks/` (Linny) | 2026-12-04 | Existing file: 200 text/plain. Wrong name inside `/ks/`: 404. Wrong path elsewhere: 302 to onezeroone.dev. `/ks/`: the index.html page | Current |
| AlmaLinux 10 BaseOS/AppStream/EPEL repo listings (`dnf repoquery`) | 2026-12-04 | `hyperv-daemons` and `qemu-guest-agent` are in AppStream; `dnf-automatic-download.timer` exists; joe and screen are in EPEL 10 | Current |
| firewalld v2.4.3 source (`firewall-offline-cmd` argparse) | 2026-12-04 | No `--permanent` option | Current |
| NetworkManager `src/nm-initrd-generator/nmi-cmdline-reader.c` (upstream main) | 2026-12-04 | An empty interface field in `ip=` builds an unbound connection | Current (not run) |
| Contesta's audit scripts in the session scratchpad | 2026-12-04 | Mutant and probe evidence behind the round-1 and round-2 verdicts; temporary, may be gone | Ephemeral |
| [AlmaLinux wiki: repositories and vault](https://wiki.almalinux.org/repos/) | 2026-12-04 (reference for M2) | Where old minor releases go | Current |
| AlmaLinux 10.3 `dnf-automatic-4.20.0` RPM and its systemd units (`rpm -q`, `dnf repoquery`, `AutomaticConfig` class) | 2026-12-05 | EL10 uses dnf 4; config keys, reboot values and timer behaviour | Current |
| AlmaLinux 10 openssh-server RPM | 2026-12-05 | Ships 40-redhat-crypto-policies.conf and 50-redhat.conf | Current |
| ozo-preseed-library (`~/Git/Orchestrator/ozo-preseed-library`) and Contesta's 2026-12-05 audits | 2026-12-05 | The sibling library this one is kept at parity with; the round-3 findings applied here | Current |
