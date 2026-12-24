#!/usr/bin/env node
/* Divide l'esportazione di Godot nei pacchi di pacchi.cfg (lo chiama strumenti/pubblica.sh).
   Uso: node strumenti/pacchi.mjs <tutto.pck> <dipendenze.json> <cartella di lavoro> <uscita>
   Controlla che ogni file stia in un pacco solo e che ciò che un pacco usa arrivi prima di lui; scrive
   i .pck, mette pacchi.json dentro index.pck (il pacco «base») e lascia in <uscita>/pacchi.json la stessa lista. */
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {mezza} from './mezza-misura.mjs';
import {fissa} from './numeri-fissi.mjs';

const [PCK, DIP, LAVORO, USCITA] = process.argv.slice(2);
const PROGETTO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const GODOT = process.env.GODOT || 'godot';
const ORDINE = ['base', 'fuori', 'nonna', 'vita', 'casa', 'nitido', 'voci'];
const PARTI = ['comune', 'piena', 'leggera'];
const errori = [], note = [];

/* ---- il pacco intero ---- */
function leggiPck(file) {
  const b = fs.readFileSync(file);
  if (b.toString('latin1', 0, 4) !== 'GDPC' || b.readUInt32LE(4) < 3) throw new Error('pacco di un formato non previsto: ' + file);
  const relativo = b.readUInt32LE(20) & 2, base = Number(b.readBigUInt64LE(24));
  let p = Number(b.readBigUInt64LE(32));
  const n = b.readUInt32LE(p); p += 4;
  const voci = new Map();
  for (let i = 0; i < n; i++) {
    const l = b.readUInt32LE(p); p += 4;
    const nome = b.toString('utf8', p, p + l).replace(/\0+$/, '').replace(/^res:\/\//, ''); p += l;
    const da = Number(b.readBigUInt64LE(p)) + (relativo ? base : 0), lungo = Number(b.readBigUInt64LE(p + 8));
    p += 36; // posizione, lunghezza, md5 e segni
    voci.set(nome, fissa(nome, b.subarray(da, da + lungo)));
  }
  return voci;
}

/* ---- raggruppa: ogni sorgente con i file che l'esportazione ne ricava (.remap, .import, .uid, immagini importate) ---- */
function raggruppa(voci) {
  const gruppi = new Map(), presi = new Set();
  const gruppo = nome => { if (!gruppi.has(nome)) gruppi.set(nome, new Set()); return gruppi.get(nome); };
  for (const [nome, dati] of voci) {
    const m = nome.match(/^(.*)\.(remap|import|uid)$/);
    if (!m || nome.startsWith('.godot/')) continue;
    const g = gruppo(m[1]);
    g.add(nome); presi.add(nome);
    if (m[2] === 'uid') continue;
    for (const r of dati.toString('utf8').matchAll(/"res:\/\/([^"]+)"/g))
      if (voci.has(r[1]) && r[1] !== m[1]) { g.add(r[1]); presi.add(r[1]); }
  }
  for (const nome of voci.keys()) if (!presi.has(nome)) { gruppo(nome).add(nome); }
  return gruppi;
}

/* ---- le regole ---- */
const comeEspressione = g => new RegExp('^' + g.split(/(\*\*\/|\*\*|\*)/).map(x =>
  x === '**/' ? '(?:.*/)?' : x === '**' ? '.*' : x === '*' ? '[^/]*' : x.replace(/[.+^${}()|[\]\\?]/g, '\\$&')).join('') + '$');
const righe = fs.readFileSync(path.join(PROGETTO, 'pacchi.cfg'), 'utf8').split('\n').map(r => r.replace(/#.*/, '').trim()).filter(Boolean);
// «@mezza <pacchi…>»: nella qualità leggera le loro immagini vanno a metà misura; «@intera <percorso>»: queste no
const pacchiDi = segno => new Set(righe.filter(r => r.startsWith(segno + ' ')).flatMap(r => r.split(/\s+/).slice(1)));
const aMeta = pacchiDi('@mezza');
// «@dopo <pacchi…>»: nella piena le loro immagini arrivano prima a metà misura, e intere nel pacco «nitido»
const aDopo = pacchiDi('@dopo');
// «@assaggio <pacco> <percorso>»: serve già prima ma quasi non si vede: nel suo pacco va piccolissima, e quella vera nel
// pacco detto, che all'arrivo la mette al suo posto (nucleo/pacchi.gd)
const assaggi = righe.filter(r => r.startsWith('@assaggio ')).map(r => r.split(/\s+/)).map(([, pacco, percorso]) => ({pacco, re: comeEspressione(percorso)}));
if (assaggi.some(a => !ORDINE.includes(a.pacco))) errori.push('pacchi.cfg, @assaggio: il primo nome deve essere un pacco');
const regole = righe.filter(r => !r.startsWith('@')).map(r => {
    const [pacco, percorso, parte] = r.split(/\s+/);
    if (!ORDINE.includes(pacco) || !percorso || (parte && !PARTI.includes(parte))) errori.push('pacchi.cfg, riga non valida: ' + r);
    return {pacco, re: comeEspressione(percorso || ''), parte};
  });

const intere = righe.filter(r => r.startsWith('@intera ')).map(r => comeEspressione(r.split(/\s+/)[1]));
if ([...aMeta, ...aDopo].some(p => p === 'base' || !ORDINE.includes(p))) errori.push('pacchi.cfg, @mezza e @dopo: «base» non può dipendere dalla qualità e i nomi devono essere di pacchi');

const voci = leggiPck(PCK);
const gruppi = raggruppa(voci);
const {dipendenze, classi} = JSON.parse(fs.readFileSync(DIP, 'utf8'));

/* archi «usa»: quelli veri (Godot, preload, extends, #include) si controllano; i nomi scritti in un testo
   (load a richiesta) servono solo a decidere dove va un file non elencato */
const veri = new Map(), deboli = new Map();
const arco = (dove, da, a) => { if (da !== a && gruppi.has(a)) { if (!dove.has(da)) dove.set(da, new Set()); dove.get(da).add(a); } };
for (const da of gruppi.keys()) {
  for (const a of dipendenze[da] || []) arco(veri, da, a);
  if (!/\.(gd|gdshader|gdshaderinc|tscn|tres)$/.test(da)) continue;
  const testo = fs.readFileSync(path.join(PROGETTO, da), 'utf8');
  for (const m of testo.matchAll(/(?:\bpreload\(\s*|^extends\s+|#include\s+)"(?:res:\/\/)?([^"]+)"/gm)) {
    const a = gruppi.has(m[1]) ? m[1] : path.posix.join(path.posix.dirname(da), m[1]);
    arco(veri, da, a);
  }
  for (const m of testo.matchAll(/res:\/\/([^"'%\s)]+)/g)) arco(deboli, da, m[1]);
}
if ([...gruppi.keys()].some(n => n.endsWith('.gd') && /modelli\/[^"']*\.json/.test(fs.readFileSync(path.join(PROGETTO, n), 'utf8')) && !n.startsWith('strumenti/')))
  errori.push('uno script legge modelli/*.json durante il gioco: quei file non si esportano (export_presets.cfg)');

/* ---- assegnazione ---- */
const esiste = n => gruppi.has(n);
function parteDalNome(nome) {
  const senzaExt = nome.replace(/(\.[^./]+)$/, ''), ext = nome.slice(senzaExt.length);
  if (senzaExt.endsWith('-leggera')) return 'leggera';
  return esiste(senzaExt + '-leggera' + ext) ? 'piena' : 'comune';
}
const posto = new Map(); // sorgente → {pacco, parte}
const liberi = [];
for (const nome of gruppi.keys()) {
  if (nome.startsWith('.godot/') || nome === 'project.binary') { posto.set(nome, {pacco: 'base', parte: 'comune'}); continue; }
  const r = regole.find(x => x.re.test(nome));
  if (classi.includes(nome)) posto.set(nome, {pacco: 'base', parte: 'comune'});
  else if (r) posto.set(nome, {pacco: r.pacco, parte: r.parte || parteDalNome(nome)});
  else liberi.push(nome);
}
const usatoDa = new Map();
for (const archi of [veri, deboli]) for (const [da, insieme] of archi) for (const a of insieme) {
  if (!usatoDa.has(a)) usatoDa.set(a, new Set());
  usatoDa.get(a).add(da);
}
// i liberi seguono chi li usa: si ripete finché qualcosa si muove
for (let mosso = true; mosso;) {
  mosso = false;
  for (const nome of liberi) {
    const chi = [...(usatoDa.get(nome) || [])].map(n => posto.get(n)).filter(Boolean);
    if (!chi.length) continue;
    const pacco = ORDINE[Math.min(...chi.map(x => ORDINE.indexOf(x.pacco)))];
    const parti = new Set(chi.map(x => x.parte));
    const parte = parti.size === 1 ? [...parti][0] : 'comune';
    const prima = posto.get(nome);
    if (!prima || prima.pacco !== pacco || prima.parte !== parte) { posto.set(nome, {pacco, parte}); mosso = true; }
  }
}
const scartati = [];
// immagini chiamate per nome da uno script del gioco (quelli di strumenti/ servono solo a importare)
const testiGioco = [...gruppi.keys()].filter(n => n.endsWith('.gd') && !n.startsWith('strumenti/'))
  .map(n => fs.readFileSync(path.join(PROGETTO, n), 'utf8')).join('\n');
for (const nome of liberi) {
  if (posto.has(nome)) continue;
  if (nome.startsWith('modelli/tex/') && !testiGioco.includes(path.basename(nome))) { scartati.push(nome); continue; }
  note.push(`${nome}: non lo elenca pacchi.cfg e non lo usa nessuno → base`);
  posto.set(nome, {pacco: 'base', parte: 'comune'});
}
if (scartati.length) note.push(`${scartati.length} immagini di modelli/tex che nessun modello usa: lasciate fuori (${scartati.slice(0, 3).join(', ')}…)`);

/* ---- controllo: ciò che si usa deve esserci già ---- */
for (const [da, insieme] of veri) for (const a of insieme) {
  const x = posto.get(da), y = posto.get(a);
  if (!x || !y) continue;
  if (ORDINE.indexOf(y.pacco) > ORDINE.indexOf(x.pacco)) errori.push(`${da} (${x.pacco}) usa ${a}, che arriva dopo (${y.pacco})`);
  else if (y.parte !== 'comune' && y.parte !== x.parte) errori.push(`${da} (${x.pacco}, ${x.parte}) usa ${a}, che c'è solo nella qualità «${y.parte}»`);
}

/* ---- ogni file in un pacco solo ---- */
const pacchi = new Map(), dove = new Map(); // "pacco/parte" → file del pck
for (const [nome, file] of gruppi) {
  const p = posto.get(nome);
  if (!p) continue;
  const chiave = p.pacco + '/' + p.parte;
  if (!pacchi.has(chiave)) pacchi.set(chiave, []);
  for (const f of file) {
    if (dove.has(f) && dove.get(f) !== chiave) errori.push(`${f} finirebbe in due pacchi: ${dove.get(f)} e ${chiave}`);
    if (!dove.has(f)) { dove.set(f, chiave); pacchi.get(chiave).push(f); }
  }
}
for (const f of voci.keys()) if (!dove.has(f) && !scartati.some(s => gruppi.get(s).has(f))) errori.push(`${f}: rimasto fuori da ogni pacco`);
if ([...pacchi.keys()].some(k => k.startsWith('base/') && k !== 'base/comune')) errori.push('il pacco base non può dipendere dalla qualità');

for (const n of note) console.log('  nota: ' + n);
if (errori.length) {
  console.error('✗ pacchi:\n  ' + [...new Set(errori)].slice(0, 40).join('\n  '));
  process.exit(1);
}

/* ---- immagini a metà misura: stesso percorso res://, contenuto diverso nei pacchi piena e leggera ---- */
const ridotte = new Map(); // file del pck → contenuto per la leggera
for (const [nome, file] of gruppi) {
  const p = posto.get(nome);
  if (!p || !aMeta.has(p.pacco) || p.parte === 'piena' || intere.some(re => re.test(nome))) continue;
  for (const f of file) {
    const piccola = mezza(f, voci.get(f));
    if (!piccola) continue;
    const comune = p.pacco + '/comune';
    if (p.parte === 'comune') {
      pacchi.get(comune).splice(pacchi.get(comune).indexOf(f), 1);
      for (const parte of ['piena', 'leggera']) {
        const chiave = p.pacco + '/' + parte;
        if (!pacchi.has(chiave)) pacchi.set(chiave, []);
        pacchi.get(chiave).push(f);
      }
    }
    ridotte.set(f, piccola);
  }
}
console.log(`  immagini a metà misura per la leggera: ${ridotte.size}`);

/* ---- qualità piena: prima la metà misura, poi l'intera nel pacco «nitido» ---- */
const GUADAGNO = 60e3; // sotto, non vale un secondo scarico
const primaPiccole = new Map(), nitide = []; // file del pck → contenuto dell'apertura; res:// delle immagini da rinnovare
for (const [nome, file] of gruppi) {
  const p = posto.get(nome), chiave = p && p.pacco + '/piena';
  if (!p || !aDopo.has(p.pacco) || p.parte === 'leggera' || intere.some(re => re.test(nome))) continue;
  for (const f of file) {
    if (!pacchi.get(chiave)?.includes(f)) continue;
    const piccola = ridotte.get(f) || mezza(f, voci.get(f));
    if (!piccola || voci.get(f).length - piccola.length < GUADAGNO) continue;
    if (!pacchi.has('nitido/piena')) pacchi.set('nitido/piena', []);
    pacchi.get('nitido/piena').push(f);
    primaPiccole.set(f, piccola);
    nitide.push('res://' + nome);
  }
}
console.log(`  immagini che nella piena diventano intere dopo l'apertura: ${nitide.length}`);

/* ---- assaggi: piccolissima dove serve prima, quella vera nel pacco dove si vede ---- */
const minuscole = new Map(), daRinnovare = {}; // «pacco/file del pck» → contenuto; pacco → res:// delle immagini da rinnovare
for (const [nome, file] of gruppi) {
  const p = posto.get(nome), a = p && assaggi.find(x => x.re.test(nome));
  if (!a) continue;
  for (const f of file) {
    let piccola = mezza(f, voci.get(f));
    if (!piccola) continue;
    for (let ancora; (ancora = mezza(f, piccola));) piccola = ancora;
    for (const parte of ['comune', 'piena', 'leggera']) {
      const da = pacchi.get(p.pacco + '/' + parte), i = da ? da.indexOf(f) : -1;
      if (i < 0) continue;
      da.splice(i, 1);
      const verso = a.pacco + '/' + parte;
      if (!pacchi.has(verso)) pacchi.set(verso, []);
      pacchi.get(verso).push(f);
    }
    pacchi.get(p.pacco + '/comune').push(f);
    minuscole.set(p.pacco + '/' + f, piccola);
    (daRinnovare[a.pacco] ||= []).push('res://' + nome);
  }
}

/* ---- scrittura ---- */
const stanza = path.join(LAVORO, 'file');
const sorgente = (f, ridotta, minuscola) => {
  const d = path.join(minuscola ? stanza + '-assaggio' : ridotta ? stanza + '-mezza' : stanza, f);
  fs.mkdirSync(path.dirname(d), {recursive: true});
  if (!fs.existsSync(d)) fs.writeFileSync(d, ridotta || voci.get(f));
  return d;
};
function scrivi(elenco) {
  const file = path.join(LAVORO, 'elenco.json');
  fs.writeFileSync(file, JSON.stringify(elenco));
  execFileSync(GODOT, ['--headless', '--path', PROGETTO, '-s', 'res://strumenti/impacchetta.gd', '--', file, USCITA], {stdio: ['ignore', 'ignore', 'inherit']});
}
const minuscola = (chiave, f) => minuscole.get(chiave.split('/')[0] + '/' + f);
const contenuto = (chiave, f) => minuscola(chiave, f) || (chiave.endsWith('/leggera') ? ridotte.get(f) : chiave.startsWith('nitido/') ? null : primaPiccole.get(f));
const coppie = chiave => pacchi.get(chiave).sort().map(f => ['res://' + f, sorgente(f, contenuto(chiave, f), minuscola(chiave, f))]);
/* i pacchi grossi si dividono in pezzi da circa 2,5 MB, che la pagina scarica insieme (web/scarichi.js). Si taglia in
   ordine di percorso: cambiato un file, di solito cambia un pezzo solo e gli altri restano nella memoria del browser */
const PEZZO = 2.5e6;
function aPezzi(coppie) {
  const pesi = coppie.map(([, f]) => fs.statSync(f).size), quanti = Math.max(1, Math.round(pesi.reduce((a, b) => a + b, 0) / PEZZO));
  const meta = pesi.reduce((a, b) => a + b, 0) / quanti, pezzi = Array.from({length: quanti}, () => []);
  let finora = 0;
  coppie.forEach((c, i) => { pezzi[Math.min(quanti - 1, Math.floor((finora + pesi[i] / 2) / meta))].push(c); finora += pesi[i]; });
  return pezzi.filter(p => p.length);
}
const altri = {}, nomi = {};
for (const chiave of [...pacchi.keys()].sort()) if (chiave !== 'base/comune' && pacchi.get(chiave).length) {
  const pezzi = aPezzi(coppie(chiave));
  nomi[chiave] = pezzi.map((p, i) => {
    const nome = chiave.replace('/', '-') + (pezzi.length > 1 ? '-' + (i + 1) : '') + '.pck';
    altri[nome] = p;
    return nome;
  });
}
scrivi(altri);

const impronta = f => crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex').slice(0, 10);
const lista = {};
for (const pacco of ORDINE.slice(1)) for (const parte of PARTI) for (const nome of nomi[pacco + '/' + parte] || []) {
  const f = path.join(USCITA, nome);
  ((lista[pacco] ||= {})[parte] ||= []).push({nome, versione: impronta(f), peso: fs.statSync(f).size});
}
if (nitide.length) lista.nitido.immagini = nitide.sort();
for (const [pacco, immagini] of Object.entries(daRinnovare)) lista[pacco].immagini = immagini.sort();
const elencoFile = path.join(LAVORO, 'pacchi.json');
fs.writeFileSync(elencoFile, JSON.stringify(lista));
fs.copyFileSync(elencoFile, path.join(USCITA, 'pacchi.json'));
scrivi({'index.pck': [...coppie('base/comune'), ['res://pacchi.json', elencoFile]]});
