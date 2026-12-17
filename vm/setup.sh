#!/usr/bin/env bash
set -eu

GOINFRE="/goinfre/$USER"
VM_DIR="$GOINFRE/VirtualBox_VMs"
VAGRANT_DIR="$GOINFRE/vagrant.d"

mkdir -p "$VM_DIR" "$VAGRANT_DIR"

VBoxManage setproperty machinefolder "$VM_DIR"

LINE='export VAGRANT_HOME=/goinfre/$USER/vagrant.d'
ZSHRC_CHANGED=0
if ! grep -qxF "$LINE" ~/.zshrc; then
    echo "$LINE" >> ~/.zshrc
    ZSHRC_CHANGED=1
fi

VBoxManage list vms | grep '<inaccessible>' | grep -o  '{[^}]*}' | tr -d '{}' |
while read -r uuid; do
    VBoxManage unregistervm "$uuid"
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Vagrant's state (VM id, SSH key) must stay on the machine that has the VM.
# In the shared home, using another machine overwrites it and the key is lost.
# Keep .vagrant in goinfre: the symlink is shared, its target is per machine.
DOTFILE_DIR="$GOINFRE/vagrant-dev-vm"
DOTFILE_LINK="$SCRIPT_DIR/.vagrant"
if [ -d "$DOTFILE_LINK" ] && [ ! -L "$DOTFILE_LINK" ]; then
    if [ -e "$DOTFILE_DIR" ]; then
        rm -rf "$DOTFILE_LINK"
    else
        mv "$DOTFILE_LINK" "$DOTFILE_DIR"
    fi
fi
mkdir -p "$DOTFILE_DIR"
ln -sfn "$DOTFILE_DIR" "$DOTFILE_LINK"

# The VirtualBox registry lives in the shared home, the VM files in the
# machine's goinfre: after using another machine, the VM may be unregistered
# here while its files are still on disk. Register it again and point Vagrant
# to it. VM_NAME must match the one in the Vagrantfile.
VM_NAME="dev-vm"
VBOX_FILE="$VM_DIR/$VM_NAME/$VM_NAME.vbox"
ID_FILE="$SCRIPT_DIR/.vagrant/machines/default/virtualbox/id"
if [ -f "$VBOX_FILE" ]; then
    vm_uuid="$(grep -o '<Machine uuid="{[^}]*}"' "$VBOX_FILE" | grep -o '[0-9a-f-]\{36\}')"
    if ! VBoxManage list vms | grep -qF "{$vm_uuid}"; then
        VBoxManage registervm "$VBOX_FILE"
        echo "Registered existing VM $VM_NAME ($vm_uuid)"
    fi
    old_uuid="$(cat "$ID_FILE" 2>/dev/null || true)"
    if [ "$old_uuid" != "$vm_uuid" ]; then
        if [ -n "$old_uuid" ] && VBoxManage list vms | grep -qF "{$old_uuid}"; then
            echo "Note: Vagrant was using VM $old_uuid, now unused. To delete it:"
            echo "  VBoxManage unregistervm $old_uuid --delete"
        fi
        mkdir -p "$(dirname "$ID_FILE")"
        printf '%s' "$vm_uuid" > "$ID_FILE"
    fi
fi

# Make Vagrant (AppImage) use the VBoxManage wrapper, see bin/VBoxManage
mkdir -p ~/.local/bin
ln -sf "$SCRIPT_DIR/bin/VBoxManage" ~/.local/bin/VBoxManage

echo "Done."
# Run from make (MAKELEVEL is set): make goes on with vagrant itself.
if [ -z "${MAKELEVEL:-}" ]; then
    echo "Next: make up / make iot (or vagrant up)"
    if [ "$ZSHRC_CHANGED" = 1 ]; then
        echo "VAGRANT_HOME was added to ~/.zshrc: run 'source ~/.zshrc' before using vagrant directly in this shell."
    fi
fi
