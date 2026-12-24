# La versione web

Tutto ciò che sta fra il gioco e il browser. Il risultato è `godot/esporta/` (non si salva nel repository);
in linea va in `apps/nonna-ninetta/godot/`, dietro lo stesso accesso.

## File

- `index.html` — il guscio (lo riempie `pubblica.sh`: pesi e versioni in `<meta name="ninetta">`). Niente script o stili dentro.
- `scarichi.js` — i file grossi (motore, base, `fuori`, `nonna`, poi `vita` e `casa`) partono insieme, cinque alla volta: il server dà a ogni
  scarico circa 0,7 MB/s. Riprende da sé dopo un'interruzione. L'elenco sta in `<meta name="ninetta-file">` (`strumenti/elenco-file.mjs`).
- `spedisci.php` — spedisce quei file: motore e base in Brotli (`.br` accanto al `.gz`, un quarto in meno) e tutto in memoria per un anno
  (l'indirizzo contiene l'impronta, ricontrollata a ogni invio). Se non risponde con `X-Ninetta: 1`, `scarichi.js` chiede il file per nome come
  prima. Prove: `node strumenti/prova-spedisci.mjs` (anche in `controlla.sh`); `cancello-finto.mjs` lo esegue con PHP vero, se c'è.
- `avvio.js` — WebGL2, motore compresso (Brotli già aperto dal browser, sennò `index-1…3.wasm.gz` + `DecompressionStream`, ripiego `terzi/fflate.js`, MIT), avvisi, contesto perso.
- `battito.js` — tiene vivo il caricamento a scheda nascosta, finché la masseria non è aperta.
- `stile.css` — attesa e avvisi. `ponte.js` — l'altra metà di `nucleo/ponte.gd` (in più: `margini()`, `ricarica()`, `perche()`, `avviso()`).
- `leggi.html`, `leggi.js`, `leggi.css` — il ricettario da leggere, senza 3D (`leggi.html#<slug>`; vale anche `#ricetta/<slug>`).
  Dati da `../ricettario.php?azione=tutte` (copia `ninetta-cache` senza rete), anche dal link pubblico; «Segna come preparata»
  solo con l'accesso. Pagina, stile, script e i due caratteri: 58 KB (senza foto né dati). Senza JavaScript non mostra le ricette.
  Ci portano: il collegamento prima del canvas, la schermata d'attesa, gli avvisi (niente WebGL2, motore che non parte), `<noscript>`.
- Piena o leggera lo decide `NinettaPonte.debole()` in `ponte.js`, per chi scarica e per il gioco. Safari su iPhone e iPad dichiara sempre
  quattro core: da iOS 17 si parte in piena, `nucleo/qualita_auto.gd` abbassa la definizione se va piano, e due chiusure per memoria
  in dieci minuti (segno `ninetta-viva` rimasto) riaprono in leggera per un giorno. Prova: `strumenti/prova-appesa.mjs`.
- Dentro il sito, sul telefono, `ponte.js` chiede al Portale di togliere le sue barre (messaggio «immersa»): il riquadro passa da 390×461 a
  tutto lo schermo e in alto a destra compare la ✕ del sito. Il gioco le lascia il posto (`Ponte.immersa()`, `Misure.sotto_la_croce()`;
  nelle prove native `--immersa=1`).
- Rete 2g/3g o risparmio dati: `scarichi.js` aggiunge `?qualita=leggera&rete=lenta` (una qualità scelta a mano vince);
  alla ricarica li toglie e decide di nuovo.
- Scarico appeso (né byte né errore, visto su un iPhone vero): dopo 6 s di silenzio da tutti i file `scarichi.js` stacca e
  richiede, poi con più pazienza (12, 24 s). Nel diario: «ripreso N volte». Prova: `strumenti/prova-appesa.mjs`.
  «Riduci movimento» lo legge già il gioco (`Preferenze.calmo()`).
