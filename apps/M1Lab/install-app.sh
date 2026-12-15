#!/usr/bin/env bash
# Instala M1Lab.app NATIVA. Fuerza descarga nueva (sin caché) y verifica versión.
set -euo pipefail

ROLE="${M1LAB_ROLE:-client}"
HOST="${M1LAB_HOST:-}"
USER_NAME="${M1LAB_USER:-${USER:-urielnakach}}"
APP_DIR="${M1LAB_APP_DIR:-$HOME/Applications}"
REPO="https://github.com/uriel123-coder/m1-remote-lab.git"
EXPECT_MARK="M1LabNative"
VERSION_EXPECT="3.0.1-native"
BUST="$(date +%s)"

echo ""
echo "╔════════════════════════════════════════════╗"
echo "║  M1Lab nativa v${VERSION_EXPECT}             ║"
echo "║  rol: $ROLE                                ║"
echo "╚════════════════════════════════════════════╝"
echo ""

if [[ "$ROLE" == "client" && -z "${M1LAB_HOST:-}" ]]; then
  if [[ -t 0 ]]; then
    read -r -p "IP del lab (100.x o 192.168.x): " HOST || true
  fi
fi
HOST="${HOST:-${M1LAB_HOST:-192.168.0.230}}"

echo "→ Comprobando python3 + tkinter…"
if ! /usr/bin/python3 -c "import tkinter; print('tkinter-ok')" 2>/dev/null; then
  echo "✗  tkinter no funciona. En la Mac lab (con pantalla) corre:"
  echo "   xcode-select --install"
  echo "   Luego vuelve a instalar la app."
  exit 1
fi
echo "✓  tkinter OK"

TMP="$(mktemp -d)"
SRC="$TMP/src"
echo "→ Descargando repo fresco (git, sin caché)…"
if command -v git >/dev/null 2>&1; then
  git clone --depth 1 --branch main "$REPO" "$SRC" \
    || git clone --depth 1 "$REPO" "$SRC"
else
  echo "Sin git; usando curl…"
  mkdir -p "$SRC/apps/M1Lab"
  curl -fsSL -H "Cache-Control: no-cache" \
    "https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/m1lab_app.py?$BUST" \
    -o "$SRC/apps/M1Lab/m1lab_app.py"
  curl -fsSL -H "Cache-Control: no-cache" \
    "https://raw.githubusercontent.com/uriel123-coder/m1-remote-lab/main/apps/M1Lab/VERSION?$BUST" \
    -o "$SRC/apps/M1Lab/VERSION" || echo "$VERSION_EXPECT" >"$SRC/apps/M1Lab/VERSION"
fi

APP_PY="$SRC/apps/M1Lab/m1lab_app.py"
[[ -f "$APP_PY" ]] || { echo "✗  No bajó m1lab_app.py"; exit 1; }
if ! grep -q "$EXPECT_MARK" "$APP_PY"; then
  echo "✗  El archivo bajado NO es la app nativa nueva."
  echo "   Contiene otra cosa. Revisa red/GitHub."
  exit 1
fi
VER="$(cat "$SRC/apps/M1Lab/VERSION" 2>/dev/null || echo unknown)"
echo "✓  Código nativo OK ($VER)"

# Borrar apps viejas (web y nativa)
echo "→ Quitando M1Lab vieja…"
rm -rf "$HOME/Applications/M1Lab.app" "/Applications/M1Lab.app" 2>/dev/null || true

mkdir -p "$APP_DIR"
APP="$APP_DIR/M1Lab.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$APP_PY" "$APP/Contents/Resources/m1lab_app.py"
echo "$VERSION_EXPECT" >"$APP/Contents/Resources/VERSION"
cp "$SRC/apps/M1Lab/ui/assets/icon.jpg" "$APP/Contents/Resources/icon.jpg" 2>/dev/null || true
cp "$SRC/apps/M1Lab/ui/assets/logo.svg" "$APP/Contents/Resources/logo.svg" 2>/dev/null || true

