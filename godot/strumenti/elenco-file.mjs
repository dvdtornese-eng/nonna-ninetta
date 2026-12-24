#!/usr/bin/env node
/* Divide il motore in pezzi (ognuno compresso per conto suo, in gzip e in Brotli), comprime il pacco di base e scrive nella pagina l'elenco dei
   file grossi, che web/scarichi.js scarica insieme. Lo chiama strumenti/pubblica.sh, dopo pacchi.mjs.
   Uso: node strumenti/elenco-file.mjs <index.wasm> <cartella esportata> [forza di Brotli, 11 = la massima: 40 s] */
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import crypto from 'node:crypto';
import {promisify} from 'node:util';

const [WASM, USCITA, FORZA = '11'] = process.argv.slice(2);
const PEZZI = 3;
const impronta = b => crypto.createHash('sha256').update(b).digest('hex').slice(0, 10);
const BR = {params: {[zlib.constants.BROTLI_PARAM_QUALITY]: Number(FORZA), [zlib.constants.BROTLI_PARAM_LGWIN]: 24}};
/* nome.gz per chi non capisce Brotli e per la strada di sempre, nome.br (br: impronta e peso) per web/spedisci.php; aperto = byte veri */
async function comprimi(nome, dati) {
  const [gz, br] = await Promise.all([promisify(zlib.gzip)(dati, {level: 9}), promisify(zlib.brotliCompress)(dati, BR)]);
  fs.writeFileSync(path.join(USCITA, nome + '.gz'), gz);
  fs.writeFileSync(path.join(USCITA, nome + '.br'), br);
  return {nome: nome + '.gz', versione: impronta(gz), peso: gz.length, aperto: dati.length, br: {versione: impronta(br), peso: br.length}};
}
const wasm = fs.readFileSync(WASM), passo = Math.ceil(wasm.length / PEZZI);
// il pacco di base è quasi tutto testo (codice, shader, dati): compresso perde un sesto. Tutti insieme: Brotli è lento
const [base, ...motore] = await Promise.all([comprimi('index.pck', fs.readFileSync(path.join(USCITA, 'index.pck'))),
  ...Array.from({length: PEZZI}, (_, i) => comprimi(`index-${i + 1}.wasm`, wasm.subarray(i * passo, (i + 1) * passo)))]);
fs.rmSync(path.join(USCITA, 'index.pck'));
const pacchi = JSON.parse(fs.readFileSync(path.join(USCITA, 'pacchi.json'), 'utf8'));
if (pacchi.nitido) delete pacchi.nitido.immagini; // serve al gioco, non alla pagina
const elenco = JSON.stringify({motore, base, ...pacchi});
if (/['<>&]/.test(elenco)) throw new Error("nell'elenco dei file c'è un segno che romperebbe la pagina");
const pagina = path.join(USCITA, 'index.html'), testo = fs.readFileSync(pagina, 'utf8');
if (testo.split('__ELENCO_FILE__').length !== 2) throw new Error('in index.html manca il posto per l’elenco dei file');
fs.writeFileSync(pagina, testo.replace('__ELENCO_FILE__', () => elenco));
