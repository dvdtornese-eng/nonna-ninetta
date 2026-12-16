// 19 · Tessiture leggere per la qualità «leggera» del gioco (nato il 12/12/2026 per la cartapesta, D-73; la cartapesta
// è spenta da D-74 e il suo file tolto con D-85, ma questo passo resta per la leggera).
//
// Un'immagine da 2048 px pesa sul telefono 22 MB di memoria della scheda video, e in leggera se ne vede comunque la
// metà. Qui, nei file che il gioco carica in leggera, ogni tessitura troppo grande si rimpicciolisce:
//
//   colore ed emissione   al massimo 1024 px
//   normali               al massimo 512 px
//   ruvidità/metallo, AO  al massimo 256 px
//
// e nei file che servono solo alla qualità leggera (case, interni, muretti) la tessitura di ruvidità e metallo si
// toglie del tutto: lo stile rende ogni materiale opaco (ruvidità 1, metallo 0), quindi non si vede, ma il gioco la
// carica e la legge a ogni pixel. Al suo posto restano i due fattori, presi dalla media dell'immagine (così anche
// senza lo stile, con ?stile=0, un legno non diventa metallo). Negli interni leggeri si tolgono anche le normali dei
// mobili (256 px l'una, una quarantina): con la luce morbida dello stile il loro rilievo non si legge. Nei muretti
// le normali restano: nell'alfa portano l'altezza delle pietre, che il gioco usa per la terra in cima (D-63).
//
// Le tessiture già nei limiti non si toccano: rilanciare lo script non le ricomprime. Va rilanciato dopo i passi che
// riscrivono questi file: 9 (case), 10 (piante), 12 (pozzo), 16 (nonna: fai.py tiene le tessiture che trova, quindi
// basta una volta), 17 (interni), 18 (muretti leggeri), e dopo gli scambi dei modelli Meshy di Davide (ape, bici).
// Poi nulla da quantizzare: le maglie non cambiano.
//
// Uso (Node 18+; le librerie come per leggere.mjs, più sharp per le immagini):
//   mkdir /tmp/gltft && cd /tmp/gltft && npm init -y && npm i @gltf-transform/core@4.5.1 \
//     @gltf-transform/extensions@4.5.1 @gltf-transform/functions@4.5.1 meshoptimizer@1.3.0 sharp@0.35.6
//   GLTFT=/tmp/gltft node tessiture_leggere.mjs M      (M = apps/nonna-ninetta/assets/models)
import { statSync } from 'node:fs';
import { join } from 'node:path';
import { createRequire } from 'node:module';

const LIB = process.env.GLTFT;
const M = process.argv[2];
if (!LIB || !M) { console.error('uso: GLTFT=cartella-con-le-librerie node tessiture_leggere.mjs cartella-dei-modelli'); process.exit(1); }
const richiedi = createRequire(join(LIB, 'package.json'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS } = richiedi('@gltf-transform/extensions');
const { listTextureSlots, fitWithin } = richiedi('@gltf-transform/functions');
const sharp = richiedi('sharp');

// i file che il gioco carica con lo stile: quelli condivisi con la qualità piena (?stile=0) e quelli solo leggeri
const CONDIVISI = ['nonna-ninetta.glb', 'pozzo.glb', 'vegetazione.glb', 'ape-camper-arancione.glb', 'bici-vintage.glb'];
const SOLO_LEGGERA = ['masseria-edifici-leggera.glb', 'interni-leggera.glb', 'muri-leggera.glb'];
const SENZA_NORMALI = ['interni-leggera.glb'];
const LIMITE = { baseColorTexture: 1024, emissiveTexture: 1024, normalTexture: 512, metallicRoughnessTexture: 256, occlusionTexture: 256 };
// negli interni leggeri anche il colore degli accessori a 512 (la botte e la ciotola rifatte il 12/12 l'hanno a 1024):
// resta a 1024 solo il colore cotto della casa, che copre muri, volte e pavimenti di tre stanze
const LIMITE_FILE = { 'interni-leggera.glb': { baseColorTexture: 512 } };
const TIENI = new Set(['interni-colore']);
// qualità di WebP: il colore regge bene 85; le normali vogliono meno perdita (le scalette si vedono nella luce)
const QUALITA = { normalTexture: 92 };

// i file possono essere già compressi con meshoptimizer (comprimi.mjs, passo 20): con decodificatore e codificatore il
// file si apre e si riscrive compresso come prima (la compressione non perde niente). Senza, la lettura si fermava.
const { MeshoptEncoder, MeshoptDecoder } = richiedi('meshoptimizer');
await MeshoptDecoder.ready;
await MeshoptEncoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS)
  .registerDependencies({ 'meshopt.encoder': MeshoptEncoder, 'meshopt.decoder': MeshoptDecoder });
