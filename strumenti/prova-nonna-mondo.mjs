#!/usr/bin/env node
/* =========================================================
   BANCO DI PROVA DEL MONDO DI NONNA NINETTA
   (specifica SPEC_ANIMAZIONI_E_MASSERIA.md, sezione 12)

   Si lancia sull'anteprima locale, che passa dal cancello (gate.php) come il sito vero:
     bash strumenti/anteprima-locale.sh --veloce --non-aprire
     TORNIL_UTENTE=davide TORNIL_PASSWORD=anteprima-locale node strumenti/prova-nonna-mondo.mjs
   Opzioni:
     --base URL            dove gira l'anteprima (http://127.0.0.1:8000)
     --uscita CARTELLA     dove vanno foto e misure.json (/mnt/project-files/nonna-ninetta/verifica-AAAA-MM-GG)
     --qualita piena,leggera
     --solo foto|misure    solo il giro di foto o solo le misure della nonna
     --minuti 10           durata del giro simulato con i tocchi a caso (0 = niente)
     --dsf 1               densità dei pixel delle foto (2 per le foto da far vedere)

   Che cosa fa, per ogni qualità, sul telefono (375 × 812):
   1. peso scaricato prima che si veda la masseria e in tutto;
   2. giro di foto fisso (le viste dell'audit del 10/12 e un luogo per foto, col gesto a metà) e, per ogni vista,
      triangoli, chiamate di disegno, tessiture e programmi;
   3. misure della nonna a passo fisso di 1/30 s, che non dipendono dai fotogrammi veri (senza scheda video Chromium
      ne fa 5-7 al secondo): velocità naturale della camminata, e sui quattro tratti pozzo→orto, orto→belvedere,
      focolare→tavola, tavola→cantina lo scivolamento dei piedi (A1), l'angolo fra corpo e cammino (A2), la direzione
      all'inizio del gesto e i giri sul posto (A3), i salti di oggetti e mani (A4), l'altezza delle suole (A5);
   4. un giro libero simulato con tocchi a caso, per i salti di oggetti e mani (A4);
   5. gli errori della console in tutto il giro.
   Poi tre foto del tablet (1024 × 768). Scrive misure.json, da confrontare fra una fase e l'altra.
   ========================================================= */
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const require = createRequire(import.meta.url);
let chromium;
try { ({ chromium } = require('playwright')) } catch { ({ chromium } = await import('playwright')) }

/* ---------- opzioni ---------- */
const arg = (nome, base) => { const i = process.argv.indexOf('--' + nome); return i > 0 ? process.argv[i + 1] : base };
const oggi = new Date().toISOString().slice(0, 10);
const OPZ = {
  base: arg('base', 'http://127.0.0.1:8000'),
  uscita: arg('uscita', '/mnt/project-files/nonna-ninetta/verifica-' + oggi),
  qualita: arg('qualita', 'piena,leggera').split(','),
  solo: arg('solo', ''),
  minuti: +arg('minuti', '10'),
  dsf: +arg('dsf', '1'),
};
const UTENTE = process.env.TORNIL_UTENTE || 'davide', PASSWORD = process.env.TORNIL_PASSWORD || 'anteprima-locale';
mkdirSync(OPZ.uscita, { recursive: true });
const ARGS = ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'];

