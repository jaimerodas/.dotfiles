#!/bin/bash
# GitHub. En todas las máquinas, gh con sesión. Las de Claude, que no tienen
# la app de 1Password, reciben además su propia llave SSH: entra a GitHub,
# firma commits a mi nombre y entra a los droplets. Cada llave se puede
# revocar sin tocar las otras máquinas.

if ! command -v gh &>/dev/null; then
	brew install gh
fi

if ! gh auth status &>/dev/null; then
	# Las de Claude registran su llave, y para eso gh pide más permisos
	gh_scopes=""
	if [[ "$PROFILE" == claude ]]; then gh_scopes="--scopes admin:public_key,admin:ssh_signing_key"; fi
	gh auth login --hostname github.com --git-protocol ssh --skip-ssh-key --web $gh_scopes
else
	warn "gh ya tiene sesión en GitHub"
fi

# download clona por HTTPS porque la Mac nueva aún no tiene llave. Para hacer push, SSH.
if [[ "$(git -C "$DOTFILES" remote get-url origin)" == https://github.com/* ]]; then
	git -C "$DOTFILES" remote set-url origin git@github.com:jaimerodas/.dotfiles.git
	bold "El repo de dotfiles ahora hace push por SSH"
fi

if [[ "$PROFILE" != claude ]]; then return 0; fi

KEY="$HOME/.ssh/id_ed25519"
KEY_TITLE="claude@$(scutil --get LocalHostName)"

if [[ ! -f "$KEY" ]]; then
	bold "Creando la llave SSH de esta máquina..."
	mkdir -p "$HOME/.ssh"
	ssh-keygen -q -t ed25519 -N "" -C "$KEY_TITLE" -f "$KEY"
fi

# La misma llave entra y firma
if [[ "$(git config --global user.signingkey)" == "$KEY.pub" ]]; then
	warn "GitHub ya conoce la llave de esta máquina"
elif gh ssh-key add "$KEY.pub" --title "$KEY_TITLE" --type authentication \
	&& gh ssh-key add "$KEY.pub" --title "$KEY_TITLE" --type signing; then
	git config --file "$HOME/.gitconfig" user.signingkey "$KEY.pub"
	git config --file "$HOME/.gitconfig" gpg.format ssh
	git config --file "$HOME/.gitconfig" commit.gpgsign true
	bold "GitHub ya conoce la llave: entra y firma commits"
	echo "Para que entre a un droplet, corre esto desde la compu de diario:"
	# Sin <<<: la compu de diario corre fish
	echo "  echo '$(cat "$KEY.pub")' | ssh HOST 'cat >> ~/.ssh/authorized_keys'"
else
	warn "No pude registrar la llave en GitHub. Corre esto y luego setup otra vez:"
	warn "  gh auth refresh -s admin:public_key,admin:ssh_signing_key"
fi
