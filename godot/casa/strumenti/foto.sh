#!/usr/bin/env bash
# Foto della casa da sola. Uso (da godot/): casa/strumenti/foto.sh 390x844 scatti.json [--densita=2 --qualita=leggera]
set -euo pipefail
QUI="$(cd "$(dirname "$0")/../.." && pwd)"
MISURA="$1"; SCATTI="$2"; shift 2
D=1; for a in "$@"; do case "$a" in --densita=*) D="${a#*=}";; esac; done
L=$(( ${MISURA%x*} * D )); A=$(( ${MISURA#*x} * D ))
for n in 1 2 3 1; do exec 9>"/tmp/ninetta-prova-$n.lock"; if [ "$n" = 1 ] && [ -n "${GIRO:-}" ]; then flock 9; break; fi; flock -n 9 && break; GIRO=1; done
timeout "${ATTESA:-1500}" xvfb-run -a -s "-screen 0 ${L}x${A}x24" "${GODOT:-godot}" --path "$QUI" --rendering-driver opengl3 --audio-driver Dummy \
  --resolution "${L}x${A}" --position 0,0 res://casa/prova_casa.tscn -- "--scatti=$SCATTI" "$@" 2>&1 | grep -vE '^$|V-Sync|set_use_vsync|OpenGL API|Godot Engine v|XKB|bad value|LLVM' || true