/* ---------- il giro di foto: le viste dell'audit (stessi nomi, per le coppie prima/dopo) ---------- */
// le coordinate sono del mondo: gli interni stanno a INT_Y = -200 (la «cucina larga» dell'audit era fuori casa per errore)
// fuori casa l'ora è fissa (0,713 = le 17:07, come le foto della fase 0): senza, le foto seguono l'orologio e di notte non si confrontano
const PIANO = [
  { nome: '01-alto', js: "__mondo.ora(0.713);__mondo.vista([38,40,55],[4,0,-4])", attesa: 3000 },
  { nome: '02-aia-pozzo', js: "__mondo.ora(0.713);__mondo.vista([7,1.6,7],[0,0.9,0])" },
  { nome: '03-case-facciate', js: "__mondo.ora(0.713);__mondo.vista([1,1.7,9],[6,3,-10])" },
  { nome: '04-muretti-orto', js: "__mondo.ora(0.713);__mondo.vista([-7,1.5,9],[-15,0.4,1])" },
  { nome: '05-portale', js: "__mondo.ora(0.713);__mondo.vista([12.3,1.7,3],[12.3,2.4,-8])" },
  { nome: '06-campagna-bordo', js: "__mondo.ora(0.713);__mondo.vista([-26,2,18],[-60,0,32])" },
  { nome: '07-costa-mare', js: "__mondo.ora(0.713);__mondo.vista([4,3.5,24],[6,-2,48])" },
  { nome: '08-terreno-rasoterra', js: "__mondo.ora(0.713);__mondo.vista([3,0.9,12],[-4,0,20])" },
  { nome: '30-artefatto-alto', js: "__mondo.ora(0.713);__mondo.vista([3,6,8],[3,0,2])" },
  { nome: '35-mezzogiorno-aia', js: "__mondo.salta('pozzo');__mondo.ora(0.5);__mondo.vista([-6,1.7,10],[6,2,-6])", attesa: 3500 },
  { nome: '10-pozzo-t2', js: "__mondo.vista(null);__mondo.ora(0.42);__mondo.salta('pozzo');__mondo.clip('Pozzo',2)", attesa: 3500 },
  { nome: '11-pozzo-t9', js: "__mondo.clip('Pozzo',9)" },
  { nome: '12-pozzo-t15', js: "__mondo.clip('Pozzo',15.5)" },
  { nome: '13-pozzo-vicino', js: "__mondo.vista([1.6,1.5,1.9],[0,1,0.3])" },
  { nome: '14-orto-t3', js: "__mondo.vista(null);__mondo.salta('orto');__mondo.clip('Orto',3)", attesa: 3500 },
  { nome: '15-orto-t7', js: "__mondo.clip('Orto',7)" },
  { nome: '16-belvedere-t5', js: "__mondo.salta('belvedere');__mondo.clip('Belvedere',5)", attesa: 3500 },
  { nome: '17-uliveto', js: "__mondo.clip();__mondo.salta('uliveto')", attesa: 4000 },
  { nome: '18-camminata', js: "__mondo.salta('pozzo');__mondo.clip('Walking',0.35)", attesa: 3000 },
  { nome: '20-focolare-t4', js: "__mondo.salta('focolare');__mondo.clip('Focolare',4)", attesa: 4000 },
  { nome: '21-focolare-t10', js: "__mondo.clip('Focolare',10)" },
  { nome: '22-tavola-t3', js: "__mondo.salta('tavola');__mondo.clip('Tavola',3)", attesa: 3500 },
  { nome: '23-tavola-t9', js: "__mondo.clip('Tavola',9)" },
  { nome: '24-forno', js: "__mondo.clip();__mondo.salta('forno')", attesa: 4000 },
  { nome: '25-dispensa', js: "__mondo.salta('dispensa')", attesa: 4000 },
  { nome: '26-sala', js: "__mondo.salta('sala')", attesa: 4000 },
  { nome: '27-cantina', js: "__mondo.salta('cantina')", attesa: 4000 },
  { nome: '28-cucina-larga', js: "__mondo.vista([2.6,-198.3,2.2],[-1.5,-199,-2])" },
];
// tablet: tre viste per controllare che niente si rompa fuori dal telefono
const PIANO_TABLET = [
  { nome: 'tablet-aia', js: "__mondo.vista(null);__mondo.salta('pozzo');__mondo.clip('Pozzo',9)", attesa: 4000 },
  { nome: 'tablet-cucina', js: "__mondo.salta('focolare');__mondo.clip('Focolare',4)", attesa: 4000 },
  { nome: 'tablet-belvedere', js: "__mondo.salta('belvedere');__mondo.clip('Belvedere',5)", attesa: 4000 },
];
const TRATTI = [['pozzo', 'orto', 'pick'], ['orto', 'belvedere', 'wait'], ['focolare', 'tavola', 'knead'], ['tavola', 'cantina', 'pour']];

