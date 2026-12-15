# M1Lab — app visual premium (estilo Tailscale+)

Si la app **se cerraba sola** en el lab: ya quedó corregido (ventana keep-alive + logs en `~/.m1lab/app.log`). Reinstala con los comandos de abajo.

Panel con **marca, logo, botones grandes** y dos modos:

| Mac | Instalación | Uso |
|-----|-------------|-----|
| **Trabajo (cliente)** | `M1LAB_ROLE=client` | SSH, pantalla, ambos, varios hosts |
| **Lab (servidor)** | `M1LAB_ROLE=lab` | Tailscale, Compartir, no-dormir, copiar datos |

Interfaz web local (look premium) empaquetada como **M1Lab.app**.

## Cliente

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=client M1LAB_HOST=192.168.0.230 M1LAB_USER=urielnakach bash
```

## Lab

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/install-app.sh | M1LAB_ROLE=lab bash
```

Abre **M1Lab** (carpeta Aplicaciones). Si macOS avisa: clic derecho → Abrir.

## Qué verás

- Logo / nombre **M1Lab**
- Estado en vivo (SSH, VNC, Tailscale)
- Botones principales: Terminal, Pantalla, Las dos
- Hosts múltiples
- En lab: always-on + ajustes de compartir
