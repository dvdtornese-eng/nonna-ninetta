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

## La versione Godot (`godot/`)

È il gioco nuovo (D-111); i sorgenti sono in `godot/`. La pagina iniziale è ancora il gioco three.js (D-116); il cambio si fa e si annulla
con `godot/strumenti/passaggio.sh [--annulla]`. Si legge prima `godot/ARCHITETTURA.md`: comandi, contratti fra le parti, standard, tetti, reparti e cartelle.
- **RUN**: `cd godot && strumenti/prova.sh 390x844 '[…]'` (nativo, con foto), `strumenti/pubblica.sh` (web, in `godot/esporta/`).
  Serve Godot 4.8 (`strumenti/ci-godot.sh CARTELLA` lo scarica con i modelli di esportazione). Si pubblica da solo con un push su `main`.
- **Reparti**: un thread per area, un solo integratore scrive su `main`. Proprietà in `godot/PROPRIETA.json`, difetti in `godot/DIFETTI.md`,
  metodo nella skill `.claude/skills/ninetta-reparto`, guide Godot in `.claude/skills/godot-riferimenti`.
- **FIX**: prima si riproduce con `prova.sh` o una prova GUT. Dopo un cambio in `materiali/` o `modelli/` si cancella
  `.godot/imported/<modello>.glb-*` e si reimporta, sennò restano i materiali vecchi.
- **VERIFY**: `strumenti/controlla.sh`, `strumenti/unita.sh`, `node strumenti/prova-web.mjs`, foto guardate su telefono e computer.

## Il gioco three.js (ancora la pagina iniziale)

Prima di toccarlo si legge `docs/nonna-ninetta/THREEJS.md` (pubblicazione, anteprima, prove). Se cambia un file JS o CSS
caricato da `index.html`, si alza il suo `?v=`. Per il lavoro su Godot quel file non serve.

## Regole che non si discutono (le stesse di tornil)

- Niente CDN: font, librerie e risorse in locale. CSP `script-src 'self'`: niente script o stili scritti nell'HTML.
- Telefono per primo, poi tablet, poi computer.
- Nessun dato inventato: ciò che non si sa si segna `[DA VERIFICARE]`. Le ricette hanno sempre le loro fonti.
- Codice commentato in italiano; testi del gioco in italiano semplice.
- Nessuna spesa: solo strumenti gratuiti o open source.
