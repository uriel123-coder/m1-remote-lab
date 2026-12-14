# Listo para todo — crear lo que sea en la Mac

La idea: la Mac no es solo “un SSH”. Es una **estación de agentes** donde, si hace falta un CLI, un MCP o un runtime, **se instala solo** con un comando.

## Fase recomendada

```bash
sudo -E SSH_PUBLIC_KEY="$(cat tu.pub)" ./install.sh --phase linux-agent
```

Incluye: core (SSH/Docker/Tailscale/low-RAM/insomnia) + Cockpit + Portainer + **Claude Code** + **Codex** + **gh** + **MCP kit** + CLI **`m1lab`**.

---

## El comando mágico: `m1lab`

| Comando | Qué hace |
|---------|----------|
| `m1lab doctor` | Diagnóstico |
| `m1lab ready` / `m1lab vps` | ¿Soy un VPS shell ya? |
| `m1lab list` | Catálogo de tools |
| `m1lab install claude codex gh` | Instala del catálogo |
| `m1lab get "necesito ffmpeg y jq"` | Entiende el pedido e instala |
| `m1lab run <cmd>` | Corre aceptando y/yes/términos solo |
| `m1lab yes <cmd>` | `yes \| cmd` |
| `m1lab move a b` | Mueve (con sudo si hace falta) |
| `m1lab install apt:postgresql` | Paquete del distro |
| `m1lab install npm:typescript` | npm global (en `~/.local`) |
| `m1lab mcp init` | MCP filesystem/memory/fetch/git |
| `m1lab workspace mi-app` | Crea `~/projects/mi-app` |

Detalle VPS: [`VPS-SHELL.md`](VPS-SHELL.md)

### Para agentes (Cursor / Claude / Codex)

En `~/projects/AGENTS.md` queda escrito: si falta algo, pide:

```bash
m1lab get "…"
```

Así el agente no se queda trabado: **instala y sigue**.

---

## Flujo típico “crear cualquier cosa”

```bash
ssh m1-lab
m1lab doctor
m1lab workspace tienda-web
cd ~/projects/tienda-web

# Si el agente pide Node extra, Postgres, etc.:
m1lab get "necesito postgresql y pnpm"

claude    # o codex, o Cursor Remote ya conectado
```

---

## MCP

```bash
m1lab mcp init
m1lab mcp show
```

Escribe:

- `~/.config/m1lab/mcp/mcp.json`
- `~/.cursor/mcp.json` (Cursor Remote)

Servers base: filesystem (`~/projects`), memory, fetch, git.  
GitHub MCP: `m1lab install mcp-github` + token.

---

## Qué queda fuera a propósito (8 GB)

- No instala K8s completo por defecto (sí puedes `m1lab install kubectl helm`)
- Coolify es opcional (`m1lab install coolify`) — pesa RAM
- Desktop es opcional (`./install.sh --phase desktop`)

El resto: si está en el catálogo o en apt/npm/pip/cargo/go, **`m1lab` lo pone**.
