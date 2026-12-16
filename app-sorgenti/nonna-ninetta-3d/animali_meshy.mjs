// 11c · Gli animali da cortile dai modelli Meshy di Davide (blocco «animali Meshy», 16/12/2026).
//
// Meshy è il «mondo» della nonna (masseria, interni, la nonna stessa): le bestie disegnate da animali.py (passo 11) erano
// fuori stile. Qui gallina e pulcino ripartono da due GLB che Davide ha già generato nel suo account Meshy (non vengono
// da una libreria pubblica, vedi CREDITS.md); gatti e gallo non hanno ancora un file Meshy e restano quelli di animali.py.
//
//   Meshy_AI_chicken_model_…_animate.glb   gallina   3.016 triangoli, 57 ossa (SmartRig di Meshy), NESSUN clip
//                                                    -> gallina.glb  (clip nuovi: cammina, becca, ferma, ricavati dalle ossa)
//   <pulcino cotto da animali_meshy_cuoci.py>        pulcino  statico (4,2 milioni di triangoli, 158 MB): il passo 11c-a
//                                                    (Blender) lo semplifica e ne cuoce la tessitura, qui gli si dà lo
//                                                    scheletro e i clip  -> pulcino.glb
//
// Perché questi file e non altri (verdetto del 16/12/2026):
//   - la gallina «animate» ha già le ossa (zampe, collo, testa, coda), solo i clip mancano: si scrivono qui, girando le
//     ossa attorno agli assi del mondo (come i clip nuovi di animali_modelli.mjs);
//   - la Golden Hen (230 mila triangoli) e il Golden Chick (4,2 milioni) sono statici: niente ossa, niente clip. Il pulcino
//     si salva con uno scheletro a mano (peso per zone), la Golden Hen no (due galline Meshy diverse non servono: il
//     gioco ne apre una per specie e le tinge);
//   - il cocker (3,5 milioni di triangoli, steso) non regge la riduzione automatica (vedi animali_meshy_cuoci.py): il cane resta
//     lo Shiba del passo 11b; gatti e gallo aspettano un file Meshy.
//
// Che cosa fa, perché `mondo.js` apra il file come gli altri (nomi dei clip, delle ossa e dei materiali sono quelli di
// animali.py; il codice del gioco non cambia):
//   - la misura: la gallina Meshy è alta 1,7 unità col codino; si «cuoce» la scala (0,48 m come la gallina disegnata):
//     vertici, ossa e matrici inverse in metri veri, nodi a scala 1; avanti resta +Z;
//   - i clip `<specie>_<nome>` (il gioco taglia il nome al primo «_»): cammina, becca, ferma;
//   - il materiale si chiama «pelo» (il gioco lo tinge), metallo tolto: il pelo è opaco; le tessiture scendono a 512 px
//     (colore, WebP) e le normali e la ruvidità/metallo si tolgono (le bestie sono piccole e il passo 21 non le prende);
//   - le ossa prendono i nomi del gioco (radice, collo, testa, coda, gamba_L/R, piede_L/R).
//
// Dopo questo passo: `node comprimi.mjs M gallina` e `node comprimi.mjs M pulcino` (passo 20; niente quantizza.py: gli
// attributi vengono interleaved). Il passo 21 (KTX2) non serve: 512 px in WebP.
//
// Uso (Node 18+; librerie come per leggere.mjs, più sharp):
//   GLTFT=/tmp/gltft node animali_meshy.mjs M CARTELLA-MESHY LAV [specie ...]
//     M = apps/nonna-ninetta/assets/models, CARTELLA-MESHY = «MODELILI 3D NINETTA» (i file originali non si toccano),
//     LAV = dove animali_meshy_cuoci.py (11c-a) ha messo pulcino-cotto.glb
import { join } from 'node:path';
import { createRequire } from 'node:module';
import { pathToFileURL } from 'node:url';

const LIB = process.env.GLTFT;
const [M, ORIG, LAV, ...SOLO] = process.argv.slice(2);
if (!LIB || !M || !ORIG || !LAV) { console.error('uso: GLTFT=cartella-con-le-librerie node animali_meshy.mjs cartella-dei-modelli cartella-meshy LAV [specie ...]'); process.exit(1); }
const carica = p => import(pathToFileURL(join(LIB, 'node_modules', p)).href);
const { NodeIO } = await carica('@gltf-transform/core/dist/index.js');
const { ALL_EXTENSIONS } = await carica('@gltf-transform/extensions/dist/index.js');
const { prune, dedup, listTextureSlots, fitWithin } = await carica('@gltf-transform/functions/dist/index.js');
const sharp = createRequire(join(LIB, 'package.json'))('sharp');

