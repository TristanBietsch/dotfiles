#!/usr/bin/env bash
# fonts.sh — install fonts that no package manager ships yet. Run by install.sh.
#
#   scripts/fonts.sh
#
# OpenMono Nerd (https://openmono.com, SIL OFL 1.1): pinned GitHub release,
# sha256-checked, TTFs copied into the user font directory. Safe to re-run:
# skips when this version is already installed. To upgrade, bump
# OPENMONO_VERSION and OPENMONO_SHA256 together (the release page lists each
# asset's sha256).
set -euo pipefail

OPENMONO_VERSION=1.001
OPENMONO_SHA256=1ce41fc09ec180244ecc1c15d01da2b755fe49128c47964b8a23e7631dc0e667
OPENMONO_URL="https://github.com/anomalyco/openmono/releases/download/v$OPENMONO_VERSION/OpenMonoNerd-$OPENMONO_VERSION.zip"

case "$(uname -s)" in
Darwin) dest="$HOME/Library/Fonts" ;;
*) dest="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/OpenMono" ;;
esac
marker="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/openmono-nerd.version"

if [ -f "$dest/OpenMonoNerd-Regular.ttf" ] && [ "$(cat "$marker" 2>/dev/null)" = "$OPENMONO_VERSION" ]; then
	echo "==> OpenMono Nerd $OPENMONO_VERSION already installed"
	exit 0
fi

for cmd in curl unzip; do
	command -v "$cmd" >/dev/null || {
		echo "fonts.sh: $cmd not found; install it and run again" >&2
		exit 1
	}
done

sha256() {
	if command -v sha256sum >/dev/null; then
		sha256sum "$1" | cut -d' ' -f1
	else
		shasum -a 256 "$1" | cut -d' ' -f1
	fi
}

echo "==> Installing OpenMono Nerd $OPENMONO_VERSION"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl --fail --silent --show-error --location --output "$tmp/font.zip" "$OPENMONO_URL"
got=$(sha256 "$tmp/font.zip")
if [ "$got" != "$OPENMONO_SHA256" ]; then
	echo "fonts.sh: sha256 mismatch for $OPENMONO_URL" >&2
	echo "  expected $OPENMONO_SHA256" >&2
	echo "  got      $got" >&2
	exit 1
fi

mkdir -p "$dest"
rm -f "$dest"/OpenMonoNerd-*.ttf
unzip -j -o -q "$tmp/font.zip" '*/ttf/OpenMonoNerd-*.ttf' -d "$dest"

if command -v fc-cache >/dev/null && [ "$(uname -s)" != Darwin ]; then
	fc-cache -f "$dest"
fi

mkdir -p "$(dirname "$marker")"
echo "$OPENMONO_VERSION" >"$marker"
echo "    -> $dest"
