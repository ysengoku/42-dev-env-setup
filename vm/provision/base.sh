#!/usr/bin/env bash
# Base provisioning of the dev VM (Ubuntu 22.04), run as root by Vagrant.
# Always runs. Idempotent: `vagrant provision` can be rerun.
#
# Installs:
#   - Common tools: git, curl, wget, unzip, make, build-essential (gcc etc.),
#     ca-certificates, gnupg
#   - Docker: docker-ce, containerd, buildx plugin, compose plugin (docker compose)
# Adds the vagrant user to the docker group: after reconnecting
# (exit + vagrant ssh), docker works without sudo.
set -eu

export DEBIAN_FRONTEND=noninteractive
DEV_USER=vagrant
CODENAME="$(. /etc/os-release && echo "$VERSION_CODENAME")"
KEYRINGS=/etc/apt/keyrings
mkdir -p "$KEYRINGS"

apt-get update -q
apt-get install -yq ca-certificates curl wget gnupg unzip git make build-essential

# Docker
key="$KEYRINGS/docker.gpg"
[ -f "$key" ] || curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o "$key"
echo "deb [arch=amd64 signed-by=$key] https://download.docker.com/linux/ubuntu $CODENAME stable" \
    > /etc/apt/sources.list.d/docker.list
apt-get update -q
apt-get install -yq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
usermod -aG docker "$DEV_USER"

echo "--- versions"
git --version
docker --version
echo "Base done. Reconnect (exit + vagrant ssh) to use docker without sudo."
