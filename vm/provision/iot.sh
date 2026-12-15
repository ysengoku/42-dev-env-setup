#!/usr/bin/env bash
# IoT profile (Inception-of-Things), run as root by Vagrant after base.sh.
# Enable with: VM_PROFILES=iot vagrant up   (or vagrant provision)
# Installs: VirtualBox 7.0 (nested VMs for p1), Vagrant, kubectl, k3d, argocd CLI.
# Docker comes from base.sh. Idempotent.
set -eu

export DEBIAN_FRONTEND=noninteractive
DEV_USER=vagrant
CODENAME="$(. /etc/os-release && echo "$VERSION_CODENAME")"
KEYRINGS=/etc/apt/keyrings
mkdir -p "$KEYRINGS"

add_repo() { # name, key url, repo line
    local key="$KEYRINGS/$1.gpg"
    [ -f "$key" ] || curl -fsSL "$2" | gpg --dearmor -o "$key"
    echo "deb [arch=amd64 signed-by=$key] $3" > "/etc/apt/sources.list.d/$1.list"
}

add_repo virtualbox https://www.virtualbox.org/download/oracle_vbox_2016.asc \
    "https://download.virtualbox.org/virtualbox/debian $CODENAME contrib"
add_repo hashicorp https://apt.releases.hashicorp.com/gpg \
    "https://apt.releases.hashicorp.com $CODENAME main"

apt-get update -q
apt-get install -yq "linux-headers-$(uname -r)" dkms virtualbox-7.0 vagrant

# VirtualBox can't start VMs while KVM holds VT-x (VERR_VMX_IN_VMX_ROOT_MODE)
echo -e "blacklist kvm_intel\nblacklist kvm_amd\nblacklist kvm" > /etc/modprobe.d/blacklist-kvm.conf
modprobe -r kvm_intel kvm_amd kvm 2>/dev/null || true
# Build/load the modules only once: rerunning vboxconfig would unload them under running VMs
lsmod | grep -q '^vboxdrv ' || /sbin/vboxconfig

usermod -aG vboxusers "$DEV_USER"

# Host-only network for the nested VMs (p1 uses 192.168.56.0/24).
# Vagrant 2.4.9 crashes (IPAddr::AddressFamilyError) when it has to create the
# first host-only interface itself, so a boot service creates it beforehand.
cat > /usr/local/bin/vboxnet0-up <<'EOF'
#!/bin/sh
set -e
VBoxManage list hostonlyifs | grep -q '^Name: *vboxnet0$' || VBoxManage hostonlyif create
VBoxManage hostonlyif ipconfig vboxnet0 --ip 192.168.56.1 --netmask 255.255.255.0
EOF
chmod +x /usr/local/bin/vboxnet0-up

cat > /etc/systemd/system/vboxnet0.service <<EOF
[Unit]
Description=Create VirtualBox host-only interface vboxnet0 (192.168.56.1/24)
After=vboxdrv.service
Requires=vboxdrv.service

[Service]
Type=oneshot
RemainAfterExit=yes
User=$DEV_USER
ExecStart=/usr/local/bin/vboxnet0-up

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable vboxnet0.service
systemctl restart vboxnet0.service

# kubectl (latest stable)
if ! command -v kubectl >/dev/null; then
    v="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
    curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/$v/bin/linux/amd64/kubectl"
    chmod +x /usr/local/bin/kubectl
fi

# k3d
command -v k3d >/dev/null || curl -fsSL https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

# argocd CLI
if ! command -v argocd >/dev/null; then
    curl -fsSLo /usr/local/bin/argocd \
        https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
    chmod +x /usr/local/bin/argocd
fi

echo "--- versions"
VBoxManage --version
vagrant --version
kubectl version --client
k3d version | head -1
argocd version --client --short
echo "IoT done. Reconnect (exit + vagrant ssh) to get the vboxusers group."
