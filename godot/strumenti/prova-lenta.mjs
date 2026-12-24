#!/usr/bin/env node
/* Il caricamento di chi ha la rete lenta e la finestra coperta, in un Chrome vero con la memoria vuota.
   La rete: ogni file grosso arriva a pezzi di 10 kB, a --banda kB al secondo per scarico, come fa il server (il diario di
   chi gioca dà 650-850 kB al secondo a ogni file, anche con più file insieme).
   La finestra coperta: appena parte lo scarico della masseria la pagina smette di ricevere fotogrammi per --coperta
   secondi (è ciò che il browser fa a una finestra coperta; qui si fa dalla pagina, sennò l'automazione la tiene viva).
   Uso: node strumenti/prova-lenta.mjs [--dir esporta] [--coperta 0] [--senza-correzione] [--banda 900] [--foto FILE.png]
   Esce con 1 se la masseria non arriva o se, da coperta, il pacco non si è scaricato per intero. */
import fs from 'node:fs';
import path from 'node:path';
import {createRequire} from 'node:module';
import {fileURLToPath} from 'node:url';
import {apri, BASE} from './cancello-finto.mjs';
import {CAMBI} from './scarico-continuo.mjs';

const QUI = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const arg = (nome, altrimenti) => { const i = process.argv.indexOf('--' + nome); return i < 0 ? altrimenti : (process.argv[i + 1] || ''); };
const DIR = path.resolve(arg('dir', path.join(QUI, 'esporta')));
const BANDA = Number(arg('banda', '900')), COPERTA = Number(arg('coperta', '0')), SENZA = process.argv.includes('--senza-correzione');
const playwright = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');

const t0 = Date.now(), secondi = () => ((Date.now() - t0) / 1000).toFixed(1);
const chiesti = {};
const server = await apri(DIR, {svelto: false, extra(q, r, u) {
  if (!u.startsWith(BASE)) return false;
  const nome = u.slice(BASE.length);
  if (SENZA && nome === 'index.js') {
    let t = fs.readFileSync(path.join(DIR, nome), 'utf8');
    for (const [prima, dopo] of CAMBI) t = t.replace(dopo, () => prima);
    r.writeHead(200, {'Content-Type': 'text/javascript', 'Content-Length': Buffer.byteLength(t), 'Cache-Control': 'no-store'});
    r.end(t);
    return true;
  }
  if (!/\.(pck|wasm\.gz)$/.test(nome) || !fs.existsSync(path.join(DIR, nome))) return false;
  chiesti[nome] ??= {volte: 0, a: secondi()};
  chiesti[nome].volte++;
  const dati = fs.readFileSync(path.join(DIR, nome));
  r.writeHead(200, {'Content-Type': nome.endsWith('.gz') ? 'application/octet-stream' : 'application/octet-stream', 'Content-Length': dati.length, 'Cache-Control': 'no-store'});
  const inizio = Date.now();
  let i = 0;
  const giro = setInterval(() => {
    // tanti pezzi da 10 kB quanti ne tocca il tempo passato: il passo dell'orologio di Node non conta
    const dovuti = Math.min(dati.length, (Date.now() - inizio) * BANDA);
    while (i < dovuti) { r.write(dati.subarray(i, i + 10240)); i += 10240; }
    if (i >= dati.length) { clearInterval(giro); r.end(); }
  }, 10);
  r.on('close', () => clearInterval(giro));
  return true;
}});

