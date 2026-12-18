# Outer dev VM. Run on the host, from this folder.
# VAGRANT_HOME is set here too, so `source ~/.zshrc` isn't needed after setup.

export VAGRANT_HOME := /goinfre/$(USER)/vagrant.d

.DEFAULT_GOAL := help
.PHONY: help setup up iot provision provision-iot ssh status halt destroy re mount umount tunnel

help: ## Show this help
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  make %-14s %s\n", $$1, $$2}'

setup: ## Point VirtualBox and Vagrant to goinfre, clean up wiped VMs
	./setup.sh

up: setup ## Create/start the VM (base only)
	vagrant up

iot: setup ## Create/start the VM with the IoT profile
	VM_PROFILES=iot vagrant up
	$(MAKE) tunnel

provision: ## Rerun base provisioning on the running VM
	vagrant provision

provision-iot: ## Rerun base + IoT provisioning on the running VM
	VM_PROFILES=iot vagrant provision

ssh: ## Connect to the VM
	vagrant ssh

status: ## Show the VM state
	vagrant status

halt: ## Stop the VM (keeps its disk)
	vagrant halt

VM_NAME := dev-vm
# zsh leaves ~ unexpanded in DIR=~/...
HOST_DIR = $(patsubst ~/%,$(HOME)/%,$(DIR))

mount: ## Share a host folder at ~/<name> in the running VM: make mount DIR=<folder>
	@test -d "$(HOST_DIR)" || { echo "Usage: make mount DIR=<host folder>"; exit 1; }
	@dir=$$(realpath "$(HOST_DIR)"); name=$$(basename "$$dir"); \
	VBoxManage sharedfolder add $(VM_NAME) --name "$$name" --hostpath "$$dir" --transient && \
	vagrant ssh -c "mkdir -p ~/$$name && sudo mount -t vboxsf -o uid=vagrant,gid=vagrant $$name ~/$$name" && \
	echo "Mounted $$dir at ~/$$name in the VM"

umount: ## Remove the share: make umount DIR=<folder>
	@test -n "$(HOST_DIR)" || { echo "Usage: make umount DIR=<host folder>"; exit 1; }
	@name=$$(basename "$$(realpath -m "$(HOST_DIR)")"); \
	vagrant ssh -c "sudo umount ~/$$name && rmdir ~/$$name"; \
	VBoxManage sharedfolder remove $(VM_NAME) --name "$$name" --transient

tunnel: ## Forward localhost:8080 to the IoT ingress (Ctrl-C to stop)
	vagrant ssh -- -N -L 8080:192.168.56.110:80

destroy: ## Delete the VM (asks for confirmation)
	vagrant destroy

re: ## Delete and recreate the VM with the IoT profile
	vagrant destroy -f
	$(MAKE) iot
