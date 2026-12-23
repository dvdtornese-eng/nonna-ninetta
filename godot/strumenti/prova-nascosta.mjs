#!/usr/bin/env node
/* Il gioco si carica anche mentre chi gioca guarda un'altra scheda o un'altra finestra?
   La scheda qui è nascosta davvero (document.hidden, nessun fotogramma), come nel diario di chi gioca: si parla al
   browser senza Playwright, che tiene ogni pagina «in vista». La rete è lenta come in prova-lenta.mjs.
   Uso: node strumenti/prova-nascosta.mjs [--dir esporta] [--dopo 3] [--banda 900] [--massimo 180] [--senza-battito]
   Esce con 1 se con la scheda nascosta la masseria non si apre, se poi il gioco nascosto non riposa, o se tornando
   in vista non riparte. */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import {spawn} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {apri, BASE} from './cancello-finto.mjs';

const QUI = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const arg = (nome, altrimenti) => { const i = process.argv.indexOf('--' + nome); return i < 0 ? altrimenti : (process.argv[i + 1] || ''); };
const DIR = path.resolve(arg('dir', path.join(QUI, 'esporta')));
const DOPO = Number(arg('dopo', '3')), BANDA = Number(arg('banda', '900')), MASSIMO = Number(arg('massimo', '180'));
const SENZA = process.argv.includes('--senza-battito');
const MAC = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const CHROME = process.env.CHROME || (fs.existsSync(MAC) ? MAC : '/opt/pw-browsers/chromium');
const aspetta = ms => new Promise(si => setTimeout(si, ms));

const server = await apri(DIR, {extra(q, r, u) {
  if (!u.startsWith(BASE)) return false;
  const nome = u.slice(BASE.length);
  if (SENZA && nome === 'battito.js') { r.writeHead(404); r.end(); return true; }
  if (!/\.(pck|wasm\.gz)$/.test(nome) || !fs.existsSync(path.join(DIR, nome))) return false;
  const dati = fs.readFileSync(path.join(DIR, nome)), inizio = Date.now();
  r.writeHead(200, {'Content-Type': 'application/octet-stream', 'Content-Length': dati.length, 'Cache-Control': 'no-store'});
  let i = 0;
  const giro = setInterval(() => {
    const dovuti = Math.min(dati.length, (Date.now() - inizio) * BANDA);
    while (i < dovuti) { r.write(dati.subarray(i, i + 10240)); i += 10240; }
    if (i >= dati.length) { clearInterval(giro); r.end(); }
  }, 10);
  r.on('close', () => clearInterval(giro));
  return true;
}});

