#!/usr/bin/env bash
# Compila trascodifica.wasm per Nonna Ninetta (vedi LEGGIMI.md). Serve Zig 0.14.1 (pip install ziglang==0.14.1).
# Scarica Basis Universal alla versione fissata, compila solo i formati che il gioco usa e scrive il .wasm nel gioco.
set -euo pipefail
QUI="$(cd "$(dirname "$0")" && pwd)"
LAVORO="${LAVORO:-/tmp/nonna-ktx2}"
ZIG="${ZIG:-python3 -m ziglang}"
VERSIONE="v1_60"   # Basis Universal 1.60 (licenza Apache 2.0)
mkdir -p "$LAVORO"
if [ ! -d "$LAVORO/basis" ]; then
  git clone -q --depth 1 --branch "$VERSIONE" https://github.com/BinomialLLC/basis_universal.git "$LAVORO/basis"
fi
B="$LAVORO/basis"
# Formati tolti: quelli che nessun browser del gioco usa (PVRTC, ATC, FXT1, RG11) e l'HDR.
DEFS="-DNDEBUG -DBASISD_SUPPORT_PVRTC1=0 -DBASISD_SUPPORT_PVRTC2=0 -DBASISD_SUPPORT_ATC=0 -DBASISD_SUPPORT_FXT1=0
 -DBASISD_SUPPORT_ETC2_EAC_RG11=0 -DBASISD_SUPPORT_UASTC_HDR=0 -DBASISD_SUPPORT_KTX2=1 -DBASISD_SUPPORT_KTX2_ZSTD=1"
OPZ="-target wasm32-wasi -Os -fno-exceptions -fno-rtti -I$B/transcoder"
$ZIG cc  -target wasm32-wasi -Os -DNDEBUG -c "$B/zstd/zstddeclib.c" -o "$LAVORO/zstd.o"
$ZIG c++ $OPZ $DEFS -c "$B/transcoder/basisu_transcoder.cpp" -o "$LAVORO/basis.o"
$ZIG c++ $OPZ $DEFS -c "$QUI/trascodifica.cpp" -o "$LAVORO/nonna.o"
$ZIG c++ -target wasm32-wasi -Os -mexec-model=reactor -fno-exceptions -fno-rtti -s \
  "$LAVORO/nonna.o" "$LAVORO/basis.o" "$LAVORO/zstd.o" -o "$QUI/../../apps/nonna-ninetta/ktx2/trascodifica.wasm" \
  -Wl,-z,stack-size=1048576
ls -la "$QUI/../../apps/nonna-ninetta/ktx2/trascodifica.wasm"
