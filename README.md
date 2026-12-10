# Dotfiles de Jaime

Configuran una Mac desde cero. Hay dos perfiles:

- `main`: mi compu de diario.
- `claude`: una máquina dedicada a Claude. Lleva lo mismo para programar, sin mis apps personales y sin la app de 1Password.

## En una compu nueva

Primero entra a la App Store con tu cuenta, para que se puedan instalar Xcode y las demás apps de ahí. Luego corre esto, con `main` o `claude` al final:

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/jaimerodas/.dotfiles/main/download)" download main
```

Baja el repo a `~/Developer/dotfiles` y corre `./setup main`. Se puede correr otra vez cuando sea: lo que ya está, lo salta.

## Lo que queda a mano

En la de diario:

- En 1Password, en Ajustes → Developer, prende el agente SSH y la integración con el CLI. Luego corre `./setup main` otra vez: baja los hosts de SSH y conecta Claude con Home Assistant.
- Abre Postgres.app una vez para que arranque el servidor.
- Instala Downright y las fuentes Latino Gothic y Gotham. No tienen cask.

En una de Claude:

- Antes de correr setup, crea en 1Password una cuenta de servicio que solo pueda leer la bóveda `Developer`. Setup te pide su token.
- Setup crea la llave SSH de la máquina y la registra en GitHub. Para que entre a los droplets, corre desde la de diario el comando que setup imprime.
- Abre Postgres.app una vez para que arranque el servidor.

Los secretos que kamal lee con `op read` tienen que vivir en la bóveda `Developer`: una cuenta de servicio no puede leer la bóveda `Personal`.

## Los hosts de SSH

No viven en el repo, que es público. Viven en `~/.ssh/config.local` y viajan como la nota `ssh-hosts` de 1Password, en la bóveda `Developer`. Edítalos ahí. Luego, en cada máquina, borra `~/.ssh/config.local` y corre setup.

## Los wallpapers

Viven en un bucket privado de B2. `sync-wallpapers` los sincroniza con `~/Pictures/Wallpapers`: sube lo que solo está en la compu y baja lo que solo está en el bucket. Corre solo los lunes a las 10, y a mano cuando quieras. Su log está en `~/Library/Logs/sync-wallpapers.log`.

Para agregar un wallpaper, ponlo en la carpeta. Para borrar uno, quítalo del bucket y de cada compu: la sincronización solo agrega.

La llave del bucket está en el item `b2-wallpapers` de 1Password.
