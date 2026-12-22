// Il motore di Godot sul web legge la rete un pezzo per fotogramma, e il browser gli dà pezzi di pochi KB: con i
// fotogrammi lenti lo scaricamento dei pacchi rallentava con loro, e con la finestra coperta (nessun fotogramma) si
// fermava. Qui si corregge index.js dopo l'esportazione: la lettura continua da sé alla velocità della rete, e i pezzi
// accumulati si consegnano tutti e in ordine (il codice di partenza ne aspettava uno solo: con due perdeva dati).
// Se il motore cambia e il testo da sostituire non c'è più, la pubblicazione si ferma.
// Uso: node strumenti/scarico-continuo.mjs index.js
import fs from "node:fs";
import { fileURLToPath } from "node:url";

export const CAMBI = [
  ["obj.reading=false;obj.done=result.done},",
   "obj.reading=false;obj.done=result.done;if(!obj.done){GodotFetch.read(id)}},"],
  ["GodotRuntime.heapCopy(HEAP8,chunk,p_buf);to_read-=chunk.length;chunks.pop()}",
   "GodotRuntime.heapCopy(HEAP8,chunk,p_buf);p_buf+=chunk.length;to_read-=chunk.length;chunks.shift()}"],
];

/* lanciato da riga di comando corregge il file; importato (prova-lenta.mjs) dà solo l'elenco dei cambi */
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const file = process.argv[2];
  let testo = fs.readFileSync(file, "utf8");
  for (const [prima, dopo] of CAMBI) {
    const volte = testo.split(prima).length - 1;
    if (volte !== 1) {
      console.error(`✗ scarico continuo: in ${file} il pezzo «${prima.slice(0, 50)}…» compare ${volte} volte invece di una`);
      process.exit(1);
    }
    testo = testo.replace(prima, () => dopo);
  }
  fs.writeFileSync(file, testo);
  console.log("  scarico continuo: index.js corretto");
}
