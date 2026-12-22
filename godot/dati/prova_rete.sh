#!/usr/bin/env bash
# La prova contro l'anteprima vera: accesso, ricette, preferita (rimessa com'era), proposta, foto, chat.
# Uso: NN_UTENTE=… NN_PASSWORD=… dati/prova_rete.sh
set -euo pipefail
cd "$(dirname "$0")/.."
BASE="${NN_BASE:-http://127.0.0.1:8000}"
COOKIE="$(NN_BASE="$BASE" dati/cookie_prova.sh)"
timeout 120 "${GODOT:-godot}" --headless --path . res://dati/prova_rete.tscn -- "--cookie=$COOKIE" "--server=$BASE/apps/nonna-ninetta/godot/" 2>&1 | grep -vE '^$|Godot Engine'
