#!/bin/bash
# El Dock de la compu de diario: estas apps y carpetas, en este orden.
# La lista manda: lo que acomodes a mano en el Dock vuelve a su lugar la
# próxima vez que corra setup. Una app que no está instalada se salta.

if [[ "$PROFILE" != main ]]; then return 0; fi

case "$(/usr/bin/python3 - <<'PYTHON'
import os, plistlib, subprocess
from urllib.parse import quote, unquote

APPS = """
/Applications/1Password.app
/Applications/Safari.app
/Applications/Google Chrome.app
/System/Applications/Messages.app
/System/Applications/FindMy.app
/System/Applications/iPhone Mirroring.app
/Applications/GeForceNOW.app
/Applications/Telegram.app
/Applications/WhatsApp.app
/Applications/Antinote.app
/Applications/Rex.app
""".split("\n")

# Carpeta: orden (1 nombre, 2 fecha en que llegó) y vista (0 automática, 1 abanico)
FOLDERS = [("~/Downloads", 2, 1), ("~/Documents", 1, 0), ("~/Developer", 1, 0)]


def tile(path, kind, **options):
    url = "file://" + quote(path) + "/"
    data = {"file-data": {"_CFURLString": url, "_CFURLStringType": 15}, **options}
    return {"tile-type": kind, "tile-data": data}


def names(tiles):
    urls = (t["tile-data"]["file-data"]["_CFURLString"] for t in tiles)
    return [os.path.basename(unquote(u).rstrip("/")) for u in urls]


try:
    exported = subprocess.run(["defaults", "export", "com.apple.dock", "-"],
                              capture_output=True, check=True).stdout
    dock = plistlib.loads(exported)
    apps = [tile(p, "file-tile") for p in APPS if os.path.isdir(p)]
    folders = [tile(os.path.expanduser(p), "directory-tile",
                    arrangement=order, showas=view, displayas=1)
               for p, order, view in FOLDERS if os.path.isdir(os.path.expanduser(p))]
    if (names(dock.get("persistent-apps", [])) == names(apps)
            and names(dock.get("persistent-others", [])) == names(folders)):
        print("same")
    else:
        dock["persistent-apps"], dock["persistent-others"] = apps, folders
        subprocess.run(["defaults", "import", "com.apple.dock", "-"],
                       input=plistlib.dumps(dock), check=True)
        print("changed")
except Exception:
    pass
PYTHON
)" in
	changed)
		killall Dock
		bold "Dock acomodado"
		;;
	same) warn "El Dock ya está acomodado" ;;
	*) warn "No pude acomodar el Dock" ;;
esac
