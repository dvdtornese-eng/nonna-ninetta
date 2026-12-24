#!/usr/bin/env node
/* Quanto ci mette ad aprirsi, e dove se ne va il tempo: programmi grafici compilati, immagini caricate, attese del server.
   Serve su un Mac (o su una macchina con una scheda grafica vera): lì compilare gli shader costa molto più che qui.
   Uso: node strumenti/prova-tempi.mjs [--dir esporta] [--browser chromium|webkit] [--qualita leggera|piena] [--attesa 300]
     [--telefono]  come un iPhone: schermo 390×664 a densità 3, col dito, e la qualità la sceglie il gioco
     [--argomenti "--use-angle=metal"] [--foto FILE.png]      PLAYWRIGHT=cartella del pacchetto, se non è quello di sistema */
import path from 'node:path';
import {createRequire} from 'node:module';
import {fileURLToPath} from 'node:url';
import {apri, servito, BASE} from './cancello-finto.mjs';

const QUI = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const arg = (nome, altrimenti) => { const i = process.argv.indexOf('--' + nome); return i < 0 ? altrimenti : (process.argv[i + 1] || ''); };
const BROWSER = arg('browser', 'chromium'), QUALITA = arg('qualita', 'piena'), ATTESA = Number(arg('attesa', '300')) * 1000;
const TELEFONO = process.argv.includes('--telefono');
const playwright = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright');

