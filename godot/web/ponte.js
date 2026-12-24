/* Il ponte fra il gioco (Godot) e il browser: vedi nucleo/ponte.gd. File a parte perché la CSP vieta gli script nell'HTML. */
(function () {
  "use strict";
  const $ = id => document.getElementById(id);
  let blocco = null, vuoleSveglio = false, voce = null, vivo = 0, ultimaAncora = null, piena = 0;

  async function prendiBlocco() {
    if (!vuoleSveglio || document.hidden || !navigator.wakeLock || (blocco && !blocco.released)) return;
    try {
      blocco = await navigator.wakeLock.request("screen");
      if (!vuoleSveglio) lascia(); // nel frattempo si è usciti dalla cucina
    } catch (e) { blocco = null; }
  }
  function lascia() { if (blocco) { blocco.release().catch(() => {}); blocco = null; } }
  document.addEventListener("visibilitychange", prendiBlocco); // il telefono toglie il blocco quando si cambia scheda

  function voceItaliana() {
    const tutte = speechSynthesis.getVoices().filter(v => /^it/i.test(v.lang));
    return tutte.find(v => /Google|Natural|Premium|Enhanced/i.test(v.name)) || tutte[0] || null;
  }

  function ancoraOra() { try { return decodeURIComponent(location.hash.slice(1)); } catch (e) { return location.hash.slice(1); } }

  /* Il timer di cucina a scheda nascosta: il gioco è fermo, ma la pagina può ancora far lampeggiare il titolo e, se il
     permesso c'è già, mandare una notifica (il permesso non si chiede). Il suono lo fa il gioco appena si torna. */
  let sveglino = 0, lampeggio = 0, titoloVero = "", avviso = null;
  function smettiDiChiamare() {
    if (lampeggio) { clearInterval(lampeggio); lampeggio = 0; document.title = titoloVero; }
    if (avviso) { avviso.close(); avviso = null; }
  }
  function suonaSveglia(testo) {
    sveglino = 0;
    if (!document.hidden) return; // in vista ci pensa il gioco
    smettiDiChiamare();
    titoloVero = document.title;
    let acceso = false;
    const lampo = () => { acceso = !acceso; document.title = acceso ? "⏰ " + testo : titoloVero; };
    lampo();
    lampeggio = setInterval(lampo, 1000);
    // su Android il costruttore non è permesso senza service worker: resta il titolo
    try { if (window.Notification && Notification.permission === "granted") avviso = new Notification("Nonna Ninetta", { body: testo, tag: "nn-timer" }); } catch (e) { avviso = null; }
  }
  document.addEventListener("visibilitychange", () => { if (!document.hidden) smettiDiChiamare(); });

  /* «Una tua canzone»: un file audio scelto dal dispositivo, che resta in memoria e non parte per nessun posto */
  let campo = null, canzone = "", dopoScelta = null;
  function scegliCanzone(dopo) {
    dopoScelta = dopo;
    if (!campo) {
      campo = document.createElement("input");
      campo.type = "file"; campo.accept = "audio/*"; campo.hidden = true;
      campo.addEventListener("change", () => {
        const f = campo.files && campo.files[0];
        if (!f) return;
        if (canzone) URL.revokeObjectURL(canzone);
        canzone = URL.createObjectURL(f);
        campo.value = ""; // lo stesso file si può scegliere di nuovo
        dopoScelta(canzone + "\n" + f.name);
      });
      document.body.appendChild(campo);
    }
    campo.click();
  }

  /* Il link pubblico si apre spesso da un messaggio: un tocco porta a schermo intero (dove il browser lo permette) */
  function veloIntero() {
    const v = $("velo-intero"), r = document.documentElement;
    const chiedi = r.requestFullscreen || r.webkitRequestFullscreen;
    if (!v || !chiedi || location.pathname.indexOf("/p/") !== 0) return;
    v.hidden = false;
    v.focus();
    const via = () => { v.remove(); $("canvas").focus(); };
    v.addEventListener("click", () => { Promise.resolve(chiedi.call(r)).catch(() => {}); via(); });
    v.addEventListener("keydown", e => { if (e.key === "Escape") via(); });
  }

  /* ---- quanto regge il dispositivo: una risposta sola per chi scarica (scarichi.js) e per il gioco (nucleo/preferenze.gd) ----
     Safari su iPhone e iPad dichiara sempre quattro core, anche al più potente: finiva in leggera chiunque, con la masseria
     disegnata a un nono dei punti dello schermo. Da iOS 17 (A12 in su) si parte in piena; se il telefono fatica la
     definizione scende da sola (nucleo/qualita_auto.gd), e se non regge proprio la volta dopo si torna in leggera. */
  const ricorda = (chiave, valore) => {
    try {
      if (valore === undefined) return localStorage.getItem(chiave);
      if (valore === null) localStorage.removeItem(chiave); else localStorage.setItem(chiave, valore);
    } catch (_) { /* memoria negata */ }
    return null;
  };
  const u = navigator.userAgent;
  const mela = /iPhone|iPad|iPod/.test(u) || (/Macintosh/.test(u) && navigator.maxTouchPoints > 1);
  const ios = mela ? Number((/ OS (\d+)_/.exec(u) || /Version\/(\d+)/.exec(u) || [])[1]) || 0 : 0;
  const GIORNO = 864e5, VICINE = 6e5;
  /* Finita la memoria, iOS chiude la pagina senza dire niente: resta il segno «viva». Due volte in dieci minuti, mentre la
     si guardava, e per un giorno si apre in leggera (una sola può essere stata un'altra cosa). */
  if (mela) {
    const viva = Number(ricorda("ninetta-viva")) || 0;
    if (viva) {
      if (viva - (Number(ricorda("ninetta-caduta")) || 0) < VICINE) ricorda("ninetta-fragile", String(Date.now()));
      ricorda("ninetta-caduta", String(viva));
    }
    const segna = () => ricorda("ninetta-viva", document.hidden ? null : String(Date.now()));
    segna();
    document.addEventListener("visibilitychange", segna);
    addEventListener("pageshow", segna);
    for (const via of ["pagehide", "beforeunload"]) addEventListener(via, () => ricorda("ninetta-viva", null));
  }
  const fragile = Date.now() - (Number(ricorda("ninetta-fragile")) || 0) < GIORNO;
  function debole() {
    const n = navigator;
    if (fragile || (n.connection && n.connection.saveData)) return true;
    return ios >= 17 ? false : n.hardwareConcurrency <= 4 || n.deviceMemory <= 4;
  }

  /* ---- dentro il sito (il Portale apre il gioco in un riquadro) ----
     Sul telefono, fra le barre del sito e quelle del browser, alla masseria restava un quarto dello schermo. Il Portale sa
     togliere le sue a chi glielo chiede (messaggio «immersa») e mette una ✕ in alto a destra per riaverle. Si chiede una
     volta, all'apertura: chi tocca la ✕ se le tiene. */
  const portale = (() => { try { return parent !== window && parent.location.origin === location.origin ? parent : null; } catch (_) { return null; } })();
  const immersa = () => { try { return !!portale && portale.document.documentElement.classList.contains("app-immersa"); } catch (_) { return false; } };
  const immergi = si => { if (portale) portale.postMessage({ tornil: "immersa", app: "nonna-ninetta", si }, location.origin); };
  if (Math.min(screen.width, screen.height) < 700 && matchMedia("(pointer: coarse)").matches) immergi(true);

  window.NinettaPonte = {
    debole,
    immersa,
    // su iPhone lo schermo intero del browser non c'è: vale quello del Portale, se si è lì
    puoIntero: () => !!(document.fullscreenEnabled || document.webkitFullscreenEnabled || portale),
    // la grafica è caduta: per un giorno si riapre in leggera
    fragile() { ricorda("ninetta-fragile", String(Date.now())); },
    // come sta disegnando il gioco, per il diario
    stato(t) { globalThis.ninettaStato = t; dispatchEvent(new CustomEvent("ninetta-stato", { detail: t })); },
    scegliCanzone,
    sveglia(ms, testo) { this.togliSveglia(); sveglino = setTimeout(() => suonaSveglia(testo), Math.max(0, ms)); },
    togliSveglia() { clearTimeout(sveglino); sveglino = 0; smettiDiChiamare(); },
    annuncia(testo, subito) {
      const e = $(subito ? "annunci-subito" : "annunci");
      if (!e) return;
      // la stessa frase due volte di fila il lettore non la ripete: prima si svuota
      e.textContent = "";
      setTimeout(() => { e.textContent = testo; }, 30);
    },
    sveglio(si) { vuoleSveglio = !!si; if (si) prendiBlocco(); else lascia(); },
    vibra(ms) { if (navigator.vibrate) navigator.vibrate(ms); },
    async condividi(titolo, testo, url, dopo) {
      if (navigator.share) {
        try { await navigator.share({ title: titolo, text: testo, url }); dopo("condiviso"); return; }
        catch (e) { if (e && e.name === "AbortError") { dopo("annullato"); return; } } // altro errore: si copia
      }
      try { await navigator.clipboard.writeText(url); dopo("copiato"); } catch (e) { dopo("annullato"); }
    },
    schermoIntero() {
      const d = document, r = d.documentElement;
      if (d.fullscreenElement || d.webkitFullscreenElement) (d.exitFullscreen || d.webkitExitFullscreen).call(d);
      else { const f = r.requestFullscreen || r.webkitRequestFullscreen; if (f && (d.fullscreenEnabled || d.webkitFullscreenEnabled)) Promise.resolve(f.call(r)).catch(() => {}); else immergi(!immersa()); }
    },
    apri(url) { if (/^https?:\/\//.test(url)) window.open(url, "_blank", "noopener"); },
    ancora() { return ancoraOra(); },
    impostaAncora(t) {
      ultimaAncora = t;
      if (ancoraOra() !== t) history.pushState(null, "", t ? "#" + t : location.pathname + location.search);
    },
    quandoCambiaAncora(f) {
      // il tasto Indietro manda sia popstate sia hashchange: si avvisa il gioco una volta sola
      ultimaAncora = ancoraOra();
      const dillo = () => { const ora = ancoraOra(); if (ora !== ultimaAncora) { ultimaAncora = ora; f(ora); } };
      addEventListener("popstate", dillo);
      addEventListener("hashchange", dillo);
    },
    parla(testo, velocita, volume, stato) {
      if (!window.speechSynthesis) { stato("errore"); return; }
      this.zitta();
      const u = new SpeechSynthesisUtterance(testo);
      u.lang = "it-IT"; u.rate = velocita; u.volume = volume;
      const v = voceItaliana(); if (v) u.voice = v;
      // la frase interrotta manda ancora i suoi eventi: valgono solo quelli dell'ultima
      const dillo = e => { if (u !== voce) return; if (e !== "inizio") clearInterval(vivo); stato(e); };
      u.onstart = () => dillo("inizio"); u.onend = () => dillo("fine"); u.onerror = () => dillo("errore");
      voce = u;
      speechSynthesis.speak(u);
      // Chrome sul computer si ammutolisce dopo una quindicina di secondi: si tiene sveglio (su Android pausa = stop)
      clearInterval(vivo);
      if (!/Android/i.test(navigator.userAgent)) vivo = setInterval(() => {
        if (speechSynthesis.speaking) { speechSynthesis.pause(); speechSynthesis.resume(); } else clearInterval(vivo);
      }, 10000);
    },
    zitta() { voce = null; clearInterval(vivo); if (window.speechSynthesis) speechSynthesis.cancel(); },
    /* Tacca e barra del telefono, in punti: "alto,destra,basso,sinistra" (il disegno di Godot non le conosce) */
    margini() {
      let m = $("ninetta-margini");
      if (!m) { m = document.createElement("div"); m.id = "ninetta-margini"; m.className = "solo-voce margini"; document.body.appendChild(m); }
      const c = getComputedStyle(m);
      return [c.paddingTop, c.paddingRight, c.paddingBottom, c.paddingLeft].map(v => parseFloat(v) || 0).join(",");
    },
    ricarica() { location.reload(); },
    /* Perché un pacco non è arrivato: senza rete, accesso scaduto (arriva la pagina d'ingresso), gioco aggiornato
       nel frattempo, link pubblico tolto, o il server che inciampa (e allora si riprova) */
    async perche(dopo) {
      if (navigator.onLine === false) { dopo("rete"); return; }
      try {
        const r = await fetch(location.pathname, { cache: "no-store" });
        if (r.status === 404 && location.pathname.indexOf("/p/") === 0) { dopo("link"); return; }
        if (r.status === 401 || r.status === 403) { dopo("scaduto"); return; }
        if (!r.ok) { dopo("server"); return; }
        const m = (await r.text()).match(/data-v-pck="([^"]*)"/);
        if (!m) { dopo("scaduto"); return; }
        dopo(m[1] !== document.querySelector('meta[name="ninetta"]').dataset.vPck ? "nuova" : "server");
      } catch (e) { dopo("rete"); }
    },
    /* Una striscia in basso, che non ferma il gioco: ciò che c'è già continua a funzionare */
    avviso(tipo) {
      const che = {
        scaduto: ["L'accesso è scaduto. Entra di nuovo per avere il resto della masseria.", "Entra"],
        nuova: ["La masseria è stata aggiornata mentre giocavi: ricarica per avere tutto in ordine.", "Ricarica"],
        qualita: ["La nuova qualità si vede per intero dopo aver ricaricato.", "Ricarica"],
        pacco: ["Una parte della masseria non è arrivata. Le ricette funzionano lo stesso; per avere il resto, ricarica.", "Ricarica"],
        link: ["Questo link pubblico non è più attivo.", ""],
        rete: ["Manca la connessione: riprendo da solo appena torna.", ""]
      }[tipo];
      let a = $("striscia");
      if (!che) { if (a) a.remove(); return; }
      if (!a) { a = document.createElement("div"); a.id = "striscia"; a.setAttribute("role", "alert"); document.body.appendChild(a); }
      a.textContent = "";
      const t = document.createElement("p"); t.textContent = che[0]; a.appendChild(t);
      const tasto = (nome, fai) => { const b = document.createElement("button"); b.type = "button"; b.textContent = nome; b.addEventListener("click", fai); a.appendChild(b); };
      // ricaricando, il cancello del sito porta all'ingresso e poi riporta qui
      if (che[1]) tasto(che[1], () => location.reload());
      tasto("Chiudi", () => a.remove());
    },
    // quanti pezzi di grafica il browser sta ancora preparando: lo scrive il motore ridotto (strumenti/motore/)
    daPreparare() { return globalThis.ninettaDaPreparare || 0; },
    // la masseria è arrivata (o non arriverà): avvio.js smette di tenere vivo il caricamento in secondo piano
    aperto() { if ($("filo")) $("filo").remove(); window.dispatchEvent(new CustomEvent("ninetta-aperto")); },
    // una sola percentuale, quella della barra, che non torna mai indietro: la muovono sia gli scarichi sia il gioco
    attesa(quota, testo) {
      const a = $("attesa");
      if (quota >= 1) {
        if (a) { a.classList.add("via"); setTimeout(() => a.remove(), 700); veloIntero(); }
        return;
      }
      const q = piena = Math.max(piena, Math.min(1, quota)), cento = Math.floor(100 * q);
      if (a) {
        $("attesa-barra").style.transform = "scaleX(" + q + ")";
        $("attesa-barra").parentElement.setAttribute("aria-valuenow", String(cento));
        if (testo && $("attesa-testo").textContent !== testo) $("attesa-testo").textContent = testo;
        $("attesa-quota").textContent = cento + "%";
      }
      if ($("filo")) {
        $("filo-barra").style.transform = "scaleX(" + q + ")";
        if (testo) $("filo-testo").textContent = testo + " " + cento + "%";
      }
    },
    // «Intanto leggo le ricette»: via la schermata, resta il filo che dice a che punto è la masseria
    leggoIntanto() { if ($("filo")) $("filo").hidden = false; this.attesa(1); }
  };
})();
