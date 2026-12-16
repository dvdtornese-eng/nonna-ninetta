// 17e · Gli accessori rifatti (17c arredi_meshy.mjs, 17d arredi_cuoci.py) al posto dei vecchi, dentro
// sorgenti/interni-arredi.glb (blocco 1 del rifacimento, 12/12/2026).
//
// Per ogni LAV/arredi/<radice>.glb: sotto il nodo <radice> del file tolgo la maglia vecchia (quella tagliata a 3.500
// triangoli) e metto la nuova, con lo stesso ingombro (centro in pianta e base alla stessa quota, misura uniforme
// dalla mediana dei tre rapporti fra i lati) e lo stesso nome di materiale: mondo.js cerca la botte con gli agrumi e la ciotola per
// materiale («Baked.001» e «Baked»). La maglia nuova porta negli extras {rifatto: "12/12"}: interni.py non la
// dimezza più nella versione leggera (il Decimate di Blender apre i tagli delle UV, cioè le schegge di prima).
//
// Il resto del file (mobili Poly Haven, postazioni ST_*, camere CAM_*, luci L_*, tocchi TOCCO_*) non si tocca:
// lavoro sul GLB con gltf-transform e non con un'esportazione di Blender, che ricomprimerebbe tutte le immagini.
//
// Uso (librerie come per leggere.mjs): GLTFT=<librerie> node arredi_rifai.mjs LAV
import { readdirSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const LIB = process.env.GLTFT;
const [LAV] = process.argv.slice(2);
if (!LIB || !LAV) { console.error('uso: GLTFT=librerie node arredi_rifai.mjs LAV'); process.exit(1); }
const carica = p => import(pathToFileURL(join(LIB, 'node_modules', p)).href);
const { NodeIO } = await carica('@gltf-transform/core/dist/index.js');
const { ALL_EXTENSIONS } = await carica('@gltf-transform/extensions/dist/index.js');
const { mergeDocuments, prune, unpartition } = await carica('@gltf-transform/functions/dist/index.js');

const QUI = dirname(fileURLToPath(import.meta.url));
const FILE = join(QUI, 'sorgenti', 'interni-arredi.glb');
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);

// ---- un po' di matrici 4x4 (colonne, come glTF)
const per = (a, b) => { const o = new Array(16).fill(0);
  for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) for (let k = 0; k < 4; k++) o[c * 4 + r] += a[k * 4 + r] * b[c * 4 + k];
  return o; };
const punto = (m, p) => [0, 1, 2].map(r => m[r] * p[0] + m[4 + r] * p[1] + m[8 + r] * p[2] + m[12 + r]);
function inversa(m) {   // solo rotazione/misura/spostamento (affine)
  const [a, b, c, d, e, f, g, h, i] = [m[0], m[4], m[8], m[1], m[5], m[9], m[2], m[6], m[10]];
  const det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g);
  const r = [(e * i - f * h) / det, (c * h - b * i) / det, (b * f - c * e) / det,
             (f * g - d * i) / det, (a * i - c * g) / det, (c * d - a * f) / det,
             (d * h - e * g) / det, (b * g - a * h) / det, (a * e - b * d) / det];
  const t = [m[12], m[13], m[14]];
  const o = [r[0], r[3], r[6], 0, r[1], r[4], r[7], 0, r[2], r[5], r[8], 0, 0, 0, 0, 1];
  const ti = punto(o, t); o[12] = -ti[0]; o[13] = -ti[1]; o[14] = -ti[2];
  return o;
}
// scatola delle maglie sotto `nodo` (lui escluso), nello spazio di `rif` (matrice dal mondo a quello spazio)
function scatola(nodi, rif) {
  const mn = [Infinity, Infinity, Infinity], mx = [-Infinity, -Infinity, -Infinity];
  for (const n of nodi) {
    const m = n.getMesh(); if (!m) continue;
    const M = per(rif, n.getWorldMatrix());
    for (const p of m.listPrimitives()) {
      const A = p.getAttribute('POSITION'), a = A.getMin([]), b = A.getMax([]);
      for (const x of [a[0], b[0]]) for (const y of [a[1], b[1]]) for (const z of [a[2], b[2]]) {
        const q = punto(M, [x, y, z]);
        for (let k = 0; k < 3; k++) { mn[k] = Math.min(mn[k], q[k]); mx[k] = Math.max(mx[k], q[k]); }
      }
    }
  }
  return { mn, mx, lato: [0, 1, 2].map(k => mx[k] - mn[k]) };
}
const discendenti = n => { const o = []; n.traverse(x => { if (x !== n) o.push(x); }); return o; };

