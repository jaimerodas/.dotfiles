#!/bin/bash
# 1Password va primero: de ahí salen los secretos que piden los pasos que
# siguen (la llave para firmar, los hosts de SSH, el bucket de wallpapers).

if ! command -v op &>/dev/null; then
	bold "Installing the 1Password CLI"
	quietly brew install --cask 1password-cli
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
		OP_SERVICE_ACCOUNT_TOKEN="$(input "1Password service account token. Enter leaves it for later." --password)"
		if [[ -n "$OP_SERVICE_ACCOUNT_TOKEN" ]]; then
			mkdir -p "$(dirname "$TOKEN_FILE")"
			(umask 077; echo "set -gx OP_SERVICE_ACCOUNT_TOKEN $OP_SERVICE_ACCOUNT_TOKEN" > "$TOKEN_FILE")
			export OP_SERVICE_ACCOUNT_TOKEN
			bold "Saved the 1Password token"
		fi
	fi
	return 0
fi

# --- La de diario: la app, con sesión y conectada al CLI ---
if [[ ! -d /Applications/1Password.app ]]; then
	bold "Installing 1Password"
	quietly brew install --cask 1password
fi

# `op account list` contesta sin desbloquear nada: solo dice si el CLI ya ve
# una cuenta. Si no ve la app no da error: contesta vacío.
until [[ -n "$(op account list)" ]]; do
	bold "The 1Password CLI does not see the app yet. In 1Password:"
	note "1. Sign in."
	note "2. In Settings → Developer, select \"Integrate with 1Password CLI\" and turn on the SSH agent."
	note "3. If it was already selected, quit 1Password (⌘Q) and open it again."
	# El CLI llega a la app por la carpeta de datos de 1Password, y macOS
	# cuida las carpetas de otras apps: una terminal nueva no puede entrar.
	if ls "$HOME/Library/Group Containers/2BUA8C4S2C.com.1password" 2>&1 | grep -q "not permitted"; then
		warn "macOS does not let this terminal read 1Password's data, so the CLI does not see the app."
		warn "In System Settings → Privacy & Security → Full Disk Access, turn on this terminal."
		warn "Then quit it, open it and run setup again."
	fi
	note "While you are there, sign in to the App Store: the Brewfile installs apps from it."
	if ! ask "Is 1Password ready?" --affirmative "Check again" --negative "Go on without it"; then break; fi
done
if [[ -n "$(op account list 2>/dev/null)" ]]; then ok "1Password is ready"; fi

# El autollenado de contraseñas del sistema. Es el mismo interruptor de
# System Settings → General → AutoFill & Passwords.
quietly pluginkit -e use -i com.1password.1password.autofill-extension || true
