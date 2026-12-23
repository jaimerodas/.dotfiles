#!/bin/bash
# Todos los symlinks del repo a su lugar. Van archivo por archivo, para que
# cada máquina pueda tener además archivos propios que no viven aquí.

# fish/functions/x.fish va a ~/.config/fish/functions/x.fish, y así los demás
link fish/config.fish "$HOME/.config/fish/config.fish"
for file in "$DOTFILES"/fish/functions/*.fish "$DOTFILES"/fish/conf.d/*.fish; do
	file="${file#"$DOTFILES"/}"
	link "$file" "$HOME/.config/$file"
done

for file in "$DOTFILES"/bin/*; do
	link "bin/$(basename "$file")" "$HOME/.local/bin/$(basename "$file")"
done

link zsh/zshenv "$HOME/.zshenv"
link zsh/zprofile "$HOME/.zprofile"
link zsh/zshrc "$HOME/.zshrc"

link git/config "$HOME/.config/git/config"
link git/ignore "$HOME/.config/git/ignore"
link ssh/config "$HOME/.ssh/config"

link mise/config.toml "$HOME/.config/mise/config.toml"

link rex/init.lua "$HOME/.config/rex/init.lua"

link claude/CLAUDE.md "$HOME/.claude/CLAUDE.md"
link claude/statusline-command.sh "$HOME/.claude/statusline-command.sh"

if [[ $LINKED -eq 0 ]]; then ok "The config is already linked"; else bold "Config files linked: $LINKED"; fi