const profilo = fs.mkdtempSync(path.join(os.tmpdir(), 'nascosta-'));
const chrome = spawn(CHROME, ['--remote-debugging-port=0', '--user-data-dir=' + profilo, '--no-first-run', '--no-default-browser-check',
  '--window-size=1280,900', ...(process.platform === 'darwin' ? ['--use-angle=metal'] : ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader']),
  'about:blank'], {stdio: 'ignore'});
const porta = path.join(profilo, 'DevToolsActivePort');
for (let i = 0; i < 100 && !fs.existsSync(porta); i++) await aspetta(100);
await aspetta(300);
const [numero, via] = fs.readFileSync(porta, 'utf8').split('\n');
const ws = new WebSocket(`ws://127.0.0.1:${numero}${via}`);
await new Promise((si, no) => { ws.onopen = si; ws.onerror = no; });
let n = 0;
const attese = new Map(), errori = [];
ws.onmessage = m => {
  const d = JSON.parse(m.data);
  if (d.id && attese.has(d.id)) { attese.get(d.id)(d); attese.delete(d.id); }
  if (d.method === 'Runtime.exceptionThrown') errori.push(d.params.exceptionDetails.text);
};
const manda = (method, params = {}, sessionId) => new Promise((si, no) => {
  attese.set(++n, d => d.error ? no(new Error(method + ': ' + d.error.message)) : si(d.result));
  ws.send(JSON.stringify({id: n, method, params, sessionId}));
});
const {targetId} = await manda('Target.createTarget', {url: 'about:blank'});
const {sessionId} = await manda('Target.attachToTarget', {targetId, flatten: true});
await manda('Runtime.enable', {}, sessionId);
await manda('Page.enable', {}, sessionId);
await manda('Page.addScriptToEvaluateOnNewDocument', {source: 'addEventListener("ninetta-aperto", () => { window.__aperta = true; });'}, sessionId);
await manda('Page.navigate', {url: `http://127.0.0.1:${server.address().port}${BASE}?qualita=piena`}, sessionId);
const t0 = Date.now(), secondi = () => ((Date.now() - t0) / 1000).toFixed(1);
const stato = async () => (await manda('Runtime.evaluate', {returnByValue: true, expression: `(() => {
  const a = document.getElementById('attesa');
  return {nascosta: document.hidden, aperta: !!window.__aperta, velo: !!a && !a.classList.contains('via'), testo: document.getElementById('attesa-testo')?.textContent || '',
    barra: Math.round(1000 * Number(/scaleX\\(([\\d.]+)\\)/.exec(document.getElementById('attesa-barra')?.style.transform || '')?.[1] || 0)) / 10,
    vita: performance.getEntriesByType('resource').some(r => /vita-/.test(r.name))};
})()`}, sessionId)).result.value;
await aspetta(DOPO * 1000);
await manda('Target.activateTarget', {targetId: (await manda('Target.createTarget', {url: 'about:blank'})).targetId});
await aspetta(500);
let s = await stato(), ultimo = '', nascosta = s.nascosta;
console.log(`== ${(await manda('Browser.getVersion')).product}, rete ${BANDA} kB/s, scheda nascosta da ${secondi()} s: ${nascosta ? 'sì' : 'NO'}${SENZA ? ', SENZA il battito (com\'era prima)' : ''}`);
while (Number(secondi()) < MASSIMO && !s.aperta) {
  await aspetta(1000);
  const prima = s;
  s = await stato();
  nascosta &&= s.nascosta;
  const passo = s.testo + Math.floor(s.barra / 5);
  if (s.velo && passo !== ultimo) { ultimo = passo; console.log(`${secondi()} s  ${s.testo} (barra ${s.barra}%)`); }
  if (prima.velo && !s.velo) console.log(`${secondi()} s  velo tolto`);
}
console.log(`${secondi()} s  ${s.aperta ? 'masseria aperta' : `ferma alla barra ${s.barra}%, velo ${s.velo ? 'ancora su' : 'tolto'}`}`);
// aperta la masseria, da nascosti si riposa; tornando in vista si riparte
const giri = async ms => {
  const conta = () => manda('Runtime.evaluate', {returnByValue: true, expression: 'window.__giri'}, sessionId).then(r => r.result.value);
  const a = await conta(); await aspetta(ms); return await conta() - a;
};
let fermi = 0, vivi = 0;
if (s.aperta) {
  await manda('Runtime.evaluate', {expression: 'window.__giri = 0; { const f = requestAnimationFrame; window.requestAnimationFrame = g => { window.__giri++; return f(g); }; } 0'}, sessionId);
  await aspetta(1000);
  fermi = await giri(3000);
  await manda('Target.activateTarget', {targetId});
  await aspetta(1000);
  vivi = await giri(3000);
  console.log(`aperta e nascosta: ${fermi} fotogrammi in 3 s · tornata in vista: ${vivi}`);
}
const bene = nascosta && s.aperta && fermi <= 1 && vivi > 0 && !errori.length;
for (const e of errori.slice(0, 5)) console.log('  ✗ ' + e);
console.log(bene ? '✓ caricato con la scheda sempre nascosta' : `✗ ${!nascosta ? 'la scheda non era nascosta: prova non valida' : !s.aperta ? 'con la scheda nascosta il caricamento si ferma' : fermi > 1 ? 'aperta e nascosta, il gioco non riposa' : !vivi ? 'tornata in vista, il gioco non riparte' : 'errori nella pagina'}`);
chrome.kill();
server.close();
await aspetta(500);
fs.rmSync(profilo, {recursive: true, force: true, maxRetries: 5});
process.exit(bene ? 0 : 1);
