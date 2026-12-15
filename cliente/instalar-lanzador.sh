#!/usr/bin/env bash
# Instala el lanzador rápido en TU Mac de trabajo (cliente).
set -euo pipefail

if [[ ! -t 0 ]] && [[ -r /dev/tty ]]; then
  # no exec — solo avisar
  true
fi

HOST="${M1LAB_HOST:-}"
USER_NAME="${M1LAB_USER:-urielnakach}"
if [[ -z "$HOST" ]]; then
  echo "Uso: M1LAB_HOST=192.168.0.230 M1LAB_USER=urielnakach bash instalar-lanzador.sh"
  exit 1
fi

DIR="$HOME/.m1lab"
mkdir -p "$DIR" "$HOME/Applications"

curl -fsSL "https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/cliente/m1lab-rapido.sh" -o "$DIR/m1lab-rapido.sh"
chmod +x "$DIR/m1lab-rapido.sh"

cat >"$DIR/config" <<EOF
host=$HOST
user=$USER_NAME
M1LAB_HOST=$HOST
M1LAB_USER=$USER_NAME
EOF

CMD="$HOME/Applications/M1Lab Rapido.command"
cat >"$CMD" <<EOF
#!/bin/bash
cd "\$HOME"
export M1LAB_HOST="$HOST"
export M1LAB_USER="$USER_NAME"
exec bash "\$HOME/.m1lab/m1lab-rapido.sh"
EOF
chmod +x "$CMD"

# Alias ssh por si no corrieron cliente-bootstrap
mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
if ! grep -q "Host m1-lab" "$HOME/.ssh/config" 2>/dev/null; then
  cat >>"$HOME/.ssh/config" <<EOF

Host m1-lab
  HostName $HOST
  User $USER_NAME
  IdentityFile ~/.ssh/id_ed25519
  IdentitiesOnly yes
EOF
fi

echo "✓  Instalado."
echo "  Doble clic: $CMD"
echo "  O Terminal: bash ~/.m1lab/m1lab-rapido.sh"
open "$HOME/Applications"
