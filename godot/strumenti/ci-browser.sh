#!/usr/bin/env bash
# Il browser per le prove su GitHub. Uso: strumenti/ci-browser.sh CARTELLA   (poi PLAYWRIGHT=CARTELLA/node_modules/playwright)
# Le macchine di GitHub hanno già le librerie di sistema: si installano (apt, anche 5 minuti) solo se il browser non parte.
set -euo pipefail
npm install --prefix "$1" --no-save --no-audit --no-fund playwright@1.63.0
PW="$1/node_modules/.bin/playwright"
"$PW" install chromium
parte() { PLAYWRIGHT="$1/node_modules/playwright" node -e 'require(process.env.PLAYWRIGHT).chromium.launch().then(b => b.close())'; }
parte "$1" || { echo "il browser non parte: installo le librerie di sistema"; "$PW" install-deps chromium; parte "$1"; }
