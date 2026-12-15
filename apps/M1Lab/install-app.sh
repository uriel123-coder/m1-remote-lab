#!/usr/bin/env bash
# Instala M1Lab.app nativa AppKit (Swift). Sin tkinter (evita crash 134).
set -euo pipefail

ROLE="${M1LAB_ROLE:-lab}"
HOST="${M1LAB_HOST:-192.168.0.230}"
USER_NAME="${M1LAB_USER:-${USER:-urielnakach}}"
APP_DIR="${M1LAB_APP_DIR:-$HOME/Applications}"
REPO="https://github.com/uriel123-coder/m1-remote-lab.git"
VERSION="3.1.0-appkit"

echo ""
echo "╔════════════════════════════════════════════╗"
echo "║  M1Lab nativa AppKit  $VERSION             ║"
echo "║  rol: $ROLE   (sin tkinter)                ║"
echo "╚════════════════════════════════════════════╝"
echo ""

if [[ -n "${SSH_CONNECTION:-}${SSH_CLIENT:-}" ]]; then
  echo "⚠  Estás por SSH. Instala/abre esto con Compartir pantalla en el lab."
fi

need_cmd() { command -v "$1" >/dev/null 2>&1 || return 1; }

if ! need_cmd swiftc; then
  echo "✗  No hay swiftc. Instala Command Line Tools:"
  echo "   xcode-select --install"
  echo "   (espera a que termine) y vuelve a correr este instalador."
  xcode-select --install 2>/dev/null || true
  exit 1
fi
echo "✓  swiftc OK: $(swiftc --version 2>/dev/null | head -1)"

TMP="$(mktemp -d)"
echo "→ Clonando repo…"
git clone --depth 1 --branch main "$REPO" "$TMP/src" 2>/dev/null \
  || git clone --depth 1 "$REPO" "$TMP/src"

SWIFT="$TMP/src/apps/M1Lab/M1Lab.swift"
[[ -f "$SWIFT" ]] || { echo "✗  Falta M1Lab.swift"; exit 1; }

rm -rf "$HOME/Applications/M1Lab.app" "/Applications/M1Lab.app" 2>/dev/null || true
mkdir -p "$APP_DIR"
APP="$APP_DIR/M1Lab.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "→ Compilando app nativa (30–90s)…"
# SDK macOS
SDK="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null || true)"
if [[ -n "$SDK" ]]; then
  swiftc -O -sdk "$SDK" \
    -framework AppKit -framework Foundation \
    -o "$APP/Contents/MacOS/M1Lab.bin" \
    "$SWIFT" 2>"$TMP/build.log" || {
      echo "✗  Compilación falló. Log:"
      cat "$TMP/build.log"
      exit 1
    }
else
  swiftc -O \
    -framework AppKit -framework Foundation \
    -o "$APP/Contents/MacOS/M1Lab.bin" \
    "$SWIFT" 2>"$TMP/build.log" || {
      echo "✗  Compilación falló. Log:"
      cat "$TMP/build.log"
      exit 1
    }
fi
chmod +x "$APP/Contents/MacOS/M1Lab.bin"
echo "$VERSION" >"$APP/Contents/Resources/VERSION"

# Launcher con variables de entorno
cat >"$APP/Contents/MacOS/M1Lab" <<EOF
#!/bin/bash
export M1LAB_ROLE="$ROLE"
export M1LAB_HOST="$HOST"
export M1LAB_USER="$USER_NAME"
DIR="\$(cd "\$(dirname "\$0")" && pwd)"
mkdir -p "\$HOME/.m1lab"
exec "\$DIR/M1Lab.bin" >>"\$HOME/.m1lab/app.log" 2>&1
EOF
chmod +x "$APP/Contents/MacOS/M1Lab"

cat >"$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>M1Lab</string>
  <key>CFBundleDisplayName</key><string>M1Lab</string>
  <key>CFBundleIdentifier</key><string>com.m1lab.appkit</string>
  <key>CFBundleVersion</key><string>3.1.0</string>
  <key>CFBundleShortVersionString</key><string>3.1.0</string>
  <key>CFBundleExecutable</key><string>M1Lab</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
EOF

mkdir -p "$HOME/.m1lab"
cat >"$HOME/.m1lab/ui.json" <<EOF
{"role":"$ROLE","active":0,"hosts":[{"name":"lab","host":"$HOST","user":"$USER_NAME"}]}
EOF

xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

echo ""
echo "✓  Instalado: $APP"
echo "✓  Versión:   $VERSION"
echo ""

if [[ -n "${SSH_CONNECTION:-}${SSH_CLIENT:-}" ]]; then
  echo "Abre en la pantalla del lab:"
  echo "  open \"$APP\""
else
  open "$APP" || true
fi
open "$APP_DIR" 2>/dev/null || true
rm -rf "$TMP"
echo "Si falla: cat ~/.m1lab/app.log"
