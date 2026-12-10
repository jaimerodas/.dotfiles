#!/bin/bash
# Lo personal de git: nombre, correo y firma. Vive en ~/.gitconfig, fuera del
# repo. Lo que es igual en todas las máquinas está en git/config.
#
# Se escribe con --file y no con --global: si ~/.gitconfig no existe, --global
# escribiría en ~/.config/git/config, que es un archivo del repo.

LOCAL_GITCONFIG="$HOME/.gitconfig"

if git config --global user.name &>/dev/null && git config --global user.email &>/dev/null; then
	warn "Git ya tiene nombre y correo"
	return 0
fi

if ! ask "¿Configurar git?"; then return 0; fi

read -rp "Nombre: " git_name
read -rp "Correo: " git_email
git config --file "$LOCAL_GITCONFIG" user.name "$git_name"
git config --file "$LOCAL_GITCONFIG" user.email "$git_email"

# En la compu de diario los commits los firma 1Password. En las de Claude,
# la llave de la máquina: eso lo hace identity.sh.
if [[ "$PROFILE" == main ]]; then
	echo "La llave pública para firmar está en 1Password, en el item de la llave SSH."
	read -rp "Llave pública (enter para no firmar): " signing_key
	if [[ -n "$signing_key" ]]; then
		git config --file "$LOCAL_GITCONFIG" user.signingkey "$signing_key"
		git config --file "$LOCAL_GITCONFIG" gpg.format ssh
		git config --file "$LOCAL_GITCONFIG" gpg.ssh.program /Applications/1Password.app/Contents/MacOS/op-ssh-sign
		git config --file "$LOCAL_GITCONFIG" commit.gpgsign true
	fi
fi

bold "Git configurado"