const doc = await io.read(FILE);
const root = doc.getRoot(), scena = root.listScenes()[0];
const nuovi = readdirSync(join(LAV, 'arredi')).filter(f => f.endsWith('.glb')).sort();
for (const f of nuovi) {
  const radice = f.replace(/\.glb$/, '');
  const nodo = root.listNodes().find(n => n.getName() === radice && n.getParentNode() === null);
  if (!nodo) { console.log(`${radice}: nessun nodo con questo nome, salto`); continue; }
  const daRadice = inversa(nodo.getWorldMatrix());
  const vecchi = discendenti(nodo);
  const prim0 = vecchi.find(n => n.getMesh())?.getMesh().listPrimitives()[0];
  const nomeMat = prim0?.getMaterial()?.getName();
  const sv = scatola(vecchi, daRadice);
  let triPrima = 0; for (const n of vecchi) for (const p of n.getMesh()?.listPrimitives() || []) triPrima += p.getIndices().getCount() / 3;
  for (const c of nodo.listChildren()) { for (const d of discendenti(c)) d.dispose(); c.dispose(); }

  const altro = await io.read(join(LAV, 'arredi', f));
  const mappa = mergeDocuments(doc, altro);
  const scenaNuova = mappa.get(altro.getRoot().listScenes()[0]);
  const figli = scenaNuova.listChildren();
  const id = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
  const sn = scatola(figli.flatMap(n => [n, ...discendenti(n)]), id);
  const rapporti = [0, 1, 2].map(k => sv.lato[k] / sn.lato[k]);
  const s = [...rapporti].sort((a, b) => a - b)[1];   // la mediana: il lato sottile dei piatti e della mappa non conta
  const scarto = Math.max(...rapporti.map(r => Math.abs(r / s - 1)));
  const t = [(sv.mn[0] + sv.mx[0]) / 2 - s * (sn.mn[0] + sn.mx[0]) / 2, sv.mn[1] - s * sn.mn[1],
             (sv.mn[2] + sv.mx[2]) / 2 - s * (sn.mn[2] + sn.mx[2]) / 2];
  const porta = doc.createNode(radice + '_rifatto').setScale([s, s, s]).setTranslation(t).setExtras({ rifatto: '12/12' });
  nodo.addChild(porta);
  let triDopo = 0;
  for (const n of figli) {
    scenaNuova.removeChild(n); porta.addChild(n);
    for (const x of [n, ...discendenti(n)]) {
      if (!x.getMesh()) continue;
      x.setExtras({ ...x.getExtras(), rifatto: '12/12' });
      for (const p of x.getMesh().listPrimitives()) {
        triDopo += p.getIndices().getCount() / 3;
        if (nomeMat && p.getMaterial()) p.getMaterial().setName(nomeMat);
      }
    }
  }
  scenaNuova.dispose();
  console.log(`${radice.padEnd(28)} ${String(triPrima).padStart(6)} -> ${String(triDopo).padStart(6)} triangoli  ` +
    `materiale ${nomeMat}  misura ×${s.toFixed(4)} (lati ${rapporti.map(r => r.toFixed(3)).join(' ')}${scarto > 0.04 ? '  ATTENZIONE: lati diversi' : ''})`);
}
// prune() da solo toglie anche i nodi vuoti senza figli: proprio le postazioni ST_*, le camere CAM_*, le luci L_* e i
// tocchi TOCCO_* che il gioco e le animazioni cercano per nome (il 12/12 li aveva persi tutti e 39). keepLeaves li tiene;
// gli altri «keep» lasciano com'erano attributi, tessiture a tinta unita ed extras del resto del file.
await doc.transform(prune({ keepLeaves: true, keepAttributes: true, keepSolidTextures: true, keepExtras: true }), unpartition());
await io.write(FILE, doc);
console.log('scritto', FILE);
