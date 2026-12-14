# m1lab — Mac M1 → lab remoto (como un VPS)

Convierte una **Mac M1 abandonada** en un servidor Linux siempre prendido.  
Desde **otra Mac** (o PC) entras con **Tailscale + SSH** usando Cursor, Terminal, Termius, Claude, Codex, etc.

**Linux:** Fedora Asahi Remix Minimal (nativo en M1, poca RAM).

---

## En 3 pasos

### A) Mac M1 lab (una sola vez, frente a la máquina)

```bash
git clone https://github.com/uriel123-coder/m1-remote-lab.git
cd m1-remote-lab
chmod +x install.sh

# 1. Instala Asahi Linux (reparte disco — haz backup antes)
./install.sh --phase asahi
# Reinicia y elige Fedora Asahi Minimal/Server

# 2. Ya dentro de Linux — TODO el stack (SSH, Docker, Tailscale, agentes, VPS shell…)
export SSH_PUBLIC_KEY="$(cat ~/.ssh/id_ed25519.pub)"   # o la .pub de tu OTRA Mac
# Si la llave está en un USB: cat /Volumes/.../id_ed25519.pub
sudo -E ./install.sh --phase linux-agent

# 3. Anota cómo conectar
m1lab connect
```

Deja la Mac **enchufada**. No vuelvas a correr el install cada día.

### B) Tu otra Mac (cliente — cada día)

1. Instala [Tailscale](https://tailscale.com/download/mac) → misma cuenta que el lab.  
2. Copia este repo (o solo la carpeta) y corre:

```bash
git clone https://github.com/uriel123-coder/m1-remote-lab.git
cd m1-remote-lab
chmod +x cliente.sh
./cliente.sh
# te pide la IP 100.x de Tailscale y el usuario del lab
ssh m1-lab
```

3. **Cursor** → Remote-SSH → host **`m1-lab`**.

---

## Qué queda instalado (`linux-agent`)

| Pieza | Para qué |
|--------|----------|
| OpenSSH + llaves | Entrar desde cualquier app SSH |
| Tailscale | IP `100.x` desde cualquier red |
| Docker + Portainer | Contenedores |
| Cockpit + fail2ban | Panel admin + seguridad básica |
| Claude Code + Codex + gh | Agentes en la Mac |
| MCP kit | Tools para Cursor/Claude |
| `m1lab` CLI | Instalar/mover/aceptar prompts solo |
| VPS shell | sudo sin password, sin preguntas `[Y/n]` |
| insomnia | Tapa cerrada sin suspender |
| Ollama (opcional) | `m1lab install ollama` — IA local 1B–2B |

---

## Comandos útiles en el lab

```bash
m1lab connect              # tarjeta para Cursor / Termius / etc.
m1lab doctor               # qué hay / qué falta
m1lab get "necesito ffmpeg"
m1lab workspace mi-app
m1lab install ollama       # IA open source
m1lab-insomnia on          # tapa cerrada OK
```

---

## Docs (si las necesitas)

| Archivo | Tema |
|---------|------|
| [`docs/CONECTAR.md`](docs/CONECTAR.md) | Entrar desde apps |
| [`docs/USAR-DESDE-OTRA-MAC.md`](docs/USAR-DESDE-OTRA-MAC.md) | Cliente en otra Mac |
| [`docs/LINUX-ELEGIDO.md`](docs/LINUX-ELEGIDO.md) | Por qué Asahi/Fedora |
| [`docs/IA-OPENSOURCE.md`](docs/IA-OPENSOURCE.md) | Ollama / modelos |
| [`docs/VPS-SHELL.md`](docs/VPS-SHELL.md) | Auto-aceptar términos |
| [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) | Problemas |

---

## Seguridad

Lab **personal**. Tailscale > abrir el puerto 22 a Internet.  
`sudo` sin password es a propósito (modo VPS). No lo uses en una PC compartida.

## Licencia

MIT
