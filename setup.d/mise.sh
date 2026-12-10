#!/bin/bash
# Los lenguajes van todos por mise: mise/config.toml dice cuáles.

if [[ -z "$(mise ls --global --missing 2>/dev/null)" ]]; then
	warn "Los lenguajes de mise ya están instalados"
	return 0
fi

bold "Instalando los lenguajes con mise..."
# Desde $HOME, para que solo cuente la configuración global
(cd "$HOME" && mise install) \
	|| warn "mise no instaló todo. Revisa arriba y corre setup otra vez."
