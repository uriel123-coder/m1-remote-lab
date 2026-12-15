# Linux con pantalla **sin USB**

Sí hay Linux con escritorio. En una Mac **Intel**, instalarlo **en el disco** (reemplazar macOS) casi siempre pide **USB una vez**.  
Eso no es porque falten distros: hay miles (Ubuntu, Mint, Fedora, Pop!_OS, Arch…).  
El límite es el **arranque del hardware**, no GitHub.

En **M1** Asahi instala desde macOS sin USB de Linux “clásico”.  
En **Intel + T2** no existe ese atajo igual de simple.

## Opción recomendada sin USB: Linux en VM (con pantalla)

Quedas en macOS, y adentro corre **Ubuntu (u otra) con escritorio**. Sirve para:

- ver Linux con ventana / escritorio
- SSH desde tu otra Mac al Linux de la VM
- probar distros sin borrar nada
- no comprar ni usar USB

### Camino A — UTM (fácil, con ventana)

1. Instala UTM: https://mac.getutm.app/ (o `brew install --cask utm`)
2. Crea VM → Linux → baja ISO de **Ubuntu Desktop** o **Xubuntu** (liviano)
3. Arranca la VM, instala Ubuntu **dentro** de UTM (el “USB” es virtual)
4. Activa SSH en la VM y conéctate desde tu otra PC a la IP de la VM / Tailscale

Script de ayuda:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/06-linux-vm-sin-usb.sh | bash
```

### Camino B — Lima / Colima (más “servidor”, poca RAM)

Ya lo usa el lab Intel (`colima`). Es Linux **sin** escritorio completo por defecto (ideal VPS).  
Para GUI haría falta VNC/RDP encima; UTM es más simple si quieres **pantalla**.

## Opción con Linux “de verdad” en el disco

Ahí sí: USB + Ubuntu T2 → [LINUX-EN-INTEL.md](./LINUX-EN-INTEL.md).  
Distros con pantalla en bare metal (con ISO T2): Ubuntu, Xubuntu, Ubuntu MATE, etc.  
**No uses ISO genérico de Mint/Pop sin parches T2** en esta MacBook Air 2018/2019: te quedas sin teclado/trackpad/Wi‑Fi.

## Resumen

| Quieres | Cómo | ¿USB? |
|---------|------|-------|
| Linux + pantalla ya | **UTM + Ubuntu Desktop** | No |
| VPS headless en macOS | `bootstrap.sh` (Colima) | No |
| Linux nativo, poca RAM | Ubuntu T2 en disco | Sí, una vez |
| Asahi | Solo Mac M1/M2/… | No (otro instalador) |

Miles de distros en GitHub = proyectos e ISOs.  
Ninguna magia evita el medio de arranque si quieres **borrar/repartir el disco** en Intel.
