.PHONY: install update link check push notify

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
