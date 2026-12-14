# Catálogo — herramientas mantenidas que valen la pena

Curado para labs remotos (Mac M1 / laptops → servidores). Prioriza proyectos **activos**, útiles y con buena comunidad.

**Instalación en el lab:** casi todo de abajo se pone con:

```bash
m1lab install <id>
m1lab get "necesito …"
```

Ver también [`LISTO-PARA-TODO.md`](LISTO-PARA-TODO.md).

## Escritorios con pantalla y poca RAM

| Opción | Idle aprox. | Con pantalla | Notas |
|--------|-------------|--------------|--------|
| **Sway** | ★★★★★ más liviano | Sí (Wayland) | Tiling; curva de aprendizaje; ideal power users |
| **XFCE** | ★★★★ | Sí | **Default del repo** — fácil, mantenido, panel clásico |
| **LXQt** | ★★★★ | Sí | Similar a XFCE, Qt |
| MATE / LXDE | ★★★ | Sí | OK, menos “modernos” |
| GNOME / KDE | ★★ | Sí | Evitar en 8 GB si el host es servidor |

Instalar: `M1LAB_DESKTOP=xfce ./install.sh --step desktop`

---

## Insomnio / tapa cerrada / no suspender

Problema real: con la tapa cerrada Linux suspende y se caen SSH, Docker y agentes.

| Proyecto | Qué hace | Mantención | Cuándo |
|----------|----------|------------|--------|
| **`m1lab-insomnia` (este repo)** | inhibit + apaga backlight + Wi‑Fi powersave off | En el repo | Default — sin deps raras |
| [ChaseC-130/amphetamine](https://github.com/ChaseC-130/amphetamine) | Como Amphetamine de macOS; apaga panel (Hyprland/wlopm) | Activo | Si usas Hyprland/Omarchy |
| [austinginder/lid-awake](https://github.com/austinginder/lid-awake) | on/off simple macOS+Linux | Nuevo/pequeño | Alternativa mínima |
| [keep-awake-gnome](https://github.com/guillaumeboniface/keep-awake-gnome) | Extensión GNOME + inhibitor + Wi‑Fi | Nicho | Solo si usas GNOME |
| `systemd-inhibit` | Base oficial | Core systemd | Lo usamos por debajo |
| caffeine-ng | Solo screensaver/idle | Migró a Codeberg | No basta para tapa |

**Asahi M1:** no instales **TLP** ni **auto-cpufreq** — el driver `apple-cpufreq` ya gestiona CPU (lo dicen los propios devs de Asahi).

---

## Red remota (como si fueran VPS)

| Proyecto | Rol | Notas |
|----------|-----|--------|
| **[Tailscale](https://github.com/tailscale/tailscale)** | Mesh VPN managed | Default del repo — cero puertos abiertos |
| [NetBird](https://github.com/netbirdio/netbird) | Mesh 100% open source | Si quieres self-host del control plane |
| [Headscale](https://github.com/juanfont/headscale) | Control server compatible Tailscale | Self-host + clientes Tailscale |
| [Pangolin](https://github.com/fosrl/pangolin) | Reverse proxy + túneles + SSH en browser | Si expones apps web |
| Cloudflare Tunnel | Túnel outbound | Muy fácil; dependes de CF |

---

## Panel / PaaS / Docker UI (tipo VPS)

| Proyecto | RAM | Qué es | En 8 GB |
|----------|-----|--------|---------|
| **[Portainer CE](https://github.com/portainer/portainer)** | Baja | UI Docker | ✅ Ideal |
| **[Cockpit](https://github.com/cockpit-project/cockpit)** | Baja | Admin del sistema (Red Hat) | ✅ Ideal |
| [Coolify](https://github.com/coollabsio/coolify) | Media-alta | PaaS Git-push, multi-server | ⚠️ Justo; mejor en nodo “controller” |
| [CapRover](https://github.com/caprover/caprover) | Media | PaaS liviano | OK si no corres mucho más |
| Dokploy / CasaOS | Variable | Homelab panels | Evalúa RAM |

Scripts: `--step portainer`, `--step vps`, `--step coolify`

---

## Flota (muchas Macs / laptops)

| Proyecto | Uso |
|----------|-----|
| **Ansible** (`fleet/ansible/`) | Bootstrap N nodos con el mismo `install.sh` |
| Tailscale ACL + tags | `tag:lab`, `tag:build` |
| Coolify multi-server | Un controller despliega a workers |
| [Netdata](https://github.com/netdata/netdata) / Glances | Monitoring |

---

## Seguridad mínima de “VPS serio”

| Pieza | En el repo |
|-------|------------|
| OpenSSH endurecido | `11-ssh-server.sh` |
| fail2ban | `20-vps-stack.sh` |
| Firewall (firewalld/ufw) | ssh + cockpit |
| Updates de seguridad | dnf-automatic / unattended-upgrades |
| Llaves SSH (no password sola) | `SSH_PUBLIC_KEY` |
| Acceso solo por Tailscale | recomendado |

---

## Dev / agentes remotos

| Pieza | Notas |
|-------|--------|
| git, node, python, ripgrep, uv | `14-devtools.sh` |
| Docker Engine | `12-docker.sh` |
| mosh | en VPS stack — SSH que aguanta Wi‑Fi malo |
| tmux | en base |

---

## Qué NO meter en un M1 8 GB “servidor”

- GNOME/KDE completo 24/7
- Kubernetes “completo” (k3s solo si es el único workload y con cuidado)
- Muchas apps Electron a la vez
- TLP + auto-cpufreq en Asahi
- Abrir puerto 22 a Internet sin Tailscale/fail2ban
