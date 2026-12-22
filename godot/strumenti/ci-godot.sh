#!/usr/bin/env bash
# Prepara Godot e i modelli di esportazione web su una macchina Linux pulita (GitHub Actions).
# Uso: strumenti/ci-godot.sh <cartella>   → scrive <cartella>/godot; i modelli vanno in ~/.local/share/godot.
# Entrambe le cartelle si tengono in cache: il secondo giro non scarica niente.
set -euo pipefail
VERSIONE="${GODOT_VERSIONE:-4.8}"; TAG="$VERSIONE-stable"
DOVE="${1:?cartella di destinazione}"
MODELLI="$HOME/.local/share/godot/export_templates/$VERSIONE.stable"
BASE="https://github.com/godotengine/godot-builds/releases/download/$TAG"
mkdir -p "$DOVE" "$MODELLI"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
scarica() { curl -fsSL --retry 3 --retry-delay 5 -o "$TMP/$1" "$BASE/$1"; }
# le impronte pubblicate con la versione: un file rovinato a metà non passa
controlla() { (cd "$TMP" && grep " $1\$" SHA512-SUMS.txt | sha512sum -c --quiet -); }

if [ ! -x "$DOVE/godot" ] || [ ! -f "$MODELLI/web_nothreads_release.zip" ]; then
  scarica SHA512-SUMS.txt
  if [ ! -x "$DOVE/godot" ]; then
    Z="Godot_v${TAG}_linux.x86_64.zip"; scarica "$Z"; controlla "$Z"
    unzip -q "$TMP/$Z" -d "$TMP/motore"; mv "$TMP/motore/Godot_v${TAG}_linux.x86_64" "$DOVE/godot"; chmod +x "$DOVE/godot"
  fi
  if [ ! -f "$MODELLI/web_nothreads_release.zip" ]; then
    T="Godot_v${TAG}_export_templates.tpz"; scarica "$T"; controlla "$T"
    # dei modelli (oltre 1 GB) servono solo quelli web senza thread
    unzip -q -j "$TMP/$T" templates/web_nothreads_release.zip templates/web_nothreads_debug.zip templates/version.txt -d "$MODELLI"
  fi
fi
"$DOVE/godot" --version
