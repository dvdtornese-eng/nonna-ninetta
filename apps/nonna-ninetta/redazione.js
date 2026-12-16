/* =========================================================
   NONNA NINETTA — redazione del ricettario (solo amministratori, dossier 4.2 e 4.9)
   Flusso: bozza → revisione → pubblicata (→ archiviata). Per pubblicare servono almeno una fonte
   e la nota di verifica: lo controlla il server (lib/ricettario.php), qui si mostra e basta.
   Ogni salvataggio lascia una revisione con nota. Le immagini richiedono licenza e attribuzione.
   ========================================================= */
(function(){"use strict";
const $=s=>document.querySelector(s);
const esc=s=>String(s==null?"":s).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const API="ricettario.php";
const R={csrf:"",cat:null,filtro:""};
let avvT=0;function avviso(t){const a=$("#avviso");a.textContent=t;a.classList.add("su");clearTimeout(avvT);avvT=setTimeout(()=>a.classList.remove("su"),3500)}
async function post(azione,corpo){const r=await fetch(API+"?azione="+azione,{method:"POST",credentials:"same-origin",headers:{"Content-Type":"application/json","X-CSRF-Token":R.csrf},body:JSON.stringify(corpo||{})});
 const d=await r.json().catch(()=>({ok:false,errore:"Risposta non valida."}));if(!d.ok)throw Object.assign(new Error(d.errore||"Errore"),{stato:r.status});return d}
const righe=t=>String(t||"").split("\n").map(x=>x.trim()).filter(Boolean);
const lista=t=>String(t||"").split(",").map(x=>x.trim()).filter(Boolean);

async function avvia(){
 try{const s=await fetch("/api/sessione.php",{credentials:"same-origin"}).then(r=>r.json());R.csrf=s&&s.csrf||""}catch(e){}
 try{R.cat=await post("red.catalogo");}catch(e){$("#r").innerHTML=`<p class="errore">${e.stato===403?"Questa pagina è solo per la redazione (amministratori).":esc(e.message)}</p>`;return}
 elenco()}

/* ---------- elenco ---------- */
async function elenco(){let d;try{d=await post("red.elenco",{stato:R.filtro})}catch(e){return avviso(e.message)}
 $("#r").innerHTML=`<div class="azioni"><button class="btn" id="nuova" type="button">Nuova ricetta</button><button class="btn alt" id="nfonte" type="button">Nuova fonte</button><button class="btn alt" id="nter" type="button">Nuovo territorio</button>
  <select id="filtro" class="stretto" aria-label="Filtra per stato"><option value="">Tutti gli stati</option>${R.cat.stati.map(s=>`<option${s===R.filtro?" selected":""}>${s}</option>`).join("")}</select></div>
  <table class="rtab"><thead><tr><th>Ricetta</th><th>Stato</th><th>Classificazione</th><th></th></tr></thead><tbody>
  ${d.ricette.map(r=>`<tr><td><b>${esc(r.titolo)}</b><br><span class="muto">${esc(r.slug)}</span></td><td><span class="stato ${esc(r.stato)}">${esc(r.stato)}</span></td><td>${esc(r.classificazione)}</td><td><button class="btn alt sm" data-slug="${esc(r.slug)}" type="button">Apri</button></td></tr>`).join("")}</tbody></table>
  <p class="muto">${d.ricette.length} ricette. Le pubblicate le vede chiunque apre il gioco.</p>`;
 $("#nuova").onclick=()=>editor(null);$("#nfonte").onclick=fonte;$("#nter").onclick=territorio;
 $("#filtro").onchange=e=>{R.filtro=e.target.value;elenco()};
 document.querySelectorAll("[data-slug]").forEach(b=>b.onclick=async()=>{try{const d=await post("red.ricetta",{slug:b.dataset.slug});editor(d.ricetta)}catch(e){avviso(e.message)}})}

/* ---------- editor della ricetta ---------- */
function editor(r){r=r||{titolo:"",classificazione:"tradizionale",porzioni:4,unita_porzioni:"persone",difficolta:1,stagioni:[],festivita:[],passi:[],ingredienti:[],fonti:[],territori:[],utensili:[],tecniche:[],colori:[]};
 const C=R.cat,sel=(n,ops,v)=>`<select name="${n}">${ops.map(o=>{const[val,t]=Array.isArray(o)?o:[o,o];return`<option value="${esc(val)}"${String(v)===String(val)?" selected":""}>${esc(t)}</option>`}).join("")}</select>`;
 const passo=(p,i)=>`<div class="rpasso" data-i="${i}"><label class="largo">Passo ${i+1}<textarea data-p="testo">${esc(p.testo)}</textarea></label><label class="largo">Nota della nonna<input data-p="nota" value="${esc(p.nota)}"></label>
  <label>Luogo${sel("luogo",C.luoghi,p.luogo).replace('name="luogo"','data-p="luogo"')}</label><label>Gesto${sel("azione",C.azioni,p.azione).replace('name="azione"','data-p="azione"')}</label><label>Timer (s)<input data-p="timer" type="number" min="0" value="${esc(p.timer||"")}"></label><button class="btn alt sm" type="button" data-via="${i}">Togli</button></div>`;
 $("#r").innerHTML=`<div class="azioni"><button class="btn alt sm" id="indietro" type="button">← Elenco</button>${r.id?`<span class="stato ${esc(r.stato)}">${esc(r.stato)}</span>`:""}</div>
 <form id="f" class="rblocco"><h2>Scheda</h2><div class="rcampi">
  <label>Nome<input name="titolo" required value="${esc(r.titolo)}"></label><label>Nome in dialetto<input name="titolo_dialetto" value="${esc(r.titolo_dialetto)}"></label>
  <label>Indirizzo (slug)<input name="slug" value="${esc(r.slug)}" placeholder="si crea dal nome"></label>
  <label>Categoria${sel("categoria",[["","—"],...C.categorie.map(c=>[c.slug,c.nome])],r.categoria||"")}</label>
  <label>Classificazione${sel("classificazione",C.classi,r.classificazione)}</label>
  <label>Difficoltà${sel("difficolta",[[1,"Facile"],[2,"Media"],[3,"Impegnativa"]],r.difficolta)}</label>
  <label>Porzioni<input name="porzioni" type="number" min="1" value="${esc(r.porzioni)}"></label><label>Unità${sel("unita_porzioni",["persone","pezzi"],r.unita_porzioni)}</label>
  <label>Preparazione (min)<input name="tempo_preparazione" type="number" min="0" value="${esc(r.tempo_preparazione??"")}"></label><label>Cottura (min)<input name="tempo_cottura" type="number" min="0" value="${esc(r.tempo_cottura??"")}"></label>
  <label>Attesa (min)<input name="tempo_attesa" type="number" min="0" value="${esc(r.tempo_attesa??"")}"></label>
  <label>Stagioni (separate da virgola)<input name="stagioni" value="${esc((r.stagioni||[]).join(", "))}" placeholder="${C.stagioni.join(", ")}"></label>
  <label class="largo">Descrizione<textarea name="descrizione">${esc(r.descrizione)}</textarea></label>
  <label class="largo">Storia (solo ciò che dicono le fonti)<textarea name="storia">${esc(r.storia)}</textarea></label>
  <label class="largo">Origine<textarea name="origine">${esc(r.origine)}</textarea></label>
  <label class="largo">Consigli<textarea name="consigli">${esc(r.consigli)}</textarea></label>
  <label>Utensili (virgola)<input name="utensili" value="${esc((r.utensili||[]).join(", "))}"></label><label>Tecniche (virgola)<input name="tecniche" value="${esc((r.tecniche||[]).join(", "))}"></label>
  <label>Frase d'inizio della nonna<input name="frase_inizio" value="${esc(r.frase_inizio)}"></label><label>Frase di fine<input name="frase_fine" value="${esc(r.frase_fine)}"></label>
  <label>Colori del piatto (#rrggbb, virgola)<input name="colori" value="${esc((r.colori||[]).join(", "))}"></label>
  <label class="largo">Feste, una per riga: chiave | nome | MM-GG<textarea name="festivita">${esc((r.festivita||[]).map(f=>[f.chiave,f.nome,f.data].join(" | ")).join("\n"))}</textarea></label>
  <label class="largo">Ingredienti, uno per riga: quantità | unità | nome | nota | facoltativo (sì)<textarea name="ingredienti" rows="8">${esc((r.ingredienti||[]).map(i=>[i.quantita??"",i.unita,i.nome,i.nota,i.facoltativo?"sì":""].join(" | ")).join("\n"))}</textarea></label>
 </div>
 <h2>Passi</h2><div id="passi">${(r.passi||[]).map(passo).join("")}</div><button class="btn alt sm" type="button" id="piuPasso">Aggiungi un passo</button>
 <h2>Fonti (obbligatorie per pubblicare)</h2>
 <label>Una per riga: chiave della fonte | cosa sostiene<textarea name="fonti" rows="5">${esc((r.fonti||[]).map(f=>f.chiave+" | "+(f.supporta||"")).join("\n"))}</textarea></label>
 <p class="muto">Fonti disponibili: ${C.fonti.map(f=>`<code>${esc(f.chiave)}</code>`).join(", ")||"nessuna, creane una"}.</p>
 <h2>Territori</h2>
 <label>Uno per riga: slug | legame (origine, origine attribuita, diffusione) | nota<textarea name="territori">${esc((r.territori||[]).map(t=>[t.slug,t.legame,t.nota].join(" | ")).join("\n"))}</textarea></label>
 <p class="muto">Territori: ${C.territori.map(t=>`<code>${esc(t.slug)}</code>`).join(", ")}.</p>
 <h2>Verifica editoriale</h2>
 <label>Nota di verifica (obbligatoria per pubblicare)<textarea name="verifica">${esc(r.verifica)}</textarea></label>
 <label>Nota di questa modifica (va nelle revisioni)<input name="nota" placeholder="Cosa hai cambiato e perché"></label>
 <div class="azioni"><button class="btn" type="submit">Salva</button>
  ${r.id?C.stati.filter(s=>s!==r.stato).map(s=>`<button class="btn alt" type="button" data-stato="${s}">Porta a «${s}»</button>`).join(""):""}</div>
 </form>
 ${r.id?`<div class="rblocco"><h2>Immagine (JPG, PNG o WebP, max 8 MB)</h2><form id="fm" class="rcampi"><label class="largo">File<input type="file" name="file" accept="image/jpeg,image/png,image/webp" required></label>
  <label>Licenza (obbligatoria)<input name="licenza" required placeholder="Es. CC BY 4.0, foto propria"></label><label>Attribuzione (obbligatoria)<input name="attribuzione" required></label>
  <label>Testo alternativo<input name="alt"></label><label>Didascalia<input name="didascalia"></label><label><span><input type="checkbox" name="principale" value="1"> Immagine principale</span></label>
  <label class="largo"><span><input type="checkbox" name="illustrazione" value="1"> Illustrazione fatta con l'IA (nel campo Licenza scrivi il servizio usato). Nel gioco si legge «Illustrazione»; una foto vera la sostituisce sempre</span></label>
  <div class="azioni largo"><button class="btn" type="submit">Carica</button></div></form>
  ${(r.media||[]).map(m=>`<p><img class="rmini" src="${API}?azione=media&id=${+m.id}&m=1" alt=""> ${esc(m.licenza)} · ${esc(m.attribuzione)} <button class="btn alt sm" type="button" data-media="${+m.id}">Elimina</button></p>`).join("")}</div>
 <div class="rblocco"><h2>Revisioni</h2><div id="rev" class="muto">Carico…</div></div>`:""}`;
 const f=$("#f");
 $("#indietro").onclick=elenco;
 $("#piuPasso").onclick=()=>{const n=$("#passi").children.length;$("#passi").insertAdjacentHTML("beforeend",passo({luogo:"tavola",azione:"wait"},n));collegaVia()};
 function collegaVia(){document.querySelectorAll("[data-via]").forEach(b=>b.onclick=()=>b.closest(".rpasso").remove())}collegaVia();
 const raccogli=()=>{const v=n=>f.elements[n]?f.elements[n].value:"";
  return{id:r.id||null,titolo:v("titolo"),titolo_dialetto:v("titolo_dialetto"),slug:v("slug"),categoria:v("categoria"),classificazione:v("classificazione"),difficolta:+v("difficolta"),
   porzioni:+v("porzioni"),unita_porzioni:v("unita_porzioni"),tempo_preparazione:v("tempo_preparazione"),tempo_cottura:v("tempo_cottura"),tempo_attesa:v("tempo_attesa"),
   stagioni:lista(v("stagioni")),descrizione:v("descrizione"),storia:v("storia"),origine:v("origine"),consigli:v("consigli"),utensili:lista(v("utensili")),tecniche:lista(v("tecniche")),
   frase_inizio:v("frase_inizio"),frase_fine:v("frase_fine"),colori:lista(v("colori")),verifica:v("verifica"),
   festivita:righe(v("festivita")).map(l=>{const[chiave,nome,data]=l.split("|").map(x=>(x||"").trim());return{chiave,nome:nome||chiave,data}}),
   ingredienti:righe(v("ingredienti")).map(l=>{const[q,unita,nome,nota,fac]=l.split("|").map(x=>(x||"").trim());return{quantita:q===""?null:+q.replace(",","."),unita,nome,nota,facoltativo:/^s[iì]$/i.test(fac||"")}}),
   fonti:righe(v("fonti")).map(l=>{const i=l.indexOf("|");return{chiave:(i<0?l:l.slice(0,i)).trim(),supporta:i<0?"":l.slice(i+1).trim()}}),
   territori:righe(v("territori")).map(l=>{const[slug,legame,nota]=l.split("|").map(x=>(x||"").trim());return{slug,legame,nota}}),
   passi:[...document.querySelectorAll(".rpasso")].map(d=>{const g=k=>d.querySelector(`[data-p=${k}]`).value;return{testo:g("testo"),nota:g("nota"),luogo:g("luogo"),azione:g("azione"),timer:g("timer")||null}})}};
 f.onsubmit=async e=>{e.preventDefault();try{const d=await post("red.salva_ricetta",{ricetta:raccogli(),nota:f.elements.nota.value});avviso("Salvata.");const n=await post("red.ricetta",{slug:d.slug});editor(n.ricetta)}catch(err){avviso(err.message)}};
 document.querySelectorAll("[data-stato]").forEach(b=>b.onclick=async()=>{const nota=prompt("Nota per la revisione (facoltativa):","")??"";try{await post("red.stato",{id:r.id,stato:b.dataset.stato,nota});avviso("Stato cambiato.");const n=await post("red.ricetta",{slug:r.slug});editor(n.ricetta)}catch(err){avviso(err.message)}});
 const fm=$("#fm");if(fm)fm.onsubmit=async e=>{e.preventDefault();const fd=new FormData(fm);fd.append("entita","ricetta");fd.append("entita_id",r.id);
  try{const x=await fetch(API+"?azione=red.carica_media",{method:"POST",credentials:"same-origin",headers:{"X-CSRF-Token":R.csrf},body:fd});const d=await x.json();if(!d.ok)throw new Error(d.errore);avviso("Immagine caricata.");const n=await post("red.ricetta",{slug:r.slug});editor(n.ricetta)}catch(err){avviso(err.message)}};
 document.querySelectorAll("[data-media]").forEach(b=>b.onclick=async()=>{if(!confirm("Eliminare questa immagine?"))return;try{await post("red.elimina_media",{id:+b.dataset.media});const n=await post("red.ricetta",{slug:r.slug});editor(n.ricetta)}catch(err){avviso(err.message)}});
 if(r.id)post("red.revisioni",{entita:"ricetta",id:r.id}).then(d=>{$("#rev").innerHTML=d.revisioni.length?`<table class="rtab">${d.revisioni.map(x=>`<tr><td>${esc(x.creato)}</td><td>${esc(x.autore||"—")}</td><td>${esc(x.nota)}</td></tr>`).join("")}</table>`:"Nessuna revisione."}).catch(()=>{})}

/* ---------- fonti e territori ---------- */
function fonte(){$("#r").innerHTML=`<div class="azioni"><button class="btn alt sm" id="indietro" type="button">← Elenco</button></div>
 <form id="ff" class="rblocco"><h2>Nuova fonte (o aggiorna una chiave esistente)</h2><div class="rcampi">
 <label>Chiave breve<input name="chiave" required placeholder="es. libro-cucina-salentina"></label><label>Tipo<select name="tipo">${["libro","sito","articolo","ente","altro"].map(t=>`<option>${t}</option>`).join("")}</select></label>
 <label class="largo">Titolo<input name="titolo" required></label><label>Autore<input name="autore"></label><label>Ente o testata<input name="ente"></label>
 <label>Editore<input name="editore"></label><label>Pubblicata il<input name="pubblicata" placeholder="AAAA-MM-GG o anno"></label>
 <label class="largo">Indirizzo web (https://…)<input name="url" type="url"></label><label>Riferimento (pagina, ISBN)<input name="riferimento"></label><label>Consultata il<input name="consultata" type="date"></label>
 <label class="largo">Note<textarea name="note"></textarea></label></div><div class="azioni"><button class="btn" type="submit">Salva la fonte</button></div></form>`;
 $("#indietro").onclick=elenco;$("#ff").onsubmit=async e=>{e.preventDefault();const o=Object.fromEntries(new FormData(e.target));try{await post("red.salva_fonte",o);R.cat=await post("red.catalogo");avviso("Fonte salvata.");elenco()}catch(err){avviso(err.message)}}}
function territorio(){$("#r").innerHTML=`<div class="azioni"><button class="btn alt sm" id="indietro" type="button">← Elenco</button></div>
 <form id="ft" class="rblocco"><h2>Nuovo territorio</h2><div class="rcampi">
 <label>Slug<input name="slug" placeholder="si crea dal nome"></label><label>Provincia<input name="provincia"></label><label>Comune<input name="comune"></label><label>Località<input name="localita"></label>
 <label>Latitudine (approssimata)<input name="lat" inputmode="decimal"></label><label>Longitudine (approssimata)<input name="lon" inputmode="decimal"></label>
 <label class="largo">Descrizione<textarea name="descrizione"></textarea></label></div><div class="azioni"><button class="btn" type="submit">Salva il territorio</button></div></form>`;
 $("#indietro").onclick=elenco;$("#ft").onsubmit=async e=>{e.preventDefault();const o=Object.fromEntries(new FormData(e.target));try{await post("red.salva_territorio",o);R.cat=await post("red.catalogo");avviso("Territorio salvato.");elenco()}catch(err){avviso(err.message)}}}
avvia();
})();
