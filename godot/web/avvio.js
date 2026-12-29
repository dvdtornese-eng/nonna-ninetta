/* Avvio della versione Godot: controlla il browser, apre il motore che scarichi.js sta scaricando (compresso), tiene
   la schermata d'attesa e gli avvisi. File a parte perché la CSP vieta gli script nell'HTML.
   I pesi e le versioni stanno in <meta name="ninetta">, scritti da strumenti/pubblica.sh. */
(function () {
  "use strict";
  const $ = id => document.getElementById(id);
  const dati = document.querySelector('meta[name="ninetta"]').dataset;
  const tela = $("canvas");
  const LENTO_MS = 12000;
  const FERMO_S = 45; // secondi senza un passo avanti prima di dirlo
  const DETTAGLI_S = 15;
  const inizio = Date.now();
  let guasto = false, partito = false;

  /* ---- avvisi ---- */
  function fallito(titolo, testo, conRicarica) {
    guasto = true;
    $("guasto-titolo").textContent = titolo;
    $("guasto-testo").textContent = testo;
    $("guasto-dettagli").textContent = dettagli();
    $("guasto-ricarica").hidden = !conRicarica;
    $("guasto").hidden = false;
    const primo = conRicarica ? $("guasto-ricarica") : $("guasto-leggi");
    if (primo) primo.focus();
  }
  // una riga da fotografare e mandare, se il gioco non si apre
  function dettagli() {
    const passo = $("attesa-testo") ? $("attesa-testo").textContent : "gioco aperto";
    return "Passo: " + passo + " · grafica da preparare: " + (globalThis.ninettaDaPreparare || 0) + " · " + Math.round((Date.now() - inizio) / 1000) + " s";
  }

  /* ---- la guardia: se la barra e la scritta non cambiano più, lo si dice invece di aspettare per sempre.
     Si contano i battiti e non l'orologio: mentre il browser è occupato, o la scheda è nascosta, il tempo non corre ---- */
  let visto = "", fermo = 0, fermato = false;
  const guardia = setInterval(() => {
    if (!$("attesa") || $("attesa").classList.contains("via")) {
      clearInterval(guardia);
      if (fermato) $("guasto").hidden = true;
      return;
    }
    if (document.hidden) return;
    const adesso = $("attesa-barra").style.transform + $("attesa-testo").textContent + (globalThis.ninettaDaPreparare || 0);
    if (adesso !== visto) {
      visto = adesso; fermo = 0;
      if (fermato) { fermato = guasto = false; $("guasto").hidden = true; } // era solo lento: si riprende
    } else if (++fermo === FERMO_S && !guasto) {
      fermato = true;
      fallito("La masseria non si apre", "Il caricamento si è fermato. Ricarica la pagina; se succede ancora, leggi intanto le ricette senza 3D.", true);
    }
    $("attesa-dettagli").hidden = fermo < DETTAGLI_S; // la riga tecnica solo quando non si muove più niente
    if (fermo >= DETTAGLI_S) $("attesa-dettagli").textContent = dettagli();
  }, 1000);
  // il motore non aspetta l'esito di WebAssembly: senza questo un errore lì lascerebbe la schermata ferma
  addEventListener("unhandledrejection", e => {
    if (partito || guasto) return;
    console.error(e.reason);
    fallito("La masseria non si è aperta", "Il browser non è riuscito ad avviare il gioco. Ricarica la pagina; se succede ancora, leggi intanto le ricette senza 3D.", true);
  });
  $("guasto-ricarica").addEventListener("click", () => location.reload());
  if (location.pathname.indexOf("/p/") === 0) $("guasto-casa").hidden = true; // dal link pubblico non c'è il sito

  /* ---- il dito è del gioco: Safari non deve ingrandire né far scorrere la pagina ---- */
  for (const tipo of ["gesturestart", "gesturechange", "dblclick"]) document.addEventListener(tipo, e => e.preventDefault(), { passive: false });
  document.addEventListener("contextmenu", e => { if (e.target === tela) e.preventDefault(); });
  addEventListener("scroll", () => { if (scrollX || scrollY) scrollTo(0, 0); });

  /* ---- contesto grafico perso (il telefono ha ripreso la memoria): si ricarica con garbo, ma senza girare a vuoto ---- */
  tela.addEventListener("webglcontextlost", e => {
    e.preventDefault();
    if (!document.hidden) window.NinettaPonte.fragile(); // a scheda nascosta la memoria se la riprende il telefono: non conta
    let ultima = 0;
    try { ultima = Number(sessionStorage.getItem("ninetta-ricarica")) || 0; } catch (_) { /* memoria negata */ }
    if (Date.now() - ultima < 60000) {
      fallito("La grafica si è fermata", "Il dispositivo non riesce a tenere aperta la masseria. Chiudi qualche altra scheda e ricarica, oppure leggi le ricette senza 3D.", true);
      return;
    }
    try { sessionStorage.setItem("ninetta-ricarica", String(Date.now())); } catch (_) { /* memoria negata */ }
    fallito("Un momento", "La grafica si è fermata: riapro la masseria.", true);
    setTimeout(() => location.reload(), 1800);
  });

  /* ---- serve WebGL2 ---- */
  if (!document.createElement("canvas").getContext("webgl2")) {
    $("attesa").remove();
    fallito("Qui la masseria non si apre", "Questo browser non ha la grafica 3D che serve (WebGL2). Puoi aggiornarlo, oppure leggere le ricette senza 3D: sono le stesse.", false);
    return;
  }

  /* ---- il motore viaggia compresso e in pezzi (index-1.wasm.gz…), aperti qui nel browser e rimessi in fila ---- */
  function caricaScript(indirizzo) {
    return new Promise((si, no) => {
      const s = document.createElement("script");
      s.src = indirizzo; s.onload = si; s.onerror = () => no(new Error("non si scarica " + indirizzo));
      document.head.appendChild(s);
    });
  }
  async function apriPezzo(r) {
    if (!r.ok || !r.body) throw new Error("il motore non arriva: " + r.status);
    if (/gzip|br/i.test(r.headers.get("content-encoding") || "")) return r.body; // già aperto dal browser: aprirlo due volte fallisce
    if (window.DecompressionStream) return r.body.pipeThrough(new DecompressionStream("gzip"));
    // browser senza DecompressionStream (iOS prima del 16.4): si scarica tutto e si apre con fflate
    if (!window.fflate) await caricaScript("terzi/fflate.js?v=" + dati.vRipiego);
    return new Blob([window.fflate.gunzipSync(new Uint8Array(await r.arrayBuffer()))]).stream();
  }
  const scarichi = window.NinettaScarichi, scarica = window.fetch.bind(window);
  async function motoreIntero() {
    const pezzi = scarichi.motore.map(p => scarichi.prendi(p) || scarica(p));
    return new Response(new ReadableStream({
      async start(tutto) {
        try {
          for (const p of pezzi) {
            for (const lettore = (await apriPezzo(await p)).getReader(); ;) {
              const { done, value } = await lettore.read();
              if (done) break;
              tutto.enqueue(value);
            }
          }
          tutto.close();
        } catch (e) { tutto.error(e); }
      },
    }), { status: 200, headers: { "content-type": "application/wasm" } });
  }
  async function baseIntera() {
    const r = await (scarichi.prendi(scarichi.base) || scarica(scarichi.base));
    return r.ok && r.body ? new Response(await apriPezzo(r), { status: 200 }) : r;
  }
  window.fetch = function (risorsa, opzioni) {
    if (risorsa === "index.wasm") return motoreIntero();
    if (risorsa === "index.pck") return baseIntera();
    return scarichi.prendi(risorsa) || scarica(risorsa, opzioni);
  };

  /* ---- il caricamento va avanti anche se non lo si guarda. A una scheda nascosta, o a una finestra coperta da
     un'altra, il browser non dà più fotogrammi, e senza fotogrammi il motore si ferma: chi andava a fare altro ritrovava
     la barra dove l'aveva lasciata. Finché la masseria non è aperta, se i fotogrammi veri mancano li batte battito.js.
     Dopo no: a gioco aperto una scheda nascosta deve riposare. ---- */
  const veroFotogramma = window.requestAnimationFrame, veroAnnulla = window.cancelAnimationFrame;
  const SENZA_FOTOGRAMMI_MS = 250;
  const PRIMO = 1e9; // i nostri numeri partono da qui: non si confondono con quelli del browser quando si annulla
  let coda = new Map(), numero = PRIMO, prenotato = false, ultimoVero = performance.now(), orologio = null;
  function fotogramma(t) {
    const adesso = coda;
    coda = new Map();
    for (const f of adesso.values()) {
      try { f(t); } catch (e) { window.reportError ? reportError(e) : console.error(e); }
    }
  }
  function prenota() {
    if (prenotato) return; // uno solo in attesa: da nascosti non arrivano mai e si accumulerebbero
    prenotato = true;
    veroFotogramma.call(window, t => { prenotato = false; ultimoVero = performance.now(); fotogramma(t); });
  }
  function finito() {
    if (!orologio) return;
    orologio.terminate();
    orologio = null;
    if (coda.size) prenota();
  }
  try {
    orologio = new Worker("battito.js?v=" + dati.vBattito);
    orologio.onmessage = () => {
      if (performance.now() - ultimoVero > SENZA_FOTOGRAMMI_MS) fotogramma(performance.now());
      if (orologio) orologio.postMessage(0);
    };
    orologio.onerror = finito;
    orologio.postMessage(0);
    window.requestAnimationFrame = f => { coda.set(++numero, f); prenota(); return numero; };
    window.cancelAnimationFrame = id => { if (id > PRIMO) coda.delete(id); else veroAnnulla.call(window, id); };
    addEventListener("ninetta-aperto", finito, { once: true });
  } catch (_) { orologio = null; /* niente Worker: si carica solo in vista, come prima */ }

  /* ---- partenza ---- */
  const lento = setTimeout(() => { if (!guasto && $("attesa")) $("attesa-lento").hidden = false; }, LENTO_MS);
  $("attesa-ricette").addEventListener("click", () => { window.NinettaPonte.leggoIntanto(); tela.focus(); });

  const motore = new Engine({
    // niente archivio IndexedDB: il gioco non ci scrive (le preferenze stanno in localStorage), e il motore ne aspetterebbe
    // la risposta prima di partire, per sempre se Safari non la dà
    persistentPaths: [],
    canvas: tela,
    executable: "index",
    args: [],
    canvasResizePolicy: 2,
    focusCanvas: true,
    experimentalVK: true, // campo HTML vero sopra il disegno: apre la tastiera del telefono per i LineEdit
    fileSizes: { "index.wasm": Number(dati.wasm), "index.pck": Number(dati.pck) },
    gdextensionLibs: [],
    onExit(codice) { if (codice !== 0) fallito("La masseria si è chiusa", "Il gioco si è fermato. Ricarica la pagina.", true); },
  });

  motore.startGame().then(() => {
    partito = scarichi.partito = true;
    clearTimeout(lento);
    const tasto = $("attesa-ricette");
    if (tasto) tasto.hidden = false; // l'interfaccia c'è già: le ricette si leggono mentre arriva la masseria
    window.dispatchEvent(new CustomEvent("ninetta-partito"));
  }).catch(errore => {
    clearTimeout(lento);
    console.error(errore);
    fallito("La masseria non si è aperta", navigator.onLine === false
      ? "Sembra che manchi la connessione. Quando torna, ricarica la pagina."
      : "Non sono riuscito a caricare il gioco. Controlla la connessione e ricarica; se non va, leggi intanto le ricette.", true);
  });
})();
