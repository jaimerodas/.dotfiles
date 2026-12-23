# Dotfiles de Jaime

Si quieres instalar esto en chinga, dale Full Disk Access a la terminal (System Settings → Privacy & Security) y entra a la App Store. Luego corre esto en tu compu nueva:

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/jaimerodas/.dotfiles/main/download)" download main
```

Al final abre Safari una vez, ciérralo, corre `update-dotfiles` en una terminal nueva y marca todo con ctrl+a. Luego prende las extensiones de Safari, escoge el buscador, abre Postgres.app una vez e instala Downright.

Para poner al día una compu que ya está configurada, corre `update-dotfiles`. Baja lo nuevo del repo, actualiza las apps y los lenguajes, y pregunta antes de cambiar una preferencia de macOS, el Dock o el fondo. Si dice que no sabe el perfil de la compu, corre `update-dotfiles main` (o `claude`) esa vez.

Para una Mac dedicada a Claude, sigue [MAQUINA-CLAUDE.md](MAQUINA-CLAUDE.md).
