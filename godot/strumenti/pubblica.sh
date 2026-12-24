#!/usr/bin/env bash
# Esporta il gioco per il web e lo mette pronto in godot/esporta/ (vedi web/LEGGIMI.md).
# Uso: strumenti/pubblica.sh [--senza-tetti]      GODOT=/percorso/godot   USCITA=/altra/cartella
#      MODELLO_WEB=/percorso/web_nothreads_release.zip per il motore ridotto (godot-motore.yml); senza, quello ufficiale
set -euo pipefail
QUI="$(cd "$(dirname "$0")/.." && pwd)"
G="${GODOT:-godot}"
USCITA="${USCITA:-$QUI/esporta}"
TETTI=1; [ "${1:-}" = "--senza-tetti" ] && TETTI=0
LAVORO="$(mktemp -d /tmp/pubblica-XXXXXX)"
pulisci() {
  [ -f "$LAVORO/export_presets.cfg" ] && cp "$LAVORO/export_presets.cfg" "$QUI/export_presets.cfg"
  rm -rf "$LAVORO"
}
trap pulisci EXIT
T0=$(date +%s); passo() { echo "▸ $1 ($(( $(date +%s) - T0 )) s)"; }
errori() { grep -E 'SCRIPT ERROR|Parse Error|SHADER ERROR|Compile Error|ERROR: (Failed|Cannot|Could not)' -A2 "$1" || true; }

mkdir -p "$USCITA"
# senza questo Godot importerebbe anche ciò che ha appena esportato
touch "$USCITA/.gdignore"
find "$USCITA" -mindepth 1 -not -name .gdignore -delete

passo "importazione"
timeout 600 "$G" --headless --path "$QUI" --import > "$LAVORO/importa.log" 2>&1 || { tail -30 "$LAVORO/importa.log"; exit 1; }
passo "esportazione"
if [ -n "${MODELLO_WEB:-}" ]; then
  [ -s "$MODELLO_WEB" ] || { echo "✗ non trovo il modello $MODELLO_WEB"; exit 1; }
  # solo per questa esportazione: all'uscita export_presets.cfg torna com'era
  cp "$QUI/export_presets.cfg" "$LAVORO/export_presets.cfg"
  sed -i "s|^custom_template/release=.*|custom_template/release=\"$MODELLO_WEB\"|" "$QUI/export_presets.cfg"
  echo "  motore ridotto: $MODELLO_WEB"
fi
mkdir -p "$LAVORO/web"
timeout 600 "$G" --headless --path "$QUI" --export-release Web "$LAVORO/web/index.html" > "$LAVORO/esporta.log" 2>&1 || { tail -30 "$LAVORO/esporta.log"; exit 1; }
E="$(errori "$LAVORO/esporta.log")"; if [ -n "$E" ]; then echo "$E" | head -30; echo "✗ errori nell'esportazione"; exit 1; fi
for f in index.js index.wasm index.pck; do [ -s "$LAVORO/web/$f" ] || { echo "✗ manca $f: ci sono i modelli di esportazione web (nothreads)?"; tail -20 "$LAVORO/esporta.log"; exit 1; }; done

passo "pacchi"
timeout 300 "$G" --headless --path "$QUI" -s res://strumenti/dipendenze.gd -- "$LAVORO/dipendenze.json" > "$LAVORO/dip.log" 2>&1 || { tail -30 "$LAVORO/dip.log"; exit 1; }
[ -s "$LAVORO/dipendenze.json" ] || { tail -30 "$LAVORO/dip.log"; exit 1; }
GODOT="$G" node "$QUI/strumenti/pacchi.mjs" "$LAVORO/web/index.pck" "$LAVORO/dipendenze.json" "$LAVORO" "$USCITA"

passo "motore e pagina"
cp "$LAVORO/web/index.js" "$LAVORO/web"/index.audio*.js "$USCITA/"
node "$QUI/strumenti/scarico-continuo.mjs" "$USCITA/index.js"  # lo scarico non va al passo dei fotogrammi
cp "$QUI/web/avvio.js" "$QUI/web/battito.js" "$QUI/web/scarichi.js" "$QUI/web/spedisci.php" "$QUI/web/ponte.js" "$QUI/web/stile.css" "$QUI/web/nonna.webmanifest" "$QUI"/web/icona-*.png "$QUI"/web/leggi.{html,css,js} "$USCITA/"
cp "$QUI/../apps/nonna-ninetta/diario.js" "$USCITA/"  # lo stesso diario del gioco di prima
mkdir -p "$USCITA/terzi" "$USCITA/font"
cp "$QUI"/web/terzi/* "$USCITA/terzi/"
cp "$QUI"/ui/font/gloock-latin-400-normal.woff2 "$QUI"/ui/font/figtree-latin-600-normal.woff2 "$QUI"/ui/font/figtree-latin-400-normal.woff2 "$QUI"/ui/font/LICENZA-*.txt "$USCITA/font/"

# le voci delle ricette restano file sciolti accanto alla pagina: solo ciò che il sito sa servire
if [ -d "$QUI/voci" ]; then
  while IFS= read -r -d '' f; do
    r="${f#"$QUI"/}"
    case "$f" in
      *.mp3|*.ogg|*.wav) mkdir -p "$USCITA/$(dirname "$r")"; cp "$f" "$USCITA/$r" ;;
      *.import|*.uid|*.gd|*.md|*/.gdignore|*.tscn|*.tres) ;;
      *) echo "  nota: $r non viene pubblicato (il sito serve le voci solo come .mp3, .ogg, .wav)" ;;
    esac
  done < <(find "$QUI/voci" -type f -print0)
fi

impronta() { sha256sum "$1" | cut -c1-10; }
peso() { stat -c %s "$1"; }
sed -e "s/__PESO_WASM__/$(peso "$LAVORO/web/index.wasm")/" -e "s/__PESO_PCK__/$(peso "$USCITA/index.pck")/" \
    -e "s/__V_SCARICHI__/$(impronta "$USCITA/scarichi.js")/" -e "s/__V_PCK__/$(impronta "$USCITA/index.pck")/" \
    -e "s/__V_MOTORE__/$(impronta "$USCITA/index.js")/" -e "s/__V_RIPIEGO__/$(impronta "$USCITA/terzi/fflate.js")/" \
    -e "s/__V_STILE__/$(impronta "$USCITA/stile.css")/" -e "s/__V_PONTE__/$(impronta "$USCITA/ponte.js")/" \
    -e "s/__V_BATTITO__/$(impronta "$USCITA/battito.js")/" -e "s/__V_AVVIO__/$(impronta "$USCITA/avvio.js")/" -e "s/__V_DIARIO__/$(impronta "$USCITA/diario.js")/" "$QUI/web/index.html" > "$USCITA/index.html"
node "$QUI/strumenti/elenco-file.mjs" "$LAVORO/web/index.wasm" "$USCITA" $([ "$TETTI" = 1 ] && echo 11 || echo 5)  # il motore in pezzi e l'elenco dei file nella pagina (nelle prove si comprime alla svelta)
sed -i -e "s/__V_LEGGI_CSS__/$(impronta "$USCITA/leggi.css")/" -e "s/__V_LEGGI_JS__/$(impronta "$USCITA/leggi.js")/" "$USCITA/leggi.html"
if grep -q '__[A-Z_]*__' "$USCITA/index.html" "$USCITA/leggi.html"; then echo "✗ segnaposto rimasti in index.html"; exit 1; fi

passo "pesi"
node "$QUI/strumenti/pesi.mjs" "$USCITA" "$TETTI"
rm -f "$USCITA/pacchi.json"
passo "pronto in $USCITA"
