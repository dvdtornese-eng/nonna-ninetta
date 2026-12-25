#!/usr/bin/env bash
# Le prove senza schermo (GUT). Uso: strumenti/unita.sh [test_nome]
# Senza nome gira tutto, diviso in parti che vanno insieme (PARTI=1 per una fila sola), ognuna con i suoi dati utente.
# Stampa solo l'esito (prove rosse, errori di script, conto): meno righe da leggere. TUTTO=1 per l'uscita intera.
set -uo pipefail
cd "$(dirname "$0")/.."
D="$(mktemp -d /tmp/unita-XXXXXX)"; trap 'rm -rf "$D"' EXIT
gut() { timeout "${TEMPO:-600}" "${GODOT:-godot}" --headless --path . -s addons/gut/gut_cmdln.gd "$@"; }

# l'esito di una parte: errori di script e riepilogo; se la prova si è fermata prima, le ultime righe
esito() {
  sed -i 's/\x1b\[[0-9;]*m//g' "$1"
  if [ -n "${TUTTO:-}" ]; then cat "$1"; return "$2"; fi
  grep -E 'SCRIPT ERROR|Parse Error' -A1 "$1" | head -10
  if grep -q 'Run Summary' "$1"; then
    [ "$2" -eq 0 ] || grep -E '^ +addosso a ' "$1" | head -10  # i difetti rari: chi, dove e quando (test_vita_scansa)
    sed -n '/Run Summary/,$p' "$1" | grep -vE '^$|^[=-]+$|^= Run Summary|^Totals|^Scripts|^Asserts|is now available' | head -60
    return "$2"
  fi
  tail -30 "$1"; echo "✗ le prove non sono arrivate in fondo (uscita $2)"; [ "$2" -ne 0 ] || return 1
  return "$2"
}

if [ -n "${1:-}" ]; then
  gut -gconfig=res://.gutconfig.json -gselect="$1" > "$D/0.log" 2>&1
  esito "$D/0.log" $?; exit $?
fi

PARTI="${PARTI:-$(nproc)}"; [ "$PARTI" -le 4 ] || PARTI=4
find prove/unita -name 'test_*.gd' | sort | sed 's#^#res://#' > "$D/tutte"
split -n "r/$PARTI" "$D/tutte" "$D/parte-"
declare -A CHI
for p in "$D"/parte-*; do
  mkdir "$p.dati"
  XDG_DATA_HOME="$p.dati" gut -gconfig= -glog=1 -gexit -gtest="$(paste -sd, "$p")" > "$p.log" 2>&1 & CHI["$p"]=$!
done
E=0; FATTE=0
for p in "${!CHI[@]}"; do
  wait "${CHI[$p]}"; U=$?
  esito "$p.log" $U > "$p.esito" || { E=1; cat "$p.esito"; }
  [ -z "${TUTTO:-}" ] || cat "$p.esito"
  # ogni file della parte deve aver girato: GUT salta in silenzio quelli che non riesce a leggere
  LETTI=$(sed -n 's/^Scripts *\([0-9]*\).*/\1/p' "$p.log"); VOLUTI=$(wc -l < "$p")
  [ "${LETTI:-0}" -ge "$VOLUTI" ] || { E=1; echo "✗ $(basename "$p"): girati ${LETTI:-0} file di prova su $VOLUTI"; }
  FATTE=$(( FATTE + $(sed -n 's/^Passing Tests *\([0-9]*\).*/\1/p' "$p.log" | grep . || echo 0) ))
done
[ $E -ne 0 ] || echo "✓ $FATTE prove a posto in $(wc -l < "$D/tutte") file, in ${#CHI[@]} parti"
exit $E
