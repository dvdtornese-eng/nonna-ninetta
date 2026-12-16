// 21 · Tessiture compresse per la scheda video (KTX2 / Basis Universal), blocco 2 del rifacimento, D-78.
//
// Le WebP pesano poco da scaricare ma sulla scheda video tornano immagini piene: un'immagine da 4096 px occupa ~90 MB,
// una da 1024 ~5,6 MB. I file KTX2 restano compressi anche lì (4-8 volte meno memoria) e il telefono non deve
// decomprimerli prima di disegnarli. Il gioco li apre con il suo trascodificatore (apps/nonna-ninetta/ktx2/).
//
// Ogni immagine dei modelli diventa un KTX2 ETC1S (con le mipmap) secondo quello che fa nel materiale:
//   colore ed emissione                 sRGB, qualità Q_COLORE (128)
//   ruvidità/metallo, occlusione (AO)    lineare, qualità Q_DATI (96), Q_PICCOLE (64) fino a PICCOLA px (256)
//   normali                             restano WebP. Misurato il 12/12 sulla normale da 1024 della botte: in ETC1S
//                                       24,8 dB (luce a quadretti: le «seghettature» che Davide non vuole), in UASTC
//                                       34 dB ma 1,25 MB contro 370 KB. Restano piene sulla scheda video (~26 MB in casa).
// Le immagini già KTX2 non si toccano: rilanciare lo script non le ricomprime. Un'immagine che compressa pesa più di
// PIU_MAX volte la WebP resta WebP (capita alle più piccole: il dizionario di ETC1S pesa quasi quanto l'immagine).
// Nei file senza animazioni, infine, le normali delle maglie passano al filtro ottaedrico di meshoptimizer (8 bit, lo
// scarto è sotto il grado): il file scende di circa il 3%. Nei file con animazioni no, perché lo stesso filtro
// ridurrebbe a 12 bit gli spostamenti delle ossa (piedi che scivolano).
//
// È l'ULTIMO passo, dopo il 20 (comprimi.mjs): Blender, quantizza.py e tessiture_leggere.mjs non leggono le immagini
// KTX2. Per rifare un passo precedente su un file già passato di qui:
//   node ktx2.mjs M [parte-del-nome] --indietro     (le KTX2 tornano WebP, con il trascodificatore del gioco)
//   node comprimi.mjs M --apri [parte-del-nome]     (poi Blender, quantizza.py, …, e di nuovo i passi 19, 20 e 21)
// Ogni andata e ritorno perde un po' di qualità: se il file non è cambiato da allora, meglio riprendere dalla storia
// di git la versione di prima del passo 21 (il commit del D-78 in docs/nonna-ninetta/11_DECISIONI_APERTE.md).
//
// Serve il programma basisu 1.60 (Apache 2.0), da compilare una volta:
//   git clone --depth 1 --branch v1_60 https://github.com/BinomialLLC/basis_universal.git /tmp/basis
//   cmake -S /tmp/basis -B /tmp/basis/b -DCMAKE_BUILD_TYPE=Release && cmake --build /tmp/basis/b -j
// Uso (librerie come per tessiture_leggere.mjs):
//   GLTFT=/tmp/gltft BASISU=/tmp/basis/bin/basisu node ktx2.mjs M [parte-del-nome] [--prova | --indietro]
//   (M = apps/nonna-ninetta/assets/models; --prova scrive accanto un .ktx2-prova.glb e lascia stare l'originale)
import { statSync, mkdtempSync, writeFileSync, readFileSync, rmSync, renameSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir, cpus } from 'node:os';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { createRequire } from 'node:module';

const esegui = promisify(execFile);
const LIB = process.env.GLTFT, BASISU = process.env.BASISU;
const argomenti = process.argv.slice(2);
const PROVA = argomenti.includes('--prova');
const INDIETRO = argomenti.includes('--indietro');
const [M, parte = ''] = argomenti.filter((a) => !a.startsWith('--'));
if (!LIB || (!BASISU && !INDIETRO) || !M) { console.error('uso: GLTFT=… BASISU=…/basisu node ktx2.mjs cartella-dei-modelli [parte-del-nome] [--prova]'); process.exit(1); }
const richiedi = createRequire(join(LIB, 'package.json'));
const { NodeIO } = richiedi('@gltf-transform/core');
const { ALL_EXTENSIONS, KHRTextureBasisu, EXTMeshoptCompression } = richiedi('@gltf-transform/extensions');
const { listTextureSlots } = richiedi('@gltf-transform/functions');
const { MeshoptEncoder, MeshoptDecoder } = richiedi('meshoptimizer');
const sharp = richiedi('sharp');
await MeshoptDecoder.ready;
await MeshoptEncoder.ready;
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS)
  .registerDependencies({ 'meshopt.encoder': MeshoptEncoder, 'meshopt.decoder': MeshoptDecoder });

