#!/usr/bin/env bash
# Importa e controlla che ogni script e ogni scena si aprano senza errori. È il primo passo prima di ogni commit.
set -uo pipefail
cd "$(dirname "$0")/.."
G="${GODOT:-godot}"
timeout 280 "$G" --headless --path . --import > /tmp/importa-$$.log 2>&1
E=$(grep -E 'SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR: Failed|Cannot open file|Compile Error' -A2 /tmp/importa-$$.log; timeout 100 "$G" --headless --path . -s res://strumenti/controlla.gd 2>&1 | grep -E 'ERROR|ROTTO' -A2)
rm -f /tmp/importa-$$.log
if [ -n "$E" ]; then echo "$E" | head -60; echo "✗ ci sono errori"; exit 1; fi
echo "✓ script e scene a posto"
