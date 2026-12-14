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

### 2) Ya en Linux → lab completo

```bash
export SSH_PUBLIC_KEY="$(cat /ruta/id_ed25519.pub)"
# opcional: export TS_AUTHKEY=tskey-auth-...

sudo -E ./install.sh --phase linux-full
```

Eso instala, en orden:

**Core:** base → SSH → Docker → Tailscale → devtools → low-RAM → always-on  

**Full extra:** insomnia → Cockpit/fail2ban/mosh → Portainer → verify  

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
./install.sh --phase linux          # solo core
./install.sh --phase linux-full     # core + VPS + insomnia
./install.sh --step insomnia
./install.sh --step portainer
./install.sh --step coolify         # PaaS (pide más RAM)
m1lab-insomnia on|off|status
```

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
| [`docs/GUIA-RAPIDA.md`](docs/GUIA-RAPIDA.md) | De cero a SSH |
| [`docs/CATALOGO.md`](docs/CATALOGO.md) | Tools mantenidas (DE, insomnia, PaaS, VPN…) |
| [`docs/DESKTOP-LOW-RAM.md`](docs/DESKTOP-LOW-RAM.md) | XFCE / LXQt / Sway |
| [`docs/INSOMNIO.md`](docs/INSOMNIO.md) | Tapa cerrada |
| [`docs/FLEET.md`](docs/FLEET.md) | Multi-máquina |
| [`docs/ASAHI.md`](docs/ASAHI.md) | Notas Asahi M1 |
| [`docs/CURSOR-CLAUDE-CODEX.md`](docs/CURSOR-CLAUDE-CODEX.md) | Clientes remotos |
| [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) | Fallos comunes |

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
