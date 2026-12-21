#!/bin/bash
# El nombre de la Mac. Va antes que todo: la llave de GitHub de las máquinas
# de Claude lo lleva, y Tailscale y Rex lo toman cuando inician sesión.

# Una Mac nueva no tiene HostName: así se sabe que nadie la ha nombrado
if scutil --get HostName &>/dev/null; then
	warn "Esta Mac ya se llama $(scutil --get ComputerName)"
	return 0
fi

read -rp "¿Cómo se llama esta Mac? (enter para dejar el nombre de fábrica) " name
if [[ -z "$name" ]]; then return 0; fi

# En la red va en minúsculas, sin acentos ni espacios: "Hal 9000" queda hal-9000
host="$(echo "$name" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null \
	| tr '[:upper:]' '[:lower:]' | tr ' ' '-' | tr -cd 'a-z0-9-')"
if [[ -z "$host" ]]; then
	warn "\"$name\" no deja un nombre de red. Corre setup otra vez con letras o números."
	return 0
fi

if sudo scutil --set ComputerName "$name" \
	&& sudo scutil --set LocalHostName "$host" \
	&& sudo scutil --set HostName "$host"; then
	bold "Esta Mac se llama $name ($host en la red)"
else
	warn "No pude cambiar el nombre. Corre setup otra vez."
fi
