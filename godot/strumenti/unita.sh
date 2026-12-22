#!/usr/bin/env bash
# Le prove senza schermo (GUT). Uso: strumenti/unita.sh [test_nome]
# Stampa solo l'esito (prove rosse, errori di script, conto): meno righe da leggere. TUTTO=1 per l'uscita intera.
set -uo pipefail
cd "$(dirname "$0")/.."
L="$(mktemp /tmp/unita-XXXXXX)"; trap 'rm -f "$L"' EXIT
timeout "${TEMPO:-600}" "${GODOT:-godot}" --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json ${1:+-gselect=$1} > "$L" 2>&1
E=$?
sed -i 's/\x1b\[[0-9;]*m//g' "$L"
if [ -n "${TUTTO:-}" ]; then cat "$L"; exit $E; fi
grep -E 'SCRIPT ERROR|Parse Error' -A1 "$L" | head -10
if grep -q 'Run Summary' "$L"; then
  sed -n '/Run Summary/,$p' "$L" | grep -vE '^$|^[=-]+$|^= Run Summary|^Totals|^Scripts|^Asserts|is now available' | head -60
else
  tail -30 "$L"; echo "✗ le prove non sono arrivate in fondo (uscita $E)"; [ $E -ne 0 ] || E=1
fi
exit $E
