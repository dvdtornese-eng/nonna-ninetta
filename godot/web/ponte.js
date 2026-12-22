/* Il ponte fra il gioco (Godot) e il browser: vedi nucleo/ponte.gd. File a parte perché la CSP vieta gli script nell'HTML. */
(function () {
  "use strict";
  const $ = id => document.getElementById(id);
  let blocco = null, vuoleSveglio = false, voce = null, vivo = 0, ultimaAncora = null;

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

  window.NinettaPonte = {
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
      else { const f = r.requestFullscreen || r.webkitRequestFullscreen; if (f) Promise.resolve(f.call(r)).catch(() => {}); }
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
    attesa(quota, testo) {
      const a = $("attesa"); if (!a) return;
      if (quota >= 1) { a.classList.add("via"); setTimeout(() => a.remove(), 700); return; }
      const b = $("attesa-barra"); if (b) b.style.transform = "scaleX(" + Math.max(0, Math.min(1, quota)) + ")";
      const t = $("attesa-testo"); if (t && testo) t.textContent = testo;
    }
  };
})();
