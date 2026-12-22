#!/usr/bin/env node
/* Di chi è ogni file (regole in godot/PROPRIETA.json).
   Senza argomenti: si ferma se un file seguito da git non ha un proprietario.
   --ramo <rif> [--area <nome>]: aree toccate da un ramo rispetto a origin/main; con --area elenca gli sconfinamenti. */
import fs from 'node:fs';
import {execFileSync} from 'node:child_process';

const radice = new URL('../../', import.meta.url);
const regole = JSON.parse(fs.readFileSync(new URL('godot/PROPRIETA.json', radice), 'utf8')).regole
  .map(([p, area]) => [new RegExp('^' + p.replace(/[.+?^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '[^/]*')), area]);
const di = f => regole.find(([re]) => re.test(f))?.[1];
const git = (...a) => execFileSync('git', ['-c', 'core.quotepath=off', ...a], {cwd: radice, encoding: 'utf8', maxBuffer: 1 << 26}).split('\n').filter(Boolean);
const dopo = nome => { const i = process.argv.indexOf(nome); return i > 0 ? process.argv[i + 1] : null; };

const ramo = dopo('--ramo'), area = dopo('--area');
const file = ramo ? git('diff', '--name-only', `origin/main...${ramo}`) : git('ls-files');
const senza = file.filter(f => !di(f));
if (senza.length) console.log(`✗ file senza proprietario (aggiungere una regola in godot/PROPRIETA.json):\n  ${senza.slice(0, 20).join('\n  ')}`);
if (ramo) {
  const conto = {};
  for (const f of file) conto[di(f) ?? '?'] = (conto[di(f) ?? '?'] ?? 0) + 1;
  console.log(Object.entries(conto).map(([a, n]) => `${a} ${n}`).join(' · '));
  const fuori = area ? file.filter(f => di(f) && di(f) !== area && di(f) !== 'tutti') : [];
  if (fuori.length) { console.log(`✗ fuori dall'area ${area}:`); for (const f of fuori.slice(0, 30)) console.log(`  ${di(f)}  ${f}`); }
  process.exit(senza.length || fuori.length ? 1 : 0);
}
if (!senza.length) console.log(`✓ ${file.length} file, tutti con un proprietario`);
process.exit(senza.length ? 1 : 0);
