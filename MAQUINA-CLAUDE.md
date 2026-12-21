# Mac dedicada a Claude

El perfil `claude` deja una Mac mini lista para correr Claude Code todo el día, sin pantalla. Sigue los pasos en orden el día que la configures.

```mermaid
flowchart LR
  subgraph mac["En la Mac, con monitor"]
    p1["1. Primer arranque"]
    p3["3. Terminar a mano"]
  end
  subgraph solo["Setup corre solo"]
    p2["2. Correr setup"]
  end
  subgraph laptop["Desde la compu de diario"]
    p4["4. Conectarse"]
    p5["5. Simulacro"]
  end
  p1 --> p2 --> p3 --> p4 --> p5
```

## Antes de empezar

Ten listo este equipo:

- Un cable Ethernet al router.
- Un dummy plug HDMI, o la app [BetterDisplay](https://github.com/waydabber/BetterDisplay). Sin pantalla, macOS usa una pantalla virtual lenta, y Screen Sharing se ve mal.
- Un monitor, un teclado y un mouse, para los pasos 1 a 3.

Y estas cuentas:

- Una suscripción de Claude. Remote Control no funciona con una API key.
- Una cuenta de Tailscale.
- El token de una cuenta de servicio de 1Password que lea el vault `Developer`.
- La llave SSH de la compu de diario en GitHub, como llave de acceso. Setup copia las llaves de GitHub a la Mac y luego apaga las contraseñas de SSH.
- Rex y la app de Claude en la compu de diario y en el iPhone.

Si la Mac va a compilar apps de iOS, prepárale su propio Apple ID:

1. Crea el Apple ID, con tu número de teléfono para los códigos.
2. Guarda su contraseña en el vault `Developer`.
3. En App Store Connect → Users and Access, invítalo a tu equipo con el rol Developer.

## 1. Primer arranque

1. Si la Mac ya se usó, bórrala: System Settings → General → Transfer or Reset → Erase All Content and Settings.
2. Conecta el Ethernet y empieza Setup Assistant.
3. Crea tu cuenta con el mismo nombre corto de la compu de diario. Así las rutas son iguales en las dos, y `ssh <nombre>` no necesita usuario.
4. Usa una contraseña que no uses en ningún otro lado, y guárdala en 1Password. El inicio de sesión automático la guarda casi sin protección.
5. Si pregunta si tu Apple Account puede restablecer la contraseña, di que no. Sin FileVault, Recovery la restablece igual.
6. No prendas FileVault. El inicio de sesión automático lo necesita apagado.
7. No entres a tu Apple Account ni a iCloud. Arriba en System Settings tiene que seguir diciendo "Sign in".
8. Instala las actualizaciones de macOS.
9. Prende Screen Sharing: System Settings → General → Sharing. Desde aquí puedes seguir desde la compu de diario, con la app Screen Sharing: la Mac aparece en Network, en el Finder. Así copias y pegas entre las dos.
10. En la App Store, entra con tu Apple ID principal desde su menú: Store → Sign In. Solo entra a Media & Purchases. El Brewfile instala Xcode y TestFlight de ahí.
11. Dale Full Disk Access a Terminal: System Settings → Privacy & Security → Full Disk Access.
12. Cierra Terminal con ⌘Q y ábrela otra vez.

## 2. Correr setup

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/jaimerodas/.dotfiles/main/download)" download claude
```

Las preguntas llegan en este orden:

1. Un diálogo para instalar las Command Line Tools de Xcode. Instálalas y da enter en Terminal.
2. Homebrew pide tu contraseña y un enter.
3. "¿Instalar las apps del Brewfile?": `y`.
4. "¿Cómo se llama esta Mac?": por ejemplo `Hal 9000`. En la red queda `hal-9000`, y la llave de GitHub, Tailscale y Rex usan ese nombre.
5. El token de 1Password. Cópialo en la compu de diario y pégalo con ⌘V en la ventana de Screen Sharing. La pregunta no muestra lo que pegas: da enter.
6. "¿Dejar fish como shell por defecto?": `y`, y tu contraseña.
7. "¿Configurar git?": `y`, tu nombre y tu correo.
8. GitHub: anota el código que muestra `gh` y da enter. Cierra el Safari que abre. En la compu de diario, abre https://github.com/login/device, escribe el código y aprueba.
9. Tu contraseña, para la configuración de servidor.

Entre preguntas, setup puede pedir tu contraseña otra vez para `sudo`.

Durante la parte larga, acepta estas tres cosas:

- Tu contraseña, para dos instaladores y la licencia de Xcode.
- La extensión de sistema de Tailscale, en System Settings → Privacy & Security.
- Que Terminal controle System Events, para que Rex abra al iniciar sesión.

Si algo falla, corre `~/Developer/dotfiles/setup claude` otra vez. Cada paso se salta lo que ya está hecho.

Al final, abre Safari una vez, ciérralo y corre `~/Developer/dotfiles/setup claude` otra vez. Las preferencias de Safari piden que Safari ya haya abierto.

## 3. Terminar a mano

1. Prende el inicio de sesión automático: System Settings → Users & Groups.
2. Abre Tailscale desde la barra de menú y elige Log in. Si macOS lo pide, acepta la extensión de sistema y la VPN.
3. Tailscale abre Safari con un link que empieza con `https://login.tailscale.com/a/`. Cópialo de la barra de direcciones.
4. En la compu de diario, abre ese link y aprueba la Mac. El link sirve en cualquier navegador.
5. En la consola de Tailscale, en Machines, elige Disable key expiry para la Mac. Si no, la Mac sale de la tailnet en unos meses.
6. Abre Postgres.app una vez.
7. Abre Rex. En Settings → Server, inicia sesión en Tailscale con el mismo truco del link, y prende Serve over Tailscale. Rex es otra máquina en la tailnet: apaga también su vencimiento.
8. En un panel de Rex, corre `claude`. Copia el link de inicio de sesión con `c`, ábrelo en el navegador y aprueba.
9. En Claude Code, abre `/config` y prende "Push when actions required".
10. Si le preparaste un Apple ID, entra con él en Xcode → Settings → Accounts.

