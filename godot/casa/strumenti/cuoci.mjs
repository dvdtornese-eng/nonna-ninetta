// Una sola maglia per qualità: riscrive modelli/interni*.glb (e il suo .json) con le maglie ridotte.
// Le scansioni si ricuociono in un atlante unico (un materiale solo: meno disegni e meno immagini).
// Si lancia SEMPRE su un modello appena convertito, da godot/:
//   node strumenti/converti.mjs interni interni-leggera && node casa/strumenti/cuoci.mjs
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const LIB = process.env.GLTF_LIB || '/home/claude/gltft';
const require = createRequire(LIB + '/package.json');
const { NodeIO } = require('@gltf-transform/core');
const { ALL_EXTENSIONS } = require('@gltf-transform/extensions');
const { prune } = require('@gltf-transform/functions');
const { MeshoptSimplifier } = require('meshoptimizer');
const sharp = require('sharp');
await MeshoptSimplifier.ready;
const BASISU = path.join(LIB, 'node_modules/basisu/bin/linux/x64/basisu');
const PYTHON = process.env.BPY || '/home/claude/venv-bpy/v/bin/python';

// scansioni: nome del nodo -> [triangoli, casella nell'atlante 1024 (x, y, lato)]
const SCANSIONI = {
  'piatto_spaghetti-carbonara_rifatto': [2200, 768, 0, 256],
  panino_tonno_rifatto: [2600, 512, 256, 256], panino_pesto_rifatto: [2200, 768, 256, 256], 'piatto_zuppa-di-pesce_rifatto': [2000, 0, 512, 256],
  'piatto_pizza-margherita_rifatto': [1400, 256, 512, 256], vaso_fiori_rifatto: [2600, 512, 512, 256], ramo_ulivo_rifatto: [2000, 768, 512, 256],
  formaggio_rifatto: [1100, 0, 768, 256], prosciutto_rifatto: [1100, 256, 768, 256], 'ricordo_piazza-vizinada_rifatto': [1400, 512, 768, 256],
  'ricordo_basco-frutti-bosco_rifatto': [500, 768, 768, 128], 'ricordo_cittadella-deserto_rifatto': [600, 896, 768, 128],
  'ricordo_costa-sarda_rifatto': [600, 768, 896, 128], 'ricordo_mappa-illinois_rifatto': [300, 896, 896, 128],
};
// arredi con UV buone: nodo -> triangoli (chi non è qui resta com'è)
const ARREDI = {
  // scansione che ricotta perdeva la forma: tiene UV e tessitura sue
  ciotola_rifatto: 7000,
  wine_barrel_01: 1800, 'wine_barrel_01.001': 1800, wine_bottles_01_alsace: 800, wine_bottles_01_bordeaux: 800,
  wine_bottles_01_burgundy: 800, wine_bottles_01_champagne: 800, wicker_basket_01: 1400, wicker_basket_02_base: 1100,
  wicker_basket_02_lid: 1000, jug_01: 1700, ceramic_pot: 1700, brass_pot_01: 1600, folding_wooden_stool: 1500,
  pot_enamel_01_base: 1800, pot_enamel_01_lid: 1100, Lantern_01: 1200, Lantern_01_glass: 400, antique_ceramic_vase_01: 1500,
  planter_pot_clay: 800, piatti: 4200, painted_wooden_chair_02: 900, 'painted_wooden_chair_02.001': 900,
  vintage_wooden_drawer_01_body: 1500,
};
const GUSCIO = 15000;

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'cuoci-'));
for (const [nome, k] of [['interni', 1], ['interni-leggera', 0.65]]) {
  const glb = `modelli/${nome}.glb`, fj = `modelli/${nome}.json`;
  const info = JSON.parse(fs.readFileSync(fj));
  if (info.materiali.interni_cotto) { console.log(nome, 'già cotto: riconvertire prima'); continue; }
  const doc = await io.read(glb);
  const buf = doc.getRoot().listBuffers()[0];
  // il nome che Blender dà alla maglia è quello del suo nodo; per le scansioni il nodo è il figlio «Mesh_…» del padre col nome
  const nodi = new Map();
  for (const n of doc.getRoot().listNodes()) {
    if (!n.getMesh()) continue;
    const padre = n.getParentNode()?.getName() ?? '';
    const chiave = SCANSIONI[padre] || ARREDI[padre] ? padre : n.getName();
    nodi.set(n.getName(), { n, chiave });
  }
  const oggetti = {};
  for (const [suo, { n, chiave }] of nodi) {
    if (SCANSIONI[chiave]) {
      const [meta, , , lato] = SCANSIONI[chiave];
      const tex = info.materiali[n.getMesh().listPrimitives()[0].getMaterial().getName()].colore;
      const png = path.join(tmp, `${nome}-${suo}-src.png`);
      if (tex.endsWith('.ktx2')) {
        const d = fs.mkdtempSync(path.join(tmp, 'k-'));
        fs.copyFileSync(`modelli/tex/${tex}`, path.join(d, 'a.ktx2'));
        execFileSync(BASISU, ['-unpack', 'a.ktx2'], { cwd: d, stdio: 'ignore' });
        const f = fs.readdirSync(d).find((x) => /unpacked_rgba_BC7_RGBA_0_0000\.png$/.test(x));
        fs.copyFileSync(path.join(d, f), png);
      } else await sharp(`modelli/tex/${tex}`).png().toFile(png);
      oggetti[suo] = { nome: chiave, meta: Math.round(meta * k), cella: lato, colore: png, uscita: path.join(tmp, `${nome}-${suo}.png`) };
    } else if (ARREDI[chiave]) {
      oggetti[suo] = { nome: chiave, meta: Math.round(ARREDI[chiave] * k), salda: chiave.endsWith('_rifatto') };
      // senza rilievo e ruvidezza: pesano più del colore e in penombra non si vedono
      if (chiave.endsWith('_rifatto')) for (const q of n.getMesh().listPrimitives()) Object.assign(info.materiali[q.getMaterial().getName()], { normali: null, orm: null, ruvido: 0.75 });
    }
  }
  const lavoro = path.join(tmp, nome + '.json'), uscita = path.join(tmp, nome + '-maglie.json');
  fs.writeFileSync(lavoro, JSON.stringify({ glb: path.resolve(glb), oggetti, uscita }));
  console.log(execFileSync(PYTHON, ['-I', 'casa/strumenti/cuoci.py', lavoro], { maxBuffer: 1 << 26 }).toString()
    .split('\n').filter((r) => r.startsWith('RIDOTTO')).join('\n'));

  const nuove = JSON.parse(fs.readFileSync(uscita));
  const cotto = doc.createMaterial('interni_cotto').setDoubleSided(true);
  const acc = (tipo, a) => doc.createAccessor().setType(tipo).setArray(a).setBuffer(buf);
  const perNodo = Map.groupBy(nuove, (p) => p.nodo);
  const caselle = [];
  for (const [suo, parti] of perNodo) {
    const { n, chiave } = nodi.get(suo);
    const mesh = n.getMesh();
    const vecchie = mesh.listPrimitives();
    const cella = SCANSIONI[chiave];
    const nuovi = parti.map((p) => {
      const nv = p.v.length / 8, pos = new Float32Array(nv * 3), nor = new Float32Array(nv * 3), uv = new Float32Array(nv * 2);
      for (let i = 0; i < nv; i++) {
        const [x, y, z, a, b, c, u, v] = p.v.slice(i * 8, i * 8 + 8), l = Math.hypot(a, b, c) || 1;
        pos.set([x, y, z], i * 3);
        nor.set([a / l, b / l, c / l], i * 3);
        uv.set(cella ? [(cella[1] + u * cella[3]) / 1024, (cella[2] + v * cella[3]) / 1024] : [u, v], i * 2);
      }
      const mat = cella ? cotto : vecchie.find((q) => q.getMaterial().getName() === p.materiale).getMaterial();
      return doc.createPrimitive().setMaterial(mat).setIndices(acc('SCALAR', nv > 65535 ? Uint32Array.from(p.i) : Uint16Array.from(p.i)))
        .setAttribute('POSITION', acc('VEC3', pos)).setAttribute('NORMAL', acc('VEC3', nor)).setAttribute('TEXCOORD_0', acc('VEC2', uv));
    });
    vecchie.forEach((q) => q.dispose());
    nuovi.forEach((q) => mesh.addPrimitive(q));
    if (cella) caselle.push({ input: await sharp(oggetti[suo].uscita).resize(cella[3], cella[3]).toBuffer(), left: cella[1], top: cella[2] });
  }
  // la botte degli agrumi resta intera (ridotta, il fusto si sfaccettava): si toglie solo il peso di rilievo e ruvidezza
  Object.assign(info.materiali['Baked.001'], { normali: null, orm: null, ruvido: 0.75 });
  // il guscio: stesse UV e colori, meno triangoli sulle superfici piane
  const casa = doc.getRoot().listNodes().find((n) => n.getName() === 'casa' && n.getMesh());
  for (const q of casa.getMesh().listPrimitives()) {
    const P = q.getAttribute('POSITION'), U = q.getAttribute('TEXCOORD_0'), N = q.getAttribute('NORMAL'), nv = P.getCount();
    const pos = new Float32Array(nv * 3), att = new Float32Array(nv * 5), el = [];
    for (let i = 0; i < nv; i++) {
      pos.set(P.getElement(i, el).slice(0, 3), i * 3);
      att.set([...N.getElement(i, el).slice(0, 3), ...U.getElement(i, el).slice(0, 2)], i * 5);
    }
    const idx = Uint32Array.from(q.getIndices().getArray());
    const [ridotto] = MeshoptSimplifier.simplifyWithAttributes(idx, pos, 3, att, 5, [0.5, 0.5, 0.5, 8, 8], null, Math.round(GUSCIO * k) * 3, 0.002, []);
    console.log('guscio', idx.length / 3, '->', ridotto.length / 3);
    q.getIndices().setArray(ridotto);
  }
  // il vino sta dietro il vetro scuro e non si disegna: via dal file
  for (const m of doc.getRoot().listMeshes()) for (const q of m.listPrimitives()) {
    if (q.getMaterial()?.getName().includes('_wine_')) q.dispose();
  }
  // atlante compresso per la scheda grafica
  const lato = k === 1 ? 1024 : 512;
  const atlante = path.join(tmp, `${nome}-atlante.png`);
  const intero = await sharp({ create: { width: 1024, height: 1024, channels: 4, background: '#8a6b4a' } }).composite(caselle).png().toBuffer();
  await sharp(intero).flatten({ background: '#8a6b4a' }).resize(lato, lato).png().toFile(atlante);
  const tex = `interni-cotto${k === 1 ? '' : '-leggera'}.ktx2`;
  execFileSync(BASISU, ['-ktx2', '-mipmap', '-linear', '-q', '200', atlante, '-output_file', path.resolve('modelli/tex', tex)], { stdio: 'ignore' });
  info.materiali.interni_cotto = { colore: tex, normali: null, orm: null, emissione: null, occlusione: null, base: [1, 1, 1, 1],
    emette: [0, 0, 0], ruvido: 0.75, metallo: 0, alfa: 'OPAQUE', taglio: 0.5, due: true, normale: 1, ripeti: false, trasmissione: 0, speculare: 0.6 };
  // i materiali che non usa più nessuno non devono tirarsi dietro le immagini nel pacco
  await doc.transform(prune({ keepLeaves: true, keepAttributes: true }));
  const vivi = new Set(doc.getRoot().listMeshes().flatMap((m) => m.listPrimitives().map((q) => q.getMaterial()?.getName())));
  for (const m of Object.keys(info.materiali)) if (!vivi.has(m)) delete info.materiali[m];
  await io.write(glb, doc);
  fs.writeFileSync(fj, JSON.stringify(info));
  console.log(nome, (fs.statSync(glb).size / 1e6).toFixed(2), 'MB; atlante', (fs.statSync(`modelli/tex/${tex}`).size / 1e3) | 0, 'KB');
}
fs.rmSync(tmp, { recursive: true, force: true });
execFileSync(process.execPath, ['casa/strumenti/snellisci.mjs'], { stdio: 'inherit' });
execFileSync('python3', ['-I', 'casa/strumenti/togli.py'], { stdio: 'inherit' });  // via i pezzi rovinati, rifatti altrove
