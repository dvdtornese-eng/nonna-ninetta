#!/usr/bin/env bash
# Stampa il cookie di accesso dell'anteprima locale (solo 127.0.0.1). Non si scrive da nessuna parte.
# Uso: NN_UTENTE=… NN_PASSWORD=… dati/cookie_prova.sh
set -euo pipefail
BASE="${NN_BASE:-http://127.0.0.1:8000}"
case "$BASE" in http://127.0.0.1*|http://localhost*) ;; *) echo "solo in locale" >&2; exit 1;; esac
python3 -I - "$BASE" <<'PY'
import http.cookiejar, json, os, sys, urllib.request
base = sys.argv[1]
jar = http.cookiejar.CookieJar()
op = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(jar))
csrf = json.load(op.open(base + '/api/sessione.php'))['csrf']
corpo = json.dumps({'utente': os.environ['NN_UTENTE'], 'password': os.environ['NN_PASSWORD'], 'csrf': csrf}).encode()
op.open(urllib.request.Request(base + '/api/accesso.php', corpo, {'Content-Type': 'application/json', 'Origin': base}))
print('; '.join(c.name + '=' + c.value for c in jar))
PY
