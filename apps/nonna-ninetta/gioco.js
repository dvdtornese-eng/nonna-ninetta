/* =========================================================
   NONNA NINETTA — il gioco (interfaccia, ricettario, cucina, quaderno)
   Versione 2: le ricette arrivano dal ricettario curato (ricettario.php, database del sito).
   Il gioco non inventa ricette né fonti: mostra solo quello che la redazione ha pubblicato.
   Pezzi: mondo.js (3D), nonna.js (personaggio), audio.js (quattro canali), dialoghi.js (frasi).
   Niente punteggi, livelli o classifiche (dossier 10.6): il quaderno raccoglie, non misura.
   ========================================================= */
(function(){"use strict";
const $=s=>document.querySelector(s);
const sicuro=u=>/^https?:\/\//i.test(String(u||""))?u:"";
const esc=s=>String(s==null?"":s).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const PUBLIC=/^\/p\//.test(location.pathname);
const API="ricettario.php";
const reduceMQ=matchMedia("(prefers-reduced-motion: reduce)");

/* =========================================================
   PREFERENZE DI QUESTO DISPOSITIVO
   ========================================================= */
const PREF_K="ninetta-pref";
let PREF={qualita:"auto",movimento:"auto"};
try{Object.assign(PREF,JSON.parse(localStorage.getItem(PREF_K)||"{}"))}catch(e){}
const salvaPref=()=>{try{localStorage.setItem(PREF_K,JSON.stringify(PREF))}catch(e){}};
function qualitaAuto(){
 const n=navigator,poco=(n.hardwareConcurrency&&n.hardwareConcurrency<=4)||(n.deviceMemory&&n.deviceMemory<=4)||(n.connection&&n.connection.saveData)||reduceMQ.matches;
 return poco?"leggera":"piena"}
// ?qualita=leggera|piena nell'indirizzo vale solo per questa visita (per le prove), non si salva.
const QUALITA_URL=new URLSearchParams(location.search).get("qualita");
const QUALITA=(QUALITA_URL==="leggera"||QUALITA_URL==="piena")?QUALITA_URL:(PREF.qualita==="auto"?qualitaAuto():PREF.qualita);
const CALMO=PREF.movimento==="ridotto"||(PREF.movimento==="auto"&&reduceMQ.matches);

/* =========================================================
   CALENDARIO: stagione, feste, tempo della masseria
   Per provare un altro giorno: ?giorno=2026-12-07 nell'indirizzo.
   ========================================================= */
const OGGI=(()=>{const g=new URLSearchParams(location.search).get("giorno");const d=g&&/^\d{4}-\d{2}-\d{2}$/.test(g)?new Date(g+"T10:00:00"):new Date();return isNaN(d)?new Date():d})();
const mmdd=d=>String(d.getMonth()+1).padStart(2,"0")+"-"+String(d.getDate()).padStart(2,"0");
function stagioneDi(d){const m=d.getMonth()+1;return m<=2||m===12?"inverno":m<=5?"primavera":m<=8?"estate":"autunno"}
/** feste del giorno, prese dalle ricette pubblicate (chiave, nome, data MM-GG) */
function festaDi(d,ricette){const k=mmdd(d),uscita={};
 for(const r of ricette)for(const f of r.festivita||[]){
  const vale=f.data===k||(f.chiave==="immacolata"&&k==="12-08")||(f.chiave==="natale"&&(k>="12-24"||k<="01-06"));
  if(vale){(uscita[f.chiave]=uscita[f.chiave]||{chiave:f.chiave,nome:f.nome,ricette:[]}).ricette.push({slug:r.slug,titolo:r.titolo})}}
 const l=Object.values(uscita);return l[0]||null}
/** nel mondo le lucine di Natale stanno dall'8 dicembre al 6 gennaio (scelta provvisoria D-11) */
function festaMondo(d,festa){if(festa)return festa.chiave;const k=mmdd(d);return k>="12-08"||k<="01-06"?"natale":null}
/** tempo della masseria: inventato ma stabile per tutto il giorno, con probabilità diverse per stagione */
function tempoDi(d){const st=stagioneDi(d);let s=d.getFullYear()*372+d.getMonth()*31+d.getDate();s=(s*16807)%2147483647;const x=(s%1000)/1000;
 const p={inverno:[.25,.35],autunno:[.2,.35],primavera:[.12,.3],estate:[.03,.15]}[st];return x<p[0]?"pioggia":x<p[0]+p[1]?"nuvoloso":"sereno"}
const NOMI_STAGIONE={primavera:"Primavera",estate:"Estate",autunno:"Autunno",inverno:"Inverno"};
const NOMI_TEMPO={sereno:"sereno",nuvoloso:"nuvoloso",pioggia:"pioggia"};
const NOMI_CLASSE={tradizionale:"Tradizionale",variante:"Variante",moderna:"Moderna"};
const NOMI_LUOGO={tavola:"la tavola",focolare:"il focolare",forno:"il forno",orto:"l'orto",pozzo:"il pozzo",belvedere:"il belvedere",sala:"la sala",cantina:"la cantina",uliveto:"l'uliveto"};

/* =========================================================
   STATO DEL GIOCO
   ========================================================= */
const S={vista:"casa",dati:null,ricette:[],categorie:[],account:false,redazione:false,csrf:"",
 slug:null,serv:null,got:{},passo:0,timer:null,rete:"ok",cache:0,caricando:false,chat:[],filtri:{q:"",categoria:"",classificazione:"",stagione:"",festivita:"",tempo:"",difficolta:""},filtriAperti:false,
 mio:{preferite:[],salvate:[],viste:[],preparate:[],cronologia:[],scoperte:[]},festa:null,stagione:stagioneDi(OGGI),tempo:tempoDi(OGGI)};
const rec=()=>S.ricette.find(r=>r.slug===S.slug);
let W=null;

/* ---------- memoria locale (chi gioca dal link pubblico, o senza rete) ---------- */
const LOC_K="ninetta-locale";
function locale(){try{return Object.assign({preferite:[],salvate:[],preparate:[],cronologia:[],scoperte:[]},JSON.parse(localStorage.getItem(LOC_K)||"{}"))}catch(e){return{preferite:[],salvate:[],preparate:[],cronologia:[],scoperte:[]}}}
function salvaLocale(m){try{localStorage.setItem(LOC_K,JSON.stringify({preferite:m.preferite,salvate:m.salvate,preparate:m.preparate,cronologia:m.cronologia.slice(0,100),scoperte:m.scoperte}))}catch(e){}}

/* =========================================================
   RETE
   ========================================================= */
async function leggi(azione,parametri){const u=new URL(API,location.href);u.searchParams.set("azione",azione);for(const[k,v]of Object.entries(parametri||{}))if(v!==""&&v!=null)u.searchParams.set(k,v);
 const r=await fetch(u,{credentials:"same-origin"});const d=await r.json().catch(()=>({ok:false}));if(!r.ok||!d.ok)throw Object.assign(new Error(d.errore||"Errore"),{stato:r.status});return d}
async function scrivi(azione,corpo){
 if(!S.account||!S.csrf)return null;
 const r=await fetch(API+"?azione="+encodeURIComponent(azione),{method:"POST",credentials:"same-origin",headers:{"Content-Type":"application/json","X-CSRF-Token":S.csrf},body:JSON.stringify(corpo||{})});
 const d=await r.json().catch(()=>({ok:false}));if(!r.ok||!d.ok)throw new Error(d.errore||"Non sono riuscita a salvare.");return d}
async function sessione(){if(PUBLIC)return;try{const s=await fetch("/api/sessione.php",{credentials:"same-origin"}).then(r=>r.json());S.csrf=s&&s.csrf||""}catch(e){}}

/** Carica il ricettario. S.rete dice com'è andata: «ok» (dal server), «cache» (rete assente, uso la copia salvata su questo
    dispositivo, S.cache è il giorno in cui è stata salvata) o «errore» (né rete né copia: lista vuota che NON è «nessun risultato»). */
async function caricaRicettario(){
 let dati=null;S.rete="ok";S.cache=0;
 try{dati=await leggi("tutte");try{localStorage.setItem("ninetta-cache",JSON.stringify({quando:Date.now(),d:dati}))}catch(e){}}
 catch(e){S.rete="errore";try{const c=JSON.parse(localStorage.getItem("ninetta-cache")||"null");if(c&&c.d){dati=c.d;S.rete="cache";S.cache=c.quando||0;avviso("Senza rete: uso il ricettario salvato su questo dispositivo.")}}catch(_){}}
 // se un nuovo tentativo fallisce non butto via quello che avevo già
 if(!dati&&S.dati&&(S.dati.ricette||[]).length)dati=S.dati,S.rete="cache";
 S.dati=dati||{ricette:[],categorie:[],account:false,redazione:false};
 S.ricette=(S.dati.ricette||[]).slice().sort((a,b)=>a.titolo.localeCompare(b.titolo,"it"));S.categorie=S.dati.categorie||[];
 S.account=!!S.dati.account&&!PUBLIC;S.redazione=!!S.dati.redazione&&!PUBLIC;if(S.dati.stagione_oggi&&!new URLSearchParams(location.search).get("giorno"))S.stagione=S.dati.stagione_oggi;
 S.festa=festaDi(OGGI,S.ricette)}
/** «Riprova»: richiama il caricamento e ridisegna la vista in cui si è (o apre la ricetta dell'indirizzo, se era quella la richiesta) */
async function riprova(){if(S.caricando)return;S.caricando=true;
 document.querySelectorAll("[data-riprova]").forEach(b=>{b.disabled=true;b.textContent="Provo…"});
 try{await caricaRicettario()}finally{S.caricando=false}
 if(W)W.imposta({stagione:S.stagione,tempo:S.tempo,festa:festaMondo(OGGI,S.festa)});
 $("#meteo").textContent=NOMI_STAGIONE[S.stagione]+" · "+NOMI_TEMPO[S.tempo];
 if(S.rete==="ok")avviso("Ricettario aggiornato.");else if(S.rete==="errore")avviso("Ancora niente: riprova tra poco.");
 if(S.vista==="casa"&&/^#ricetta\//.test(location.hash))daIndirizzo();
 else if(S.vista==="casa"||S.vista==="archivio")({casa:vCasa,archivio:vArchivio}[S.vista])();
 await caricaMio()} // le mie preferite arrivano dopo, senza far aspettare la lista
/** Il riquadro che si mette in cima a Casa e all'archivio quando il ricettario non è quello fresco del server. */
function boxRete(){
 if(S.rete==="errore")return`<div class="rete" role="alert"><p class="x"><b>Non riesco a raggiungere il ricettario.</b> Controlla la connessione: le ricette non sono sparite, non riesco solo a leggerle.</p><button class="btn" type="button" data-riprova>Riprova</button></div>`;
 if(S.rete==="cache"){const g=S.cache?new Date(S.cache).toLocaleDateString("it-IT",{day:"numeric",month:"long"}):"";
  return`<p class="muto rete-cache">Senza rete: ricettario salvato su questo dispositivo${g?" il "+esc(g):""}. <button class="link" type="button" data-riprova>Aggiorna</button></p>`}
 return""}
const collegaRete=el=>el.querySelectorAll("[data-riprova]").forEach(b=>b.onclick=riprova);
async function caricaMio(){
 if(S.account){try{const d=await leggi("mio");S.mio=Object.assign(S.mio,d.mio||d);await migraVecchio()}catch(e){S.mio=Object.assign(S.mio,locale())}}
 else S.mio=Object.assign(S.mio,locale())}
/** le ricette già fatte nella versione 1 (localStorage "ninetta") passano nel quaderno dell'account, una volta sola */
async function migraVecchio(){let v;try{v=JSON.parse(localStorage.getItem("ninetta")||"null")}catch(e){v=null}
 if(!v||!v.done||v.migrata)return;const fatte=Object.keys(v.done);if(!fatte.length)return;
 try{await scrivi("importa_locale",{fatte});v.migrata=true;localStorage.setItem("ninetta",JSON.stringify(v));const d=await leggi("mio");S.mio=Object.assign(S.mio,d.mio||d)}catch(e){}}
/** preferita, salvata, vista, preparata: sul server se c'è l'account, altrimenti su questo dispositivo */
async function segna(slug,stato,attivo){
 const chiave={preferita:"preferite",salvata:"salvate",vista:"viste",preparata:"preparate"}[stato];const l=S.mio[chiave]||(S.mio[chiave]=[]);const i=l.indexOf(slug);
 if(attivo&&i<0)l.unshift(slug);if(!attivo&&i>=0)l.splice(i,1);
 if(S.account){try{await scrivi("stato",{slug,stato,attivo:!!attivo})}catch(e){avviso(e.message)}}else if(stato!=="vista")salvaLocale(S.mio)}
async function scopri(tipo,chiave){if((S.mio.scoperte||[]).some(s=>s.tipo===tipo&&s.chiave===chiave))return;S.mio.scoperte.push({tipo,chiave});
 if(S.account){try{await scrivi("scoperta",{tipo,chiave})}catch(e){}}else salvaLocale(S.mio)}

/* =========================================================
   PICCOLE UTILITÀ DELL'INTERFACCIA
   ========================================================= */
let avvT=0;function avviso(t){const a=$("#avviso");a.textContent=t;a.classList.add("su");clearTimeout(avvT);avvT=setTimeout(()=>a.classList.remove("su"),2800)}
function fmtQ(q,u,f){if(q==null)return"q.b.";let v=q*f;if(u==="g"||u==="ml")v=v>=50?Math.round(v/5)*5:Math.round(v);else v=Math.round(v*2)/2;
 const s=v%1===.5?(v===.5?"½":Math.floor(v)+"½"):String(v);return s+(u?" "+u:"")}
const minuti=r=>(r.tempo_preparazione||0)+(r.tempo_cottura||0);
function fmtT(m){if(!m)return"";if(m<60)return m+" min";const h=Math.floor(m/60),r=m%60;return h+" h"+(r?" "+r:"")}
function piatto(r){const c=(r.colori&&r.colori.length?r.colori:["#d9a05b","#c8402f","#4f7a3a"]);let d="";
 for(let i=0;i<12;i++){const g=i*2.4,k=6+(i%4)*5;d+=`<circle cx="${(60+Math.cos(g)*k*1.4).toFixed(1)}" cy="${(30+Math.sin(g)*k*.7).toFixed(1)}" r="${(2.5+(i%3)).toFixed(1)}" fill="${esc(c[1+i%2]||c[0])}"/>`}
 return`<svg viewBox="0 0 120 60" aria-hidden="true"><rect width="120" height="60" fill="#2f6f96"/><ellipse cx="60" cy="31" rx="50" ry="24" fill="#f4efe4"/><ellipse cx="60" cy="31" rx="38" ry="17" fill="${esc(c[0])}"/>${d}</svg>`}
const NOMI_DIFF={1:"Facile",2:"Media",3:"Impegnativa"};
// dove la nonna fa il passo, detto come si dice in cucina («al forno»); la tavola è il posto di sempre e non si scrive
const DOVE={focolare:"al focolare",forno:"al forno",orto:"nell'orto",pozzo:"al pozzo",belvedere:"al belvedere",sala:"in sala",cantina:"in cantina",uliveto:"nell'uliveto"};
/** durata di un timer in parole: 90 → «1 min 30 s», 1800 → «30 min» */
function fmtSec(s){if(s<60)return s+" s";const m=Math.floor(s/60),r=s%60;return(m<60?m+" min":fmtT(m))+(r?" "+r+" s":"")}
/** Foto di una ricetta (blocco 6, B6.6). Le illustrazioni fatte con l'IA hanno la licenza che comincia con «Illustrazione»:
    una foto vera vince sempre su un'illustrazione, anche se l'illustrazione è segnata come principale (regola 4). */
const ILLUSTRAZIONE=m=>/^illustrazione/i.test(m.licenza||"");
function fotoDi(r){const f=(r.media||[]).filter(m=>m.tipo==="foto"),vere=f.filter(m=>!ILLUSTRAZIONE(m)),pr=m=>r.immagine_id!=null&&+m.id===+r.immagine_id;
 return vere.find(pr)||vere[0]||f.find(pr)||f[0]||null}
const srcFoto=(m,mini)=>`${API}?azione=media&id=${+m.id}${mini?"&m=1":""}`;
/** carta di una ricetta nelle liste: foto in alto (miniatura del server, o il piatto disegnato se non c'è), nome (al
    massimo due righe) e una riga sola di dati. La foto è decorativa: il nome della ricetta è già nel tasto */
function carta(r){const dati=[fmtT(minuti(r)),NOMI_DIFF[r.difficolta||1],NOMI_CLASSE[r.classificazione]].filter(Boolean).join(" · "),m=fotoDi(r);
 const foto=m?`<img src="${srcFoto(m,true)}" alt="" loading="lazy" decoding="async">${ILLUSTRAZIONE(m)?'<span class="illu">Illustrazione</span>':""}`:piatto(r);
 return`<button class="card" type="button" data-slug="${esc(r.slug)}"><span class="card-f">${foto}</span><span class="card-t"><span class="n">${esc(r.titolo)}</span><span class="d">${esc(dati)}</span></span></button>`}
function collegaCarte(el){el.querySelectorAll(".card[data-slug]").forEach(b=>{b.onclick=()=>apri("ricetta",b.dataset.slug);
 // se la miniatura non arriva (file mancante, rete) torna il piatto disegnato
 const i=b.querySelector(".card-f img");if(i)i.onerror=()=>{const r=S.ricette.find(x=>x.slug===b.dataset.slug);if(r)i.parentNode.innerHTML=piatto(r)}})}
const P=()=>$("#pannello");
// la scheda che resta «accesa» quando la vista è una sua figlia: ricetta, cucina e fine stanno sotto Ricette; proponi e luoghi sotto Casa
const SCHEDA_DI={ricetta:"archivio",cucina:"archivio",fine:"archivio",proponi:"casa",mappa:"casa"};
function mostra(html,dopo){const p=P();p.onscroll=null;p.innerHTML=html;p.scrollTop=0;collegaCarte(p);dopo&&dopo(p);
 document.querySelectorAll("#schede button").forEach(b=>b.setAttribute("aria-current",b.dataset.v===(SCHEDA_DI[S.vista]||S.vista)?"page":"false"))}

/* =========================================================
   NAVIGAZIONE (indirizzi stabili e condivisibili: #ricetta/frisa)
   ========================================================= */
let primaVista=true;
function apri(vista,slug,opz){
 Nonna.attivita();
 if(S.vista==="cucina"&&vista!=="cucina"&&vista!=="fine")fermaTimer();
 if(S.vista==="cucina"&&vista!=="cucina")rilasciaSchermo();
 S.vista=vista;if(slug!==undefined)S.slug=slug;
 const h=vista==="ricetta"&&S.slug?"#ricetta/"+S.slug:vista==="casa"?"":"#"+vista;
 if(location.hash!==h&&!(opz&&opz.daIndirizzo))history.replaceState(null,"",h||location.pathname+location.search);
 ({casa:vCasa,archivio:vArchivio,ricetta:vRicetta,cucina:vCucina,fine:vFine,quaderno:vQuaderno,impostazioni:vImpostazioni,mappa:vMappa,proponi:vProponi}[vista]||vCasa)();
 // chi usa il lettore di schermo o la tastiera: il fuoco passa al titolo della vista appena aperta (non all'avvio, non se sta scrivendo)
 if(!primaVista&&!/INPUT|TEXTAREA/.test(document.activeElement.tagName)){const t=P().querySelector("h2.t,.cucina-titolo");if(t){t.tabIndex=-1;t.focus({preventScroll:true})}}
 primaVista=false;
 if(window.Suoni)Suoni.effetto("pagina")}
function daIndirizzo(){const h=decodeURIComponent(location.hash.slice(1));const[v,s]=h.split("/");
 if(v==="ricetta"&&s&&S.ricette.some(r=>r.slug===s))return apri("ricetta",s,{daIndirizzo:true});
 if(["archivio","quaderno","impostazioni","mappa","proponi"].includes(v))return apri(v,undefined,{daIndirizzo:true});
 apri("casa",undefined,{daIndirizzo:true})}
addEventListener("hashchange",daIndirizzo);
// una scheda toccata col pannello chiuso (telefono, «linea») lo apre a metà
$("#schede").onclick=e=>{const b=e.target.closest("button[data-v]");if(!b)return;if($("#sheet").dataset.stato==="linea")statoPannello("ridotto");apri(b.dataset.v)};

/* =========================================================
   CUCINA A METÀ: ingredienti spuntati, porzioni e passo si ricordano su questo dispositivo (chiave nn-cucina-<ricetta>),
   per due giorni; si cancellano a fine ricetta. Così una ricarica o una telefonata non fanno perdere il punto.
   ========================================================= */
const CUC_K="nn-cucina-",CUC_SCADE=2*24*3600*1000;
function leggiCucina(slug){try{const v=JSON.parse(localStorage.getItem(CUC_K+slug)||"null");
 if(!v||typeof v!=="object"||Date.now()-(+v.t||0)>CUC_SCADE){if(v)localStorage.removeItem(CUC_K+slug);return null}return v}catch(e){return null}}
function scriviCucina(slug,o){try{const v=Object.assign(leggiCucina(slug)||{},o,{t:Date.now()});
 const spuntati=Object.keys(v.got||{}).some(k=>v.got[k]);
 if(!spuntati&&!v.cucina)localStorage.removeItem(CUC_K+slug);else localStorage.setItem(CUC_K+slug,JSON.stringify(v))}catch(e){}}
function cancellaCucina(slug){try{localStorage.removeItem(CUC_K+slug)}catch(e){}}
/** la cucina iniziata e non finita più recente (e ancora valida), se la ricetta esiste ancora */
function cucinaInSospeso(){let meglio=null;
 try{const chiavi=[];for(let i=0;i<localStorage.length;i++){const k=localStorage.key(i);if(k&&k.indexOf(CUC_K)===0)chiavi.push(k)} // prima l'elenco: leggiCucina toglie le scadute e gli indici scorrerebbero
  for(const k of chiavi){const slug=k.slice(CUC_K.length),v=leggiCucina(slug),r=S.ricette.find(x=>x.slug===slug);
   if(v&&v.cucina&&r&&(r.passi||[]).length&&(!meglio||v.t>meglio.v.t))meglio={slug,v,r}}}catch(e){}
 return meglio}
/** riapre la cucina dove era rimasta */
function riprendiCucina(c){S.slug=c.slug;S.serv=c.v.serv||c.r.porzioni||4;S._servPer=c.slug;S.got=c.v.got||{};
 S.passo=Math.max(0,Math.min((c.r.passi||[]).length-1,+c.v.passo||0));
 Nonna.vai("Cucina","riprende a cucinare");Nonna.say("Rieccoci: eravamo al passo "+(S.passo+1)+".",{stato:"Spiegazione",perche:"riprende la cucina"});apri("cucina")}

/* =========================================================
   CASA
   ========================================================= */
function vCasa(){
 const sosp=S.rete==="errore"?null:cucinaInSospeso();
 const st=S.stagione;const diStagione=S.ricette.filter(r=>(r.stagioni||[]).includes(st));
 const festa=S.festa?`<div class="festa"><b>Oggi è ${esc(S.festa.nome)}.</b> Nel ricettario: ${S.festa.ricette.map(r=>`<a href="#ricetta/${esc(r.slug)}">${esc(r.titolo)}</a>`).join(", ")}.</div>`:"";
 mostra(`${festa}
  ${boxRete()}
  ${sosp?`<div class="riprendi"><button class="btn hot" type="button" data-riprendi>Riprendi: ${esc(sosp.r.titolo)}, passo ${(Math.min(sosp.r.passi.length,(+sosp.v.passo||0)+1))}</button><button class="link" type="button" data-lascia>Non serve</button></div>`:""}
  <h2 class="t">Cosa cuciniamo?</h2>
  <div class="scelte"><button class="btn" data-v="archivio" type="button">Tutte le ricette</button><button class="btn alt" data-v="proponi" type="button">Nonna, cosa preparo?</button><button class="btn alt" data-v="mappa" type="button">I luoghi</button></div>
  ${luoghiNonna()}
  ${S.ricette.length||S.rete==="errore"?"":`<p class="x muto">Il ricettario per ora è vuoto.</p>`}
  ${diStagione.length?`<h3 class="s">Di stagione · ${esc(NOMI_STAGIONE[st])}</h3><div class="lista">${diStagione.map(carta).join("")}</div>`:""}
  <p class="muto">Le ricette sono curate dalla redazione e ognuna ha le sue fonti. Quello che non è verificato è segnato.</p>`,
  p=>{p.querySelectorAll("button[data-v]").forEach(b=>b.onclick=()=>apri(b.dataset.v));collegaRete(p);
   const rp=p.querySelector("[data-riprendi]");if(rp)rp.onclick=()=>riprendiCucina(sosp);
   const ls=p.querySelector("[data-lascia]");if(ls)ls.onclick=()=>{cancellaCucina(sosp.slug);vCasa()}})}

/* ---------- «Dove va la nonna»: per chi non usa il 3D col dito (tastiera, lettore di schermo) e per chi vuole vederla al lavoro ---------- */
// i luoghi che mondo.js conosce davvero (W.stazioni), nell'ordine della masseria; il gesto è quello del giro libero (AZ_GIRO di mondo.js)
const LUOGHI_NONNA=[["tavola","Tavola","sprinkle"],["focolare","Focolare","stir"],["forno","Forno","oven"],["dispensa","Dispensa","touch"],["sala","Sala","plate"],["cantina","Cantina","pour"],["pozzo","Pozzo","water"],["orto","Orto","pick"],["uliveto","Uliveto","pick"],["belvedere","Belvedere","wait"]];
function luoghiNonna(){const st=W&&W.stazioni?W.stazioni():[];const l=LUOGHI_NONNA.filter(x=>st.includes(x[0]));if(!l.length)return"";
 return`<h3 class="s" id="h-luoghi">Dove va la nonna</h3><div class="luoghi" role="group" aria-labelledby="h-luoghi">${l.map(([k,n])=>`<button class="cat" type="button" data-luogo="${k}">${n}</button>`).join("")}</div>`}
// un solo ascolto sul pannello: i bottoni dei luoghi nascono a ogni disegno della Casa
$("#pannello").addEventListener("click",e=>{const b=e.target.closest("button[data-luogo]");if(!b||!W)return;
 const k=b.dataset.luogo,x=LUOGHI_NONNA.find(l=>l[0]===k);Nonna.attivita();W.goTo(k,x[2]);if(W.lookCam)W.lookCam();
 const f=DIALOGHI.giro&&DIALOGHI.giro[k];if(f)Nonna.say(f[Math.floor(Math.random()*f.length)],{stato:"Interazione",perche:"va a "+k});
 window.Suoni&&Suoni.effetto("tocco")});

/* =========================================================
   ARCHIVIO CON FILTRI (nome, categoria, stagione, festività, tempo, difficoltà, tradizione)
   ========================================================= */
/** minuscolo e senza accenti: «cèci» e «ceci», «Pèsce» e «pesce» sono la stessa cosa per chi cerca */
const senzaAccenti=t=>String(t==null?"":t).normalize("NFD").replace(/[\u0300-\u036f]/g,"").toLowerCase();
/** il testo in cui si cerca: nome, nome in dialetto, descrizione e ingredienti (calcolato una volta per ricetta) */
const paglia=r=>r._p||(r._p=senzaAccenti([r.titolo,r.titolo_dialetto,r.descrizione,...(r.ingredienti||[]).map(i=>i.nome)].filter(Boolean).join(" ")));
function filtra(){const f=S.filtri,parole=senzaAccenti(f.q).split(/\s+/).filter(Boolean);
 return S.ricette.filter(r=>{
  if(parole.length){const h=paglia(r);if(!parole.every(w=>h.includes(w)))return false}
  if(f.categoria&&r.categoria!==f.categoria)return false;
  if(f.classificazione&&r.classificazione!==f.classificazione)return false;
  if(f.stagione&&!(r.stagioni||[]).includes(f.stagione))return false;
  if(f.festivita&&!(r.festivita||[]).some(x=>x.chiave===f.festivita))return false;
  if(f.difficolta&&String(r.difficolta)!==f.difficolta)return false;
  if(f.tempo){const m=minuti(r)+(r.tempo_attesa||0);if(f.tempo==="30"&&m>30)return false;if(f.tempo==="60"&&m>60)return false;if(f.tempo==="lungo"&&m<=60)return false}
  return true})}
const FILTRI_VUOTI=()=>({q:"",categoria:"",classificazione:"",stagione:"",festivita:"",tempo:"",difficolta:""});
const NOMI_TEMPI={"30":"Fino a 30 minuti","60":"Fino a un'ora","lungo":"Più di un'ora"};
/** Il ricettario: ricerca, una riga di categorie che scorre, gli altri filtri dietro un tasto, la lista.
    Toccare una categoria o un filtro aggiorna solo la lista: la riga delle categorie non torna all'inizio. */
function vArchivio(){const f=S.filtri;
 // ricettario non raggiunto: non è «nessun risultato», è un'altra cosa, e va detto
 if(S.rete==="errore"&&!S.ricette.length){mostra(`<div class="testa-lista"><h2 class="t">Il ricettario</h2></div>${boxRete()}`,collegaRete);return}
 const conta={};S.ricette.forEach(r=>{conta[r.categoria]=(conta[r.categoria]||0)+1});
 const cats=S.categorie.filter(c=>conta[c.slug]);
 const feste={};S.ricette.forEach(r=>(r.festivita||[]).forEach(x=>feste[x.chiave]=x.nome));
 // gli altri filtri sono chip come le categorie (B6.3): un gruppo per riga che scorre; toccare di nuovo la chip scelta la toglie
 const gruppo=(k,titolo,lista)=>lista.length?`<div class="gruppo" role="group" aria-label="${esc(titolo)}"><span class="g-t">${esc(titolo)}</span><div class="chips">${lista.map(([v,t])=>`<button class="cat" type="button" data-f="${k}" data-v="${esc(v)}" aria-pressed="${f[k]===String(v)}">${esc(t)}</button>`).join("")}</div></div>`:"";
 const chip=(slug,nome,n)=>`<button class="cat" type="button" data-c="${esc(slug)}" aria-pressed="${f.categoria===slug}">${esc(nome)} <b>${n}</b></button>`;
 mostra(`<div class="testa-lista"><h2 class="t">Il ricettario</h2><span class="muto" id="quante" aria-live="polite"></span></div>
  ${boxRete()}
  <div class="cerca-riga"><input class="campo" id="cerca" type="search" placeholder="Cerca per nome o ingrediente" value="${esc(f.q)}" aria-label="Cerca una ricetta per nome o per ingrediente">
   <button class="btn alt sm" id="apriFiltri" type="button" aria-controls="filtri" aria-expanded="${!!S.filtriAperti}"></button></div>
  <div class="categorie" role="group" aria-label="Categorie">${chip("","Tutte",S.ricette.length)}${cats.map(c=>chip(c.slug,c.nome,conta[c.slug])).join("")}</div>
  <div class="filtri" id="filtri"${S.filtriAperti?"":" hidden"}>
   ${gruppo("classificazione","Tradizione",[["tradizionale","Tradizionale"],["variante","Variante"],["moderna","Moderna"]])}
   ${gruppo("stagione","Stagione",Object.entries(NOMI_STAGIONE))}
   ${gruppo("festivita","Festa",Object.entries(feste))}
   ${gruppo("tempo","Tempo",Object.entries(NOMI_TEMPI))}
   ${gruppo("difficolta","Difficoltà",[["1","Facile"],["2","Media"],["3","Impegnativa"]])}
   <button class="btn alt sm" id="azzera" type="button">Togli i filtri</button>
  </div>
  <div class="lista" id="risultati"></div>`,p=>{
  const bf=p.querySelector("#apriFiltri"),box=p.querySelector("#filtri");
  // nessun risultato: dice che cosa è attivo e offre di toglierlo
  const vuoti=()=>{const c=S.categorie.find(x=>x.slug===f.categoria),att=[f.q.trim()?"«"+f.q.trim()+"»":"",c?c.nome:f.categoria,NOMI_CLASSE[f.classificazione],NOMI_STAGIONE[f.stagione],feste[f.festivita],NOMI_TEMPI[f.tempo],f.difficolta?NOMI_DIFF[f.difficolta]:""].filter(Boolean);
   return`<div class="vuoto"><p class="x muto">Nessuna ricetta con questi filtri.</p>${att.length?`<p class="x muto">Hai scelto: ${att.map(a=>`<span class="badge">${esc(a)}</span>`).join(" ")}</p>`:""}<button class="btn alt sm" type="button" data-togli>Togli i filtri</button></div>`};
  const aggiorna=()=>{const l=filtra(),el=p.querySelector("#risultati");
   el.innerHTML=l.length?l.map(carta).join(""):vuoti();collegaCarte(el);
   const tg=el.querySelector("[data-togli]");if(tg)tg.onclick=()=>{S.filtri=FILTRI_VUOTI();vArchivio();const c=$("#cerca");if(c)c.focus({preventScroll:true})};
   p.querySelector("#quante").textContent=l.length===1?"1 ricetta":l.length+" ricette";
   const altri=["classificazione","stagione","festivita","tempo","difficolta"].filter(k=>f[k]).length;
   bf.textContent=altri?"Filtri · "+altri:"Filtri";bf.classList.toggle("attivo",!!altri);
   p.querySelectorAll(".cat[data-c]").forEach(c=>c.setAttribute("aria-pressed",c.dataset.c===f.categoria));
   p.querySelectorAll(".cat[data-f]").forEach(c=>c.setAttribute("aria-pressed",f[c.dataset.f]===c.dataset.v))};
  p.querySelector("#cerca").oninput=e=>{f.q=e.target.value;aggiorna()};
  p.querySelectorAll(".cat[data-c]").forEach(c=>c.onclick=()=>{f.categoria=c.dataset.c;aggiorna();window.Suoni&&Suoni.effetto("tocco")});
  bf.onclick=()=>{S.filtriAperti=!S.filtriAperti;box.hidden=!S.filtriAperti;bf.setAttribute("aria-expanded",S.filtriAperti)};
  p.querySelectorAll(".cat[data-f]").forEach(c=>c.onclick=()=>{const k=c.dataset.f;f[k]=f[k]===c.dataset.v?"":c.dataset.v;aggiorna();window.Suoni&&Suoni.effetto("tocco")});
  p.querySelector("#azzera").onclick=()=>{S.filtri=FILTRI_VUOTI();vArchivio()};
  aggiorna();collegaRete(p);
  const scelta=p.querySelector('.cat[data-c][aria-pressed="true"]');if(scelta&&scelta.dataset.c)scelta.scrollIntoView({block:"nearest",inline:"center"})})}

/* =========================================================
   SCHEDA DELLA RICETTA
   ========================================================= */
const ICONA={
 cuore:'<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 20s-7.5-4.6-7.5-10.2A4.2 4.2 0 0 1 12 7.3a4.2 4.2 0 0 1 7.5 2.5C19.5 15.4 12 20 12 20z"/></svg>',
 segno:'<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M7 3.5h10v17l-5-4-5 4z"/></svg>',
 manda:'<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 15V4M7.5 8.5 12 4l4.5 4.5M5 13v7h14v-7"/></svg>'};
const fonte=fo=>`<li>${sicuro(fo.url)?`<a href="${esc(fo.url)}" target="_blank" rel="noopener noreferrer">${esc(fo.titolo)}</a>`:esc(fo.titolo)}${fo.autore||fo.ente?` · ${esc([fo.autore,fo.ente].filter(Boolean).join(", "))}`:""}${fo.consultata?` <span class="muto">(consultata il ${esc(fo.consultata)})</span>`:""}${fo.supporta?`<q>Sostiene: ${esc(fo.supporta)}</q>`:""}</li>`;
/** La scheda: in alto quello che serve per decidere (tempo, difficoltà, porzioni) e il tasto per cucinare; sotto un
    indice che resta in vista mentre si scorre (Ingredienti, Procedimento, Storia, Fonti). Porzioni, preferita e
    salvata si aggiornano sul posto, senza ridisegnare la scheda: chi legge non perde il punto. */
function vRicetta(){const r=rec();if(!r)return apri("archivio");
 if(S.serv==null||S._servPer!==r.slug){S.serv=r.porzioni||4;S._servPer=r.slug;S.got={};
  const sv=leggiCucina(r.slug);if(sv){S.got=sv.got||{};if(sv.serv)S.serv=sv.serv}} // ingredienti già spuntati e porzioni di prima
 const pref=S.mio.preferite.includes(r.slug),salv=S.mio.salvate.includes(r.slug);
 const ter=(r.territori||[]).map(t=>`${esc(t.comune||t.localita||t.provincia)}${t.legame?` <span class="muto">(${esc(t.legame.replace("_"," "))})</span>`:""}`).join(", ");
 const feste=(r.festivita||[]).map(x=>esc(x.nome)).join(", ");
 const sta=(r.stagioni||[]).map(s=>NOMI_STAGIONE[s]).join(", ");
 const tempo=minuti(r)?fmtT(minuti(r))+(r.tempo_attesa?" + "+fmtT(r.tempo_attesa)+" di attesa":""):"";
 const dati=[tempo,NOMI_DIFF[r.difficolta||1],sta,...(r.temperature||[])].filter(Boolean).map(esc).join(" · ");
 const serve=[...(r.utensili||[]),...(r.tecniche||[])];
 const blocco=(t,x)=>x?`<h4 class="s2">${t}</h4><p class="x">${x}</p>`:"";
 const varianti=(r.varianti||[]).map(v=>`<details class="box"><summary>${esc(v.nome||v.titolo)}${v.comune?" · "+esc(v.comune):""}</summary><p class="x">${esc(v.descrizione||"")}</p>${v.differenze?`<p class="x muto">${esc(v.differenze)}</p>`:""}${(v.fonti||[]).length?`<ol class="fonti">${v.fonti.map(fonte).join("")}</ol>`:""}</details>`).join("");
 const passi=(r.passi||[]).map(ps=>{const sotto=[ps.timer?"⏱ "+fmtSec(ps.timer):"",DOVE[ps.luogo]||""].filter(Boolean).join(" · ");
  return`<li><p class="x">${esc(ps.testo)}</p>${ps.nota?`<p class="nota-nonna">${esc(ps.nota)}</p>`:""}${sotto?`<p class="muto">${esc(sotto)}</p>`:""}</li>`}).join("");
 const storia=`${r.consigli?`<p class="consiglio"><b>Consiglio della nonna</b>${esc(r.consigli)}</p>`:""}${blocco("Storia",esc(r.storia||""))}${blocco("Origine",esc(r.origine||""))}${blocco("Territorio",ter)}${blocco("Feste",feste)}${varianti?`<h4 class="s2">Varianti</h4>${varianti}`:""}`;
 const sezioni=[["ingredienti","Ingredienti"],["procedimento","Procedimento"],storia?["storia","Storia"]:null,["fonti","Fonti"]].filter(Boolean);
 // foto grande in cima (B6.4) solo se c'è un'immagine vera o un'illustrazione approvata: il piatto disegnato resta nelle carte
 const fg=fotoDi(r),didaFoto=fg?(ILLUSTRAZIONE(fg)?["Illustrazione",fg.licenza.replace(/^illustrazione\s*[·:,-]?\s*/i,"")]:[fg.didascalia,fg.attribuzione]).filter(Boolean).map(esc).join(" · "):"";
 mostra(`<button class="indietro" id="indietro" type="button">‹ Ricettario</button>
  ${fg?`<figure class="foto-grande"><img src="${srcFoto(fg)}" alt="${esc(fg.alt||fg.titolo||"")}" decoding="async">${didaFoto?`<figcaption>${didaFoto}</figcaption>`:""}</figure>`:""}
  <div class="testa-scheda"><h2 class="t">${esc(r.titolo)}</h2>${r.titolo_dialetto?`<p class="dialetto">${esc(r.titolo_dialetto)}</p>`:""}
   <p class="dati"><span class="badge ${esc(r.classificazione)}">${esc(NOMI_CLASSE[r.classificazione]||r.classificazione)}</span> ${dati}</p></div>
  <p class="x">${esc(r.descrizione)}</p>
  <div class="azioni-scheda"><button class="btn hot" id="cucina" type="button">Cuciniamola insieme</button>
   <button class="btn alt ico" id="pref" type="button" aria-pressed="${pref}" aria-label="Preferita" title="Preferita">${ICONA.cuore}</button>
   <button class="btn alt ico" id="salv" type="button" aria-pressed="${salv}" aria-label="Salva per dopo" title="Salva per dopo">${ICONA.segno}</button>
   <button class="btn alt ico" id="cond" type="button" aria-label="Condividi" title="Condividi">${ICONA.manda}</button></div>
  <nav class="indice" aria-label="Parti della ricetta">${sezioni.map(([k,t])=>`<button type="button" data-s="${k}">${t}</button>`).join("")}</nav>
  <section class="sez" id="s-ingredienti" aria-labelledby="h-ingredienti">
   <div class="sez-testa"><h3 class="s" id="h-ingredienti">Ingredienti</h3><span class="serv" role="group" aria-label="Porzioni"><button type="button" id="meno" aria-label="Meno porzioni">−</button><span id="nserv" aria-live="polite"></span><button type="button" id="piu" aria-label="Più porzioni">+</button></span></div>
   <p class="muto">Tocca un ingrediente quando ce l'hai.</p>
   <ul class="ingr">${(r.ingredienti||[]).map((i,k)=>`<li><button type="button" data-k="${k}" aria-pressed="${!!S.got[k]}"><span>${esc(i.nome)}${i.facoltativo?" (facoltativo)":""}${i.nota?`<small>${esc(i.nota)}</small>`:""}</span><b data-q="${k}"></b></button></li>`).join("")}</ul>
   ${serve.length?`<p class="x"><b>Serve anche:</b> ${serve.map(esc).join(", ")}</p>`:""}
  </section>
  <section class="sez" id="s-procedimento" aria-labelledby="h-procedimento"><h3 class="s" id="h-procedimento">Procedimento</h3>
   ${passi?`<ol class="passi">${passi}</ol>`:`<p class="x muto">Il procedimento non è ancora scritto.</p>`}</section>
  ${storia?`<section class="sez" id="s-storia" aria-labelledby="h-storia"><h3 class="s" id="h-storia">Storia</h3>${storia}</section>`:""}
  <section class="sez" id="s-fonti" aria-labelledby="h-fonti"><h3 class="s" id="h-fonti">Fonti</h3>
   <ol class="fonti">${(r.fonti||[]).map(fonte).join("")||"<li>Nessuna fonte: questa ricetta non dovrebbe essere pubblicata.</li>"}</ol>
   ${r.verifica?`<p class="badge verifica">${esc(r.verifica)}</p>`:""}
   ${(r.media||[]).length?`<h4 class="s2">Immagini</h4>${r.media.map(m=>`<figure class="foto"><img src="${srcFoto(m,true)}" alt="${esc(m.alt||m.titolo||"")}" loading="lazy"><figcaption class="muto">${ILLUSTRAZIONE(m)?"Illustrazione · ":""}${esc(m.didascalia||"")} ${esc(m.licenza||"")} ${esc(m.attribuzione||"")}</figcaption></figure>`).join("")}`:""}</section>`,
 p=>{
  const dosi=()=>{const f=S.serv/(r.porzioni||1);p.querySelector("#nserv").textContent=S.serv+" "+(r.unita_porzioni||"persone");
   (r.ingredienti||[]).forEach((i,k)=>{const b=p.querySelector(`b[data-q="${k}"]`);if(b)b.textContent=fmtQ(i.quantita,i.unita,f)})};
  dosi();
  p.querySelector("#indietro").onclick=()=>apri("archivio");
  p.querySelector("#cucina").onclick=()=>avviaCucina();
  p.querySelector("#meno").onclick=()=>{S.serv=Math.max(1,S.serv-1);dosi();scriviCucina(r.slug,{serv:S.serv,got:S.got})};
  p.querySelector("#piu").onclick=()=>{S.serv=Math.min(40,S.serv+1);dosi();scriviCucina(r.slug,{serv:S.serv,got:S.got})};
  p.querySelectorAll(".ingr button").forEach(b=>b.onclick=()=>{const k=b.dataset.k;S.got[k]=!S.got[k];b.setAttribute("aria-pressed",!!S.got[k]);window.Suoni&&Suoni.effetto("tocco");scriviCucina(r.slug,{serv:S.serv,got:S.got})});
  const tasto=(id,stato,lista)=>{const b=p.querySelector(id);b.onclick=async()=>{await segna(r.slug,stato,!S.mio[lista].includes(r.slug));b.setAttribute("aria-pressed",S.mio[lista].includes(r.slug))}};
  tasto("#pref","preferita","preferite");tasto("#salv","salvata","salvate");
  p.querySelector("#cond").onclick=()=>condividi(r);
  // indice: porta alla sezione e segna quella che si sta leggendo
  const ind=p.querySelector(".indice"),voci=[...ind.querySelectorAll("button")],sez=voci.map(v=>p.querySelector("#s-"+v.dataset.s));
  voci.forEach((v,k)=>v.onclick=()=>p.scrollTo({top:sez[k].offsetTop-ind.offsetHeight-6,behavior:CALMO?"auto":"smooth"}));
  const segui=()=>{const y=p.scrollTop+ind.offsetHeight+12;let c=-1;sez.forEach((s,k)=>{if(s.offsetTop<=y)c=k});
   if(p.scrollTop+p.clientHeight>=p.scrollHeight-4)c=sez.length-1;voci.forEach((v,k)=>v.setAttribute("aria-current",k===c?"true":"false"))};
  p.onscroll=segui;segui()});
 if(S._vista!==r.slug){S._vista=r.slug;
  if(S.account)segna(r.slug,"vista",true);
  (r.territori||[]).forEach(t=>scopri("territorio",t.slug));(r.festivita||[]).forEach(x=>scopri("festa",x.chiave));
  W&&W.goTo("tavola","sprinkle");
  Nonna.say(r.frase_inizio||("Questa è "+r.titolo+"."),{stato:"Spiegazione",perche:"apre la scheda"})}}

/** condivisione: indirizzo stabile della scheda, nessun dato personale (dossier 9.4) */
async function condividi(r){const url=location.origin+location.pathname+"#ricetta/"+encodeURIComponent(r.slug);
 if(navigator.share){try{await navigator.share({title:r.titolo,text:"La ricetta di "+r.titolo+" nella cucina di Nonna Ninetta",url});return}catch(e){if(e&&e.name==="AbortError")return}}
 try{await navigator.clipboard.writeText(url);avviso("Indirizzo copiato.")}catch(e){prompt("Copia questo indirizzo:",url)}}

/* =========================================================
   CUCINA PASSO PASSO
   ========================================================= */
function avviaCucina(){const r=rec();if(!r||!(r.passi||[]).length)return;S.passo=0;scriviCucina(r.slug,{cucina:true,passo:0,serv:S.serv,got:S.got});Nonna.vai("Cucina","inizia a cucinare");S.vista="cucina";
 Nonna.say(DIALOGHI.cucina.inizio,{stato:"Spiegazione",perche:"inizio cucina"});apri("cucina")}
/** Cucina passo passo: Indietro e Avanti stanno sempre in fondo al pannello, anche quando è ridotto. */
function vCucina(){const r=rec();if(!r)return apri("archivio");const ps=r.passi||[],i=S.passo,p=ps[i];if(!p)return apri("fine");
 const ultimo=i===ps.length-1;
 scriviCucina(r.slug,{cucina:true,passo:i,serv:S.serv,got:S.got});richiediSchermo();
 mostra(`<div class="cucina-testa"><div class="t"><p class="eyebrow">Passo ${i+1} di ${ps.length}${DOVE[p.luogo]?" · "+esc(DOVE[p.luogo]):""}</p><p class="cucina-titolo">${esc(r.titolo)}</p></div><button class="btn alt sm" id="aiuto" type="button" title="La nonna ti rifà vedere il gesto di questo passo" aria-label="Fammi vedere: la nonna rifà il gesto di questo passo">Fammi vedere</button><button class="btn alt sm" id="esci" type="button">Esci</button></div>
  <div class="barra-passi" aria-hidden="true">${ps.map((_,k)=>`<i class="${k<i?"fatto":k===i?"ora":""}"></i>`).join("")}</div>
  <p class="passo">${esc(p.testo)}</p>
  ${p.nota?`<p class="nota-nonna">${esc(p.nota)}</p>`:""}
  ${p.timer?`<div class="row"><span class="timer" id="timer" role="group"><span id="tt">${fmtTimer(p.timer)}</span><button class="btn sm" id="tgo" type="button">Avvia</button><button class="btn alt sm" id="tzero" type="button" hidden>Azzera</button></span><span class="muto">${esc(fmtSec(p.timer))}</span></div>`:""}
  <div class="naviga"><button class="btn alt" id="prima" type="button" title="Passo precedente (freccia sinistra)" aria-keyshortcuts="ArrowLeft"${i?"":" disabled"}>Indietro</button><button class="btn${ultimo?" hot":""}" id="dopo" type="button" title="${ultimo?"Finisci la ricetta":"Passo successivo (freccia destra)"}" aria-keyshortcuts="ArrowRight">${ultimo?"Servi in tavola":"Avanti"}</button></div>`,
 el=>{el.querySelector("#esci").onclick=()=>{fermaTimer();Nonna.vai("AttivitaQuotidiana","esce dalla cucina");apri("ricetta")};
  el.querySelector("#prima").onclick=()=>{fermaTimer();S.passo=Math.max(0,i-1);vCucina()};
  el.querySelector("#dopo").onclick=()=>{fermaTimer();if(ultimo){W&&W.goTo("sala","plate");apri("fine")}else{S.passo=i+1;vCucina()}};
  el.querySelector("#aiuto").onclick=()=>{W&&W.boost();Nonna.say(DIALOGHI.cucina.aiuto[Math.floor(Math.random()*DIALOGHI.cucina.aiuto.length)],{stato:"Spiegazione"})};
  const tg=el.querySelector("#tgo");if(tg){tg.onclick=()=>timerTocco(p.timer);el.querySelector("#tzero").onclick=()=>azzeraTimer(p.timer)}});
 if(W&&p.luogo)W.goTo(p.luogo,p.azione||"wait");
 if(p.azione==="fry"&&window.Suoni)Suoni.effetto("sfrigolio");
 if(i>0&&p.nota)Nonna.say(p.nota,{stato:"Spiegazione",perche:"passo "+(i+1)})}

/** il tempo che resta, leggibile: sotto l'ora «12:30», da un'ora in su «2 h 00 min» (i secondi, su una cottura lunga, sono rumore) */
function fmtTimer(s){s=Math.max(0,Math.ceil(s));if(s>=3600){const m=Math.ceil(s/60);return Math.floor(m/60)+" h "+String(m%60).padStart(2,"0")+" min"}
 return Math.floor(s/60)+":"+String(s%60).padStart(2,"0")}
/** Il timer conta con l'orologio (Date.now), non con i colpi dell'intervallo: se la scheda va in secondo piano e il browser
    rallenta, il tempo non si sbaglia. S.tm = {tot, resta (secondi, quando è fermo), fine (ms, quando corre), stato: ferma|corre|pausa|finito} */
function timerTocco(tot){const m=S.tm;
 if(m&&m.stato==="corre")pausaTimer();else if(m&&m.stato==="pausa")riprendiTimer();else avviaTimer(tot)}
function mostraTimer(){const m=S.tm,t=$("#tt"),b=$("#tgo"),z=$("#tzero"),box=$("#timer");if(!m||!t)return;
 const resta=m.stato==="corre"?(m.fine-Date.now())/1000:m.resta;
 t.textContent=fmtTimer(resta);
 if(b){b.textContent={ferma:"Avvia",corre:"Pausa",pausa:"Riprendi",finito:"Rifai"}[m.stato];b.disabled=false}
 if(z)z.hidden=m.stato==="ferma";
 if(box){box.classList.toggle("ring",m.stato==="finito");box.setAttribute("aria-label","Timer di "+fmtSec(m.tot)+": "+(m.stato==="finito"?"finito":m.stato==="corre"?"in corso":m.stato==="pausa"?"in pausa":"fermo"))}}
function avviaTimer(sec){fermaTimer();S.tm={tot:sec,resta:sec,fine:Date.now()+sec*1000,stato:"corre"};conta();mostraTimer()}
function pausaTimer(){const m=S.tm;if(!m||m.stato!=="corre")return;m.resta=Math.max(0,(m.fine-Date.now())/1000);m.stato="pausa";clearInterval(S.timer);S.timer=null;mostraTimer()}
function riprendiTimer(){const m=S.tm;if(!m||m.stato!=="pausa")return;m.fine=Date.now()+m.resta*1000;m.stato="corre";conta();mostraTimer()}
function azzeraTimer(sec){fermaTimer();S.tm={tot:sec,resta:sec,fine:0,stato:"ferma"};mostraTimer()}
function conta(){clearInterval(S.timer);S.timer=setInterval(()=>{const m=S.tm;if(!m||m.stato!=="corre")return fermaTimer();
 if(m.fine-Date.now()<=0){clearInterval(S.timer);S.timer=null;m.resta=0;m.stato="finito";mostraTimer();suonaTimer()}else mostraTimer()},250)}
/** fine del timer: il suono del gioco (se i suoni sono accesi), un colpo di vibrazione dove c'è, e la nonna lo dice */
function suonaTimer(){window.Suoni&&Suoni.effetto("timer");try{navigator.vibrate&&navigator.vibrate([300,150,300,150,300])}catch(e){}
 Nonna.say(DIALOGHI.cucina.timer,{stato:"Spiegazione"})}
function fermaTimer(){clearInterval(S.timer);S.timer=null;S.tm=null}

/* --- lo schermo resta acceso mentre si cucina (con le mani sporche non si tocca il telefono), dove il browser lo permette --- */
let schermo=null,schermoVoluto=false,schermoChiesto=false;
async function richiediSchermo(){schermoVoluto=true;if(schermo||schermoChiesto||!navigator.wakeLock||document.hidden)return;
 schermoChiesto=true; // una sola richiesta alla volta: a ogni passo si richiama, e due richieste insieme lascerebbero uno schermo acceso per sempre
 try{const l=await navigator.wakeLock.request("screen");
  if(!schermoVoluto||document.hidden){l.release().catch(()=>{});return} // nel frattempo si è usciti dalla cucina
  schermo=l;l.addEventListener("release",()=>{if(schermo===l)schermo=null})}catch(e){}finally{schermoChiesto=false}}
function rilasciaSchermo(){schermoVoluto=false;const l=schermo;schermo=null;if(l)l.release().catch(()=>{})}
// a scheda nascosta il browser lo toglie da solo: lo rilascio io e lo richiedo al ritorno
document.addEventListener("visibilitychange",()=>{if(document.hidden)rilasciaSchermoSenzaVoglia();else if(S.vista==="cucina")richiediSchermo()});
function rilasciaSchermoSenzaVoglia(){const l=schermo;schermo=null;if(l)l.release().catch(()=>{})}

/* --- frecce della tastiera in cucina: sinistra indietro, destra avanti (non finisce la ricetta da sola) --- */
addEventListener("keydown",e=>{if(S.vista!=="cucina"||e.repeat||e.defaultPrevented||e.altKey||e.ctrlKey||e.metaKey||e.shiftKey)return;
 if(e.key!=="ArrowLeft"&&e.key!=="ArrowRight")return;
 const t=e.target;if(t&&t.closest&&(t.closest("input,select,textarea,[contenteditable],#bordo,#grip")||t.isContentEditable))return;
 const b=$(e.key==="ArrowLeft"?"#prima":"#dopo");if(!b||b.disabled)return;
 if(e.key==="ArrowRight"&&b.classList.contains("hot"))return;
 e.preventDefault();b.click()});
function vFine(){const r=rec();if(!r)return apri("casa");
 rilasciaSchermo();cancellaCucina(r.slug);
 mostra(`<h2 class="t">${esc(r.titolo)} è pronta!</h2><p class="nota-nonna">${esc(r.frase_fine||DIALOGHI.cucina.fine)}</p>
  <p class="muto">L'ho segnata nel tuo quaderno${S.account?"":" (su questo dispositivo)"}.</p>
  <div class="azioni"><button class="btn" id="altra" type="button">Un'altra ricetta</button><button class="btn alt" id="scheda" type="button">Torna alla scheda</button><button class="btn alt" id="cond" type="button">Condividi</button></div>`,
 p=>{p.querySelector("#altra").onclick=()=>{Nonna.vai("AttivitaQuotidiana","fine ricetta");apri("archivio")};p.querySelector("#scheda").onclick=()=>{Nonna.vai("AttivitaQuotidiana","fine ricetta");apri("ricetta")};p.querySelector("#cond").onclick=()=>condividi(r)});
 W&&W.cheer();window.Suoni&&Suoni.effetto("festa");
 Nonna.say(r.frase_fine||DIALOGHI.cucina.fine,{stato:"Spiegazione",perche:"ricetta finita"});
 registraPreparata(r)}
async function registraPreparata(r){const quando=new Date().toISOString().slice(0,19).replace("T"," ");
 S.mio.cronologia.unshift({slug:r.slug,titolo:r.titolo,porzioni:S.serv,quando});if(!S.mio.preparate.includes(r.slug))S.mio.preparate.unshift(r.slug);
 if(S.account){try{await scrivi("preparata",{slug:r.slug,porzioni:S.serv})}catch(e){avviso(e.message)}}else salvaLocale(S.mio)}

/* =========================================================
   QUADERNO (preferite, salvate, cronologia, luoghi scoperti) — niente punteggi
   ========================================================= */
function vQuaderno(){const per=sl=>S.ricette.filter(r=>sl.includes(r.slug));const m=S.mio;
 const luoghi=[...new Set((m.scoperte||[]).filter(s=>s.tipo==="territorio").map(s=>s.chiave))];
 const nomeLuogo=k=>{for(const r of S.ricette)for(const t of r.territori||[])if(t.slug===k)return t.comune||t.localita||t.provincia;return k};
 const feste=[...new Set((m.scoperte||[]).filter(s=>s.tipo==="festa").map(s=>s.chiave))];
 const nomeFesta=k=>{for(const r of S.ricette)for(const f of r.festivita||[])if(f.chiave===k)return f.nome;return k};
 const blocco=(t,l,vuoto)=>`<h3 class="s">${t}</h3>${l.length?`<div class="lista">${l.map(carta).join("")}</div>`:`<p class="x muto">${vuoto}</p>`}`;
 mostra(`<h2 class="t">Il tuo quaderno</h2>
  ${S.account?"":`<p class="muto">${PUBLIC?"Dal link pubblico":"Senza accesso"} il quaderno resta solo su questo dispositivo.</p>`}
  ${blocco("Preferite",per(m.preferite),"Tocca ♡ in una ricetta per ritrovarla qui.")}
  ${blocco("Salvate per dopo",per(m.salvate),"Nessuna ricetta salvata.")}
  <h3 class="s">Fatte con la nonna</h3>${m.cronologia.length?`<ol class="fonti">${m.cronologia.slice(0,30).map(c=>`<li><a href="#ricetta/${esc(c.slug)}">${esc(c.titolo)}</a> <span class="muto">${esc(String(c.quando).slice(0,10))}${c.porzioni?" · "+c.porzioni+" porzioni":""}</span></li>`).join("")}</ol>`:`<p class="x muto">Quando finisci una ricetta la trovi qui.</p>`}
  <h3 class="s">Luoghi che hai conosciuto</h3>${luoghi.length?`<div class="collezione">${luoghi.map(k=>`<span class="badge">${esc(nomeLuogo(k))}</span>`).join("")}</div>`:`<p class="x muto">Aprendo le ricette conosci i posti da cui vengono.</p>`}
  <h3 class="s">Feste che hai incontrato</h3>${feste.length?`<div class="collezione">${feste.map(k=>`<span class="badge">${esc(nomeFesta(k))}</span>`).join("")}</div>`:`<p class="x muto">Alcune ricette sono legate a una festa: le trovi qui.</p>`}`)}

/* =========================================================
   «NONNA, COSA PREPARO?» — propone solo ricette del catalogo (ricettario.php?azione=proponi)
   ========================================================= */
function vProponi(){mostra(`<h2 class="t">Nonna, cosa preparo?</h2><p class="muto">Dimmi cosa hai in casa o che voglia hai: ti propongo solo ricette del ricettario.</p>
 <form id="fp" class="row"><input class="campo grow" id="qp" placeholder="Es. ho dei ceci, qualcosa di veloce, un dolce" maxlength="300" aria-label="Cosa vorresti cucinare"><button class="btn" type="submit">Proponi</button></form><div class="lista" id="prop"></div>`,
 p=>{p.querySelector("#fp").onsubmit=async e=>{e.preventDefault();const q=p.querySelector("#qp").value.trim();if(!q)return;const el=p.querySelector("#prop");el.innerHTML=`<p class="muto">Ci penso…</p>`;
  let d;try{d=await leggi("proponi",{q})}catch(err){d=proponiLocale(q)}
  const l=(d.ricette||[]).map(x=>S.ricette.find(r=>r.slug===x.slug)).filter(Boolean);el.innerHTML=l.map(carta).join("");collegaCarte(el);
  Nonna.say(d.trovate?"Con quello che mi dici, io farei "+l.map(r=>r.titolo).join(" oppure ")+".":"Nel ricettario non trovo niente che corrisponda proprio. Intanto guarda queste.",{stato:"Interazione",perche:"proponi"})}})}
function proponiLocale(q){q=q.toLowerCase();const l=S.ricette.map(r=>{const t=(r.titolo+" "+(r.descrizione||"")+" "+(r.ingredienti||[]).map(i=>i.nome).join(" ")).toLowerCase();
 return[q.split(/[^a-zàèéìòù]+/).filter(w=>w.length>3&&t.includes(w.slice(0,Math.max(4,w.length-2)))).length,r]}).sort((a,b)=>b[0]-a[0]);
 const ok=l.filter(x=>x[0]>0);return{trovate:!!ok.length,ricette:(ok.length?ok:l).slice(0,3).map(x=>({slug:x[1].slug}))}}

/* =========================================================
   I LUOGHI: schema con i territori del ricettario (posizioni approssimate)
   ========================================================= */
function vMappa(){const pt={};S.ricette.forEach(r=>(r.territori||[]).forEach(t=>{if(t.lat==null||t.lon==null)return;(pt[t.slug]=pt[t.slug]||{t,r:[]}).r.push(r)}));
 const L=Object.values(pt);const x=lon=>((lon-16.9)/(18.7-16.9)*300).toFixed(1),y=lat=>((40.75-lat)/(40.75-39.75)*200).toFixed(1);
 mostra(`<h2 class="t">I luoghi delle ricette</h2><div class="mappa"><svg viewBox="0 0 300 200" role="img" aria-label="Schema dei luoghi delle ricette"><text x="8" y="16">N ↑</text>${L.map(o=>`<a href="#ricetta/${esc(o.r[0].slug)}"><circle cx="${x(o.t.lon)}" cy="${y(o.t.lat)}" r="6" fill="#b02f5a" stroke="#2a2016" stroke-width="2"/><text x="${+x(o.t.lon)+9}" y="${+y(o.t.lat)+4}">${esc(o.t.comune||o.t.localita||o.t.provincia)}</text></a>`).join("")}</svg></div>
  <p class="muto">Schema, non una carta geografica: i punti sono approssimati.</p>
  ${L.map(o=>`<h3 class="s">${esc(o.t.comune||o.t.localita||o.t.provincia)}</h3><div class="lista">${o.r.map(carta).join("")}</div>`).join("")}`)}

/* =========================================================
   IMPOSTAZIONI: quattro canali audio, grafica, movimento, account
   ========================================================= */
function vImpostazioni(){const a=window.Suoni?Suoni.stato():{canali:{}};const c=a.canali;
 const canale=(k,nome,nota)=>`<div class="canale"><span class="nome">${nome}</span><button type="button" class="interr" role="switch" aria-checked="${!!(c[k]&&c[k].on)}" aria-label="${nome}: acceso o spento" data-k="${k}"></button><input type="range" min="0" max="1" step="0.05" value="${c[k]?c[k].vol:0}" aria-label="Volume ${nome}" data-vol="${k}"><span class="nota">${nota}</span></div>`;
 const mus=[["auto","Segue l'ora"],...Object.entries(window.Suoni?Suoni.BRANI:{}).map(([k,b])=>[k,b.nome])];
 mostra(`<h2 class="t">Impostazioni</h2>
  <p class="muto">Il gioco funziona anche in silenzio. Ogni suono si accende e si regola da solo.</p>
  ${canale("musica","Musica","Brani tranquilli liberi da diritti, scaricati solo quando la accendi."+(a.traccia&&a.autore?" Ora: "+esc(a.traccia)+" di "+esc(a.autore)+".":""))}
  <div class="azioni">${mus.map(([k,t])=>`<button class="btn alt sm" type="button" data-mus="${k}" aria-pressed="${c.musica&&c.musica.modo===k}">${t}</button>`).join("")}<button class="btn alt sm" type="button" id="upBtn">Una tua canzone</button><input type="file" id="upFile" accept="audio/*" hidden></div>
  ${canale("ambiente","Ambiente","Vento, mare, galline di giorno e grilli di notte.")}
  ${canale("effetti","Effetti","Timer, sfrigolio, piccoli suoni dei pulsanti.")}
  ${canale("voce","Voce della nonna",a.voceDisponibile?"Legge il fumetto con la voce italiana del dispositivo. La voce registrata non è ancora attiva.":"Questo dispositivo non ha una voce italiana: resta il fumetto.")}
  <h3 class="s">Grafica</h3>
  <div class="azioni">${[["auto","Automatica"],["piena","Piena"],["leggera","Leggera"]].map(([k,t])=>`<button class="btn alt sm" type="button" data-q="${k}" aria-pressed="${PREF.qualita===k}">${t}</button>`).join("")}</div>
  <p class="muto">Ora: ${QUALITA==="piena"?"piena (ombre e modelli 3D)":"leggera (meno effetti, consuma meno batteria)"}. Il cambio vale dal prossimo avvio del gioco.</p>
  <h3 class="s">Movimento</h3>
  <div class="azioni">${[["auto","Come il dispositivo"],["ridotto","Ridotto"],["normale","Normale"]].map(([k,t])=>`<button class="btn alt sm" type="button" data-m="${k}" aria-pressed="${PREF.movimento===k}">${t}</button>`).join("")}</div>
  <p class="muto">Anche questo vale dal prossimo avvio del gioco.</p>
  <h3 class="s">La masseria oggi</h3>
  <p class="x">${esc(NOMI_STAGIONE[S.stagione])}, ${esc(NOMI_TEMPO[S.tempo])}${S.festa?", "+esc(S.festa.nome):""}. <span class="muto">Il tempo è inventato dal gioco, non è il meteo vero.</span></p>
  ${S.redazione?`<h3 class="s">Redazione</h3><p class="x"><a class="btn alt sm" href="redazione.html">Apri la redazione del ricettario</a></p>`:""}
  <h3 class="s">Crediti</h3><p class="muto">Grafica 3D: three.js (MIT). Modelli 3D low poly creati con Meshy. Musica: «Seaside Village» e «Bossa Town» di Karate Studios, «Quiet Village» di Holizna, «A Place I Call Home» di Tsorthan Grove, tutti in pubblico dominio (CC0) da OpenGameArt.org; due tarantelle d'epoca, «Tarantella calabrese» (Alessandro Verrecchia e Frank Di Meo, 1923) e «Tarantella con zampogna» (Michele Lentine e Antonio Papariello, 1917), dischi Victor in pubblico dominio, dalla Library of Congress, National Jukebox. Ricette dalle fonti indicate in ogni scheda.</p>`,
 p=>{p.querySelectorAll(".interr").forEach(b=>b.onclick=()=>{const k=b.dataset.k,on=b.getAttribute("aria-checked")!=="true";Suoni.imposta(k,{on});b.setAttribute("aria-checked",on);if(k==="voce"&&on)Nonna.say("Eccomi, ora mi senti?");aggiornaAudioChip()});
  p.querySelectorAll("[data-vol]").forEach(r=>r.oninput=()=>Suoni.imposta(r.dataset.vol,{vol:+r.value}));
  p.querySelectorAll("[data-mus]").forEach(b=>b.onclick=()=>{Suoni.imposta("musica",{on:true,modo:b.dataset.mus});vImpostazioni();aggiornaAudioChip()});
  p.querySelector("#upBtn").onclick=()=>p.querySelector("#upFile").click();
  p.querySelector("#upFile").onchange=e=>{const f=e.target.files[0];if(f){Suoni.caricaFile(f);aggiornaAudioChip();vImpostazioni()}};
  // la scelta si segna sul posto (la pagina non torna in cima) e l'avvertenza «dal prossimo avvio» sta già scritta sotto i tasti
  const segnaScelta=b=>b.parentNode.querySelectorAll("button").forEach(x=>x.setAttribute("aria-pressed",x===b));
  p.querySelectorAll("[data-q]").forEach(b=>b.onclick=()=>{PREF.qualita=b.dataset.q;salvaPref();segnaScelta(b)});
  p.querySelectorAll("[data-m]").forEach(b=>b.onclick=()=>{PREF.movimento=b.dataset.m;salvaPref();segnaScelta(b)})})}
function aggiornaAudioChip(){if(!window.Suoni)return;const a=Suoni.stato(),c=a.canali;const n=["musica","ambiente","effetti","voce"].filter(k=>c[k].on).length;
 const mt=c.musica.on&&a.traccia?a.traccia:n?"Suoni":"Silenzio";$("#mtxt").textContent=mt;
 // il nome letto comincia con il testo che si vede (WCAG 2.5.3, come il chip fase)
 $("#btnAudio").setAttribute("aria-label",mt+": suoni e voce")}
$("#btnAudio").onclick=()=>apri("impostazioni");
if(window.Suoni)Suoni.suCambio(()=>aggiornaAudioChip()); // il brano cambia da solo (fine pezzo, ora del giorno)

/* =========================================================
   CHIEDI ALLA NONNA (IA del portale, con le schede del ricettario come contesto)
   Le risposte dell'IA sono etichettate come tali (trasparenza, AI Act art. 50 [DA VERIFICARE legale]).
   ========================================================= */
const IA={on:false,busy:false};
async function iaInit(){if(PUBLIC)return;try{const d=await fetch("chiedi.php",{credentials:"same-origin"}).then(r=>r.json());IA.on=!!(d.ok&&d.attiva&&S.csrf)}catch(e){}}
function etichetta(ia){const w=$("#who");w.classList.toggle("ia",!!ia);w.innerHTML=ia?'Nonna Ninetta <span class="tag">risposta scritta dall\'IA</span>':"Nonna Ninetta"}
/** senza IA la nonna risponde solo con quello che c'è nel ricettario */
function offline(q){q=q.toLowerCase();
 let r=S.ricette.find(x=>q.includes(x.slug.split("-")[0])||q.includes(x.titolo.toLowerCase().split(" ")[0])||(x.titolo_dialetto&&q.includes(x.titolo_dialetto.toLowerCase())))||(S.vista!=="casa"?rec():null);
 if(/^(ciao|buongiorno|buonasera|salve)/.test(q))return"Ciao! Siediti, scegli una ricetta e cuciniamo.";
 if(r){
  if(/ingredient|serve|servono|spesa|comprare/.test(q))return`Per ${r.titolo} servono: ${(r.ingredienti||[]).map(i=>i.nome.toLowerCase()).join(", ")}. Le dosi sono nella scheda.`;
  if(/tempo|quanto ci|ore|minuti|durata/.test(q))return`${r.titolo}: ${fmtT(minuti(r))||"il tempo non è indicato"}${r.tempo_attesa?", più "+fmtT(r.tempo_attesa)+" di attesa":""}.`;
  if(/storia|origine|tradizion|quando|festa/.test(q))return r.storia||r.origine||DIALOGHI.nonVerificato;
  if(/fonte|dove l'hai|chi lo dice|verific/.test(q))return`Per ${r.titolo} ho ${(r.fonti||[]).length} fonti, sono in fondo alla scheda. ${r.verifica||""}`;
  if(S.vista==="cucina"&&r===rec()){const p=(r.passi||[])[S.passo];if(p)return p.nota||p.testo}}
 return DIALOGHI.nonVerificato}
$("#chat").onsubmit=async e=>{e.preventDefault();const inp=$("#q"),q=inp.value.trim();if(!q||IA.busy)return;inp.value="";inp.blur();Nonna.attivita();
 if(!IA.on){etichetta(false);Nonna.say(offline(q),{stato:"Interazione",perche:"domanda senza IA"});return}
 IA.busy=true;$("#send").disabled=true;Nonna.vai("Interazione","domanda");Nonna.pensa();
 try{const r=await fetch("chiedi.php",{method:"POST",credentials:"same-origin",headers:{"Content-Type":"application/json","X-CSRF-Token":S.csrf},
   body:JSON.stringify({domanda:q,slug:S.vista==="casa"||S.vista==="archivio"?"":(S.slug||""),contesto:S.vista==="cucina"&&rec()?`Sta cucinando, passo ${S.passo+1}.`:"",storia:S.chat.slice(-8)})});
  const d=await r.json().catch(()=>({ok:false}));
  if(d.ok&&d.testo){S.chat.push({role:"user",content:q},{role:"assistant",content:d.testo});etichetta(true);Nonna.say(d.testo,{stato:"Interazione",perche:"risposta IA"})}
  else{if([401,403,503].includes(r.status))IA.on=false;etichetta(false);Nonna.say((r.status===429?"Piano piano, mi gira la testa! ":"")+offline(q),{stato:"Interazione"})}}
 catch(err){etichetta(false);Nonna.say(DIALOGHI.senzaRete+" "+offline(q),{stato:"Interazione"})}
 finally{IA.busy=false;$("#send").disabled=false}};
document.addEventListener("nonna:stato",e=>{if(e.detail.a!=="Interazione")etichetta(false)});

/* =========================================================
   FUMETTO, PANNELLO, SCHERMO INTERO
   Blocco 6 (D-84). Telefono: foglio dal basso che si trascina e si ferma in tre punti (linea, metà, tutto schermo);
   un tocco sulla maniglia cambia stato come prima. Tablet e PC (da 600 px di larghezza): pannello a destra che si
   allarga dal bordo sinistro, misura ricordata in «nn-larghezza». «Solo nonna» chiude il pannello e inquadra la nonna.
   Il fumetto sta sopra la scena vicino alla testa della nonna (mondo.js dice dove con ctx.suTesta).
   ========================================================= */
Nonna.elementi({bubble:$("#bubble"),say:$("#say"),pg:$("#pg"),letto:$("#sayLetto")});
// il tocco sul fumetto (anche sul tasto trasparente «avanti», che da tastiera si attiva con Invio e Spazio) fa andare avanti la nonna
$("#bubble").onclick=()=>Nonna.salta();
const SH=$("#sheet"),GRIP=$("#grip"),BARRA=SH.querySelector(".barra"),BORDO=$("#bordo");
// la stessa soglia è in stile.css (@media (min-width:600px)): da qui in su il pannello sta a destra
const LARGO=matchMedia("(min-width:600px)");
// telefono girato (pannello a destra ma lo schermo è basso): il campo «Chiedi alla nonna» sta dietro il tasto «Chiedi»
const CORTO=matchMedia("(min-width:600px) and (max-height:499px)");
// il tocco sulla maniglia alterna metà e tutto schermo; da «linea» apre a metà. Per chiudere: trascinare, «Solo nonna», Esc (D-103)
const STATI_PANNELLO={pieno:"ridotto",ridotto:"pieno",linea:"ridotto"},ORDINE=["linea","ridotto","pieno"],
 NOMI_PANNELLO={pieno:"Pannello a tutto schermo: tocca per ridurlo a metà",ridotto:"Pannello a metà: tocca per aprirlo a tutto schermo",linea:"Pannello chiuso: tocca per aprirlo a metà"};
/** avvisa mondo.js (centro della vista) e il fumetto che il pannello ha cambiato misura; per tutta la durata
    dell'animazione dell'altezza, un avviso a fotogramma */
let seguiFino=0;
function avvisaPannello(){dispatchEvent(new Event("nn:pannello"))}
function seguiPannello(ms){const t=performance.now()+ms,giro=!seguiFino||seguiFino<performance.now();seguiFino=Math.max(seguiFino,t);
 if(giro){const f=()=>{avvisaPannello();if(performance.now()<seguiFino)requestAnimationFrame(f);else seguiFino=0};requestAnimationFrame(f)}}
function statoPannello(st,o){if(!(st in STATI_PANNELLO))st="ridotto";const largo=LARGO.matches;
 SH.dataset.stato=st;GRIP.setAttribute("aria-expanded",st!=="linea");GRIP.setAttribute("aria-label",NOMI_PANNELLO[st]);
 // su tablet e PC il pannello chiuso sparisce: lo riapre «Ricette» in alto; sul telefono resta la barra
 $("#riapri").hidden=!(largo&&st==="linea");$("#solonna").hidden=st==="linea";
 try{localStorage.setItem("nn-pannello",st)}catch(e){}
 // il mondo si ferma solo quando il pannello copre davvero tutto (telefono, pieno)
 if(W&&W.pausa)W.pausa(st==="pieno"&&!largo);
 posaFumetto();seguiPannello(o&&o.subito?0:360)}
GRIP.onclick=()=>{if(DR.appena)return;statoPannello(STATI_PANNELLO[SH.dataset.stato||"ridotto"])};
GRIP.onkeydown=e=>{const k=ORDINE.indexOf(SH.dataset.stato);
 if(e.key==="ArrowUp"&&k<2){e.preventDefault();statoPannello(ORDINE[k+1])}else if(e.key==="ArrowDown"&&k>0){e.preventDefault();statoPannello(ORDINE[k-1])}};
// «Chiedi»: sul telefono apre il pannello pieno con il campo pronto; su tablet e PC il campo è sempre in vista
function chiediAperto(a){SH.classList.toggle("chiede",!!a);$("#chiedi").setAttribute("aria-expanded",!!a)}
$("#chiedi").onclick=()=>{
 if(CORTO.matches){const a=!SH.classList.contains("chiede");chiediAperto(a);if(a)$("#q").focus();return}
 statoPannello(LARGO.matches?(SH.dataset.stato==="linea"?"ridotto":SH.dataset.stato):"pieno");$("#q").focus()};
// spedita la domanda, nel telefono girato il campo si richiude (la risposta è nel fumetto)
$("#chat").addEventListener("submit",()=>{if(CORTO.matches)chiediAperto(false)});
CORTO.addEventListener("change",()=>chiediAperto(false));
// Esc: prima chiude il campo «Chiedi»; poi il pannello va a «linea» (come «Solo nonna», senza spostare la camera)
addEventListener("keydown",e=>{if(e.key!=="Escape"||e.defaultPrevented||e.ctrlKey||e.altKey||e.metaKey)return;
 if(e.target.type==="search"&&e.target.value)return; // Esc svuota la ricerca: lascio fare al browser
 // col fuoco nel campo «Chiedi alla nonna»: telefono girato → il campo si chiude (e il fuoco torna al tasto); altrove Esc toglie solo il fuoco, il pannello resta
 if(e.target.id==="q"){if(SH.classList.contains("chiede")){chiediAperto(false);$("#chiedi").focus()}else e.target.blur();return}
 if(SH.classList.contains("chiede")){chiediAperto(false);$("#chiedi").focus();return}
 if(SH.dataset.stato==="linea")return;
 statoPannello("linea");if(LARGO.matches)$("#riapri").focus();else GRIP.focus()});
$("#solonna").onclick=()=>{statoPannello("linea");if(W&&W.inquadra)W.inquadra();Nonna.attivita();if(LARGO.matches)$("#riapri").focus()};
$("#riapri").onclick=()=>{statoPannello("ridotto");P().focus({preventScroll:true})};

/* --- telefono: la barra in cima al foglio si trascina con il dito. Sotto i 6 px è un tocco (maniglia, schede) --- */
const DR={id:null,y0:0,h0:0,mosso:false,punti:[],appena:false};
function altezzaLinea(){const cs=getComputedStyle(SH);return BARRA.offsetHeight+parseFloat(cs.paddingTop)+parseFloat(cs.paddingBottom)}
function misuraBarra(){if(!LARGO.matches)SH.style.setProperty("--h-barra",BARRA.offsetHeight+"px")}
BARRA.addEventListener("pointerdown",e=>{if(LARGO.matches||e.button>0||DR.id!==null)return;
 DR.id=e.pointerId;DR.y0=e.clientY;DR.h0=SH.getBoundingClientRect().height;DR.mosso=false;DR.punti=[[e.timeStamp,e.clientY]]});
BARRA.addEventListener("pointermove",e=>{if(e.pointerId!==DR.id)return;const dy=e.clientY-DR.y0;
 if(!DR.mosso){if(Math.abs(dy)<6)return;DR.mosso=true;try{BARRA.setPointerCapture(e.pointerId)}catch(_){}SH.classList.add("trascina")}
 const min=altezzaLinea(),max=innerHeight;SH.style.height=Math.max(min,Math.min(max,DR.h0-dy))+"px";
 DR.punti.push([e.timeStamp,e.clientY]);while(DR.punti.length>2&&e.timeStamp-DR.punti[0][0]>100)DR.punti.shift();
 avvisaPannello()});
function lascia(e){if(e.pointerId!==DR.id)return;DR.id=null;if(!DR.mosso)return;
 // dove si ferma: con uno scatto veloce va al punto dopo nella direzione del dito, se no al punto più vicino
 const h=SH.getBoundingClientRect().height,p0=DR.punti[0],dt=Math.max(1,e.timeStamp-p0[0]),v=(p0[1]-e.clientY)/dt; // px/ms, + verso l'alto
 const punti=[altezzaLinea(),Math.max(260,innerHeight*.5),innerHeight];let k=0;
 punti.forEach((q,i)=>{if(Math.abs(q-h)<Math.abs(punti[k]-h))k=i});
 if(Math.abs(v)>.45){const su=v>0;k=su?punti.findIndex(q=>q>h+4):punti.length-1-[...punti].reverse().findIndex(q=>q<h-4);if(k<0||k>=punti.length)k=su?2:0}
 SH.classList.remove("trascina");SH.style.height="";statoPannello(ORDINE[k]);
 // il «click» che segue la fine del trascinamento non deve aprire una scheda né cambiare stato con la maniglia
 DR.appena=true;setTimeout(()=>DR.appena=false,80)}
BARRA.addEventListener("pointerup",lascia);BARRA.addEventListener("pointercancel",lascia);
BARRA.addEventListener("click",e=>{if(DR.appena){e.stopPropagation();e.preventDefault()}},true);

/* --- tablet e PC: il bordo sinistro del pannello si trascina (o si sposta con le frecce) --- */
function limitiLargo(){return[300,Math.round(Math.max(300,Math.min(960,innerWidth*.65)))]}
function larghezza(px,salva){const[a,b]=limitiLargo();px=Math.round(Math.max(a,Math.min(b,+px||380)));
 SH.style.setProperty("--largo",px+"px");BORDO.setAttribute("aria-valuemin",a);BORDO.setAttribute("aria-valuemax",b);BORDO.setAttribute("aria-valuenow",px);
 BORDO.setAttribute("aria-valuetext",px+" pixel");if(salva)try{localStorage.setItem("nn-larghezza",px)}catch(e){}
 avvisaPannello();posaFumetto()}
const larghezzaSalvata=()=>{try{return+localStorage.getItem("nn-larghezza")||380}catch(e){return 380}};
const DB={id:null,x0:0,w0:0};
BORDO.addEventListener("pointerdown",e=>{if(!LARGO.matches||e.button>0)return;e.preventDefault();DB.id=e.pointerId;DB.x0=e.clientX;DB.w0=SH.getBoundingClientRect().width;
 try{BORDO.setPointerCapture(e.pointerId)}catch(_){}SH.classList.add("trascina")});
BORDO.addEventListener("pointermove",e=>{if(e.pointerId===DB.id)larghezza(DB.w0+DB.x0-e.clientX)});
const lasciaBordo=e=>{if(e.pointerId!==DB.id)return;DB.id=null;SH.classList.remove("trascina");larghezza(SH.getBoundingClientRect().width,true)};
BORDO.addEventListener("pointerup",lasciaBordo);BORDO.addEventListener("pointercancel",lasciaBordo);
BORDO.onkeydown=e=>{const w=SH.getBoundingClientRect().width,[a,b]=limitiLargo();
 const n={ArrowLeft:w+24,ArrowRight:w-24,Home:a,End:b}[e.key];if(n!==undefined){e.preventDefault();larghezza(n,true)}};

/* --- il fumetto della nonna: vicino alla testa, in alto se la testa non si vede, dentro il foglio a schermo intero --- */
const FU={el:$("#fumetto"),b:$("#bubble"),posto:"",x:0,y:0,w:0,h:0,tx:0,ty:0,ok:false,lim:null,zT:0,n:0,mw:0};
new ResizeObserver(()=>{FU.w=FU.el.offsetWidth;FU.h=FU.el.offsetHeight;posaFumetto()}).observe(FU.el);
/** la parte di schermo dove il fumetto può stare: sotto la barra in alto, fuori dal pannello */
function limitiFumetto(){const hud=$("#hud").getBoundingClientRect(),l={l:8,r:innerWidth-8,t:Math.max(8,hud.bottom+6),b:innerHeight-8};
 if(SH.getClientRects().length){const r=SH.getBoundingClientRect();if(LARGO.matches)l.r=r.left-10;else l.b=r.top-10}
 return l}
addEventListener("nn:pannello",()=>{FU.lim=null;posaFumetto()});addEventListener("resize",()=>{FU.lim=null;misuraBarra();posaFumetto()});
/** dove mondo.js vede ora il punto sopra la testa (pixel dello schermo); arriva a ogni fotogramma */
function suTesta(x,y,ok){FU.tx=x;FU.ty=y;FU.ok=ok;if(++FU.n%30===0)FU.lim=null;posaFumetto(true)} // la barra in alto cambia testo: ogni tanto la rimisuro
function posaFumetto(passo){const st=SH.dataset.stato,lim=FU.lim||(FU.lim=limitiFumetto());
 let posto=!LARGO.matches&&st==="pieno"?"dentro":"alto";
 if(posto==="alto"&&W&&FU.ok&&FU.ty>lim.t+FU.h*.5&&FU.ty<lim.b&&FU.tx>lim.l&&FU.tx<lim.r)posto="testa";
 if(posto!==FU.posto){
  // a schermo intero il fumetto entra nel foglio, sopra le ricette (come prima); altrimenti sta sopra la scena
  if(posto==="dentro")SH.insertBefore(FU.el,P());else if(FU.posto==="dentro"||!FU.posto)SH.parentNode.insertBefore(FU.el,SH);
  FU.el.dataset.posto=posto;FU.posto=posto;FU.w=FU.el.offsetWidth;FU.h=FU.el.offsetHeight;passo=false}
 if(posto==="dentro"){FU.el.style.transform="";FU.el.style.maxWidth="";FU.mw=0;return}
 // non più largo della parte libera (tablet stretto con il pannello aperto); al cambio il ResizeObserver lo rimisura
 const mw=Math.max(160,Math.min(360,Math.floor(lim.r-lim.l)));if(mw!==FU.mw){FU.mw=mw;FU.el.style.maxWidth=mw+"px"}
 const w=FU.w,h=FU.h,maxX=Math.max(lim.l,lim.r-w);let x,y;
 if(posto==="testa"){x=Math.max(lim.l,Math.min(maxX,FU.tx-w/2));y=Math.max(lim.t,Math.min(lim.b-h,FU.ty-h-12))}
 else{x=Math.max(lim.l,Math.min(maxX,(lim.l+lim.r-w)/2));y=lim.t}
 // segue la testa con un po' di morbidezza; i salti grandi (cambio di posto, camera che gira) vanno subito
 if(passo&&Math.abs(x-FU.x)<160&&Math.abs(y-FU.y)<160){x=FU.x+(x-FU.x)*(CALMO?1:.35);y=FU.y+(y-FU.y)*(CALMO?1:.35)}
 FU.x=x;FU.y=y;FU.el.style.transform=`translate3d(${x.toFixed(1)}px,${y.toFixed(1)}px,0)`;
 if(posto==="testa")FU.el.style.setProperty("--coda",Math.max(18,Math.min(w-18,FU.tx-x)).toFixed(0)+"px")}
// dopo 7 secondi di silenzio il fumetto sopra la scena sparisce, per lasciare la nonna in vista; torna quando parla
function parla(){clearTimeout(FU.zT);const c=!!($("#say").textContent||"").trim()||FU.b.classList.contains("thinking");FU.el.classList.toggle("zitta",!c);
 if(c)FU.zT=setTimeout(function spegni(){if(FU.b.classList.contains("thinking")||FU.b.contains(document.activeElement)||Nonna.staParlando())return FU.zT=setTimeout(spegni,1500);FU.el.classList.add("zitta")},7000)}
new MutationObserver(parla).observe($("#say"),{childList:true,characterData:true,subtree:true});
new MutationObserver(parla).observe(FU.b,{attributes:true,attributeFilter:["class"]});
LARGO.addEventListener("change",()=>{larghezza(larghezzaSalvata());misuraBarra();statoPannello(SH.dataset.stato,{subito:true})});
larghezza(larghezzaSalvata());misuraBarra();parla();
statoPannello((()=>{try{const v=localStorage.getItem("nn-pannello");return v==="pieno"?"ridotto":(v in STATI_PANNELLO?v:"ridotto")}catch(e){return"ridotto"}})(),{subito:true});
const FS={el:document.documentElement,btn:$("#fs"),veil:$("#veil")};
FS.can=!!(FS.el.requestFullscreen||FS.el.webkitRequestFullscreen);
FS.is=()=>!!(document.fullscreenElement||document.webkitFullscreenElement);
FS.enter=()=>{const f=FS.el.requestFullscreen||FS.el.webkitRequestFullscreen;try{const p=f.call(FS.el,{navigationUI:"hide"});if(p&&p.catch)p.catch(()=>{})}catch(e){}};
FS.exit=()=>{const f=document.exitFullscreen||document.webkitExitFullscreen;try{f.call(document)}catch(e){}};
if(FS.can){FS.btn.hidden=false;FS.btn.onclick=e=>{e.stopPropagation();FS.is()?FS.exit():FS.enter()};
 for(const ev of["fullscreenchange","webkitfullscreenchange"])document.addEventListener(ev,()=>document.body.classList.toggle("fs",FS.is()))}
if(PUBLIC&&FS.can){FS.veil.hidden=false;FS.veil.onclick=()=>{FS.veil.hidden=true;FS.enter()}}
if(!PUBLIC)$("#home").hidden=false;
addEventListener("keydown",e=>{if((e.key==="f"||e.key==="F")&&FS.can&&!/INPUT|SELECT|TEXTAREA/.test(e.target.tagName))FS.is()?FS.exit():FS.enter()});
// i suoni accesi in passato ripartono al primo gesto (regola dei browser); ogni gesto sveglia la nonna
document.addEventListener("pointerdown",()=>{window.Suoni&&Suoni.sblocca();Nonna.attivita()},{once:false,passive:true});

/* =========================================================
   AVVIO
   ========================================================= */
async function avvia(){
 const meteo=$("#meteo");meteo.textContent=NOMI_STAGIONE[S.stagione]+" · "+NOMI_TEMPO[S.tempo];
 if(window.Mondo){try{W=Mondo.avvia({qualita:QUALITA,calmo:CALMO,modelli:"assets/models/",
  ambiente:{stagione:S.stagione,tempo:S.tempo,festa:null},
  tick:dt=>Nonna.tick(dt),staParlando:()=>Nonna.staParlando(),boccaAperta:()=>Nonna.boccaAperta(),inCucina:()=>S.vista==="cucina",
  toccoNonna:()=>Nonna.tocco(),suGiro:k=>Nonna.suGiro(k),suTesta,
  hud:h=>{hudFase(h);$("#pdot").style.background=h.fase==="notte"?"#9fb4ff":h.fase==="giorno"?"#f4c20d":"#f07b45";window.Suoni&&Suoni.mondo({fase:h.fase,tempo:S.tempo})},
  ogniTanto:()=>{}})}catch(e){W=null}}
 if(!W){const l=$("#load");if(l){l.innerHTML="La masseria 3D non si apre su questo dispositivo.<small>Il ricettario funziona lo stesso.</small>";setTimeout(()=>l.classList.add("gone"),2500)}}
 if(W){$("#phase").onclick=()=>W.avanzaFase();if(CALMO)W.giro(false)}
 Nonna.collega(W,{});
 await sessione();
 await caricaRicettario();
 if(W)W.imposta({stagione:S.stagione,tempo:S.tempo,festa:festaMondo(OGGI,S.festa)});
 $("#meteo").textContent=NOMI_STAGIONE[S.stagione]+" · "+NOMI_TEMPO[S.tempo];
 await caricaMio();
 iaInit();
 aggiornaAudioChip();
 daIndirizzo();
 if(S.vista!=="ricetta")Nonna.saluto({stagione:S.stagione,tempo:S.tempo==="sereno"?null:S.tempo,festa:S.festa})}
// il chip della fase: «Giorno · 13:50» (nel telefono basta questo); il vento sta in #pvento (si vede da 600 px in su) e tutto, con stagione e
// tempo, nel nome per il lettore di schermo e nel title. Il nome comincia col testo che si vede, «Giorno · 13:50» (WCAG 2.5.3: chi
// comanda a voce dice quello che legge); si riscrive solo quando cambia qualcosa
let hudChiave="";
function hudFase(h){const t=`${h.nome} · ${h.ora}`,v=` · ${h.vento}`,P1=$("#pnome"),P2=$("#pvento");
 if(P1.textContent!==t)P1.textContent=t;if(P2.textContent!==v)P2.textContent=v;
 const k=h.nome+"|"+h.ora+"|"+h.vento;if(k!==hudChiave){hudChiave=k;
  const d=`${t}${v}. Fai passare il tempo. ${NOMI_STAGIONE[S.stagione]}, ${NOMI_TEMPO[S.tempo]}.`;
  $("#phase").setAttribute("aria-label",d);$("#phase").title=d}}
// per le prove automatiche: lo stato in sola lettura
window.NinettaProva={stato:()=>({vista:S.vista,slug:S.slug,ricette:S.ricette.length,account:S.account,nonna:Nonna.stato(),qualita:QUALITA,stagione:S.stagione,tempo:S.tempo,festa:S.festa&&S.festa.chiave}),storia:()=>Nonna.storia()};
avvia();
})();
