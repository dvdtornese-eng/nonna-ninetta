/* =========================================================
   NONNA NINETTA — il personaggio: macchina a stati e fumetto (dossier 6.1–6.4)
   Stati: AttivitaQuotidiana · SalutoContestuale · Cucina · Spiegazione · Interazione · Riposo
   - Il saluto dell'arrivo non interrompe quello che sta facendo: guarda chi gioca e parla, ma non molla il lavoro.
   - Se la si tocca saluta; se la si tocca di nuovo va in un altro luogo (vedi tocco()).
   - Quando si cucina segue i passi; quando si chiacchiera risponde; se nessuno la cerca va a riposare.
   - Il fumetto mostra due righe alla volta; la voce (se accesa) legge lo stesso testo.
   Dipende da: window.DIALOGHI (frasi), window.Suoni (voce, facoltativa), il mondo W (facoltativo).
   ========================================================= */
(function(){"use strict";
const STATI=["AttivitaQuotidiana","SalutoContestuale","Cucina","Spiegazione","Interazione","Riposo"];
// da quale stato si può andare in quale: tutto il resto viene rifiutato (e annotato per le prove)
const PASSAGGI={
 AttivitaQuotidiana:["SalutoContestuale","Cucina","Spiegazione","Interazione","Riposo"],
 SalutoContestuale:["AttivitaQuotidiana","Cucina","Spiegazione","Interazione"],
 Cucina:["Spiegazione","Interazione","AttivitaQuotidiana"],
 Spiegazione:["Cucina","AttivitaQuotidiana","Interazione","Spiegazione"],
 Interazione:["AttivitaQuotidiana","Cucina","Spiegazione","Interazione"],
 Riposo:["SalutoContestuale","AttivitaQuotidiana","Cucina","Interazione","Spiegazione"]
};
const RIPOSO_DOPO=180; // secondi senza nessun tocco prima che la nonna vada a sedersi
const reduce=matchMedia("(prefers-reduced-motion: reduce)").matches;
const caso=a=>a[Math.floor(Math.random()*a.length)];

const N={stato:"AttivitaQuotidiana",base:"AttivitaQuotidiana",storia:[],W:null,el:{},fermo:0,ultimaGiro:-999,t:0};
function vai(s,perche){
 if(!STATI.includes(s))return false;
 if(s!==N.stato&&!PASSAGGI[N.stato].includes(s)){N.storia.push({da:N.stato,a:s,rifiutato:true,perche});return false}
 const da=N.stato;N.stato=s;N.storia.push({da,a:s,perche:perche||""});if(N.storia.length>60)N.storia.shift();
 const W=N.W;
 if(W){if(s==="Cucina"){N.base="Cucina";W.giro(false)}
  else if(s==="AttivitaQuotidiana"){N.base="AttivitaQuotidiana";W.giro(true)}
  else if(s==="Riposo"){W.giro(false);W.goTo("belvedere","wait")}}
 document.dispatchEvent(new CustomEvent("nonna:stato",{detail:{da,a:s}}));
 return true}
// finito di parlare si torna allo stato di base (giro o cucina)
function torna(){if(N.stato==="Spiegazione"||N.stato==="Interazione"||N.stato==="SalutoContestuale")vai(N.base,"ha finito di parlare")}

/* ---------- fumetto a pagine (due righe), sincronizzato con la bocca ---------- */
const SP={q:[],cur:"",shown:0,typing:false,hold:0,total:0,idx:0,onDone:null};
function pezzi(txt){const out=[];
 for(const s of String(txt).replace(/\s+/g," ").trim().split(/(?<=[.!?])\s+/)){let rest=s;
  while(rest.length>84){let cut=rest.lastIndexOf(", ",80);if(cut<30)cut=rest.lastIndexOf(" ",80);if(cut<1)cut=80;out.push(rest.slice(0,cut+1).trim());rest=rest.slice(cut+1).trim()}
  if(rest)out.push(rest)}
 return out}
function say(txt,o){o=o||{};if(!txt)return;
 if(o.stato)vai(o.stato,o.perche);
 SP.q=pezzi(txt);SP.total=SP.q.length;SP.idx=0;SP.onDone=o.dopo||null;N.el.bubble&&N.el.bubble.classList.remove("thinking");
 if(window.Suoni)Suoni.parla(txt);
 N.W&&N.W.lookCam();prossimo()}
function prossimo(){
 if(!SP.q.length){SP.typing=false;SP.hold=0;const f=SP.onDone;SP.onDone=null;if(N.el.pg)N.el.pg.textContent="";torna();f&&f();return}
 SP.cur=SP.q.shift();SP.idx++;if(N.el.letto)N.el.letto.textContent=SP.cur; // il lettore di schermo legge la frase intera, non le lettere che compaiono
SP.shown=reduce?SP.cur.length:0;SP.typing=true;if(N.el.pg)N.el.pg.textContent=SP.total>1?SP.idx+"/"+SP.total:""}
function tick(dt){N.t+=dt;N.fermo+=dt;
 if(SP.typing){SP.shown+=dt*36;N.el.say.textContent=SP.cur.slice(0,Math.floor(SP.shown));
  if(SP.shown>=SP.cur.length){SP.typing=false;SP.hold=1.3+SP.cur.length*.04;N.el.say.textContent=SP.cur}}
 else if(SP.hold>0){SP.hold-=dt;if(SP.hold<=0&&window.Suoni&&Suoni.parlando()&&SP.q.length===0)SP.hold=.2;else if(SP.hold<=0)prossimo()}
 // nessuno la cerca da un po': va a sedersi al belvedere
 if(N.fermo>RIPOSO_DOPO&&N.stato==="AttivitaQuotidiana"&&!staParlando()){say(caso(DIALOGHI.riposo),{stato:"Riposo",perche:"nessun tocco da "+RIPOSO_DOPO+" s"})}}
const staParlando=()=>SP.typing||(SP.hold>0&&SP.q.length>0);
function salta(){if(SP.typing){SP.shown=SP.cur.length}else prossimo()}
function pensa(testo){SP.q=[];SP.typing=false;SP.hold=0;N.el.say.textContent=testo||"Fammi pensare";if(N.el.letto)N.el.letto.textContent=testo||"Fammi pensare";if(N.el.pg)N.el.pg.textContent="";N.el.bubble.classList.add("thinking")}

/* ---------- comportamenti ---------- */
function fascia(h){return h>=5&&h<12?"mattina":h>=12&&h<18?"pomeriggio":h>=18&&h<23?"sera":"notte"}
/** saluto contestuale: ora, stagione, tempo, festa. I fatti sulla festa vengono dal ricettario. */
function saluto(c){c=c||{};const D=DIALOGHI;const parti=[caso(D.saluti[fascia(c.ora==null?new Date().getHours():c.ora)])];
 if(c.festa&&c.festa.nome){const r=(c.festa.ricette||[]);parti.push(r.length?`Oggi è ${c.festa.nome}. Nel ricettario c'è ${r.map(x=>x.titolo).join(" e ")}, che le fonti legano a questa festa.`:`Oggi è ${c.festa.nome}.`)}
 else if(c.tempo&&D.tempo[c.tempo])parti.push(D.tempo[c.tempo]);
 else if(c.stagione&&D.stagioni[c.stagione])parti.push(D.stagioni[c.stagione]);
 // non interrompe: la nonna resta dov'è e continua il suo lavoro
 say(parti.join(" "),{stato:"SalutoContestuale",perche:"arrivo"})}
function suGiro(k){if(N.stato!=="AttivitaQuotidiana"||staParlando())return;if(N.t-N.ultimaGiro<45||Math.random()<.5)return;N.ultimaGiro=N.t;
 setTimeout(()=>{if(N.stato==="AttivitaQuotidiana"&&!staParlando()){const f=DIALOGHI.giro[k];f&&say(caso(f))}},3500)}
function attivita(){const eraRiposo=N.stato==="Riposo";N.fermo=0;
 if(eraRiposo){say(caso(DIALOGHI.sveglia),{stato:"SalutoContestuale",perche:"svegliata"});return true}return false}
/* Il tocco sulla nonna. La prima volta saluta: lascia un momento quello che fa (o alza la mano mentre cammina) e dice
   una parola. Se la si tocca di nuovo entro poco, lascia il lavoro e va in un altro luogo della masseria (o, se stava
   camminando, cambia strada). Mentre si cucina saluta soltanto: non lascia la ricetta a metà. */
const SECONDO_TOCCO=40; // secondi entro cui un altro tocco vale «vai da un'altra parte»
let toccoT=-999;
function tocco(){if(attivita())return;const W=N.W;
 if(W&&W.cambia&&N.base==="AttivitaQuotidiana"&&N.t-toccoT<SECONDO_TOCCO){const k=W.cambia();
  if(k){toccoT=-999;const f=(DIALOGHI.vado&&DIALOGHI.vado[k])||DIALOGHI.giro[k];say(caso(f||DIALOGHI.tocco),{stato:"Interazione",perche:"secondo tocco: va verso "+k});return}}
 toccoT=N.t;if(W)W.saluta?W.saluta():W.cheer();say(caso(DIALOGHI.tocco),{stato:"Interazione",perche:"toccata"})}

window.Nonna={STATI,PASSAGGI,vai,say,tick,salta,pensa,saluto,suGiro,attivita,tocco,staParlando,
 boccaAperta:()=>SP.typing||(window.Suoni&&Suoni.parlando()),
 stato:()=>N.stato,storia:()=>N.storia.slice(),
 collega(W,el){N.W=W;Object.assign(N.el,el);if(W)W.giro(N.base==="AttivitaQuotidiana")},
 elementi(el){Object.assign(N.el,el)}};
})();
