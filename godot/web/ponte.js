/* Il ponte fra il gioco (Godot) e il browser: vedi nucleo/ponte.gd. File a parte perché la CSP vieta gli script nell'HTML. */
(function () {
  "use strict";
  const $ = id => document.getElementById(id);
  let blocco = null, vuoleSveglio = false, voce = null;

  async function prendiBlocco() {
    if (!vuoleSveglio || document.hidden || !navigator.wakeLock) return;
    try { blocco = await navigator.wakeLock.request("screen"); } catch (e) { blocco = null; }
  }
  document.addEventListener("visibilitychange", prendiBlocco); // il telefono toglie il blocco quando si cambia scheda

  function voceItaliana() {
    const tutte = speechSynthesis.getVoices().filter(v => /^it/i.test(v.lang));
    return tutte.find(v => /Google|Natural|Premium|Enhanced/i.test(v.name)) || tutte[0] || null;
  }

  window.NinettaPonte = {
    annuncia(testo, subito) { const e = $(subito ? "annunci-subito" : "annunci"); if (e) e.textContent = testo; },
    sveglio(si) { vuoleSveglio = !!si; if (si) prendiBlocco(); else if (blocco) { blocco.release().catch(() => {}); blocco = null; } },
    vibra(ms) { if (navigator.vibrate) navigator.vibrate(ms); },
    async condividi(titolo, testo, url, dopo) {
      try {
        if (navigator.share) { await navigator.share({ title: titolo, text: testo, url }); dopo("condiviso"); return; }
        await navigator.clipboard.writeText(url); dopo("copiato");
      } catch (e) { dopo("annullato"); }
    },
    schermoIntero() {
      const d = document, r = d.documentElement;
      if (d.fullscreenElement || d.webkitFullscreenElement) (d.exitFullscreen || d.webkitExitFullscreen).call(d);
      else { const f = r.requestFullscreen || r.webkitRequestFullscreen; if (f) Promise.resolve(f.call(r)).catch(() => {}); }
    },
    apri(url) { if (/^https?:\/\//.test(url)) window.open(url, "_blank", "noopener"); },
    ancora() { return decodeURIComponent(location.hash.slice(1)); },
    impostaAncora(t) { if (decodeURIComponent(location.hash.slice(1)) !== t) history.pushState(null, "", t ? "#" + t : location.pathname + location.search); },
    quandoCambiaAncora(f) { const dillo = () => f(decodeURIComponent(location.hash.slice(1))); addEventListener("popstate", dillo); addEventListener("hashchange", dillo); },
    parla(testo, velocita, volume, stato) {
      if (!window.speechSynthesis) { stato("errore"); return; }
      speechSynthesis.cancel();
      voce = new SpeechSynthesisUtterance(testo);
      voce.lang = "it-IT"; voce.rate = velocita; voce.volume = volume;
      const v = voceItaliana(); if (v) voce.voice = v;
      voce.onstart = () => stato("inizio"); voce.onend = () => stato("fine"); voce.onerror = () => stato("errore");
      speechSynthesis.speak(voce);
    },
    zitta() { if (window.speechSynthesis) speechSynthesis.cancel(); },
    attesa(quota, testo) {
      const a = $("attesa"); if (!a) return;
      if (quota >= 1) { a.classList.add("via"); setTimeout(() => a.remove(), 700); return; }
      const b = $("attesa-barra"); if (b) b.style.transform = "scaleX(" + Math.max(0, Math.min(1, quota)) + ")";
      const t = $("attesa-testo"); if (t && testo) t.textContent = testo;
    }
  };
})();
