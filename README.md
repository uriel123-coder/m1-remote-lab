# m1-remote-lab

Convierte una **Mac M1 abandonada (8 GB RAM)** en un **servidor Linux remoto por SSH**, listo para:

- **Cursor** (Remote SSH)
- **Claude Code**
- **OpenAI Codex CLI**
- cualquier app que hable SSH (`scp`, `rsync`, VS Code, JetBrains Gateway, etc.)

El objetivo es gastar **la menor RAM posible**, dejar la máquina **siempre encendida** y poder entrar desde tu PC con una IP (LAN o Tailscale).

---

## Qué hace este repo

Un solo comando principal (`./install.sh`) orquesta scripts que:

1. En **macOS**: preparan el disco y lanzan el instalador oficial de **Asahi Linux** (Fedora Asahi Remix).
2. En **Linux**: instalan y configuran SSH, Docker, Tailscale, herramientas de desarrollo, tuneo low-RAM y “always-on”.
3. En **tu PC**: generan el bloque de `~/.ssh/config` para conectar en un clic.

También hay un camino **sin Linux**: dejar macOS y solo activar SSH mínimo.

---

## Requisitos

| Pieza | Detalle |
|--------|---------|
| Hardware | Mac Apple Silicon (M1/M2/…) — pensado para M1 8 GB |
| Acceso físico | Una vez, para instalar Asahi / primer boot |
| Red | Wi‑Fi o Ethernet; Tailscale recomendado para acceso fuera de casa |
| Corriente | La Mac debe quedar **enchufada** siempre |
| Backup | Haz backup antes de reparticionar |

---

## Instalación rápida

### 1) En la Mac (aún con macOS)

```bash
# Copia este repo a la Mac (USB, git clone, AirDrop…)
cd m1-remote-lab
chmod +x install.sh
./install.sh --phase asahi
```

Eso:

- verifica espacio en disco
- te pide confirmar backup
- lanza `curl https://alx.sh | sh` (instalador oficial Asahi)

En el instalador elige **Fedora Asahi Remix Minimal/Server** (sin escritorio pesado).

### 2) Después del reboot → ya en Linux

```bash
# Vuelve a clonar o copia el repo
cd m1-remote-lab

# Pon tu llave pública (desde un USB o pégala)
export SSH_PUBLIC_KEY="$(cat /ruta/a/id_ed25519.pub)"

# Opcional: auth key de Tailscale para no abrir navegador
# export TS_AUTHKEY="tskey-auth-..."

sudo -E ./install.sh --phase linux
```

Esto ejecuta **en orden**:

| Paso | Script | Qué instala / hace |
|------|--------|--------------------|
| base | `10-base-system.sh` | update + paquetes mínimos |
| ssh | `11-ssh-server.sh` | OpenSSH endurecido + llaves |
| docker | `12-docker.sh` | Docker Engine + límites de logs |
| tailscale | `13-tailscale.sh` | VPN mesh / IP `100.x` |
| devtools | `14-devtools.sh` | git, node, python, ripgrep, uv… |
| lowram | `15-low-ram-tune.sh` | zram, sysctl, apaga servicios pesados |
| always-on | `16-always-on.sh` | sin sleep/suspend + heartbeat |
| verify | `17-verify.sh` | checks finales + cómo conectar |

### 3) En tu PC (cliente)

```bash
# Instala Tailscale en tu PC y entra con la misma cuenta
M1LAB_HOST=100.x.x.x M1LAB_USER=lab ./scripts/client/setup-ssh-config.sh

ssh m1-lab
```

---

## Alternativa: quedarte en macOS

Si no quieres reparticionar:

```bash
./install.sh --phase macos-ssh
```

Activa Remote Login, ajusta `pmset` para no dormir en AC y deja lista la Mac para SSH. **Gasta más RAM** que Asahi.

---

## Conectar Cursor / Claude / Codex

Guía detallada: [`docs/CURSOR-CLAUDE-CODEX.md`](docs/CURSOR-CLAUDE-CODEX.md)

Resumen Cursor:

1. Extensión **Remote - SSH**
2. Connect to Host → `m1-lab`
3. Abre la carpeta del proyecto en el remoto

Cualquier CLI que use SSH funciona igual: `ssh m1-lab` y trabajas ahí.

---

## Comandos útiles

```bash
./install.sh --list              # ver todos los pasos
./install.sh --step docker       # solo un paso
./install.sh --phase verify      # re-verificar
FORCE=1 sudo -E ./install.sh --step ssh   # forzar reinstalación
```

Estado de pasos ya hechos: `~/.m1-remote-lab/done.*`  
Logs: `~/.m1-remote-lab/logs/`

---

## Estructura

```
install.sh                 ← orquestador
scripts/
  lib/                     ← helpers comunes
  macos/                   ← prep + Asahi + SSH en macOS
  linux/                   ← stack completo del lab
  client/                  ← config SSH en tu PC
configs/                   ← sshd, docker, sysctl
docs/                      ← guías en español
```

---

## Documentación

- [`docs/GUIA-RAPIDA.md`](docs/GUIA-RAPIDA.md) — de cero a SSH en pocos pasos
- [`docs/ASAHI.md`](docs/ASAHI.md) — notas del instalador Asahi en M1 8 GB
- [`docs/CURSOR-CLAUDE-CODEX.md`](docs/CURSOR-CLAUDE-CODEX.md) — clientes remotos
- [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) — problemas comunes

---

## Seguridad (importante)

- Usa **llaves SSH**, no solo contraseña.
- Preferible **Tailscale** a abrir el puerto 22 en el router a Internet.
- `PermitRootLogin no` viene en la config del repo.
- No subas tu `TS_AUTHKEY` ni llaves privadas a git.

---

## Licencia

MIT — úsalo, modifícalo, compártelo.