/* ---------- le specie ---------- */
// scala: dal modello al metro vero; tinta: colore del materiale (se serve); tessitura: lato massimo del colore
const SPECIE = {
  gallina: {
    src: 'Meshy_AI_chicken_model_20261018_animate.glb', tipo: 'ossa', scala: 0.48 / 1.7, tessitura: 512,
    // senza tessitura: la tinta del gioco (bianca, rossa) fa il colore, come le altre galline (D-94, scelta del coordinatore)
    senzaColore: true,
    // nomi di gioco delle ossa di Meshy (Bone_NNN: nessun nome utile)
    ossa: { Bone_000: 'radice', Bone_022: 'corpo', Bone_019: 'collo', Bone_015: 'testa', Bone_001: 'coda', Bone_009: 'gamba_R', Bone_014: 'gamba_L', Bone_005: 'piede_R', Bone_010: 'piede_L' },
  },
  // pulcino: 0,13 m, muso a +Z, piedi su y = 0 (animali_meshy_cuoci.py); ossa e pesi per zone, qui sotto
  pulcino: { src: 'pulcino-cotto.glb', tipo: 'statico', tessitura: 512, rig: 'pulcino' },
};

/* ---------- matematica minima (matrici 4x4 a colonne, come glTF; quaternioni [x,y,z,w]) ---------- */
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
const qMul = (a, b) => [
  a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1], a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
  a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3], a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]];
const qAsse = (asse, ang) => { const s = Math.sin(ang / 2); return [asse[0] * s, asse[1] * s, asse[2] * s, Math.cos(ang / 2)] };
const qConiuga = q => [-q[0], -q[1], -q[2], q[3]];
const X = [1, 0, 0], Y = [0, 1, 0], Z = [0, 0, 1];

const io = new NodeIO().registerExtensions(ALL_EXTENSIONS);

/* ---------- i clip ---------- */
// Un clip è una funzione u (0..1, ciclo) -> { osso: { r: [[asse del mondo, angolo], …], p: [dx, dy, dz] } }.
// La rotazione di un osso è un giro attorno a un asse del MONDO (X = destra-sinistra, Y = su, Z = avanti), applicato in
// più al riposo: nello spazio del genitore diventa  q⁻¹(riposo del genitore) · giro · q(riposo del genitore) · riposo locale.
// I giri sono relativi al genitore (si sommano lungo la catena, come le ossa di un animatore).
function scriviClip(doc, nome, durata, passi, ossaPerNome, f) {
  const buf = doc.getRoot().listBuffers()[0], anim = doc.createAnimation(nome);
  const tempi = new Float32Array(passi + 1).map((_, i) => durata * i / passi);
  const ingresso = doc.createAccessor().setType('SCALAR').setArray(tempi).setBuffer(buf);
  const campioni = Array.from({ length: passi + 1 }, (_, i) => f((i % passi) / passi));   // l'ultimo è uguale al primo: il ciclo chiude
  const usati = new Set(); campioni.forEach(c => Object.keys(c).forEach(k => usati.add(k)));
  for (const k of usati) {
    const osso = ossaPerNome[k]; if (!osso) throw new Error('osso mancante nel clip ' + nome + ': ' + k);
    const Wp = osso.getParentNode() ? osso.getParentNode().getWorldRotation() : [0, 0, 0, 1], riposo = osso.getRotation();
    const rot = new Float32Array((passi + 1) * 4);
    campioni.forEach((c, i) => {
      let D = [0, 0, 0, 1];
      for (const [asse, ang] of (c[k] && c[k].r) || []) D = qMul(D, qAsse(asse, ang));
      rot.set(qMul(qConiuga(Wp), qMul(D, qMul(Wp, riposo))), i * 4);
    });
    const u = doc.createAccessor().setType('VEC4').setArray(rot).setBuffer(buf);
    const s = doc.createAnimationSampler().setInput(ingresso).setOutput(u).setInterpolation('LINEAR');
    anim.addSampler(s); anim.addChannel(doc.createAnimationChannel().setTargetNode(osso).setTargetPath('rotation').setSampler(s));
    if (campioni.some(c => c[k] && c[k].s)) {            // s: scala in più (respiro), 1 = riposo
      const s0 = osso.getScale(), sc = new Float32Array((passi + 1) * 3);
      campioni.forEach((c, i) => { const m = (c[k] && c[k].s) || [1, 1, 1]; sc.set([s0[0] * m[0], s0[1] * m[1], s0[2] * m[2]], i * 3) });
      const us = doc.createAccessor().setType('VEC3').setArray(sc).setBuffer(buf);
      const ss = doc.createAnimationSampler().setInput(ingresso).setOutput(us).setInterpolation('LINEAR');
      anim.addSampler(ss); anim.addChannel(doc.createAnimationChannel().setTargetNode(osso).setTargetPath('scale').setSampler(ss));
    }
    if (campioni.some(c => c[k] && c[k].p)) {
      const t0 = osso.getTranslation(), tr = new Float32Array((passi + 1) * 3);
      campioni.forEach((c, i) => { const p = (c[k] && c[k].p) || [0, 0, 0]; tr.set([t0[0] + p[0], t0[1] + p[1], t0[2] + p[2]], i * 3) });
      const ut = doc.createAccessor().setType('VEC3').setArray(tr).setBuffer(buf);
      const st = doc.createAnimationSampler().setInput(ingresso).setOutput(ut).setInterpolation('LINEAR');
      anim.addSampler(st); anim.addChannel(doc.createAnimationChannel().setTargetNode(osso).setTargetPath('translation').setSampler(st));
    }
  }
  return anim;
}
const TAU = 2 * Math.PI, sn = Math.sin, cs = Math.cos;
// 0 a riposo, 1 al colmo, con spalle morbide (un colpo di becco: giù veloce, su un po' meno)
const colpo = (u, a, b) => { const t = (u - a) / (b - a); return t <= 0 || t >= 1 ? 0 : sn(Math.PI * t) ** 1.5 };

