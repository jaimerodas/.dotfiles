#!/bin/bash
# Acepta la licencia de Xcode e instala sus componentes. Mientras nadie la
# acepta, el compilador y git se niegan a correr.

xcodebuild=/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild
if [[ ! -x "$xcodebuild" ]]; then
	ok "Xcode is not installed"
	return 0
fi
if quietly "$xcodebuild" -checkFirstLaunchStatus && quietly "$xcodebuild" -license check; then
	ok "Xcode is ready"
	return 0
fi

bold "Xcode needs its license accepted. That takes your password."
# `-license accept` es el comando que pide Xcode; `-runFirstLaunch` instala
# además los componentes que pediría al abrirlo por primera vez.
{ quietly sudo "$xcodebuild" -license accept && quietly sudo "$xcodebuild" -runFirstLaunch; } \
	|| warn "I could not prepare Xcode. Run: sudo xcodebuild -license accept"
