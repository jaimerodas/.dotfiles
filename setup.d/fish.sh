#!/bin/bash
# Fish como shell por defecto. Su configuración la enlaza links.sh.

if [[ "$(dscl . -read "/Users/$USER" UserShell 2>/dev/null)" == *fish ]]; then
	ok "Fish is already the default shell"
	return 0
fi

if ! ask "Make fish the default shell?"; then return 0; fi

if ! command -v fish &>/dev/null; then
	quietly brew install fish
fi
FISH_PATH="$(command -v fish)"

bold "Changing the default shell takes your password"
if ! grep -qxF "$FISH_PATH" /etc/shells; then
	echo "$FISH_PATH" | sudo tee -a /etc/shells >/dev/null
fi
chsh -s "$FISH_PATH"
bold "Fish is the default shell"
