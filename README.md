# Dotfiles de Jaime

Si quieres instalar esto en chinga, corre lo siguiente en tu compu nueva. Al final va `main` para la de diario, o `claude` para una dedicada a Claude:

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/jaimerodas/.dotfiles/main/download)" download main
```

Antes, dale Full Disk Access a la terminal (System Settings → Privacy & Security). Sin eso el CLI de 1Password no ve la app y setup no puede escribir las preferencias de Safari.

Después queda a mano:

- En Safari, prender las extensiones y escoger el buscador.
- Abrir Postgres.app una vez.
- En `main`, instalar Downright y las fuentes Latino Gothic y Gotham.
- En `claude`, tener antes el token de una cuenta de servicio de 1Password, y al final correr desde la de diario el comando que setup imprime para los droplets.
