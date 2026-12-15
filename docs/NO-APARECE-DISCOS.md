# No aparece “Cargando opciones de arranque” / discos

Guía corta si macOS **sí funciona**, pero al apagar y mantener el power **nunca** sale el menú de discos ni Asahi/Fedora.

## ¿Es por iCloud?

**No.** iCloud / Apple ID **no hace falta** para:

- el menú de discos de Apple Silicon
- instalar Asahi Linux
- arrancar Fedora Asahi

Si macOS te pide iCloud y **falla el login**, ignóralo por ahora (o crea/recupera la cuenta después). **No es lo que bloquea el menú de discos.**

Solo sería grave si la Mac tiene **Bloqueo de activación** de otro dueño (Find My). En ese caso no es “iCloud opcional”: la Mac pide la cuenta del dueño anterior. Si es **tu** Mac y solo no te deja iniciar sesión en Ajustes, sigue con los pasos de abajo.

---

## Qué hacer AHORA (dentro de macOS)

### 1) Diagnóstico en un pegado

Abre **Terminal** en la Mac M1 y pega:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/diagnostico-arranque.sh | bash
```

Eso te dice si ya hay partición Asahi/Fedora y abre **Disco de arranque**.

### 2) Disco de arranque (sin menú físico)

**Ajustes del Sistema → General → Disco de arranque**

| Qué ves | Qué hacer |
|---------|-----------|
| Solo **Macintosh HD** | Asahi **no** quedó instalado → paso 3 |
| Sale **Fedora / Asahi / Linux** | Selecciónalo → **Reiniciar** |

### 3) Volver a instalar Asahi (si no hay disco Linux)

```bash
curl -fsSL https://alx.sh | sh
```

- Elige **Fedora Asahi Remix Minimal** o **Server** (poco RAM).
- Espera a que el instalador **termine** (no cierres la ventana).
- Reinicia cuando te lo pida.
- Luego, otra vez: **Disco de arranque** → Fedora → Reiniciar.

### 4) Cuando ya estés en Linux

En Terminal de Linux, el mismo bootstrap del repo:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh | bash
```

---

## Si insistes con el botón de power

1. **Apagar** (no reiniciar).
2. Espera 10 segundos (pantalla negra).
3. **Mantén** el power.
4. **No sueltes** cuando salga la manzana.
5. Suelta solo si aparece el texto de opciones **o** un menú con discos.
6. Si la Mac se apaga sola otra vez: estás manteniendo **demasiado** → para, enciende normal a macOS, y usa **Disco de arranque** (paso 2). En muchas Macs el menú físico falla o es confuso; el panel de Ajustes basta.

---

## Resumen

| Mito | Realidad |
|------|----------|
| “Sin iCloud no hay discos” | Falso |
| “Hay que ver el menú físico sí o sí” | No: usa **Disco de arranque** |
| “Ya corrí bootstrap = ya tengo Linux” | Solo si el instalador Asahi **terminó** y existe el volumen |

Repo: https://github.com/uriel123-coder/m1-remote-lab
