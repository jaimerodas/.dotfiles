#!/bin/bash
# El nombre de la Mac. Va antes que todo: la llave de GitHub de las máquinas
# de Claude lo lleva, y Tailscale y Rex lo toman cuando inician sesión.

# Una Mac nueva no tiene HostName: así se sabe que nadie la ha nombrado
if scutil --get HostName &>/dev/null; then
	ok "This Mac is already called $(scutil --get ComputerName)"
	return 0
fi

read -rp "What is this Mac called? (enter to keep the factory name) " name
if [[ -z "$name" ]]; then return 0; fi

# En la red va en minúsculas, sin acentos ni espacios: "Hal 9000" queda hal-9000
host="$(echo "$name" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null \
	| tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd 'a-z0-9-')"
if [[ -z "$host" ]]; then
	warn "\"$name\" does not leave a network name. Run setup again with letters or numbers."
	return 0
fi

if sudo scutil --set ComputerName "$name" \
	&& sudo scutil --set LocalHostName "$host" \
	&& sudo scutil --set HostName "$host"; then
	bold "This Mac is called $name ($host on the network)"
else
	warn "I could not change the name. Run setup again."
fi
