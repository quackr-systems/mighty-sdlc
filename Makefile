.PHONY: help install update test format format-check lint

FORMAT_FILES ?= "**/*.{md,json,yml,yaml,sh}" ".github/**/*.{md,json,yml,yaml,sh}" ".prettierrc.json"
PRETTIER ?= ./node_modules/.bin/prettier
PRETTIER_PLUGIN ?= ./node_modules/prettier-plugin-sh/lib/index.js
PRETTIER_CONFIG ?= ./.prettierrc.json

help:
	@printf '%s\n' 'Targets: install, update, test, format, format-check, lint' 'Pass installer options with INSTALL_ARGS="--target pi".'

install:
	./install.sh $(INSTALL_ARGS)

update:
	./install.sh $(INSTALL_ARGS)

format:
	$(PRETTIER) --config $(PRETTIER_CONFIG) --plugin $(PRETTIER_PLUGIN) --no-editorconfig --write $(FORMAT_FILES)

format-check:
	$(PRETTIER) --config $(PRETTIER_CONFIG) --plugin $(PRETTIER_PLUGIN) --no-editorconfig --check $(FORMAT_FILES)

lint:
	docker run --rm -v "$$(pwd -P):/repo:ro" -w /repo alpine:latest sh -ec 'apk add --no-cache make dash yq-go >/dev/null; sh scripts/lint.sh'

test:
	docker run --rm -v "$$(pwd -P):/repo:ro" -w /repo alpine:latest sh -ec 'apk add --no-cache git bash dash zsh make yq-go >/dev/null; for interpreter in ash bash dash zsh; do SDLC_TEST_SHELL="$$interpreter" "$$interpreter" tests/test-artifacts.sh; SDLC_TEST_SHELL="$$interpreter" "$$interpreter" tests/test-init.sh; SDLC_TEST_SHELL="$$interpreter" "$$interpreter" tests/test-install.sh; done; sh tests/test-lint.sh'
