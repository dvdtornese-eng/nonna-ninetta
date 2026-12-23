#!/usr/bin/env node
/* =========================================================
   STRISCE DEGLI EFFETTI DI NONNA NINETTA (blocco B10 della specifica del nuovo giro, 15/12/2026)

   Per ogni effetto (pioggia, fumo del comignolo, fumo del forno, scintille e braci, foglie secche) fa una
   striscia di fotogrammi a 0,05 · 0,3 · 1,2 · 2,5 s dall'inizio, su sfondo chiaro (giorno) e scuro (notte), a passo fisso
   di 1/30 s: non dipende dai fotogrammi veri (senza scheda video Chromium ne fa 5-7 al secondo). L'inizio è l'arrivo della
   camera: prima la camera sta lontana (sorgenti spente) per 11 s, in modo che non ci sia nessuna particella, poi si avvicina.
   Per ogni fotogramma annota: particelle vive, area coperta, triangoli e chiamate di disegno (letti dopo il disegno).

     bash strumenti/anteprima-locale.sh --veloce --non-aprire
     TORNIL_UTENTE=davide TORNIL_PASSWORD=anteprima-locale node strumenti/prova-nonna-effetti.mjs --uscita CARTELLA
   Opzioni: --base URL (http://127.0.0.1:8000) · --uscita CARTELLA · --qualita piena,leggera · --solo pioggia,forno,…
   Scrive CARTELLA/<effetto>-<giorno|notte>-<qualita>-<tempo>.png e CARTELLA/effetti.json (le strisce unite in un foglio
   solo le fa strumenti/foglio-strisce.py).
   ========================================================= */
// Nota: eval() serve solo qui, per eseguire nella pagina di prova (?prova=1, locale) le espressioni degli scenari scritte in questo file.
import { createRequire } from 'node:module';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const require = createRequire(import.meta.url);
let chromium;
try { ({ chromium } = require('playwright')) } catch { ({ chromium } = await import('playwright')) }

const arg = (nome, base) => { const i = process.argv.indexOf('--' + nome); return i > 0 ? process.argv[i + 1] : base };
const OPZ = {
  base: arg('base', 'http://127.0.0.1:8000'),
  uscita: arg('uscita', '/mnt/project-files/nonna-ninetta/verifica-15-12-b10/strisce'),
  qualita: arg('qualita', 'piena,leggera').split(','),
  solo: arg('solo', '').split(',').filter(Boolean),
};
const UTENTE = process.env.TORNIL_UTENTE || 'davide', PASSWORD = process.env.TORNIL_PASSWORD || 'anteprima-locale';
mkdirSync(OPZ.uscita, { recursive: true });
const ARGS = ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'];
const TEMPI = [0.05, 0.3, 1.2, 2.5];                 // secondi dall'inizio
const log = (...a) => console.log(new Date().toISOString().slice(11, 19), ...a);

/* Gli scenari. luogo: dove sta la nonna (salta); lontano: dove sta la camera finché l'effetto deve tacere; cam: JS che rende
   {c:[x,y,z], m:[x,y,z]} (camera e punto guardato) a partire da FXS (s); prima: JS eseguito quando la camera arriva. */
const SCENARI = [
  { nome: 'pioggia', amb: { tempo: 'pioggia' }, luogo: 'pozzo', lontano: [0, 60, 0], cam: "({c:[5,1.3,5.5],m:[0,1.0,0]})" },
  { nome: 'comignolo', luogo: 'belvedere', lontano: [0, 60, 200], cam: "({c:[15,13.5,-25],m:[9.2,11.2,-35.2]})" },
  { nome: 'forno', luogo: 'forno', lontano: [0, -400, 0], cam: "(()=>{const b=s.fornoBocca,o=s.fornoFuori;const q=[-o.z,o.x];return{c:[b.x+o.x*1.1+q[0]*1.4,b.y+.5,b.z+o.z*1.1+q[1]*1.4],m:[b.x,b.y+.6,b.z]}})()",
    chiusa: "__mondo.clip('Forno',0)", aperta: "__mondo.clip('Forno',3)" },
  { nome: 'scintille', luogo: 'focolare', lontano: [0, -400, 0], cam: "({c:[s.brace.x+.4,s.brace.y+.55,s.brace.z+.95],m:[s.brace.x,s.brace.y+.5,s.brace.z]})" },
  { nome: 'foglie', luogo: 'uliveto', lontano: [0, 60, 0], cam: "(()=>{const U=s.ulivi,n=__mondo.nonna().N.position;let b=0,bd=1e9;for(let i=0;i<U.length;i+=3){const d=Math.hypot(U[i]-n.x,U[i+2]-n.z);if(d<bd){bd=d;b=i}}const x=U[b],z=U[b+2];return{c:[x+2.4,2.3,z-3.4],m:[x,.1,z]}})()" },
];
const SFONDI = [{ nome: 'giorno', ora: 0.5 }, { nome: 'notte', ora: 0.02 }];

