# AGENTS.md

Jaime Rodas's macOS dotfiles. The repo uses Spanish for commits, comments, and the README. The messages of `setup` and `update-dotfiles` are in English. The repo is public.

## Profiles

`./setup main` sets up the daily machine. `./setup claude` sets up a machine dedicated to Claude: the same development tools, no personal apps, and no 1Password app (it uses its own SSH key and a 1Password service account instead).

`./setup` saves the profile in `~/.config/dotfiles/profile`. `update-dotfiles` brings a configured machine up to date: it pulls the repo, then runs `./setup --update`, which reads that file.

## Structure

```
bin/                  # Personal scripts, symlinked into ~/.local/bin
Brewfile              # Homebrew packages for every machine
Brewfile.main         # Extra packages for the daily machine
download              # Bootstrap: Xcode CLI tools, clone to ~/Developer/dotfiles, run setup
setup                 # Orchestrator: Homebrew, the steps that need the user, the Brewfiles, the unattended steps
setup.d/              # Idempotent setup scripts
claude/               # Claude Code: CLAUDE.md, settings.json, status line
fish/                 # config.fish, conf.d/, functions/
git/                  # config (shared settings) and ignore
launchd/              # LaunchAgents; copied, not linked, so launchd always reads a regular file
mise/                 # config.toml (all language runtimes, and kamal)
rex/                  # Rex terminal config
ssh/                  # config (includes only; hosts stay out of the repo)
zsh/                  # zshenv, zprofile, zshrc: mise shims for non-fish shells
```

## Conventions

- **Symlinks**: every config is symlinked file by file from `setup.d/links.sh`, the only place that creates links. The one exception is `claude/settings.json`, which is copied once. A machine can keep its own untracked files next to them.
- **Location**: scripts find the repo from their own path. Never hardcode it.
- **Order**: `setup` runs everything that needs the user first (computer name, 1Password, default shell, git identity, GitHub login, server configuration), then the long unattended part. The one exception is `xcode.sh`, which runs again after `Brewfile` installs Xcode and may ask for the password there. Two casks in `Brewfile` install a `pkg`, so `brew bundle` can ask for the password too. The GitHub key title, Tailscale and Rex take the name at registration, so `name.sh` runs first. A new step that prompts goes in the first group.
- **One flow**: `setup` and `setup --update` run the same sections, listed once at the end of `setup`. `--update` does not ask about the Brewfile, runs `mise upgrade`, and does not mention the guide.
- **Preferences**: the steps in `PREFERENCES` (`wallpapers`, `dock`, `macos`) call `wanted "<description>"` right before each change. On a configured Mac (`links.sh` has run before) they run once to list the differences, and again to apply the ones the user chose. On a new Mac they run last and `wanted` always says yes. A new step that changes something people also change by hand goes in `PREFERENCES` and calls `wanted`.
- **Messages**: a step speaks only through `ok` (it was already fine, log only), `bold` (it changed something), `note` (instructions), `warn` (the user must act) and `failed` (a command failed; it shows the end of the log). Everything else goes to `~/Library/Logs/dotfiles.log`: wrap noisy commands in `quietly`.
- **Questions**: ask with `ask` or `input`, which use gum, only in the `System` section. The sections after `Apps` run without a keyboard, so a hidden question fails instead of waiting. `input` lifts gum's 400-character limit, because the 1Password token is longer.
- **Idempotency**: every script in setup.d/ checks state before it acts. Running `setup` again is safe.
- **Runtimes**: Ruby, Node, Go, Python, Bun and uv come from mise (`mise/config.toml`), never from the Brewfile. kamal is a mise tool too (`gem:kamal`), not a default gem: mise installs default gems only together with a Ruby, so a failed first install left kamal missing for good.
- **Personal data stays out**: name, email and signing key live in `~/.gitconfig`; SSH hosts in `~/.ssh/config.local`; the 1Password service account token in `~/.config/fish/conf.d/op-token.fish`. None is tracked.
- **Shared files**: one private B2 bucket holds what the machines share: `wallpapers/`, `fonts/mono/` (code fonts) and `fonts/other/`. `bin/sync-files` copies each one both ways, add-only, with `~/Pictures/Wallpapers`, `~/Library/Fonts/mono` and `~/Library/Fonts/other`. It skips a folder the machine does not have, and `files.sh` creates `fonts/other` on `main` only. Fonts stay out of the repo: most are licensed. A new kind of shared file is one more folder in the bucket and one more line in `sync-files`.
- **Secrets travel through 1Password**, vault `Developer`: the SSH hosts (note `ssh-hosts`), the Home Assistant MCP URL (item `home-assistant-mcp`) and the key of the shared files bucket (item `b2-setup-files`). Claude machines read them with a service account, which can read `Developer` but never the `Personal` or `Private` vaults, so deploy secrets must live in `Developer`.

## Things that are easy to break

