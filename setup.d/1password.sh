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
	# Si setup no corre desde fish, el token no está en el entorno
	if [[ -z "${OP_SERVICE_ACCOUNT_TOKEN:-}" && -f "$TOKEN_FILE" ]]; then
		OP_SERVICE_ACCOUNT_TOKEN="$(awk '{ print $4 }' "$TOKEN_FILE")"
		export OP_SERVICE_ACCOUNT_TOKEN
	fi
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
# una cuenta. Si no ve la app no da error: contesta vacío.
until [[ -n "$(op account list)" ]]; do
	bold "El CLI de 1Password todavía no ve la app. En 1Password:"
	echo "  1. Inicia sesión."
	echo "  2. En Settings → Developer, marca \"Integrate with 1Password CLI\" y prende el agente SSH."
	echo "  3. Si ya estaba marcado, cierra 1Password por completo (⌘Q) y ábrelo otra vez."
	# El CLI llega a la app por la carpeta de datos de 1Password, y macOS
	# cuida las carpetas de otras apps: una terminal nueva no puede entrar.
	if ls "$HOME/Library/Group Containers/2BUA8C4S2C.com.1password" 2>&1 | grep -q "not permitted"; then
		warn "macOS no deja a esta terminal leer los datos de 1Password, y por eso el CLI no ve la app."
		warn "En System Settings → Privacy & Security → Full Disk Access, prende esta terminal."
		warn "Luego ciérrala, ábrela y corre setup otra vez."
	fi
	echo "De paso, entra a la App Store: el Brewfile instala apps de ahí."
	read -rp "Enter cuando esté listo (s para seguir sin 1Password): " answer
	if [[ "$answer" == s ]]; then break; fi
done
if [[ -n "$(op account list 2>/dev/null)" ]]; then warn "1Password está listo"; fi

# El autollenado de contraseñas del sistema. Es el mismo interruptor de
# System Settings → General → AutoFill & Passwords.
pluginkit -e use -i com.1password.1password.autofill-extension || true
