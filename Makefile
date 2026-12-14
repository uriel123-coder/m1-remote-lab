.PHONY: help list asahi macos-ssh linux linux-full linux-agent desktop verify client-ssh chmod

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

linux-full:
	./install.sh --phase linux-full

linux-agent:
	./install.sh --phase linux-agent

desktop:
	./install.sh --phase desktop

verify:
	./install.sh --phase verify

client-ssh:
	./scripts/client/setup-ssh-config.sh

chmod:
	chmod +x install.sh tools/m1lab tools/m1lab-insomnia tools/m1lab-autoanswer \
	  scripts/macos/*.sh scripts/linux/*.sh scripts/client/*.sh scripts/lib/*.sh