// Scheletro di Meshy (SmartRig, indici nel nome): 000 bacino, 001 coda (→004→003→002), 009/014 gamba destra/sinistra
// (→008 ginocchio →007 stinco →006 caviglia →005 piede, dita 026-023, 030-027, 034-031 e 010 … a sinistra), 022 petto
// (→021→020→019 base del collo →018→017→016 collo →015 testa →048/047 becco, 050/049 cresta).
// Il modello guarda +Z (la testa è a z positivo, il codino a z negativo).
const CLIP_GALLINA = {
  // 0,71 s (il passo del gioco: stessa cadenza della gallina disegnata): le zampe vanno in controfase, il bacino
  // sale e scende due volte per ciclo, il collo va avanti e indietro come quello di una gallina vera
  cammina: { durata: 0.71, passi: 24, f: u => {
    const o = {}, ph = TAU * u;
    const gamba = (fase, lato) => {
      const a = ph + fase, sw = 0.5 * sn(a), alza = Math.max(0, cs(a));      // alza: solo mentre la zampa va avanti
      return { [`gamba_${lato}`]: { r: [[X, sw]] }, [`ginocchio_${lato}`]: { r: [[X, 0.35 * alza]] }, [`stinco_${lato}`]: { r: [[X, -0.55 * alza]] }, [`caviglia_${lato}`]: { r: [[X, -sw + 0.2 * alza]] } };
    };
    Object.assign(o, gamba(0, 'R'), gamba(Math.PI, 'L'));
    o.radice = { r: [[Z, 0.05 * sn(ph)]], p: [0, 0.012 * Math.abs(sn(ph)), 0] };
    o.corpo = { r: [[X, -0.04 * cs(2 * ph)]] };
    o.collo = { r: [[X, 0.10 * sn(ph + 0.6)]] };
    o.collo2 = { r: [[X, 0.12 * sn(ph + 0.6)]] };
    o.testa = { r: [[X, -0.12 * sn(ph + 0.6)]] };
    o.coda = { r: [[X, 0.06 * sn(2 * ph)]] };
    return o;
  } },
  // 1,29 s, due colpi di becco a terra: il corpo si china dal bacino, il collo si piega, le zampe restano ferme sotto
  becca: { durata: 1.29, passi: 32, f: u => {
    const c1 = colpo(u, 0.08, 0.40), c2 = colpo(u, 0.50, 0.82), c = Math.max(c1, c2), o = {};
    o.radice = { r: [[X, 0.60 * c]], p: [0, -0.035 * c, 0.05 * c] };
    for (const l of ['R', 'L']) o[`gamba_${l}`] = { r: [[X, -0.60 * c]] };           // le zampe restano dritte
    o.corpo = { r: [[X, 0.30 * c]] };
    o.collo = { r: [[X, 0.50 * c]] };
    o.collo2 = { r: [[X, 0.55 * c]] };
    o.testa = { r: [[X, 0.45 * c]] };
    o.coda = { r: [[X, -0.30 * c]] };
    return o;
  } },
  // 3,04 s, ferma: respira, gira un po' la testa a destra e a sinistra, scuote la coda
  ferma: { durata: 3.04, passi: 24, f: u => {
    const ph = TAU * u, o = {};
    o.radice = { p: [0, 0.004 * sn(ph), 0] };
    o.corpo = { r: [[X, 0.02 * sn(ph)]] };
    o.collo = { r: [[Y, 0.22 * sn(ph)], [X, 0.03 * sn(2 * ph)]] };
    o.collo2 = { r: [[Y, 0.22 * sn(ph)]] };
    o.testa = { r: [[Y, 0.28 * sn(ph + 0.4)], [X, 0.05 * sn(ph * 2)]] };
    o.coda = { r: [[Z, 0.05 * sn(2 * ph)]] };
    return o;
  } },
};
// nome del clip -> nome dell'osso, per i clip qui sopra (le ossa di Meshy si chiamano Bone_NNN)
const OSSA_CLIP = {
  radice: 'Bone_000', corpo: 'Bone_022', collo: 'Bone_019', collo2: 'Bone_017', testa: 'Bone_015', coda: 'Bone_001',
  gamba_R: 'Bone_009', ginocchio_R: 'Bone_008', stinco_R: 'Bone_007', caviglia_R: 'Bone_006',
  gamba_L: 'Bone_014', ginocchio_L: 'Bone_013', stinco_L: 'Bone_012', caviglia_L: 'Bone_011',
};

