# Dev VM

A general Ubuntu 22.04 VM for 42 projects that must be done in a VM.
Nested virtualization is on, so VMs can run inside it.

- `provision/base.sh` always runs: git, build tools, Docker
- `provision/<profile>.sh` adds project-specific tools, enabled with `VM_PROFILES`

| Profile | Installs |
|---|---|
| `iot` | VirtualBox 7.0, Vagrant, kubectl, k3d, argocd CLI (Inception-of-Things) |

## Prerequisites

- **Vagrant**: download the zip from
  https://developer.hashicorp.com/vagrant/install and put the binary in `~/.local/bin`

## Usage

```bash
./setup.sh          # VirtualBox machine folder + VAGRANT_HOME on goinfre
source ~/.zshrc
vagrant up          # first run: box download + provisioning
vagrant ssh
```

Or with the Makefile (`make` lists the targets): `make iot`, `make ssh`,
`make halt`, `make provision-iot`...

With a profile (several: `VM_PROFILES="iot other"`):

```bash
VM_PROFILES=iot vagrant up          # new VM
VM_PROFILES=iot vagrant provision   # existing VM
```

Rerun `setup.sh` at the start of each session (new machine or goinfre wipe):
it also unregisters VMs that were wiped from goinfre.

`~/Documents` is mounted at `~/Documents` in the VM: edit and commit on the host or in the VM, it's the same folder. Overrides, as env vars:

| Variable | Default |
|---|---|
| `SYNC_DIR` | `~/Documents` |
| `VM_MEMORY` | half the host's RAM, at most its available RAM minus 2 GiB (MiB) |
| `VM_CPUS` | half the host's CPUs |
| `VM_PROFILES` | none |

`vagrant up` warns if the VM gets less than 4 GiB, or more than the host can
spare. It only checks at start: opening many apps on the host afterwards can
still run it out of memory.

To open a web UI running in the VM in the host browser, forward a port:
`vagrant ssh -- -L 8080:localhost:8080`.

## Adding a profile

Create `provision/<name>.sh`: run as root after `base.sh`, idempotent.
Add it to the table above.

## Box

Canonical builds Vagrant boxes only up to 22.04, from `cloud-images.ubuntu.com`
(not the HashiCorp registry). Debian's are only on the registry; Fedora works
on VirtualBox 7.0 but VirtualBox inside a Fedora guest breaks easily.

The Vagrantfile pins a dated release with its checksum. Old releases get
pruned: when the download 404s, update `VM_BOX`, `VM_BOX_URL` and
`VM_BOX_CHECKSUM` from:

```bash
curl -sL https://cloud-images.ubuntu.com/jammy/current/SHA256SUMS | grep vagrant
```
