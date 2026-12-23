#!/bin/bash
# Lo personal de git: nombre, correo y firma. Vive en ~/.gitconfig, fuera del
# repo. Lo que es igual en todas las máquinas está en git/config.
#
# Se escribe con --file y no con --global: si ~/.gitconfig no existe, --global
# escribiría en ~/.config/git/config, que es un archivo del repo.

LOCAL_GITCONFIG="$HOME/.gitconfig"

if git config --global user.name &>/dev/null && git config --global user.email &>/dev/null; then
	ok "Git already has a name and an email"
	return 0
fi

if ! ask "Configure git?"; then return 0; fi

git_name="$(input "Your name, for commits")"
git_email="$(input "Your email, for commits")"
# Un valor vacío contaría como ya configurado la próxima vez
if [[ -z "$git_name" || -z "$git_email" ]]; then
	warn "Git still needs your name and email. Run setup again."
	return 0
fi
git config --file "$LOCAL_GITCONFIG" user.name "$git_name"
git config --file "$LOCAL_GITCONFIG" user.email "$git_email"

# En la compu de diario los commits los firma 1Password, y la llave pública
# sale de ahí: es el item de la llave SSH. En las de Claude firma la llave de
# la máquina: eso lo hace github.sh.
if [[ "$PROFILE" == main ]]; then
	signing_key="$(op read "op://Private/mxpg6jq54t5q7w7bpbhudxvnxy/public key" || true)"
	if [[ -z "$signing_key" ]]; then
		signing_key="$(input "I could not read the signing key from 1Password. Paste it, or press enter to not sign.")"
	fi
	if [[ -n "$signing_key" ]]; then
		git config --file "$LOCAL_GITCONFIG" user.signingkey "$signing_key"
		git config --file "$LOCAL_GITCONFIG" gpg.format ssh
		git config --file "$LOCAL_GITCONFIG" gpg.ssh.program /Applications/1Password.app/Contents/MacOS/op-ssh-sign
		git config --file "$LOCAL_GITCONFIG" commit.gpgsign true
	fi
fi

bold "Git is configured"