- Link pubblico: a masseria pronta un velo «Tocca per giocare a schermo intero» (dove il browser lo permette).
- `PASSAGGIO.md` — come il gioco Godot prenderà il posto di quello di oggi (non attivo).
- `nonna.webmanifest`, `icona-*.png` — schermata Home a tutto schermo (il manifest si chiede con le credenziali: c'è il cancello).

## Come arriva il gioco

`pacchi.cfg` dice che cosa va in quale pacco (`base fuori nonna vita casa nitido voci`; parti `comune`, `piena`, `leggera`).
`strumenti/pacchi.mjs` divide l'esportazione, controlla che ogni file stia in un pacco solo e che nessun pacco usi ciò che arriva dopo,
e scrive `pacchi.json` dentro `index.pck` (che viaggia compresso: `index.pck.gz`). I pacchi oltre 2,5 MB si dividono in pezzi (`fuori-piena-1.pck`…). `nucleo/pacchi.gd` li chiede con
`?v=<impronta>` (di solito `scarichi.js` li ha già presi), controlla il peso e riempie il resto della barra finché arriva `mondo_pronto`.
In qualità piena la masseria si apre con le immagini di fuori a metà misura: quelle intere, Ape, bici e le immagini grandi della nonna
stanno nel pacco `nitido`, scaricato per ultimo, e prendono il loro posto una alla volta (`Pacchi.rinnova`). Il passo `{"nitide":true}` le aspetta.
Se manca la masseria il velo si toglie comunque, con un avviso: le ricette funzionano.

Per chi aggiunge file: metterli nella propria cartella; se `pubblica.sh` dice «usa … che arriva dopo», caricare a richiesta
(`await Pacchi.apri(&"casa")` poi `load()`), non con `preload` o da una scena. Gli script con `class_name` stanno in `base`,
quindi non possono fare `preload` di risorse di altri pacchi. Le voci sciolte vanno in `godot/voci/` (.mp3, .ogg, .wav).

## Immagini

Le `.webp` di `modelli/tex` si importano come «Basis Universal» (`compress/mode=4`, `uastc_level=1`, `rdo_quality_loss=2`): restano compresse
nella scheda video (BPTC, ASTC o ETC2 secondo il dispositivo). Un'immagine nuova in `modelli/tex` nasce «lossy»: va cambiato il suo `.import`.
`strumenti/memoria.gd` (passo `{"memoria":30}`) dice che cosa è in scena, quanto pesa e chi lo usa; `strumenti/rami.gd` (`{"rami":true}`)
divide chiamate di disegno e triangoli per ramo della scena.

Qualità leggera: `pacchi.cfg`, `@mezza fuori vita casa` toglie il primo livello di mipmap (`strumenti/mezza-misura.mjs`: `.ctex` PNG/WebP e Basis,
`.ktx2`, lato da 256 px, senza ricomprimere). La nonna e gli impostori (`@intera`) restano interi.

## Qualità automatica (`nucleo/qualita_auto.gd`)

Nel browser misura i fotogrammi veri (mediana su 4 s, due finestre lente di fila sotto 26 al secondo) e scende di un gradino: scala del solo 3D
0,85, poi 0,70, poi ombre piccole e secche, poi senza ombre. Non risale mai. Dopo 60 s senza tocchi: 30 fotogrammi al secondo. A scheda nascosta
il browser non disegna. `?auto=0` la spegne (lo fa `prova-web.mjs`), `--auto=1` la accende nelle prove native. Prove: `test_qualita_auto`.

## Ripresa

Un pacco che non arriva: `ponte.js` (`perche`) distingue senza rete (si aspetta e si riparte dal file: il cancello non fa richieste a pezzi),
accesso scaduto, gioco aggiornato nel frattempo, link pubblico tolto, errore del server (3 tentativi). Si avvisa con una striscia che non ferma il gioco;
la stessa striscia propone di ricaricare dopo il cambio di qualità.

## Riscaldamento degli shader

Dopo `tutto_pronto` `nucleo/pacchi.gd` disegna in un mondo a parte (finestrella fuori schermo, lampade e ambiente di casa, senza sole) un pezzo per
fotogramma di casa e nonna. Se una parte di `casa/` ha `scalda()`, fa lei. Fotogramma più lungo al primo ingresso (Chromium senza scheda grafica,
macchina carica): 7,2 s prima, 2,2 s dopo. Su un telefono vero è molto meno, ma non è misurato.

## Comandi (da `godot/`)

    strumenti/pubblica.sh                      # esporta, divide, comprime, tabella dei pesi (errore oltre i tetti)
    node strumenti/prova-web.mjs               # nel browser: telefono (leggera), computer (piena), attesa, niente WebGL2, grafica persa
    node strumenti/prova-web.mjs --leggi                    # solo il ricettario da leggere (pochi secondi; gira in ogni prova)
    node strumenti/prova-web.mjs --tastiera --vista telefono
    node strumenti/prova-web.mjs --guasti                  # schermate della pagina e pacchi che non arrivano
    node strumenti/prova-web.mjs --webkit --breve          # col motore di Safari, se Playwright ce l'ha già
    node strumenti/prova-web.mjs --url http://127.0.0.1:8000/p/<token>/godot/ --vista telefono --breve   # link pubblico: solo lettura
                                                            (il token è quello del link creato dalla Regia)
    NINETTA_PASSWORD=… node strumenti/prova-web.mjs --url http://127.0.0.1:8000/apps/nonna-ninetta/godot/ --utente NOME

## Automatico

- `verifica.yml` → lavoro «Versione Godot» (controlli, prove, esportazione, prova breve).
- `pubblica.yml` → compila e carica `godot/` con un passo FTP suo; se la compilazione fallisce il gioco attuale esce lo stesso.
- `godot-motore.yml` (a mano; verde con un avviso se non riesce, e la cache si salva solo se la prova passa) → motore ridotto, con il profilo di `strumenti/profilo-motore.mjs`; si usa solo se il profilo coincide.

## Da verificare

- Telefono vero (iOS Safari e Android): tastiera, tacca, memoria, tempi. Su iOS un campo può non aprire la tastiera
  perché Godot gli dà il fuoco fuori dal gesto del dito: se succede serve un campo HTML sopra il LineEdit.
- Motore ridotto: `gh workflow run godot-motore.yml --ref main`; il modello resta nella cache (scade dopo 7 giorni senza pubblicazioni, e si torna
  da soli a quello ufficiale). Per tornare indietro: `gh cache delete godot-motore-4.8-<impronta>` e si rilancia `pubblica.yml`.
- `godot-motore.yml` non è mai stato lanciato: la compilazione ridotta e il suo peso non sono provati. Controllato in locale solo che YAML,
  opzioni scons, moduli, classi del profilo e versione di Emscripten (6.0.12) coincidano coi sorgenti di Godot 4.8.
- WebKit non è installato: la prova `--webkit` non è mai girata.
