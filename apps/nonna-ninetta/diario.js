/* Il diario dell'apertura: la pagina annota sul sito dove è arrivata (diario.php), per capire perché il gioco non si
   apre su un computer o un telefono che da qui non si vede. Solo dati tecnici: browser, scheda grafica, secondi, passo
   e messaggi di errore. Niente nome, niente indirizzo IP, niente di ciò che si scrive nel gioco.
   Vale per tutte e due le versioni (questa e godot/, dove pubblica.sh ne copia una). Non ferma mai niente: se non
   riesce a scrivere, tace. */
(function () {
  "use strict";
  if (location.pathname.indexOf("/p/") === 0) return; // dal link pubblico non si annota niente: il servizio vuole l'accesso
  const godot = location.pathname.indexOf("/godot/") >= 0;
  const dove = new URL(godot ? "../diario.php" : "diario.php", location.href);
  const giro = Math.random().toString(36).slice(2, 7); // per tenere insieme le righe della stessa apertura
  const MASSIMO = 45;
  let inviate = 0, aperto = false, bloccoMax = 0;

  const pulito = t => String(t == null ? "" : t).replace(/\/p\/[^/\s]+/g, "/p/…").replace(/\?[^\s:)]*/g, "").replace(/\s+/g, " ").slice(0, 300);

  function browser() {
    const u = navigator.userAgent;
    const n = /Edg(?:iOS|A)?\/(\d+)/.exec(u) || /OPR\/(\d+)/.exec(u) || /Firefox|FxiOS/.test(u) && /(?:Firefox|FxiOS)\/(\d+)/.exec(u) || /(?:Chrome|CriOS)\/(\d+)/.exec(u) || /Version\/(\d+)/.exec(u);
    const nome = /Edg/.test(u) ? "Edge" : /OPR/.test(u) ? "Opera" : /Firefox|FxiOS/.test(u) ? "Firefox" : /Chrome|CriOS/.test(u) ? "Chrome" : /Safari/.test(u) ? "Safari" : "altro";
    const sistema = /iPhone/.test(u) ? "iPhone" : /iPad/.test(u) || (/Macintosh/.test(u) && navigator.maxTouchPoints > 1) ? "iPad" : /Android/.test(u) ? "Android" : /Mac OS X/.test(u) ? "Mac" : /Windows/.test(u) ? "Windows" : /Linux/.test(u) ? "Linux" : "altro";
    return nome + " " + (n ? n[1] : "?") + " " + sistema + (window.top !== window ? " nel sito" : "");
  }

  function grafica() {
    try {
      const g = document.createElement("canvas").getContext("webgl2");
      if (!g) return "senza WebGL2";
      const i = g.getExtension("WEBGL_debug_renderer_info");
      const nome = g.getParameter(i ? i.UNMASKED_RENDERER_WEBGL : g.RENDERER);
      const perso = g.getExtension("WEBGL_lose_context");
      if (perso) perso.loseContext(); // non resta acceso un secondo disegno accanto a quello del gioco
      return String(nome);
    } catch (_) { return "?"; }
  }

  const chi = browser(), scheda = pulito(grafica());

  function annota(evento, dettaglio) {
    if (inviate >= MASSIMO) return;
    inviate++;
    try {
      fetch(dove, {
        method: "POST", credentials: "same-origin", keepalive: true,
        headers: { "content-type": "application/json" },
        body: JSON.stringify({ giro, pagina: godot ? "godot" : "prima", evento, secondi: Math.round(performance.now() / 100) / 10, dettaglio: pulito(dettaglio), browser: chi, grafica: scheda }),
      }).catch(() => {});
    } catch (_) { /* browser vecchio */ }
  }

  /* a che punto è la schermata d'attesa, nelle due versioni */
  const velo = () => document.getElementById(godot ? "attesa" : "load");
  const aperta = () => { const v = velo(); return !v || v.classList.contains(godot ? "via" : "gone"); };
  const passo = () => { const v = velo(), t = godot ? document.getElementById("attesa-testo") : v; return t ? t.textContent : ""; };

  annota("inizio", "");

  let errori = 0;
  const errore = testo => { if (errori++ < 4) annota("errore", testo); };
  addEventListener("error", e => {
    const t = e.target;
    errore(t && t !== window ? "non caricato: " + (t.src || t.href || t.tagName) : e.message + " @ " + String(e.filename).split("/").pop() + ":" + e.lineno);
  }, true);
  addEventListener("unhandledrejection", e => errore("promessa: " + (e.reason && e.reason.message || e.reason)));
  const scrivi = console.error.bind(console);
  console.error = function (...x) { errore("console: " + x.map(y => y && y.message || y).join(" ")); scrivi(...x); };
  document.addEventListener("webglcontextlost", () => annota("grafica persa", passo()), true);

  /* il blocco più lungo: quanto la pagina è rimasta senza disegnare un fotogramma. Una scheda nascosta non disegna:
     quel tempo non è un blocco, e si annota a parte, sennò non si capisce se il gioco era fermo o non lo si guardava */
  /* quanto è piena la barra (versione Godot): dice se uno scaricamento avanza o è fermo */
  const barra = () => {
    const b = document.getElementById("attesa-barra"), m = b && /scaleX\(([\d.]+)\)/.exec(b.style.transform);
    return m ? " · barra " + (100 * m[1]).toFixed(1) + "%" : "";
  };
  const punto = () => passo() + barra() + (globalThis.ninettaDaPreparare ? " · grafica da preparare " + globalThis.ninettaDaPreparare : "");
  let prima = performance.now(), fotogrammi = 0, nascosta = document.hidden;
  document.addEventListener("visibilitychange", () => {
    nascosta = nascosta || document.hidden;
    if (!aperto) annota(document.hidden ? "scheda nascosta" : "scheda di nuovo in vista", punto());
  });
  (function conta() {
    const ora = performance.now(), fermo = ora - prima;
    if (!document.hidden && !nascosta) {
      bloccoMax = Math.max(bloccoMax, fermo);
      // ogni blocco lungo si annota subito, col passo in cui è successo
      if (!aperto && fermo > 3000) annota("fermo", (fermo / 1000).toFixed(1) + " s · " + punto());
    }
    nascosta = document.hidden;
    prima = ora; fotogrammi++;
    requestAnimationFrame(conta);
  })();

  /* ogni passo nuovo della schermata d'attesa: se si ferma, l'ultima riga dice dove */
  let ultimoPasso = "", cambi = 0;
  setInterval(() => {
    if (aperto || document.hidden) return;
    const p = passo().replace(/ *\d+%/, "");
    if (p && p !== ultimoPasso && cambi < 10) { ultimoPasso = p; cambi++; annota("passo", punto()); }
  }, 1000);

  const stato = () => globalThis.ninettaStato ? " · " + globalThis.ninettaStato : "";
  let cambiato = 0, toccato = 0;
  addEventListener("pointerdown", () => { toccato = Date.now(); }, true);
  addEventListener("ninetta-stato", e => { if (aperto && cambiato++ < 5) annota("definizione", e.detail); });
  let guasto = false;
  const orologio = setInterval(() => {
    const g = document.getElementById("guasto");
    if (g && !g.hidden && !guasto) {
      guasto = true;
      annota("avviso", [document.getElementById("guasto-titolo"), document.getElementById("guasto-dettagli")].map(x => x ? x.textContent : "").join(" | "));
    }
    if (aperto || !aperta()) return;
    aperto = true;
    clearInterval(orologio);
    annota("aperto", "blocco più lungo " + (bloccoMax / 1000).toFixed(1) + " s");
    const f0 = fotogrammi;
    setTimeout(() => annota("dopo 20 s", Math.round((fotogrammi - f0) / 20) + " fotogrammi al secondo, blocco più lungo " + (bloccoMax / 1000).toFixed(1) + " s" + stato()), 20000);
    // con tutto arrivato (case, animali, immagini intere): è la velocità con cui si gioca davvero
    setTimeout(() => { const f1 = fotogrammi; setTimeout(() => { if (!document.hidden) annota("dopo 90 s", Math.round((fotogrammi - f1) / 20) + " fotogrammi al secondo" + (Date.now() - toccato > 6e4 ? " · nessun tocco: a riposo va a 30" : "") + stato()); }, 20000); }, 70000);
  }, 500);
  let visti = 0, quando = performance.now();
  for (const s of [15, 30, 60, 90, 150, 240]) setTimeout(() => {
    if (aperto) return;
    const ora = performance.now(), fps = Math.round((fotogrammi - visti) / ((ora - quando) / 1000));
    visti = fotogrammi; quando = ora;
    annota("ancora in attesa", punto() + " · " + fps + " fotogrammi/s" + (document.hidden ? " · scheda nascosta" : "") + " · blocco più lungo " + (bloccoMax / 1000).toFixed(1) + " s");
  }, s * 1000);

  addEventListener("ninetta-scaricati", e => annota("scaricato", "ciò che serve alla masseria · " + e.detail));
  /* i file grossi man mano che arrivano: quanto pesano e in quanto tempo, cioè quanto va la rete di chi gioca */
  let scaricati = 0;
  try {
    new PerformanceObserver(elenco => {
      if (window.NinettaScarichi) return; // la versione Godot scarica tutto insieme e manda un conto solo, qui sotto
      for (const r of elenco.getEntries()) {
        const file = r.name.split("?")[0].split("/").pop();
        if (!/\.(pck|wasm\.gz)$/.test(file) || scaricati >= 10) continue;
        scaricati++;
        annota("scaricato", file + " · " + (r.decodedBodySize / 1e6).toFixed(1) + " MB in " + (r.duration / 1000).toFixed(1) + " s" + (r.transferSize ? "" : " (dalla memoria del browser)"));
      }
    }).observe({ type: "resource", buffered: true });
  } catch (_) { /* browser vecchio */ }
  addEventListener("pagehide", () => { if (!aperto) annota("lasciato prima di aprirsi", passo()); });
})();
