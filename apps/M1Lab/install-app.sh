#!/usr/bin/env bash
# Instala M1 Control (client) o M1 Server (lab) — dos apps distintas.
set -euo pipefail

ROLE="${M1LAB_ROLE:-}"
HOST="${M1LAB_HOST:-192.168.0.230}"
USER_NAME="${M1LAB_USER:-${USER:-urielnakach}}"
APP_DIR="${M1LAB_APP_DIR:-$HOME/Applications}"
REPO="https://github.com/uriel123-coder/m1-remote-lab.git"
VERSION="3.3.0-dual"

if [[ "$ROLE" != "client" && "$ROLE" != "lab" ]]; then
  echo ""
  echo "Falta el rol. Elige UNO:"
  echo ""
  echo "  # En el LAB (Mac servidor / Air Intel):"
  echo "  export M1LAB_ROLE=lab"
  echo ""
  echo "  # En tu Mac de trabajo (cliente):"
  echo "  export M1LAB_ROLE=client"
  echo "  export M1LAB_HOST=100.x.x.x   # IP Tailscale del lab"
  echo "  export M1LAB_USER=urielnakach"
  echo ""
  echo "Luego:"
  echo "  bash /ruta/a/install-app.sh"
  echo ""
  exit 1
fi

if [[ "$ROLE" == "client" ]]; then
  APP_NAME="M1 Control"
  BUNDLE_ID="com.m1lab.control"
  EXEC_NAME="M1Control"
  APP_FILE="M1 Control.app"
else
  APP_NAME="M1 Server"
  BUNDLE_ID="com.m1lab.server"
  EXEC_NAME="M1Server"
  APP_FILE="M1 Server.app"
fi

echo ""
echo "╔════════════════════════════════════════════╗"
echo "║  $APP_NAME  $VERSION"
echo "║  rol fijo: $ROLE  ·  sin tkinter/swift     ║"
echo "╚════════════════════════════════════════════╝"
echo ""

/usr/bin/python3 -c "import http.server" >/dev/null

TMP="$(mktemp -d)"
echo "→ Clonando repo…"
git clone --depth 1 --branch main "$REPO" "$TMP/src"
SRC="$TMP/src/apps/M1Lab"
test -f "$SRC/m1lab_app.py"
test -f "$SRC/ui/index.html"
echo "✓  Fuentes OK"

# Limpia installs viejas de ambos nombres
rm -rf \
  "$HOME/Applications/M1Lab.app" \
  "/Applications/M1Lab.app" \
  "$HOME/Applications/M1 Control.app" \
  "$HOME/Applications/M1 Server.app" \
  "/Applications/M1 Control.app" \
  "/Applications/M1 Server.app" \
  2>/dev/null || true

APP="$APP_DIR/$APP_FILE"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/ui"
cp "$SRC/m1lab_app.py" "$APP/Contents/Resources/"
cp -R "$SRC/ui/." "$APP/Contents/Resources/ui/"
echo "$VERSION-$ROLE" >"$APP/Contents/Resources/VERSION"

cat >"$APP/Contents/MacOS/$EXEC_NAME" <<EOF
#!/bin/bash
export M1LAB_ROLE="$ROLE"
export M1LAB_HOST="$HOST"
export M1LAB_USER="$USER_NAME"
DIR="\$(cd "\$(dirname "\$0")" && pwd)"
RES="\$DIR/../Resources"
mkdir -p "\$HOME/.m1lab"
# Rol fijado en esta instalación (no se mezcla con la otra Mac)
printf '{"role":"%s","active":0,"hosts":[{"name":"lab","host":"%s","user":"%s"}]}\\n' \
  "$ROLE" "$HOST" "$USER_NAME" > "\$HOME/.m1lab/ui.json"
cd "\$RES"
exec /usr/bin/python3 -u "\$RES/m1lab_app.py" >>"\$HOME/.m1lab/app.log" 2>&1
EOF
chmod +x "$APP/Contents/MacOS/$EXEC_NAME"

if [[ -f "$APP/Contents/Resources/ui/assets/icon.jpg" ]] && command -v sips >/dev/null; then
  ICONSET="$TMP/icon.iconset"
  mkdir -p "$ICONSET"
  for sz in 16 32 128 256 512; do
    sips -z $sz $sz "$APP/Contents/Resources/ui/assets/icon.jpg" --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null 2>&1 || true
    sips -z $((sz*2)) $((sz*2)) "$APP/Contents/Resources/ui/assets/icon.jpg" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null 2>&1 || true
  done
  iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns" 2>/dev/null || true
fi

ICON_KEY=""
[[ -f "$APP/Contents/Resources/AppIcon.icns" ]] && ICON_KEY='<key>CFBundleIconFile</key><string>AppIcon</string>'

cat >"$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>$APP_NAME</string>
  <key>CFBundleDisplayName</key><string>$APP_NAME</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleVersion</key><string>3.3.0</string>
  <key>CFBundleShortVersionString</key><string>3.3.0</string>
  <key>CFBundleExecutable</key><string>$EXEC_NAME</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSHighResolutionCapable</key><true/>
  $ICON_KEY
</dict>
</plist>
EOF

mkdir -p "$HOME/.m1lab"
cat >"$HOME/.m1lab/ui.json" <<EOF
{"role":"$ROLE","active":0,"hosts":[{"name":"lab","host":"$HOST","user":"$USER_NAME"}]}
EOF

xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true
/usr/bin/python3 -m py_compile "$APP/Contents/Resources/m1lab_app.py"

echo ""
echo "✓  Instalado: $APP"
echo "✓  Nombre:    $APP_NAME"
echo "✓  Rol fijo:  $ROLE"
echo ""
if [[ "$ROLE" == "lab" ]]; then
  echo "  Esta Mac = SERVIDOR (M1 Server)"
  echo "  En la OTRA Mac instala con M1LAB_ROLE=client"
else
  echo "  Esta Mac = CLIENTE (M1 Control)"
  echo "  Host del lab: $USER_NAME@$HOST"
fi
echo ""

open "$APP" 2>/dev/null || true
sleep 1
[[ -f "$HOME/.m1lab/app.log" ]] && tail -8 "$HOME/.m1lab/app.log" || true
rm -rf "$TMP"
echo "Listo. Si no abre: open \"$APP\" && cat ~/.m1lab/app.log"
