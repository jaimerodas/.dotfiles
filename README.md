# Dotfiles de Jaime

Si quieres instalar esto en chinga, corre lo siguiente en tu compu nueva. Al final va `main` para la de diario, o `claude` para una dedicada a Claude:

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/jaimerodas/.dotfiles/main/download)" download main
```

Después queda a mano:

- Abrir Postgres.app una vez.
- En `main`, instalar Downright y las fuentes Latino Gothic y Gotham.
- En `claude`, tener antes el token de una cuenta de servicio de 1Password, y al final correr desde la de diario el comando que setup imprime para los droplets.