const Q_COLORE = Number(process.env.Q_COLORE || 128);
const Q_DATI = Number(process.env.Q_DATI || 96);
const PIU_MAX = Number(process.env.PIU_MAX || 2.5);
const PICCOLA = Number(process.env.PICCOLA || 256);
const Q_PICCOLE = Number(process.env.Q_PICCOLE || 64);
const COLORE = new Set(['baseColorTexture', 'emissiveTexture']);

function tipoDi(slot) {
  if (slot.includes('normalTexture')) return 'normale';
  if (slot.some((s) => COLORE.has(s))) return 'colore';
  return 'dati';
}

async function comprimi(img, tipo, larghezza, dir, nome) {
  const png = join(dir, nome + '.png'), out = join(dir, nome + '.ktx2');
  await sharp(Buffer.from(img)).png({ compressionLevel: 1 }).toFile(png);
  const q = tipo === 'colore' ? Q_COLORE : (larghezza <= PICCOLA ? Q_PICCOLE : Q_DATI);
  const a = ['-ktx2', '-mipmap', '-q', String(q), '-comp_level', '2', '-file', png, '-output_file', out];
  if (tipo === 'dati') a.unshift('-linear');
  await esegui(BASISU, a, { maxBuffer: 64 << 20 });
  return readFileSync(out);
}

// poche compressioni alla volta: basisu usa già più fili per immagine
async function aGruppi(lavori, n) {
  const fuori = []; let i = 0;
  await Promise.all(Array.from({ length: n }, async () => { while (i < lavori.length) { const k = i++; fuori[k] = await lavori[k](); } }));
  return fuori;
}

// --indietro: da KTX2 a WebP con lo stesso trascodificatore del gioco (lavoratore.js in un contesto finto, uscita RGBA)
const QUI = new URL('.', import.meta.url).pathname;
const LAV = join(QUI, '../../apps/nonna-ninetta/ktx2/');
async function trascodificatore() {
  const vm = await import('node:vm');
  const risposte = [];
  const ctx = { self: { postMessage: (m) => risposte.push(m) }, console, performance, TextDecoder, WebAssembly, Uint8Array, Uint32Array };
  vm.createContext(ctx);
  vm.runInContext(readFileSync(join(LAV, 'lavoratore.js'), 'utf8'), ctx);
  const w = readFileSync(join(LAV, 'trascodifica.wasm'));
  await ctx.self.onmessage({ data: { tipo: 'avvia', wasm: w.buffer.slice(w.byteOffset, w.byteOffset + w.byteLength), capacita: {} } });
  if (risposte.shift().tipo !== 'pronto') throw new Error('trascodifica.wasm non parte');
  return async (img) => {
    const b = img.buffer.slice(img.byteOffset, img.byteOffset + img.byteLength);
    await ctx.self.onmessage({ data: { tipo: 'trascodifica', id: 1, dati: b } });
    const r = risposte.shift();
    if (r.errore) throw new Error(r.errore);
    const x = r.risultato, l = x.livelli[0];
    return sharp(Buffer.from(l.dati.buffer, l.dati.byteOffset, l.dati.byteLength), { raw: { width: l.larghezza, height: l.altezza, channels: 4 } })
      .webp(x.alfa ? { quality: 92, alphaQuality: 100 } : { quality: 92 }).toBuffer();
  };
}
async function indietro() {
  const apri = await trascodificatore();
  const { EXTTextureWebP } = richiedi('@gltf-transform/extensions');
  for (const nome of (await import('node:fs')).readdirSync(M).filter((f) => f.endsWith('.glb') && !f.includes('.tmp.') && f.includes(parte)).sort()) {
    const file = join(M, nome), doc = await io.read(file);
    const tex = doc.getRoot().listTextures().filter((t) => t.getMimeType() === 'image/ktx2');
    if (!tex.length) { console.log(nome.padEnd(32), 'niente da fare'); continue; }
    for (const t of tex) {
      t.setImage(new Uint8Array(await apri(t.getImage()))).setMimeType('image/webp');
      if (t.getURI()) t.setURI(t.getURI().replace(/\.ktx2$/i, '.webp'));
    }
    doc.getRoot().listExtensionsUsed().find((e) => e.extensionName === 'KHR_texture_basisu')?.dispose();
    doc.createExtension(EXTTextureWebP).setRequired(true);
    const extras = { ...(doc.getRoot().getAsset().extras || {}) }; delete extras.ktx2_filtro;
    doc.getRoot().getAsset().extras = extras;
    await io.write(file.replace(/\.glb$/, '.tmp.glb'), doc);
    renameSync(file.replace(/\.glb$/, '.tmp.glb'), file);
    console.log(nome.padEnd(32), tex.length, 'immagini tornate WebP');
  }
}
if (INDIETRO) { await indietro(); process.exit(0); }

