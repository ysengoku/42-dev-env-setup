# Outer dev VM. Run on the host, from this folder.
# VAGRANT_HOME is set here too, so `source ~/.zshrc` isn't needed after setup.

export VAGRANT_HOME := /goinfre/$(USER)/vagrant.d

.DEFAULT_GOAL := help
.PHONY: help setup up iot provision provision-iot ssh status halt destroy re

help: ## Show this help
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  make %-14s %s\n", $$1, $$2}'

setup: ## Point VirtualBox and Vagrant to goinfre, clean up wiped VMs
	./setup.sh

up: setup ## Create/start the VM (base only)
	vagrant up

iot: setup ## Create/start the VM with the IoT profile
	VM_PROFILES=iot vagrant up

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

destroy: ## Delete the VM (asks for confirmation)
	vagrant destroy

re: ## Delete and recreate the VM with the IoT profile
	vagrant destroy -f
	$(MAKE) iot
