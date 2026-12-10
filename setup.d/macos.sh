#!/bin/bash
# Preferencias de macOS: solo las que cambio de como vienen.
#
# Cada renglón es: dominio, llave, tipo, valor. Los bool van como 1 o 0, que
# es como los imprime `defaults read`.# Esquinas: 2=Mission Control, 3=ventanas de la app, 4=escritorio, 13=bloquear
PREFS="
com.apple.dock wvous-tl-corner int 2
com.apple.dock wvous-tl-modifier int 0
com.apple.dock wvous-tr-corner int 4
com.apple.dock wvous-tr-modifier int 0
com.apple.dock wvous-bl-corner int 3
com.apple.dock wvous-bl-modifier int 0
com.apple.dock wvous-br-corner int 13
com.apple.dock wvous-br-modifier int 0
com.apple.dock autohide bool 1
com.apple.dock tilesize int 49
com.apple.dock mru-spaces bool 0
com.apple.spaces spans-displays bool 1
com.apple.finder ShowStatusBar bool 1
com.apple.finder FXPreferredViewStyle string Nlsv
com.apple.finder NewWindowTarget string PfAF
com.apple.screencapture location string ~/Downloads
com.apple.desktopservices DSDontWriteNetworkStores bool 1
NSGlobalDomain AppleInterfaceStyleSwitchesAutomatically bool 1
"

changed=false
while read -r domain key type value; do
	if [[ -z "$domain" ]]; then continue; fi
	if [[ "$(defaults read "$domain" "$key" 2>/dev/null)" == "$value" ]]; then continue; fi
	# `defaults write -bool` solo acepta true o false
	if [[ "$type" == bool ]]; then
		if [[ "$value" == 1 ]]; then value=true; else value=false; fi
	fi
	defaults write "$domain" "$key" "-$type" "$value"
	echo "$domain $key = $value"
	changed=true
done <<< "$PREFS"

if $changed; then
	killall Dock Finder SystemUIServer || true
	bold "Preferencias de macOS aplicadas. Algunas piden cerrar sesión."
else
	warn "Las preferencias de macOS ya están"
fi
