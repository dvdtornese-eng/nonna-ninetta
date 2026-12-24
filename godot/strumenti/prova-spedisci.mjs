#!/usr/bin/env node
/* Prova di web/spedisci.php con PHP vero (pochi secondi): che cosa spedisce, a chi, e che cosa rifiuta.
   Uso: node strumenti/prova-spedisci.mjs */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import http from 'node:http';
import zlib from 'node:zlib';
import crypto from 'node:crypto';
import {fileURLToPath} from 'node:url';
import {apri, BASE} from './cancello-finto.mjs';

const QUI = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const DIR = fs.mkdtempSync(path.join(os.tmpdir(), 'spedisci-'));
process.on('exit', () => fs.rmSync(DIR, {recursive: true, force: true}));
const impronta = b => crypto.createHash('sha256').update(b).digest('hex').slice(0, 10);
const intero = crypto.randomBytes(300000).toString('hex'), gz = zlib.gzipSync(intero), br = zlib.brotliCompressSync(intero, {params: {[zlib.constants.BROTLI_PARAM_QUALITY]: 3}});
const pacco = crypto.randomBytes(200000);
fs.copyFileSync(path.join(QUI, 'web', 'spedisci.php'), path.join(DIR, 'spedisci.php'));
for (const [nome, dati] of [['index-1.wasm.gz', gz], ['index-1.wasm.br', br], ['fuori-comune.pck', pacco], ['segreto.txt', 'SEGRETO']]) fs.writeFileSync(path.join(DIR, nome), dati);

const server = await apri(DIR), {port} = server.address();
if (!server.php) { console.log('– spedisci.php: qui PHP non c’è, non provato'); process.exit(0); }
const chiedi = (query, codifiche, metodo = 'GET') => new Promise((si, no) => {
  http.request({port, host: '127.0.0.1', method: metodo, path: BASE + 'spedisci.php?' + query, headers: codifiche ? {'accept-encoding': codifiche} : {}}, r => {
    const pezzi = [];
    r.on('data', p => pezzi.push(p)).on('end', () => si({stato: r.statusCode, h: r.headers, corpo: Buffer.concat(pezzi)}));
  }).on('error', no).end();
});
let male = 0;
const esito = (ok, che) => { if (!ok) { male++; console.log('  ✗ ' + che); } };
const V = impronta(gz), B = impronta(br), TUTTE = 'gzip, deflate, br, zstd';

let r = await chiedi(`n=index-1.wasm.gz&v=${V}&b=${B}`, TUTTE);
esito(r.stato === 200 && r.h['content-encoding'] === 'br' && r.corpo.equals(br) && Number(r.h['content-length']) === br.length, 'il motore arriva in Brotli, con la sua lunghezza');
esito(/immutable/.test(r.h['cache-control']) && /private/.test(r.h['cache-control']) && r.h['x-ninetta'] === '1' && /accept-encoding/i.test(r.h.vary), 'resta in memoria un anno, solo per chi l’ha chiesto');
for (const [che, codifiche] of [['non lo capisce', 'gzip, deflate'], ['lo rifiuta', 'gzip, br;q=0'], ['non dice niente', '']]) {
  r = await chiedi(`n=index-1.wasm.gz&v=${V}&b=${B}`, codifiche);
  esito(r.stato === 200 && !r.h['content-encoding'] && r.corpo.equals(gz), `browser che ${che}: arriva il gzip`);
}
r = await chiedi(`n=index-1.wasm.gz&v=${V}&b=0000000000`, TUTTE);
esito(r.stato === 200 && !r.h['content-encoding'] && r.corpo.equals(gz), 'gemello di un’altra pubblicazione: arriva il gzip');
r = await chiedi(`n=fuori-comune.pck&v=${impronta(pacco)}`, TUTTE);
esito(r.stato === 200 && !r.h['content-encoding'] && r.corpo.equals(pacco) && /immutable/.test(r.h['cache-control']), 'un pacco arriva com’è');
r = await chiedi(`n=fuori-comune.pck&v=${impronta(pacco)}`, TUTTE, 'HEAD');
esito(r.stato === 200 && r.corpo.length === 0 && Number(r.h['content-length']) === pacco.length, 'HEAD: solo le intestazioni');
for (const query of [`n=index-1.wasm.gz&v=0000000000&b=0000000000`, 'n=fuori-comune.pck', 'n=fuori-comune.pck&v=', `n[]=fuori-comune.pck&v=${impronta(pacco)}`, `n=fuori-comune.pck&v[]=${impronta(pacco)}`,
  `n=segreto.txt&v=${impronta('SEGRETO')}`, `n=../fuori-comune.pck&v=${impronta(pacco)}`, `n=fuori-comune.pck%00&v=${impronta(pacco)}`, `n=fuori-comune.pck%0A&v=${impronta(pacco)}`, 'n=spedisci.php&v=0000000000', 'n=manca.pck&v=0000000000', '']) {
  r = await chiedi(query, TUTTE);
  esito(r.stato === 404 && !r.h['x-ninetta'] && /no-store/.test(r.h['cache-control']) && !r.corpo.includes('SEGRETO'), `rifiutato: ${query || '(niente)'} (${r.stato})`);
}
console.log(male ? `✗ spedisci.php: ${male} prove fallite` : '✓ spedisci.php');
process.exit(male ? 1 : 0);