const kb = n => Math.round(n / 1024) + ' KB';
const mem = ([w, h]) => w * h * 4 * 4 / 3;   // RGBA con le mipmap, in byte

async function rimpicciolisci(doc, file) {
  let prima = 0, dopo = 0, n = 0;
  for (const tex of doc.getRoot().listTextures()) {
    const slot = listTextureSlots(tex);
    const lim = TIENI.has(tex.getName()) ? LIMITE : { ...LIMITE, ...LIMITE_FILE[file] };
    const lato = Math.min(...slot.map(s => lim[s] ?? 1024));
    const size = tex.getSize();
    if (!size) continue;
    prima += mem(size);
    if (Math.max(...size) <= lato) { dopo += mem(size); continue; }
    const nuova = fitWithin(size, [lato, lato]);
    const img = sharp(Buffer.from(tex.getImage()));
    const meta = await img.metadata();
    // un canale alfa tutto pieno non serve: si toglie (pesa e WebP lo comprime male)
    let alfa = meta.hasAlpha;
    if (alfa) { const st = await sharp(Buffer.from(tex.getImage())).stats(); alfa = st.channels[3].min < 255; }
    let p = sharp(Buffer.from(tex.getImage())).resize(nuova[0], nuova[1], { kernel: 'lanczos3' });
    if (!alfa) p = p.removeAlpha();
    const q = Math.max(...slot.map(s => QUALITA[s] ?? 85));
    const out = await p.webp({ quality: q, alphaQuality: 100, effort: 6 }).toBuffer();
    console.log(`  ${(tex.getName() || '?').padEnd(28)} ${slot.join(',').padEnd(26)} ${size.join('x')} -> ${nuova.join('x')}  ${kb(tex.getImage().byteLength)} -> ${kb(out.length)}`);
    tex.setImage(new Uint8Array(out)).setMimeType('image/webp');
    dopo += mem(nuova); n++;
  }
  return { prima, dopo, n };
}

// solo leggera: via la ruvidità/metallo, restano i fattori medi; dove chiesto via anche le normali
async function togliRuvidita(doc, normali) {
  const medie = new Map();
  let tolte = 0;
  for (const mat of doc.getRoot().listMaterials()) {
    const tex = mat.getMetallicRoughnessTexture();
    if (!tex) continue;
    if (!medie.has(tex)) {
      const st = await sharp(Buffer.from(tex.getImage())).stats();
      medie.set(tex, { g: st.channels[1].mean / 255, b: st.channels[2].mean / 255 });
    }
    const { g, b } = medie.get(tex);
    mat.setRoughnessFactor(+(mat.getRoughnessFactor() * g).toFixed(3));
    mat.setMetallicFactor(+(mat.getMetallicFactor() * b).toFixed(3));
    mat.setMetallicRoughnessTexture(null);
  }
  if (normali) for (const mat of doc.getRoot().listMaterials()) mat.setNormalTexture(null);
  // le immagini rimaste senza materiale si buttano (solo le tessiture: nodi vuoti e luci servono al gioco)
  for (const tex of doc.getRoot().listTextures()) {
    if (tex.listParents().every(p => p.propertyType === 'Root')) { tex.dispose(); tolte++; }
  }
  return tolte;
}

let totPrima = 0, totDopo = 0;
for (const file of [...CONDIVISI, ...SOLO_LEGGERA]) {
  const path = join(M, file);
  const peso0 = statSync(path).size;
  const doc = await io.read(path);
  console.log(file);
  // sharp non legge le KTX2 del passo 21: un file già passato di lì va prima riportato a WebP (ktx2.mjs --indietro)
  if (doc.getRoot().listTextures().some(t => t.getMimeType() === 'image/ktx2')) {
    console.log('  ha già immagini KTX2 (passo 21): saltato. Prima «node ktx2.mjs M ' + file.replace(/\.glb$/, '') + ' --indietro»');
    continue;
  }
  const tolte = SOLO_LEGGERA.includes(file) ? await togliRuvidita(doc, SENZA_NORMALI.includes(file)) : 0;
  const { prima, dopo, n } = await rimpicciolisci(doc, file);
  if (!n && !tolte) { console.log('  niente da fare'); totPrima += prima; totDopo += dopo; continue; }
  await io.write(path, doc);
  const peso1 = statSync(path).size;
  // la memoria «prima» non conta le tessiture di ruvidità tolte: il risparmio vero è un po' più grande
  console.log(`  ${tolte ? tolte + ' tessiture tolte, ' : ''}file ${kb(peso0)} -> ${kb(peso1)}, memoria delle tessiture ${(prima / 1048576).toFixed(1)} -> ${(dopo / 1048576).toFixed(1)} MB`);
  totPrima += prima; totDopo += dopo;
}
console.log(`memoria delle tessiture rimaste, in tutto: ${(totPrima / 1048576).toFixed(1)} -> ${(totDopo / 1048576).toFixed(1)} MB`);