/* ---------- aiuti ---------- */
const errori = [];
const log = (...a) => console.log(new Date().toISOString().slice(11, 19), ...a);
async function apri(browser, viewport, qualita) {
  const c = await browser.newContext({ viewport, deviceScaleFactor: OPZ.dsf, isMobile: viewport.width < 900, hasTouch: true });
  // il peso: la memoria delle risorse è di 250 voci se non la si allarga; si annota quanto è arrivato quando si vede la masseria
  await c.addInitScript(() => {
    try { performance.setResourceTimingBufferSize(5000) } catch { }
    const somma = () => { const n = performance.getEntriesByType('navigation')[0];
      return performance.getEntriesByType('resource').reduce((s, e) => s + (e.encodedBodySize || e.transferSize || 0), n ? (n.encodedBodySize || 0) : 0) };
    window.__pesi = { somma };
    const iv = setInterval(() => { try { if (window.__mondo && __mondo.stato().MAS) { window.__pesi.masseria = { byte: somma(), s: performance.now() / 1000 }; clearInterval(iv) } } catch { } }, 100);
  });
  const p = await c.newPage();
  const qui = qualita + ' ' + viewport.width + '×' + viewport.height;
  p.on('pageerror', e => errori.push(qui + ': ' + String(e)));
  p.on('console', m => { if (m.type() === 'error') errori.push(qui + ': ' + m.text()) });
  await p.goto(OPZ.base + '/');
  const stato = await p.evaluate(async ([u, pw]) => {
    const s = await (await fetch('/api/sessione.php', { headers: { Accept: 'application/json' } })).json();
    const r = await fetch('/api/accesso.php', { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify({ utente: u, password: pw, csrf: s.csrf }) });
    return r.status }, [UTENTE, PASSWORD]);
  if (stato !== 200) throw new Error('accesso rifiutato (' + stato + '): controlla TORNIL_UTENTE e TORNIL_PASSWORD');
  const t0 = Date.now();
  await p.goto(OPZ.base + '/apps/nonna-ninetta/prima.html?prova=1&qualita=' + qualita);
  await p.waitForFunction(() => window.__mondo && __mondo.stato().MAS && __mondo.stato().INTERNI && __mondo.stato().G.pronta, null, { timeout: 300000, polling: 1000 });
  log(qui, 'pronto in', ((Date.now() - t0) / 1000).toFixed(0), 's');
  return { c, p };
}
async function giroFoto(p, piano, prefisso) {
  const viste = {};
  for (const f of piano) {
    await p.evaluate("__mondo.giro(false);" + f.js);
    await p.waitForTimeout(f.attesa || 2500);
    const file = join(OPZ.uscita, prefisso + f.nome + '.png');
    await p.screenshot({ path: file });
    const conti = await p.evaluate(() => { const c = __mondo.conti(); delete c.alberi; return c });
    viste[f.nome] = { triangoli: conti.triangles, chiamate: conti.calls, punti: conti.points, linee: conti.lines, tessiture: conti.tessiture, geometrie: conti.geometrie, programmi: conti.programmi };
    log('foto', prefisso + f.nome, conti.triangles, 'triangoli', conti.calls, 'chiamate');
  }
  return viste;
}
// le foto di ogni luogo, col gesto a metà se il luogo ne ha uno
async function fotoLuoghi(p, prefisso) {
  const luoghi = await p.evaluate(() => __mondo.stazioni());
  const piano = [];
  for (const k of luoghi) piano.push({ nome: 'L-' + k, js: `__mondo.vista(null);__mondo.clip();__mondo.salta(${JSON.stringify(k)});
    {const G=__mondo.stato().G,g={pozzo:'Pozzo',orto:'Orto',focolare:'Focolare',tavola:'Tavola',belvedere:'Belvedere'}[${JSON.stringify(k)}];
     if(g&&G.azioni[g])__mondo.clip(g,G.azioni[g].getClip().duration/2)}`, attesa: 4000 });
  return giroFoto(p, piano, prefisso);
}

