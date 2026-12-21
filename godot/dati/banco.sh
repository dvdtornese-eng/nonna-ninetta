#!/usr/bin/env bash
# Le viste del ricettario nel banco di prova, con foto e tocchi del regista, contro l'anteprima vera.
# Uso: NN_UTENTE=… NN_PASSWORD=… dati/banco.sh 390x844 '[{"attendi":"mondo_pronto"},{"foto":"/tmp/a.png"}]' [--densita=2 …]
set -euo pipefail
cd "$(dirname "$0")/.."
BASE="${NN_BASE:-http://127.0.0.1:8000}"
MISURA="$1"; PASSI="$2"; shift 2
F="$(mktemp /tmp/passi-XXXXXX.json)"; printf '%s' "$PASSI" > "$F"
FOTO="$(mktemp -d /tmp/nn-foto-XXXXXX)"; trap 'rm -rf "$F" "$FOTO"' EXIT
COOKIE="$(NN_BASE="$BASE" dati/cookie_prova.sh)"
for id in ${NN_FOTO:-1 2 3 4 5}; do
  curl -sf -H "Cookie: $COOKIE" "$BASE/apps/nonna-ninetta/ricettario.php?azione=media&id=$id&m=1" -o "$FOTO/${id}m.img" || true
  curl -sf -H "Cookie: $COOKIE" "$BASE/apps/nonna-ninetta/ricettario.php?azione=media&id=$id" -o "$FOTO/$id.img" || true
done
D=1; for a in "$@"; do case "$a" in --densita=*) D="${a#*=}";; esac; done
L=$(( ${MISURA%x*} * D )); A=$(( ${MISURA#*x} * D ))
for n in 2 3 1; do exec 9>"/tmp/ninetta-prova-$n.lock"; flock -n 9 && break; [ "$n" = 1 ] && flock 9; done
timeout "${ATTESA:-110}" xvfb-run -a -s "-screen 0 ${L}x${A}x24" "${GODOT:-godot}" --path . --rendering-driver opengl3 --audio-driver Dummy \
  --resolution "${L}x${A}" --position 0,0 res://dati/banco.tscn -- "--prova=$F" "--cookie=$COOKIE" "--foto-dir=$FOTO" \
  "--server=$BASE/apps/nonna-ninetta/godot/" "$@" 2>&1 | grep -vE '^$|V-Sync|set_use_vsync|OpenGL API|Godot Engine v|XKB|bad value|LLVM' || true
