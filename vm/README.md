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
- `~/.local/bin` before `/usr/bin` in `PATH`: `setup.sh` links `bin/VBoxManage`
  there. Without it, the Vagrant AppImage can't see running VMs and starts them
  a second time.

## Usage

```bash
./setup.sh          # VirtualBox machine folder + VAGRANT_HOME on goinfre
source ~/.zshrc
vagrant up          # first run: box download + provisioning
vagrant ssh
```

Or with the Makefile (`make` lists the targets): `make iot`, `make ssh`,
`make halt`, `make provision-iot`, `make mount`...

With a profile (several: `VM_PROFILES="iot other"`):

```bash
VM_PROFILES=iot vagrant up          # new VM
VM_PROFILES=iot vagrant provision   # existing VM
```

Rerun `setup.sh` at the start of each session (new machine or goinfre wipe).
It also:

- links `.vagrant` to `/goinfre/$USER/vagrant-dev-vm`: Vagrant's state (VM id,
  SSH key) stays on the machine that has the VM
- unregisters VMs that were wiped from goinfre
- registers again the VM in goinfre if VirtualBox forgot it (its registry is
  in the shared home, so another machine may have unregistered it)

No host folder is mounted by default. To work on a project, mount its folder
in the running VM at `~/<folder name>`: edit and commit on the host or in the
VM, it's the same folder.

```bash
make mount DIR=~/Documents/Inception-of-Things
make umount DIR=~/Documents/Inception-of-Things
```

The share is removed when the VM stops: run `make mount` again after each
`vagrant up` / `vagrant reload`.

To mount a folder at every start instead, pass `SYNC_DIR` on each `vagrant up` /
`vagrant reload` (without it, the mount is removed):

```bash
SYNC_DIR=/goinfre/$USER/Inception-of-Things vagrant up
```

Overrides, as env vars:

| Variable | Default |
|---|---|
| `SYNC_DIR` | none |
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

Ubuntu 22.04, chosen because:

- Official box from `cloud-images.ubuntu.com`, not the HashiCorp registry
  (not guaranteed after 2026). Canonical builds them only up to 22.04.
- Debian: boxes only on the registry.
- Fedora: frequent kernel updates break VirtualBox inside the VM (nested VMs).

The Vagrantfile pins a dated release with its checksum. Old releases get
pruned: when the download 404s, update `VM_BOX`, `VM_BOX_URL` and
`VM_BOX_CHECKSUM` from:

```bash
curl -sL https://cloud-images.ubuntu.com/jammy/current/SHA256SUMS | grep vagrant
```