/* ---------- la tessitura ---------- */
async function misura(tex, lato) {
  const size = tex.getSize();
  if (!size || Math.max(...size) <= lato) return;
  const nuova = fitWithin(size, [lato, lato]);
  const out = await sharp(Buffer.from(tex.getImage())).resize(nuova[0], nuova[1], { kernel: 'lanczos3' }).removeAlpha().webp({ quality: 86, effort: 6 }).toBuffer();
  tex.setImage(new Uint8Array(out)).setMimeType('image/webp');
}
async function tessiture(doc, S) {
  for (const mat of doc.getRoot().listMaterials()) {
    mat.setNormalTexture(null).setMetallicRoughnessTexture(null).setMetallicFactor(0).setRoughnessFactor(0.85);
    if (S.senzaColore) mat.setBaseColorTexture(null);
    mat.setName('pelo');
  }
  if (S.senzaColore) for (const m of doc.getRoot().listMeshes()) for (const p of m.listPrimitives()) p.setAttribute('TEXCOORD_0', null);
  await doc.transform(prune());
  for (const tex of doc.getRoot().listTextures()) if (listTextureSlots(tex).includes('baseColorTexture')) await misura(tex, S.tessitura);
}

/* ---------- una specie con le ossa già fatte (la gallina) ---------- */
async function faiOssa(nome, S) {
  const doc = await io.read(join(ORIG, S.src)), radice = doc.getRoot(), pelle = radice.listSkins()[0];
  const giunti = pelle.listJoints(), perNome = Object.fromEntries(giunti.map(g => [g.getName(), g]));
  // 1. le ossa dei clip, sulle ossa col nome di Meshy (i clip si scrivono dopo la scala: i loro metri sono già finali)
  const ossaClip = Object.fromEntries(Object.entries(OSSA_CLIP).map(([k, v]) => [k, perNome[v]]));
  // 2. la cottura della scala (vertici, ossa, matrici inverse) e dei nodi
  const nodoMaglia = radice.listNodes().find(n => n.getMesh());
  for (const p of nodoMaglia.getMesh().listPrimitives()) {
    const P = p.getAttribute('POSITION'), V = P.getArray(); for (let i = 0; i < V.length; i++) V[i] *= S.scala; P.setArray(V);
  }
  const armatura = giunti[0].getParentNode();
  const sotto = []; const visita = n => { for (const c of n.listChildren()) { sotto.push(c); visita(c) } };
  visita(armatura);
  for (const n of sotto) n.setTranslation(n.getTranslation().map(v => v * S.scala));
  for (const a of radice.listAnimations()) for (const c of a.listChannels()) if (c.getTargetPath() === 'translation') {
    const o = c.getSampler().getOutput(), A = o.getArray(); for (let i = 0; i < A.length; i++) A[i] *= S.scala; o.setArray(A);
  }
  for (const [k, c] of Object.entries(CLIP_GALLINA)) scriviClip(doc, nome + '_' + k, c.durata, c.passi, ossaClip, c.f);
  const ibm = new Float32Array(giunti.length * 16);
  giunti.forEach((g, i) => ibm.set(inverti(g.getWorldMatrix()), i * 16));
  pelle.getInverseBindMatrices().setArray(ibm);
  // 3. i nomi: ossa del gioco, scena
  for (const [vecchio, nuovo] of Object.entries(S.ossa)) if (perNome[vecchio]) perNome[vecchio].setName(nuovo);
  radice.listScenes()[0].setName(nome);
  armatura.setName(nome);
  await tessiture(doc, S);
  return finisci(doc, nome);
}


