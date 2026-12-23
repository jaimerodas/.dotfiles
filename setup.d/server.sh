#!/bin/bash
# Lo que necesita una máquina de Claude para trabajar sola, sin pantalla: no
# se duerme, se prende sola después de un apagón, no instala un macOS nuevo
# sin que yo esté, y se entra por SSH solo con llave. Casi todo pide sudo.

if [[ "$PROFILE" != claude ]]; then return 0; fi

# --- Energía: nunca se duerme; solo se apaga la pantalla ---
# autorestart solo existe en las Mac de escritorio, como la Mac mini
pm() { pmset -g | awk -v key="$1" '$1 == key { print $2 }'; }
if [[ "$(pm sleep)" == 0 && "$(pm autorestart)" == 1 ]]; then
	ok "The Mac never sleeps"
# womp la despierta por red; tcpkeepalive y ttyskeepawake mantienen vivas las
# sesiones de SSH
elif sudo pmset -a sleep 0 disksleep 0 displaysleep 5 autorestart 1 womp 1 tcpkeepalive 1 ttyskeepawake 1; then
	bold "The Mac no longer sleeps"
else
	warn "I could not change the power settings. Run setup again."
fi

# --- Firewall ---
FIREWALL=/usr/libexec/ApplicationFirewall/socketfilterfw
if "$FIREWALL" --getglobalstate | grep -q "is enabled"; then
	ok "The firewall is on"
elif sudo "$FIREWALL" --setglobalstate on >/dev/null; then
	bold "Turned on the firewall"
else
	warn "I could not turn on the firewall"
fi

# --- Los macOS nuevos se instalan a mano; los parches de seguridad, solos ---
UPDATES=/Library/Preferences/com.apple.SoftwareUpdate
if [[ "$(defaults read "$UPDATES" AutomaticallyInstallMacOSUpdates 2>/dev/null)" == 0 ]]; then
	ok "macOS does not upgrade itself"
elif sudo defaults write "$UPDATES" AutomaticallyInstallMacOSUpdates -bool false; then
	bold "macOS no longer upgrades itself"
else
	warn "I could not turn off automatic macOS upgrades"
fi

# --- SSH: Remote Login, con las llaves de mis otras compus ---
# Con Remote Login prendido, launchd escucha en el puerto 22. systemsetup pide
# Full Disk Access para la terminal, como el resto de setup.
if nc -z -G 2 127.0.0.1 22 &>/dev/null; then
	ok "Remote Login is on"
elif sudo systemsetup -f -setremotelogin on >/dev/null; then
	bold "Turned on Remote Login"
else
	warn "I could not turn on Remote Login. Turn it on in System Settings → General → Sharing."
fi

# Las llaves son las de mi cuenta de GitHub, menos las de las máquinas de
# Claude, que no entran unas a otras. Se agregan, nunca se quitan.
# Leerlas pide el permiso admin:public_key que github.sh le da a gh.
AUTHORIZED="$HOME/.ssh/authorized_keys"
github_keys="$(gh api user/keys --jq '.[] | select(.title | startswith("claude@") | not) | .key' 2>/dev/null || true)"
if [[ -z "$github_keys" ]]; then
	warn "I could not read your GitHub keys. When gh is logged in, run setup again."
else
	(umask 077; touch "$AUTHORIZED")
	added=0
	while read -r key; do
		if ! grep -qF "$key" "$AUTHORIZED"; then
			echo "$key" >> "$AUTHORIZED"
			added=$((added + 1))
		fi
	done <<< "$github_keys"
	if [[ $added -gt 0 ]]; then bold "New GitHub keys in $AUTHORIZED: $added"; fi
fi

# Sin contraseña solo cuando ya hay una llave que entre; si no, nadie entraría.
# sshd lee este archivo en cada conexión: no hace falta reiniciarlo.
KEYS_ONLY=/etc/ssh/sshd_config.d/200-solo-llaves.conf
if [[ -f "$KEYS_ONLY" ]]; then
	ok "SSH only accepts keys"
elif [[ ! -s "$AUTHORIZED" ]]; then
	warn "SSH still accepts passwords: there are no keys in $AUTHORIZED."
elif printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\n' | sudo tee "$KEYS_ONLY" >/dev/null; then
	bold "SSH now only accepts keys. Try it from the daily machine: ssh $(scutil --get LocalHostName).local"
else
	warn "I could not turn off SSH passwords. Run setup again."
fi
