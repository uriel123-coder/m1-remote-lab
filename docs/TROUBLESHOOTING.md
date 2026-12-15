# Troubleshooting

## No puedo hacer SSH

1. En el lab: `sudo systemctl status sshd` (o `ssh`).
2. `sudo ss -ltn | grep :22`
3. Firewall: `firewall-cmd --list-all` o `sudo ufw status`
4. Desde tu PC: `ssh -v m1-lab` y lee en qué paso se queda.
5. Si usas Tailscale: `tailscale status` en ambos lados.

## Tailscale sin IP

```bash
sudo tailscale up --ssh
# o con key:
sudo TS_AUTHKEY=tskey-auth-... tailscale up --ssh
```

## Docker permission denied

Cierra sesión SSH y vuelve a entrar (grupo `docker`):

```bash
groups   # debe listar docker
```

## La Mac se duerme

```bash
sudo ./install.sh --step always-on
systemctl status sleep.target   # debe decir masked
```

Déjala enchufada. Con tapa cerrada, logind ya ignora el lid.

## Se quedó sin RAM

```bash
free -h
swapon --show
docker stats --no-stream
sudo ./install.sh --step lowram
```

Cierra contenedores que no uses. Evita IDEs GUI locales en la Mac.

## «No se puede instalar Homebrew» / Mac Intel

**Normal.** Homebrew prioriza Apple Silicon; en Intel a menudo falla o avisa que no.  
El lab **ya no depende de Homebrew**. Vuelve a correr el bootstrap actualizado.

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/bootstrap.sh -o /tmp/m1lab.sh && bash /tmp/m1lab.sh
```

Ver [SIN-HOMEBREW-INTEL.md](./SIN-HOMEBREW-INTEL.md).

## Error: «Asahi requiere Apple Silicon»

**Primero mira el chip** que imprime el script:

- `Intel(R) Core…` + `arm64 HW: 0` → **esa Mac es Intel**, no M1.  
  Asahi no existe para Intel. Usa la ruta macOS del bootstrap  
  ([ESTA-MAC-ES-INTEL.md](./ESTA-MAC-ES-INTEL.md)).
- Si **Acerca de este Mac** dice Apple M1 pero el script ve Intel → estás en **otra** Mac. Corre el comando en la M1.
- Si es M1 y `uname -m` = `x86_64` → era Rosetta; el repo ya lo corrige con `sysctl`.

## Asahi no arranca / no aparece el menú de discos

**Guía completa:** [NO-APARECE-DISCOS.md](./NO-APARECE-DISCOS.md)

Resumen:

1. **iCloud no es la causa.** No necesitas Apple ID para el menú de discos ni para Asahi.
2. En macOS, no pelees con el botón. Usa **Ajustes → General → Disco de arranque**.
3. Diagnóstico en un pegado:

```bash
curl -fsSL https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/scripts/macos/diagnostico-arranque.sh | bash
```

4. Si no hay volumen Fedora/Asahi: `curl -fsSL https://alx.sh | sh` y espera a que termine.

## Perdí acceso y no tengo llave

Si `PasswordAuthentication yes` (default de este repo), entra con contraseña y agrega tu llave:

```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
echo 'ssh-ed25519 AAAA...' >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

Luego puedes poner `PasswordAuthentication no` en `/etc/ssh/sshd_config.d/99-m1-remote-lab.conf` y `sudo systemctl reload sshd`.

## Re-ejecutar un paso

```bash
FORCE=1 sudo -E ./install.sh --step ssh
```

## Logs

```bash
ls ~/.m1-remote-lab/logs/
# o como root:
ls /root/.m1-remote-lab/logs/
```
