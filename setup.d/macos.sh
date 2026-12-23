#!/bin/bash
# Preferencias de macOS: solo las que cambio de como vienen.
#
# Cada renglón es: dominio, llave, tipo, valor. Los bool van como 1 o 0, que
# es como los imprime `defaults read`.
# Esquinas: 2=Mission Control, 3=ventanas de la app, 4=escritorio, 13=bloquear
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
com.apple.Safari HomePage string https://start.pati.to/
com.apple.Safari NewWindowBehavior int 0
com.apple.Safari NewTabBehavior int 0
com.apple.Safari IncludeDevelopMenu bool 1
com.apple.Safari.SandboxBroker ShowDevelopMenu bool 1
com.apple.Safari WebKitDeveloperExtrasEnabledPreferenceKey bool 1
com.apple.Safari WebKitPreferences.developerExtrasEnabled bool 1
com.apple.Safari ShowOverlayStatusBar bool 1
com.apple.Safari EnableNarrowTabs bool 1
com.apple.Safari AutoFillCreditCardData bool 0
com.apple.Safari AutoFillFromAddressBook bool 0
com.apple.Safari AutoFillMiscellaneousForms bool 0
com.apple.Safari PrivateBrowsingRequiresAuthentication bool 1
com.apple.Safari PrintHeadersAndFooters bool 0
"

# Las de Safari solo se pueden escribir con Safari cerrado (si no, las pisa al
# salir) y después de que haya abierto una vez (antes no existe su carpeta).
# La terminal necesita Full Disk Access para escribirlas.
safari_ready=true
if pgrep -xq Safari || [[ ! -d "$HOME/Library/Containers/com.apple.Safari/Data" ]]; then safari_ready=false; fi
safari_skipped=false

changed=false
while read -r domain key type value; do
	if [[ -z "$domain" ]]; then continue; fi
	current="$(defaults read "$domain" "$key" 2>/dev/null || true)"
	if [[ "$current" == "$value" ]]; then continue; fi
	if [[ "$domain" == com.apple.Safari ]] && ! $safari_ready; then
		safari_skipped=true
		continue
	fi
	if ! wanted "$domain $key: ${current:-sin valor} → $value"; then continue; fi
	# `defaults write -bool` solo acepta true o false
	if [[ "$type" == bool ]]; then
		if [[ "$value" == 1 ]]; then value=true; else value=false; fi
	fi
	if defaults write "$domain" "$key" "-$type" "$value"; then
		echo "$domain $key = $value"
		changed=true
	elif [[ "$domain" == com.apple.Safari ]]; then
		# Una falla basta: las demás de Safari fallarían igual
		safari_ready=false
		safari_skipped=true
	else
		warn "No pude escribir $domain $key"
	fi
done <<< "$PREFS"

if $safari_skipped; then
	warn "Faltan las preferencias de Safari. Piden Safari cerrado, que ya haya abierto una vez, y Full Disk Access para esta terminal." >&2
fi
if $changed; then
	killall Dock Finder SystemUIServer || true
	bold "Preferencias de macOS aplicadas. Algunas piden cerrar sesión."
else
	warn "Las preferencias de macOS se quedan como están"
fi
