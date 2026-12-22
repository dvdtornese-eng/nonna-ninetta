# Il gioco three.js (la pagina iniziale di oggi): avvio, correzione, verifica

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
- Se non si apre da chi gioca: le pagine annotano dove arrivano (`diario.js`, `diario.php`) e si legge con il flusso
  «Leggi il diario» (`diario.yml`). Solo dati tecnici: il repository è pubblico e il registro pure.
- I modelli si rifanno con gli script di `app-sorgenti/nonna-ninetta-3d/` (vedi il suo `LEGGIMI.md`), non a mano.

## Regole di verifica (VERIFY)

- Ogni pull request: `Verifica` (sintassi JS e PHP, JSON, niente file sopra 50 MB).
- Prima di unire una modifica al mondo o agli effetti: `prova-nonna-mondo.mjs` con le misure piena e leggera
  (triangoli, chiamate di disegno, peso) e le foto sul telefono 375 × 812.
- Dopo la pubblicazione il flusso controlla da solo che `versione.txt` sul server sia il commit pubblicato e che
  il gioco senza accesso risponda 302.
