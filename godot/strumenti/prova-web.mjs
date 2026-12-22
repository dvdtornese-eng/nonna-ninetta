#!/usr/bin/env node
/* La prova nel browser della versione Godot: serve godot/esporta/ con le regole del cancello del sito
   (CSP vera, estensioni che non si servono, niente compressione), avvia il gioco, fa eseguire i passi al regista
   (prove/regista.gd, ?prova=1) e raccoglie foto, tempi, byte scaricati, memoria ed errori in console.

   Uso: node strumenti/prova-web.mjs [--dir esporta] [--foto CARTELLA] [--vista telefono|computer|tutte] [--passi file.json]
                                     [--breve] [--leggi] [--tastiera] [--qualita piena|leggera] [--densita 2] [--auto 1] [--webkit] [--guasti]
   Dietro il cancello vero: --url https://…/apps/nonna-ninetta/godot/ --utente NOME (la password da NINETTA_PASSWORD)
   Link pubblico: --url http://…/p/<token>/godot/ (senza accesso; si controlla che il gioco legga soltanto)
   Playwright: quello installato, o PLAYWRIGHT=/cartella/di/node_modules/playwright. */
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import {createRequire} from 'node:module';
import {fileURLToPath} from 'node:url';

const QUI = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const arg = (nome, altrimenti) => { const i = process.argv.indexOf('--' + nome); return i < 0 ? altrimenti : (process.argv[i + 1] || ''); };
const c_e = nome => process.argv.includes('--' + nome);
const DIR = path.resolve(arg('dir', path.join(QUI, 'esporta')));
const FOTO = path.resolve(arg('foto', '/tmp/ninetta-web-foto'));
const ATTESA = Number(arg('attesa', '180')) * 1000;

function caricaPlaywright() {
  const req = createRequire(import.meta.url);
  const dove = [process.env.PLAYWRIGHT, 'playwright', '/opt/node22/lib/node_modules/playwright', path.join(process.cwd(), 'node_modules/playwright')];
  for (const d of dove) { if (!d) continue; try { return req(d); } catch { /* si prova il prossimo */ } }
  throw new Error('Playwright non trovato: indicare PLAYWRIGHT=/…/node_modules/playwright');
}

/* ---- il cancello del sito, in piccolo (server/gate.php: CSP_APP + eccezioni di nonna-ninetta in apps/apps.json) ---- */
const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; "
  + "media-src 'self' blob:; font-src 'self' data:; connect-src 'self' blob:; worker-src 'self' blob:; "
  + "object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'self'";
const NASCOSTI = new Set(['md', 'json', 'sqlite', 'sqlite3', 'db', 'sql', 'csv', 'tsv', 'py', 'sh', 'ts', 'tsx', 'jsx', 'ini', 'toml', 'yml', 'yaml', 'env', 'log', 'bak', 'lock', 'map']);
const TIPI = {html: 'text/html; charset=utf-8', css: 'text/css; charset=utf-8', js: 'text/javascript; charset=utf-8', txt: 'text/plain; charset=utf-8',
  png: 'image/png', webp: 'image/webp', woff2: 'font/woff2', wasm: 'application/wasm', webmanifest: 'application/manifest+json', mp3: 'audio/mpeg', ogg: 'audio/ogg', wav: 'audio/wav'};
const BASE = '/apps/nonna-ninetta/godot/';
const servito = {byte: 0, richieste: [], rifiutati: []};

