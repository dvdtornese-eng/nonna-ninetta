/* Le tessiture grandi dei modelli (interni-colore, case-colore) escono da converti.mjs a 4096 pixel: in memoria video
   pesano 21 MB l'una, da sole quasi metà del tetto (ARCHITETTURA §4). Si toglie il primo livello di mipmap, senza
   ricomprimere nulla, e si aggiornano i nomi nei .json dei modelli. Si rilancia dopo ogni conversione, da godot/:
   node casa/strumenti/riduci_atlanti.mjs */
import fs from 'node:fs';
import crypto from 'node:crypto';
import { mezza } from '../../strumenti/mezza-misura.mjs';

const MASSIMO = 2048; // lato più grande ammesso, pixel
// il guscio della casa a 1024 (pavimenti e muri li disegna lo shader, dall'immagine prende l'ombra), le maioliche a 512
const massimo = nome => nome.startsWith('interni-colore') ? 1024 : nome.startsWith('piatti') ? 512 : MASSIMO;

// chi nomina le tessiture: le schede dei modelli e i materiali fatti a mano
const nominanti = fs.readdirSync('modelli').filter(f => f.endsWith('.json')).map(f => `modelli/${f}`)
  .concat(fs.readdirSync('materiali', { recursive: true }).filter(f => f.endsWith('.tres')).map(f => `materiali/${f}`));
const lato = d => Math.max(d.readUInt32LE(20), d.readUInt32LE(24)); // larghezza e altezza nell'intestazione KTX2
for (const vecchio of fs.readdirSync('modelli/tex').filter(f => f.endsWith('.ktx2'))) {
  let dati = fs.readFileSync(`modelli/tex/${vecchio}`);
  if (lato(dati) <= massimo(vecchio)) continue;
  while (lato(dati) > massimo(vecchio)) {
    dati = mezza(vecchio, dati);
    if (!dati) throw new Error(`${vecchio}: non si può ridurre (formato senza mipmap?)`);
  }
  const impronta = crypto.createHash('sha1').update(dati).digest('hex').slice(0, 8);
  const nuovo = `${vecchio.replace(/(-[0-9a-f]{8})?\.ktx2$/, '')}-${impronta}.ktx2`;
  fs.writeFileSync(`modelli/tex/${nuovo}`, dati);
  fs.rmSync(`modelli/tex/${vecchio}`);
  fs.rmSync(`modelli/tex/${vecchio}.uid`, { force: true });
  for (const f of nominanti) {
    const testo = fs.readFileSync(f, 'utf8');
    if (testo.includes(vecchio)) fs.writeFileSync(f, testo.replaceAll(vecchio, nuovo));
  }
  console.log(`${vecchio} → ${nuovo} (${lato(dati)} px, ${(dati.length / 1e3) | 0} KB)`);
}
