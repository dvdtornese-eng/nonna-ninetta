// Lavoratore del trascodificatore KTX2 di Nonna Ninetta (vedi ktx2.js e app-sorgenti/nonna-ninetta-ktx2/LEGGIMI.md).
// Riceve i byte di trascodifica.wasm, poi un file KTX2 alla volta: lo trasforma nel formato compresso che la scheda
// video sa leggere (o in RGBA semplice se non ne sa leggere nessuno) e rimanda i livelli già pronti.
// Niente JavaScript generato: solo WebAssembly.instantiate, permesso dalla CSP del gioco con 'wasm-unsafe-eval'.
"use strict";

// Numeri dei formati di Basis Universal (transcoder_texture_format in basisu_transcoder.h, v1.60)
const F = { ETC1: 0, ETC2: 1, BC1: 2, BC3: 3, BC7: 6, ASTC: 10, RGBA32: 13 };

let es = null;          // funzioni esportate dal modulo
let cap = {};           // formati che la scheda video sa leggere (li manda ktx2.js)

// Il modulo è compilato per WASI ma non scrive su file: bastano tre funzioni finte.
function wasi() {
	return {
		wasi_snapshot_preview1: {
			fd_close: () => 0,
			fd_seek: (fd, scarto, dove, nuova) => { new Uint32Array(es.memory.buffer, nuova, 2).fill(0); return 0; },
			fd_write: (fd, iov, n, scritti) => {
				// conta i byte come scritti (senza, la libreria C riproverebbe all'infinito) e li manda alla console
				const m = es.memory.buffer, u = new Uint32Array(m);
				let tot = 0, testo = "";
				for (let i = 0; i < n; i++) {
					const p = u[(iov >> 2) + i * 2], l = u[(iov >> 2) + i * 2 + 1];
					tot += l; testo += new TextDecoder().decode(new Uint8Array(m, p, l));
				}
				new Uint32Array(m, scritti, 1)[0] = tot;
				if (testo.trim()) console.warn("KTX2:", testo.trim());
				return 0;
			},
		},
	};
}

// Sceglie il formato di uscita come fa three.js (KTX2Loader), con due regole in più: un'immagine a colori (sRGB)
// non va in ETC1 né in S3TC senza l'estensione sRGB, perché la scheda la leggerebbe come lineare (colori sbiaditi).
function scegli(tipo, alfa, srgb) {
	const forza = cap.forza;
	const ok = (f) => !forza || forza === f;
	const s3 = cap.s3tc && (!srgb || cap.s3tcSrgb);
	if (tipo === 1 && cap.astc && ok("astc")) return { f: F.ASTC, motore: "RGBA_ASTC_4x4_Format" };
	if (tipo === 0 && cap.etc2 && ok("etc2")) return alfa ? { f: F.ETC2, motore: "RGBA_ETC2_EAC_Format" } : { f: F.ETC1, motore: "RGB_ETC2_Format" };
	if (cap.bptc && ok("bc7")) return { f: F.BC7, motore: "RGBA_BPTC_Format" };
	if (tipo === 1 && cap.etc2 && ok("etc2")) return alfa ? { f: F.ETC2, motore: "RGBA_ETC2_EAC_Format" } : { f: F.ETC1, motore: "RGB_ETC2_Format" };
	if (s3 && ok("dxt")) return alfa ? { f: F.BC3, motore: "RGBA_S3TC_DXT5_Format" } : { f: F.BC1, motore: "RGB_S3TC_DXT1_Format" };
	if (cap.etc1 && !srgb && !alfa && ok("etc1")) return { f: F.ETC1, motore: "RGB_ETC1_Format" };
	return { f: F.RGBA32, motore: "RGBAFormat" };
}

function trascodifica(dati) {
	const n = dati.byteLength;
	const pIn = es.nt_alloca(n);
	new Uint8Array(es.memory.buffer, pIn, n).set(new Uint8Array(dati));
	const t = es.nt_apri(pIn, n);
	if (!t) { es.nt_libera(pIn); throw new Error("file KTX2 non valido"); }
	const pU = es.nt_alloca(64);
	try {
		es.nt_info(t, pU);
		let u = new Uint32Array(es.memory.buffer, pU, 10);
		const larg = u[0], alt = u[1], livelli = u[2], tipo = u[5], alfa = u[6] === 1, srgb = u[7] === 2;
		const premolt = (u[8] & 1) === 1;
		if (tipo > 1) throw new Error("KTX2 non Basis (né ETC1S né UASTC)");
		if (!es.nt_comincia(t)) throw new Error("trascodifica non avviata");
		const scelta = scegli(tipo, alfa, srgb);
		const uscita = [], buffer = [];
		for (let l = 0; l < livelli; l++) {
			if (!es.nt_livello(t, l, pU)) throw new Error("livello " + l + " mancante");
			u = new Uint32Array(es.memory.buffer, pU, 4);
			const w = u[0], h = u[1];
			const byte = es.nt_byte(scelta.f, w, h);
			const pOut = es.nt_alloca(byte);
			const fatto = es.nt_trascodifica(t, l, pOut, byte, scelta.f);
			// la memoria può essere cresciuta durante le chiamate: si rilegge sempre dal buffer attuale
			const copia = fatto ? new Uint8Array(es.memory.buffer, pOut, byte).slice() : null;
			es.nt_libera(pOut);
			if (!copia) throw new Error("livello " + l + " non trascodificato");
			uscita.push({ larghezza: w, altezza: h, dati: copia });
			buffer.push(copia.buffer);
		}
		return { larghezza: larg, altezza: alt, srgb, alfa, premolt, tipo, motore: scelta.motore, livelli: uscita, buffer };
	} finally {
		es.nt_libera(pU);
		es.nt_chiudi(t);
		es.nt_libera(pIn);
	}
}

self.onmessage = async (e) => {
	const m = e.data;
	if (m.tipo === "avvia") {
		try {
			cap = m.capacita || {};
			const r = await WebAssembly.instantiate(m.wasm, wasi());
			es = r.instance.exports;
			es._initialize();
			es.nt_inizializza();
			self.postMessage({ tipo: "pronto" });
		} catch (err) {
			self.postMessage({ tipo: "errore", messaggio: String(err && err.message || err) });
		}
		return;
	}
	if (m.tipo === "trascodifica") {
		try {
			const t0 = performance.now();
			const r = trascodifica(m.dati);
			const buffer = r.buffer; delete r.buffer;
			r.ms = performance.now() - t0;
			self.postMessage({ tipo: "fatto", id: m.id, risultato: r }, buffer);
		} catch (err) {
			self.postMessage({ tipo: "fatto", id: m.id, errore: String(err && err.message || err) });
		}
	}
};
