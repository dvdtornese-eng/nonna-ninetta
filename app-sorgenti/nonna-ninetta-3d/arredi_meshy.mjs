// 17c · Gli accessori Meshy degli interni rifatti bene (blocco 1 del rifacimento, 12/12/2026). Quattro ricordi della
// sala li fa invece arredi_cuoci.py (17d).
//
// Perché. Il vecchio interni.glb (Mac, 6/12) prendeva i modelli Meshy di Davide già alleggeriti (8-28 mila triangoli,
// cartella «MODELLI 3D NINETTA LOW POLY») e li tagliava ancora tutti a 3.500 triangoli col «Decimate» di Blender,
// che non rispetta i tagli delle UV: la botte con gli agrumi in cantina e la ciotola sul tavolo erano diventate
// schegge (Davide: «tutte seghettature»). In più le tessiture erano scese a 256 px.
//
// Qui ogni accessorio riparte dal suo file alleggerito del Mac e scende verso il budget della sua classe con
// meshoptimizer, che non apre i tagli delle UV (le tessiture restano al loro posto). Le UV di Meshy però sono
// spezzettate (quasi ogni triangolo ha i suoi vertici): dove i tagli fermano meshoptimizer l'oggetto resta sopra il
// budget, con la tessitura intatta (botte ~23 mila, ciotola ~19 mila, piazza di Vizinada ~25 mila, carbonara ~12 mila).
// Il 12/12 ho provato anche la cottura su UV nuove (arredi_cuoci.py): il fronte della botte e il secchio diventavano
// macchie e schegge, la piazza perdeva il campanile; resta solo per quattro ricordi, dove va bene.
//
//   eroi     (si vedono da vicino: botte, ciotola)        budget 9-14 mila triangoli, colore 1024, normali 512-1024
//   medi     (piatti, panini, prosciutto, vaso, ramo)     budget 3-4,5 mila, colore 512, normali 256-512
//   piccoli  (i ricordi di 22 cm sulla mensola)           budget 2-2,5 mila, colore 512, normali 256
//
// La ruvidità/metallo scende sempre a 256 px. Prima di ridurre, ogni triangolo prende il verso delle sue normali
// (raddrizza): Meshy ne gira alcuni al contrario e col doppio lato restano al buio (le macchie nere nella ciotola).
// Il risultato va in LAV/arredi/<radice>.glb; arredi_rifai.mjs li mette al posto dei vecchi dentro
// sorgenti/interni-arredi.glb (stessa radice, stesso ingombro, stesso nome di materiale).
//
// Uso (librerie come per leggere.mjs, più sharp):
//   GLTFT=<librerie> node arredi_meshy.mjs <cartella MODELLI 3D NINETTA LOW POLY> LAV
import { mkdirSync } from 'node:fs';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const LIB = process.env.GLTFT;
const [LP, LAV] = process.argv.slice(2);
if (!LIB || !LP || !LAV) { console.error('uso: GLTFT=librerie node arredi_meshy.mjs cartella-low-poly LAV'); process.exit(1); }
const carica = p => import(pathToFileURL(join(LIB, 'node_modules', p)).href);
const { NodeIO } = await carica('@gltf-transform/core/dist/index.js');
const { ALL_EXTENSIONS } = await carica('@gltf-transform/extensions/dist/index.js');
const { simplifyPrimitive, weld, prune, dedup, listTextureSlots, fitWithin } = await carica('@gltf-transform/functions/dist/index.js');
const { MeshoptSimplifier } = await carica('meshoptimizer/index.js');
const sharp = createRequire(join(LIB, 'package.json'))('sharp');
await MeshoptSimplifier.ready;

// radice dentro interni-arredi.glb: [file alleggerito del Mac, triangoli, colore, normali]
export const ARREDI = {
  'botte_agrumi':               ['porta-cantina-agrumi.glb', 14000, 1024, 1024],
  'ciotola':                    ['ciotola.glb',               9000, 1024,  512],
  'panino_tonno':               ['panino-tonno.glb',          4000,  512,  512],
  'panino_pesto':               ['panino-pesto-pollo.glb',    4000,  512,  512],
  'prosciutto':                 ['prosciutto.glb',            4000,  512,  512],
  'formaggio':                  ['forma-formaggio.glb',       3000,  512,  256],
  'vaso_fiori':                 ['vaso-fiori-pois.glb',       3500,  512,  256],
  'ramo_ulivo':                 ['ramo-ulivo.glb',            4000,  512,  256],
  'piatto_zuppa-di-pesce':      ['zuppa-di-pesce.glb',        4500,  512,  512],
  'piatto_spaghetti-carbonara': ['spaghetti-carbonara.glb',   4500,  512,  512],
  'piatto_pizza-margherita':    ['pizza-margherita.glb',      4000,  512,  512],
  // la piazza è l'unico ricordo che la cottura rompe (campanile e tetti a pezzi): resta qui, a ~24 mila
  'ricordo_piazza-vizinada':    ['piazza-vizinada.glb',       2500,  512,  256],
};
// gli altri quattro ricordi li fa arredi_cuoci.py (cottura su UV nuove, 2-2,5 mila triangoli)
const RUVIDITA = 256;
// errore massimo della semplificazione, in frazione della misura della maglia (1% di una botte di 2 m = 2 cm): i tagli
// delle UV fermano meshoptimizer prima, quindi l'errore vero resta molto più piccolo
const ERRORE = 0.01;

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const triangoli = prim => (prim.getIndices() ? prim.getIndices().getCount() : prim.getAttribute('POSITION').getCount()) / 3;

