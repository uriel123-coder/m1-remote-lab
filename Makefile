.PHONY: help list asahi macos-ssh linux verify client-ssh chmod

help:
	@./install.sh --help

list:
	@./install.sh --list

asahi:
	./install.sh --phase asahi

macos-ssh:
	./install.sh --phase macos-ssh

linux:
	./install.sh --phase linux

verify:
	./install.sh --phase verify

client-ssh:
	./scripts/client/setup-ssh-config.sh

chmod:
	chmod +x install.sh scripts/macos/*.sh scripts/linux/*.sh scripts/client/*.sh scripts/lib/*.sh
