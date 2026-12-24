/* Godot dà a ogni nodo delle scene un numero a caso, diverso a ogni importazione («node_ids» nei file .scn): due
   esportazioni uguali avevano pacchi diversi e, dopo ogni pubblicazione, il browser riscaricava tutto il gioco.
   Qui il numero si ricava dal nome della scena e dal posto del nodo: se la scena non cambia, il suo file resta identico.
   In gioco quei numeri non servono (l'editor li usa per ritrovare un nodo rinominato). Lo chiama strumenti/pacchi.mjs.
   Godot comprime le risorse a blocchetti di 4 kB, ognuno per conto suo: qui si richiudono in un blocco solo e con più
   impegno, e un modello pesa dal 15 al 30% in meno da scaricare. Il motore le legge allo stesso modo. */
import crypto from 'node:crypto';
import zlib from 'node:zlib';

const CHIAVE = Buffer.from('\x09\0\0\0node_ids\0', 'latin1'); // la voce del dizionario, con la sua lunghezza davanti
const INTERI = 32; // PackedInt32Array nel formato binario delle risorse

/* RSCC: la risorsa in blocchi compressi con zstd, con le misure dei blocchi in testa */
function apri(b) {
  if (b.toString('latin1', 0, 4) !== 'RSCC') return null;
  if (b.readUInt32LE(4) !== 2) throw new Error('compressione non prevista');
  const blocco = b.readUInt32LE(8), totale = b.readUInt32LE(12), quanti = Math.floor(totale / blocco) + 1, pezzi = [];
  let p = 16 + quanti * 4;
  for (let i = 0; i < quanti; i++) {
    const lungo = b.readUInt32LE(16 + i * 4);
    pezzi.push(zlib.zstdDecompressSync(b.subarray(p, p + lungo)));
    p += lungo;
  }
  const dati = Buffer.concat(pezzi);
  if (dati.length < totale) throw new Error('scena compressa incompleta');
  return dati.subarray(0, totale);
}

const IMPEGNO = {params: {[zlib.constants.ZSTD_c_compressionLevel]: 19, [zlib.constants.ZSTD_c_windowLog]: 23}}; // finestra da 8 MB

function chiudi(dati) {
  const testa = Buffer.alloc(20), pezzo = zlib.zstdCompressSync(dati, IMPEGNO);
  testa.write('RSCC', 0, 'latin1');
  // blocco un byte più lungo dei dati: così Godot ne conta uno solo (totale / blocco + 1)
  testa.writeUInt32LE(2, 4); testa.writeUInt32LE(dati.length + 1, 8); testa.writeUInt32LE(dati.length, 12);
  testa.writeUInt32LE(pezzo.length, 16);
  return Buffer.concat([testa, pezzo, Buffer.from('RSCC', 'latin1')]);
}

/* la risorsa richiusa meglio e, se è una scena, con i numeri fissi; ciò che non è né l'una né l'altra torna com'era */
export function fissa(nome, file) {
  const chiusa = apri(file);
  if (!nome.endsWith('.scn')) return chiusa ? piccola(chiudi(chiusa), file) : file;
  const dati = Buffer.from(chiusa || file), usati = new Set();
  let trovati = 0;
  for (let p = dati.indexOf(CHIAVE); p >= 0; p = dati.indexOf(CHIAVE, p + 1)) {
    const q = p + CHIAVE.length;
    if (dati.readUInt32LE(q) !== INTERI) continue;
    const n = dati.readUInt32LE(q + 4);
    for (let i = 0; i < n; i++) {
      let numero, giro = 0;
      do numero = crypto.createHash('sha256').update(`${nome}#${trovati}#${i}#${giro++}`).digest().readUInt32LE(0) & 0x7fffffff;
      while (!numero || usati.has(numero));
      usati.add(numero);
      dati.writeUInt32LE(numero, q + 8 + i * 4);
    }
    trovati++;
  }
  return chiusa ? chiudi(dati) : trovati ? dati : file;
}

const piccola = (a, b) => a.length < b.length ? a : b;
