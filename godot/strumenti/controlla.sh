#!/usr/bin/env bash
# Importa e controlla che ogni script e ogni scena si aprano senza errori e che ogni shader compili.
# È il primo passo prima di ogni commit. Per gli shader serve uno schermo: senza DISPLAY si usa xvfb-run.
set -uo pipefail
cd "$(dirname "$0")/.."
node strumenti/proprieta.mjs || exit 1
node strumenti/prova-spedisci.mjs || exit 1
G="${GODOT:-godot}"
L="$(mktemp /tmp/controlla-XXXXXX)"; trap 'rm -f "$L"*' EXIT
timeout 280 "$G" --headless --path . --import > "$L" 2>&1
E=$(grep -E 'SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR: Failed|Cannot open file|Compile Error' -A2 "$L"; timeout 100 "$G" --headless --path . -s res://strumenti/controlla.gd 2>&1 | grep -E 'ERROR|ROTTO' -A2)
if [ -n "$E" ]; then echo "$E" | head -60; echo "✗ ci sono errori"; exit 1; fi

SCHERMO=()
if [ -z "${DISPLAY:-}" ] || command -v xvfb-run >/dev/null; then
  command -v xvfb-run >/dev/null || { echo "✗ per controllare gli shader serve uno schermo (xvfb-run)"; exit 1; }
  SCHERMO=(xvfb-run -a)
fi
timeout 250 "${SCHERMO[@]}" "$G" --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 320x200 -s res://strumenti/shader.gd > "$L" 2>&1
E=$(grep -E 'SHADER ERROR|SCRIPT ERROR|shader compilation failed|SceneShaderGLES3: |Program linking failed' -A6 "$L")
if [ -n "$E" ] || ! grep -q '^SHADER disegnati' "$L"; then
  [ -n "$E" ] && echo "$E" | head -60 || tail -30 "$L"
  echo "✗ errori negli shader"; exit 1
fi
echo "✓ script, scene e shader a posto ($(grep '^SHADER disegnati' "$L" | cut -d' ' -f3) materiali disegnati)"
