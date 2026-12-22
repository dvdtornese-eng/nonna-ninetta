# La versione web

Tutto ciò che sta fra il gioco e il browser. Il risultato è `godot/esporta/` (non si salva nel repository);
in linea va in `apps/nonna-ninetta/godot/`, dietro lo stesso accesso.

## File

- `index.html` — il guscio (lo riempie `pubblica.sh`: pesi e versioni in `<meta name="ninetta">`). Niente script o stili dentro.
- `avvio.js` — WebGL2, motore compresso (`index.wasm.gz` + `DecompressionStream`, ripiego `terzi/fflate.js`, MIT), barra, avvisi, contesto perso.
- `stile.css` — attesa e avvisi. `ponte.js` — l'altra metà di `nucleo/ponte.gd` (in più: `margini()`, `ricarica()`).

## Come arriva il gioco

`pacchi.cfg` dice che cosa va in quale pacco (`base fuori nonna vita casa voci`; parti `comune`, `piena`, `leggera`).
`strumenti/pacchi.mjs` divide l'esportazione, controlla che ogni file stia in un pacco solo e che nessun pacco usi ciò che arriva dopo,
e scrive `pacchi.json` dentro `index.pck`. `nucleo/pacchi.gd` scarica con `?v=<impronta>`, controlla il peso e riempie la barra
dal 55% al 100% finché arriva `mondo_pronto`. Se manca la masseria il velo si toglie comunque: le ricette funzionano.

Per chi aggiunge file: metterli nella propria cartella; se `pubblica.sh` dice «usa … che arriva dopo», caricare a richiesta
(`await Pacchi.apri(&"casa")` poi `load()`), non con `preload` o da una scena. Gli script con `class_name` stanno in `base`,
quindi non possono fare `preload` di risorse di altri pacchi. Le voci sciolte vanno in `godot/voci/` (.mp3, .ogg, .wav).

## Comandi (da `godot/`)

    strumenti/pubblica.sh                      # esporta, divide, comprime, tabella dei pesi (errore oltre i tetti)
    node strumenti/prova-web.mjs               # nel browser: telefono (leggera), computer (piena), attesa, niente WebGL2, grafica persa
    node strumenti/prova-web.mjs --tastiera --vista telefono
    NINETTA_PASSWORD=… node strumenti/prova-web.mjs --url http://127.0.0.1:8000/apps/nonna-ninetta/godot/ --utente NOME

## Automatico

- `verifica.yml` → lavoro «Versione Godot» (controlli, prove, esportazione, prova breve).
- `pubblica.yml` → compila e carica `godot/` con un passo FTP suo; se la compilazione fallisce il gioco attuale esce lo stesso.
- `godot-motore.yml` (a mano) → motore ridotto, con il profilo di `strumenti/profilo-motore.mjs`; si usa solo se il profilo coincide.

## Da verificare

- Telefono vero (iOS Safari e Android): tastiera, tacca, memoria, tempi. Su iOS un campo può non aprire la tastiera
  perché Godot gli dà il fuoco fuori dal gesto del dito: se succede serve un campo HTML sopra il LineEdit.
- `godot-motore.yml` non è mai stato lanciato: la compilazione ridotta e il suo peso non sono provati.
