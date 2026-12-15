#!/usr/bin/env bash
# M1Lab 3.2 — .app sin Swift ni tkinter (evita crash 134 y error de SDK).
set -euo pipefail

ROLE="${M1LAB_ROLE:-lab}"
HOST="${M1LAB_HOST:-192.168.0.230}"
USER_NAME="${M1LAB_USER:-${USER:-urielnakach}}"
APP_DIR="${M1LAB_APP_DIR:-$HOME/Applications}"
REPO="https://github.com/uriel123-coder/m1-remote-lab.git"
VERSION="3.2.0-html"

echo ""
echo "╔════════════════════════════════════════════╗"
echo "║  M1Lab $VERSION                            ║"
echo "║  rol: $ROLE  ·  sin tkinter · sin swiftc   ║"
echo "╚════════════════════════════════════════════╝"
echo ""

/usr/bin/python3 -c "import http.server" >/dev/null

TMP="$(mktemp -d)"
echo "→ Clonando repo…"
git clone --depth 1 --branch main "$REPO" "$TMP/src"
SRC="$TMP/src/apps/M1Lab"
test -f "$SRC/m1lab_app.py"
test -f "$SRC/ui/index.html"
grep -q '3.2.0-html' "$SRC/m1lab_app.py" || grep -q 'sin tkinter, sin Swift' "$SRC/m1lab_app.py"
echo "✓  Fuentes OK"

rm -rf "$HOME/Applications/M1Lab.app" "/Applications/M1Lab.app" 2>/dev/null || true
APP="$APP_DIR/M1Lab.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/ui"
cp "$SRC/m1lab_app.py" "$APP/Contents/Resources/"
cp -R "$SRC/ui/." "$APP/Contents/Resources/ui/"
echo "$VERSION" >"$APP/Contents/Resources/VERSION"

cat >"$APP/Contents/MacOS/M1Lab" <<EOF
#!/bin/bash
export M1LAB_ROLE="$ROLE"
export M1LAB_HOST="$HOST"
export M1LAB_USER="$USER_NAME"
DIR="\$(cd "\$(dirname "\$0")" && pwd)"
RES="\$DIR/../Resources"
mkdir -p "\$HOME/.m1lab"
cd "\$RES"
# NO usar tkinter. Solo HTTP + open.
exec /usr/bin/python3 -u "\$RES/m1lab_app.py" >>"\$HOME/.m1lab/app.log" 2>&1
EOF
chmod +x "$APP/Contents/MacOS/M1Lab"

# Icono si hay sips
if [[ -f "$APP/Contents/Resources/ui/assets/icon.jpg" ]] && command -v sips >/dev/null; then
  ICONSET="$TMP/M1Lab.iconset"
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
  <key>CFBundleName</key><string>M1Lab</string>
  <key>CFBundleDisplayName</key><string>M1Lab</string>
  <key>CFBundleIdentifier</key><string>com.m1lab.panel32</string>
  <key>CFBundleVersion</key><string>3.2.0</string>
  <key>CFBundleShortVersionString</key><string>3.2.0</string>
  <key>CFBundleExecutable</key><string>M1Lab</string>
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
echo "✓  Versión:   $VERSION"
echo "  Debe abrir el panel en el navegador (Safari/Chrome)."
echo "  NO debe pedir tkinter ni swiftc."
echo ""

# Preferir abrir con GUI session
open "$APP" 2>/dev/null || true
# También abrir UI directo por si el .app tarda
sleep 1
if [[ -f "$HOME/.m1lab/app.log" ]]; then
  tail -5 "$HOME/.m1lab/app.log" || true
fi

rm -rf "$TMP"
echo "Listo. Si no ves ventana: open $APP && cat ~/.m1lab/app.log"
