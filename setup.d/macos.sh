#!/bin/bash
# Preferencias de macOS: solo las que cambio de como vienen.
#
# Cada renglón es: dominio, llave, tipo, valor, y el nombre con el que se
# muestra. Los bool van como 1 o 0, que es como los imprime `defaults read`.
# Esquinas: 2=Mission Control, 3=ventanas de la app, 4=escritorio, 13=bloquear
PREFS="
com.apple.dock wvous-tl-corner int 2 Hot corner, top left: Mission Control
com.apple.dock wvous-tl-modifier int 0 Hot corner, top left: no modifier key
com.apple.dock wvous-tr-corner int 4 Hot corner, top right: desktop
com.apple.dock wvous-tr-modifier int 0 Hot corner, top right: no modifier key
com.apple.dock wvous-bl-corner int 3 Hot corner, bottom left: app windows
com.apple.dock wvous-bl-modifier int 0 Hot corner, bottom left: no modifier key
com.apple.dock wvous-br-corner int 13 Hot corner, bottom right: lock screen
com.apple.dock wvous-br-modifier int 0 Hot corner, bottom right: no modifier key
com.apple.dock autohide bool 1 Dock: hide automatically
com.apple.dock tilesize int 49 Dock: icon size
com.apple.dock mru-spaces bool 0 Spaces: reorder by recent use
com.apple.spaces spans-displays bool 1 Spaces: span all displays
com.apple.finder ShowStatusBar bool 1 Finder: status bar
com.apple.finder FXPreferredViewStyle string Nlsv Finder: list view
com.apple.finder NewWindowTarget string PfAF Finder: new windows open Recents
com.apple.screencapture location string ~/Downloads Screenshots: folder
com.apple.desktopservices DSDontWriteNetworkStores bool 1 Finder: no .DS_Store on network drives
NSGlobalDomain AppleInterfaceStyleSwitchesAutomatically bool 1 Appearance: switch light and dark automatically
com.apple.Safari HomePage string https://start.pati.to/ Safari: home page
com.apple.Safari NewWindowBehavior int 0 Safari: new windows open the home page
com.apple.Safari NewTabBehavior int 0 Safari: new tabs open the home page
com.apple.Safari IncludeDevelopMenu bool 1 Safari: Develop menu
com.apple.Safari.SandboxBroker ShowDevelopMenu bool 1 Safari: Develop menu, the copy WebKit reads
com.apple.Safari WebKitDeveloperExtrasEnabledPreferenceKey bool 1 Safari: Web Inspector
com.apple.Safari WebKitPreferences.developerExtrasEnabled bool 1 Safari: Web Inspector, the copy WebKit reads
com.apple.Safari ShowOverlayStatusBar bool 1 Safari: status bar
com.apple.Safari EnableNarrowTabs bool 1 Safari: narrow tabs
com.apple.Safari AutoFillCreditCardData bool 0 Safari: autofill credit cards
com.apple.Safari AutoFillFromAddressBook bool 0 Safari: autofill from contacts
com.apple.Safari AutoFillMiscellaneousForms bool 0 Safari: autofill other forms
com.apple.Safari PrivateBrowsingRequiresAuthentication bool 1 Safari: lock private windows
com.apple.Safari PrintHeadersAndFooters bool 0 Safari: print headers and footers
"

# Las de Safari solo se pueden escribir con Safari cerrado (si no, las pisa al
# salir) y después de que haya abierto una vez (antes no existe su carpeta).
# La terminal necesita Full Disk Access para escribirlas.
safari_blocked=""
if pgrep -xq Safari; then
	safari_blocked="Safari is open, so its settings were skipped. Quit it and run this again."
elif [[ ! -d "$HOME/Library/Containers/com.apple.Safari/Data" ]]; then
	safari_blocked="Safari has never been opened, so its settings were skipped. Open it once, quit it and run this again."
fi
safari_skipped=false

shown() { # tipo, valor
	case "$1 $2" in
		"bool 1") echo on ;;
		"bool 0") echo off ;;
		*) echo "${2:-not set}" ;;
	esac
}

changed=0
while read -r domain key type value name; do
	if [[ -z "$domain" ]]; then continue; fi
	current="$(defaults read "$domain" "$key" 2>/dev/null || true)"
	if [[ "$current" == "$value" ]]; then continue; fi
	if [[ "$domain" == com.apple.Safari && -n "$safari_blocked" ]]; then
		safari_skipped=true
		continue
	fi
	change="$name ($(shown "$type" "$current") → $(shown "$type" "$value"))"
	if ! wanted "$change"; then continue; fi
	# `defaults write -bool` solo acepta true o false
	if [[ "$type" == bool ]]; then
		if [[ "$value" == 1 ]]; then value=true; else value=false; fi
	fi
	if defaults write "$domain" "$key" "-$type" "$value"; then
		# En una compu nueva son casi todas: solo se dice cuántas
		if [[ $CHOOSING == no ]]; then echo "$change"; else bold "$change"; fi
		changed=$((changed + 1))
	elif [[ "$domain" == com.apple.Safari ]]; then
		# Una falla basta: las demás de Safari fallarían igual
		safari_blocked="I could not write Safari's settings. Give this terminal Full Disk Access and run this again."
		safari_skipped=true
	else
		warn "I could not write $domain $key"
	fi
done <<< "$PREFS"

if $safari_skipped; then warn "$safari_blocked"; fi
if [[ $changed -gt 0 ]]; then
	killall Dock Finder SystemUIServer || true
	if [[ $CHOOSING == no ]]; then bold "macOS settings applied: $changed"; fi
	bold "Some of them take effect after you log out"
elif ! $safari_skipped; then
	ok "The macOS preferences are already set"
fi