ICON_KEY=""
if [[ -f "$APP/Contents/Resources/icon.jpg" ]] && command -v sips >/dev/null 2>&1; then
  ICONSET="$TMP/M1Lab.iconset"
  mkdir -p "$ICONSET"
  for sz in 16 32 128 256 512; do
    sips -z $sz $sz "$APP/Contents/Resources/icon.jpg" --out "$ICONSET/icon_${sz}x${sz}.png" >/dev/null 2>&1 || true
    d=$((sz*2))
    sips -z $d $d "$APP/Contents/Resources/icon.jpg" --out "$ICONSET/icon_${sz}x${sz}@2x.png" >/dev/null 2>&1 || true
  done
  if iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns" 2>/dev/null; then
    ICON_KEY='  <key>CFBundleIconFile</key><string>AppIcon</string>'
  fi
fi

cat >"$APP/Contents/MacOS/M1Lab" <<'LAUNCH'
#!/bin/bash
DIR="$(cd "$(dirname "$0")" && pwd)"
RES="$DIR/../Resources"
mkdir -p "$HOME/.m1lab"
export M1LAB_ROLE="${M1LAB_ROLE:-client}"
# Preferir env grabado al instalar
# shellcheck disable=SC1090
[[ -f "$RES/env.sh" ]] && source "$RES/env.sh"
cd "$RES"
/usr/bin/python3 -u "$RES/m1lab_app.py" >>"$HOME/.m1lab/app.log" 2>&1
RC=$?
if [[ $RC -ne 0 ]]; then
  /usr/bin/osascript -e "display dialog \"M1Lab falló (código $RC). Mira ~/.m1lab/app.log\" buttons {\"OK\"} default button 1 with title \"M1Lab\"" 2>/dev/null || true
fi
exit $RC
LAUNCH
chmod +x "$APP/Contents/MacOS/M1Lab"

cat >"$APP/Contents/Resources/env.sh" <<EOF
export M1LAB_ROLE="$ROLE"
export M1LAB_HOST="$HOST"
export M1LAB_USER="$USER_NAME"
EOF

cat >"$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>M1Lab</string>
  <key>CFBundleDisplayName</key><string>M1Lab</string>
  <key>CFBundleIdentifier</key><string>com.m1lab.native</string>
  <key>CFBundleVersion</key><string>3.0.1</string>
  <key>CFBundleShortVersionString</key><string>3.0.1</string>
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
{"role":"client","active":0,"hosts":[{"name":"lab","host":"$HOST","user":"$USER_NAME"}]}
EOF
else
  cat >"$HOME/.m1lab/ui.json" <<EOF
{"role":"lab","active":0,"hosts":[{"name":"lab","host":"127.0.0.1","user":"$USER_NAME"}]}
EOF
fi

echo "→ Verificando app instalada…"
/usr/bin/python3 -m py_compile "$APP/Contents/Resources/m1lab_app.py"
grep -q "$EXPECT_MARK" "$APP/Contents/Resources/m1lab_app.py"
echo "✓  Compila y es la versión nativa"

xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

echo ""
echo "✓  Instalado: $APP"
echo "✓  Versión:   $(cat "$APP/Contents/Resources/VERSION")"
echo ""

if [[ -n "${SSH_CONNECTION:-}" || -n "${SSH_CLIENT:-}" ]]; then
  echo "⚠  Estás por SSH: la app gráfica hay que abrirla EN LA PANTALLA del lab."
  echo "   Con Compartir pantalla / en la Mac lab misma, corre:"
  echo "   open \"$APP\""
  echo "   o Finder → Aplicaciones → M1Lab"
else
  echo "→ Abriendo M1Lab…"
  open "$APP" || true
fi

open "$APP_DIR" 2>/dev/null || true
rm -rf "$TMP"
echo "Listo. Si falla al abrir:  cat ~/.m1lab/app.log"
