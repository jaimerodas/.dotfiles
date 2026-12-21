#!/bin/bash
# Lo que necesita una máquina de Claude para trabajar sola, sin pantalla: no
# se duerme, se prende sola después de un apagón, no instala un macOS nuevo
# sin que yo esté, y se entra por SSH solo con llave. Casi todo pide sudo.

if [[ "$PROFILE" != claude ]]; then return 0; fi

# --- Energía: nunca se duerme; solo se apaga la pantalla ---
# autorestart solo existe en las Mac de escritorio, como la Mac mini
pm() { pmset -g | awk -v key="$1" '$1 == key { print $2 }'; }
if [[ "$(pm sleep)" == 0 && "$(pm autorestart)" == 1 ]]; then
	warn "La Mac ya no se duerme"
# womp la despierta por red; tcpkeepalive y ttyskeepawake mantienen vivas las
# sesiones de SSH
elif sudo pmset -a sleep 0 disksleep 0 displaysleep 5 autorestart 1 womp 1 tcpkeepalive 1 ttyskeepawake 1; then
	bold "La Mac ya no se duerme"
else
	warn "No pude cambiar la energía. Corre setup otra vez."
fi

# --- Firewall ---
FIREWALL=/usr/libexec/ApplicationFirewall/socketfilterfw
if "$FIREWALL" --getglobalstate | grep -q "is enabled"; then
	warn "El firewall ya está prendido"
elif sudo "$FIREWALL" --setglobalstate on >/dev/null; then
	bold "Firewall prendido"
else
	warn "No pude prender el firewall"
fi

# --- Los macOS nuevos se instalan a mano; los parches de seguridad, solos ---
UPDATES=/Library/Preferences/com.apple.SoftwareUpdate
if [[ "$(defaults read "$UPDATES" AutomaticallyInstallMacOSUpdates 2>/dev/null)" == 0 ]]; then
	warn "macOS ya no se actualiza solo"
elif sudo defaults write "$UPDATES" AutomaticallyInstallMacOSUpdates -bool false; then
	bold "macOS ya no se actualiza solo"
else
	warn "No pude apagar las actualizaciones automáticas de macOS"
fi

# --- SSH: Remote Login, con las llaves de mis otras compus ---
# Con Remote Login prendido, launchd escucha en el puerto 22. systemsetup pide
# Full Disk Access para la terminal, como el resto de setup.
if nc -z -G 2 127.0.0.1 22 &>/dev/null; then
	warn "Remote Login ya está prendido"
elif sudo systemsetup -f -setremotelogin on >/dev/null; then
	bold "Remote Login prendido"
else
	warn "No pude prender Remote Login. Préndelo en System Settings → General → Sharing."
fi

# Las llaves son las de mi cuenta de GitHub, menos las de las máquinas de
# Claude, que no entran unas a otras. Se agregan, nunca se quitan.
# Leerlas pide el permiso admin:public_key que github.sh le da a gh.
AUTHORIZED="$HOME/.ssh/authorized_keys"
github_keys="$(gh api user/keys --jq '.[] | select(.title | startswith("claude@") | not) | .key' 2>/dev/null || true)"
if [[ -z "$github_keys" ]]; then
	warn "No pude leer mis llaves de GitHub. Cuando gh tenga sesión, corre setup otra vez."
else
	(umask 077; touch "$AUTHORIZED")
	added=0
	while read -r key; do
		if ! grep -qF "$key" "$AUTHORIZED"; then
			echo "$key" >> "$AUTHORIZED"
			added=$((added + 1))
		fi
	done <<< "$github_keys"
	if [[ $added -gt 0 ]]; then bold "Llaves de GitHub nuevas en $AUTHORIZED: $added"; fi
fi

# Sin contraseña solo cuando ya hay una llave que entre; si no, nadie entraría.
# sshd lee este archivo en cada conexión: no hace falta reiniciarlo.
KEYS_ONLY=/etc/ssh/sshd_config.d/200-solo-llaves.conf
if [[ -f "$KEYS_ONLY" ]]; then
	warn "SSH ya solo acepta llaves"
elif [[ ! -s "$AUTHORIZED" ]]; then
	warn "SSH todavía acepta contraseña: no hay llaves en $AUTHORIZED."
elif printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\n' | sudo tee "$KEYS_ONLY" >/dev/null; then
	bold "SSH ya solo acepta llaves. Pruébalo desde la compu de diario: ssh $(scutil --get LocalHostName).local"
else
	warn "No pude apagar las contraseñas de SSH. Corre setup otra vez."
fi
