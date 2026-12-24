#!/usr/bin/env node
/* Divide il motore in pezzi (ognuno compresso per conto suo), comprime il pacco di base e scrive nella pagina l'elenco dei file grossi, che
   web/scarichi.js scarica insieme. Lo chiama strumenti/pubblica.sh, dopo pacchi.mjs.
   Uso: node strumenti/elenco-file.mjs <index.wasm> <cartella esportata> */
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import crypto from 'node:crypto';

const [WASM, USCITA] = process.argv.slice(2);
const PEZZI = 3;
const impronta = b => crypto.createHash('sha256').update(b).digest('hex').slice(0, 10);
const wasm = fs.readFileSync(WASM), passo = Math.ceil(wasm.length / PEZZI);
const motore = Array.from({length: PEZZI}, (_, i) => {
  const dati = zlib.gzipSync(wasm.subarray(i * passo, (i + 1) * passo), {level: 9}), nome = `index-${i + 1}.wasm.gz`;
  fs.writeFileSync(path.join(USCITA, nome), dati);
  return {nome, versione: impronta(dati), peso: dati.length};
});
// il pacco di base è quasi tutto testo (codice, shader, dati): compresso perde un sesto
const pck = zlib.gzipSync(fs.readFileSync(path.join(USCITA, 'index.pck')), {level: 9});
fs.writeFileSync(path.join(USCITA, 'index.pck.gz'), pck);
fs.rmSync(path.join(USCITA, 'index.pck'));
const pacchi = JSON.parse(fs.readFileSync(path.join(USCITA, 'pacchi.json'), 'utf8'));
if (pacchi.nitido) delete pacchi.nitido.immagini; // serve al gioco, non alla pagina
const elenco = JSON.stringify({motore, base: {nome: 'index.pck.gz', versione: impronta(pck), peso: pck.length}, ...pacchi});
if (/['<>&]/.test(elenco)) throw new Error("nell'elenco dei file c'è un segno che romperebbe la pagina");
const pagina = path.join(USCITA, 'index.html'), testo = fs.readFileSync(pagina, 'utf8');
if (testo.split('__ELENCO_FILE__').length !== 2) throw new Error('in index.html manca il posto per l’elenco dei file');
fs.writeFileSync(pagina, testo.replace('__ELENCO_FILE__', () => elenco));
