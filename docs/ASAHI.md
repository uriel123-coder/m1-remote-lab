# Asahi Linux en Mac M1 (8 GB)

## Por qué Asahi

En macOS, el escritorio + servicios de Apple se comen fácil **3–5 GB** en idle.  
Con **Fedora Asahi Remix Minimal/Server** puedes dejar el sistema en **~400–800 MB** en idle y el resto para Docker, agentes y compilaciones.

## Instalador oficial

Este repo **no reimplementa** el instalador. Llama al oficial:

```bash
curl https://alx.sh | sh
```

vía `scripts/macos/02-install-asahi.sh`.

Sitio / docs del proyecto: [https://asahilinux.org](https://asahilinux.org)

## Recomendaciones para 8 GB

| Elige | Evita |
|--------|--------|
| Fedora Asahi **Minimal** o **Server** | KDE Plasma / GNOME completos |
| zram (lo activa nuestro script) | swap en disco lento como único recurso |
| headless + SSH | apps GUI pesadas en la Mac |
| Docker con límites de log | docenas de contenedores a la vez |

## Arranque

En Apple Silicon el boot picker se abre **manteniendo el botón de encendido** (incluso con la manzana en pantalla) hasta “Cargando opciones de arranque”. Elige Asahi/Fedora.

**Si ese menú nunca aparece** (muy común): no hace falta. Usa **Ajustes → General → Disco de arranque**, o el diagnóstico:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/diagnostico-arranque.sh | bash
```

Guía: [NO-APARECE-DISCOS.md](./NO-APARECE-DISCOS.md) — **iCloud no bloquea esto**.

## Dual boot

Puedes dejar macOS en una partición y Asahi en otra. El instalador te pregunta el tamaño.  
Si la Mac “ya no la usas”, dale casi todo el disco a Linux.

## Wi‑Fi / GPU

Asahi mejora con el tiempo. En Fedora Asahi Remix la Wi‑Fi suele funcionar out-of-the-box en M1. Si algo de hardware falla, corre `asahi-diagnose` (si está instalado) y revisa el foro/wiki de Asahi.

## Después de instalar

Vuelve a este repo y:

```bash
sudo -E ./install.sh --phase linux
```