/* ---------- le misure della nonna (tutto dentro la pagina, a passo fisso) ---------- */
async function misure(p, minuti) {
  return p.evaluate(async ({ TRATTI, minuti }) => {
    const M = __mondo, { N: NN, G, ANCORE, altezza, INT_Y } = M.nonna();
    const DT = 1 / 30, gradi = r => r * 180 / Math.PI, angolo = a => Math.atan2(Math.sin(a), Math.cos(a));
    const quantile = (v, q) => { if (!v.length) return null; const s = [...v].sort((a, b) => a - b); return s[Math.min(s.length - 1, Math.floor(s.length * q))] };
    const r3 = x => x == null ? null : +x.toFixed(3);
    const ossa = {};
    G.mixer.getRoot().traverse(o => { if (o.isBone) { const m = o.name.match(/(Left|Right)(Foot|ToeBase|Hand)$/); if (m) ossa[m[1] + m[2]] = o } });
    const PIEDI = ['LeftToeBase', 'RightToeBase'].filter(k => ossa[k]), MANI = ['LeftHand', 'RightHand'].filter(k => ossa[k]);
    const V = NN.position.constructor, v = new V();
    const suolo = (x, z, dentro) => dentro ? INT_Y : altezza(x, z);
    // gli oggetti di scena: i nodi og_* dentro ogni ancora (non il gruppo del luogo)
    const OGG = [];
    // (solo quelli che si vedono: i punti della corda og_corda_* sono solo appigli per il tubo della corda)
    for (const k in ANCORE) ANCORE[k].traverse(o => { if (/^og_/.test(o.name) && o.parent !== ANCORE[k] && (o.isMesh || o.children.some(c => c.isMesh && !/^og_/.test(c.name)))) OGG.push({ k, o }) });
    M.giro(false); M.clip(); M.dtFisso(DT);
    const avanti = n => M.passi(n);

    // 1. l'altezza delle ossa del piede quando la nonna sta ferma in piedi sul pavimento piano (riferimento delle suole)
    M.salta('tavola', 'wait'); M.clip('Idle', 0); avanti(2);
    const zero = {}; for (const k of PIEDI) { ossa[k].getWorldPosition(v); zero[k] = v.y - INT_Y }
    // 2. la velocità naturale della camminata: quanto va indietro il piede appoggiato rispetto al corpo
    const aw = G.azioni.Walking, durW = aw ? aw.getClip().duration : 0, camp = [];
    if (aw) for (let i = 0; i <= 90; i++) { M.clip('Walking', durW * i / 90); avanti(1); const r = { t: durW * i / 90 };
      for (const k of PIEDI) { ossa[k].getWorldPosition(v); NN.worldToLocal(v); r[k] = [v.x, v.y, v.z] } camp.push(r) }
    M.clip(); avanti(1);
    const natur = {};
    for (const k of PIEDI) { const ymin = Math.min(...camp.map(r => r[k][1])), vel = [];
      for (let i = 1; i < camp.length; i++) { const a = camp[i - 1], b = camp[i]; if (a[k][1] - ymin < .015 && b[k][1] - ymin < .015) vel.push(Math.hypot(b[k][0] - a[k][0], b[k][2] - a[k][2]) / (b.t - a.t)) }
      natur[k] = { appoggiato: vel.length, mps: r3(quantile(vel, .5)) } }
    const vNat = quantile(PIEDI.map(k => natur[k].mps).filter(x => x), .5);

    // un campione per passo del mondo
    const campiona = () => { const st = M.stato(), NS = st.NS, r = { x: NN.position.x, y: NN.position.y, z: NN.position.z, rot: NN.rotation.y, face: NS.face, mov: NS.moving || M.inCammino(), clip: G.stato, dentro: NS.dentro, staz: NS.station };
      for (const k of PIEDI) { ossa[k].getWorldPosition(v); r[k] = [v.x, v.y, v.z, v.y - suolo(v.x, v.z, NS.dentro) - zero[k]] }
      for (const k of MANI) { ossa[k].getWorldPosition(v); r[k] = [v.x, v.y, v.z] }
      // un oggetto rimpicciolito fino a sparire (la cicoria che affonda nel cesto) non conta come salto
      r.ogg = OGG.map(({ k, o }) => ANCORE[k].visible && Math.abs(o.getWorldScale(v).x) > .02 ? o.getWorldPosition(v).toArray() : null);
      return r };
    const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);

    // i salti fra un passo e l'altro: oggetti (oltre 8 cm) e mani (oltre 10 cm); i salti del corpo (porta, salta) non contano
    function salti(righe, peggiori) {
      let ogg = 0, mani = 0, oMax = 0, mMax = 0;
      for (let i = 1; i < righe.length; i++) { const a = righe[i - 1], b = righe[i];
        if (Math.hypot(b.x - a.x, b.z - a.z) > .5 || a.dentro !== b.dentro) continue;
        for (let j = 0; j < OGG.length; j++) { if (!a.ogg[j] || !b.ogg[j]) continue; const d = dist(a.ogg[j], b.ogg[j]); oMax = Math.max(oMax, d);
          if (d > .08) { ogg++; peggiori.push({ cosa: OGG[j].o.name, cm: +(d * 100).toFixed(1), clip: a.clip + '→' + b.clip, staz: b.staz }) } }
        for (const k of MANI) { const d = dist(a[k], b[k]); mMax = Math.max(mMax, d); if (d > .1) { mani++; peggiori.push({ cosa: k, cm: +(d * 100).toFixed(1), clip: a.clip + '→' + b.clip, staz: b.staz }) } } }
      // lo scatto: quanto la mano o l'oggetto si scosta dalla strada che stava facendo (differenza seconda su tre passi).
      // Una mano che oscilla veloce camminando fa molta strada ma niente scatto; un salto vero fa scatto quanto il salto.
      let scatti = 0, sMax = 0;
      for (let i = 2; i < righe.length; i++) { const a = righe[i - 2], b = righe[i - 1], c = righe[i];
        if (Math.hypot(c.x - a.x, c.z - a.z) > 1 || a.dentro !== c.dentro) continue;
        const sc = (p, q, r) => Math.hypot(r[0] - 2 * q[0] + p[0], r[1] - 2 * q[1] + p[1], r[2] - 2 * q[2] + p[2]);
        for (const k of MANI) { const d = sc(a[k], b[k], c[k]); sMax = Math.max(sMax, d); if (d > .05) { scatti++; peggiori.push({ cosa: k + ' (scatto)', cm: +(d * 100).toFixed(1), clip: b.clip + '→' + c.clip, staz: c.staz }) } }
        for (let j = 0; j < OGG.length; j++) { if (!a.ogg[j] || !b.ogg[j] || !c.ogg[j]) continue; const d = sc(a.ogg[j], b.ogg[j], c.ogg[j]); sMax = Math.max(sMax, d);
          if (d > .05) { scatti++; peggiori.push({ cosa: OGG[j].o.name + ' (scatto)', cm: +(d * 100).toFixed(1), clip: b.clip + '→' + c.clip, staz: c.staz }) } } }
      return { oggettiOltre8cm: ogg, maniOltre10cm: mani, oggettoMaxCm: +(oMax * 100).toFixed(1), manoMaxCm: +(mMax * 100).toFixed(1), scattiOltre5cm: scatti, scattoMaxCm: +(sMax * 100).toFixed(1) } }

    // 3. i quattro tratti
    const tratti = [];
    for (const [da, a, act] of TRATTI) {
      // dopo 180 s senza tocchi la nonna va a riposare al belvedere (nonna.js, RIPOSO_DOPO): il giro di foto dura di
      // più, quindi prima di ogni tratto si riparte dall'attività quotidiana, se no il tratto finisce al belvedere
      if (window.Nonna) { if (Nonna.stato() === 'Riposo') Nonna.vai('AttivitaQuotidiana', 'prova'); Nonna.attivita() }
      M.salta(da); avanti(90);                          // tre secondi nel luogo di partenza: il gesto è avviato
      M.goTo(a, act);
      const righe = [campiona()]; let arrivo = -1, gesto = -1;
      for (let i = 0; i < 60 / DT; i++) { avanti(1); const r = campiona(); righe.push(r);
        if (arrivo < 0 && !r.mov && righe[righe.length - 2].mov && r.staz === a) arrivo = righe.length - 1;
        if (arrivo >= 0 && gesto < 0 && r.clip !== 'Walking') gesto = righe.length - 1;
        if (gesto >= 0 && righe.length - 1 - gesto > 2.5 / DT) break }
      const cam = []; for (let i = 1; i < righe.length; i++) { const p0 = righe[i - 1], p1 = righe[i];
        if (p0.mov && p1.mov && p1.clip === 'Walking' && p0.clip === 'Walking' && Math.hypot(p1.x - p0.x, p1.z - p0.z) < .5 && p0.dentro === p1.dentro) cam.push([p0, p1]) }
      // A1 e A5: il piede è appoggiato quando sta entro 2 cm dal punto più basso che tocca in questo tratto
      const scivola = {}, suole = []; let tutte = [];
      for (const k of PIEDI) { const hmin = Math.min(...cam.map(([, b]) => b[k][3])), vs = [];
        for (const [p0, p1] of cam) { if (p0[k][3] - hmin > .02 || p1[k][3] - hmin > .02) continue;
          const corpo = Math.hypot(p1.x - p0.x, p1.z - p0.z); if (corpo < 1e-4) continue;
          vs.push(Math.hypot(p1[k][0] - p0[k][0], p1[k][2] - p0[k][2]) / corpo); suole.push(p1[k][3]) }
        scivola[k] = { appoggiato: vs.length, mediana: r3(quantile(vs, .5)), p90: r3(quantile(vs, .9)) }; tutte = tutte.concat(vs) }
      // A2: angolo fra dove guarda il corpo e dove si muove
      const ang = cam.map(([p0, p1]) => Math.abs(gradi(angolo(Math.atan2(p1.x - p0.x, p1.z - p0.z) - p1.rot))));
      // A3: direzione all'inizio del gesto e giri sul posto (corpo quasi fermo: meno di 5 cm/s)
      const g = gesto >= 0 ? righe[gesto] : null;
      let giro = 0, giroMax = 0;
      for (let i = 1; i < righe.length; i++) { const p0 = righe[i - 1], p1 = righe[i]; const vel = Math.hypot(p1.x - p0.x, p1.z - p0.z) / DT;
        // i giri a passi (clip Gira*) sono il modo giusto di voltarsi: non contano
        if (vel < .05 && p0.dentro === p1.dentro && !/^Gira/.test(p1.clip) && !/^Gira/.test(p0.clip)) { giro += Math.abs(angolo(p1.rot - p0.rot)); giroMax = Math.max(giroMax, giro) } else giro = 0 }
      const peggiori = [], s = salti(righe, peggiori);
      tratti.push({ tratto: da + '→' + a, secondi: +(righe.length * DT).toFixed(1), passiCamminata: cam.length,
        A1_scivolamento: { mediana: r3(quantile(tutte, .5)), p90: r3(quantile(tutte, .9)), piedi: scivola },
        A2_angoloGradi: { mediana: +(quantile(ang, .5) || 0).toFixed(1), p90: +(quantile(ang, .9) || 0).toFixed(1), max: +Math.max(0, ...ang).toFixed(1) },
        A3: g ? { clipGesto: g.clip, erroreDirezioneGradi: +Math.abs(gradi(angolo(g.rot - g.face))).toFixed(1), erroreDirezioneDopo1sGradi: righe[gesto + 30] ? +Math.abs(gradi(angolo(righe[gesto + 30].rot - righe[gesto + 30].face))).toFixed(1) : null,
          giroSulPostoMaxGradi: +gradi(giroMax).toFixed(1) } : { nonArrivata: true, giroSulPostoMaxGradi: +gradi(giroMax).toFixed(1) },
        A4: { ...s, peggiori: peggiori.sort((x, y) => y.cm - x.cm).slice(0, 6) },
        A5_suoleCm: { mediana: +(100 * (quantile(suole, .5) || 0)).toFixed(1), p10: +(100 * (quantile(suole, .1) || 0)).toFixed(1), p90: +(100 * (quantile(suole, .9) || 0)).toFixed(1), min: +(100 * Math.min(0, ...suole)).toFixed(1), max: +(100 * Math.max(0, ...suole)).toFixed(1) } });
    }

    // 4. il giro libero con tocchi a caso: solo i salti (A4), senza tenere tutte le righe
    let giro10 = null;
    if (minuti > 0) {
      M.salta('pozzo'); avanti(30); M.giro(true);
      const n = Math.round(minuti * 60 / DT), peggiori = [], tot = { oggettiOltre8cm: 0, maniOltre10cm: 0, oggettoMaxCm: 0, manoMaxCm: 0, scattiOltre5cm: 0, scattoMaxCm: 0 }, luoghi = {};
      let prima = campiona(), prima2 = null, prossimoTocco = 20 / DT, tocchi = 0; const t0 = performance.now();
      for (let i = 0; i < n; i++) {
        if (i >= prossimoTocco) { window.Nonna && Nonna.tocco(); tocchi++; prossimoTocco = i + (8 + Math.random() * 40) / DT }
        avanti(1); const ora = campiona(); luoghi[ora.staz] = (luoghi[ora.staz] || 0) + 1;
        const tmp = [], s = salti(prima2 ? [prima2, prima, ora] : [prima, ora], tmp), s1 = salti([prima, ora], peggiori);
        for (const x of tmp) if (/scatto/.test(x.cosa)) peggiori.push(x);
        tot.oggettiOltre8cm += s1.oggettiOltre8cm; tot.maniOltre10cm += s1.maniOltre10cm; tot.oggettoMaxCm = Math.max(tot.oggettoMaxCm, s1.oggettoMaxCm); tot.manoMaxCm = Math.max(tot.manoMaxCm, s1.manoMaxCm);
        tot.scattiOltre5cm += s.scattiOltre5cm; tot.scattoMaxCm = Math.max(tot.scattoMaxCm, s.scattoMaxCm);
        // si tengono i 40 peggiori delle mani e i 40 peggiori degli oggetti, che altrimenti sparirebbero sotto le mani
        if (peggiori.length > 200) { const m = peggiori.filter(x => /Hand/.test(x.cosa)).sort((x, y) => y.cm - x.cm).slice(0, 40),
          o = peggiori.filter(x => !/Hand/.test(x.cosa)).sort((x, y) => y.cm - x.cm).slice(0, 40); peggiori.length = 0; peggiori.push(...m, ...o) }
        prima2 = prima; prima = ora }
      M.giro(false);
      giro10 = { minuti, tocchi, secondiVeri: +((performance.now() - t0) / 1000).toFixed(0), ...tot, peggiori: peggiori.sort((x, y) => y.cm - x.cm).slice(0, 12),
        peggioriOggetti: peggiori.filter(x => !/Hand/.test(x.cosa)).slice(0, 8),
        luoghiVisti: Object.keys(luoghi) };
    }
    M.dtFisso(0);
    return { riferimentoSuoleCm: Object.fromEntries(PIEDI.map(k => [k, +(zero[k] * 100).toFixed(1)])),
      camminata: { durata: r3(durW), velocitaNaturaleMps: r3(vNat), piedi: natur, velocitaCorpoMps: { fuori: 1.3, dentro: 1.05 } },
      oggettiDiScena: OGG.length, tratti, giro10 };
  }, { TRATTI, minuti });
}

