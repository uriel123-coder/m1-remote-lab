# Después del install — cómo ENTRAR (para siempre)

Los scripts de `./install.sh` se corren **una vez** (o cuando quieras actualizar).  
Cuando terminan, la Mac **no se apaga ni “deja de servir”**: queda como un **VPS encendido** esperando conexiones.

```
Tu PC  ──Tailscale/SSH──►  Mac M1 (siempre on)
         Cursor / Termius / Claude / Codex / scp …
```

---

## 1) Qué queda corriendo en la Mac (sin que hagas nada)

| Servicio | Para qué |
|----------|----------|
| **sshd** | Entrar por SSH desde cualquier app |
| **Tailscale** | IP fija tipo `100.x.x.x` desde cualquier red |
| **insomnia / always-on** | No se duerme al cerrar la tapa |
| **Docker** | Contenedores cuando los uses |
| **Cockpit** (opcional) | Panel web `https://100.x:9090` |

No tienes que volver a correr el install cada día. Solo dejas la Mac **enchufada**.

---

## 2) La app de red: **Tailscale** (creo que te referías a eso)

1. En la **Mac lab** ya quedó instalado por el script (`tailscale up`).
2. En **tu PC** (y celular si quieres): instala [Tailscale](https://tailscale.com/download) e inicia sesión con **la misma cuenta**.
3. En el admin de Tailscale ves la Mac con nombre + IP `100.x.x.x`.

Esa IP es la que pones en **todas** las apps.

> Si estás en la misma Wi‑Fi también sirve la IP LAN (`192.168…`), pero Tailscale es la que funciona desde la calle / otra casa.

---

## 3) Meter la Mac en cualquier app que hable SSH

Primero en **tu PC** (una vez):

```bash
M1LAB_HOST=100.x.x.x M1LAB_USER=lab ./scripts/client/setup-ssh-config.sh
# prueba:
ssh m1-lab
```

Luego en cada app:

### Cursor
Remote-SSH → Connect to Host → **`m1-lab`**  
Ahí abres carpetas `~/projects/...` y el agente trabaja **en la Mac**.

### Termius / Warp / Prompt / PuTTY / Windows Terminal
Host: `100.x.x.x` (o `m1-lab` si leen `~/.ssh/config`)  
User: el de la Mac (`lab` u otro)  
Auth: tu llave `id_ed25519`

### Claude Code / Codex
```bash
ssh m1-lab
cd ~/projects/mi-app
claude    # o codex
```

### VS Code / JetBrains Gateway
Igual: Remote SSH → mismo host `m1-lab`.

### Archivos (como un disco remoto)
```bash
scp archivo m1-lab:~/projects/
rsync -av ./carpeta m1-lab:~/projects/carpeta
```
O SFTP en FileZilla / Cyberduck → mismo host/usuario/llave.

### Panel web (Cockpit)
En el navegador: `https://100.x.x.x:9090`  
(mejor solo por Tailscale)

### Docker UI (Portainer)
```bash
ssh -L 9443:127.0.0.1:9443 m1-lab
```
Luego: `https://127.0.0.1:9443` en tu PC.

---

## 4) Resumen en una frase

**Install = preparar la Mac una vez.**  
**Después = la Mac espera; tú entras desde Tailscale + SSH con Cursor, Termius, Claude, Codex, lo que sea.**

Para imprimir IPs otra vez en la Mac:

```bash
m1lab vps
./scripts/client/print-connection-info.sh
# o:
./install.sh --phase verify
```
