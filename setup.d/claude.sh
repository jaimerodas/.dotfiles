#!/bin/bash
# Claude Code: sus preferencias, el binario, la skill de Rex y los servidores
# MCP. CLAUDE.md y la línea de estado los enlaza links.sh.

CLAUDE="$HOME/.local/bin/claude"
SETTINGS="$HOME/.claude/settings.json"

# --- Las preferencias, una sola vez ---
# claude/settings.json es un punto de partida: se copia si esta compu todavía
# no tiene el suyo, y de ahí en adelante cada compu lleva el suyo. No es un
# enlace porque Claude Code escribe ahí cosas de cada proyecto, y este repo
# es público. Va antes de instalar Claude Code, por si la instalación crea uno.
#
# Las de Claude pasan horas solas: van una semana atrás, en la versión estable,
# y cada sesión aparece en la app de Claude, que avisa cuando pide permiso.
# Esas llaves solo cuentan en ~/.claude/settings.json.
if [[ ! -e "$SETTINGS" ]]; then
	mkdir -p "$HOME/.claude"
	filter=.
	if [[ "$PROFILE" == claude ]]; then
		filter='. + {autoUpdatesChannel: "stable", remoteControlAtStartup: true}'
	fi
	jq "$filter" "$DOTFILES/claude/settings.json" > "$SETTINGS"
	bold "Preferencias de Claude copiadas"
fi

if [[ ! -x "$CLAUDE" ]]; then
	bold "Instalando Claude Code..."
	curl -fsSL https://claude.ai/install.sh | bash
fi

if command -v rex &>/dev/null && [[ ! -d "$HOME/.claude/skills/rex" ]]; then
	rex skill setup --agent claude
fi

has_mcp() { jq -e --arg name "$1" '.mcpServers[$name]' "$HOME/.claude.json" &>/dev/null; }

if ! has_mcp safari-mcp-stp; then
	"$CLAUDE" mcp add --scope user safari-mcp-stp -- \
		"/Applications/Safari Technology Preview.app/Contents/MacOS/safaridriver" --mcp
fi

# Home Assistant solo en la compu de diario. Su URL lleva un secreto, así que
# vive en 1Password y no en el repo.
if [[ "$PROFILE" == main ]] && ! has_mcp home-assistant; then
	if ha_url="$(op read "op://Developer/home-assistant-mcp/url")"; then
		"$CLAUDE" mcp add --scope user --transport http home-assistant "$ha_url"
	else
		warn "No pude leer la URL de Home Assistant de 1Password. Cuando op tenga sesión, corre setup otra vez."
	fi
fi
