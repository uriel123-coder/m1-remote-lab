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

## Linux en Intel (sí se puede)

**Asahi no.** Usa **Ubuntu con parches T2** ([t2linux](https://t2linux.org/)).

Guía completa: [LINUX-EN-INTEL.md](./LINUX-EN-INTEL.md)

Un pegado para preparar ISO + checklist:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/05-preparar-linux-intel.sh | bash
```

En Intel el menú de discos **sí** aparece con **⌥ Option** al encender (elige el USB / Ubuntu).  
Después, en Linux, el mismo `bootstrap.sh` arma el VPS.
