#!/usr/bin/env bash
# I controlli dei difetti ancora aperti (prove/unita/aperti/aperto_*.gd): oggi sono rossi apposta, per questo non girano
# con unita.sh né fermano la pubblicazione. Chi corregge un difetto sposta il suo controllo in prove/unita/.
# Uso: strumenti/collaudo.sh [nome]     esempio: strumenti/collaudo.sh aperto_schermi
set -euo pipefail
cd "$(dirname "$0")/.."
timeout "${ATTESA:-600}" "${GODOT:-godot}" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig= -gdir=res://prove/unita/aperti \
  -gprefix=aperto_ -gsuffix=.gd -gexit ${1:+-gselect=$1} 2>&1 | grep -vE '^$|Godot Engine' | tail -60
