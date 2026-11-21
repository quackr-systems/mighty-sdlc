.PHONY: help install update test

help:
	@printf '%s\n' 'Targets: install, update, test' 'Pass installer options with INSTALL_ARGS="--target pi".'

install:
	./install.sh $(INSTALL_ARGS)

update:
	./install.sh $(INSTALL_ARGS)

test:
	docker run --rm -v "$$(pwd -P):/repo:ro" -w /repo alpine:latest sh -ec 'apk add --no-cache git bash dash zsh make >/dev/null; for interpreter in ash bash dash zsh; do SDLC_TEST_SHELL="$$interpreter" "$$interpreter" tests/test-artifacts.sh; done'
