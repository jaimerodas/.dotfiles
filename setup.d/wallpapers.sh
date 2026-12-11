#!/bin/bash
# El escritorio rota las fotos de ~/Pictures/Wallpapers, la carpeta que
# setup.d/files.sh sincroniza con el bucket.

WALLPAPERS="$HOME/Pictures/Wallpapers"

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
