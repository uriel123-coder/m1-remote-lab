# Linux en Mac Intel (sí se puede)

Tu MacBook Air con **Intel + chip T2** (2018/2019) **sí puede correr Linux**.  
Lo que **no** sirve es **Asahi** (eso es solo M1/M2/…).

**¿Sin USB y con pantalla?** → [LINUX-CON-PANTALLA-SIN-USB.md](./LINUX-CON-PANTALLA-SIN-USB.md) (VM con UTM).  
Esto de abajo es Linux **en el disco** (mejor para VPS always-on; pide USB una vez).

Usamos **Ubuntu con parches T2** del proyecto [t2linux](https://t2linux.org/)  
([T2-Ubuntu](https://github.com/t2linux/T2-Ubuntu)).

## Qué vas a lograr

| | |
|--|--|
| Sistema | Ubuntu (recomendado: **Xubuntu** o **Ubuntu** T2) |
| RAM idle | Mucho menos que macOS → mejor para lab/VPS |
| Entrar desde otra PC | SSH + Tailscale (mismo `bootstrap.sh` ya en Linux) |
| Menú de discos | En **Intel** sí funciona: mantén **⌥ Option** al encender |

## Lo que necesitas

1. USB de **8 GB+**
2. Esta Mac enchufada y con Wi‑Fi
3. Unas 30–60 min delante de la pantalla (el instalador es interactivo)
4. **Dejar macOS** en una partición (recomendado: firmware Wi‑Fi y respaldo)

## Pasos (resumen)

### A) En macOS — preparar

Pega esto (abre la guía automática + descarga del ISO T2):

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/05-preparar-linux-intel.sh | bash
```

Eso te ayuda a:

1. Liberar espacio (Utilidad de Discos → particionar / reducir Macintosh HD)
2. Bajar el ISO **T2-Ubuntu** con el script oficial `iso.sh`
3. Grabar el USB (Balena Etcher o `dd`)
4. Checklist de Recovery (permitir medios externos / seguridad reducida)

### B) Recovery — permitir arranque externo

1. Reinicia y mantén **⌘ Command + R** → Recovery  
2. Utilidades → **Utilidad de seguridad de arranque**  
3. Seguridad: **Sin seguridad** (o la opción más permisiva)  
4. Permitir arranque desde **medios externos**

### C) Instalar Linux

1. Apaga. Enciende manteniendo **⌥ Option**  
2. Elige el USB (**EFI Boot**)  
3. Instala Ubuntu T2  
   - Deja espacio / partición para macOS si puedes  
   - Partición ext4 en `/`  
4. Quita el USB, reinicia con **⌥ Option**, elige Ubuntu  

### D) Wi‑Fi (si no anda)

Con cable o desde macOS dual-boot:

```bash
get-apple-firmware get_from_macos
# o, con internet por cable:
get-apple-firmware get_from_online
```

### E) Convertirla en el VPS (igual que siempre)

Ya dentro de Linux:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash
```

Instala SSH, Docker, Tailscale, agentes, etc.

## macOS mientras tanto

Si aún no tienes USB, el `bootstrap.sh` en macOS **ya** deja lab SSH.  
Linux es el paso siguiente cuando quieras menos RAM.

## Enlaces

- https://t2linux.org/  
- https://github.com/t2linux/T2-Ubuntu/releases  
- https://github.com/uriel123-coder/m1-remote-lab
