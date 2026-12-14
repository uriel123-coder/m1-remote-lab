# Fleet — muchas Macs / laptops como servidores

Cuando compres varias máquinas usadas (M1, ThinkPads, etc.), este directorio te deja **bootstrappearlas todas** desde tu PC.

## Flujo

1. En cada máquina: instala Linux (Asahi en Mac, Ubuntu/Debian/Fedora en x86) y deja SSH con tu llave.
2. Únelas a **Tailscale** (misma cuenta / ACL).
3. En tu PC:

```bash
cd fleet/ansible
cp inventory.example.ini inventory.ini
# edita IPs 100.x y usuarios

# opcional
export M1LAB_REPO="https://github.com/TU_USER/m1-remote-lab.git"
export SSH_PUBLIC_KEY="$(cat ~/.ssh/id_ed25519.pub)"
export TS_AUTHKEY="tskey-auth-..."

ansible-playbook -i inventory.ini playbook-bootstrap.yml
```

## Fases útiles

| `-e m1lab_phase=` | Qué instala |
|-------------------|-------------|
| `linux` | Core SSH/Docker/Tailscale/lowram |
| `linux-full` | Core + insomnia + VPS (Cockpit/fail2ban) + Portainer |
| `verify` | Solo checks |

## Tips flota

- Pon tags Tailscale: `tag:lab`, `tag:build`, `tag:gpu`.
- Un nodo “controller” (más RAM) puede correr Coolify y desplegar a los demás.
- Reserva IPs DHCP o usa solo Tailscale MagicDNS (`m1-salon.tailnet.ts.net`).
- Monitorea con Cockpit o `glances -w` por SSH.
