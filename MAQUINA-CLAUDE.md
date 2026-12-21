# Mac dedicada a Claude

El perfil `claude` deja una Mac lista para correr Claude Code todo el día, sin pantalla.

## Antes de correrlo

- En Setup Assistant, no prendas FileVault ni entres a iCloud.
- Usa una contraseña que no uses en ningún otro lado. El inicio de sesión automático la guarda casi sin protección.
- Entra a la App Store (Store → Sign In). El Brewfile instala Xcode de ahí.
- Prende Screen Sharing (System Settings → General → Sharing). Si SSH falla, es la otra forma de entrar.
- Dale Full Disk Access a la terminal (System Settings → Privacy & Security) y ábrela otra vez.
- Ten a la mano el token de una cuenta de servicio de 1Password que lea el vault `Developer`.
- Revisa que la llave SSH de la compu de diario esté en GitHub como llave de acceso. Setup copia las llaves de GitHub a la máquina y luego apaga las contraseñas de SSH.

## Correrlo

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/jaimerodas/.dotfiles/main/download)" download claude
```

Al final abre Safari una vez, ciérralo y corre `~/Developer/dotfiles/setup claude` otra vez.

## Después

- Prende el inicio de sesión automático (System Settings → Users & Groups).
- Abre Tailscale e inicia sesión. En la consola de Tailscale, apaga el vencimiento de la llave de la máquina.
- Abre Postgres.app una vez.
- Abre Rex. En Settings → Server, inicia sesión en Tailscale y prende Serve over Tailscale.
- En un panel de Rex, corre `claude` e inicia sesión. Luego abre `/config` y prende "Push when actions required".
- Si la máquina va a compilar apps de iOS, entra a Xcode → Settings → Accounts con su propio Apple ID.
- Desde la compu de diario, deja entrar a la máquina a cada droplet:
  `ssh <máquina> cat .ssh/id_ed25519.pub | ssh <droplet> 'cat >> ~/.ssh/authorized_keys'`
- Haz el simulacro: reinicia la máquina, desconéctala de la corriente y revisa que vuelvan SSH, Tailscale, Rex y la sesión de Claude.
