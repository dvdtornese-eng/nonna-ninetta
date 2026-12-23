#!/usr/bin/env bash
# Il giocatore finto (prove/prova_giocatore_finto.gd): gioca da sé con due pollici e dice se qualcosa si è rotto.
# Uso: strumenti/giocatore.sh [opzioni] [-- parametri per il gioco]
#   --semi "1 2 3"             con che semi giocare (stesso seme e stesso codice = stesse mosse di partenza)
#   --misure "390x844 1180x820"  grandezze dello schermo, in punti
#   --foto CARTELLA            salva anche le foto (serve xvfb-run; molto più lento)
#   --registro CARTELLA        tiene il racconto completo di ogni partita
#   --verboso                  stampa ogni mossa
# Uscita: 0 tutto bene · 1 guasto · 2 non verificato (il giocatore non è riuscito a provare).
# Solo Linux: altrove i collegamenti toccati aprirebbero il browser vero.
# Prima volta: il progetto va importato ($GODOT --headless --path godot --import).
set -uo pipefail
QUI="$(cd "$(dirname "$0")/.." && pwd)"
GODOT="${GODOT:-godot}"
SEMI="1 2 3"
MISURE="390x844 1180x820"
FOTO=""
REGISTRO=""
VERBOSO=0
ALTRI=()

non_verificato() { echo "NON VERIFICATO: $*" >&2; exit 2; }

while [ $# -gt 0 ]; do
  case "$1" in
    --semi) SEMI="${2:?}"; shift 2 ;;
    --misure) MISURE="${2:?}"; shift 2 ;;
    --foto) FOTO="${2:?}"; shift 2 ;;
    --registro) REGISTRO="${2:?}"; shift 2 ;;
    --verboso) VERBOSO=1; shift ;;
    --) shift; ALTRI=("$@"); break ;;
    *) non_verificato "opzione sconosciuta: $1" ;;
  esac
done

[ "$(uname)" = "Linux" ] || non_verificato "il giocatore gira solo su Linux"
command -v "$GODOT" >/dev/null || non_verificato "Godot non trovato (GODOT=/percorso/godot)"
[ -d "$QUI/.godot/imported" ] || non_verificato "progetto non importato ($GODOT --headless --path $QUI --import)"
[ -z "$FOTO" ] || command -v xvfb-run >/dev/null || non_verificato "per le foto serve xvfb-run"

T="$(mktemp -d /tmp/giocatore-XXXXXX)"
trap 'rm -rf "$T"' EXIT
[ -z "$REGISTRO" ] || mkdir -p "$REGISTRO" || non_verificato "non posso creare $REGISTRO"
# un finto «apri nel browser»: annota l'indirizzo, così il giocatore vede che il tasto ha fatto qualcosa
mkdir "$T/bin"
printf '#!/bin/sh\necho "$@" >> "$GIOCATORE_APERTI"\n' > "$T/bin/xdg-open"
chmod +x "$T/bin/xdg-open"

peggio=0  # 1 (guasto) vince su 2 (non verificato), che vince su 0
for misura in $MISURE; do
  for seme in $SEMI; do
    nome="$misura-seme$seme"
    diario="${REGISTRO:-$T}/$nome.log"
    # memoria del gioco (user://) nuova a ogni partita
    casa="$T/$nome"; mkdir -p "$casa"
    grafica=(--headless)
    prima=()
    foto=()
    if [ -n "$FOTO" ]; then
      mkdir -p "$FOTO/$misura" || non_verificato "non posso creare $FOTO"
      grafica=(--rendering-driver opengl3 --audio-driver Dummy --resolution "$misura" --position 0,0)
      prima=(xvfb-run -a -s "-screen 0 ${misura}x24")
      foto=("--foto=$(cd "$FOTO/$misura" && pwd)")
    fi
    inizio=$(date +%s)
    XDG_DATA_HOME="$casa" GIOCATORE_APERTI="$casa/aperti.txt" PATH="$T/bin:$PATH" \
      timeout "${ATTESA:-900}" ${prima[@]+"${prima[@]}"} "$GODOT" --path "$QUI" "${grafica[@]}" --fixed-fps 30 --quit-after 60000 \
      res://prove/prova_giocatore_finto.tscn -- "--seme=$seme" "--misura=$misura" "--verboso=$VERBOSO" --tocco=1 --densita=1 \
      --ora=0.42 --giorno=2026-12-22 --server=http://127.0.0.1:9/apps/nonna-ninetta/godot/ \
      ${foto[@]+"${foto[@]}"} ${ALTRI[@]+"${ALTRI[@]}"} > "$diario" 2>&1
    uscita=$?
    secondi=$(( $(date +%s) - inizio ))

    esito="$(grep -a '^GIOCATORE ESITO ' "$diario" | tail -1)"
    errori="$(grep -a -E '^SCRIPT ERROR' "$diario" | sort | uniq -c)"
    if [ -n "$errori" ] && grep -a -A1 -E '^SCRIPT ERROR' "$diario" | grep -qE '^ +at: .*res://prove/prova_giocatore_'; then
      codice=2  # si è rotto il giocatore: la partita non vale
    elif [ -n "$errori" ]; then
      codice=1
    elif [ -z "$esito" ] || [ "$uscita" -gt 2 ]; then
      codice=2  # si è fermato senza verdetto (tempo scaduto, motore caduto)
    else
      codice=$uscita
    fi

    case $codice in 0) parola="ok" ;; 1) parola="GUASTO" ;; *) parola="NON VERIFICATO" ;; esac
    echo "== $misura, seme $seme: $parola (${secondi} s) ${esito#GIOCATORE ESITO * seme=* }"
    [ "$VERBOSO" = 1 ] && grep -a '^GIOCATORE   ' "$diario"
    grep -a -E '^GIOCATORE (GUASTO|NOTA|NON VERIFICATO|ERRORE DEL MOTORE)|^      prima:' "$diario"
    [ -n "$errori" ] && printf '%s\n' "$errori"
    if [ -z "$esito" ]; then
      echo "   nessun verdetto (uscita $uscita). Ultime righe:"
      tail -8 "$diario" | sed 's/^/   /'
    fi

    if [ "$codice" = 1 ]; then peggio=1; elif [ "$codice" != 0 ] && [ "$peggio" = 0 ]; then peggio=2; fi
  done
done

case $peggio in 0) echo "GIOCATORE FINTO: tutto bene" ;; 1) echo "GIOCATORE FINTO: ci sono guasti" ;; *) echo "GIOCATORE FINTO: non verificato" ;; esac
exit $peggio
