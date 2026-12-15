# Esta Mac es Intel (no M1)

Si el diagnóstico muestra algo como:

```text
Chip:      Intel(R) Core(TM) i5-8210Y CPU @ 1.60GHz
arm64 HW:  0
```

**esa máquina no es Apple Silicon.** Ejemplo típico: MacBook Air 2018/2019.

## Qué implica

| Cosa | ¿Sirve? |
|------|---------|
| **Asahi Linux** | **No.** Solo M1/M2/M3/M4 |
| Lab remoto por SSH (Cursor, Claude, Codex) | **Sí**, en macOS |
| Linux nativo (Ubuntu/Fedora) | Sí, pero con USB; no es el instalador Asahi |

El hostname tipo `MacBook-Air-de-…` **no** dice si es M1 o Intel. Mira ** → Acerca de este Mac → Chip/Procesador**.

## Qué hace el repo en Intel

`bootstrap.sh` detecta Intel y configura **macOS como VPS**:

- Remote Login (SSH)
- Energía: no dormir en corriente
- Homebrew (si falta)
- Tailscale (mesh / IP `100.x`)
- Colima + Docker (contenedores sin Docker Desktop pesado)

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash
```

## Si sí tienes otra Mac M1

Corre el **mismo** comando **en esa Mac M1**. Ahí sí entra Asahi (Linux low-RAM).

## Linux en Intel (opcional, manual)

1. Baja Ubuntu Server o Fedora Workstation (ISO x86_64).
2. Crea USB con Balena Etcher / `dd`.
3. Reinicia manteniendo **Option (⌥)** → elige el USB.
4. Instala Linux (dual boot o borrando macOS).
5. En Linux: el mismo `bootstrap.sh` (fase linux-agent).

Eso no lo automatiza Asahi; es el camino clásico de PC/Intel.