/* il ricettario finto: nella CI non c'è PHP (e il file .php non si deve mai servire com'è) */
const FINTO = {ok: true, account: false, redazione: false, categorie: [{slug: 'dolci', nome: 'Dolci'}, {slug: 'pane', nome: 'Pane'}], ricette: [
  {slug: 'crema-di-prova', titolo: 'Crema di prova', categoria: 'dolci', classificazione: 'moderna', porzioni: 4, difficolta: 1,
    verifica: 'I tuorli restano crudi.', descrizione: 'Solo per la prova [DA VERIFICARE].', colori: ['#e8c25a'], media: [],
    ingredienti: [{nome: 'Tuorli', quantita: 4, unita: ''}, {nome: 'Zucchero', quantita: 100, unita: 'g'}], passi: [{testo: 'Monta i tuorli.', timer: 90}],
    fonti: [{titolo: 'Fonte di prova', url: 'https://example.org/'}]},
  {slug: 'pane-di-prova', titolo: 'Pane di prova', categoria: 'pane', classificazione: 'tradizionale', porzioni: 2, ingredienti: [{nome: 'Farina', quantita: 500, unita: 'g'}], passi: [], fonti: []}]};

function cancello() {
  const radici = [[BASE, DIR], ['/apps/nonna-ninetta/', path.join(QUI, '..', 'apps', 'nonna-ninetta')]];
  const server = http.createServer((q, r) => {
    const u = decodeURIComponent(new URL(q.url, 'http://x').pathname);
    if (u.endsWith('/ricettario.php')) { r.writeHead(200, {'Content-Type': 'application/json'}); r.end(JSON.stringify(FINTO)); return; }
    const no = () => { servito.rifiutati.push(u); r.writeHead(404, {'Content-Type': 'text/plain'}); r.end('Pagina non trovata.'); };
    const voce = radici.find(([pre]) => u.startsWith(pre));
    if (!voce) return no();
    let rel = u.slice(voce[0].length) || 'index.html';
    if (rel.split('/').some(x => x.startsWith('.'))) return no();
    const file = path.join(voce[1], rel);
    const est = path.extname(file).slice(1).toLowerCase();
    if (!file.startsWith(voce[1]) || NASCOSTI.has(est) || !fs.existsSync(file) || !fs.statSync(file).isFile()) return no();
    const t = {'Content-Type': TIPI[est] || 'application/octet-stream', 'Content-Length': fs.statSync(file).size, 'X-Content-Type-Options': 'nosniff',
      'Referrer-Policy': 'same-origin', 'X-Frame-Options': 'SAMEORIGIN', 'Cache-Control': est === 'html' ? 'private, no-cache' : 'private, max-age=3600'};
    if (est === 'html') t['Content-Security-Policy'] = CSP;
    servito.byte += t['Content-Length'];
    servito.richieste.push(rel);
    r.writeHead(200, t);
    fs.createReadStream(file).pipe(r);
  });
  return new Promise(si => server.listen(0, '127.0.0.1', () => si(server)));
}

