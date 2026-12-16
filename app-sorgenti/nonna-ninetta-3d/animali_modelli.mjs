// 11b · Il cane del piazzale da un modello già fatto (B3, D-91). 11d · Il gatto e 11e · il gallo, uguali (D-95).
//
// Al posto del corpo disegnato da `animali.py` (passo 11) il cane viene da uno Shiba Inu di Quaternius, CC0 (autore e
// indirizzo in apps/nonna-ninetta/assets/models/CREDITS.md):  sorgenti/animali/shiba.glb  ->  cane.glb.
// Dal 16/12/2026 (D-95, Davide vuole «gatti carini e un gallo») anche il gatto (11d: gatto Quaternius 2022, CC0,
// `sorgenti/animali/gatto.glb`) e il gallo (11e: gallo di CDmir, CC0, `sorgenti/animali/gallo.glb`, convertito da
// .blend con Blender 5.3) vengono da modelli già fatti. Gallina e pulcino restano quelli di `animali.py`.
//
// Che cosa fa, perché `mondo.js` apra il file come gli altri (nomi dei clip, delle ossa e dei materiali sono quelli di
// animali.py; nessun cambio al codice del gioco):
//   - la misura: il modello del cane è in unità da 100 (nodi dell'armatura e della maglia a scala 100, vertici di
//     centesimi) e grande 4 volte il vero. Si «cuoce» la scala 0,24: vertici, ossa, clip e matrici inverse in metri veri,
//     nodi a scala 1 (lungo 0,95 m e alto 0,74 con le orecchie, come il cane disegnato). Il gatto è nelle stesse unità;
//     il gallo è in unità di Blender (12 di altezza) con l'armatura a scala 1: stessa cottura, K = scala dell'armatura
//     per la scala voluta (0,064 = alto 0,775 m con la cresta come il gallo disegnato; il gioco lo porta a 0,68);
//   - i clip: tolti i doppioni «AnimalArmature|…» e quelli che il gioco non usa, rinominati `<specie>_<nome>` (il gioco
//     taglia il nome fino al primo «_»): cane `cammina` (Walk), `sdraiato` (Idle_2_HeadLow: a testa bassa, nel modello non
//     c'è un cane steso) e `scodinzola`, ricavato dal clip Idle aggiungendo alla coda un'oscillazione di 10-22 gradi
//     attorno all'asse che punta in avanti (la coda va a destra e a sinistra), 3 colpi al secondo;
//     gatto `dorme`, che non c'è nel modello: il clip Death (un gatto che si ribalta) fermo sull'ultimo fotogramma per
//     2 secondi (`tieni`), cioè la posa distesa; gallo `cammina` (Walking), `becca` (Pecking.001, un ciclo di 1 s che
//     parte e finisce in piedi) e `ferma` (Standing, una posa sola e 0 secondi: fermo per 3 secondi, perché un clip di
//     durata 0 fa dividere per zero il mixer di three). Il gallo ha anche Idle (62 s), Idle1, Idle2, Screaming e Dying:
//     tolti, Idle e Idle2 da soli pesavano più del resto;
//   - le ossa degli aiuti dell'animatore (PoleTarget del cane, IK-… del gallo) senza peso sui vertici si tolgono dallo scheletro;
//   - il materiale principale si chiama «pelo» (il gioco lo tinge) e viene per primo; metallo tolto e colori del pelo più chiari;
//   - l'osso della testa si chiama «testa» (il gioco lo gira verso la nonna);
//   - le coordinate di tessitura si tolgono, salvo quelle del materiale con la tessitura (il gallo: 1024 px in JPEG
//     diventano 512 in WebP, `EXT_texture_webp` come per gli altri file del gioco).
//
// Dopo questo passo, come per ogni GLB: `node comprimi.mjs M` (passo 20; non `quantizza.py`, gli attributi vengono
// interleaved). Il passo 21 (KTX2) non serve al cane e al gatto, che non hanno immagini; il gallo ha una sola immagine
// da 512 px e resta in WebP (nella prima versione `basisu` non c'era).
//
// Uso (Node 18+; librerie come per leggere.mjs, più sharp):
//   GLTFT=/tmp/gltft node animali_modelli.mjs M [specie ...]     (M = apps/nonna-ninetta/assets/models; senza specie: tutte)
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { createRequire } from 'node:module';