const MB = (b) => (b / 1048576).toFixed(2) + ' MB';
const tot = { prima: 0, dopo: 0 };
for (const nome of (await import('node:fs')).readdirSync(M).filter((f) => f.endsWith('.glb') && !f.includes('.tmp.') && !f.includes('-prova') && f.includes(parte)).sort()) {
  const file = join(M, nome), peso = statSync(file).size;
  const doc = await io.read(file);
  const tex = doc.getRoot().listTextures().filter((t) => t.getMimeType() !== 'image/ktx2' && t.getImage()
    && tipoDi(listTextureSlots(t)) !== 'normale');
  const meshopt = doc.getRoot().listExtensionsUsed().find((e) => e.extensionName === 'EXT_meshopt_compression');
  // il metodo FILTER non si legge dal file: il segno asset.extras.ktx2_filtro dice che è già stato applicato
  const extras = doc.getRoot().getAsset().extras || {};
  const usaFiltro = meshopt && !doc.getRoot().listAnimations().length;
  const nuovoFiltro = usaFiltro && !extras.ktx2_filtro;
  if (!tex.length && !nuovoFiltro) { console.log(nome.padEnd(32), 'niente da fare'); continue; }
  if (usaFiltro) {
    meshopt.setEncoderOptions({ method: EXTMeshoptCompression.EncoderMethod.FILTER });
    doc.getRoot().getAsset().extras = { ...extras, ktx2_filtro: true };
  }
  const dir = mkdtempSync(join(tmpdir(), 'ktx2-'));
  const conti = {};
  const lavori = tex.map((t, k) => async () => {
    const slot = listTextureSlots(t), tipo = tipoDi(slot);
    const img = t.getImage(), [w] = t.getSize() || [0];
    const ktx = await comprimi(img, tipo, w, dir, 't' + k);
    const c = conti[tipo] || (conti[tipo] = { n: 0, prima: 0, dopo: 0, tenute: 0 });
    c.n++; c.prima += img.byteLength;
    if (process.env.DETTAGLI) console.log('  ', tipo.padEnd(8), String(w).padStart(5), (t.getName() || '').slice(0, 28).padEnd(28), (img.byteLength / 1024).toFixed(0).padStart(6), 'KB →', (ktx.byteLength / 1024).toFixed(0).padStart(6), 'KB');
    if (ktx.byteLength > img.byteLength * PIU_MAX) { c.tenute++; c.dopo += img.byteLength; return; }
    c.dopo += ktx.byteLength;
    t.setImage(new Uint8Array(ktx)).setMimeType('image/ktx2');
    if (t.getURI()) t.setURI(t.getURI().replace(/\.[a-z0-9]+$/i, '.ktx2'));
  });
  await aGruppi(lavori, Math.max(1, Math.min(4, Math.floor(cpus().length / 2))));
  rmSync(dir, { recursive: true, force: true });
  if (doc.getRoot().listTextures().some((t) => t.getMimeType() === 'image/ktx2')) doc.createExtension(KHRTextureBasisu).setRequired(true);
  // WebP rimaste? se no l'estensione delle WebP non serve più
  const webp = doc.getRoot().listExtensionsUsed().find((e) => e.extensionName === 'EXT_texture_webp');
  if (webp && !doc.getRoot().listTextures().some((t) => t.getMimeType() === 'image/webp')) webp.dispose();
  const dest = PROVA ? file.replace(/\.glb$/, '-prova.glb') : file.replace(/\.glb$/, '.tmp.glb');
  await io.write(dest, doc);
  const nuovo = statSync(dest).size;
  if (!PROVA) renameSync(dest, file);
  tot.prima += peso; tot.dopo += nuovo;
  const r = Object.entries(conti).map(([k, c]) => `${k} ${c.n}: ${MB(c.prima)} → ${MB(c.dopo)}${c.tenute ? ` (${c.tenute} restano WebP)` : ''}`).join(' · ');
  console.log(nome.padEnd(32), MB(peso), '→', MB(nuovo), ' ', r);
}
console.log('totale'.padEnd(32), MB(tot.prima), '→', MB(tot.dopo));
