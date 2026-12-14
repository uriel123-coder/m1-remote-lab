# Qué Linux usamos y por qué

## Distro: **Fedora Asahi Remix (Minimal / Server)**

| Elección | Motivo |
|----------|--------|
| **Asahi Linux** | Es el Linux **nativo** para Apple Silicon (M1). No es una VM lenta. |
| **Fedora Asahi Remix** | Es la edición “oficial” más cuidada hoy: Wi‑Fi, audio, etc. más listos. |
| **Minimal / Server** | Sin GNOME/KDE pesados → **más RAM libre** en un M1 de 8 GB. |
| Escritorio opcional | Si quieres pantalla: XFCE / LXQt / Sway (`./install.sh --phase desktop`). |

### Por qué no otras

| Opción | Por qué no es el default |
|--------|---------------------------|
| Quedarse en macOS | Consume más RAM en idle; sirve con `--phase macos-ssh` si no quieres reparticionar. |
| Ubuntu “genérico” x86 | No corre nativo en M1. |
| Debian Asahi / Arch Asahi | Válidos, pero Fedora Remix es el camino más simple para la mayoría. |
| GNOME/KDE full | Comen 1.5–3 GB solo el escritorio → mal para lab/agentes en 8 GB. |

El instalador oficial que lanzan nuestros scripts:

```bash
curl https://alx.sh | sh
```