const LIB = process.env.GLTFT;
const M = process.argv[2];
if (!LIB || !M) { console.error('uso: GLTFT=cartella-con-le-librerie node animali_modelli.mjs cartella-dei-modelli [specie ...]'); process.exit(1); }
const carica = p => import(pathToFileURL(join(LIB, 'node_modules', p)).href);
const { NodeIO } = await carica('@gltf-transform/core/dist/index.js');
const { prune, dedup } = await carica('@gltf-transform/functions/dist/index.js');
const { EXTTextureWebP } = await carica('@gltf-transform/extensions/dist/index.js');
const sharp = createRequire(join(LIB, 'package.json'))('sharp');
const QUI = dirname(fileURLToPath(import.meta.url));
const SORG = join(QUI, 'sorgenti', 'animali');

/* ---------- le specie ---------- */
// scala: dal modello al metro vero (lungo 3,95 nel modello, il cane disegnato misurava 0,96 m)
// clip: nome nel modello -> nome nel gioco (vale anche l'ordine); i clip «da» si ricavano da un altro (vedi sotto)
const SPECIE = {
  cane: {
    src: 'shiba.glb', scala: 0.24,
    materiali: { Main: 'pelo', Main_Light: 'pelo_chiaro', Black: 'tartufo', Eyes_White: 'occhio_bianco', Eyes_Pupil: 'occhio', Eyes_Black: 'occhio_nero' },
    // colori più chiari del modello (0,25 0,13 0,04: nel piazzale sotto la pioggia sembrava nero) in lineare
    colori: { Main: [0.52, 0.25, 0.08, 1], Main_Light: [0.62, 0.55, 0.42, 1] },
    ossa: { Head: 'testa' },
    clip: { Walk: 'cammina', Idle_2_HeadLow: 'sdraiato' },
    nuovi: [{ nome: 'scodinzola', da: 'Idle', coda: { ossa: ['Tail1', 'Tail2', 'Tail3'], gradi: [10, 16, 22], giri: 10 } }],
  },
  // 11d · il gatto (Quaternius 2022: una palla di pelo tigrata con la testa grande, 4 ossa). Alto 0,3 m disteso.
  gatto: {
    src: 'gatto.glb', scala: 0.17,
    materiali: { Cat_Main: 'pelo', Cat_Secondary: 'pelo_righe', Ears: 'orecchie', Eye_White: 'occhio_bianco', Eye_Black: 'occhio' },
    ossa: { Head: 'testa' },
    clip: {},
    nuovi: [{ nome: 'dorme', da: 'Death', tieni: 2 }],
    // misurato con la pelle applicata al clip `dorme`: la palla affonda di 3,8 cm sotto lo zero e sta 7,5 cm dietro il
    // centro; così appoggia sul gradino (o sul muretto) col centro sul punto in cui sta il gatto
    sposta: [0, 0.038, 0.075],
  },
  // 11e · il gallo (CDmir, 46 ossa e 12 clip nel .blend; qui 41 ossa e 3 clip). 12,08 unità di altezza -> 0,775 m.
  gallo: {
    src: 'gallo.glb', scala: 0.775 / 12.0844,
    materiali: { RoosterBody: 'pelo', RoosterEyes: 'occhio' },
    ossa: { Skull: 'testa' },
    tessitura: 512,
    clip: { Walking: 'cammina', 'Pecking.001': 'becca' },
    nuovi: [{ nome: 'ferma', da: 'Standing', tieni: 3 }],
  },
};

