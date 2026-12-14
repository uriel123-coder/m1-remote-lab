# Insomnio — tapa cerrada sin apagar el lab

## El problema

Cierras la tapa → Linux suspende → se caen:

- sesiones SSH / Cursor Remote
- Docker builds
- Claude / Codex a mitad de tarea

Dejar la tapa **abierta** 24/7 gasta pantalla y calor. La solución es **seguir despierto con tapa cerrada y pantalla apagada**.

## Solución del repo: `m1lab-insomnia`

```bash
sudo ./install.sh --step insomnia

m1lab-insomnia on          # forever
m1lab-insomnia on 8h
m1lab-insomnia status
m1lab-insomnia off
```

Hace tres cosas a la vez:

1. `systemd-inhibit` → no sleep / no lid-suspend  
2. Backlight / DPMS → pantalla apagada dentro de la tapa  
3. Wi‑Fi powersave off → menos cortes en SSH  

También corre `always-on` (enmascara sleep targets a nivel sistema).

## Avisos

- **No** metas la laptop **encendida** en una mochila: se ahoga el calor.
- Enchúfala a corriente para 24/7.
- En Asahi **no** uses TLP / auto-cpufreq para “ahorrar batería del CPU”: el kernel Asahi ya lo hace.

## Alternativas externas

Ver tabla completa en [`CATALOGO.md`](CATALOGO.md) (Amphetamine Linux, lid-awake, keep-awake-gnome).
