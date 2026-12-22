/* Il ricettario da leggere, senza 3D e senza Godot. Dati da ricettario.php come il gioco (dati/ricettario.gd):
   sta nella cartella godot/, il ricettario un livello sopra, anche dal link pubblico /p/<token>/. */
(function () {
  "use strict";
  const $ = id => document.getElementById(id);
  const BASE = /\/godot[^/]*\/[^/]*$/.test(location.pathname) ? "../" : "./";
  const PUBBLICO = location.pathname.indexOf("/p/") === 0;
  const API = BASE + "ricettario.php";
  const CLASSI = { tradizionale: "Tradizionale", variante: "Variante", moderna: "Moderna" };
  const DIFF = { 1: "Facile", 2: "Media", 3: "Impegnativa" };
  const DOVE = { focolare: "al focolare", forno: "al forno", orto: "nell'orto", pozzo: "al pozzo", belvedere: "al belvedere", sala: "in sala", cantina: "in cantina", uliveto: "nell'uliveto" };
  const STAGIONI = { primavera: "primavera", estate: "estate", autunno: "autunno", inverno: "inverno" };
  let ricette = [], categorie = [], account = false, csrf = "";
  const porzioni = {};

  /* ---- piccoli attrezzi: il testo entra sempre come testo, mai come HTML ---- */
  function el(tag, attributi, ...figli) {
    const e = document.createElement(tag);
    for (const [k, v] of Object.entries(attributi || {})) if (v != null && v !== false) e.setAttribute(k, v === true ? "" : v);
    for (const f of figli.flat()) if (f != null && f !== false && f !== "") e.append(f);
    return e;
  }
  /* i «[DA VERIFICARE]» si vedono anche qui */
  const segnato = t => String(t || "").split(/(\[DA VERIFICARE[^\]]*\])/i).map(p => /^\[DA VERIFICARE/i.test(p) ? el("mark", null, p) : p);
  const piano = t => String(t || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
  const web = u => /^https?:\/\//i.test(String(u || "")) ? u : "";
  const tempo = m => !m ? "" : m < 60 ? m + " min" : Math.floor(m / 60) + " h" + (m % 60 ? " " + (m % 60) : "");
  const durata = s => s < 60 ? s + " s" : (s < 3600 ? Math.floor(s / 60) + " min" : tempo(Math.floor(s / 60))) + (s % 60 ? " " + (s % 60) + " s" : "");
  const minuti = r => (+r.tempo_preparazione || 0) + (+r.tempo_cottura || 0);
  const riassunto = r => [tempo(minuti(r)), DIFF[r.difficolta || 1], CLASSI[r.classificazione]].filter(Boolean).join(" · ");
  /* stesse regole di dati/formati.gd */
  function quantita(q, u, f) {
    if (q == null) return "q.b.";
    let v = q * f;
    if (u === "kg" || u === "l") return String(v >= 0.01 ? +v.toFixed(2) : 0.01).replace(".", ",") + " " + u;
    if (u === "g" || u === "ml") v = v >= 50 ? Math.round(v / 5) * 5 : Math.round(v);
    else v = v > 0 ? Math.max(0.5, Math.round(v * 2) / 2) : 0;
    const s = v % 1 === 0.5 ? (v === 0.5 ? "½" : Math.floor(v) + "½") : String(Math.trunc(v));
    return s + (u ? " " + u : "");
  }

  /* ---- foto, o il piatto disegnato ---- */
  const illustrazione = m => /^illustrazione/i.test(m.licenza || "");
  function fotoDi(r) {
    const f = (r.media || []).filter(m => m.tipo === "foto"), vere = f.filter(m => !illustrazione(m));
    const scelta = m => +m.id === +r.immagine_id;
    return vere.find(scelta) || vere[0] || f.find(scelta) || f[0] || null;
  }
  function disegno(r) {
    const NS = "http://www.w3.org/2000/svg";
    const colori = (r.colori || []).filter(c => /^#[0-9a-f]{3,8}$/i.test(c));
    const c = [colori[0] || "#d9a05b", colori[1] || "#c8402f", colori[2] || "#4f7a3a"];
    const svg = document.createElementNS(NS, "svg");
    const forma = (nome, a) => { const e = document.createElementNS(NS, nome); for (const k in a) e.setAttribute(k, a[k]); svg.append(e); return e; };
    svg.setAttribute("viewBox", "0 0 120 60"); svg.setAttribute("aria-hidden", "true");
    forma("rect", { width: 120, height: 60, fill: "#2f6f96" });
    forma("ellipse", { cx: 60, cy: 31, rx: 50, ry: 24, fill: "#f4efe4" });
    forma("ellipse", { cx: 60, cy: 31, rx: 38, ry: 17, fill: c[0] });
    for (let i = 0; i < 12; i++) {
      const g = i * 2.4, k = 6 + (i % 4) * 5;
      forma("circle", { cx: (60 + Math.cos(g) * k * 1.4).toFixed(1), cy: (30 + Math.sin(g) * k * 0.7).toFixed(1), r: 2.5 + (i % 3), fill: c[1 + i % 2] });
    }
    forma("text", { x: 116, y: 56, "text-anchor": "end", "font-size": 6, fill: "#fff" }).textContent = "Disegno";
    return svg;
  }
  function immagine(r, mini) {
    const m = fotoDi(r);
    if (!m) return disegno(r);
    const i = el("img", { src: API + "?azione=media&id=" + (+m.id) + (mini ? "&m=1" : ""), alt: mini ? "" : m.alt || m.titolo || r.titolo, loading: mini ? "lazy" : null });
    i.addEventListener("error", () => i.replaceWith(disegno(r)));
    return i;
  }

  /* ---- avvisi sulle uova crude: la stessa regola di ui/viste/ricetta_parti.gd ---- */
  const avvisoUova = r => {
    const f = String(r.verifica || "").split(". ").find(x => /(uov|tuorl|album)/i.test(x) && /crud/i.test(x));
    return f ? f.replace(/\.$/, "") + "." : "";
  };
  const riquadroUova = (t, titolo) => el("div", { class: "riquadro avviso", role: "note" }, el("strong", null, titolo || "Attenzione: uova crude"), el("p", null, t));
  /* mandorle amare, pesce crudo, conserve: l'avviso sta in testa ai consigli, qui va in cima alla ricetta */
  function avvisoSicurezza(r) {
    const frasi = String(r.consigli || "").split(". ").filter(Boolean);
    let fino = 0;
    frasi.forEach((f, i) => { if (/(cianuro|parassiti|rest(a|ano) crud|non rifare questo metodo|istituto superiore)/i.test(f)) fino = i + 1; });
    return fino ? frasi.slice(0, fino).join(". ").replace(/\.$/, "") + "." : "";
  }
  function passoUova(r, avviso) {
    if (!avviso) return -1;
    const parole = piano(avviso).split(/[^a-z]+/).filter(p => p.length > 4 && p.indexOf("crud") !== 0 && !/^[dn]ell[aeo]$/.test(p));
    let meglio = -1, punti = 0;
    (r.passi || []).forEach((p, i) => {
      const t = String(p.testo).replace(/\b(uov[ao]|tuorl[oi]|ross[oi]) sod[aeio]/gi, "");
      const n = (/\b(uova|uovo|tuorl|album|rossi)/i.test(t) ? 1 : 0) + parole.filter(x => piano(t).includes(x)).length;
      if (n > punti) { punti = n; meglio = i; }
    });
    return meglio;
  }

  /* ---- elenco ---- */
  const paglia = r => r._p || (r._p = piano([r.titolo, r.titolo_dialetto, r.descrizione, ...(r.ingredienti || []).map(i => i.nome)].join(" ")));
  function filtra() {
    const parole = piano($("q").value).split(/\s+/).filter(Boolean), cat = $("categoria").value;
    const trovate = ricette.filter(r => (!cat || r.categoria === cat) && parole.every(p => paglia(r).includes(p)));
    for (const r of ricette) r._li.hidden = !trovate.includes(r);
    $("quante").textContent = trovate.length === 1 ? "1 ricetta" : trovate.length ? trovate.length + " ricette" : "Nessuna ricetta: prova con un'altra parola.";
  }
  function preparaElenco() {
    $("categoria").replaceChildren(el("option", { value: "" }, "Tutte"),
      ...categorie.filter(c => ricette.some(r => r.categoria === c.slug)).map(c => el("option", { value: c.slug }, c.nome)));
    $("lista").replaceChildren(...ricette.map(r => r._li = el("li", null, el("a", { href: "#" + encodeURIComponent(r.slug) },
      immagine(r, true), el("span", { class: "nome" }, r.titolo), el("span", { class: "muto" }, riassunto(r))))));
    filtra();
  }
  $("q").addEventListener("input", filtra);
  $("categoria").addEventListener("change", filtra);
  $("cerca").addEventListener("submit", e => e.preventDefault());

  /* ---- scheda ---- */
  const fonte = f => el("li", null,
    web(f.url) ? el("a", { href: f.url, rel: "noopener noreferrer", target: "_blank" }, f.titolo) : f.titolo,
    [f.autore, f.ente].filter(Boolean).length ? " · " + [f.autore, f.ente].filter(Boolean).join(", ") : "",
    f.consultata ? " · consultata il " + String(f.consultata).slice(0, 10).split("-").reverse().join("/") : "",
    f.supporta ? el("div", { class: "muto" }, "Sostiene: " + f.supporta) : null);
  const blocco = (titolo, testo) => testo ? [el("h3", null, titolo), el("p", null, segnato(testo))] : null;
  function credito(m) {
    const testo = [m.didascalia, m.attribuzione, "Licenza: " + (m.licenza || "non indicata")].filter(Boolean).join(" · ");
    return el("figcaption", null, (illustrazione(m) ? "Illustrazione · " : "") + testo);
  }

  function scheda(r) {
    const base = +r.porzioni || 4;
    let n = porzioni[r.slug] || base;
    const conta = el("strong", { "aria-live": "polite" });
    const dosi = [];
    const scrivi = () => {
      porzioni[r.slug] = n;
      conta.textContent = n + " " + (r.unita_porzioni || "persone");
      dosi.forEach(([b, i]) => { b.textContent = quantita(i.quantita, i.unita || "", n / (+r.porzioni || 1)); });
    };
    const tasto = (segno, nome, di) => {
      const b = el("button", { type: "button", "aria-label": nome }, segno);
      b.addEventListener("click", () => { n = Math.max(1, Math.min(40, n + di)); scrivi(); });
      return b;
    };
    const uova = avvisoUova(r), dove = passoUova(r, uova), foto = fotoDi(r);
    const serve = [...(r.utensili || []), ...(r.tecniche || [])];
    const terre = (r.territori || []).map(t => (t.comune || t.localita || t.provincia || t.slug) + (t.legame ? " (" + String(t.legame).replace("_", " ") + ")" : ""));
    const stampa = el("button", { type: "button" }, "Stampa");
    stampa.addEventListener("click", () => print());
    const esito = el("span", { role: "status" });
    let preparata = null;
    if (account) {
      preparata = el("button", { type: "button", class: "pieno" }, "Segna come preparata");
      preparata.addEventListener("click", async () => {
        preparata.disabled = true;
        try {
          const risposta = await fetch(API + "?azione=preparata", { method: "POST", credentials: "same-origin",
            headers: { "Content-Type": "application/json", "X-CSRF-Token": csrf }, body: JSON.stringify({ slug: r.slug, porzioni: n }) });
          // con l'accesso scaduto il sito risponde con la pagina d'ingresso, non con i dati
          const d = await risposta.json().catch(() => ({ errore: "L'accesso è scaduto: rientra nel sito e riprova." }));
          if (risposta.ok && d.ok) { esito.textContent = "Segnata nel tuo quaderno."; return; }
          esito.textContent = d.errore || "Non sono riuscita a salvare: riprova.";
        } catch (e) {
          esito.textContent = "Senza rete non posso salvare: riprova più tardi.";
        }
        preparata.disabled = false;
      });
    }
    const storia = [r.consigli ? el("div", { class: "riquadro" }, el("strong", null, "Consiglio della nonna"), el("p", { class: "mano" }, segnato(r.consigli))) : null,
      blocco("Storia", r.storia), blocco("Origine", r.origine), blocco("Territorio", terre.join(", ")),
      blocco("Feste", (r.festivita || []).map(x => x.nome).join(", ")),
      (r.varianti || []).length ? [el("h3", null, "Varianti"), r.varianti.map(v => el("details", { class: "riquadro" },
        el("summary", null, (v.nome || v.titolo || "") + (v.comune ? " · " + v.comune : "")),
        el("p", null, segnato(v.descrizione)), v.differenze ? el("p", { class: "muto" }, segnato(v.differenze)) : null,
        el("ol", null, (v.fonti || []).map(fonte))))] : null].flat(3).filter(Boolean);

    $("scheda").replaceChildren(...[
      el("h1", { id: "titolo-ricetta", tabindex: "-1" }, r.titolo),
      r.titolo_dialetto && piano(r.titolo_dialetto) !== piano(r.titolo) ? el("p", { class: "mano" }, r.titolo_dialetto) : null,
      el("p", { class: "muto" }, [riassunto(r), r.tempo_attesa ? "più " + tempo(+r.tempo_attesa) + " di attesa" : "",
        (r.stagioni || []).map(s => STAGIONI[s] || s).join(", "), ...(r.temperature || [])].filter(Boolean).join(" · ")),
      el("figure", null, immagine(r, false), foto ? credito(foto) : el("figcaption", null, "Disegno: di questa ricetta non c'è una foto.")),
      uova ? riquadroUova(uova) : null,
      avvisoSicurezza(r) ? riquadroUova(avvisoSicurezza(r), "Attenzione") : null,
      el("p", null, segnato(r.descrizione)),
      el("div", { class: "azioni" }, preparata, stampa, esito),
      el("h2", null, "Ingredienti"),
      el("div", { class: "porzioni", role: "group", "aria-label": "Porzioni" }, tasto("−", "Meno porzioni", -1), conta, tasto("+", "Più porzioni", 1)),
      el("ul", { class: "ingredienti" }, (r.ingredienti || []).map(i => {
        const q = el("b"); dosi.push([q, i]);
        return el("li", null, el("span", null, i.nome + (i.facoltativo ? " (facoltativo)" : ""), i.nota ? el("small", null, segnato(i.nota)) : null), q);
      })),
      serve.length ? el("p", null, el("strong", null, "Serve anche: "), serve.join(", ")) : null,
      el("h2", null, "Procedimento"),
      (r.passi || []).length ? el("ol", { class: "passi" }, r.passi.map((p, i) => el("li", null,
        el("p", null, segnato(p.testo)), i === dove ? riquadroUova(uova) : null, p.nota ? el("p", { class: "mano" }, segnato(p.nota)) : null,
        el("p", { class: "muto" }, [p.timer ? "Timer: " + durata(+p.timer) : "", DOVE[p.luogo] || ""].filter(Boolean).join(" · ")))))
        : el("p", { class: "muto" }, "Il procedimento non è ancora scritto."),
      storia.length ? el("h2", null, "Storia") : null, ...storia,
      el("h2", null, "Fonti"),
      el("ol", null, (r.fonti || []).length ? r.fonti.map(fonte) : el("li", null, "Nessuna fonte: questa ricetta non dovrebbe essere pubblicata.")),
      r.verifica ? el("div", { class: "riquadro avviso" }, el("strong", null, "Stato di verifica"), el("p", null, segnato(r.verifica))) : null
    ].filter(Boolean));
    scrivi();
  }

  /* ---- indirizzo: leggi.html#slug (vale anche il vecchio #ricetta/slug del gioco) ---- */
  function mostra(sposta) {
    if (!ricette.length) return; // ancora in arrivo, o non arrivate: resta l'avviso con «Riprova»
    let slug = location.hash.slice(1);
    if (slug === "contenuto") { if (sposta) return; slug = ""; } // «Vai al contenuto» non cambia pagina, ma ricaricando ci si ritrova qui
    try { slug = decodeURIComponent(slug); } catch (e) { /* si tiene com'è */ }
    slug = slug.replace(/^ricetta\//, "");
    const r = ricette.find(x => x.slug === slug);
    $("elenco").hidden = !!r; $("scheda").hidden = !r;
    $("stato").textContent = slug && !r ? "Questa ricetta nel ricettario non c'è: ecco le altre." : "";
    if (r) scheda(r);
    document.title = (r ? r.titolo + " · " : "") + "Le ricette di Nonna Ninetta";
    if (sposta) { scrollTo(0, 0); $(r ? "titolo-ricetta" : "titolo-elenco").focus({ preventScroll: true }); }
  }
  addEventListener("hashchange", () => mostra(true));
  $("tutte").addEventListener("click", e => { e.preventDefault(); history.pushState(null, "", location.pathname + location.search); mostra(true); });
  addEventListener("popstate", () => mostra(true));

  async function carica() {
    let dati = null, avviso = "";
    try {
      const r = await fetch(API + "?azione=tutte", { credentials: "same-origin" });
      const d = await r.json();
      if (!r.ok || !d.ok) throw new Error();
      dati = d;
      try { localStorage.setItem("ninetta-cache", JSON.stringify({ quando: Date.now(), d })); } catch (e) { /* memoria piena o negata */ }
    } catch (e) {
      try { dati = JSON.parse(localStorage.getItem("ninetta-cache")).d; avviso = "Senza rete: ricettario salvato su questo dispositivo."; } catch (_) { dati = null; }
    }
    if (!dati) {
      const riprova = el("button", { type: "button" }, "Riprova");
      riprova.addEventListener("click", () => location.reload());
      $("stato").replaceChildren("Non riesco a raggiungere il ricettario. Controlla la connessione. ", riprova);
      return;
    }
    ricette = (dati.ricette || []).slice().sort((a, b) => a.titolo.localeCompare(b.titolo, "it"));
    categorie = dati.categorie || [];
    if (dati.account && !PUBBLICO && !avviso) {
      try { csrf = (await (await fetch("/api/sessione.php", { credentials: "same-origin" })).json()).csrf || ""; } catch (e) { csrf = ""; }
      account = !!csrf;
    }
    preparaElenco();
    mostra(false);
    if (!ricette.length) $("stato").textContent = "Il ricettario è ancora vuoto.";
    if (avviso) $("stato").textContent = avviso;
  }
  $("casa").hidden = PUBBLICO;
  carica();
})();
