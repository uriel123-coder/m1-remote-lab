#!/usr/bin/env bash
# Instala app de ESCRITORIO nativa (AppKit + WKWebView). Sin Swift, sin tkinter, sin Safari.
set -euo pipefail

ROLE="${M1LAB_ROLE:-}"
HOST="${M1LAB_HOST:-192.168.0.230}"
USER_NAME="${M1LAB_USER:-${USER:-urielnakach}}"
APP_DIR="${M1LAB_APP_DIR:-$HOME/Applications}"
REPO="https://github.com/uriel123-coder/m1-remote-lab.git"
VERSION="3.5.0-nolock"

if [[ "$ROLE" != "client" && "$ROLE" != "lab" ]]; then
  echo ""
  echo "Define el rol:"
  echo "  export M1LAB_ROLE=lab       # Mac servidor → M1 Server.app"
  echo "  export M1LAB_ROLE=client    # Mac trabajo  → M1 Control.app"
  echo "  export M1LAB_HOST=100.x.x.x # (solo client) IP Tailscale del lab"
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
echo "║  App de escritorio nativa (clang+WebKit)   ║"
echo "║  rol fijo: $ROLE                           ║"
echo "╚════════════════════════════════════════════╝"
echo ""

command -v clang >/dev/null || { echo "✗ Falta clang (xcode-select --install)"; exit 1; }
/usr/bin/python3 -c "import http.server" >/dev/null

TMP="$(mktemp -d)"
echo "→ Clonando repo…"
git clone --depth 1 --branch main "$REPO" "$TMP/src"
SRC="$TMP/src/apps/M1Lab"
test -f "$SRC/M1Lab.m"
test -f "$SRC/m1lab_app.py"
test -f "$SRC/ui/index.html"
echo "✓  Fuentes OK"

echo "→ Compilando binario nativo (clang, ~5–20s)…"
clang -fobjc-arc \
  -framework Cocoa -framework WebKit \
  -mmacosx-version-min=11.0 \
  -O2 \
  -o "$TMP/$EXEC_NAME" \
  "$SRC/M1Lab.m"
echo "✓  clang OK: $TMP/$EXEC_NAME"

# Limpia installs previas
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
# Binario Mach-O nativo = ejecutable real del .app (Dock + icono)
cp "$TMP/$EXEC_NAME" "$APP/Contents/MacOS/$EXEC_NAME"
chmod +x "$APP/Contents/MacOS/$EXEC_NAME"
cp "$SRC/m1lab_app.py" "$APP/Contents/Resources/"
cp -R "$SRC/ui/." "$APP/Contents/Resources/ui/"
mkdir -p "$APP/Contents/Resources/scripts"
cp "$TMP/src/scripts/macos/09-siempre-listo.sh" "$APP/Contents/Resources/scripts/"
chmod +x "$APP/Contents/Resources/scripts/09-siempre-listo.sh"
echo "$VERSION-$ROLE" >"$APP/Contents/Resources/VERSION"
# Rol/host fijados en la instalación (la app nativa los lee)
cat >"$APP/Contents/Resources/launch.env" <<EOF
M1LAB_ROLE=$ROLE
M1LAB_HOST=$HOST
M1LAB_USER=$USER_NAME
EOF

# Icono Dock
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
  <key>CFBundleVersion</key><string>3.5.0</string>
  <key>CFBundleShortVersionString</key><string>3.5.0</string>
  <key>CFBundleExecutable</key><string>$EXEC_NAME</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  $ICON_KEY
</dict>
</plist>
EOF

mkdir -p "$HOME/.m1lab"
cat >"$HOME/.m1lab/ui.json" <<EOF
{"role":"$ROLE","active":0,"hosts":[{"name":"lab","host":"$HOST","user":"$USER_NAME"}]}
EOF

xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

# Verificación: el binario existe y es Mach-O
file "$APP/Contents/MacOS/$EXEC_NAME" | grep -qi 'Mach-O' || {
  echo "✗ El binario nativo no es Mach-O"
  exit 1
}

echo ""
echo "✓  Instalado: $APP"
echo "✓  Tipo:      app de escritorio nativa (ventana propia + icono Dock)"
echo "✓  Rol:       $ROLE"
echo "  NO abre Safari: la UI vive dentro de la ventana de $APP_NAME"
echo ""

open "$APP" 2>/dev/null || true
sleep 2
[[ -f "$HOME/.m1lab/app.log" ]] && tail -10 "$HOME/.m1lab/app.log" || true
rm -rf "$TMP"
echo "Listo."
