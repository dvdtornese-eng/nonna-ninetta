#!/usr/bin/env bash
# Foto del solo reparto terra, in una finestra finta. Uso: mondo/terra/prova.sh 390x844 scatti.json [parametri]
set -euo pipefail
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
MISURA="$1"; SCATTI="$(realpath "$2")"; shift 2
D=1; for a in "$@"; do case "$a" in --densita=*) D="${a#*=}";; esac; done
L=$(( ${MISURA%x*} * D )); A=$(( ${MISURA#*x} * D ))
# stessa fila delle altre prove (tre finestre insieme sulla macchina)
for n in 1 2 3; do exec 9>"/tmp/ninetta-prova-$n.lock"; flock -n 9 && break; [ "$n" = 3 ] && flock 9; done
timeout "${ATTESA:-280}" xvfb-run -a -s "-screen 0 ${L}x${A}x24" "${GODOT:-godot}" --path "$QUI" --rendering-driver opengl3 --audio-driver Dummy \
  --resolution "${L}x${A}" --position 0,0 res://mondo/terra/prova_terra.tscn -- "--scatti=$SCATTI" "$@" 2>&1 | grep -vE '^$|V-Sync|set_use_vsync|OpenGL API|Godot Engine v|XKB|bad value|LLVM' || true
