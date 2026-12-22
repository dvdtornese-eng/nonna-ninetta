# Strumenti

- `converti.mjs` — dai GLB del gioco three.js (meshopt, istanze, KTX2) ai modelli che Godot sa aprire: `modelli/<nome>.glb`, `modelli/<nome>.json`
  (materiali, istanze, dati dei nodi), `modelli/tex/`. Vuole `@gltf-transform/{core,extensions,functions}`, `meshoptimizer`, `sharp` in `GLTF_LIB`
  (predefinita `/home/claude/gltft`).
- `importa_modello.gd` — dopo l'importazione monta materiali e `MultiMesh` leggendo il `.json`.
- `controlla.sh`, `unita.sh`, `prova.sh` — vedi `ARCHITETTURA.md` §1.
- `pubblica.sh` — esporta per il web in `esporta/` (vedi `../web/LEGGIMI.md`); usa `dipendenze.gd`, `pacchi.mjs` + `../pacchi.cfg`,
  `mezza-misura.mjs`, `impacchetta.gd`, `pesi.mjs`.
- `shader.gd` — lo usa `controlla.sh`: disegna ogni shader e materiale una volta (serve `xvfb-run`).
- `prova-web.mjs` — la prova nel browser. `ci-godot.sh` — Godot e modelli per GitHub Actions. `profilo-motore.mjs` — motore ridotto.
- `memoria.gd`, `rami.gd` — passi del regista: immagini in memoria video; chiamate e triangoli per ramo (lento).
