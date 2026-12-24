/* I file grossi del gioco partono insieme appena si apre la pagina, non uno dopo l'altro. Il server dà a ogni scarico
   circa 0,7 MB al secondo (dal diario di chi gioca): in fila, i 23 MB della prima volta erano mezzo minuto di attesa.
   Prima il motore e ciò che serve alla masseria, poi piante, animali e casa. Il motore e il gioco li chiedono con i nomi
   di sempre: avvio.js dà loro ciò che è già in viaggio (prendi). L'elenco lo scrive strumenti/elenco-file.mjs. */
(function () {
  "use strict";
  const INSIEME = 5; // il browser ne tiene sei per sito: uno resta libero per il ricettario
  const PAUSE_S = [1, 3, 5];
  const QUOTA = 0.88; // la parte di barra degli scarichi (QUOTA_PACCHI in nucleo/pacchi.gd): il resto è la grafica
  const vero = window.fetch.bind(window);
  const inizio = performance.now();
  const viaggi = new Map(), coda = [];
  let attivi = 0, totale = 0, arrivati = 0, viaggiati = 0, mancano = 0, mostrato = 0;

  const fuori = window.NinettaScarichi = { partito: false, motore: [], base: "", prendi };

  /* ---- rete lenta o risparmio dati: si parte in leggera e lo si dice al gioco (?rete=lenta).
     Una qualità scelta a mano, in pagina o nelle impostazioni, vince. ---- */
  const q = new URLSearchParams(location.search), rete = navigator.connection;
  let scelte = {};
  try { scelte = JSON.parse(localStorage.getItem("ninetta-pref") || "{}") || {}; } catch (_) { /* memoria negata */ }
  const lenta = !!rete && (rete.saveData || /(^|-)[23]g$/.test(rete.effectiveType || ""));
  if (lenta) {
    if (!q.has("qualita") && scelte.qualita !== "piena") q.set("qualita", "leggera");
    q.set("rete", "lenta");
    history.replaceState(null, "", location.pathname + "?" + q + location.hash);
  }
  if (!document.createElement("canvas").getContext("webgl2")) return; // avvio.js lo dice: inutile scaricare

  /* la stessa scelta di nucleo/preferenze.gd: se un giorno non coincidono, il gioco scarica da sé ciò che gli serve */
  function qualita() {
    for (const s of [q.get("qualita"), scelte.qualita]) if (s === "piena" || s === "leggera") return s;
    const calmo = q.get("calmo") === "1" || scelte.movimento === "ridotto"
      || ((scelte.movimento || "auto") === "auto" && matchMedia("(prefers-reduced-motion: reduce)").matches);
    return navigator.hardwareConcurrency <= 4 || navigator.deviceMemory <= 4 || calmo || (rete && rete.saveData) ? "leggera" : "piena";
  }

  /* ---- un file in viaggio: i byte si tengono da parte man mano, anche se nessuno li ha ancora chiesti ---- */
  function accoda(voce, prima) {
    const v = { indirizzo: new URL(voce.nome + "?v=" + voce.versione, location.href).href, peso: voce.peso, prima, presi: 0, rubinetto: null, aperto: false };
    // la strada svelta (spedisci.php): il motore in Brotli, e tutto resta in memoria un anno
    v.svelto = "spedisci.php?n=" + voce.nome + "&v=" + voce.versione + (voce.br ? "&b=" + voce.br.versione : "");
    v.br = voce.br ? voce.br.peso : 0;
    v.intero = voce.aperto; // da un file che arriva già aperto si contano i byte compressi, per la barra e per il diario
    v.risposta = new Promise((si, no) => { v.rispondi = si; v.rinuncia = no; });
    v.risposta.catch(() => {}); // se fallisce lo saprà chi lo chiede
    viaggi.set(v.indirizzo, v);
    coda.push(v);
    if (prima) { totale += v.peso; mancano++; }
    return v.indirizzo;
  }
  function avanti() {
    while (attivi < INSIEME && coda.length) {
      const v = coda.shift();
      attivi++;
      porta(v).finally(() => {
        attivi--;
        if (v.prima && --mancano === 0) arrivatiTutti();
        avanti();
      });
    }
  }
  /* la strada svelta; se non risponde come deve (pubblicazione a metà, sito di prova senza PHP) si torna a quella di sempre */
  async function chiedi(v) {
    if (v.svelto) {
      const r = await vero(v.svelto);
      if (r.ok && r.headers.get("x-ninetta") === "1") return r;
      if (v.aperto) throw new Error("non è più lo stesso file"); // a metà di un file aperto non si continua con quello compresso
      v.svelto = "";
    }
    return vero(v.indirizzo);
  }
  async function porta(v) {
    for (let volta = 0; ; volta++) {
      try {
        const r = await chiedi(v), lungo = Number(r.headers.get("content-length"));
        const aperto = /br/i.test(r.headers.get("content-encoding") || ""), atteso = aperto ? v.br : v.peso;
        // un errore, o al suo posto la pagina d'ingresso: si consegna com'è, e chi l'ha chiesto capisce perché
        if (!r.ok || !r.body || (lungo && lungo !== atteso) || (v.rubinetto && aperto !== v.aperto)) { if (v.rubinetto) throw new Error("non è più lo stesso file"); v.rispondi(r); return; }
        if (!v.rubinetto) v.rispondi(new Response(new ReadableStream({ start(c) { v.rubinetto = c; } }), { status: r.status, headers: r.headers }));
        v.aperto = aperto;
        let salta = v.presi; // ricominciato dopo un'interruzione: la parte già consegnata non si ripete
        for (const lettore = r.body.getReader(); ;) {
          const { done, value } = await lettore.read();
          if (done) break;
          const pezzo = salta ? value.subarray(Math.min(salta, value.length)) : value;
          salta -= value.length - pezzo.length;
          if (!pezzo.length) continue;
          v.presi += pezzo.length;
          v.rubinetto.enqueue(pezzo);
          if (!v.prima) continue;
          arrivati += aperto ? pezzo.length * v.peso / v.intero : pezzo.length;
          viaggiati += aperto ? pezzo.length * v.br / v.intero : pezzo.length;
          mostra();
        }
        v.rubinetto.close();
        return;
      } catch (e) {
        if (volta >= PAUSE_S.length) { if (v.rubinetto) v.rubinetto.error(e); else v.rinuncia(e); return; }
        await ritenta(PAUSE_S[volta]);
      }
    }
  }
  // senza rete non si consumano i tentativi a vuoto: si aspetta che torni
  function ritenta(pausa) {
    return new Promise(si => {
      if (navigator.onLine !== false) { setTimeout(si, 1000 * pausa); return; }
      window.NinettaPonte.avviso("rete");
      addEventListener("online", () => { window.NinettaPonte.avviso(""); si(); }, { once: true });
    });
  }

  function mostra() {
    const ora = performance.now();
    if (ora - mostrato < 100 && mancano) return;
    mostrato = ora;
    // partito il motore, le parole le mette il gioco
    window.NinettaPonte.attesa(QUOTA * Math.min(1, arrivati / totale), fuori.partito ? "" : mancano ? "Porto la legna…" : "Accendo il focolare…");
  }
  function arrivatiTutti() {
    mostra();
    dispatchEvent(new CustomEvent("ninetta-scaricati", { detail: (viaggiati / 1e6).toFixed(1) + " MB in " + ((performance.now() - inizio) / 1000).toFixed(1) + " s" }));
    if (!lenta) for (const nome of ["vita", "casa", "nitido"]) gruppo(nome, false);
  }

  /* una risposta già in viaggio per questo indirizzo, una volta sola: chi riprova scarica davvero */
  function prendi(indirizzo) {
    if (typeof indirizzo !== "string") return null;
    const chiave = new URL(indirizzo, location.href).href, v = viaggi.get(chiave);
    viaggi.delete(chiave);
    return v ? v.risposta : null;
  }

  const file = JSON.parse(document.querySelector('meta[name="ninetta-file"]').content), scelta = qualita();
  function gruppo(nome, prima) {
    const parti = file[nome] || {};
    for (const voce of [...(parti.comune || []), ...(parti[scelta] || [])]) accoda(voce, prima);
  }
  fuori.motore = file.motore.map(voce => accoda(voce, true));
  fuori.base = accoda(file.base, true);
  gruppo("fuori", true);
  gruppo("nonna", true);
  avanti();
})();
