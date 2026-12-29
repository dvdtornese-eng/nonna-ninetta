#!/usr/bin/env bash
# Il passaggio: il gioco Godot prende il posto di quello three.js (vedi web/PASSAGGIO.md). Si può annullare.
# Uso: strumenti/passaggio.sh [--annulla] [RADICE]      RADICE = la copia del repository (predefinita: questa)
set -euo pipefail
ANNULLA=0; [ "${1:-}" = "--annulla" ] && { ANNULLA=1; shift; }
RADICE="$(cd "${1:-$(dirname "$0")/../..}" && pwd)"
G="$RADICE/apps/nonna-ninetta"
WEB="$RADICE/godot/web/index.html"
IMPOSTAZIONI="$RADICE/godot/ui/viste/impostazioni.gd"
PROVE=("$RADICE/strumenti/prova-nonna-mondo.mjs" "$RADICE/strumenti/prova-nonna-effetti.mjs") # aprono il gioco three.js
[ -f "$G/index.html" ] && [ -f "$WEB" ] || { echo "✗ $RADICE non è il repository del gioco"; exit 1; }

if [ "$ANNULLA" = 1 ]; then
  [ -f "$G/prima.html" ] || { echo "✗ non c'è $G/prima.html: il passaggio non è stato fatto"; exit 1; }
  mv "$G/prima.html" "$G/index.html"
  sed -i '/<script src="chiusa\.js">/d' "$G/index.html"
  rm -f "$G/vai.js" "$G/chiusa.js"
  sed -i 's|href="\.\./prima\.html"|href="../"|' "$WEB"
  sed -i 's|Rete\.gioco("prima\.html")|Rete.gioco("")|' "$IMPOSTAZIONI"
  sed -i 's|/apps/nonna-ninetta/prima\.html?prova|/apps/nonna-ninetta/?prova|' "${PROVE[@]}"
  echo "✓ annullato: torna il gioco di prima"
  exit 0
fi

[ ! -f "$G/prima.html" ] || { echo "✗ il passaggio è già fatto (c'è prima.html)"; exit 1; }
# il gioco di prima resta intero accanto, con gli stessi percorsi: si apre scrivendo prima.html
mv "$G/index.html" "$G/prima.html"
cat > "$G/index.html" <<'HTML'
<!doctype html>
<html lang="it">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#0f3646">
<title>Cucina di Nonna Ninetta</title>
<script src="vai.js"></script>
</head>
<body>
<h1>Cucina di Nonna Ninetta</h1>
<p><a href="godot/">Entra nella masseria</a></p>
<p><a href="godot/leggi.html">Leggi le ricette senza 3D</a></p>
</body>
</html>
HTML
# con uno script e non con «refresh»: così i segnalibri (#ricetta/frisa) e i parametri arrivano al gioco
cat > "$G/vai.js" <<'JS'
location.replace("godot/" + location.search + location.hash);
JS
# i collegamenti «Gioco di prima» (attesa, avviso di guasto, impostazioni) vanno al suo indirizzo nuovo
sed -i 's|href="\.\./">Gioco di prima|href="../prima.html">Gioco di prima|' "$WEB"
sed -i 's|Rete\.gioco("")|Rete.gioco("prima.html")|' "$IMPOSTAZIONI"
sed -i 's|/apps/nonna-ninetta/?prova|/apps/nonna-ninetta/prima.html?prova|' "${PROVE[@]}"
echo "✓ fatto in $RADICE: controllare con git diff, poi unire e pubblicare"
