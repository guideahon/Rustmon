# Rustmon

Monitor de procesos y recursos para Linux, integrado en Rustux Launcher.
Muestra procesos, CPU, memoria, discos, red, GPU, servicios e inicio automático.

Rustmon es un fork de [rproc de Trystan Sarrade](https://github.com/Trystan-SA/rproc),
escrito en Rust con Slint. Se conserva la licencia MIT y la atribución original
en `LICENSE`. La documentación original está en `UPSTREAM-README.md`.

## Compilar y abrir

```bash
cargo build --locked --release
./target/release/rustmon
```

En Rustux, usá `rustux-launcher install rustmon` y luego
`rustux-launcher launch rustmon`.

El muestreo en segundo plano es opcional y se controla desde la configuración.
Los datos propios se guardan en los directorios XDG bajo `rustmon`.
