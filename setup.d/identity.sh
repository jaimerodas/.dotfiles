#!/bin/bash
# La identidad de una máquina de Claude, que no tiene la app de 1Password:
#   - su propia llave SSH, que entra a GitHub, firma commits a mi nombre y
#     entra a los droplets;
#   - el token de una cuenta de servicio de 1Password, para que op lea los
#     secretos de deploy sin que nadie lo desbloquee.
# Cada llave y cada token se pueden revocar sin tocar las otras máquinas.

if [[ "$PROFILE" != claude ]]; then return 0; fi

KEY="$HOME/.ssh/id_ed25519"
KEY_TITLE="claude@$(scutil --get LocalHostName)"
TOKEN_FILE="$HOME/.config/fish/conf.d/op-token.fish"

if [[ ! -f "$KEY" ]]; then
	bold "Creando la llave SSH de esta máquina..."
	mkdir -p "$HOME/.ssh"
	ssh-keygen -q -t ed25519 -N "" -C "$KEY_TITLE" -f "$KEY"
fi

# --- GitHub: la misma llave entra y firma ---
if [[ "$(git config --global user.signingkey)" == "$KEY.pub" ]]; then
	warn "GitHub ya conoce la llave de esta máquina"
else
	if ! gh auth status &>/dev/null; then
		gh auth login --hostname github.com --git-protocol ssh --skip-ssh-key --web \
			--scopes admin:public_key,admin:ssh_signing_key
	fi
	if gh ssh-key add "$KEY.pub" --title "$KEY_TITLE" --type authentication \
		&& gh ssh-key add "$KEY.pub" --title "$KEY_TITLE" --type signing; then
		git config --file "$HOME/.gitconfig" user.signingkey "$KEY.pub"
		git config --file "$HOME/.gitconfig" gpg.format ssh
		git config --file "$HOME/.gitconfig" commit.gpgsign true
		bold "GitHub ya conoce la llave: entra y firma commits"
		echo "Para que entre a un droplet, corre esto desde la compu de diario:"
		echo "  ssh HOST 'cat >> ~/.ssh/authorized_keys' <<< '$(cat "$KEY.pub")'"
	else
		warn "No pude registrar la llave en GitHub. Corre esto y luego setup otra vez:"
		warn "  gh auth refresh -s admin:public_key,admin:ssh_signing_key"
	fi
fi

# --- 1Password: el token de la cuenta de servicio ---
# Queda en un archivo de fish fuera del repo, que solo yo puedo leer. Se
# exporta aquí también, para los pasos de setup que siguen.
if [[ ! -f "$TOKEN_FILE" ]]; then
	read -rsp "Token de la cuenta de servicio de 1Password (enter para después): " OP_SERVICE_ACCOUNT_TOKEN
	echo
	if [[ -n "$OP_SERVICE_ACCOUNT_TOKEN" ]]; then
		mkdir -p "$(dirname "$TOKEN_FILE")"
		(umask 077; echo "set -gx OP_SERVICE_ACCOUNT_TOKEN $OP_SERVICE_ACCOUNT_TOKEN" > "$TOKEN_FILE")
		export OP_SERVICE_ACCOUNT_TOKEN
	fi
fi
