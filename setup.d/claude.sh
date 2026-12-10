#!/bin/bash
# Claude Code: el binario, la skill de Rex y los servidores MCP. Su
# configuración la enlaza links.sh.

CLAUDE="$HOME/.local/bin/claude"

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
	if ha_url="$(op read "op://Developer/home-assistant-mcp/url" 2>/dev/null)"; then
		"$CLAUDE" mcp add --scope user --transport http home-assistant "$ha_url"
	else
		warn "No pude leer la URL de Home Assistant de 1Password. Cuando op tenga sesión, corre setup otra vez."
	fi
fi