/* ---------- matematica minima (matrici 4x4 a colonne, come glTF) ---------- */
const inverti = m => {
  const a = m, o = new Array(16), [a00, a01, a02, a03, a10, a11, a12, a13, a20, a21, a22, a23, a30, a31, a32, a33] = a;
  const b00 = a00 * a11 - a01 * a10, b01 = a00 * a12 - a02 * a10, b02 = a00 * a13 - a03 * a10, b03 = a01 * a12 - a02 * a11,
    b04 = a01 * a13 - a03 * a11, b05 = a02 * a13 - a03 * a12, b06 = a20 * a31 - a21 * a30, b07 = a20 * a32 - a22 * a30,
    b08 = a20 * a33 - a23 * a30, b09 = a21 * a32 - a22 * a31, b10 = a21 * a33 - a23 * a31, b11 = a22 * a33 - a23 * a32;
  const det = b00 * b11 - b01 * b10 + b02 * b09 + b03 * b08 - b04 * b07 + b05 * b06;
  if (!det) throw new Error('matrice non invertibile');
  const d = 1 / det;
  o[0] = (a11 * b11 - a12 * b10 + a13 * b09) * d; o[1] = (a02 * b10 - a01 * b11 - a03 * b09) * d; o[2] = (a31 * b05 - a32 * b04 + a33 * b03) * d; o[3] = (a22 * b04 - a21 * b05 - a23 * b03) * d;
  o[4] = (a12 * b08 - a10 * b11 - a13 * b07) * d; o[5] = (a00 * b11 - a02 * b08 + a03 * b07) * d; o[6] = (a32 * b02 - a30 * b05 - a33 * b01) * d; o[7] = (a20 * b05 - a22 * b02 + a23 * b01) * d;
  o[8] = (a10 * b10 - a11 * b08 + a13 * b06) * d; o[9] = (a01 * b08 - a00 * b10 - a03 * b06) * d; o[10] = (a30 * b04 - a31 * b02 + a33 * b00) * d; o[11] = (a21 * b02 - a20 * b04 - a23 * b00) * d;
  o[12] = (a11 * b07 - a10 * b09 - a12 * b06) * d; o[13] = (a00 * b09 - a01 * b07 + a02 * b06) * d; o[14] = (a31 * b01 - a30 * b03 - a32 * b00) * d; o[15] = (a20 * b03 - a21 * b01 + a22 * b00) * d;
  return o;
};
const quatMul = (a, b) => [
  a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1], a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
  a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3], a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]];
const quatAsse = (asse, ang) => { const s = Math.sin(ang / 2); return [asse[0] * s, asse[1] * s, asse[2] * s, Math.cos(ang / 2)] };
const quatRuota = (q, v) => { // q * v * q^-1
  const [x, y, z, w] = q, [vx, vy, vz] = v;
  const tx = 2 * (y * vz - z * vy), ty = 2 * (z * vx - x * vz), tz = 2 * (x * vy - y * vx);
  return [vx + w * tx + y * tz - z * ty, vy + w * ty + z * tx - x * tz, vz + w * tz + x * ty - y * tx];
};
const quatConiuga = q => [-q[0], -q[1], -q[2], q[3]];

const io = new NodeIO();
// un clip da buttare porta via anche i suoi campioni (senza, i dati restano nel file)
const elimina = a => { for (const c of a.listChannels()) c.dispose(); for (const s of a.listSamplers()) s.dispose(); a.dispose() };
const AIUTI = /^(IK|Pole|FF)/;
const gradi = g => g * Math.PI / 180;

