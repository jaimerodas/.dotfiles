#!/bin/bash
# Los hosts de SSH viven en ~/.ssh/config.local, fuera del repo, que es
# público. Viajan entre máquinas como una nota de 1Password, ssh-hosts, que
# se puede editar ahí mismo. Para bajarla otra vez, borra ~/.ssh/config.local
# y corre setup. Para subir lo que cambiaste aquí:
#   op item edit ssh-hosts --vault Developer "notesPlain=$(cat ~/.ssh/config.local)"

SSH_HOSTS="$HOME/.ssh/config.local"

chmod 700 "$HOME/.ssh"

if [[ -f "$SSH_HOSTS" ]]; then
	warn "Los hosts de SSH ya están"
	return 0
fi

ssh_hosts="$(op read "op://Developer/ssh-hosts/notesPlain" 2>/dev/null || true)"
if [[ -n "$ssh_hosts" ]]; then
	(umask 077; echo "$ssh_hosts" > "$SSH_HOSTS")
	bold "Bajé los hosts de SSH de 1Password"
else
	warn "No pude bajar los hosts de SSH de 1Password. Cuando op tenga sesión, corre setup otra vez."
fi
