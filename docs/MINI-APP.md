# M1Lab — mini app visual (botones)

App chica con botones para manejar el lab. Hay **dos roles** (cambia dentro de la app):

| Mac | Rol | Qué hace |
|-----|-----|----------|
| **Tu Mac de trabajo** | Cliente | SSH, pantalla, varias IPs/hosts, Tailscale |
| **Mac lab** | Lab | IPs, abrir Compartir, no-dormir, copiar datos |

Se puede usar **terminal y pantalla a la vez**.

## Instalar en tu Mac (cliente)

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=client M1LAB_HOST=192.168.0.230 M1LAB_USER=urielnakach bash
```

Queda en `~/Applications/M1Lab.app` — ábrela o arrástrala al Dock.

## Instalar en la Mac lab

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=lab bash
```

## Requisitos

- macOS + Command Line Tools (`python3` + `tkinter`)
- Sin Homebrew

Si macOS bloquea la app: clic derecho → Abrir (una vez).