- `fish/conf.d/brew.fish` must sort before Homebrew's `mise-activate.fish`. If Homebrew enters PATH after mise activates, Homebrew's node and python win over mise's.
- `git/config` is linked to `~/.config/git/config`. Write personal git settings with `git config --file ~/.gitconfig`, because `--global` writes into the tracked file when `~/.gitconfig` does not exist.
- `ssh/config` keeps the OrbStack `Include` before any `Host` or `Match` block, then Rex's guard, which must come before any `SetEnv` because ssh keeps the first one. It sets the 1Password agent in `Host *`, not `Match exec`: kamal reads this file with Net::SSH, which ignores `Match`, and deploys then fail to authenticate.
- The terminal that runs `setup` needs Full Disk Access. Without it macOS hides 1Password's data folder, so `op` sees no account and gives no error, and Safari's preferences cannot be written.
- `setup.d/server.sh` turns off SSH password logins as soon as `~/.ssh/authorized_keys` holds a key, and those keys come from the GitHub account. If a machine's key is not on GitHub, that machine cannot get in over SSH, only through Screen Sharing.
- `setup.d/wallpapers.sh` edits the undocumented file where macOS stores wallpaper choices. It was verified on macOS 27.2 only.
- Safari's Develop menu needs two keys in `setup.d/macos.sh`. On macOS 26.6.2 `IncludeDevelopMenu` went back to off by itself. WebKit also reads `com.apple.Safari.SandboxBroker ShowDevelopMenu`, so the script sets both. Not confirmed yet that this is enough.
- macOS ships bash 3.2, which reads part of a symbol as part of the variable name before it: `$green✓` prints garbage. Write `${green}✓`.
- `claude/settings.json` is a starting point, not the live file. `claude.sh` copies it to `~/.claude/settings.json` once, when the machine has none. On the `claude` profile the copy adds `autoUpdatesChannel: "stable"` and `remoteControlAtStartup: true`. Never link it: Claude Code writes project details there (the `autoMode` block), and this repo is public.

## Setup scripts (setup.d/)

Each script is sourced by `setup` and uses its helpers: `ok()`, `bold()`, `note()`, `warn()`, `failed()`, `ask()`, `input()`, `quietly()`, `link()`, `wanted()`, plus `$DOTFILES` and `$PROFILE`.

| Script | Purpose | Idempotency check |
|---|---|---|
| name.sh | Runs first. Asks for the computer name and sets `ComputerName`, plus a lowercase `LocalHostName` and `HostName` | `scutil --get HostName`, which a new Mac does not have |
| 1password.sh | Main: installs 1Password and waits until its CLI sees an account, then turns on its system password autofill. Claude: stores the service account token. When setup does not run from fish, it reads the token back from that file | `op account list`; the token file |
| fish.sh | Installs fish if missing and makes it the default shell | Reads the user's shell with `dscl` |
| git.sh | Prompts for name and email; on main, reads the signing key from 1Password | Checks global user.name and user.email |
| github.sh | Logs `gh` in and switches the repo remote from HTTPS to SSH. Claude profile: creates the machine's SSH key and registers it for access and signing | `gh auth status`, the remote URL, the key file and `user.signingkey` |
| links.sh | Symlinks every config | `link` skips a link that is already right; anything else in the way is kept as `.bak` |
| ssh.sh | Downloads the SSH hosts from 1Password | Checks `~/.ssh/config.local` |
| xcode.sh | Accepts the Xcode license and installs its components, with `sudo`. Runs twice: with the steps that need the user, and again after `Brewfile`, which is what installs Xcode. Without the license `brew`, `git`, `python3` and the compiler refuse to run | `xcodebuild -checkFirstLaunchStatus` and `-license check` |
| server.sh | Claude only, with `sudo`. Sets `pmset` so the Mac never sleeps and powers on after an outage. Turns on the firewall and Remote Login, and turns off automatic macOS upgrades. Adds the account's GitHub keys (except `claude@` ones) to `authorized_keys`, then turns off SSH password logins | `pmset -g`, `socketfilterfw --getglobalstate`, the `SoftwareUpdate` value, port 22, each key in `authorized_keys`, the `sshd_config.d` file |
| mise.sh | Installs the runtimes, without asking | `mise ls --global --missing` |
| claude.sh | Copies the starting `settings.json`, then installs Claude Code, the Rex skill and MCP servers | Checks that the machine has no settings file, the binary and `~/.claude.json` |
| rex.sh | Installs Rex's terminfo entry and its ssh guard. `ssh/config` includes the guard, because Rex does not edit a linked `~/.ssh/config`. Claude only: adds Rex to the Login Items, so sessions come back after a reboot | `rex terminfo status` says `Ready`; the login items from System Events |
| files.sh | Connects the B2 bucket in rclone, creates the folders this machine syncs, loads the weekly `sync-files` agent | Checks the rclone remote and the loaded agent |
| wallpapers.sh | Points the desktop at `~/Pictures/Wallpapers` | Checks the folder each desktop uses |
| dock.sh | Main only. Sets the Dock to the apps and folders listed in the script, in that order. The list wins over manual changes, but on a configured Mac it asks first | Compares the names in the Dock with the list |
| macos.sh | Applies a table of `defaults` values, Safari's included | Compares each current value; Safari rows wait until Safari is closed and has run once |

## When making changes

- New tools go in a Brewfile, with their config in a dedicated directory and a `link` line in `setup.d/links.sh`.
- Fish functions go in `fish/functions/<name>.fish`.
- Never commit personal data, IP addresses or secrets.
