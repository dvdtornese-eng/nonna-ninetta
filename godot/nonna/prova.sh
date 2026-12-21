#!/usr/bin/env bash
# Come strumenti/prova.sh, ma sulla scena di prova della nonna.
# Uso: nonna/prova.sh 390x844 '[{"attendi":"mondo_pronto"},…]' [--ora=0.42 --densita=2 --tocco=1 --giro=1]
set -euo pipefail
QUI="$(cd "$(dirname "$0")/.." && pwd)"
MISURA="$1"; PASSI="$2"; shift 2
F="$(mktemp /tmp/passi-XXXXXX.json)"; printf '%s' "$PASSI" > "$F"; trap 'rm -f "$F"' EXIT
D=1; for a in "$@"; do case "$a" in --densita=*) D="${a#*=}";; esac; done
L=$(( ${MISURA%x*} * D )); A=$(( ${MISURA#*x} * D ))
exec 9>/tmp/ninetta-prova-3.lock; flock 9
timeout "${ATTESA:-170}" xvfb-run -a -s "-screen 0 ${L}x${A}x24" "${GODOT:-godot}" --path "$QUI" --rendering-driver opengl3 --audio-driver Dummy \
  --resolution "${L}x${A}" --position 0,0 res://nonna/prova_nonna.tscn -- "--prova=$F" "$@" 2>&1 | grep -vE '^$|V-Sync|set_use_vsync|OpenGL API|Godot Engine v|XKB|bad value|LLVM' || true
