#!/bin/bash
# Los lenguajes van todos por mise: mise/config.toml dice cuáles.

if [[ -z "$(mise ls --global --missing 2>/dev/null)" ]]; then
	warn "Los lenguajes de mise ya están instalados"
	return 0
fi

if ! ask "¿Instalar los lenguajes con mise?"; then return 0; fi

# Desde $HOME, para que solo cuente la configuración global
(cd "$HOME" && mise install)
bold "Lenguajes instalados"
