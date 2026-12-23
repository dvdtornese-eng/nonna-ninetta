/* Avvio della versione Godot: controlla il browser, scarica il motore (spedito compresso) e il primo pacco, tiene
   la schermata d'attesa e gli avvisi. File a parte perché la CSP vieta gli script nell'HTML.
   I pesi e le versioni stanno in <meta name="ninetta">, scritti da strumenti/pubblica.sh. */
(function () {
  "use strict";
  const $ = id => document.getElementById(id);
  const dati = document.querySelector('meta[name="ninetta"]').dataset;
  const tela = $("canvas");
  const QUOTA_MOTORE = 0.35; // il resto della barra lo riempiono i pacchi della masseria (nucleo/pacchi.gd)
  const LENTO_MS = 12000;
  const FERMO_S = 45; // secondi senza un passo avanti prima di dirlo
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
      fallito("La masseria non si apre", "Il caricamento si è fermato. Ricarica la pagina; se succede ancora, usa il gioco di prima.", true);
    }
    if (Date.now() - inizio > 20000) { $("attesa-dettagli").hidden = false; $("attesa-dettagli").textContent = dettagli(); }
  }, 1000);
  // il motore non aspetta l'esito di WebAssembly: senza questo un errore lì lascerebbe la schermata ferma
  addEventListener("unhandledrejection", e => {
    if (partito || guasto) return;
    console.error(e.reason);
    fallito("La masseria non si è aperta", "Il browser non è riuscito ad avviare il gioco. Ricarica la pagina; se succede ancora, usa il gioco di prima.", true);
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

  /* ---- rete lenta o risparmio dati: si parte in leggera e lo si dice al gioco (?rete=lenta).
     Una qualità scelta a mano, in pagina o nelle impostazioni, vince. ---- */
  const rete = navigator.connection;
  if (rete && (rete.saveData || /(^|-)[23]g$/.test(rete.effectiveType || ""))) {
    const q = new URLSearchParams(location.search);
    let scelta = "";
    try { scelta = JSON.parse(localStorage.getItem("ninetta-pref") || "{}").qualita || ""; } catch (_) { /* memoria negata */ }
    if (!q.has("qualita") && scelta !== "piena") q.set("qualita", "leggera");
    q.set("rete", "lenta");
    history.replaceState(null, "", location.pathname + "?" + q + location.hash);
  }

  /* ---- serve WebGL2 ---- */
  if (!document.createElement("canvas").getContext("webgl2")) {
    $("attesa").remove();
    fallito("Qui la masseria non si apre", "Questo browser non ha la grafica 3D che serve (WebGL2). Puoi aggiornarlo, oppure leggere le ricette senza 3D: sono le stesse.", false);
    return;
  }

  /* ---- il motore viaggia compresso: index.wasm.gz aperto qui nel browser ---- */
  function caricaScript(indirizzo) {
    return new Promise((si, no) => {
      const s = document.createElement("script");
      s.src = indirizzo; s.onload = si; s.onerror = () => no(new Error("non si scarica " + indirizzo));
      document.head.appendChild(s);
    });
  }
  const scarica = window.fetch.bind(window);
  async function motoreCompresso(opzioni) {
    const r = await scarica("index.wasm.gz?v=" + dati.vWasm, opzioni);
    if (!r.ok || !r.body) return r;
    let corpo;
    if (/gzip/i.test(r.headers.get("content-encoding") || "")) {
      corpo = r.body; // il server lo ha già segnato come compresso: il browser lo ha aperto da sé, aprirlo due volte fallisce
    } else if (window.DecompressionStream) {
      corpo = r.body.pipeThrough(new DecompressionStream("gzip"));
    } else {
      // browser senza DecompressionStream (iOS prima del 16.4): si scarica tutto e si apre con fflate
      await caricaScript("terzi/fflate.js?v=" + dati.vRipiego);
      corpo = new Blob([window.fflate.gunzipSync(new Uint8Array(await r.arrayBuffer()))]).stream();
    }
    return new Response(corpo, { status: 200, headers: { "content-type": "application/wasm" } });
  }
  window.fetch = function (risorsa, opzioni) {
    if (risorsa === "index.wasm") return motoreCompresso(opzioni);
    if (risorsa === "index.pck") return scarica("index.pck?v=" + dati.vPck, opzioni);
    return scarica(risorsa, opzioni);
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
  const barra = quota => window.NinettaPonte.attesa(quota);
  const lento = setTimeout(() => { if (!guasto && $("attesa")) $("attesa-lento").hidden = false; }, LENTO_MS);
  $("attesa-ricette").addEventListener("click", () => { window.NinettaPonte.attesa(1); tela.focus(); });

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
    onProgress(fatto, totale) {
      if (partito || totale <= 0) return;
      barra(QUOTA_MOTORE * fatto / totale);
      const testo = $("attesa-testo");
      if (testo) testo.textContent = fatto < totale ? "Porto la legna… " + Math.round(100 * fatto / totale) + "%" : "Accendo il focolare…";
      const b = document.querySelector(".barra");
      if (b) b.setAttribute("aria-valuenow", String(Math.round(100 * QUOTA_MOTORE * fatto / totale)));
    },
    onExit(codice) { if (codice !== 0) fallito("La masseria si è chiusa", "Il gioco si è fermato. Ricarica la pagina.", true); },
  });

  motore.startGame().then(() => {
    partito = true;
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
