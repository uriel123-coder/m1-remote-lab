# Usar el lab desde **otra Mac** (o cualquier PC)

Sí: da igual desde qué Mac entres. El lab es un **servidor SSH**; tu otra Mac es solo el **cliente**.

```
Mac de trabajo (tuya)  ──Tailscale──►  Mac M1 lab (siempre prendida)
        Cursor / Terminal / Termius
```

## Una vez en la Mac de trabajo

1. Instala **[Tailscale](https://tailscale.com/download/mac)** e inicia sesión con **la misma cuenta** que en el lab.
2. Genera llave si no tienes:

```bash
ssh-keygen -t ed25519 -C "otra-mac"
```

3. Asegúrate de que esa `.pub` esté en el lab (`authorized_keys`). Si ya la metiste en el install con `SSH_PUBLIC_KEY`, listo.
4. Configura SSH:

```bash
# clona el repo o copia solo el script client
M1LAB_HOST=100.x.x.x M1LAB_USER=lab ./scripts/client/setup-ssh-config.sh
ssh m1-lab
```

5. **Cursor en esta Mac** → Remote-SSH → `m1-lab`.

Puedes tener **varias Macs cliente** a la vez (casa, trabajo): todas hablan con el mismo lab por Tailscale.
