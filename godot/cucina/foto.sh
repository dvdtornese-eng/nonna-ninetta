#!/usr/bin/env bash
# Foto dei gesti nella scena di prova. Uso: cucina/foto.sh 390x844 '[passi]' --azione=cut [--testo=…]
set -euo pipefail
QUI="$(cd "$(dirname "$0")/.." && pwd)"
MISURA="$1"; PASSI="$2"; shift 2
F="$(mktemp /tmp/passi-XXXXXX.json)"; printf '%s' "$PASSI" > "$F"; trap 'rm -f "$F"' EXIT
D=1; for a in "$@"; do case "$a" in --densita=*) D="${a#*=}";; esac; done
L=$(( ${MISURA%x*} * D )); A=$(( ${MISURA#*x} * D ))
exec 9>/tmp/ninetta-prova-cucina.lock; flock 9
timeout "${ATTESA:-60}" xvfb-run -a -s "-screen 0 ${L}x${A}x24" "${GODOT:-godot}" --path "$QUI" res://cucina/prova_cucina.tscn --rendering-driver opengl3 --audio-driver Dummy \
  --resolution "${L}x${A}" --position 0,0 -- "--prova=$F" "$@" 2>&1 | grep -E 'PROVA|ERROR|at:|WARNING' | head -40 || true