## 4. Conectarse desde la compu de diario

En los comandos, `<nombre>` es el nombre de red de la Mac y `<usuario>` es su cuenta.

1. Corre `ssh <usuario>@<nombre>.local`. Si dice "Permission denied (publickey)", tu llave no está en GitHub. Agrégala y corre setup en la Mac otra vez.
2. Agrega la Mac a `~/.ssh/config.local`:

    ```
    Host <nombre>
      HostName <nombre>
      User <usuario>
      ServerAliveInterval 30
    ```

3. Sube el archivo a 1Password, para que las otras máquinas lo reciban:

    ```bash
    op item edit ssh-hosts --vault Developer "notesPlain=$(cat ~/.ssh/config.local)"
    ```

4. En Rex, conéctate a `ssh://<nombre>`. En ese panel, corre `rex server tailscale pair` y escanea el QR con el iPhone.
5. Deja entrar a la Mac a cada droplet:

    ```bash
    ssh <nombre> cat .ssh/id_ed25519.pub | ssh <droplet> 'cat >> ~/.ssh/authorized_keys'
    ```

6. Abre Screen Sharing y conéctate a `<nombre>`.
7. Desconecta el monitor, el teclado y el mouse de la Mac. Conecta el dummy plug.

## 5. Simulacro

Hazlo desde el iPhone con datos, sin Wi-Fi.

1. Reinicia la Mac con `sudo shutdown -r now`.
2. Desconéctala de la corriente 10 segundos y vuelve a conectarla. La Mac arranca sola.
3. Revisa que `ssh <nombre>` y `tailscale status` respondan.
4. Revisa que Rex en el iPhone conecte y retome las sesiones de Claude en `~/Developer`.
5. Revisa que la app de Claude muestre la sesión de la Mac en línea, y mándale un mensaje.
6. Revisa que Screen Sharing conecte.

Si Rex no abre después de reiniciar, agrégalo a mano en System Settings → General → Login Items.

## Si no puedes entrar por SSH

Conéctate con Screen Sharing y borra `/etc/ssh/sshd_config.d/200-solo-llaves.conf`. Las contraseñas de SSH vuelven a funcionar.
