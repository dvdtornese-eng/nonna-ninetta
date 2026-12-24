#!/usr/bin/env node
/* La tabella dei pesi dell'esportazione e i tetti di ARCHITETTURA.md §4: ciò che si scarica prima di vedere la
   masseria (motore ridotto compreso) sta in 15 MB con la qualità piena e 14 MB con la leggera; col motore ufficiale sono circa 2,5 MB in più. MB = 1.000.000 di byte.
   Motore e base contati in Brotli (web/spedisci.php): chi ha un browser che non lo capisce scarica 1,6 MB in più.
   I .pck non si comprimono per la rete: le immagini e le scene dentro lo sono già.
   Uso: node strumenti/pesi.mjs <cartella esportata> [1 = fallisci sopra i tetti] */
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const [DIR, TETTI = '1'] = process.argv.slice(2);
const LIMITI = {piena: 15e6, leggera: 14e6};
const PRIMA = ['fuori', 'nonna']; // come PRIMA_DEL_MONDO in nucleo/pacchi.gd
const PAGINA = ['index.html', 'stile.css', 'ponte.js', 'avvio.js', 'scarichi.js', 'battito.js', 'index.js', 'index.audio.worklet.js', 'index.audio.position.worklet.js',
  'font/gloock-latin-400-normal.woff2', 'font/figtree-latin-600-normal.woff2'];
const peso = f => fs.existsSync(path.join(DIR, f)) ? fs.statSync(path.join(DIR, f)).size : 0;
const mb = n => (n / 1e6).toFixed(2).padStart(7) + ' MB';
const lista = JSON.parse(fs.readFileSync(path.join(DIR, 'pacchi.json'), 'utf8'));
const somma = (pacco, parte) => (lista[pacco]?.[parte] || []).reduce((n, f) => n + f.peso, 0);

const pagina = PAGINA.reduce((n, f) => n + peso(f), 0), motore = [1, 2, 3].reduce((n, i) => n + peso(`index-${i}.wasm.br`), 0), base = peso('index.pck.br');
console.log('\n  che cosa                       comune      piena    leggera');
console.log('  pagina e script          ' + mb(pagina));
console.log('  motore (wasm in Brotli)  ' + mb(motore));
console.log('  base (index.pck.br)      ' + mb(base));
for (const pacco of Object.keys(lista))
  console.log('  ' + pacco.padEnd(25) + ['comune', 'piena', 'leggera'].map(p => somma(pacco, p) ? mb(somma(pacco, p)) : '      —   ').join(' '));
let male = false;
console.log('');
for (const [q, limite] of Object.entries(LIMITI)) {
  const prima = pagina + motore + base + PRIMA.reduce((n, p) => n + somma(p, 'comune') + somma(p, q), 0);
  const tutto = pagina + motore + base + Object.keys(lista).reduce((n, p) => n + somma(p, 'comune') + somma(p, q), 0);
  const ok = prima <= limite;
  male ||= !ok;
  // a 10 Mbit/s (un buon 4G in campagna) 1 MB = 0,8 s
  console.log(`  ${q.padEnd(8)} prima della masseria ${mb(prima)} (tetto ${limite / 1e6} MB) ${ok ? '✓' : '✗ OLTRE IL TETTO'} ≈ ${Math.round(prima * 8 / 10e6)} s a 10 Mbit/s · in tutto ${mb(tutto)}`);
}
console.log('');
if (male && TETTI === '1') { console.error('✗ tetto superato (ARCHITETTURA.md §4)'); process.exit(1); }
