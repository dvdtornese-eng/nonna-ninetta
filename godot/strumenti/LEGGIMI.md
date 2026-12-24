# Strumenti

- `converti.mjs` — dai GLB del gioco three.js (meshopt, istanze, KTX2) ai modelli che Godot sa aprire: `modelli/<nome>.glb`, `modelli/<nome>.json`
  (materiali, istanze, dati dei nodi), `modelli/tex/`. Vuole `@gltf-transform/{core,extensions,functions}`, `meshoptimizer`, `sharp` in `GLTF_LIB`
  (predefinita `/home/claude/gltft`).
- `importa_modello.gd` — dopo l'importazione monta materiali e `MultiMesh` leggendo il `.json`.
- `controlla.sh`, `unita.sh`, `prova.sh` — vedi `ARCHITETTURA.md` §1.
- `pubblica.sh` — esporta per il web in `esporta/` (vedi `../web/LEGGIMI.md`); usa `dipendenze.gd`, `pacchi.mjs` + `../pacchi.cfg`,
  `mezza-misura.mjs`, `impacchetta.gd`, `pesi.mjs`.
- `shader.gd` — lo usa `controlla.sh`: disegna ogni shader e materiale una volta (serve `xvfb-run`).
- `giocatore.sh` — il giocatore finto (`prove/prova_giocatore_*`): gioca da sé e fallisce su errori, vicoli ciechi, tasti morti (uscite 0, 1, 2).
- `collaudo.sh` — i controlli dei difetti ancora aperti (`prove/unita/aperti/`), rossi apposta: non girano con `unita.sh`.
- `prova-web.mjs` — la prova nel browser. `prova-appesa.mjs` — scarichi che si fermano senza errore (iPhone). `ci-godot.sh` — Godot e modelli per GitHub Actions. `profilo-motore.mjs` — motore ridotto.
- `memoria.gd`, `rami.gd` — passi del regista: immagini in memoria video; chiamate e triangoli per ramo (lento).
