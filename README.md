# m1-remote-lab

Convierte **Macs M1 abandonadas** (y otras laptops) en **labs remotos tipo VPS**: SSH 24/7, poca RAM, listos para **Cursor**, **Claude Code**, **Codex** y lo que hable SSH.

Incluye scripts one-shot, insomnia (tapa cerrada sin suspender), escritorio liviano, stack VPS (Cockpit/Portainer) y **Ansible para flotas**.

---

## Qué resuelve

| Problema | Solución en el repo |
|----------|---------------------|
| 8 GB de RAM | Asahi Minimal + zram + tuneo + DE liviano opcional |
| Quiero pantalla pero ligera | XFCE / LXQt / Sway (`--phase desktop`) |
| Se duerme al cerrar la tapa | `m1lab-insomnia` (inhibit + apaga backlight + Wi‑Fi) |
| Entrar desde Cursor / Claude / Codex | OpenSSH + Tailscale + `~/.ssh/config` |
| Que se sienta como un VPS | Cockpit + Docker + Portainer + fail2ban |
| Comprar muchas Macs/laptops | `fleet/ansible/` bootstrap N nodos |

Catálogo curado de proyectos mantenidos: [`docs/CATALOGO.md`](docs/CATALOGO.md)

---

## Instalación rápida

### 1) En la Mac (macOS) → Asahi

```bash
chmod +x install.sh
./install.sh --phase asahi
```

Elige **Fedora Asahi Remix Minimal/Server**.

### 2) Ya en Linux → lab listo para crear lo que sea

```bash
export SSH_PUBLIC_KEY="$(cat /ruta/id_ed25519.pub)"
# opcional: export TS_AUTHKEY=tskey-auth-...

sudo -E ./install.sh --phase linux-agent
```

Eso instala:

**Core:** SSH → Docker → Tailscale → low-RAM → always-on → insomnia  
**VPS:** Cockpit → fail2ban → Portainer  
**Agentes:** Claude Code → Codex → gh → MCP kit → CLI **`m1lab`**  
**VPS shell:** sudo sin password + auto-aceptar términos/prompts

Después, en la Mac:

```bash
m1lab vps && m1lab doctor
m1lab get "necesito ffmpeg"     # instala lo que pidas
m1lab run ./cualquier-installer.sh   # acepta y/yes solo
m1lab move ./app /opt/app
m1lab workspace mi-app
claude                          # o codex / Cursor Remote
```

### 3) Escritorio liviano (opcional)

```bash
sudo M1LAB_DESKTOP=xfce ./install.sh --phase desktop
# o: lxqt | sway
```

### 4) En tu PC

```bash
M1LAB_HOST=100.x.x.x M1LAB_USER=lab ./scripts/client/setup-ssh-config.sh
ssh m1-lab
```

Cursor → Remote-SSH → `m1-lab`.

---

## Comandos útiles

```bash
./install.sh --list
./install.sh --phase linux-agent    # TODO listo (recomendado)
./install.sh --phase linux-full     # sin CLIs de agentes
./install.sh --phase linux          # solo core
./install.sh --step coolify         # PaaS (pide más RAM)
m1lab doctor | get "…" | install … | mcp init | workspace …
m1lab-insomnia on|off|status
```

Guía “listo para todo”: [`docs/LISTO-PARA-TODO.md`](docs/LISTO-PARA-TODO.md)

### Después del install (importante)

Los scripts se corren **una vez**. Luego la Mac **sigue prendida** como VPS:

1. **Tailscale** en tu PC (misma cuenta) → ves la IP `100.x.x.x`
2. En tu PC: `setup-ssh-config.sh` → `ssh m1-lab`
3. En **Cursor** (Remote-SSH), **Termius**, Claude, Codex, SFTP… usas ese mismo host

Tarjeta completa: `m1lab connect` · guía [`docs/CONECTAR.md`](docs/CONECTAR.md)

---

## Insomnio (tapa cerrada)

```bash
m1lab-insomnia on        # forever
m1lab-insomnia on 8h
m1lab-insomnia off
```

No suspende, apaga la pantalla por dentro, baja cortes de Wi‑Fi.  
Guía: [`docs/INSOMNIO.md`](docs/INSOMNIO.md)

> En Asahi **no** uses TLP ni auto-cpufreq: el kernel ya gestiona el CPU.

---

## Flota (muchas máquinas)

```bash
cd fleet/ansible
cp inventory.example.ini inventory.ini   # IPs Tailscale
ansible-playbook -i inventory.ini playbook-bootstrap.yml \
  -e m1lab_phase=linux-full
```

Guía: [`docs/FLEET.md`](docs/FLEET.md)

---

## Documentación

| Doc | Contenido |
|-----|-----------|
| [`docs/GITHUB-Y-USO.md`](docs/GITHUB-Y-USO.md) | Subir a GitHub, instalar, usar |
| [`docs/USAR-DESDE-OTRA-MAC.md`](docs/USAR-DESDE-OTRA-MAC.md) | Entrar desde otra Mac |
| [`docs/LINUX-ELEGIDO.md`](docs/LINUX-ELEGIDO.md) | Por qué Fedora Asahi Minimal |
| [`docs/IA-OPENSOURCE.md`](docs/IA-OPENSOURCE.md) | Ollama + modelos open source (8 GB) |
| [`docs/CONECTAR.md`](docs/CONECTAR.md) | Tailscale + Cursor/Termius/etc. |
| [`docs/GUIA-RAPIDA.md`](docs/GUIA-RAPIDA.md) | De cero a SSH |
| [`docs/LISTO-PARA-TODO.md`](docs/LISTO-PARA-TODO.md) | CLI m1lab |
| [`docs/VPS-SHELL.md`](docs/VPS-SHELL.md) | Auto-aceptar / sudo |
| [`docs/CATALOGO.md`](docs/CATALOGO.md) | Tools mantenidas |
| [`docs/DESKTOP-LOW-RAM.md`](docs/DESKTOP-LOW-RAM.md) | XFCE / LXQt / Sway |
| [`docs/INSOMNIO.md`](docs/INSOMNIO.md) | Tapa cerrada |
| [`docs/FLEET.md`](docs/FLEET.md) | Multi-máquina |
| [`docs/ASAHI.md`](docs/ASAHI.md) | Notas Asahi M1 |
| [`docs/CURSOR-CLAUDE-CODEX.md`](docs/CURSOR-CLAUDE-CODEX.md) | Clientes remotos |
| [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) | Fallos comunes |

### IA open source en el lab

```bash
m1lab install ollama
ollama run llama3.2:1b
```

Modelos recomendados en 8 GB: `llama3.2:1b`, `qwen2.5:1.5b`, `gemma2:2b` — ver [`docs/IA-OPENSOURCE.md`](docs/IA-OPENSOURCE.md).

---

## Estructura

```
install.sh
tools/m1lab-insomnia
scripts/{macos,linux,client,lib}/
configs/
fleet/ansible/
docs/
```

---

## Seguridad

- Preferir **Tailscale** a abrir el 22 en el router.
- Llaves SSH (`SSH_PUBLIC_KEY`); fail2ban en `linux-full`.
- Cockpit/Portainer mejor solo por mesh o túnel SSH.
- No subas auth keys ni privadas a git.

## Licencia

MIT
