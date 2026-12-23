#!/bin/bash
# Rex trae su propia entrada de terminfo, xterm-rex. Su guarda de ssh le manda
# xterm-256color a los hosts que no la tienen. ssh/config ya incluye la guarda,
# porque Rex no toca un ~/.ssh/config que es enlace. Rex solo escribe la guarda
# si ssh ya la lee, y ssh solo la lee si existe: por eso el touch.
#
# Las máquinas de Claude se prenden solas: Rex abre al iniciar sesión, y con
# él vuelven las sesiones. La primera vez, macOS pregunta si la terminal puede
# controlar System Events. Su configuración la enlaza links.sh; su skill para
# Claude, claude.sh.

if ! command -v rex &>/dev/null; then return 0; fi

if rex terminfo status --autostart=false 2>/dev/null | grep -q '^Ready'; then
	ok "Rex's terminfo is ready"
else
	mkdir -p "$HOME/.config/rex"
	touch "$HOME/.config/rex/ssh_config"
	if rex terminfo setup --autostart=false >/dev/null; then
		bold "Installed Rex's terminfo and its ssh guard"
	else
		warn "I could not install Rex's terminfo. Run: rex terminfo setup"
	fi
fi

if [[ "$PROFILE" != claude || ! -d /Applications/Rex.app ]]; then return 0; fi

EVENTS='tell application "System Events" to'
if osascript -e "$EVENTS get the name of every login item" 2>/dev/null | grep -q Rex; then
	ok "Rex already opens at login"
elif osascript -e "$EVENTS make login item at end with properties {path:\"/Applications/Rex.app\", hidden:true}" >/dev/null; then
	bold "Rex now opens at login"
else
	warn "I could not make Rex open at login. Add it in System Settings → General → Login Items."
fi
