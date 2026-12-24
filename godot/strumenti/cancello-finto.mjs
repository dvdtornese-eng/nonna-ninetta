/* Il cancello del sito in piccolo, per le prove (prova-web.mjs, prova-iphone.mjs): serve l'esportazione con le stesse regole. */
import http from 'node:http';
import fs from 'node:fs';
import net from 'node:net';
import path from 'node:path';
import {spawn} from 'node:child_process';
import {fileURLToPath} from 'node:url';

const QUI = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

/* ---- il cancello del sito, in piccolo (server/gate.php: CSP_APP + eccezioni di nonna-ninetta in apps/apps.json) ---- */
const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; "
  + "media-src 'self' blob:; font-src 'self' data:; connect-src 'self' blob:; worker-src 'self' blob:; "
  + "object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'self'";
const NASCOSTI = new Set(['php', 'md', 'json', 'sqlite', 'sqlite3', 'db', 'sql', 'csv', 'tsv', 'py', 'sh', 'ts', 'tsx', 'jsx', 'ini', 'toml', 'yml', 'yaml', 'env', 'log', 'bak', 'lock', 'map']);
const TIPI = {html: 'text/html; charset=utf-8', css: 'text/css; charset=utf-8', js: 'text/javascript; charset=utf-8', txt: 'text/plain; charset=utf-8',
  png: 'image/png', webp: 'image/webp', woff2: 'font/woff2', wasm: 'application/wasm', webmanifest: 'application/manifest+json', mp3: 'audio/mpeg', ogg: 'audio/ogg', wav: 'audio/wav'};
export const BASE = '/apps/nonna-ninetta/godot/';
export const servito = {byte: 0, richieste: [], rifiutati: [], svelti: 0};

/* il ricettario finto: nella CI non c'è PHP (e il file .php non si deve mai servire com'è) */
const FINTO = {ok: true, account: false, redazione: false, categorie: [{slug: 'dolci', nome: 'Dolci'}, {slug: 'pane', nome: 'Pane'}], ricette: [
  {slug: 'crema-di-prova', titolo: 'Crema di prova', categoria: 'dolci', classificazione: 'moderna', porzioni: 4, difficolta: 1,
    verifica: 'I tuorli restano crudi.', descrizione: 'Solo per la prova [DA VERIFICARE].', colori: ['#e8c25a'], media: [],
    ingredienti: [{nome: 'Tuorli', quantita: 4, unita: ''}, {nome: 'Zucchero', quantita: 100, unita: 'g'}], passi: [{testo: 'Monta i tuorli.', timer: 90}],
    fonti: [{titolo: 'Fonte di prova', url: 'https://example.org/'}]},
  {slug: 'pane-di-prova', titolo: 'Pane di prova', categoria: 'pane', classificazione: 'tradizionale', porzioni: 2, ingredienti: [{nome: 'Farina', quantita: 500, unita: 'g'}], passi: [], fonti: []}]};

/* spedisci.php è quello vero, eseguito da PHP come fa il cancello. Dà la porta su cui risponde, o 0 dove PHP non c'è */
async function accendiPhp(DIR) {
  if (!fs.existsSync(path.join(DIR, 'spedisci.php'))) return 0;
  const porta = await new Promise(si => { const s = net.createServer().listen(0, '127.0.0.1', () => { const p = s.address().port; s.close(() => si(p)); }); });
  let vivo = true;
  const php = spawn('php', ['-S', '127.0.0.1:' + porta, '-t', DIR], {stdio: 'ignore', detached: true, env: {...process.env, PHP_CLI_SERVER_WORKERS: '5'}});
  php.on('error', () => { vivo = false; }).on('exit', () => { vivo = false; });
  php.unref();
  process.on('exit', () => { try { process.kill(-php.pid); } catch { /* già spento */ } }); // lui e i suoi cinque aiutanti
  for (const segnale of ['SIGINT', 'SIGTERM']) process.once(segnale, () => process.exit(1));
  for (let i = 0; vivo && i < 100; i++) {
    if (await new Promise(si => { const c = net.connect(porta, '127.0.0.1', () => { c.destroy(); si(true); }).on('error', () => si(false)); })) return porta;
    await new Promise(si => setTimeout(si, 50));
  }
  return 0;
}

/* extra(richiesta, risposta, percorso): chi prova può rispondere per primo; testa: HTML messo in cima alla pagina del gioco;
   svelto: false = senza spedisci.php, i file arrivano per la strada di sempre */
export async function apri(DIR, {extra, testa = '', porta = 0, svelto = true} = {}) {
  const php = svelto ? await accendiPhp(DIR) : 0;
  const radici = [[BASE, DIR], ['/apps/nonna-ninetta/', path.join(QUI, '..', 'apps', 'nonna-ninetta')]];
  const server = http.createServer((q, r) => {
    const u = decodeURIComponent(new URL(q.url, 'http://x').pathname);
    if (extra?.(q, r, u)) return;
    if (u.endsWith('/ricettario.php')) { r.writeHead(200, {'Content-Type': 'application/json'}); r.end(JSON.stringify(FINTO)); return; }
    if (u === BASE + 'spedisci.php' && php) {
      const nome = new URL(q.url, 'http://x').searchParams.get('n');
      q.pipe(http.request({port: php, host: '127.0.0.1', path: '/spedisci.php' + new URL(q.url, 'http://x').search, method: q.method, headers: q.headers}, p => {
        if (p.statusCode === 200) { servito.byte += Number(p.headers['content-length']) || 0; servito.richieste.push(nome); servito.svelti++; }
        r.writeHead(p.statusCode, p.headers);
        p.pipe(r);
      }).on('error', () => r.destroy()));
      return;
    }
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
    if (testa && u === BASE && est === 'html') {
      const pagina = fs.readFileSync(file, 'utf8').replace('<head>', '<head>' + testa);
      r.writeHead(200, {...t, 'Content-Length': Buffer.byteLength(pagina)});
      r.end(pagina);
      return;
    }
    servito.byte += t['Content-Length'];
    servito.richieste.push(rel);
    r.writeHead(200, t);
    fs.createReadStream(file).pipe(r);
  });
  server.php = !!php;
  return new Promise(si => server.listen(porta, '127.0.0.1', () => si(server)));
}
