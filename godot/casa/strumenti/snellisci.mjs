// Ultimo passo sugli interni (terzo giro), si può rilanciare: toglie ciò che non si capiva (la ciotola bianca e rossa,
// il piatto di pasta che sembrava carta), unisce i materiali delle bottiglie (meno disegni) e alleggerisce la botte
// degli agrumi. Da godot/: node casa/strumenti/snellisci.mjs   (lo chiama anche cuoci.mjs)
import { createRequire } from 'node:module';
import fs from 'node:fs';

const require = createRequire((process.env.GLTF_LIB || '/home/claude/gltft') + '/package.json');
const { NodeIO } = require('@gltf-transform/core');
const { ALL_EXTENSIONS } = require('@gltf-transform/extensions');
const { prune, weldPrimitive } = require('@gltf-transform/functions');
const { MeshoptSimplifier } = require('meshoptimizer');
await MeshoptSimplifier.ready;

const VIA = ['ciotola', 'piatto_spaghetti-carbonara'];
const UNITI = [/^wine_bottles_01_glass_/, /^wine_bottles_01_(clearwater|intertwine|ftero_vinea_0\d)$/];
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);
for (const [nome, botte] of [['interni', 9000], ['interni-leggera', 5000]]) {
  const glb = `modelli/${nome}.glb`, fj = `modelli/${nome}.json`;
  const info = JSON.parse(fs.readFileSync(fj));
  const doc = await io.read(glb);
  for (const n of doc.getRoot().listNodes()) {
    if (VIA.includes(n.getName())) { n.traverse((f) => f.getMesh()?.dispose()); n.dispose(); }
  }
  for (const re of UNITI) {
    let primo = null;
    for (const m of doc.getRoot().listMeshes()) for (const q of m.listPrimitives()) {
      if (!re.test(q.getMaterial()?.getName() ?? '')) continue;
      primo ??= q.getMaterial();
      q.setMaterial(primo);
    }
  }
  for (const n of doc.getRoot().listNodes()) {
    for (const q of n.getMesh()?.listPrimitives() ?? []) {
      if (q.getMaterial()?.getName() !== 'Baked.001' || q.getIndices().getCount() <= botte * 3 * 1.1) continue;
      weldPrimitive(q);
      console.log('vertici', q.getAttribute('POSITION').getCount());
      const P = q.getAttribute('POSITION'), U = q.getAttribute('TEXCOORD_0'), N = q.getAttribute('NORMAL'), nv = P.getCount();
      const pos = new Float32Array(nv * 3), att = new Float32Array(nv * 5), el = [];
      for (let i = 0; i < nv; i++) {
        pos.set(P.getElement(i, el).slice(0, 3), i * 3);
        att.set([...N.getElement(i, el).slice(0, 3), ...U.getElement(i, el).slice(0, 2)], i * 5);
      }
      const idx = Uint32Array.from(q.getIndices().getArray());
      const [ridotto] = MeshoptSimplifier.simplifyWithAttributes(idx, pos, 3, att, 5, [0.5, 0.5, 0.5, 2, 2], null, botte * 3, 0.012, ['Permissive']);
      q.getIndices().setArray(ridotto);
      console.log(nome, 'botte', idx.length / 3, '->', ridotto.length / 3);
    }
  }
  await doc.transform(prune({ keepLeaves: true, keepAttributes: true }));
  const vivi = new Set(doc.getRoot().listMeshes().flatMap((m) => m.listPrimitives().map((q) => q.getMaterial()?.getName())));
  for (const m of Object.keys(info.materiali)) if (!vivi.has(m)) delete info.materiali[m];
  await io.write(glb, doc);
  fs.writeFileSync(fj, JSON.stringify(info));
  console.log(nome, (fs.statSync(glb).size / 1e6).toFixed(2), 'MB');
}
