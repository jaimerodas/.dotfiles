#!/bin/bash
# 1Password va primero: de ahí salen los secretos que piden los pasos que
# siguen (la llave para firmar, los hosts de SSH, el bucket de wallpapers).

if ! command -v op &>/dev/null; then
	brew install --cask 1password-cli
fi

# --- Las máquinas de Claude: el token de una cuenta de servicio ---
# No llevan la app. El token queda en un archivo de fish fuera del repo, que
# solo yo puedo leer, y se exporta aquí para los pasos de setup que siguen.
if [[ "$PROFILE" == claude ]]; then
	TOKEN_FILE="$HOME/.config/fish/conf.d/op-token.fish"
	if [[ ! -f "$TOKEN_FILE" ]]; then
		read -rsp "Token de la cuenta de servicio de 1Password (enter para después): " OP_SERVICE_ACCOUNT_TOKEN
		echo
		if [[ -n "$OP_SERVICE_ACCOUNT_TOKEN" ]]; then
			mkdir -p "$(dirname "$TOKEN_FILE")"
			(umask 077; echo "set -gx OP_SERVICE_ACCOUNT_TOKEN $OP_SERVICE_ACCOUNT_TOKEN" > "$TOKEN_FILE")
			export OP_SERVICE_ACCOUNT_TOKEN
		fi
	fi
	return 0
fi

# --- La de diario: la app, con sesión y conectada al CLI ---
if [[ ! -d /Applications/1Password.app ]]; then
	brew install --cask 1password
fi

# `op account list` contesta sin desbloquear nada: solo dice si el CLI ya ve
# una cuenta.
until [[ -n "$(op account list 2>/dev/null)" ]]; do
	bold "1Password todavía no está listo. En la app:"
	echo "  1. Inicia sesión."
	echo "  2. En Ajustes → Developer, prende el agente SSH y la integración con el CLI."
	echo "De paso, entra a la App Store: el Brewfile instala apps de ahí."
	read -rp "Enter cuando esté listo (s para seguir sin 1Password): " answer
	if [[ "$answer" == s ]]; then break; fi
done
if [[ -n "$(op account list 2>/dev/null)" ]]; then warn "1Password está listo"; fi
