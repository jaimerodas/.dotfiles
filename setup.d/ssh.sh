#!/bin/bash
# Los hosts de SSH viven en ~/.ssh/config.local, fuera del repo, que es
# público. Viajan entre máquinas como un documento de 1Password:
#   la primera vez:  op document create ~/.ssh/config.local --title ssh-hosts --vault Developer
#   si cambian:      op document edit ssh-hosts ~/.ssh/config.local --vault Developer
# Para bajarlos otra vez, borra ~/.ssh/config.local y corre setup.

SSH_HOSTS="$HOME/.ssh/config.local"

chmod 700 "$HOME/.ssh"

if [[ -f "$SSH_HOSTS" ]]; then
	warn "Los hosts de SSH ya están"
	return 0
fi

if op document get ssh-hosts --vault Developer --out-file "$SSH_HOSTS" &>/dev/null; then
	bold "Bajé los hosts de SSH de 1Password"
else
	warn "No pude bajar los hosts de SSH de 1Password. Cuando op tenga sesión, corre setup otra vez."
fi
