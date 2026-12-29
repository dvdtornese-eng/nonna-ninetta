# Il passaggio: il gioco Godot al posto di quello three.js

**È attivo dal 23/12/2026** (scelto da Davide: «Subito», senza la prova sul telefono vero). Si fa con `godot/strumenti/passaggio.sh`, si annulla con `godot/strumenti/passaggio.sh --annulla`.

## Prima

- Provato su un telefono vero (iOS e Android): parte, si cucina una ricetta, la tastiera si apre, l'audio va.
- L'ultima pubblicazione ha il lavoro «Compila la versione Godot» verde e `…/nonna-ninetta/godot/` è aggiornato.
  Se quel lavoro fallisce il passaggio porterebbe a una versione vecchia (o a niente).

## Che cosa cambia

| File | Dopo |
|---|---|
| `apps/nonna-ninetta/index.html` | pagina piccola che porta a `godot/` (con due collegamenti se lo script non parte) |
| `apps/nonna-ninetta/vai.js` (nuovo) | `location.replace("godot/" + search + hash)`: segnalibri `#ricetta/<slug>`, `#quaderno`… e `?qualita=` arrivano al gioco |
| `apps/nonna-ninetta/prima.html` (nuovo) | il vecchio `index.html`: dal 29/12/2026 non è più per chi gioca, `chiusa.js` porta al gioco nuovo (si apre solo con `?prova=1`, per le sue prove) |

I collegamenti «Gioco di prima» non ci sono più: chi non ha WebGL2 va alla versione da leggere (`leggi.html`).

Il gioco Godot **resta nella cartella `godot/`**: così `Rete.gioco()` (un livello sopra la pagina), `leggi.html`
(`../ricettario.php`), i percorsi da `/p/<token>/`, il manifest e il passo FTP di `pubblica.yml` non cambiano.

## Che cosa resta com'è

`ricettario.php`, `chiedi.php`, `lib/`, `musica/`, `foto-piatti/`, `redazione.*` (il suo «Torna al gioco» porta a `./`,
quindi a quello nuovo), `font/`, i file `LICENZA-*`. La memoria del dispositivo (`ninetta-*`, `nn-*`) è la stessa.

In **tornil** non serve toccare niente: `apps/apps.json` tiene la stessa voce, con la CSP `'wasm-unsafe-eval'` che serve
anche a Godot. Da rivedere a mano solo il nodo della mappa (dispositivi e comandi del gioco nuovo).

## Passi

1. `godot/strumenti/passaggio.sh`
2. `git diff --stat` (tre file in `apps/nonna-ninetta/`, due in `godot/`), commit, pull request, unione.
3. Dopo la pubblicazione: aprire il gioco dal Portale, un segnalibro `#ricetta/frisa`, il link pubblico.

## Tornare indietro

`godot/strumenti/passaggio.sh --annulla`, commit e push: la pubblicazione FTP rimette `index.html` e toglie `prima.html`, `vai.js` e `chiusa.js`.

## Più avanti (non ora)

Quando nessuno usa più `prima.html`: togliere `prima.html`, `gioco.js`, `mondo.js`, `effetti.js`, `audio.js`, `nonna.js`,
`dialoghi.js`, `three.min.js`, `gltf-loader.js`, `meshopt-decoder.js`, `ktx2/`, `assets/`, `stile.css`
(**ma** `redazione.html` usa `stile.css` e `font/`: restano). Prima controllare che `godot/strumenti/converti.mjs`
non debba più leggere i GLB di `assets/`, e che la modalità «Gioco di prima» di `avvio.js` non sia più nominata.
