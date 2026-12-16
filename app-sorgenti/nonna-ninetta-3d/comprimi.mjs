// 20 · Compressione delle maglie (EXT_meshopt_compression), l'ultimo passo prima di pubblicare.
//
// I file del gioco portano già le maglie in numeri piccoli (quantizza.py) e le immagini in WebP: quello che resta da
// stringere sono i numeri delle maglie stessi. meshoptimizer li riscrive in un codice compatto senza perdere niente
// (metodo QUANTIZE: i valori che escono sono identici a quelli che entrano), e il gioco li riapre al caricamento con
// il decodificatore di meshoptimizer (apps/nonna-ninetta/meshopt-decoder.js, WebAssembly: per questo il gioco ha
// 'wasm-unsafe-eval' nella sua CSP, scelta di Davide del 12/12/2026 «sì, solo per Nonna Ninetta»).
//
// Serve agli accessori Meshy rifatti il 12/12 (passi 17c-17e): tornano i triangoli buoni dei file originali, ma le
// loro coordinate delle tessiture sono spezzettate (circa 2,2 vertici per triangolo) e senza compressione gli interni
// passerebbero i tetti di peso del mondo (25 MB piena, 16 MB leggera).
//
// Prima di comprimere, le maglie degli accessori rifatti (extras «rifatto», passo 17e) passano da posizioni a virgola
// (12 byte a vertice) a interi da 16 bit (KHR_mesh_quantization): il nodo riceve lo spostamento e la scala che le
// riportano alla misura vera (un passo di meno di 0,02 mm su un oggetto di un metro). Sono le maglie più pesanti degli
// interni (le UV di Meshy le lasciano a 2,2 vertici per triangolo). Le altre posizioni restano come sono: la brace,
// per esempio, ha uno shader che legge la posizione della maglia (braceViva in mondo.js).
//
// ATTENZIONE: un file compresso non si riapre con gli altri passi (quantizza.py e Blender non leggono questa
// compressione). Prima di rifare un passo su un file già compresso, riaprirlo:
//   GLTFT=… node comprimi.mjs M --apri            (tutti i file della cartella)
//   GLTFT=… node comprimi.mjs M --apri interni    (solo quelli il cui nome contiene «interni»)
// e alla fine ricomprimere. Rilanciare la compressione su file già compressi non li tocca. Se il file è già passato
// dal passo 21 (immagini KTX2, che Blender non legge), prima ancora: node ktx2.mjs M [parte-del-nome] --indietro.
//
// Uso (Node 18+; le librerie come per leggere.mjs):
//   GLTFT=/tmp/gltft node comprimi.mjs M [--apri] [parte-del-nome]     (M = apps/nonna-ninetta/assets/models)
import { readdirSync, statSync, renameSync, unlinkSync } from 'node:fs';
import { join } from 'node:path';
import { createRequire } from 'node:module';

const LIB = process.env.GLTFT;
const argomenti = process.argv.slice(2);
const APRI = argomenti.includes('--apri');
const [M, filtro = ''] = argomenti.filter((a) => a !== '--apri');
if (!LIB || !M) { console.error('uso: GLTFT=cartella-con-le-librerie node comprimi.mjs cartella-dei-modelli [--apri] [parte-del-nome]'); process.exit(1); }
const richiedi = createRequire(join(LIB, 'package.json'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS, EXTMeshoptCompression, KHRMeshQuantization } = richiedi('@gltf-transform/extensions');
const { MeshoptEncoder, MeshoptDecoder } = richiedi('meshoptimizer');

await MeshoptEncoder.ready;
await MeshoptDecoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS)
  .registerDependencies({ 'meshopt.encoder': MeshoptEncoder, 'meshopt.decoder': MeshoptDecoder });

