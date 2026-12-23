#!/bin/bash
# El Dock de la compu de diario: estas apps y carpetas, en este orden.
# La lista manda: lo que acomodes a mano en el Dock vuelve a su lugar la
# próxima vez que corra setup; update-dotfiles pregunta antes. Una app que no
# está instalada se salta.

if [[ "$PROFILE" != main ]]; then return 0; fi

# dock check dice "same" o qué cambiaría; dock apply lo cambia y dice "changed"
dock() {
	/usr/bin/python3 - "$1" <<'PYTHON'
import os, plistlib, subprocess, sys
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
    # Un separador o un enlace web no trae file-data
    urls = (t["tile-data"].get("file-data", {}).get("_CFURLString", t["tile-type"]) for t in tiles)
    return [os.path.basename(unquote(u).rstrip("/")) for u in urls]


try:
    exported = subprocess.run(["defaults", "export", "com.apple.dock", "-"],
                              capture_output=True, check=True).stdout
    dock = plistlib.loads(exported)
    apps = [tile(p, "file-tile") for p in APPS if os.path.isdir(p)]
    folders = [tile(os.path.expanduser(p), "directory-tile",
                    arrangement=order, showas=view, displayas=1)
               for p, order, view in FOLDERS if os.path.isdir(os.path.expanduser(p))]
    now = [names(dock.get("persistent-apps", [])), names(dock.get("persistent-others", []))]
    new = [names(apps), names(folders)]
    if now == new:
        print("same")
    elif sys.argv[1] == "check":
        missing = [n.removesuffix(".app") for n in sum(new, []) if n not in sum(now, [])]
        extra = [n.removesuffix(".app") for n in sum(now, []) if n not in sum(new, [])]
        changes = [f"{verb} {', '.join(items)}"
                   for verb, items in (("adds", missing), ("removes", extra)) if items]
        print("Dock: " + ("; ".join(changes) or "new order"))
    else:
        dock["persistent-apps"], dock["persistent-others"] = apps, folders
        subprocess.run(["defaults", "import", "com.apple.dock", "-"],
                       input=plistlib.dumps(dock), check=True)
        print("changed")
except Exception:
    pass
PYTHON
}

changes="$(dock check || true)"
if [[ "$changes" == same ]]; then
	ok "The Dock is already arranged"
elif [[ -z "$changes" ]]; then
	warn "I could not read the Dock"
elif wanted "$changes"; then
	if [[ "$(dock apply)" == changed ]]; then
		killall Dock
		bold "Arranged the Dock"
	else
		warn "I could not arrange the Dock"
	fi
fi
