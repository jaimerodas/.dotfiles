#!/bin/bash
# Las máquinas de Claude se prenden solas: Rex abre al iniciar sesión, y con
# él vuelven las sesiones. La primera vez, macOS pregunta si la terminal puede
# controlar System Events. Su configuración la enlaza links.sh; su skill para
# Claude, claude.sh.
#
# `rex terminfo setup` no va: su guarda pide una línea con la ruta absoluta en
# ~/.ssh/config, que es un enlace a este repo. Rex usa xterm-256color sin ella.

if [[ "$PROFILE" != claude || ! -d /Applications/Rex.app ]]; then return 0; fi

EVENTS='tell application "System Events" to'
if osascript -e "$EVENTS get the name of every login item" 2>/dev/null | grep -q Rex; then
	warn "Rex ya abre al iniciar sesión"
elif osascript -e "$EVENTS make login item at end with properties {path:\"/Applications/Rex.app\", hidden:true}" >/dev/null; then
	bold "Rex abre al iniciar sesión"
else
	warn "No pude hacer que Rex abra al iniciar sesión. Agrégalo en System Settings → General → Login Items."
fi