/* ---- le viste ---- */
const VISTE = {
  telefono: {qualita: 'leggera', viewport: {width: 390, height: 844}, deviceScaleFactor: 2, isMobile: true, hasTouch: true,
    userAgent: 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/141.0 Mobile Safari/537.36'},
  computer: {qualita: 'piena', viewport: {width: 1280, height: 800}, deviceScaleFactor: 1},
};
const passiDi = vista => {
  if (arg('passi')) return JSON.parse(fs.readFileSync(arg('passi'), 'utf8'));
  // qualche fotogramma e non secondi: senza scheda grafica un secondo di gioco vale pochi disegni, e aspettare è tempo perso
  const p = [{attendi: 'mondo_pronto'}, {fotogrammi: 3}, {misure: vista + '-arrivo'}, {foto: vista + '-arrivo'}];
  if (!c_e('breve')) p.push({ora: 0.73}, {salta: 'pozzo'}, {fotogrammi: 6}, {foto: vista + '-tramonto'}, {vista: ['archivio']}, {fotogrammi: 6},
    {foto: vista + '-ricette'}, {trascina: [[120, 300], [260, 330], 0.4]}, {fotogrammi: 3}, {misure: vista + '-dopo'},
    // ogni pacco si apre davvero e i suoi modelli, con le immagini, si vedono: vale anche con le scene ancora provvisorie
    {ora: 0.45}, {apri: 'vita'}, {apri: 'casa'}, {mostra: 'res://modelli/masseria-edifici%q.glb'}, {mostra: 'res://modelli/muri%q.glb'},
    {mostra: 'res://modelli/pozzo.glb'}, {mostra: 'res://modelli/vegetazione.glb'}, {camera: [[14, 7, 20], [0, 1, 0], 50]}, {fotogrammi: 4},
    {misure: vista + '-modelli'}, {foto: vista + '-modelli'});
  return p;
};

async function prova(browser, nome, indirizzo) {
  const {qualita, ...finestra} = VISTE[nome];
  if (arg('densita')) finestra.deviceScaleFactor = Number(arg('densita'));
  const contesto = await browser.newContext({...finestra, locale: 'it-IT'});
  const pagina = await contesto.newPage();
  const errori = [], avvisi = [], misure = [], campi = [];
  let finito = false, t0 = 0, tMotore = null, tMondo = null, byteAlMondo = null;
  const secondi = () => ((Date.now() - t0) / 1000).toFixed(1);

  if (c_e('utente') || arg('utente')) {
    const radice = new URL('/', indirizzo).href;
    await pagina.goto(radice);
    const esito = await pagina.evaluate(async ([utente, password]) => {
      const s = await (await fetch('/api/sessione.php')).json();
      const r = await fetch('/api/accesso.php', {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({utente, password, csrf: s.csrf})});
      return {stato: r.status, corpo: await r.text()};
    }, [arg('utente'), process.env.NINETTA_PASSWORD || '']);
    if (esito.stato !== 200) throw new Error('accesso non riuscito: HTTP ' + esito.stato);
  }

  // dal link pubblico si gioca in sola lettura: niente account, niente IA, niente scritture, e il ricettario si legge
  const pubblico = new URL(indirizzo).pathname.startsWith('/p/');
  let ricettario = 0;
  if (pubblico) {
    pagina.on('request', r => { if (r.method() !== 'GET' || /\/api\/|chiedi\.php/.test(r.url())) errori.push(`link pubblico: richiesta non di sola lettura ${r.method()} ${new URL(r.url()).pathname}`); });
    pagina.on('response', r => { if (r.url().includes('ricettario.php') && r.status() === 200) ricettario++; });
  }

  let arrivati = 0;
  pagina.on('response', r => { r.request().sizes().then(s => { arrivati += s.responseBodySize; }).catch(() => {}); });
  pagina.on('pageerror', e => errori.push('pagina: ' + e.message));
  pagina.on('requestfailed', r => errori.push('richiesta fallita: ' + r.url() + ' ' + r.failure()?.errorText));
  pagina.on('response', r => { if (r.status() >= 400) avvisi.push(`HTTP ${r.status()} ${r.url().replace(/^https?:\/\/[^/]+/, '')}`); });
  pagina.on('console', async m => {
    const t = m.text();
    if (t.startsWith('PROVA ')) {
      if (t.startsWith('PROVA foto ')) {
        const f = t.slice(11).trim();
        await pagina.screenshot({path: path.join(FOTO, path.basename(f, '.png') + '.png'), timeout: 0});
        await pagina.evaluate(x => { window.provaFotoFatta = x; }, f);
      } else if (t === 'PROVA mondo') { tMondo = secondi(); byteAlMondo = arrivati; }
      else if (t.startsWith('PROVA misure ')) misure.push(t.slice(13));
      else if (t.startsWith('PROVA pacco ') && t.endsWith('false')) errori.push(t);
      else if (t.startsWith('PROVA campo ')) campi.push(JSON.parse(t.slice(12)));
      else if (t === 'PROVA fine') finito = true;
      return;
    }
    // gli avvisi di Godot e le risposte 4xx (già elencate) non fanno fallire; errori di script, shader, motore e CSP sì
    if (/^(WARNING|USER WARNING):|^\s+at: |^\s+GDScript backtrace|^\s+\[\d+\] |^Failed to load resource/.test(t)) {
      if (/^(WARNING|USER WARNING):/.test(t)) avvisi.push(t.slice(0, 200));
    } else if (m.type() === 'error' || /SCRIPT ERROR|SHADER ERROR|^ERROR:|Uncaught|Content Security Policy/.test(t)) errori.push(t.slice(0, 300));
    else if (m.type() === 'warning' && !/GPU stall|WebGL|swiftshader/i.test(t)) avvisi.push(t.slice(0, 200));
  });
  await pagina.addInitScript(passi => {
    window.passiProva = passi;
    addEventListener('ninetta-partito', () => console.log('PROVA motore'));
  }, JSON.stringify(c_e('tastiera') ? [{aspetta: 1}, {campo: [20, 200, 300, 48]}, {fotogrammi: 5}, {tocca: [60, 224]}, {aspetta: 1.5}, {foto: nome + '-tastiera'}, {aspetta: 6}, {leggi_campo: true}] : passiDi(nome)));
  pagina.on('console', m => { if (m.text() === 'PROVA motore') tMotore = secondi(); });

  const u = new URL(indirizzo);
  u.searchParams.set('prova', '1');
  u.searchParams.set('qualita', arg('qualita') || qualita);
  // la qualità automatica qui scenderebbe (nessuna scheda grafica) e le foto non si potrebbero confrontare: --auto 1 per provarla
  u.searchParams.set('auto', arg('auto', '0'));
  t0 = Date.now();
  await pagina.goto(u.href);
  // senza scheda grafica un fotogramma può durare secondi: si misura appena il gioco disegna e si allunga l'attesa
  let attesa = ATTESA, disegnoMs = 0;
  const misura = async () => {
    const ms = await pagina.evaluate(() => new Promise(si => { let n = 0, inizio = 0; const giro = t => { if (!inizio) inizio = t; if (++n < 4) requestAnimationFrame(giro); else si((t - inizio) / 3); }; requestAnimationFrame(giro); })).catch(() => 0);
    disegnoMs = Math.max(disegnoMs, ms);
    attesa = Math.min(3 * ATTESA, Math.max(ATTESA, disegnoMs * 250)); // un giro completo sono circa 250 fotogrammi contando l'arrivo
  };

  let campoHTML = null;
  if (c_e('tastiera')) {
    // il tocco vero sul campo: Godot deve dare il fuoco al suo campo HTML, e ciò che si scrive deve arrivare nel LineEdit
    await pagina.waitForFunction(() => window.provaFotoFatta, null, {timeout: ATTESA});
    campoHTML = await pagina.evaluate(() => ({tag: document.activeElement?.tagName, tipo: document.activeElement?.type, visibile: document.activeElement?.style.display !== 'none'}));
    await pagina.keyboard.insertText('fave e cicorie, così');
  }
  const partenza = Date.now();
  let misurato = 0;
  while (!finito && Date.now() < partenza + attesa) {
    // due misure: a motore partito e a masseria pronta (lì i disegni pesano di più)
    if ((misurato === 0 && tMotore) || (misurato === 1 && tMondo)) { misurato++; await misura(); }
    await pagina.waitForTimeout(200);
  }
  if (!finito) { errori.push('la prova non è arrivata in fondo entro ' + Math.round(attesa / 1000) + ' s'); await pagina.screenshot({path: path.join(FOTO, nome + '-bloccato.png')}); }

  let heap = 0;
  if (!c_e('webkit')) {
    const cdp = await contesto.newCDPSession(pagina);
    await cdp.send('Performance.enable');
    heap = (await cdp.send('Performance.getMetrics')).metrics.find(x => x.name === 'JSHeapUsedSize')?.value || 0;
  }
  const velo = await pagina.evaluate(() => ({attesa: !!document.getElementById('attesa'), guasto: document.getElementById('guasto')?.hidden === false,
    scorre: document.documentElement.scrollHeight > innerHeight || document.documentElement.scrollWidth > innerWidth,
    tela: [document.getElementById('canvas').width, document.getElementById('canvas').height]}));
  if (finito && !c_e('tastiera') && velo.attesa) errori.push('la schermata d’attesa è ancora lì a mondo pronto');
  if (velo.guasto) errori.push('è comparso l’avviso di guasto');
  if (velo.scorre) errori.push('la pagina scorre');
  if (pubblico && !ricettario) errori.push('link pubblico: il ricettario non è arrivato');
  if (c_e('tastiera')) {
    if (campoHTML?.tag !== 'INPUT') errori.push('toccando il campo non si apre il campo HTML (fuoco su ' + campoHTML?.tag + ')');
    if (campi[0] !== 'fave e cicorie, così') errori.push('il testo scritto non arriva nel LineEdit: ' + JSON.stringify(campi[0]));
  }

  console.log(`\n== ${nome}, qualità ${arg('qualita') || qualita}: ${indirizzo}`);
  console.log(`  un disegno ${disegnoMs ? Math.round(disegnoMs) + ' ms' : '—'} · attesa concessa ${Math.round(attesa / 1000)} s\n  motore partito ${tMotore ?? '—'} s · masseria pronta ${tMondo ?? '—'} s · scaricati alla masseria ${byteAlMondo == null ? '—' : (byteAlMondo / 1e6).toFixed(2) + ' MB'} · heap JS ${(heap / 1e6).toFixed(0)} MB · disegno ${velo.tela.join('×')}`);
  for (const m of misure) console.log('  misure ' + m);
  if (campoHTML) console.log('  campo HTML col fuoco: ' + JSON.stringify(campoHTML) + ' · testo nel LineEdit: ' + JSON.stringify(campi[0]));
  for (const a of [...new Set(avvisi)].slice(0, 10)) console.log('  avviso ' + a);
  for (const e of [...new Set(errori)].slice(0, 20)) console.log('  ✗ ' + e);
  await contesto.close();
  return errori.length === 0;
}

/* ---- le schermate della pagina: attesa, ripiego senza DecompressionStream, grafica persa, niente WebGL2 ---- */
async function pagine(browser, indirizzo, lanciaSenzaGl) {
  let bene = true;
  const esito = (ok, che) => { console.log(`  ${ok ? '✓' : '✗'} ${che}`); bene &&= ok; };
  console.log('\n== pagina');
  const contesto = await browser.newContext({...VISTE.telefono, qualita: undefined, locale: 'it-IT'});
  const pagina = await contesto.newPage();
  // il motore si fa aspettare: intanto si fotografa la schermata d'attesa
  let molla; const fermo = new Promise(si => { molla = si; });
  await pagina.route('**/index.wasm.gz*', async r => { await fermo; await r.continue(); });
  // e si finge un iPhone vecchio, senza DecompressionStream: deve aprirlo fflate
  await pagina.addInitScript(() => { delete window.DecompressionStream; });
  let ripiego = false;
  pagina.on('request', r => { if (r.url().includes('terzi/fflate.js')) ripiego = true; });
  await pagina.goto(indirizzo);
  await pagina.waitForTimeout(900);
  await pagina.screenshot({path: path.join(FOTO, 'attesa.png')});
  esito(await pagina.isVisible('#attesa'), 'schermata d’attesa');
  molla();
  const partito = await pagina.waitForSelector('#attesa-ricette:visible, #attesa', {timeout: ATTESA}).then(() =>
    pagina.waitForFunction(() => !document.getElementById('attesa') || !document.getElementById('attesa-ricette').hidden, null, {timeout: ATTESA})).then(() => true, () => false);
  esito(partito && ripiego, 'senza DecompressionStream il motore parte lo stesso (fflate)');
  await pagina.evaluate(() => document.getElementById('canvas').getContext('webgl2').getExtension('WEBGL_lose_context').loseContext());
  await pagina.waitForSelector('#guasto:visible', {timeout: 5000}).catch(() => {});
  await pagina.screenshot({path: path.join(FOTO, 'grafica-persa.png')});
  esito(await pagina.isVisible('#guasto'), 'grafica persa: avviso');
  esito(await pagina.waitForEvent('load', {timeout: 8000}).then(() => true, () => false), 'grafica persa: la pagina si ricarica da sola');
  await contesto.close();

  const senza = await lanciaSenzaGl();
  const p2 = await (await senza.newContext({...VISTE.telefono, qualita: undefined, locale: 'it-IT'})).newPage();
  await p2.goto(indirizzo);
  await p2.screenshot({path: path.join(FOTO, 'senza-webgl2.png')});
  esito(await p2.isVisible('#guasto') && (await p2.getAttribute('#guasto-leggi', 'href')) === 'leggi.html', 'senza WebGL2: avviso con le ricette');
  await senza.close();
  return bene;
}

/* ---- un pacco che non arriva: al suo posto l'ingresso del sito (accesso scaduto), o il gioco aggiornato nel frattempo ---- */
async function guasti(browser, indirizzo) {
  let bene = true;
  for (const [caso, parola] of [['scaduto', 'scaduto'], ['nuova', 'aggiornata']]) {
    const contesto = await browser.newContext({...VISTE.telefono, deviceScaleFactor: 1, qualita: undefined, locale: 'it-IT'});
    const pagina = await contesto.newPage();
    let chiesti = 0;
    const ingresso = r => r.fulfill({status: 200, contentType: 'text/html', body: '<!doctype html><title>Entra</title>'});
    await pagina.route('**/nonna-comune.pck*', r => { chiesti++; return ingresso(r); });
    // la domanda «che cosa è successo?» (ponte.js) è una fetch della pagina: la navigazione resta quella vera
    await pagina.route(u => u.pathname.endsWith('/godot/'), async r => {
      if (r.request().resourceType() !== 'fetch') return r.continue();
      if (caso === 'scaduto') return ingresso(r);
      const vera = await r.fetch();
      return r.fulfill({response: vera, body: (await vera.text()).replace(/data-v-pck="[^"]*"/, 'data-v-pck="altra"')});
    });
    const u = new URL(indirizzo);
    u.searchParams.set('qualita', 'leggera');
    await pagina.goto(u.href);
    const visto = await pagina.waitForSelector('#striscia', {timeout: ATTESA}).then(e => e.textContent(), () => '');
    await pagina.screenshot({path: path.join(FOTO, 'striscia-' + caso + '.png'), timeout: 0});
    const ok = visto.includes(parola) && chiesti === 1;
    console.log(`  ${ok ? '✓' : '✗'} pacco non arrivato, «${caso}»: avviso ${visto ? '«' + visto.slice(0, 50) + '…»' : 'assente'}, richieste ${chiesti}`);
    bene &&= ok;
    await contesto.close();
  }
  return bene;
}

/* ---- il ricettario da leggere: elenco, ricerca, scheda, stampa, e la strada per chi non ha WebGL2 ---- */
async function leggi(indirizzo, lanciaSenzaGl) {
  let bene = true;
  const esito = (ok, che) => { console.log(`  ${ok ? '✓' : '✗'} ${che}`); bene &&= ok; };
  console.log('\n== ricette da leggere');
  const b = await lanciaSenzaGl();
  const contesto = await b.newContext({...VISTE.telefono, deviceScaleFactor: 1, qualita: undefined, locale: 'it-IT'});
  const p = await contesto.newPage();
  p.setDefaultTimeout(20000);
  const errori = [];
  p.on('pageerror', e => errori.push(e.message));
  p.on('console', m => { if (/Content Security Policy/.test(m.text())) errori.push(m.text().slice(0, 200)); });
  try {
    await p.goto(indirizzo);
    await p.waitForSelector('#guasto:visible');
    esito((await p.getAttribute('#guasto-leggi', 'href')) === 'leggi.html', 'senza WebGL2: avviso con le ricette da leggere');
    await p.screenshot({path: path.join(FOTO, 'senza-webgl2.png')});
    await p.click('#guasto-leggi');
    await p.waitForSelector('#lista li');
    const quante = await p.locator('#lista li:visible').count();
    await p.screenshot({path: path.join(FOTO, 'leggi-elenco.png')});
    const titolo = await p.locator('#lista .nome').first().textContent();
    await p.fill('#q', titolo);
    const trovate = await p.locator('#lista li:visible').count();
    esito(quante >= 2 && trovate >= 1 && trovate < quante, `elenco ${quante}, cercando «${titolo}» ${trovate}`);
    await p.locator('#lista li:visible a').first().click();
    await p.waitForSelector('#scheda h1');
    const primo = () => p.locator('.ingredienti b').first().textContent();
    const prima = await primo();
    for (let i = 0; i < 4; i++) await p.click('[aria-label="Più porzioni"]');
    esito((await primo()) !== prima && (await p.locator('#scheda h2').count()) >= 3, `scheda «${await p.textContent('#scheda h1')}»: porzioni ${prima} → ${await primo()}`);
    await p.screenshot({path: path.join(FOTO, 'leggi-scheda.png'), fullPage: true});
    await p.emulateMedia({media: 'print'});
    esito(await p.isHidden('.testata') && await p.isHidden('.azioni') && await p.isVisible('#scheda h1'), 'stampa: solo la ricetta');
    await p.screenshot({path: path.join(FOTO, 'leggi-stampa.png'), fullPage: true});
    esito(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth), 'non scorre di lato');
  } catch (e) { esito(false, 'leggi.html: ' + e.message.split('\n')[0]); }
  esito(!errori.length, 'nessun errore in pagina' + (errori.length ? ': ' + errori[0] : ''));
  await b.close();
  return bene;
}

/* ---- giro ---- */
fs.mkdirSync(FOTO, {recursive: true});
const server = arg('url') ? null : await cancello();
const indirizzo = arg('url') || `http://127.0.0.1:${server.address().port}${BASE}`;
if (server && !fs.existsSync(path.join(DIR, 'index.html'))) { console.error('✗ in ' + DIR + ' non c’è l’esportazione: prima strumenti/pubblica.sh'); process.exit(1); }
const {chromium, webkit} = caricaPlaywright();
let browser;
if (c_e('webkit')) {
  // il motore di Safari, solo se è già installato: la prova non scarica niente
  if (!fs.existsSync(webkit.executablePath())) { console.log('– WebKit di Playwright non è installato: prova saltata'); server?.close(); process.exit(0); }
  browser = await webkit.launch();
} else browser = await chromium.launch({args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required']});
let bene = true;
const vista = arg('vista', 'tutte');
const senzaGl = () => chromium.launch({args: ['--disable-webgl', '--disable-webgl2', '--disable-3d-apis']});
for (const n of c_e('guasti') || c_e('leggi') ? [] : vista === 'tutte' ? (c_e('webkit') ? ['telefono'] : ['telefono', 'computer']) : [vista]) bene = (await prova(browser, n, indirizzo)) && bene;
if (c_e('leggi') || (!c_e('tastiera') && !c_e('webkit') && !c_e('guasti') && server)) bene = (await leggi(indirizzo, senzaGl)) && bene;
if (vista === 'tutte' && !c_e('breve') && !c_e('tastiera') && !c_e('webkit') && !c_e('leggi') && server) {
  bene = (await pagine(browser, indirizzo, senzaGl)) && bene;
}
if (c_e('guasti') || (vista === 'tutte' && !c_e('breve') && !c_e('leggi') && !c_e('tastiera') && !c_e('webkit') && server)) bene = (await guasti(browser, indirizzo)) && bene;
await browser.close();
server?.close();
if (server && servito.rifiutati.length) console.log('  rifiutati dal cancello: ' + [...new Set(servito.rifiutati)].join(' '));
console.log(bene ? `\n✓ prova web riuscita (foto in ${FOTO})` : `\n✗ prova web non riuscita (foto in ${FOTO})`);
process.exit(bene ? 0 : 1);