async function fai(nome, S) {
  const doc = await io.read(join(SORG, S.src));
  const radice = doc.getRoot(), buf = radice.listBuffers()[0];
  const pelle = radice.listSkins()[0];

  // 1. i clip che servono, col nome del gioco; gli altri e i doppioni «AnimalArmature|…» via
  const base = n => n.replace(/^(AnimalArmature\||CharacterArmature\|)+/, '');
  const clip = {};
  const nomi = new Set(radice.listAnimations().map(a => a.getName()));
  for (const a of radice.listAnimations()) {
    const b = base(a.getName());
    if (b !== a.getName() && nomi.has(b)) elimina(a);   // il doppione con prefisso (lo Shiba li ha tutti due)
    else { a.setName(b); clip[b] = a }
  }
  for (const a of radice.listAnimations()) {
    const da = a.getName();
    if (S.clip && S.clip[da]) a.setName(nome + '_' + S.clip[da]);
    else if (!(S.nuovi || []).some(n => n.da === da)) elimina(a);
  }
  for (const k of [...Object.keys(S.clip || {}), ...(S.nuovi || []).map(n => n.da)]) if (!clip[k]) throw new Error('clip mancante nel modello: ' + k);
  // (il clip da cui nasce un clip nuovo resta finché non è nato)

  // 2. via le ossa degli aiuti, se nessun vertice le usa
  const giunti = pelle.listJoints();
  const usati = new Set();
  for (const m of radice.listMeshes()) for (const p of m.listPrimitives()) {
    const J = p.getAttribute('JOINTS_0').getArray(), W = p.getAttribute('WEIGHTS_0').getArray();
    for (let i = 0; i < J.length; i++) if (W[i] > 0) usati.add(J[i]);
  }
  const tolti = new Set();
  giunti.forEach((g, i) => { if (AIUTI.test(g.getName()) && !usati.has(i)) tolti.add(g) });
  for (const a of radice.listAnimations()) for (const c of a.listChannels()) if (tolti.has(c.getTargetNode())) { const s = c.getSampler(); c.dispose(); s.dispose() }

  // 3. i clip nuovi (prima della cottura: le ossa sono ancora nelle unità del modello)
  for (const N of S.nuovi || []) {
    const origine = clip[N.da];
    if (N.tieni) tieni(doc, origine, nome + '_' + N.nome, N.tieni);
    else scodinzolio(doc, origine, nome + '_' + N.nome, N.coda);
  }
  for (const a of radice.listAnimations()) {
    const da = a.getName();
    if ((S.nuovi || []).some(n => n.da === da && !(S.clip && S.clip[da]))) elimina(a);   // il clip di partenza non serve più
  }

  // 4. la cottura della scala: vertici, nodi e matrici inverse in metri veri
  const armatura = giunti[0].getParentNode();
  const sk0 = armatura.getScale()[0];               // 100 per il cane e il gatto, 1 per il gallo
  const K = sk0 * S.scala;                          // il 100 dei nodi dell'armatura e della maglia, più la scala voluta
  for (const nodoMaglia of radice.listNodes().filter(n => n.getMesh())) {
    const Mm = nodoMaglia.getWorldMatrix();
    const lin = [Mm[0], Mm[1], Mm[2], Mm[4], Mm[5], Mm[6], Mm[8], Mm[9], Mm[10]];
    // la rotazione pura della maglia (senza la scala 100): serve alle normali
    const rotMaglia = nodoMaglia.getWorldRotation();
    for (const p of nodoMaglia.getMesh().listPrimitives()) {
      const P = p.getAttribute('POSITION'), V = P.getArray(), Nn = p.getAttribute('NORMAL').getArray();
      for (let i = 0; i < V.length; i += 3) {
        const x = V[i], y = V[i + 1], z = V[i + 2];
        V[i] = (lin[0] * x + lin[3] * y + lin[6] * z + Mm[12]) * S.scala;
        V[i + 1] = (lin[1] * x + lin[4] * y + lin[7] * z + Mm[13]) * S.scala;
        V[i + 2] = (lin[2] * x + lin[5] * y + lin[8] * z + Mm[14]) * S.scala;
        const n = quatRuota(rotMaglia, [Nn[i], Nn[i + 1], Nn[i + 2]]); Nn[i] = n[0]; Nn[i + 1] = n[1]; Nn[i + 2] = n[2];
      }
      P.setArray(V); p.getAttribute('NORMAL').setArray(Nn);
      // le coordinate di tessitura restano solo al materiale che ha la tessitura (e solo le prime)
      const conTex = S.tessitura && p.getMaterial() && p.getMaterial().getBaseColorTexture();
      for (const sem of p.listSemantics()) if (/^TEXCOORD_/.test(sem) && !(conTex && sem === 'TEXCOORD_0')) p.setAttribute(sem, null);
    }
    nodoMaglia.setTranslation([0, 0, 0]).setRotation([0, 0, 0, 1]).setScale([1, 1, 1]);
  }
  // l'armatura: scala 1, spostamento in scala; ogni osso dentro porta il 100 e la scala voluta nella sua traslazione
  const tA = armatura.getTranslation();
  armatura.setScale([1, 1, 1]).setTranslation(tA.map(v => v * sk0 * S.scala));
  const sotto = []; const visita = n => { for (const c of n.listChildren()) { sotto.push(c); visita(c) } };
  visita(armatura);
  for (const n of sotto) n.setTranslation(n.getTranslation().map(v => v * K));
  const scalati = new Set();   // un'uscita condivisa da più clip si scala una volta sola
  for (const a of radice.listAnimations()) for (const c of a.listChannels()) if (c.getTargetPath() === 'translation') {
    const o = c.getSampler().getOutput(); if (scalati.has(o)) continue; scalati.add(o);
    const A = o.getArray(); for (let i = 0; i < A.length; i++) A[i] *= K; o.setArray(A);
  }
  // via gli aiuti dall'armatura (solo quelli senza figli che servono): le ossa tolte devono essere in coda, per JOINTS_0
  if (tolti.size && !pelle.listJoints().slice(-tolti.size).every(g => tolti.has(g))) throw new Error('ossa tolte non in coda: rimappare JOINTS_0');
  for (const g of tolti) g.dispose();
  const resto = pelle.listJoints().filter(g => !tolti.has(g));
  for (const g of tolti) pelle.removeJoint(g);
  // le matrici inverse nuove: l'inversa della posa di riposo vera
  const ibm = new Float32Array(resto.length * 16);
  resto.forEach((g, i) => ibm.set(inverti(g.getWorldMatrix()), i * 16));
  const acc = pelle.getInverseBindMatrices(); acc.setArray(ibm);
  // dopo le matrici: lo spostamento (di tutta la bestia, nella posa di cui serve il piede) non entra nella posa di riposo
  if (S.sposta) armatura.setTranslation(armatura.getTranslation().map((v, i) => v + S.sposta[i]));

  // 5. i nomi: materiali e ossa
  for (const m of radice.listMaterials()) {
    const nuovo = S.materiali[m.getName()];
    // senza mappa dell'ambiente il metallo (0,4 nel modello) si vede solo come buio: il pelo è opaco
    m.setMetallicFactor(0).setRoughnessFactor(0.85);
    const c = S.colori && S.colori[m.getName()]; if (c) m.setBaseColorFactor(c);
    if (nuovo) m.setName(nuovo);
  }
  for (const n of radice.listNodes()) if (S.ossa && S.ossa[n.getName()]) n.setName(S.ossa[n.getName()]);
  if (S.tessitura) {
    io.registerExtensions([EXTTextureWebP]); doc.createExtension(EXTTextureWebP).setRequired(true);
    for (const t of radice.listTextures()) {
      const sz = t.getSize(); if (sz && sz[0] !== sz[1]) throw new Error('tessitura non quadrata: ' + sz.join('x'));
      const out = await sharp(Buffer.from(t.getImage())).resize(S.tessitura, S.tessitura, { kernel: 'lanczos3' }).removeAlpha().webp({ quality: 86, effort: 6 }).toBuffer();
      t.setImage(new Uint8Array(out)).setMimeType('image/webp');
    }
  }
  radice.listScenes()[0].setName(nome);
  doc.getRoot().listNodes().find(n => n.getName() === 'RootNode')?.setName(nome);

  await doc.transform(prune({ keepLeaves: false }), dedup());
  for (const ac of radice.listAccessors()) if (ac.listParents().every(p => p.propertyType === 'Root')) ac.dispose();
  const fuori = join(M, nome + '.glb');
  await io.write(fuori, doc);
  const tri = radice.listMeshes().flatMap(m => m.listPrimitives()).reduce((s, p) => s + p.getIndices().getCount() / 3, 0);
  console.log(nome, '->', fuori, ' triangoli', tri, ' ossa', resto.length, ' clip', radice.listAnimations().map(a => a.getName()).join(','));
}

