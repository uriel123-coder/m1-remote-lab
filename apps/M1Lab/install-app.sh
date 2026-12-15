#!/usr/bin/env bash
# Instala M1Lab.app premium (UI visual) en cliente o lab.
set -euo pipefail

ROLE="${M1LAB_ROLE:-client}"
HOST="${M1LAB_HOST:-}"
USER_NAME="${M1LAB_USER:-urielnakach}"
APP_DIR="${M1LAB_APP_DIR:-$HOME/Applications}"
BASE="https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab"

echo ""
echo "╔════════════════════════════════════════╗"
echo "║   M1Lab premium — instalando app       ║"
echo "║   rol: $ROLE                           ║"
echo "╚════════════════════════════════════════╝"
echo ""

if [[ "$ROLE" == "client" && -z "$HOST" ]]; then
  read -r -p "IP del lab (100.x o 192.168.x): " HOST || true
fi
HOST="${HOST:-192.168.0.230}"

if ! /usr/bin/python3 -c "import http.server" 2>/dev/null; then
  echo "Se necesita python3 (Command Line Tools)."
  xcode-select --install 2>/dev/null || true
  exit 1
fi

TMP="$(mktemp -d)"
mkdir -p "$TMP/ui/assets"

echo "→ Descargando UI premium…"
curl -fsSL "$BASE/m1lab_app.py" -o "$TMP/m1lab_app.py"
curl -fsSL "$BASE/ui/index.html" -o "$TMP/ui/index.html"
curl -fsSL "$BASE/ui/styles.css" -o "$TMP/ui/styles.css"
curl -fsSL "$BASE/ui/app.js" -o "$TMP/ui/app.js"
curl -fsSL "$BASE/ui/assets/logo.svg" -o "$TMP/ui/assets/logo.svg"
curl -fsSL "$BASE/ui/assets/icon.jpg" -o "$TMP/ui/assets/icon.jpg" || true
chmod +x "$TMP/m1lab_app.py"

mkdir -p "$APP_DIR"
APP="$APP_DIR/M1Lab.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/ui/assets"

cp "$TMP/m1lab_app.py" "$APP/Contents/Resources/m1lab_app.py"
cp -R "$TMP/ui/"* "$APP/Contents/Resources/ui/"

# Icono .icns si hay sips+iconutil
if [[ -f "$TMP/ui/assets/icon.jpg" ]] && command -v sips >/dev/null 2>&1; then
  ICONSET="$TMP/M1Lab.iconset"
  mkdir -p "$ICONSET"
  for sz in 16 32 128 256 512; do
    sips -z $sz $sz "$TMP/ui/assets/icon.jpg" --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null 2>&1 || true
    d=$((sz*2))
    sips -z $d $d "$TMP/ui/assets/icon.jpg" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null 2>&1 || true
  done
  if iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns" 2>/dev/null; then
    ICON_KEY='  <key>CFBundleIconFile</key><string>AppIcon</string>'
  else
    ICON_KEY=""
  fi
else
  ICON_KEY=""
fi

cat >"$APP/Contents/MacOS/M1Lab" <<EOF
#!/bin/bash
export M1LAB_ROLE="$ROLE"
export M1LAB_HOST="$HOST"
export M1LAB_USER="$USER_NAME"
DIR="\$(cd "\$(dirname "\$0")" && pwd)"
RES="\$DIR/../Resources"
cd "\$RES"
# Log de arranque (si se cierra, mira ~/.m1lab/app.log)
mkdir -p "\$HOME/.m1lab"
exec /usr/bin/python3 -u "\$RES/m1lab_app.py" >>"\$HOME/.m1lab/app.log" 2>&1
EOF
chmod +x "$APP/Contents/MacOS/M1Lab"

cat >"$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>M1Lab</string>
  <key>CFBundleDisplayName</key><string>M1Lab</string>
  <key>CFBundleIdentifier</key><string>com.m1lab.panel</string>
  <key>CFBundleVersion</key><string>2.0.0</string>
  <key>CFBundleShortVersionString</key><string>2.0</string>
  <key>CFBundleExecutable</key><string>M1Lab</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSHighResolutionCapable</key><true/>
  ${ICON_KEY}
</dict>
</plist>
EOF

mkdir -p "$HOME/.m1lab"
if [[ "$ROLE" == "client" ]]; then
  cat >"$HOME/.m1lab/ui.json" <<EOF
{
  "role": "client",
  "active": 0,
  "hosts": [{"name": "lab", "host": "$HOST", "user": "$USER_NAME"}]
}
EOF
else
  cat >"$HOME/.m1lab/ui.json" <<EOF
{
  "role": "lab",
  "active": 0,
  "hosts": []
}
EOF
fi

xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

echo "✓  Instalado: $APP"
echo "  Ábrela desde Aplicaciones o el Dock."
open "$APP"
open "$APP_DIR"
rm -rf "$TMP"
