# Dotfiles de Jaime

Configuran una Mac desde cero. Hay dos perfiles:

- `main`: mi compu de diario.
- `claude`: una máquina dedicada a Claude. Lleva lo mismo para programar, sin mis apps personales y sin la app de 1Password.

## En una compu nueva

Corre esto, con `main` o `claude` al final:

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/jaimerodas/.dotfiles/main/download)" download main
```

Baja el repo a `~/Developer/dotfiles` y corre `./setup main`. Se puede correr otra vez cuando sea: lo que ya está, lo salta.

Setup pide primero todo lo que necesita de ti, y después corre solo:

1. Instala Homebrew, que pide tu contraseña.
2. Instala 1Password y espera a que inicies sesión y prendas, en Ajustes → Developer, el agente SSH y la integración con el CLI. De ahí salen los secretos de los pasos que siguen. Aprovecha esa pausa para entrar a la App Store.
3. Pregunta tu nombre y correo para git, y abre el navegador para entrar a GitHub.
4. Instala las apps y los lenguajes, enlaza la configuración, baja los hosts de SSH y los wallpapers, y aplica las preferencias de macOS. Esta parte es la larga. Algún instalador puede pedir tu contraseña a la mitad.

En una máquina de Claude no hay app de 1Password. En el paso 2, setup pide el token de una cuenta de servicio: créala antes en 1Password, con permiso de solo leer la bóveda `Developer`, una por máquina. En el paso 3, setup crea la llave SSH de la máquina y la registra en GitHub.

## Lo que queda a mano

- Abre Postgres.app una vez para que arranque el servidor.
- En la de diario, instala Downright y las fuentes Latino Gothic y Gotham. No tienen cask.
- En una de Claude, para que entre a los droplets, corre desde la de diario el comando que setup imprime.

Los secretos que kamal lee con `op read` tienen que vivir en la bóveda `Developer`: una cuenta de servicio no puede leer la bóveda `Personal`.

## Los hosts de SSH

No viven en el repo, que es público. Viven en `~/.ssh/config.local` y viajan como la nota `ssh-hosts` de 1Password, en la bóveda `Developer`. Edítalos ahí. Luego, en cada máquina, borra `~/.ssh/config.local` y corre setup.

## Los wallpapers

Viven en un bucket privado de B2. `sync-wallpapers` los sincroniza con `~/Pictures/Wallpapers`: sube lo que solo está en la compu y baja lo que solo está en el bucket. Corre solo los lunes a las 10, y a mano cuando quieras. Su log está en `~/Library/Logs/sync-wallpapers.log`.

Para agregar un wallpaper, ponlo en la carpeta. Para borrar uno, quítalo del bucket y de cada compu: la sincronización solo agrega.

La llave del bucket está en el item `b2-wallpapers` de 1Password.
