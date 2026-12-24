#!/usr/bin/env node
/* Lo scarico appeso, com'è successo su un iPhone vero (24/12): la prima volta ogni file si ferma a un terzo, senza errore
   e senza chiudersi. La pagina se ne deve accorgere, richiederlo e consegnare byte giusti. Non si aspetta la masseria.
   Poi: chi ricarica dopo una rete lenta non resta in qualità leggera (?rete=lenta la scrive scarichi.js).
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
await browser.close();
server.closeAllConnections?.();
server.close();
process.exit(bene ? 0 : 1);
