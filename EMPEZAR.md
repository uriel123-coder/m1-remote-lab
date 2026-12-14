# Empezar aquí

## Repo en GitHub

Cuando pulses **Create repo** en Cursor / Grok Build, usa el nombre:

**`m1-remote-lab`**

Quedará algo así:

**https://github.com/uriel123-coder/m1-remote-lab**

(Si eliges otro nombre, sustituye en los `git clone` de abajo.)

---

## Mac lab (M1 abandonada)

```bash
git clone https://github.com/uriel123-coder/m1-remote-lab.git
cd m1-remote-lab
./install.sh --phase asahi
# reboot → Fedora Asahi Minimal
sudo -E SSH_PUBLIC_KEY="$(cat /ruta/id_ed25519.pub)" ./install.sh --phase linux-agent
m1lab connect
```

## Otra Mac (la que usas tú)

```bash
git clone https://github.com/uriel123-coder/m1-remote-lab.git
cd m1-remote-lab
./cliente.sh
ssh m1-lab
# Cursor → Remote-SSH → m1-lab
```

Más detalle: [README.md](README.md)
