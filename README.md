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

No viven en el repo, que es público. Viven en `~/.ssh/config.local` y viajan como un documento de 1Password. Si los cambias:

```bash
op document edit ssh-hosts ~/.ssh/config.local --vault Developer
```

En las otras máquinas, borra `~/.ssh/config.local` y corre setup.
