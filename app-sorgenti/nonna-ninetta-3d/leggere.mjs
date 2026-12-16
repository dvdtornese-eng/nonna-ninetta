// 18 · Alleggerimenti di terreno, muretti e viti (D-70, tetti della specifica del 10/12).
//
// La qualità piena deve stare sotto i 350.000 triangoli, la leggera sotto i 220.000 e i 16 MB: terreno (35.000
// triangoli), muretti (37.000) e tronchi delle viti (160 l'uno, quasi 300 viti) sono le maglie più grandi della
// campagna. Qui le semplifico con meshoptimizer, che toglie vertici senza spostare quelli che restano: UV, colori e
// normali non cambiano dove la maglia rimane.
//
//   terreno.glb -> terreno-leggera.glb   la stessa collina con meno triangoli; i bordi restano fermi (attaccano
//                                        alle fasce e al mare disegnati nel gioco)
//   muri.glb    -> muri-leggera.glb      senza le pietre di copertura (in leggera non si disegnano), muretti
//                                        semplificati, la mappa delle normali con perdita anche nell'alfa (l'alfa è
//                                        l'altezza delle pietre: in leggera serve solo alla terra scura in cima, D-63)
//   terreno.glb, muri.glb, vegetazione.glb  SUL POSTO, per la piena: semplificati con un errore di 1-2 cm, che a
//                                        occhio non si vede. Il file prende il segno asset.extras.alleggerito_piena:
//                                        rilanciando lo script non si semplifica due volte. Dopo terreno.py, muri.py
//                                        o piante.py (che riscrivono il file senza segno) va rilanciato.
//
// Uso (Node 18+; le librerie NON stanno nel package.json del sito, per non toccare la pubblicazione):
//   mkdir /tmp/gltft && cd /tmp/gltft && npm init -y && npm i @gltf-transform/core@4.5.1 \
//     @gltf-transform/extensions@4.5.1 @gltf-transform/functions@4.5.1 meshoptimizer@1.3.0
//   GLTFT=/tmp/gltft node leggere.mjs M      (M = apps/nonna-ninetta/assets/models)
//   python3 quantizza.py M/terreno.glb M/muri.glb M/vegetazione.glb M/terreno-leggera.glb M/muri-leggera.glb
// Serve anche Pillow (python3 -m pip install Pillow) per la mappa delle normali.
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const LIB = process.env.GLTFT;
const M = process.argv[2];
if (!LIB || !M) { console.error('uso: GLTFT=cartella-con-le-librerie node leggere.mjs cartella-dei-modelli'); process.exit(1); }
const carica = p => import(pathToFileURL(join(LIB, 'node_modules', p)).href);
const { NodeIO } = await carica('@gltf-transform/core/dist/index.js');
const { ALL_EXTENSIONS } = await carica('@gltf-transform/extensions/dist/index.js');
const { simplifyPrimitive, weld, prune } = await carica('@gltf-transform/functions/dist/index.js');
const { MeshoptSimplifier } = await carica('meshoptimizer/index.js');
await MeshoptSimplifier.ready;

// i file possono essere già compressi (comprimi.mjs, passo 20): con decodificatore e codificatore si aprono e si
// riscrivono compressi come prima
const { MeshoptEncoder, MeshoptDecoder } = await carica('meshoptimizer/index.js');
await MeshoptDecoder.ready;
await MeshoptEncoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS)
  .registerDependencies({ 'meshopt.encoder': MeshoptEncoder, 'meshopt.decoder': MeshoptDecoder });
const triangoli = prim => (prim.getIndices() ? prim.getIndices().getCount() : prim.getAttribute('POSITION').getCount()) / 3;

// semplifica le primitive delle maglie scelte fino a circa «tri» triangoli ciascuna (un obiettivo assoluto: il
// risultato non cambia se il file è già stato alleggerito per la piena). error = errore massimo in frazione del
// raggio della maglia: il terreno è largo ~70 m, 0,0005 vuol dire 3,5 cm; un tronco di vite ~0,6 m, 0,06 = 3,6 cm
async function semplifica(doc, nomi, { tri, ...opz }) {
  await doc.transform(weld());
  for (const mesh of doc.getRoot().listMeshes()) {
    if (!nomi.test(mesh.getName())) continue;
    for (const prim of mesh.listPrimitives()) {
      const prima = triangoli(prim);
      if (prima <= tri) continue;
      simplifyPrimitive(prim, { simplifier: MeshoptSimplifier, ratio: tri / prima, ...opz });
      console.log(`  ${mesh.getName()}: ${prima} -> ${triangoli(prim)} triangoli`);
    }
  }
}

// alleggerimento sul posto per la piena, una volta sola
const SEGNO = 'alleggerito_piena';
async function piena(file, nomi, opz) {
  const doc = await io.read(join(M, file));
  const asset = doc.getRoot().getAsset();
  if (asset.extras && asset.extras[SEGNO]) { console.log(`${file}: già alleggerito per la piena`); return; }
  console.log(`${file} (piena, sul posto)`);
  await semplifica(doc, nomi, opz);
  asset.extras = { ...(asset.extras || {}), [SEGNO]: true };
  await doc.transform(prune());
  await io.write(join(M, file), doc);
}

// terreno
{
  const doc = await io.read(join(M, 'terreno.glb'));
  console.log('terreno');
  await semplifica(doc, /.*/, { tri: 14000, error: 0.0005, lockBorder: true });
  await doc.transform(prune());
  await io.write(join(M, 'terreno-leggera.glb'), doc);
}

// muretti
{
  const doc = await io.read(join(M, 'muri.glb'));
  console.log('muri');
  for (const n of doc.getRoot().listNodes()) if (/^copertura\d/.test(n.getName())) n.dispose();
  await semplifica(doc, /^muri$/, { tri: 15000, error: 0.0004, lockBorder: false });
  // la mappa delle normali del muro: WebP con perdita anche nell'alfa (il rilievo che la legge fine c'è solo in piena)
  const muro = doc.getRoot().listMaterials().find(m => m.getName() === 'muro');
  const tex = muro && muro.getNormalTexture();
  if (tex) {
    const dir = mkdtempSync(join(tmpdir(), 'leggere-'));
    const a = join(dir, 'n.webp'), b = join(dir, 'n2.webp');
    writeFileSync(a, tex.getImage());
    execFileSync('python3', ['-c', 'import sys\nfrom PIL import Image\nImage.open(sys.argv[1]).save(sys.argv[2], "WEBP", quality=82, alpha_quality=40, method=6)', a, b]);
    const prima = tex.getImage().byteLength;
    tex.setImage(new Uint8Array(readFileSync(b)));
    console.log(`  normali del muro: ${prima} -> ${tex.getImage().byteLength} byte`);
  }
  await doc.transform(prune());
  await io.write(join(M, 'muri-leggera.glb'), doc);
}

// piena: prima le varianti leggere (qui sopra, dal file non ancora toccato), poi gli originali sul posto
await piena('terreno.glb', /.*/, { tri: 22000, error: 0.0003, lockBorder: true });
await piena('muri.glb', /^muri$/, { tri: 24000, error: 0.0002, lockBorder: false });
await piena('vegetazione.glb', /^vite\d_tronco$/, { tri: 64, error: 0.06, lockBorder: false });
