#!/bin/bash
# Los archivos que comparten mis compus viven en un bucket de B2: los
# wallpapers y las fuentes. bin/sync-files los sincroniza una vez a la semana.
# Cada compu sincroniza las carpetas que tiene: todas llevan los wallpapers y
# las fuentes de código; solo la de diario lleva las demás fuentes.

AGENT="com.jaimerodas.sync-files"

mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/Library/Fonts/mono"
if [[ "$PROFILE" == main ]]; then mkdir -p "$HOME/Library/Fonts/other"; fi

# --- Limpieza de cuando el bucket era solo de wallpapers ---
# Se puede borrar cuando ninguna compu tenga ya la tarea sync-wallpapers.
if launchctl print "gui/$UID/com.jaimerodas.sync-wallpapers" &>/dev/null; then
	launchctl bootout "gui/$UID/com.jaimerodas.sync-wallpapers"
fi
rm -f "$HOME/Library/LaunchAgents/com.jaimerodas.sync-wallpapers.plist" "$HOME/.local/bin/sync-wallpapers"
for old in wallpapers wallpapers-b2; do
	if rclone listremotes 2>/dev/null | grep -qx "$old:"; then rclone config delete "$old"; fi
done

# --- El bucket: su llave está en 1Password, en el item b2-setup-files ---
if ! rclone listremotes 2>/dev/null | grep -qx "setup-files:"; then
	b2_id="$(op read "op://Developer/b2-setup-files/keyID" || true)"
	b2_key="$(op read "op://Developer/b2-setup-files/applicationKey" || true)"
	b2_bucket="$(op read "op://Developer/b2-setup-files/bucket" || true)"
	if [[ -n "$b2_id" && -n "$b2_key" && -n "$b2_bucket" ]]; then
		rclone config create setup-files-b2 b2 account="$b2_id" key="$b2_key" >/dev/null
		rclone config create setup-files alias remote="setup-files-b2:$b2_bucket" >/dev/null
		bold "Bucket de archivos conectado"
	else
		warn "No pude leer la llave del bucket. Revisa el item b2-setup-files en 1Password y corre setup otra vez."
	fi
fi

# --- La tarea semanal, y la primera sincronización ---
# El plist se copia en vez de enlazarse, para que launchd lea un archivo
# normal. No probé si carga un symlink. Si el plist del repo cambia:
# launchctl bootout gui/$UID/com.jaimerodas.sync-files y setup.
if ! rclone listremotes 2>/dev/null | grep -qx "setup-files:"; then
	return 0
fi
if launchctl print "gui/$UID/$AGENT" &>/dev/null; then
	warn "Los archivos del bucket ya se sincronizan cada semana"
	return 0
fi
mkdir -p "$HOME/Library/LaunchAgents"
cp "$DOTFILES/launchd/$AGENT.plist" "$HOME/Library/LaunchAgents/$AGENT.plist"
launchctl bootstrap "gui/$UID" "$HOME/Library/LaunchAgents/$AGENT.plist"
bold "Sincronizando wallpapers y fuentes por primera vez..."
"$DOTFILES/bin/sync-files" || warn "La sincronización falló. Corre sync-files para ver por qué."
# En una compu nueva macOS no vio las fuentes recién bajadas hasta reiniciar
# su servicio de fuentes, que vuelve a arrancar solo.
# ponytail: solo aquí. Si las fuentes que llegan después con la tarea semanal
# tampoco aparecen, mover esta línea a bin/sync-files.
killall fontd 2>/dev/null || true
