#!/bin/bash
# Los wallpapers viven en un bucket de B2. bin/sync-wallpapers los sincroniza
# con ~/Pictures/Wallpapers una vez a la semana, y el escritorio rota las
# fotos de esa carpeta.

WALLPAPERS="$HOME/Pictures/Wallpapers"
AGENT="com.jaimerodas.sync-wallpapers"

# --- El bucket: su llave está en 1Password, en el item b2-wallpapers ---
if ! rclone listremotes 2>/dev/null | grep -qx "wallpapers:"; then
	b2_id="$(op read "op://Developer/b2-wallpapers/keyID" || true)"
	b2_key="$(op read "op://Developer/b2-wallpapers/applicationKey" || true)"
	b2_bucket="$(op read "op://Developer/b2-wallpapers/bucket" || true)"
	if [[ -n "$b2_id" && -n "$b2_key" && -n "$b2_bucket" ]]; then
		rclone config create wallpapers-b2 b2 account="$b2_id" key="$b2_key" >/dev/null
		rclone config create wallpapers alias remote="wallpapers-b2:$b2_bucket" >/dev/null
		bold "Bucket de wallpapers conectado"
	else
		warn "No pude leer la llave del bucket de wallpapers. Llena el item b2-wallpapers en 1Password y corre setup otra vez."
	fi
fi

# --- La tarea semanal, y la primera sincronización ---
# El plist se copia en vez de enlazarse, para que launchd lea un archivo
# normal. No probé si carga un symlink. Si el plist del
# repo cambia: launchctl bootout gui/$UID/com.jaimerodas.sync-wallpapers y setup.
if rclone listremotes 2>/dev/null | grep -qx "wallpapers:" && ! launchctl print "gui/$UID/$AGENT" &>/dev/null; then
	mkdir -p "$HOME/Library/LaunchAgents"
	cp "$DOTFILES/launchd/$AGENT.plist" "$HOME/Library/LaunchAgents/$AGENT.plist"
	launchctl bootstrap "gui/$UID" "$HOME/Library/LaunchAgents/$AGENT.plist"
	bold "Sincronizando los wallpapers por primera vez..."
	"$DOTFILES/bin/sync-wallpapers" || warn "La sincronización falló. Corre sync-wallpapers para ver por qué."
fi

# --- El escritorio ---
# macOS no tiene un comando para esto: se edita el archivo donde guarda los
# wallpapers, que no está documentado. Probado en macOS 27.2. Si un macOS
# nuevo lo cambia, este paso avisa y la carpeta se escoge a mano en Ajustes.
if [[ -n "$(ls "$WALLPAPERS" 2>/dev/null)" ]]; then
	case "$(/usr/bin/python3 - "$WALLPAPERS" <<'PYTHON'
import pathlib, plistlib, sys

folder = pathlib.Path(sys.argv[1]).as_uri() + "/"
index = pathlib.Path.home() / "Library/Application Support/com.apple.wallpaper/Store/Index.plist"
binary = plistlib.FMT_BINARY
choice = {
    "Provider": "com.apple.wallpaper.choice.image",
    "Files": [],
    "Configuration": plistlib.dumps({"type": "imageFolder", "url": {"relative": folder}}, fmt=binary),
}
every_15_minutes = plistlib.dumps(
    {"values": {"shuffleFrequency": {"picker": {"_0": {"id": "shuffle_every_15_minutes"}}}}}, fmt=binary
)

def folders(content):
    try:
        return [plistlib.loads(c["Configuration"])["url"]["relative"] for c in content["Choices"]]
    except Exception:
        return []

# Cada pantalla y cada espacio tiene su "Desktop". Todos van a la carpeta.
def point(node):
    changed = False
    if isinstance(node, dict):
        content = node.get("Desktop", {}).get("Content")
        if content is not None and folders(content) != [folder]:
            content["Choices"] = [choice]
            content.setdefault("EncodedOptionValues", every_15_minutes)
            changed = True
        for child in node.values():
            changed = point(child) or changed
    return changed

try:
    store = plistlib.loads(index.read_bytes())
    if point(store):
        index.write_bytes(plistlib.dumps(store, fmt=binary))
        print("changed")
    else:
        print("same")
except Exception:
    print("failed")
PYTHON
	)" in
		changed)
			killall WallpaperAgent 2>/dev/null || true
			bold "El escritorio ya rota los wallpapers de $WALLPAPERS"
			;;
		same) warn "El escritorio ya usa los wallpapers" ;;
		# Vacío también es falla: python3 no corre sin la licencia de Xcode
		*)
			warn "No pude apuntar el escritorio a $WALLPAPERS. Escoge la carpeta a mano en Ajustes → Fondo de pantalla."
			;;
	esac
fi
