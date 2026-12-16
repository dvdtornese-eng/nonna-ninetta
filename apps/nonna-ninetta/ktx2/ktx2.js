// Tessiture compresse per la scheda video (KTX2 / Basis Universal) di Nonna Ninetta. Blocco 2 del rifacimento, D-78.
//
// Le immagini dei modelli sono file KTX2 (KHR_texture_basisu): restano compresse anche sulla scheda video, che così
// usa 4-8 volte meno memoria che con le WebP, e il telefono non deve decomprimere ogni immagine prima di disegnarla.
// Il trascodificatore è trascodifica.wasm (sorgente in app-sorgenti/nonna-ninetta-ktx2/): niente codice generato,
// quindi basta 'wasm-unsafe-eval' nella CSP del gioco. Gira in uno o due lavoratori (lavoratore.js), che si spengono
// da soli quando non c'è più niente da trascodificare.
//
// Uso (mondo.js):  NNKtx2.prepara(renderer); loader.setKTX2Loader(NNKtx2);
// Prove (?prova=1&ktx2=rgba|etc2|bc7|dxt|astc|etc1): forza un formato di uscita; NNKtx2.stato() dice cosa ha scelto.
(function () {
	"use strict";
	const VERSIONE = "2026-12-13-ktx2";
	const QUI = (document.currentScript && document.currentScript.src) ? new URL(".", document.currentScript.src).href : "ktx2/";
	const RIPOSO_MS = 5000;   // dopo 5 s senza lavoro i lavoratori si spengono (la loro memoria non si restringe)
	const PROVA = /[?&]prova=1/.test(location.search);
	const FORZA = PROVA ? ((location.search.match(/[?&]ktx2=(\w+)/) || [])[1] || "") : "";

	let cap = {};                    // formati compressi che la scheda video sa leggere
	let wasm = null;                 // byte di trascodifica.wasm (si tengono: pesano mezzo MB)
	let avvio = null;                // promessa dei lavoratori pronti
	let lavoratori = [];
	const coda = [];   // lavori in attesa che i lavoratori siano pronti
	let prossimo = 1, riposo = 0;
	const stato = { file: 0, ms: 0, byteScheda: 0, formati: {}, errori: 0, lavoratori: 0 };

	function prepara(renderer) {
		const e = renderer && renderer.extensions;
		if (!e) return;
		const c = (n) => { try { return !!e.has(n); } catch (x) { return false; } };
		cap = {
			astc: c("WEBGL_compressed_texture_astc"),
			bptc: c("EXT_texture_compression_bptc"),
			etc2: c("WEBGL_compressed_texture_etc"),
			etc1: c("WEBGL_compressed_texture_etc1"),
			s3tc: c("WEBGL_compressed_texture_s3tc"),
			s3tcSrgb: c("WEBGL_compressed_texture_s3tc_srgb"),
		};
		// three.js legge le estensioni con get(): le «accende» ora, prima che arrivi la prima tessitura
		for (const n of ["WEBGL_compressed_texture_astc", "EXT_texture_compression_bptc", "WEBGL_compressed_texture_etc",
			"WEBGL_compressed_texture_etc1", "WEBGL_compressed_texture_s3tc", "WEBGL_compressed_texture_s3tc_srgb"]) c(n);
		if (FORZA === "rgba") cap = {};
		else if (FORZA) cap.forza = FORZA;
		// i lavoratori partono subito, mentre si scaricano i modelli: la prima immagine (la masseria) non li aspetta
		avvia().catch(() => {});
	}

	function quantiLavoratori() {
		const n = (navigator.hardwareConcurrency || 2) - 1;
		return Math.max(1, Math.min(2, n));
	}

	function avvia() {
		if (avvio) return avvio;
		const byte = wasm ? Promise.resolve(wasm) : fetch(QUI + "trascodifica.wasm?v=" + VERSIONE, { credentials: "same-origin" })
			.then((r) => { if (!r.ok) throw new Error("trascodifica.wasm: " + r.status); return r.arrayBuffer(); })
			.then((b) => (wasm = b));
		avvio = byte.then((b) => Promise.allSettled(Array.from({ length: quantiLavoratori() }, () => nuovo(b))))
			.then((esiti) => {
				lavoratori = esiti.filter((x) => x.status === "fulfilled").map((x) => { x.value.byte = 0; return x.value; });
				stato.lavoratori = lavoratori.length;
				if (!lavoratori.length) throw esiti[0].reason;
				smista();
			});
		avvio.catch(() => { avvio = null; });
		return avvio;
	}

	function nuovo(b) {
		return new Promise((ok, no) => {
			const w = new Worker(QUI + "lavoratore.js?v=" + VERSIONE);
			w.lavori = new Map();   // i lavori mandati a questo lavoratore e non ancora tornati
			w.onmessage = (e) => {
				const m = e.data;
				if (m.tipo === "pronto") { w.onmessage = (ev) => ricevi(w, ev.data); w.onerror = (ev) => guasto(w, ev); ok(w); }
				else if (m.tipo === "errore") { w.terminate(); no(new Error(m.messaggio)); }
			};
			w.onerror = (ev) => { ev.preventDefault && ev.preventDefault(); w.terminate(); no(new Error(ev.message || "lavoratore KTX2")); };
			w.postMessage({ tipo: "avvia", wasm: b.slice(0), capacita: cap });
		});
	}

	// Ogni lavoro va SUBITO al lavoratore meno carico (in byte), che li fa uno dopo l'altro per conto suo. Se il
	// lavoratore ne ricevesse uno solo per volta, ogni immagine aspetterebbe che la pagina sia libera fra un fotogramma
	// e l'altro: con un telefono lento e 90 immagini la casa arrivava 15 secondi dopo.
	function smista() {
		clearTimeout(riposo);
		while (coda.length && lavoratori.length) {
			const j = coda.shift();
			let w = lavoratori[0];
			for (const x of lavoratori) if (x.byte < w.byte) w = x;
			w.lavori.set(j.id, j);
			w.byte += j.dati.byteLength;
			j.byte = j.dati.byteLength;
			w.postMessage({ tipo: "trascodifica", id: j.id, dati: j.dati }, [j.dati]);
			j.dati = null;
		}
		if (!coda.length && lavoratori.length && lavoratori.every((w) => !w.lavori.size)) riposo = setTimeout(spegni, RIPOSO_MS);
	}

	function ricevi(w, m) {
		if (m.tipo !== "fatto") return;
		const j = w.lavori.get(m.id);
		w.lavori.delete(m.id);
		if (j) { w.byte -= j.byte; if (m.errore) j.no(new Error(m.errore)); else j.ok(m.risultato); }
		smista();
	}

	function guasto(w, ev) {
		if (ev && ev.preventDefault) ev.preventDefault();
		w.terminate();
		lavoratori = lavoratori.filter((x) => x !== w);
		stato.lavoratori = lavoratori.length;
		for (const j of w.lavori.values()) j.no(new Error("lavoratore KTX2 fermato"));
		w.lavori.clear();
		if (!lavoratori.length) avvio = null;
		if (coda.length) avvia().catch(rifiutaTutti);
	}

	function spegni() {
		if (coda.length || lavoratori.some((w) => w.lavori.size)) return;
		for (const w of lavoratori) w.terminate();
		lavoratori = [];
		stato.lavoratori = 0;
		avvio = null;
	}

	function rifiutaTutti(err) {
		while (coda.length) coda.shift().no(err);
	}

	function trascodifica(dati) {
		return new Promise((ok, no) => {
			coda.push({ id: prossimo++, dati, ok, no });
			avvia().then(smista, (err) => rifiutaTutti(err));
		});
	}

	// Dal risultato del lavoratore alla tessitura di three.js
	function tessitura(r) {
		const livelli = r.livelli.map((l) => ({ data: l.dati, width: l.larghezza, height: l.altezza }));
		let t;
		if (r.motore === "RGBAFormat") {
			t = new THREE.DataTexture(livelli[0].data, r.larghezza, r.altezza, THREE.RGBAFormat, THREE.UnsignedByteType);
			t.mipmaps = livelli;
		} else {
			t = new THREE.CompressedTexture(livelli, r.larghezza, r.altezza, THREE[r.motore], THREE.UnsignedByteType);
		}
		const byte = livelli.reduce((a, l) => a + l.data.byteLength, 0);
		t.generateMipmaps = false;
		t.minFilter = livelli.length > 1 ? THREE.LinearMipmapLinearFilter : THREE.LinearFilter;
		t.magFilter = THREE.LinearFilter;
		t.encoding = r.srgb ? THREE.sRGBEncoding : THREE.LinearEncoding;
		t.premultiplyAlpha = !!r.premolt;
		t.flipY = false;
		t.userData.ktx2 = { motore: r.motore, byte, ms: r.ms };
		t.needsUpdate = true;
		stato.file++; stato.ms += r.ms; stato.byteScheda += byte;
		stato.formati[r.motore] = (stato.formati[r.motore] || 0) + 1;
		return t;
	}

	// Carica un file KTX2 (anche un indirizzo blob: del caricatore dei modelli) e restituisce la tessitura.
	function carica(url) {
		return fetch(url, { credentials: "same-origin" })
			.then((r) => { if (!r.ok) throw new Error(url + ": " + r.status); return r.arrayBuffer(); })
			.then(trascodifica)
			.then(tessitura)
			.catch((err) => { stato.errori++; console.warn("Nonna Ninetta: tessitura KTX2 non caricata", err); throw err; });
	}

	// Stessa forma dei caricatori di three.js, perché GLTFLoader.setKTX2Loader la chiama così
	function load(url, onLoad, onProgress, onError) {
		carica(url).then(onLoad, (err) => { if (onError) onError(err); });
	}

	window.NNKtx2 = {
		prepara, carica, load,
		stato: () => Object.assign({ capacita: Object.assign({}, cap) }, stato, { formati: Object.assign({}, stato.formati) }),
	};
})();
