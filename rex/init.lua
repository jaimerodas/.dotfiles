-- cmd+k clears the terminal, as in Ghostty; the session picker moves to shift+cmd+k.
rex.bind("cmd+k", "com.superlogical.terminal.clear")
rex.bind("shift+cmd+k", "session.switch")

-- Después de un reinicio, Rex retoma las sesiones de Claude Code de ~/Developer
rex.set("resume.trust.claude.dir", "~/Developer")
