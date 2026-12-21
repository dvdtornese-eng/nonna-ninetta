#!/usr/bin/env bash
# Una prova col regista (prove/regista.gd) in una finestra finta, senza scheda grafica.
# Uso: strumenti/prova.sh 390x844 '[{"attendi":"mondo_pronto"},{"salta":"pozzo"},{"foto":"/tmp/a.png"}]' [--ora=0.42 --qualita=leggera …]
# La misura è in punti dell'interfaccia; con --densita=2 la finestra raddoppia come su un telefono vero.
set -euo pipefail
QUI="$(cd "$(dirname "$0")/.." && pwd)"
MISURA="$1"; PASSI="$2"; shift 2
F="$(mktemp /tmp/passi-XXXXXX.json)"; printf '%s' "$PASSI" > "$F"; trap 'rm -f "$F"' EXIT
D=1; for a in "$@"; do case "$a" in --densita=*) D="${a#*=}";; esac; done
L=$(( ${MISURA%x*} * D )); A=$(( ${MISURA#*x} * D ))
# Al massimo tre finestre insieme su questa macchina: chi arriva dopo aspetta il suo turno
for n in 1 2 3 1; do exec 9>"/tmp/ninetta-prova-$n.lock"; if [ "$n" = 1 ] && [ -n "${GIRO:-}" ]; then flock 9; break; fi; flock -n 9 && break; GIRO=1; done
timeout "${ATTESA:-110}" xvfb-run -a -s "-screen 0 ${L}x${A}x24" "${GODOT:-godot}" --path "$QUI" --rendering-driver opengl3 --audio-driver Dummy \
  --resolution "${L}x${A}" --position 0,0 -- "--prova=$F" "$@" 2>&1 | grep -vE '^$|V-Sync|set_use_vsync|OpenGL API|Godot Engine v|XKB|bad value|LLVM' || true
