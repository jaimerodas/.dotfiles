#!/bin/bash
# Los lenguajes van todos por mise: mise/config.toml dice cuáles.

missing="$(mise ls --global --missing 2>/dev/null | awk '{ print $1 }' | paste -s -d , - | sed "s/,/, /g")"
if [[ -z "$missing" ]]; then
	ok "The languages are already installed"
	return 0
fi

bold "Installing $missing. This can take several minutes."
# Desde $HOME, para que solo cuente la configuración global
(cd "$HOME" && mise install) || failed "mise did not install everything."
