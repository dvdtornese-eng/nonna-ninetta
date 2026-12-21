#!/usr/bin/env bash
# Le prove senza schermo (GUT). Uso: strumenti/unita.sh [test_nome]
set -euo pipefail
cd "$(dirname "$0")/.."
timeout 200 "${GODOT:-godot}" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json ${1:+-gselect=$1} 2>&1 | grep -vE '^$|Godot Engine' | tail -40
