#!/usr/bin/env node
/* Lo scarico appeso, com'è successo su un iPhone vero (24/12): la prima volta ogni file si ferma a un terzo, senza errore
   e senza chiudersi. La pagina se ne deve accorgere, richiederlo e consegnare byte giusti. Non si aspetta la masseria.
   Poi: chi ricarica dopo una rete lenta non resta in qualità leggera (?rete=lenta la scrive scarichi.js), e quale
   qualità tocca a iPhone, iPad e Mac.
   Uso: node strumenti/prova-appesa.mjs [--dir esporta] [--attesa 30]. Esce con 1 se resta fermo. */
import fs from 'node:fs';
import path from 'node:path';
import {createRequire} from 'node:module';
import {fileURLToPath} from 'node:url';
import {apri, BASE} from './cancello-finto.mjs';

const QUI = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const arg = (nome, altrimenti) => { const i = process.argv.indexOf('--' + nome); return i < 0 ? altrimenti : process.argv[i + 1]; };
const DIR = path.resolve(arg('dir', path.join(QUI, 'esporta'))), ATTESA = Number(arg('attesa', '30'));
const playwright = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');

const chiesti = {};
const server = await apri(DIR, {svelto: false, extra(q, r, u) {
  const nome = u.slice(BASE.length);
  if (!u.startsWith(BASE) || !/\.(pck|wasm\.gz|pck\.gz)$/.test(nome) || !fs.existsSync(path.join(DIR, nome))) return false;
  chiesti[nome] = (chiesti[nome] || 0) + 1;
  if (chiesti[nome] > 1) return false; // dalla seconda volta il file arriva intero
  const dati = fs.readFileSync(path.join(DIR, nome));
  r.writeHead(200, {'Content-Type': 'application/octet-stream', 'Content-Length': dati.length, 'Cache-Control': 'no-store'});
  r.write(dati.subarray(0, Math.floor(dati.length / 3))); // e poi silenzio, a connessione aperta
  return true;
}});
const indirizzo = 'http://127.0.0.1:' + server.address().port + BASE;
const browser = await playwright.chromium.launch();
let bene = true;
const esito = (ok, che) => { console.log((ok ? '  ✓ ' : '  ✗ ') + che); bene &&= ok; };

const pagina = await browser.newPage({viewport: {width: 390, height: 844}});
await pagina.addInitScript(() => addEventListener('ninetta-scaricati', e => { window.arrivato = e.detail; }));
await pagina.goto(indirizzo + '?qualita=leggera');
const detto = await pagina.waitForFunction(() => window.arrivato, null, {timeout: ATTESA * 1000}).then(v => v.jsonValue(), () => '');
const due = Object.values(chiesti).filter(v => v >= 2).length;
esito(!!detto && due >= 5, `scarichi appesi: ${detto || 'ancora fermi dopo ' + ATTESA + ' s'}, ${due} file richiesti di nuovo`);
await pagina.close();

for (const [dopo, attesa] of [['?rete=lenta&qualita=leggera', ''], ['?qualita=leggera', 'leggera']]) {
  const p = await browser.newPage();
  await p.route(/\.(pck|gz|php)(\?|$)/, r => r.abort());
  await p.goto(indirizzo + dopo);
  const q = await p.evaluate(() => new URLSearchParams(location.search).get('qualita') || '');
  esito(q === attesa, `ricaricando con ${dopo}: qualità ${q || 'decisa di nuovo'}`);
  await p.close();
}

/* chi parte in piena e chi in leggera: la domanda la fanno sia scarichi.js sia il gioco (ponte.js, debole) */
const SAFARI = (os, v) => `Mozilla/5.0 (iPhone; CPU iPhone OS ${os} like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/${v} Mobile/15E148 Safari/604.1`;
const IPAD = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.3 Safari/605.1.15';
for (const [chi, userAgent, hasTouch, cadute, debole] of [['iPhone di oggi', SAFARI('18_6', '27.0'), true, 0, false], ['iPhone vecchio', SAFARI('16_7', '16.6'), true, 0, true],
  ['iPad', IPAD, true, 0, false], ['Mac con quattro core', IPAD, false, 0, true], ['iPhone caduto una volta', SAFARI('18_6', '27.0'), true, 1, false], ['iPhone caduto due volte', SAFARI('18_6', '27.0'), true, 2, true]]) {
  const contesto = await browser.newContext({userAgent, hasTouch, viewport: {width: 390, height: 664}});
  await contesto.addInitScript(() => Object.defineProperty(navigator, 'hardwareConcurrency', {get: () => 4}));
  await contesto.addInitScript(() => Object.defineProperty(navigator, 'deviceMemory', {get: () => undefined}));
  if (hasTouch) await contesto.addInitScript(() => Object.defineProperty(navigator, 'maxTouchPoints', {get: () => 5})); // come iOS; qui sarebbe 1
  const p = await contesto.newPage();
  await p.route(/\.(pck|gz)(\?|$)|spedisci\.php/, r => r.abort());
  await p.goto(indirizzo);
  // una caduta: la pagina muore senza dire niente, e al ritorno il segno «viva» c'è ancora
  for (let i = 0; i < cadute; i++) {
    const segno = await p.evaluate(() => localStorage.getItem('ninetta-viva'));
    await p.addInitScript(s => { if (!sessionStorage.getItem('fatto' + s)) { sessionStorage.setItem('fatto' + s, '1'); localStorage.setItem('ninetta-viva', s); } }, segno);
    await p.reload();
  }
  const visto = await p.evaluate(() => window.NinettaPonte.debole());
  esito(visto === debole, `${chi}: qualità ${visto ? 'leggera' : 'piena'}`);
  await contesto.close();
}

/* nel riquadro del sito: sul telefono il gioco fa togliere le barre da solo, dal computer no; la ✕ le riporta */
for (const [chi, opzioni, atteso] of [['telefono nel sito', {hasTouch: true, isMobile: true, viewport: {width: 390, height: 664}}, true], ['computer nel sito', {viewport: {width: 1280, height: 800}}, false]]) {
  const contesto = await browser.newContext(opzioni);
  const p = await contesto.newPage();
  await p.route(/\.(pck|gz)(\?|$)|spedisci\.php/, r => r.abort());
  await p.route('**/dashboard/', r => r.fulfill({contentType: 'text/html', body: `<!doctype html><script>addEventListener('message', e => {
    if (e.origin === location.origin && e.data.app === 'nonna-ninetta' && e.data.tornil === 'immersa') document.documentElement.classList.toggle('app-immersa', e.data.si); });</script>
    <iframe src="${new URL(indirizzo).pathname}" style="width:100%;height:400px"></iframe>`}));
  await p.goto(new URL('/dashboard/', indirizzo).href);
  await p.waitForTimeout(800);
  const gioco = p.frames()[1], visto = await gioco.evaluate(() => window.NinettaPonte.immersa());
  await p.evaluate(() => document.documentElement.classList.remove('app-immersa'));
  await p.waitForTimeout(300);
  esito(visto === atteso && !await gioco.evaluate(() => window.NinettaPonte.immersa()), `${chi}: ${visto ? 'barre tolte' : 'barre al loro posto'}`);
  await contesto.close();
}
await browser.close();
server.closeAllConnections?.();
server.close();
process.exit(bene ? 0 : 1);
