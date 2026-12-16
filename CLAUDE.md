# Nonna Ninetta — per chi lavora al codice

Gioco 3D di cucina salentina. Vive in `apps/nonna-ninetta/` ed è un'app del sito tornil.it (repository privato
`dvdtornese-eng/tornil`): sul server sta in `_privato/apps/nonna-ninetta/` e si apre solo dopo l'accesso.
Questo repository è **pubblico** (dal 16/12/2026, per avere i minuti di GitHub Actions gratis): qui non entrano mai
password, chiavi, dati personali o file del resto di tornil.

## Che cosa resta in tornil

- La voce del gioco in `apps/apps.json` (CSP con `'wasm-unsafe-eval'`, dispositivi, nodo della mappa) e le icone
  `src/gestione/icone-app/nonna-ninetta-*.webp`.
- Il PHP del sito che il gioco usa: `TORNIL_PRIVATO/assistente.php` (IA per `chiedi.php`) e `TORNIL_PRIVATO/db.php`
  (ricettario). Se cambia un'interfaccia di questi file, la modifica va fatta anche in tornil.
- tornil **non** pubblica più questa cartella (è esclusa dal suo caricamento FTP): la pubblica solo questo repository.

## Regole di avvio (RUN)

- Pubblicare: push su `main` → `Verifica` → `Pubblica su Aruba` (FTP verso `FTP_CARTELLA` + `_privato/apps/nonna-ninetta/`).
  Secrets: `FTP_SERVER`, `FTP_USERNAME`, `FTP_PASSWORD`; facoltativi `FTP_CARTELLA` (predefinita `/www.tornil.it/`)
  e la variabile `FTP_PROTOCOLLO` (`ftps` di partenza). Si rilancia a mano da Actions → Pubblica su Aruba → Run workflow.
- Anteprima completa (serve il PHP del sito): in una copia di tornil sostituire `apps/nonna-ninetta/` con questa
  cartella, poi `bash strumenti/anteprima-locale.sh --veloce --non-aprire` in tornil.
- Prove: `strumenti/prova-nonna.py` (ricettario), `strumenti/prova-nonna-mondo.mjs` (mondo, pesi, triangoli),
  `strumenti/prova-nonna-effetti.mjs` (effetti); istruzioni in testa a ogni file. Girano sull'anteprima di tornil.

## Regole di correzione (FIX)

- Si riproduce il difetto sull'anteprima, si corregge la causa, si rilancia la prova che lo copre.
- Quando cambia un file JS o CSS caricato da `index.html`, si alza il suo `?v=` in `index.html` (sennò i telefoni
  tengono la copia vecchia).
- I modelli si rifanno con gli script di `app-sorgenti/nonna-ninetta-3d/` (vedi il suo `LEGGIMI.md`), non a mano.

## Regole di verifica (VERIFY)

- Ogni pull request: `Verifica` (sintassi JS e PHP, JSON, niente file sopra 50 MB).
- Prima di unire una modifica al mondo o agli effetti: `prova-nonna-mondo.mjs` con le misure piena e leggera
  (triangoli, chiamate di disegno, peso) e le foto sul telefono 375 × 812.
- Dopo la pubblicazione il flusso controlla da solo che `versione.txt` sul server sia il commit pubblicato e che
  il gioco senza accesso risponda 302.

## Regole che non si discutono (le stesse di tornil)

- Niente CDN: font, librerie e risorse in locale. CSP `script-src 'self'`: niente script o stili scritti nell'HTML.
- Telefono per primo, poi tablet, poi computer.
- Nessun dato inventato: ciò che non si sa si segna `[DA VERIFICARE]`. Le ricette hanno sempre le loro fonti.
- Codice commentato in italiano; testi del gioco in italiano semplice.
- Nessuna spesa: solo strumenti gratuiti o open source.