// q·v·q⁻¹: il vettore v girato dal quaternione q = [x, y, z, w]
function gira([x, y, z, w], [a, b, c]) {
  const tx = 2 * (y * c - z * b), ty = 2 * (z * a - x * c), tz = 2 * (x * b - y * a);
  return [a + w * tx + y * tz - z * ty, b + w * ty + z * tx - x * tz, c + w * tz + x * ty - y * tx];
}
// posizioni degli accessori rifatti a interi da 16 bit; il nodo (foglia, con la sua maglia tutta per sé) le riporta
// alla misura con uno spostamento e una scala uguale sui tre assi (così le normali restano giuste)
function posizioniIntere(doc) {
  let n = 0;
  for (const nodo of doc.getRoot().listNodes()) {
    const maglia = nodo.getMesh();
    if (!maglia || !nodo.getExtras().rifatto || nodo.listChildren().length) continue;
    if (maglia.listParents().filter((p) => p.propertyType === 'Node').length !== 1) continue;
    const prim = maglia.listPrimitives(), pos = prim.map((p) => p.getAttribute('POSITION'));
    if (pos.some((a) => !a || a.getComponentType() !== 5126 || a.listParents().length !== 2)) continue;   // root + primitiva
    if (prim.some((p) => p.listTargets().length)) continue;
    const mn = [Infinity, Infinity, Infinity], mx = [-Infinity, -Infinity, -Infinity];
    for (const a of pos) { const v = a.getArray(); for (let i = 0; i < v.length; i++) { mn[i % 3] = Math.min(mn[i % 3], v[i]); mx[i % 3] = Math.max(mx[i % 3], v[i]); } }
    const c = mn.map((v, i) => (v + mx[i]) / 2), h = Math.max(...mn.map((v, i) => (mx[i] - v) / 2));
    if (!(h > 0)) continue;
    for (const a of pos) {
      const v = a.getArray(), q = new Int16Array(v.length);
      for (let i = 0; i < v.length; i++) q[i] = Math.round((v[i] - c[i % 3]) / h * 32767);
      a.setArray(q).setNormalized(true);
    }
    // locale = T·R·S  →  T·R·S·T(c)·S(h) = T(t + R(S∘c))·R·(S·h)
    const t = nodo.getTranslation(), r = nodo.getRotation(), s = nodo.getScale();
    const d = gira(r, [s[0] * c[0], s[1] * c[1], s[2] * c[2]]);
    nodo.setTranslation([t[0] + d[0], t[1] + d[1], t[2] + d[2]]).setScale([s[0] * h, s[1] * h, s[2] * h]);
    n++;
  }
  if (n) doc.createExtension(KHRMeshQuantization).setRequired(true);
  return n;
}

const MB = (b) => (b / 1048576).toFixed(2) + ' MB';
let prima = 0, dopo = 0;
for (const nome of readdirSync(M).filter((f) => f.endsWith('.glb') && !f.endsWith('.tmp.glb') && f.includes(filtro)).sort()) {
  const file = join(M, nome), peso = statSync(file).size;
  const doc = await io.read(file);
  const ext = doc.getRoot().listExtensionsUsed().find((e) => e.extensionName === 'EXT_meshopt_compression');
  if (APRI ? !ext : ext) { console.log(nome.padEnd(32), APRI ? 'già aperto' : 'già compresso'); prima += peso; dopo += peso; continue; }
  let intere = 0;
  if (APRI) ext.dispose();
  else intere = posizioniIntere(doc), doc.createExtension(EXTMeshoptCompression).setRequired(true)
    .setEncoderOptions({ method: EXTMeshoptCompression.EncoderMethod.QUANTIZE });
  const tmp = file.replace(/\.glb$/, '.tmp.glb');   // .glb in fondo: NodeIO sceglie il formato dal nome
  await io.write(tmp, doc);
  const nuovo = statSync(tmp).size;
  // compresso più grosso di prima (capita solo a file quasi senza maglie): si tiene com'era
  if (!APRI && nuovo >= peso) { unlinkSync(tmp); console.log(nome.padEnd(32), MB(peso), 'lasciato com\'era'); prima += peso; dopo += peso; continue; }
  renameSync(tmp, file);
  console.log(nome.padEnd(32), MB(peso), '→', MB(nuovo), intere ? `(posizioni a 16 bit in ${intere} accessori)` : '');
  prima += peso; dopo += nuovo;
}
console.log('totale'.padEnd(32), MB(prima), '→', MB(dopo));
