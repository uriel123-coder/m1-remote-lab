# Escritorio con pantalla y poca RAM

Quieres **ver** la Mac (panel, Wi‑Fi GUI, etc.) pero que no se coma los 8 GB.

## Ranking práctico (Asahi / Fedora)

1. **Sway** — el más liviano con Wayland usable. Sin iconos “Windows-like”.
2. **XFCE** — recomendado en este repo: panel, menú, Thunar, fácil.
3. **LXQt** — equivalente moderno a LXDE.
4. Evita GNOME/KDE como sesión 24/7 en 8 GB si el host es lab/SSH.

## Instalar

```bash
# default XFCE
sudo ./install.sh --step desktop

# o:
sudo M1LAB_DESKTOP=sway ./install.sh --step desktop
sudo M1LAB_DESKTOP=lxqt ./install.sh --step desktop
```

## Modo servidor vs modo pantalla

```bash
# La mayor parte del tiempo (agentes, Docker, SSH):
sudo systemctl set-default multi-user.target
sudo reboot

# Cuando necesites GUI local:
sudo systemctl set-default graphical.target
sudo reboot
# o: sudo systemctl start graphical.target
```

## Tip 8 GB

- Desktop solo cuando estés frente a la máquina.
- Agentes (Cursor/Claude/Codex) por SSH headless.
- Cierra el browser cuando no lo uses (es lo que más RAM come).