/* ---------- i clip ricavati ---------- */
// copia un clip con un nome nuovo (stessi campioni)
function copia(doc, a, nome) {
  const nuovo = doc.createAnimation(nome), buf = doc.getRoot().listBuffers()[0];
  const ingressi = new Map(), uscite = new Map();
  for (const c of a.listChannels()) {
    const s = c.getSampler();
    if (!ingressi.has(s.getInput())) ingressi.set(s.getInput(), doc.createAccessor().setType('SCALAR').setArray(s.getInput().getArray().slice()).setBuffer(buf));
    const o = doc.createAccessor().setType(s.getOutput().getType()).setArray(s.getOutput().getArray().slice()).setBuffer(buf);
    const ns = doc.createAnimationSampler().setInput(ingressi.get(s.getInput())).setOutput(o).setInterpolation(s.getInterpolation());
    nuovo.addSampler(ns);
    nuovo.addChannel(doc.createAnimationChannel().setTargetNode(c.getTargetNode()).setTargetPath(c.getTargetPath()).setSampler(ns));
  }
  return nuovo;
}
// un clip che tiene fermo per «secondi» l'ultimo fotogramma di un altro (la posa distesa di Death, la posa sola di
// Standing, che dura 0 s)
function tieni(doc, origine, nome, secondi) {
  const nuovo = doc.createAnimation(nome), buf = doc.getRoot().listBuffers()[0];
  const tempi = doc.createAccessor().setType('SCALAR').setArray(new Float32Array([0, secondi])).setBuffer(buf);
  for (const c of origine.listChannels()) {
    const o = c.getSampler().getOutput(), A = o.getArray(), ultimo = Array.from(A.slice(A.length - o.getElementSize()));
    const uscita = doc.createAccessor().setType(o.getType()).setArray(new Float32Array([...ultimo, ...ultimo])).setBuffer(buf);
    const s = doc.createAnimationSampler().setInput(tempi).setOutput(uscita).setInterpolation('LINEAR');
    nuovo.addSampler(s);
    nuovo.addChannel(doc.createAnimationChannel().setTargetNode(c.getTargetNode()).setTargetPath(c.getTargetPath()).setSampler(s));
  }
  return nuovo;
}
// aggiunge a un'osso una rotazione sinusoidale attorno al suo asse locale più vicino a «asse del mondo»
// (si compone con quella del clip, se c'è; se non c'è parte dalla posa di riposo)
function oscilla(doc, a, osso, asse, ampiezzaRad, giri, fase = 0) {
  const buf = doc.getRoot().listBuffers()[0];
  let canale = a.listChannels().find(c => c.getTargetNode() === osso && c.getTargetPath() === 'rotation');
  const tempi = a.listChannels()[0].getSampler().getInput();
  const T = tempi.getArray(), durata = T[T.length - 1];
  if (!canale) {
    const o = doc.createAccessor().setType('VEC4').setBuffer(buf).setArray(new Float32Array(T.length * 4).map((_, i) => osso.getRotation()[i % 4]));
    const s = doc.createAnimationSampler().setInput(tempi).setOutput(o).setInterpolation('LINEAR');
    a.addSampler(s);
    canale = doc.createAnimationChannel().setTargetNode(osso).setTargetPath('rotation').setSampler(s); a.addChannel(canale);
  }
  const o = canale.getSampler().getOutput(), R = o.getArray(), Ti = canale.getSampler().getInput().getArray();
  for (let i = 0; i < Ti.length; i++) {
    const q = quatMul([R[i * 4], R[i * 4 + 1], R[i * 4 + 2], R[i * 4 + 3]], quatAsse(asse, ampiezzaRad * Math.sin(2 * Math.PI * giri * Ti[i] / durata + fase)));
    R.set(q, i * 4);
  }
  o.setArray(R);
}
// l'asse locale dell'osso che nel mondo (a riposo) punta di più in avanti (+Z): la coda gira attorno a quello e
// va a destra e a sinistra
function asseAvanti(osso) {
  const q = osso.getWorldRotation(), best = { v: -1 };
  for (const e of [[1, 0, 0], [0, 1, 0], [0, 0, 1]]) { const w = quatRuota(q, e); const d = Math.abs(w[2]); if (d > best.v) { best.v = d; best.e = e; best.s = Math.sign(w[2]) } }
  return best.e.map(x => x * best.s);
}
function scodinzolio(doc, origine, nome, C) {
  const a = copia(doc, origine, nome), per = new Map(doc.getRoot().listNodes().map(n => [n.getName(), n]));
  C.ossa.forEach((o, i) => oscilla(doc, a, per.get(o), asseAvanti(per.get(o)), gradi(C.gradi[i]), C.giri));
  return a;
}
for (const nome of process.argv.slice(3).length ? process.argv.slice(3) : Object.keys(SPECIE)) {
  if (!SPECIE[nome]) { console.error('specie sconosciuta:', nome); process.exit(1) }
  await fai(nome, SPECIE[nome]);
}
