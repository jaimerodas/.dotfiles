#!/bin/bash
# Acepta la licencia de Xcode e instala sus componentes. Mientras nadie la
# acepta, el compilador y git se niegan a correr.

xcodebuild=/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild
if [[ ! -x "$xcodebuild" ]]; then
	warn "Xcode no está instalado"
	return 0
fi
if "$xcodebuild" -checkFirstLaunchStatus && "$xcodebuild" -license check; then
	warn "Xcode ya está listo"
	return 0
fi

bold "Xcode pide aceptar su licencia. Hace falta tu contraseña."
sudo "$xcodebuild" -runFirstLaunch \
	|| warn "No pude preparar Xcode. Corre: sudo xcodebuild -runFirstLaunch"
