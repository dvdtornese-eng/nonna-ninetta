# Strumenti

- `converti.mjs` — dai GLB del gioco three.js (meshopt, istanze, KTX2) ai modelli che Godot sa aprire: `modelli/<nome>.glb`, `modelli/<nome>.json`
  (materiali, istanze, dati dei nodi), `modelli/tex/`. Vuole `@gltf-transform/{core,extensions,functions}`, `meshoptimizer`, `sharp` in `GLTF_LIB`
  (predefinita `/home/claude/gltft`).
- `importa_modello.gd` — dopo l'importazione monta materiali e `MultiMesh` leggendo il `.json`.
- `controlla.sh`, `unita.sh`, `prova.sh` — vedi `ARCHITETTURA.md` §1.