// sul Mac il Chrome installato, con la finestra; altrove (prova della prova) Chromium senza scheda grafica
const browser = process.platform === 'darwin'
  ? await playwright.chromium.launch({channel: 'chrome', headless: false, args: ['--use-angle=metal']})
  : await playwright.chromium.launch({args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader']});
const pagina = await (await browser.newContext({viewport: {width: 1280, height: 800}})).newPage();
pagina.on('pageerror', e => console.log(secondi() + ' s  ✗ ' + e.message.slice(0, 200)));
pagina.on('console', m => { if (/Pacco|SCRIPT ERROR/.test(m.text())) console.log(secondi() + ' s  ' + m.text().slice(0, 200)); });
pagina.on('crash', () => console.log(secondi() + ' s  ✗ la pagina si è chiusa'));
await pagina.addInitScript(() => {
  addEventListener('ninetta-aperto', () => { window.__aperta = true; });
  addEventListener('ninetta-scaricati', e => { window.__scaricati = e.detail; });
  const vero = window.requestAnimationFrame.bind(window), tenuti = [];
  window.__copri = si => { window.__coperta = si; if (!si) tenuti.splice(0).forEach(cb => vero(cb)); };
  window.requestAnimationFrame = cb => window.__coperta ? (tenuti.push(cb), 0) : vero(cb);
});
console.log(`== Chrome ${browser.version()}, memoria vuota, rete ${BANDA} kB/s, ${COPERTA ? `coperta per ${COPERTA} s` : 'finestra in vista'}${SENZA ? ', SENZA la correzione (com\'era prima)' : ''}`);
await pagina.goto(`http://127.0.0.1:${server.address().port}${BASE}?qualita=piena`);
const stato = () => pagina.evaluate(() => ({
  velo: !!document.getElementById('attesa') && !document.getElementById('attesa').classList.contains('via'),
  testo: document.getElementById('attesa-testo')?.textContent || '',
  barra: Math.round(1000 * Number(/scaleX\(([\d.]+)\)/.exec(document.getElementById('attesa-barra')?.style.transform || '')?.[1] || 0)) / 10,
  intero: !!window.__scaricati, aperta: !!window.__aperta,
}));
const aspetta = ms => new Promise(si => setTimeout(si, ms));
let esito = true;
if (COPERTA) {
  while (!Object.keys(chiesti).some(n => n.startsWith('fuori-piena')) && secondi() < 120) await aspetta(100);
  await aspetta(1000);
  await pagina.evaluate(() => window.__copri(true));
  const prima = await stato();
  console.log(`${secondi()} s  coperta (barra ${prima.barra}%)`);
  await aspetta(COPERTA * 1000);
  const dopo = await stato();
  console.log(`${secondi()} s  ancora coperta: barra ${dopo.barra}%, ciò che serve alla masseria scaricato per intero: ${dopo.intero ? 'sì' : 'NO'}`);
  if (!dopo.intero) esito = false;
  await pagina.evaluate(() => window.__copri(false));
  console.log(`${secondi()} s  di nuovo in vista`);
}
let ultimo = '', tolto = 0;
let arrivata = '';
while (Number(secondi()) < 240 && !arrivata) {
  await aspetta(500);
  const s = await stato();
  if (s.aperta) arrivata = secondi();
  const passo = s.testo + Math.floor(s.barra / 5);
  if (s.velo && passo !== ultimo) { ultimo = passo; console.log(`${secondi()} s  ${s.testo} (barra ${s.barra}%)`); }
  if (!s.velo && !tolto) { tolto = secondi(); console.log(`${tolto} s  schermata d'attesa tolta`); }
}
console.log('   scaricato prima della masseria: ' + await pagina.evaluate(() => window.__scaricati));
await aspetta(8000);
for (const [n, c] of Object.entries(chiesti)) console.log(`   ${n}: chiesto a ${c.a} s${c.volte > 1 ? `, ${c.volte} VOLTE` : ''}`);
if (arg('foto', '')) await pagina.screenshot({path: arg('foto'), timeout: 60000}).catch(e => console.log('  foto non riuscita: ' + e.message.split('\n')[0]));
console.log(arrivata && esito ? `✓ masseria aperta a ${arrivata} s` : `✗ ${arrivata ? 'da coperta lo scarico si è fermato' : 'la masseria non arriva'}`);
await browser.close();
server.close();
process.exit(arrivata && esito ? 0 : 1);
