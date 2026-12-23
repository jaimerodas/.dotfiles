#!/bin/bash
# Los lenguajes van todos por mise: mise/config.toml dice cuáles.

if [[ -z "$(mise ls --global --missing 2>/dev/null)" ]]; then
	ok "The languages are already installed"
	return 0
fi

bold "Installing the missing languages with mise..."
# Desde $HOME, para que solo cuente la configuración global
(cd "$HOME" && mise install) || failed "mise did not install everything."
