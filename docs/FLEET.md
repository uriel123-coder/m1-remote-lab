# Flota — muchas Macs y laptops como servidores

Idea: compras M1 usados / ThinkPads baratos → cada uno es un nodo SSH (como mini-VPS en casa).

## Arquitectura simple

```
Tu PC ──Tailscale──┬── m1-salon   (lab Cursor / agentes)
                   ├── m1-cuarto  (builds Docker)
                   ├── air-viejo  (Coolify worker)
                   └── thinkpad   (DB / backups)
```

Un nodo con más RAM puede ser **controller** (Coolify/Cockpit) y el resto **workers**.

## Pasos

1. En cada máquina: Linux (Asahi en Mac) + `./install.sh --phase linux-full`
2. Misma cuenta Tailscale (o Headscale/NetBird self-host)
3. Desde tu PC: Ansible en `fleet/ansible/`

```bash
cd fleet/ansible
cp inventory.example.ini inventory.ini
ansible-playbook -i inventory.ini playbook-bootstrap.yml \
  -e m1lab_phase=linux-full
```

## Qué puedes “venderte” a ti mismo como VPS

| Capacidad | Cómo |
|-----------|------|
| SSH / Cursor / Claude / Codex | core stack |
| UI admin | Cockpit `:9090` por Tailscale |
| Contenedores | Docker + Portainer |
| Deploy Git | Coolify en el controller |
| DNS interno | Tailscale MagicDNS |
| Seguridad | fail2ban + sin puerto 22 público |

Detalle de herramientas: [`CATALOGO.md`](CATALOGO.md)
