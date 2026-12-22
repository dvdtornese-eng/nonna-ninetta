#!/usr/bin/env node
/* Riassume i rapporti di chiusura del Mac dopo la prova su iPhone simulato (prova-iphone.yml): chi si è chiuso, perché, dove.
   SimMetalHost è il programma del Mac che imita la scheda grafica dell'iPhone: su un telefono vero non esiste. */
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const cartella = path.join(os.homedir(), 'Library/Logs/DiagnosticReports');
const rapporti = fs.existsSync(cartella) ? fs.readdirSync(cartella).filter(x => x.endsWith('.ips')).sort() : [];
console.log(`== programmi chiusi: ${rapporti.length}`);
for (const nome of rapporti.slice(0, 12)) {
  try {
    const testo = fs.readFileSync(path.join(cartella, nome), 'utf8'), d = JSON.parse(testo.slice(testo.indexOf('\n') + 1));
    console.log(`\n${nome}\n  ${JSON.stringify(d.exception ?? {})} ${JSON.stringify(d.termination ?? {})}`.slice(0, 500));
    if (d.asi) console.log('  ' + JSON.stringify(d.asi).slice(0, 900));
    const pila = d.lastExceptionBacktrace ?? d.threads?.[d.faultingThread]?.frames ?? [];
    for (const f of pila.slice(0, 14)) console.log(`  ${(d.usedImages?.[f.imageIndex]?.name ?? '?').padEnd(28)} ${(f.symbol ?? '+' + f.imageOffset).slice(0, 150)}`);
  } catch (e) { console.log(`\n${nome}: non si legge (${e.message})`); }
}