/* gira nella pagina prima del gioco: conta e cronometra le chiamate lente della grafica */
function spia() {
  const s = window.spia = {programmi: 0, shader: 0, testo: 0, ms: {}, volte: {}, piuLungo: 0, fotogrammi: 0};
  const P = WebGL2RenderingContext.prototype;
  s.lente = [];
  const testi = new WeakMap(), pezzi = new WeakMap();
  const attacca = P.attachShader;
  P.attachShader = function (p, sh) { pezzi.set(p, [...(pezzi.get(p) || []), sh]); return attacca.call(this, p, sh); };
  // di uno shader di Godot si riconosce il tipo e le #define accese
  const chiE = o => {
    const sh = pezzi.get(o)?.[0] || o, t = testi.get(sh);
    if (!t) return '';
    const tipo = /SceneData|scene_data/.test(t) ? 'scena' : /sky_scene_data|AT_CUBEMAP_PASS|MODE_CUBEMAP/.test(t) ? 'cielo' : /canvas|MODE_COPY|USE_ATTRIBUTES/i.test(t) ? '2d' : 'altro';
    const def = [...t.matchAll(/^#define ((?:MODE|USE|DISABLE|RENDER|ADDITIVE|BASE|SHADOW|LIGHT|APPLY)\w*)/gm)].map(m => m[1].replace('DISABLE_', '-')).join(' ');
    return `${tipo} ${Math.round(t.length / 1024)}kB ${def.slice(0, 220)}`;
  };
  const conta = (nome, gruppo) => {
    const vera = P[nome];
    P[nome] = function (...x) {
      const t = performance.now(), r = vera.apply(this, x), d = performance.now() - t;
      s.ms[gruppo] = (s.ms[gruppo] || 0) + d; s.volte[gruppo] = (s.volte[gruppo] || 0) + 1;
      // le chiamate che da sole fermano la pagina: quale programma era
      if (d > 250) s.lente.push(`${nome} ${Math.round(d)} ms ${chiE(x[0])}`);
      if (nome === 'linkProgram') s.programmi++;
      return r;
    };
  };
  const sorgente = P.shaderSource;
  P.shaderSource = function (sh, t) { s.shader++; s.testo += t.length; testi.set(sh, t); return sorgente.call(this, sh, t); };
  for (const n of ['compileShader', 'linkProgram', 'getProgramParameter', 'getShaderParameter', 'getProgramInfoLog', 'getShaderInfoLog', 'getUniformLocation', 'getUniformBlockIndex', 'useProgram']) conta(n, 'shader');
  for (const n of ['texImage2D', 'texSubImage2D', 'texImage3D', 'texSubImage3D', 'compressedTexImage2D', 'compressedTexSubImage2D', 'compressedTexSubImage3D', 'generateMipmap']) conta(n, 'immagini');
  for (const n of ['drawElements', 'drawArrays', 'drawElementsInstanced', 'drawArraysInstanced']) conta(n, 'disegno');
  for (const n of ['readPixels', 'finish', 'getError', 'checkFramebufferStatus', 'clientWaitSync', 'getBufferSubData']) conta(n, 'attese');
  let prima = performance.now();
  const giro = () => { const ora = performance.now(); s.piuLungo = Math.max(s.piuLungo, ora - prima); prima = ora; s.fotogrammi++; requestAnimationFrame(giro); };
  requestAnimationFrame(giro);
}

const server = await apri(path.resolve(arg('dir', path.join(QUI, 'esporta'))));
const argomenti = arg('argomenti', '').split(' ').filter(Boolean);
const browser = await playwright[BROWSER].launch({args: argomenti});
const pagina = await (await browser.newContext(TELEFONO ? {...playwright.devices['iPhone 15 Pro'], viewport: {width: 390, height: 664}, deviceScaleFactor: 3} : {viewport: {width: 1280, height: 800}})).newPage();
const t0 = Date.now(), secondi = () => ((Date.now() - t0) / 1000).toFixed(1).padStart(6) + ' s';
await pagina.addInitScript(spia);
pagina.on('console', m => { if (m.type() === 'error' || /Godot Engine|OpenGL API/.test(m.text())) console.log(secondi() + '  ' + m.text().slice(0, 300)); });
pagina.on('pageerror', e => console.log(secondi() + '  ✗ ' + e.message.slice(0, 300)));
pagina.on('crash', () => console.log(secondi() + '  ✗ la pagina si è chiusa'));
console.log(`== ${BROWSER} ${argomenti.join(' ')} ${browser.version()}, ${TELEFONO ? 'come un iPhone' : 'qualità ' + QUALITA}`);
await pagina.goto(`http://127.0.0.1:${server.address().port}${BASE}${TELEFONO ? '' : '?qualita=' + QUALITA}`);
const conto = () => pagina.evaluate(() => {
  const s = window.spia, giusto = o => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, Math.round(v)]));
  // uno solo per tutta la prova: con 16 aperti Chrome chiude il più vecchio, cioè quello del gioco
  const g = window.spiaGrafica ||= document.createElement('canvas').getContext('webgl2'), i = g?.getExtension('WEBGL_debug_renderer_info');
  return {stato: globalThis.ninettaStato || '', attesa: document.getElementById('attesa')?.innerText.split('\n').filter(Boolean)[1] || '', avviso: document.getElementById('guasto')?.hidden === false ? document.getElementById('guasto-titolo').textContent : '',
    programmi: s.programmi, shader: s.shader, kB: Math.round(s.testo / 1024), ms: giusto(s.ms), volte: s.volte, piuLungo: Math.round(s.piuLungo), fotogrammi: s.fotogrammi, lente: s.lente, scheda: g ? g.getParameter(i ? i.UNMASKED_RENDERER_WEBGL : g.RENDERER) : 'niente WebGL2'};
});
let prima = '', ultimo = null, aperto = 0, daAperto = 0;
while (Date.now() < t0 + ATTESA) {
  await new Promise(si => setTimeout(si, 1000));
  ultimo = await conto().catch(() => ultimo);
  if (!ultimo) continue;
  if (!prima) console.log(secondi() + '  scheda grafica: ' + ultimo.scheda);
  const stato = ultimo.avviso ? 'AVVISO ' + ultimo.avviso : ultimo.attesa || 'masseria aperta';
  if (stato !== prima) console.log(`${secondi()}  ${stato}  ${JSON.stringify({programmi: ultimo.programmi, ms: ultimo.ms, piuLungo: ultimo.piuLungo})}`);
  prima = stato;
  if (!ultimo.attesa && !aperto) { aperto = Date.now(); daAperto = ultimo.fotogrammi; }
  if (aperto && Date.now() > aperto + Number(arg('dopo', '25')) * 1000) break; // il resto (casa, voci, animali) arriva a gioco aperto
}
console.log(`${secondi()}  in tutto ${JSON.stringify({...ultimo, lente: undefined})} · scaricati ${(servito.byte / 1048576).toFixed(1)} MB`);
if (aperto) console.log(`  ${((ultimo.fotogrammi - daAperto) / (Date.now() - aperto) * 1000).toFixed(0)} fotogrammi al secondo da aperto · ${ultimo.stato}`);
for (const l of ultimo?.lente || []) console.log('  lenta: ' + l);
if (arg('foto', '')) await pagina.screenshot({path: arg('foto'), timeout: 60000}).catch(e => console.log('  foto non riuscita: ' + e.message.split('\n')[0]));
console.log(aperto ? `✓ si apre in ${((aperto - t0) / 1000).toFixed(1)} s` : '✗ non si apre');
await browser.close();
server.close();
process.exit(aperto ? 0 : 1);
