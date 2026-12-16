// 22 · La nonna più nitida in qualità piena (blocco 2 del rifacimento, B2.4, D-80).
//
// nonna-ninetta.glb porta colore 1024 e normali 512 (passo 19): bastano per la qualità leggera e per il primo
// caricamento. In piena il gioco scarica DOPO la masseria anche nonna-ninetta-hd.glb, un file con le sole immagini
// grandi (colore 2048, normali 1024) appese a un triangolo, e le mette al posto di quelle piccole nel materiale
// «Material_0». Così la leggera non scarica niente di più e le animazioni (1,3 MB) non stanno in due file.
//
// Le immagini vengono da un GLB della nonna con le immagini intere: l'ultimo prima del passo 19 è nella storia di git,
// dal commit prima della PR 128 (la mappatura è la stessa: rimpicciolite contro quelle di oggi danno 37 dB):
//   git show b3f2f01^:apps/nonna-ninetta/assets/models/nonna-ninetta.glb > /tmp/nonna-intera.glb
// oppure il GLB della nonna di Meshy sul Mac (cartella dei modelli, vedi la memoria del progetto).
//
// Uso (librerie come per tessiture_leggere.mjs; poi il passo 21 per il colore):
//   GLTFT=/tmp/gltft node nonna_hd.mjs /tmp/nonna-intera.glb M
//   GLTFT=/tmp/gltft BASISU=…/basisu node ktx2.mjs M nonna-ninetta-hd
//   (M = apps/nonna-ninetta/assets/models)
import { join } from 'node:path';
import { createRequire } from 'node:module';

const LIB = process.env.GLTFT;
const [SORGENTE, M] = process.argv.slice(2);
if (!LIB || !SORGENTE || !M) { console.error('uso: GLTFT=… node nonna_hd.mjs nonna-con-immagini-intere.glb cartella-dei-modelli'); process.exit(1); }
const richiedi = createRequire(join(LIB, 'package.json'));
const { NodeIO, Document } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS, EXTTextureWebP } = richiedi('@gltf-transform/extensions');
const { MeshoptDecoder } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');
await MeshoptDecoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ 'meshopt.decoder': MeshoptDecoder });

const COLORE = 2048, NORMALI = 1024, MATERIALE = 'Material_0';

const src = await io.read(SORGENTE);
const mat = src.getRoot().listMaterials().find((m) => m.getName() === MATERIALE);
if (!mat || !mat.getBaseColorTexture() || !mat.getNormalTexture()) { console.error('nel file non c\'è ' + MATERIALE + ' con colore e normali'); process.exit(1); }
for (const t of [mat.getBaseColorTexture(), mat.getNormalTexture()])
  if (!/webp|png|jpeg/.test(t.getMimeType())) { console.error(t.getName() + ' è ' + t.getMimeType() + ': serve un file con le immagini intere (WebP, PNG o JPEG)'); process.exit(1); }

// l'immagine resta com'è se è già della misura giusta; se è più grande la rimpicciolisco, se è più piccola mi fermo
async function misura(tex, lato, nome) {
  const img = Buffer.from(tex.getImage()), meta = await sharp(img).metadata();
  if (meta.width < lato) { console.error(nome + ': ' + meta.width + ' px, ne servono ' + lato); process.exit(1); }
  if (meta.width === lato && tex.getMimeType() === 'image/webp') return img;
  return sharp(img).resize(lato, lato, { kernel: 'lanczos3' }).webp({ quality: 92, alphaQuality: 100 }).toBuffer();
}
const colore = await misura(mat.getBaseColorTexture(), COLORE, 'colore');
const normali = await misura(mat.getNormalTexture(), NORMALI, 'normali');

// il file nuovo: un triangolo minuscolo con il materiale, perché il caricatore apra le immagini come quelle del
// modello (stesso verso, stesso spazio di colore)
const doc = new Document();
doc.createExtension(EXTTextureWebP).setRequired(true);
const buf = doc.createBuffer();
const tColore = doc.createTexture('colore_2048').setMimeType('image/webp').setImage(colore);
const tNormali = doc.createTexture('normali_1024').setMimeType('image/webp').setImage(normali);
const m = doc.createMaterial(MATERIALE).setBaseColorTexture(tColore).setNormalTexture(tNormali)
  .setNormalScale(mat.getNormalScale()).setRoughnessFactor(mat.getRoughnessFactor()).setMetallicFactor(mat.getMetallicFactor());
const pos = doc.createAccessor().setType('VEC3').setBuffer(buf).setArray(new Float32Array([0, 0, 0, 0.001, 0, 0, 0, 0.001, 0]));
const uv = doc.createAccessor().setType('VEC2').setBuffer(buf).setArray(new Float32Array([0, 0, 1, 0, 0, 1]));
const prim = doc.createPrimitive().setAttribute('POSITION', pos).setAttribute('TEXCOORD_0', uv).setMaterial(m);
const nodo = doc.createNode('nonna_hd').setMesh(doc.createMesh('nonna_hd').addPrimitive(prim));
doc.createScene('nonna_hd').addChild(nodo);
doc.getRoot().getAsset().extras = { nonna_hd: { colore: COLORE, normali: NORMALI, materiale: MATERIALE } };
const out = join(M, 'nonna-ninetta-hd.glb');
await io.write(out, doc);
console.log('scritto', out, 'colore', colore.length, 'B, normali', normali.length, 'B');