async function apri(browser, qualita) {
  const c = await browser.newContext({ viewport: { width: 390, height: 520 }, deviceScaleFactor: 1, isMobile: true, hasTouch: true });
  const p = await c.newPage();
  const errori = [];
  p.on('pageerror', e => errori.push(String(e)));
  p.on('console', m => { if (m.type() === 'error') errori.push(m.text()) });
  await p.goto(OPZ.base + '/');
  const stato = await p.evaluate(async ([u, pw]) => {
    const s = await (await fetch('/api/sessione.php', { headers: { Accept: 'application/json' } })).json();
    const r = await fetch('/api/accesso.php', { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify({ utente: u, password: pw, csrf: s.csrf }) });
    return r.status }, [UTENTE, PASSWORD]);
  if (stato !== 200) throw new Error('accesso rifiutato (' + stato + ')');
  await p.goto(OPZ.base + '/apps/nonna-ninetta/prima.html?prova=1&qualita=' + qualita);
  await p.waitForFunction(() => window.__mondo && __mondo.stato().MAS && __mondo.stato().INTERNI && __mondo.stato().G.pronta, null, { timeout: 300000, polling: 1000 });
  // solo il mondo: via fumetto, pannello e contatore, per vedere gli effetti su tutta la tela
  await p.addStyleTag({ content: 'body>*:not(canvas){visibility:hidden!important}' });
  return { c, p, errori };
}

const browser = await chromium.launch({ args: ARGS });
const risultato = { data: new Date().toISOString(), qualita: {}, errori: [] };
for (const Q of OPZ.qualita) {
  const { c, p, errori } = await apri(browser, Q);
  const R = risultato.qualita[Q] = {};
  for (const sc of SCENARI) {
    if (OPZ.solo.length && !OPZ.solo.includes(sc.nome)) continue;
    for (const sf of SFONDI) {
      // 1. camera lontana, tutto fermo, 11 s di tempo del gioco perché non resti nessuna particella
      await p.evaluate(({ sc, sf }) => {
        const M = __mondo; M.giro(false); M.clip(); M.pausa(true); M.dtFisso(1 / 30); M.fx(true);
        M.imposta(Object.assign({ tempo: 'sereno', stagione: 'estate' }, sc.amb || {}));
        M.ora(sf.ora); M.vista(null); M.salta(sc.luogo); M.vista(sc.lontano, [sc.lontano[0], sc.lontano[1], sc.lontano[2] + 1]);
        if (sc.chiusa) eval(sc.chiusa);
        M.passi(360);
      }, { sc, sf });
      // 2. la camera arriva: da qui in poi si conta il tempo
      const inizio = await p.evaluate(({ sc }) => {
        const M = __mondo, s = M.fx().s;
        const v = eval(sc.cam); M.vista(v.c, v.m);
        if (sc.aperta) eval(sc.aperta);
        return { c: v.c, m: v.m };
      }, { sc });
      let fatti = 0;
      const righe = [];
      for (const t of TEMPI) {
        const n = Math.max(1, Math.round(t * 30));          // passi del mondo dall'inizio (1/30 s ciascuno)
        const r = await p.evaluate(({ da, a }) => {
          const M = __mondo; if (a - da - 1 > 0) M.passi(a - da - 1); M.fotogramma();
          const f = M.fx(), c = M.conti(); delete c.alberi;
          return { vive: f.vive, dinamiche: f.dinamiche == null ? f.vive : f.dinamiche, pioggia: f.pioggia, foglie: f.foglie, lucciole: f.lucciole, area: +f.area.toFixed(4), triangoli: c.triangles, chiamate: c.calls, punti: c.points, linee: c.lines };
        }, { da: fatti, a: n });
        fatti = n;
        const file = `${sc.nome}-${sf.nome}-${Q}-${t}.png`;
        await p.waitForTimeout(120);
        await p.screenshot({ path: join(OPZ.uscita, file) });
        righe.push({ t, passi: n, file, ...r });
      }
      // 3. dopo la striscia, 5 s in più per il massimo di particelle «vive» del pozzo (senza lucciole, foglie e pioggia, che sono sempre le stesse)
      const mx = await p.evaluate(() => { const M = __mondo; let mx = 0, ar = 0; for (let i = 0; i < 150; i++) { M.passi(1); const f = M.fx(), d = f.dinamiche == null ? f.vive : f.dinamiche; mx = Math.max(mx, d); ar = Math.max(ar, f.area) } return { dinamicheMax: mx, areaMax: +ar.toFixed(4) } });
      R[sc.nome + '-' + sf.nome] = { camera: inizio, fotogrammi: righe, ...mx };
      log(Q, sc.nome, sf.nome, righe.map(r => r.vive + 'p ' + r.chiamate + 'c').join(' · '), 'dinamiche max', mx.dinamicheMax);
    }
  }
  await p.evaluate(() => { __mondo.pausa(false); __mondo.dtFisso(0) });
  risultato.errori.push(...errori.map(e => Q + ': ' + e));
  await c.close();
}
await browser.close();
writeFileSync(join(OPZ.uscita, 'effetti.json'), JSON.stringify(risultato, null, 1));
log('errori:', risultato.errori.length);
if (risultato.errori.length) console.log(risultato.errori.slice(0, 10).join('\n'));
