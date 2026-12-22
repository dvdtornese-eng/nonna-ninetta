// Ultimo passo sugli interni (terzo giro), si può rilanciare: toglie ciò che non si capiva (la ciotola bianca e rossa,
// il piatto di pasta che sembrava carta), unisce i materiali delle bottiglie (meno disegni) e alleggerisce la botte
// degli agrumi. In leggera mette anche gli arredi della cucina nello stesso atlante dei cibi (un disegno solo per
// stanza invece di otto). Da godot/: node casa/strumenti/snellisci.mjs   (lo chiama anche cuoci.mjs)
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const require = createRequire((process.env.GLTF_LIB || '/home/claude/gltft') + '/package.json');
const { NodeIO } = require('@gltf-transform/core');
const { ALL_EXTENSIONS } = require('@gltf-transform/extensions');
const { prune, weldPrimitive } = require('@gltf-transform/functions');
const { MeshoptSimplifier } = require('meshoptimizer');
const sharp = require('sharp');
const BASISU = path.join(process.env.GLTF_LIB || '/home/claude/gltft', 'node_modules/basisu/bin/linux/x64/basisu');
await MeshoptSimplifier.ready;

const VIA = ['ciotola', 'piatto_spaghetti-carbonara'];
const UNITI = [/^wine_bottles_01_glass_/, /^wine_bottles_01_(clearwater|intertwine|ftero_vinea_0\d)$/];
// solo in leggera: materiale -> casella [x, y, lato] nell'atlante 1024 (i cibi stanno nel quarto in alto a sinistra).
// Perdono la lucentezza propria (ruvido e riflesso diventano quelli dell'atlante), in leggera non si nota.
const CASELLE = { painted_wooden_cabinet: [512, 0, 512], 'painted_wooden_shelves.002': [0, 512, 256], wicker_basket_01: [256, 512, 256],
  wicker_basket_02: [0, 768, 256], folding_wooden_stool: [256, 768, 256], jug_01: [512, 512, 256], ceramic_pot: [768, 512, 256],
  brass_pot_01: [512, 768, 256] };

async function atlante(doc, info) {
  const prims = doc.getRoot().listMeshes().flatMap((m) => m.listPrimitives());
  const dentro = (nome) => nome.replace(/^(painted_wooden_shelves).*/, '$1.002');
  if (!prims.some((q) => CASELLE[dentro(q.getMaterial()?.getName() ?? '')])) return;
  const cotto = prims.find((q) => q.getMaterial()?.getName() === 'interni_cotto').getMaterial();
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'atlante-'));
  const png = async (file) => {
    if (!file.endsWith('.ktx2')) return `modelli/tex/${file}`;
    const d = fs.mkdtempSync(path.join(tmp, 'k-'));
    fs.copyFileSync(`modelli/tex/${file}`, path.join(d, 'a.ktx2'));
    execFileSync(BASISU, ['-unpack', 'a.ktx2'], { cwd: d, stdio: 'ignore' });
    return path.join(d, fs.readdirSync(d).find((x) => /unpacked_rgba_BC7_RGBA_0_0000\.png$/.test(x)));
  };
  const casella = async (file, x, y, lato) => ({ input: await sharp(await png(file)).flatten().resize(lato, lato, { fit: 'fill' }).png().toBuffer(), left: x, top: y });
  const pezzi = [await casella(info.materiali.interni_cotto.colore, 0, 0, 512)];
  for (const [nome, c] of Object.entries(CASELLE)) pezzi.push(await casella(info.materiali[nome].colore, ...c));
  const fatte = new Set();  // più maglie possono condividere le stesse UV: si spostano una volta sola
  for (const q of prims) {
    const nome = q.getMaterial()?.getName() ?? '';
    const c = nome === 'interni_cotto' ? [0, 0, 512] : CASELLE[dentro(nome)];
    if (!c) continue;
    const u = q.getAttribute('TEXCOORD_0').clone(), el = [];
    for (let i = 0; i < u.getCount(); i++) {
      u.getElement(i, el);
      u.setElement(i, [(c[0] + Math.min(Math.max(el[0], 0), 1) * c[2]) / 1024, (c[1] + Math.min(Math.max(el[1], 0), 1) * c[2]) / 1024]);
    }
    q.setAttribute('TEXCOORD_0', u);
    fatte.add(q);
  }
  for (const q of fatte) q.setMaterial(cotto);
  const file = path.join(tmp, 'atlante.png');
  await sharp({ create: { width: 1024, height: 1024, channels: 3, background: '#8a6b4a' } }).composite(pezzi).png().toFile(file);
  execFileSync(BASISU, ['-ktx2', '-mipmap', '-linear', '-q', '200', file, '-output_file', path.resolve('modelli/tex', info.materiali.interni_cotto.colore)], { stdio: 'ignore' });
  fs.rmSync(tmp, { recursive: true, force: true });
}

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
  if (nome === 'interni-leggera') await atlante(doc, info);
  await doc.transform(prune({ keepLeaves: true, keepAttributes: true }));
  const vivi = new Set(doc.getRoot().listMeshes().flatMap((m) => m.listPrimitives().map((q) => q.getMaterial()?.getName())));
  for (const m of Object.keys(info.materiali)) if (!vivi.has(m)) delete info.materiali[m];
  await io.write(glb, doc);
  fs.writeFileSync(fj, JSON.stringify(info));
  console.log(nome, (fs.statSync(glb).size / 1e6).toFixed(2), 'MB');
}