/* ---------- il giro intero ---------- */
const risultato = { data: new Date().toISOString(), base: OPZ.base, qualita: {}, errori };
const browser = await chromium.launch({ args: ARGS });
try {
  for (const Q of OPZ.qualita) {
    const { c, p } = await apri(browser, { width: 375, height: 812 }, Q);
    const R = risultato.qualita[Q] = {};
    await p.waitForTimeout(15000);   // l'ape, la bici, gli animali e la vegetazione arrivano dopo
    // «prima della masseria» come in assets/models/README.md: i file che il gioco aspetta per mostrarla (case, terreno,
    // muri, suoli, intonaco, altezze); «rete» è tutto ciò che era arrivato in quel momento (anche la nonna, il pozzo, i programmi)
    R.pesoByte = await p.evaluate(() => { const ms = window.__pesi.masseria, fine = ms ? ms.s * 1000 : Infinity, ris = performance.getEntriesByType('resource');
      const modelli = ris.filter(e => /\/assets\/models\//.test(e.name)), nome = e => e.name.replace(/^.*\/assets\/models\//, '').replace(/\?.*$/, '');
      const somma = v => v.reduce((s, e) => s + (e.encodedBodySize || 0), 0);
      return { primaDellaMasseria: somma(modelli.filter(e => e.responseEnd <= fine && /^(masseria-edifici|terreno\.glb|muri\.glb|suolo-|intonaco|masseria-altezze)/.test(nome(e)))),
        reteAllaMasseria: ms ? ms.byte : null, masseriaVistaDopoSecondi: ms ? +ms.s.toFixed(1) : null,
        mondo: somma(modelli), tutto: window.__pesi.somma(), file: modelli.map(e => [nome(e), e.encodedBodySize]).sort((a, b) => b[1] - a[1]) } });
    log(Q, 'peso prima della masseria', R.pesoByte.primaDellaMasseria, 'mondo', R.pesoByte.mondo, 'in tutto', R.pesoByte.tutto);
    if (OPZ.solo !== 'misure') {
      R.viste = await giroFoto(p, PIANO, Q + '-');
      Object.assign(R.viste, await fotoLuoghi(p, Q + '-'));
      const v = Object.values(R.viste);
      R.massimi = { triangoli: Math.max(...v.map(x => x.triangoli)), chiamate: Math.max(...v.map(x => x.chiamate)), tessiture: Math.max(...v.map(x => x.tessiture)), programmi: Math.max(...v.map(x => x.programmi)) };
      log(Q, 'massimi', JSON.stringify(R.massimi));
    }
    if (OPZ.solo !== 'foto') {
      const t0 = Date.now();
      R.nonna = await misure(p, Q === OPZ.qualita[0] ? OPZ.minuti : 0);
      log(Q, 'misure in', ((Date.now() - t0) / 1000).toFixed(0), 's');
      for (const t of R.nonna.tratti) log(' ', t.tratto, 'A1', t.A1_scivolamento.mediana, t.A1_scivolamento.p90, 'A2 max', t.A2_angoloGradi.max, 'A3', JSON.stringify(t.A3), 'A4 scatto max', t.A4.scattoMaxCm, 'A5', JSON.stringify(t.A5_suoleCm));
      if (R.nonna.giro10) log('  giro libero', JSON.stringify({ ...R.nonna.giro10, peggiori: R.nonna.giro10.peggiori.slice(0, 3) }));
    }
    await c.close();
  }
  if (OPZ.solo !== 'misure') {
    const { c, p } = await apri(browser, { width: 1024, height: 768 }, 'piena');
    risultato.tablet = await giroFoto(p, PIANO_TABLET, 'piena-');
    await c.close();
  }
} finally {
  await browser.close();
  writeFileSync(join(OPZ.uscita, 'misure.json'), JSON.stringify(risultato, null, 1));
  log('scritto', join(OPZ.uscita, 'misure.json'), '· errori della console:', errori.length);
  for (const e of errori.slice(0, 10)) log('  errore', e);
}
process.exit(errori.length ? 1 : 0);
