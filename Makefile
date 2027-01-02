.PHONY: install update link check push guard notify

install:
	./install.sh

update:
	git pull --rebase
	./install.sh

# Stow base + layer packages; regenerate ~/.claude/CLAUDE.layers.md.
link:
	./scripts/link.sh

check:
	./scripts/check.sh

# Build the pi tool-call guard (agent-guard/) into ~/.local/bin. Run after
# `make install` on machines with cargo; pi blocks every tool call without it.
guard:
	cd agent-guard && cargo build --release
	mkdir -p $(HOME)/.local/bin
	install -m 755 agent-guard/target/release/agent-guard $(HOME)/.local/bin/agent-guard

# Build notify/build/Notify.app (macOS). Install: cp -R notify/build/Notify.app ~/Applications/
notify:
	./notify/build.sh

# Push (pre-push runs check), then carry the change downstream when a
# downstream checkout exists.
push:
	git push
	@if [ "$(CURDIR)" != "$$HOME/dotfiles-work" ] && [ -f "$$HOME/dotfiles-work/work/work.mk" ]; then \
		$(MAKE) -C "$$HOME/dotfiles-work" sync; \
	fi

# Downstream repos add targets here.
-include work/work.mk
