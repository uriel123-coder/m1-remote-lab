# Conectar Cursor, Claude Code y Codex al lab M1

Todo entra por **SSH**. Si `ssh m1-lab` funciona, el resto es configuración del cliente.

## 0. Preparar SSH en tu PC

```bash
M1LAB_HOST=100.x.x.x   # IP Tailscale (preferida) o LAN
M1LAB_USER=lab         # o el usuario que creaste
./scripts/client/setup-ssh-config.sh

ssh m1-lab
```

Plantilla: `configs/ssh-client-config.example`

---

## Cursor

1. Instala la extensión **Remote - SSH** (si no viene incluida).
2. `Cmd/Ctrl + Shift + P` → **Remote-SSH: Connect to Host…**
3. Elige `m1-lab`.
4. Abre una carpeta en el remoto (`~/projects/...`).
5. La ventana de Cursor corre el agente/servidor **en la Mac M1**.

Tips:

- Usa Tailscale: no dependes de la IP LAN ni de estar en la misma Wi‑Fi.
- Si Cursor no encuentra el host, revisa `~/.ssh/config` y `ssh -v m1-lab`.
- Para menos RAM en el remoto: cierra extensiones que no uses en esa ventana.

---

## Claude Code

En tu PC (con Claude Code instalado):

```bash
ssh m1-lab
# dentro del remoto:
cd ~/tu-proyecto
claude
```

O configura el flujo que uses habitualmente apuntando el working directory al host remoto (misma sesión SSH / Remote de Cursor).

Requisitos en el lab (ya los pone `14-devtools.sh`): `git`, `node`/`npm` o el runtime que pida Claude Code.

---

## OpenAI Codex CLI

Igual: sesión SSH en el lab y ejecuta Codex ahí.

```bash
ssh m1-lab
codex
```

Si Codex corre en tu PC pero edita archivos remotos, monta el proyecto vía SSH/SFTP o trabaja directo en la sesión remota (recomendado en 8 GB: menos ida y vuelta).

---

## Otras apps compatibles con SSH

| App | Cómo |
|-----|------|
| VS Code | Remote - SSH → `m1-lab` |
| JetBrains Gateway | New Connection → SSH |
| Termius / Panic Prompt / Warp | Host SSH `m1-lab` |
| `scp` / `rsync` / `sftp` | `scp file m1-lab:~/` |
| Git over SSH | `git@m1-lab:...` (si expones un bare repo) |

---

## Variables / secrets en el remoto

No dejes API keys en el repo. En el lab:

```bash
# ejemplo
mkdir -p ~/.config/m1lab
echo 'export OPENAI_API_KEY=...' >> ~/.bashrc   # o usa un secret manager
```

Mejor: variables solo en tu sesión o en un gestor de secretos; el lab solo ejecuta.
