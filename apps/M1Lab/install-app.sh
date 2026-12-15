#!/usr/bin/env bash
# Instala M1Lab.app en /Applications (o ~/Applications) — cliente o lab.
set -euo pipefail

ROLE="${M1LAB_ROLE:-client}"   # client | lab
HOST="${M1LAB_HOST:-}"
USER_NAME="${M1LAB_USER:-urielnakach}"
APP_DIR="${M1LAB_APP_DIR:-$HOME/Applications}"
REPO_RAW="https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab"

echo ""
echo "╔══════════════════════════════════════╗"
echo "║  Instalar M1Lab.app  (rol: $ROLE)    ║"
echo "╚══════════════════════════════════════╝"
echo ""

if [[ "$ROLE" == "client" && -z "$HOST" ]]; then
  read -r -p "IP del lab (100.x o 192.168.x): " HOST || true
fi
HOST="${HOST:-192.168.0.230}"

TMP="$(mktemp -d)"
curl -fsSL "$REPO_RAW/m1lab_app.py" -o "$TMP/m1lab_app.py"
chmod +x "$TMP/m1lab_app.py"

# ¿Python3 usable?
if ! /usr/bin/python3 -c "import tkinter" 2>/dev/null; then
  echo "Falta tkinter. Instala Command Line Tools: xcode-select --install"
  exit 1
fi

mkdir -p "$APP_DIR"
APP="$APP_DIR/M1Lab.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Launcher
cat >"$APP/Contents/MacOS/M1Lab" <<EOF
#!/bin/bash
export M1LAB_ROLE="$ROLE"
export M1LAB_HOST="$HOST"
export M1LAB_USER="$USER_NAME"
DIR="\$(cd "\$(dirname "\$0")" && pwd)"
# Preferir python3 del sistema
exec /usr/bin/python3 "\$DIR/../Resources/m1lab_app.py"
EOF
chmod +x "$APP/Contents/MacOS/M1Lab"
cp "$TMP/m1lab_app.py" "$APP/Contents/Resources/m1lab_app.py"

cat >"$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>M1Lab</string>
  <key>CFBundleDisplayName</key><string>M1Lab</string>
  <key>CFBundleIdentifier</key><string>com.m1lab.panel</string>
  <key>CFBundleVersion</key><string>1.0.0</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleExecutable</key><string>M1Lab</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF

# Config inicial
mkdir -p "$HOME/.m1lab"
if [[ "$ROLE" == "client" ]]; then
  cat >"$HOME/.m1lab/ui.json" <<EOF
{
  "role": "client",
  "active": 0,
  "hosts": [
    {"name": "lab", "host": "$HOST", "user": "$USER_NAME"}
  ]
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

# Quitar cuarentena Gatekeeper del .app local
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

echo "✓  App: $APP"
echo "  Rol:  $ROLE"
[[ "$ROLE" == "client" ]] && echo "  Host: $USER_NAME@$HOST"
echo ""
echo "Ábrela con:"
echo "  open \"$APP\""
open "$APP" 2>/dev/null || true
open "$APP_DIR" 2>/dev/null || true
rm -rf "$TMP"
