/* Le immagini a metà misura per la qualità leggera: si toglie il primo livello di mipmap, senza ricomprimere nulla.
   Metà lato = un quarto del peso sia da scaricare sia in memoria video. Lo usa strumenti/pacchi.mjs.
   Tre formati: la .ctex di Godot (un PNG/WebP per livello), la .ctex Basis Universal (dentro ha una KTX2 UASTC) e la .ktx2 ETC1S/BasisLZ (i codebook restano, si tolgono
   la voce del livello 0 e la sua descrizione). Ognuna torna null se non si può o non conviene ridurre. */

const LATO_MINIMO = 256; // sotto, il risparmio non vale la perdita

function ctex(b) {
  if (b.toString('latin1', 0, 4) !== 'GST2') return null;
  // 36 byte di intestazione (le misure «logiche», che restano: Godot le applica sopra l'immagine), poi i dati
  const forma = b.readUInt32LE(36), w = b.readUInt16LE(40), h = b.readUInt16LE(42), livelli = b.readUInt32LE(44);
  if (forma === 3) return basis(b);
  if ((forma !== 1 && forma !== 2) || livelli < 1 || Math.max(w, h) < LATO_MINIMO) return null;
  const primo = 4 + b.readUInt32LE(52);
  const testa = Buffer.from(b.subarray(0, 52));
  testa.writeUInt16LE(Math.max(1, w >> 1), 40);
  testa.writeUInt16LE(Math.max(1, h >> 1), 42);
  testa.writeUInt32LE(livelli - 1, 44);
  return Buffer.concat([testa, b.subarray(52 + primo)]);
}

/** La .ctex «Basis Universal» (compress/mode=4): dopo l'intestazione ci sono lunghezza, 4 byte di segni e una KTX2 UASTC */
function basis(b) {
  const dentro = ktx2(b.subarray(60, 56 + b.readUInt32LE(52)));
  if (!dentro) return null;
  const testa = Buffer.from(b.subarray(0, 60));
  testa.writeUInt16LE(dentro.readUInt32LE(20), 40);
  testa.writeUInt16LE(dentro.readUInt32LE(24), 42);
  testa.writeUInt32LE(b.readUInt32LE(44) - 1, 44);
  testa.writeUInt32LE(dentro.length + 4, 52);
  return Buffer.concat([testa, dentro]);
}

function ktx2(b) {
  if (b.length < 104 || b.toString('latin1', 1, 7) !== 'KTX 20') return null;
  const u32 = p => b.readUInt32LE(p), u64 = p => Number(b.readBigUInt64LE(p));
  const w = u32(20), h = u32(24), profondo = u32(28), strati = u32(32), facce = u32(36), livelli = u32(40), supercompressione = u32(44);
  // solo ciò che il gioco ha davvero: immagini piane in BasisLZ (ETC1S) o UASTC (senza o con zstd), con le mipmap
  if (supercompressione > 2 || profondo || strati > 1 || facce !== 1 || livelli < 2 || Math.max(w, h) < LATO_MINIMO) return null;
  const nw = Math.max(1, w >> 1), nh = Math.max(1, h >> 1);
  if (nw % 4 || nh % 4) return null; // il lettore di Godot rifiuta un primo livello non a blocchi interi
  const dfd = b.subarray(u32(48), u32(48) + u32(52));
  const kvd = b.subarray(u32(56), u32(56) + u32(60));
  const sgd = u64(72) ? b.subarray(u64(64), u64(64) + u64(72)) : Buffer.alloc(0);
  // nei dati globali: 20 byte di testa, una descrizione (20 byte) per livello dal più grande, poi i codebook
  const nuoviSgd = supercompressione === 1 ? Buffer.concat([sgd.subarray(0, 20), sgd.subarray(40)]) : sgd;
  const n = livelli - 1;
  const testa = Buffer.alloc(80 + 24 * n);
  b.copy(testa, 0, 0, 48);
  testa.writeUInt32LE(nw, 20);
  testa.writeUInt32LE(nh, 24);
  testa.writeUInt32LE(n, 40);
  let p = testa.length;
  const inizioDfd = p; p += dfd.length;
  const inizioKvd = kvd.length ? p : 0; p += kvd.length;
  const riempimento = Buffer.alloc((8 - (p % 8)) % 8); p += riempimento.length;
  testa.writeUInt32LE(inizioDfd, 48); testa.writeUInt32LE(dfd.length, 52);
  testa.writeUInt32LE(inizioKvd, 56); testa.writeUInt32LE(kvd.length, 60);
  testa.writeBigUInt64LE(BigInt(nuoviSgd.length ? p : 0), 64); testa.writeBigUInt64LE(BigInt(nuoviSgd.length), 72);
  p += nuoviSgd.length;
  // i dati dei livelli stanno dal più piccolo al più grande
  const dati = [];
  for (let i = n - 1; i >= 0; i--) {
    const voce = 80 + 24 * (i + 1), da = u64(voce), lungo = u64(voce + 8);
    testa.writeBigUInt64LE(BigInt(p), 80 + 24 * i);
    testa.writeBigUInt64LE(BigInt(lungo), 80 + 24 * i + 8);
    testa.writeBigUInt64LE(b.readBigUInt64LE(voce + 16), 80 + 24 * i + 16);
    dati.push(b.subarray(da, da + lungo));
    p += lungo;
  }
  return Buffer.concat([testa, dfd, kvd, riempimento, nuoviSgd, ...dati]);
}

export const mezza = (nome, dati) => nome.endsWith('.ctex') ? ctex(dati) : nome.endsWith('.ktx2') ? ktx2(dati) : null;
