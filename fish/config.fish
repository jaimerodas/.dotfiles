# Homebrew y mise ya entraron al PATH en conf.d: ver conf.d/brew.fish.

# psql y pg_config de Postgres.app
fish_add_path -P /Applications/Postgres.app/Contents/Versions/latest/bin
# claude y los scripts de bin/. Al final, para que no le ganen a Homebrew.
fish_add_path -aP ~/.local/bin

# editor
set -gx VISUAL nova

# Added by OrbStack: command-line tools and integration
source ~/.orbstack/shell/init2.fish 2>/dev/null; or :
