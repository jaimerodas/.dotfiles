#!/bin/bash
# Fish como shell por defecto. Su configuración la enlaza links.sh.

FISH_PATH="$(command -v fish || true)"
if [[ -z "$FISH_PATH" ]]; then
	warn "No encontré fish, lo salto"
	return 0
fi

if [[ "$(dscl . -read "/Users/$USER" UserShell 2>/dev/null)" == *fish ]]; then
	warn "Fish ya es el shell por defecto"
	return 0
fi

if ! ask "¿Dejar fish como shell por defecto?"; then return 0; fi

if ! grep -qxF "$FISH_PATH" /etc/shells; then
	echo "$FISH_PATH" | sudo tee -a /etc/shells >/dev/null
fi
chsh -s "$FISH_PATH"
bold "Fish es el shell por defecto"