/* ---------- le specie statiche: scheletro a mano, pesi per zone, clip ---------- */
const liscio = (a, b, v) => { const t = Math.min(1, Math.max(0, (v - a) / (b - a))); return t * t * (3 - 2 * t) };
// ogni rig: ossa [nome, padre, [x, y, z] del giunto nel modello cotto, in metri], pesi(x, y, z) -> { osso: peso } (il resto va al «corpo»)
const RIG = {
  // pulcino (0,13 m): le zampe sotto y 0,03 (il piede sotto 0,016), la testa davanti e in alto (z+y sopra 0,11)
  pulcino: {
    ossa: [['radice', null, [0, 0, 0]], ['corpo', 'radice', [0, 0.045, 0]], ['testa', 'corpo', [0, 0.085, 0.02]],
      ['gamba_R', 'radice', [0.02, 0.04, -0.01]], ['piede_R', 'gamba_R', [0.02, 0.012, -0.01]],
      ['gamba_L', 'radice', [-0.02, 0.04, -0.01]], ['piede_L', 'gamba_L', [-0.02, 0.012, -0.01]]],
    pesi: (x, y, z) => {
      const l = x >= 0 ? 'R' : 'L', wl = 1 - liscio(0.022, 0.032, y), wf = 1 - liscio(0.010, 0.018, y), wh = liscio(0, 0.04, (z - 0.03) + (y - 0.08));
      return { testa: wh * (1 - wl), ['gamba_' + l]: wl * (1 - wf), ['piede_' + l]: wl * wf, corpo: Math.max(0, 1 - wl - wh) };
    },
    clip: {
      cammina: { durata: 0.62, passi: 24, f: u => {
        const ph = TAU * u, o = {};
        for (const [fase, l] of [[0, 'R'], [Math.PI, 'L']]) { const sw = 0.75 * sn(ph + fase);
          o['gamba_' + l] = { r: [[X, sw]] }; o['piede_' + l] = { r: [[X, -sw]] } }
        o.radice = { p: [0, 0.004 * Math.abs(sn(ph)), 0], r: [[Z, 0.06 * sn(ph)]] };
        o.testa = { r: [[X, -0.12 * sn(ph + 0.5)]] };
        return o } },
      becca: { durata: 1.29, passi: 32, f: u => {
        const c = Math.max(colpo(u, 0.08, 0.40), colpo(u, 0.50, 0.82)), o = {};
        o.radice = { r: [[X, 0.35 * c]], p: [0, -0.01 * c, 0.008 * c] };
        for (const l of ['R', 'L']) o['gamba_' + l] = { r: [[X, -0.35 * c]] };
        o.corpo = { r: [[X, 0.25 * c]] };
        o.testa = { r: [[X, 0.55 * c]] };
        return o } },
      ferma: { durata: 3.04, passi: 24, f: u => {
        const ph = TAU * u, o = {};
        o.corpo = { r: [[X, 0.02 * sn(ph)]], s: [1, 1 + 0.015 * sn(ph), 1] };
        o.testa = { r: [[Y, 0.4 * sn(ph + 0.4)], [X, 0.06 * sn(2 * ph)]] };
        return o } },
    },
  },
};

