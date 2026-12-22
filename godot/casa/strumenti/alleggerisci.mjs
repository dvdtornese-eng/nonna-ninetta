// Alleggerisce gli arredi pesanti degli interni (scansioni con migliaia di isole UV che Godot non sa ridurre)
// con meshoptimizer in modo «Permissive»: le cuciture possono collassare, le UV pesano nell'errore.
// Scrive casa/mesh/leggeri-<modello>.glb con le sole maglie ridotte, senza tessiture: la casa le mette al posto
// di quelle di partenza (stesso nome del nodo padre) e tiene il materiale originale.
// Uso (da godot/): GLTF_LIB=/home/claude/gltft node casa/strumenti/alleggerisci.mjs
import { createRequire } from 'node:module';
const require = createRequire((process.env.GLTF_LIB || '/home/claude/gltft') + '/package.json');
const { NodeIO, Document } = require('@gltf-transform/core');
const { ALL_EXTENSIONS } = require('@gltf-transform/extensions');
const { MeshoptSimplifier } = require('meshoptimizer');
await MeshoptSimplifier.ready;

// quanti triangoli deve avere ciascun nodo (chiave = nome del padre della maglia nel GLB)
const METE = {
  piena: { botte_agrumi_rifatto: 6000, ciotola_rifatto: 4500, 'piatto_spaghetti-carbonara_rifatto': 3000,
    'ricordo_piazza-vizinada_rifatto': 2500, panino_tonno_rifatto: 2500, 'piatto_zuppa-di-pesce_rifatto': 2500,
    panino_pesto_rifatto: 2000, 'piatto_pizza-margherita_rifatto': 2000, vaso_fiori_rifatto: 2000, ramo_ulivo_rifatto: 2500,
    wine_bottles_01_alsace: 1200, wine_bottles_01_bordeaux: 1200, wine_bottles_01_burgundy: 1200, wine_bottles_01_champagne: 1200,
    wicker_basket_02_base: 1700, wicker_basket_02_lid: 1500, Lantern_01: 1800, Lantern_01_glass: 500, pot_enamel_01_base: 2200,
    pot_enamel_01_lid: 1500, jug_01: 2200, ceramic_pot: 2200, folding_wooden_stool: 2200, brass_pot_01: 2400 },
  leggera: { botte_agrumi_rifatto: 3000, ciotola_rifatto: 2500, 'piatto_spaghetti-carbonara_rifatto': 1600,
    'ricordo_piazza-vizinada_rifatto': 1200, panino_tonno_rifatto: 1400, 'piatto_zuppa-di-pesce_rifatto': 1400,
    panino_pesto_rifatto: 1000, 'piatto_pizza-margherita_rifatto': 1000, vaso_fiori_rifatto: 1400, ramo_ulivo_rifatto: 1500,
    wine_bottles_01_alsace: 700, wine_bottles_01_bordeaux: 700, wine_bottles_01_burgundy: 700, wine_bottles_01_champagne: 700 },
};

function riduci(out, buf, mesh, prim, meta) {
  const P = prim.getAttribute('POSITION'), U = prim.getAttribute('TEXCOORD_0'), N = prim.getAttribute('NORMAL');
  const nv = P.getCount();
  const pos = new Float32Array(nv * 3), uv = new Float32Array(nv * 2), nor = new Float32Array(nv * 3), att = new Float32Array(nv * 5);
  const el = [];
  for (let i = 0; i < nv; i++) {
    pos.set(P.getElement(i, el).slice(0, 3), i * 3);
    if (U) uv.set(U.getElement(i, el).slice(0, 2), i * 2);
    nor.set(N.getElement(i, el).slice(0, 3), i * 3);
    att.set([nor[i * 3], nor[i * 3 + 1], nor[i * 3 + 2], uv[i * 2], uv[i * 2 + 1]], i * 5);
  }
  const idx = new Uint32Array(prim.getIndices().getArray());
  let nuovi = idx;
  if (meta * 3 < idx.length) {
    [nuovi] = MeshoptSimplifier.simplifyWithAttributes(idx, pos, 3, att, 5, [0.3, 0.3, 0.3, 1.0, 1.0],
      null, meta * 3, 0.05, ['Permissive', 'Prune']);
  }
  // si tengono solo i vertici usati
  const mappa = new Map(), fin = [];
  const ind = Uint32Array.from(nuovi, (v) => { if (!mappa.has(v)) { mappa.set(v, fin.length); fin.push(v); } return mappa.get(v); });
  const prendi = (src, k) => { const a = new Float32Array(fin.length * k); fin.forEach((v, i) => a.set(src.subarray(v * k, v * k + k), i * k)); return a; };
  const acc = (tipo, arr) => out.createAccessor().setType(tipo).setArray(arr).setBuffer(buf);
  mesh.addPrimitive(out.createPrimitive().setMaterial(out.createMaterial(prim.getMaterial()?.getName() ?? 'm'))
    .setIndices(acc('SCALAR', ind)).setAttribute('POSITION', acc('VEC3', prendi(pos, 3)))
    .setAttribute('NORMAL', acc('VEC3', prendi(nor, 3))).setAttribute('TEXCOORD_0', acc('VEC2', prendi(uv, 2))));
  return ind.length / 3;
}

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
for (const [qual, mete] of Object.entries(METE)) {
  const nome = qual === 'piena' ? 'interni' : 'interni-leggera';
  const doc = await io.read(`modelli/${nome}.glb`);
  const out = new Document();
  const buf = out.createBuffer();
  const scena = out.createScene();
  for (const n of doc.getRoot().listNodes()) {
    const mesh = n.getMesh();
    if (!mesh) continue;
    const padre = n.getParentNode()?.getName() ?? '';
    const meta = mete[padre] ?? mete[n.getName()];
    if (!meta) continue;
    // ogni superficie in proporzione; il nodo tiene la trasformazione rispetto al padre, come l'originale
    const tutti = mesh.listPrimitives().reduce((s, p) => s + p.getIndices().getCount() / 3, 0);
    const nuova = out.createMesh(padre);
    let dopo = 0;
    for (const prim of mesh.listPrimitives()) dopo += riduci(out, buf, nuova, prim, Math.max(60, Math.round(meta * prim.getIndices().getCount() / 3 / tutti)));
    scena.addChild(out.createNode(padre || n.getName()).setMesh(nuova).setMatrix(n.getMatrix()));
    console.log(qual, padre, tutti, '→', dopo);
  }
  await io.write(`casa/mesh/leggeri-${nome}.glb`, out);
}
