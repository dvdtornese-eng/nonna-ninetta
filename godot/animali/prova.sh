#!/usr/bin/env bash
# Come strumenti/prova.sh ma sul banco di prova (terreno grezzo). Uso: animali/prova.sh 640x400 'PASSI' [--ora=0.42 …]
# SCENA=res://effetti/prova_effetti.tscn per gli effetti.
set -euo pipefail
QUI="$(cd "$(dirname "$0")/.." && pwd)"
MISURA="$1"; PASSI="$2"; shift 2
F="$(mktemp /tmp/passi-XXXXXX.json)"; printf '%s' "$PASSI" > "$F"; trap 'rm -f "$F"' EXIT
D=1; for a in "$@"; do case "$a" in --densita=*) D="${a#*=}";; esac; done
L=$(( ${MISURA%x*} * D )); A=$(( ${MISURA#*x} * D ))
timeout "${ATTESA:-110}" xvfb-run -a -s "-screen 0 ${L}x${A}x24" "${GODOT:-godot}" --path "$QUI" "${SCENA:-res://animali/prova_animali.tscn}" \
  --rendering-driver opengl3 --audio-driver Dummy --resolution "${L}x${A}" --position 0,0 -- "--prova=$F" "$@" 2>&1 | grep -vE '^$|V-Sync|set_use_vsync|OpenGL API|Godot Engine v|XKB|bad value|LLVM' || true
