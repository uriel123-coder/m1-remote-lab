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

## Asahi no arranca / no aparece en el picker

Mantén el botón de power hasta ver opciones. Elige el volumen Fedora/Asahi.  
Si no aparece, reinicia a macOS recovery y revisa la documentación de Asahi (el instalador crea las entradas de boot).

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
