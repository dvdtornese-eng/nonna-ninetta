#!/usr/bin/env node
/* Il gioco in Safari dentro il simulatore di iPhone (serve un Mac con Xcode; gira in .github/workflows/prova-iphone.yml).
   Il server di prova mette in pagina uno script che dà i passi al regista (prove/regista.gd) e rimanda qui le righe della
   console; le foto le scatta il simulatore. Il simulatore usa il motore vero di Safari ma la scheda grafica del Mac: dice se
   il gioco parte, si vede e non dà errori, non quanto va veloce né quanta memoria regge un telefono vero.
   Ogni 5 s la pagina dice a che punto è («battito»): se il gioco si ferma si legge dove, anche senza foto.
   Uso: node strumenti/prova-iphone.mjs [--dir esporta] [--foto CARTELLA] [--qualita leggera|piena] [--attesa 240]
     [--pagina prima.html]  un'altra pagina del gioco, solo foto dopo l'attesa: serve da confronto (è il gioco three.js)
     [--apri "xvfb-run -a …/MiniBrowser"]  un altro browser con lo stesso motore, senza simulatore né foto (su Linux: webkit2gtk) */
import fs from 'node:fs';
import path from 'node:path';
import {execFileSync, spawn} from 'node:child_process';
import {fileURLToPath} from 'node:url';
import {apri, servito, BASE} from './cancello-finto.mjs';

const QUI = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const arg = (nome, altrimenti) => { const i = process.argv.indexOf('--' + nome); return i < 0 ? altrimenti : (process.argv[i + 1] || ''); };
const FOTO = path.resolve(arg('foto', '/tmp/ninetta-iphone')), QUALITA = arg('qualita', 'leggera'), ATTESA = Number(arg('attesa', '240')) * 1000, APRI = arg('apri', ''), PAGINA_SOLA = arg('pagina', '');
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
  const testo = id => { const e = document.getElementById(id); return e && !e.hidden && e.offsetParent !== null ? e.textContent.trim() : ''; };
  let battiti = 0;
  setInterval(() => { if (++battiti < 60) manda('log PROVA battito attesa «' + testo('attesa-testo') + '» avviso «' + testo('guasto-titolo') + '»'); }, 5000);
  const dopo = (oggetto, nome) => { const vera = oggetto[nome]; if (!vera) return manda('log PROVA manca ' + nome);
    oggetto[nome] = function (...x) { const t = performance.now(); manda('log PROVA ' + nome + ' inizia'); const p = vera.apply(this, x);
      p.then(() => manda('log PROVA ' + nome + ' finisce in ' + Math.round(performance.now() - t) + ' ms'), e => manda('error ' + nome + ': ' + e)); return p; }; };
  for (const nome of ['instantiateStreaming', 'instantiate', 'compile']) dopo(WebAssembly, nome);
  try { const g = document.createElement('canvas').getContext('webgl2'), i = g && g.getExtension('WEBGL_debug_renderer_info');
    manda('log PROVA webgl2 ' + (g ? g.getParameter(i ? i.UNMASKED_RENDERER_WEBGL : g.RENDERER) : 'manca')); } catch (e) { manda('error webgl2: ' + e); }
  try { const t = performance.now(), a = indexedDB.open('prova-archivio');
    a.onsuccess = () => manda('log PROVA archivio aperto in ' + Math.round(performance.now() - t) + ' ms'); a.onerror = () => manda('error archivio: ' + a.error); } catch (e) { manda('error archivio: ' + e); }
  manda('log PROVA pagina ' + navigator.userAgent + ' ' + innerWidth + 'x' + innerHeight + ' @' + devicePixelRatio);
})();`;

const simctl = (...x) => execFileSync('xcrun', ['simctl', ...x], {encoding: 'utf8', timeout: 240000});
fs.mkdirSync(FOTO, {recursive: true});
/* la foto in caratteri (scuro → chiaro): nel registro si capisce che cosa si vede anche senza scaricare i file */
function caratteri(file) {
  const bmp = path.join(FOTO, 'piccola.bmp');
  execFileSync('sips', ['-z', '40', '46', '-s', 'format', 'bmp', file, '--out', bmp], {stdio: 'ignore'});
  const b = fs.readFileSync(bmp), inizio = b.readUInt32LE(10), l = b.readInt32LE(18), a = b.readInt32LE(22), passo = b.readUInt16LE(28) / 8;
  const riga = Math.ceil(l * passo / 4) * 4;
  fs.rmSync(bmp);
  return Array.from({length: Math.abs(a)}, (_, y) => Array.from({length: l}, (_, x) => {
    const k = inizio + (a > 0 ? a - 1 - y : y) * riga + x * passo;
    return ' .:-=+*#%@'[Math.min(9, Math.floor((b[k] * 0.11 + b[k + 1] * 0.59 + b[k + 2] * 0.3) / 25.6))];
  }).join('')).join('\n');
}
const scatta = nome => { const file = path.join(FOTO, nome + '.png'); if (!APRI) try { simctl('io', 'booted', 'screenshot', file); console.log(caratteri(file)); } catch (e) { console.log('  avviso foto non riuscita: ' + e.message.split('\n')[0]); } };

let t0 = 0, finito = false, ultimo = '', altre = 0;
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
    if (riga.startsWith('PROVA ')) { if (!riga.startsWith('PROVA battito') || riga !== ultimo) console.log(secondi() + '  ' + riga.slice(6)); ultimo = riga; }
    else if (tipo === 'error' || /SCRIPT ERROR|SHADER ERROR|^ERROR:|Content Security Policy/.test(riga)) { errori.push(riga); console.log(secondi() + '  ✗ ' + riga); }
    else if (altre++ < 40) console.log(secondi() + '  · ' + riga);
    r.writeHead(200, {'Content-Type': 'text/plain'});
    r.end(torna);
  });
  return true;
}

const server = await apri(path.resolve(arg('dir', path.join(QUI, 'esporta'))), {extra: registro, testa: '<script src="prova-iphone.js"></script>'});
if (PAGINA_SOLA) {
  console.log(`== iPhone simulato, solo ${PAGINA_SOLA}`);
  simctl('openurl', 'booted', `http://127.0.0.1:${server.address().port}${BASE}../${PAGINA_SOLA}`);
  await new Promise(si => setTimeout(si, ATTESA));
  scatta(path.basename(PAGINA_SOLA, '.html'));
  process.exit(0);
}
const indirizzo = `http://127.0.0.1:${server.address().port}${BASE}?prova=1&auto=0&qualita=${QUALITA}`;
console.log(`== ${APRI ? 'browser ' + APRI : 'iPhone simulato'}, qualità ${QUALITA}`);
t0 = Date.now();
const altro = APRI ? spawn(APRI.split(' ')[0], [...APRI.split(' ').slice(1), indirizzo], {stdio: 'ignore', detached: true}) : null;
if (!altro) simctl('openurl', 'booted', indirizzo);
while (!finito && Date.now() < t0 + ATTESA) await new Promise(si => setTimeout(si, 500));
if (!finito) { errori.push('la prova non è arrivata in fondo'); scatta(QUALITA + '-bloccato'); }
console.log(`  scaricati ${(servito.byte / 1048576).toFixed(1)} MB · errori ${errori.length}\n${errori.length ? '✗' : '✓'} prova iPhone ${QUALITA}`);
server.close();
if (altro) { try { process.kill(-altro.pid); } catch { /* già chiuso */ } }
process.exit(errori.length ? 1 : 0);
