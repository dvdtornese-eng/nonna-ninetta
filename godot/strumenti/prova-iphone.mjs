#!/usr/bin/env node
/* Il gioco in Safari dentro il simulatore di iPhone (serve un Mac con Xcode; gira in .github/workflows/prova-iphone.yml).
   Il server di prova mette in pagina uno script che dà i passi al regista (prove/regista.gd) e rimanda qui le righe della
   console; le foto le scatta il simulatore. Il simulatore usa il motore vero di Safari ma la scheda grafica del Mac: dice se
   il gioco parte, si vede e non dà errori, non quanto va veloce né quanta memoria regge un telefono vero.
   Uso: node strumenti/prova-iphone.mjs [--dir esporta] [--foto CARTELLA] [--qualita leggera|piena] [--attesa 240] */
import fs from 'node:fs';
import path from 'node:path';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {apri, servito, BASE} from './cancello-finto.mjs';

const QUI = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const arg = (nome, altrimenti) => { const i = process.argv.indexOf('--' + nome); return i < 0 ? altrimenti : (process.argv[i + 1] || ''); };
const FOTO = path.resolve(arg('foto', '/tmp/ninetta-iphone')), QUALITA = arg('qualita', 'leggera'), ATTESA = Number(arg('attesa', '240')) * 1000;
const PASSI = [{attendi: 'mondo_pronto'}, {aspetta: 7}, {misure: 'arrivo'}, {foto: 'arrivo'}, {vista: ['archivio']}, {aspetta: 1}, {foto: 'ricette'},
  {salta: 'orto'}, {aspetta: 3}, {foto: 'orto'}, {misure: 'orto'}, {salta: 'forno'}, {aspetta: 5}, {foto: 'forno'}, {misure: 'forno'},
  {salta: 'focolare'}, {ora: 0.93}, {aspetta: 4}, {foto: 'focolare-notte'}, {salta: 'pozzo'}, {aspetta: 4}, {foto: 'pozzo-notte'}, {misure: 'pozzo-notte'}];

/* gira nella pagina, prima di ogni altro script */
const PAGINA = `(() => {
  window.passiProva = ${JSON.stringify(JSON.stringify(PASSI))};
  let coda = Promise.resolve();
  const manda = riga => { coda = coda.then(() => fetch('/prova-registro', {method: 'POST', body: riga})).then(r => r.text()).then(t => { if (t) window.provaFotoFatta = t; }).catch(() => {}); };
  for (const tipo of ['log', 'warn', 'error', 'info']) { const vero = console[tipo].bind(console); console[tipo] = (...x) => { vero(...x); manda(tipo + ' ' + x.map(String).join(' ').slice(0, 600)); }; }
  addEventListener('error', e => manda('error pagina: ' + (e.message || 'risorsa non caricata ' + (e.target?.src || e.target?.href || ''))), true);
  addEventListener('unhandledrejection', e => manda('error promessa: ' + (e.reason?.message || e.reason)));
  addEventListener('ninetta-partito', () => manda('log PROVA motore'));
  manda('log PROVA pagina ' + navigator.userAgent + ' ' + innerWidth + 'x' + innerHeight + ' @' + devicePixelRatio);
})();`;

const simctl = (...x) => execFileSync('xcrun', ['simctl', ...x], {encoding: 'utf8', timeout: 240000});
fs.mkdirSync(FOTO, {recursive: true});
const scatta = nome => { try { simctl('io', 'booted', 'screenshot', path.join(FOTO, nome + '.png')); } catch (e) { console.log('  avviso foto non riuscita: ' + e.message.split('\n')[0]); } };

let t0 = 0, finito = false;
const errori = [];
const secondi = () => ((Date.now() - t0) / 1000).toFixed(1).padStart(6) + ' s';
function registro(q, r, u) {
  if (u === BASE + 'prova-iphone.js') { r.writeHead(200, {'Content-Type': 'text/javascript; charset=utf-8'}); r.end(PAGINA); return true; }
  if (u !== '/prova-registro') return false;
  let corpo = '';
  q.on('data', x => { corpo += x; });
  q.on('end', () => {
    const tipo = corpo.slice(0, corpo.indexOf(' ')), riga = corpo.slice(corpo.indexOf(' ') + 1);
    let torna = '';
    if (riga.startsWith('PROVA foto ')) { torna = riga.slice(11).trim(); scatta(QUALITA + '-' + path.basename(torna, '.png')); }
    if (riga === 'PROVA fine') finito = true;
    if (riga.startsWith('PROVA ')) console.log(secondi() + '  ' + riga.slice(6));
    else if (tipo === 'error' || /SCRIPT ERROR|SHADER ERROR|^ERROR:|Content Security Policy/.test(riga)) { errori.push(riga); console.log(secondi() + '  ✗ ' + riga); }
    r.writeHead(200, {'Content-Type': 'text/plain'});
    r.end(torna);
  });
  return true;
}

const server = await apri(path.resolve(arg('dir', path.join(QUI, 'esporta'))), {extra: registro, testa: '<script src="prova-iphone.js"></script>'});
const indirizzo = `http://127.0.0.1:${server.address().port}${BASE}?prova=1&auto=0&qualita=${QUALITA}`;
console.log(`== iPhone simulato, qualità ${QUALITA}`);
t0 = Date.now();
simctl('openurl', 'booted', indirizzo);
while (!finito && Date.now() < t0 + ATTESA) await new Promise(si => setTimeout(si, 500));
if (!finito) { errori.push('la prova non è arrivata in fondo'); scatta(QUALITA + '-bloccato'); }
console.log(`  scaricati ${(servito.byte / 1048576).toFixed(1)} MB · errori ${errori.length}\n${errori.length ? '✗' : '✓'} prova iPhone ${QUALITA}`);
server.close();
process.exit(errori.length ? 1 : 0);