async function faiStatico(nome, S) {
  const R = RIG[S.rig], doc = await io.read(join(LAV, S.src)), radice = doc.getRoot(), buf = radice.listBuffers()[0];
  const nodoMaglia = radice.listNodes().find(n => n.getMesh()), prim = nodoMaglia.getMesh().listPrimitives()[0];
  const scena = radice.listScenes()[0], pelle = doc.createSkin(nome);
  // i nodi delle ossa: la posizione è relativa al padre; a riposo nessuna rotazione
  const nodi = {}, pos = {};
  for (const [n, padre, p] of R.ossa) {
    const nodo = doc.createNode(n).setTranslation(padre ? p.map((v, i) => v - pos[padre][i]) : p);
    nodi[n] = nodo; pos[n] = p; if (padre) nodi[padre].addChild(nodo); else scena.addChild(nodo);
  }
  const ordine = R.ossa.map(o => o[0]);
  ordine.forEach(n => pelle.addJoint(nodi[n]));
  const ibm = new Float32Array(ordine.length * 16);
  ordine.forEach((n, i) => ibm.set(inverti(nodi[n].getWorldMatrix()), i * 16));
  pelle.setInverseBindMatrices(doc.createAccessor().setType('MAT4').setArray(ibm).setBuffer(buf));
  nodoMaglia.setSkin(pelle).setTranslation([0, 0, 0]);
  // i pesi: da 1 a 4 ossa per vertice, a somma 1
  const P = prim.getAttribute('POSITION').getArray(), n = P.length / 3;
  const J = new Uint16Array(n * 4), W = new Float32Array(n * 4);
  for (let i = 0; i < n; i++) {
    const w = Object.entries(R.pesi(P[i * 3], P[i * 3 + 1], P[i * 3 + 2])).filter(([, v]) => v > 1e-4).sort((a, b) => b[1] - a[1]).slice(0, 4);
    const tot = w.reduce((t, [, v]) => t + v, 0) || 1;
    if (!w.length) w.push(['corpo', 1]);
    w.forEach(([k, v], j) => { J[i * 4 + j] = ordine.indexOf(k); W[i * 4 + j] = v / tot });
  }
  prim.setAttribute('JOINTS_0', doc.createAccessor().setType('VEC4').setArray(J).setBuffer(buf));
  prim.setAttribute('WEIGHTS_0', doc.createAccessor().setType('VEC4').setArray(W).setBuffer(buf));
  for (const [k, c] of Object.entries(R.clip)) scriviClip(doc, nome + '_' + k, c.durata, c.passi, nodi, c.f);
  scena.setName(nome); nodoMaglia.setName(nome);
  await tessiture(doc, S);
  return finisci(doc, nome);
}

async function finisci(doc, nome) {
  const radice = doc.getRoot();
  await doc.transform(prune({ keepLeaves: false }), dedup());
  for (const ac of radice.listAccessors()) if (ac.listParents().every(p => p.propertyType === 'Root')) ac.dispose();
  const fuori = join(M, nome + '.glb');
  await io.write(fuori, doc);
  const tri = radice.listMeshes().flatMap(m => m.listPrimitives()).reduce((s, p) => s + (p.getIndices() ? p.getIndices().getCount() : p.getAttribute('POSITION').getCount()) / 3, 0);
  console.log(nome, '->', fuori, ' triangoli', tri, ' ossa', radice.listSkins()[0].listJoints().length, ' clip', radice.listAnimations().map(a => a.getName()).join(','),
    ' tessiture', radice.listTextures().map(t => t.getSize().join('x')).join(' '));
}

for (const nome of SOLO.length ? SOLO : Object.keys(SPECIE)) {
  if (!SPECIE[nome]) { console.error('specie sconosciuta:', nome); process.exit(1) }
  const S = SPECIE[nome];
  await (S.tipo === 'ossa' ? faiOssa : faiStatico)(nome, S);
}