// Meshy a volte gira al contrario i triangoli (l'ordine dei vertici dice «dietro», le normali dicono «davanti»): col
// doppio lato three.js li disegna con la normale capovolta, al buio. Nella ciotola erano le macchie nere dentro.
// Qui ogni triangolo prende il verso delle sue normali.
function raddrizza(prim) {
  const idx = prim.getIndices(), P = prim.getAttribute('POSITION'), N = prim.getAttribute('NORMAL');
  if (!idx || !N) return 0;
  const a = [0, 0, 0], b = [0, 0, 0], c = [0, 0, 0], na = [0, 0, 0], nb = [0, 0, 0], nc = [0, 0, 0];
  let n = 0;
  for (let i = 0; i < idx.getCount(); i += 3) {
    const i0 = idx.getScalar(i), i1 = idx.getScalar(i + 1), i2 = idx.getScalar(i + 2);
    P.getElement(i0, a); P.getElement(i1, b); P.getElement(i2, c); N.getElement(i0, na); N.getElement(i1, nb); N.getElement(i2, nc);
    const u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], v = [c[0] - a[0], c[1] - a[1], c[2] - a[2]];
    const g = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]];
    const d = g[0] * (na[0] + nb[0] + nc[0]) + g[1] * (na[1] + nb[1] + nc[1]) + g[2] * (na[2] + nb[2] + nc[2]);
    if (d < 0) { idx.setScalar(i + 1, i2); idx.setScalar(i + 2, i1); n++; }
  }
  return n;
}

async function misura(tex, lato) {
  const size = tex.getSize();
  if (!size || Math.max(...size) <= lato) return;
  const nuova = fitWithin(size, [lato, lato]);
  const norm = listTextureSlots(tex).includes('normalTexture');
  let p = sharp(Buffer.from(tex.getImage())).resize(nuova[0], nuova[1], { kernel: 'lanczos3' });
  const meta = await sharp(Buffer.from(tex.getImage())).metadata();
  if (meta.hasAlpha) { const st = await sharp(Buffer.from(tex.getImage())).stats(); if (st.channels[3].min === 255) p = p.removeAlpha(); }
  const out = await p.webp({ quality: norm ? 92 : 86, alphaQuality: 100, effort: 6 }).toBuffer();
  tex.setImage(new Uint8Array(out)).setMimeType('image/webp');
}

mkdirSync(join(LAV, 'arredi'), { recursive: true });
for (const [radice, [file, tri, colore, normali]] of Object.entries(ARREDI)) {
  const doc = await io.read(join(LP, file));
  await doc.transform(weld(), dedup());
  let prima = 0, dopo = 0;
  let girati = 0;
  for (const mesh of doc.getRoot().listMeshes()) for (const prim of mesh.listPrimitives()) {
    const t = triangoli(prim); prima += t;
    girati += raddrizza(prim);
    if (t > tri) simplifyPrimitive(prim, { simplifier: MeshoptSimplifier, ratio: tri / t, error: ERRORE, lockBorder: false });
    dopo += triangoli(prim);
  }
  for (const tex of doc.getRoot().listTextures()) {
    const slot = listTextureSlots(tex);
    const lato = Math.min(...slot.map(s => s === 'normalTexture' ? normali : s === 'baseColorTexture' || s === 'emissiveTexture' ? colore : RUVIDITA));
    await misura(tex, lato);
  }
  await doc.transform(prune());
  await io.write(join(LAV, 'arredi', radice + '.glb'), doc);
  const tx = doc.getRoot().listTextures().map(t => t.getSize().join('x')).join(' ');
  console.log(`${radice.padEnd(28)} ${String(prima).padStart(6)} -> ${String(dopo).padStart(6)} triangoli  girati ${girati}  tessiture ${tx}`);
}
