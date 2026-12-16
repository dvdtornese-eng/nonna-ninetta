/* =========================================================
   NONNA NINETTA — audio a quattro canali indipendenti (dossier 8.8)
   musica · ambiente · effetti · voce della nonna
   - Il gioco funziona senza audio: niente parte da solo, la musica non si avvia al primo tocco.
   - Ogni canale ha acceso/spento e volume suoi, salvati in questo dispositivo (localStorage "ninetta-audio").
   - Musica: brani veri in pubblico dominio (CC0), file MP3 in musica/ (fonti e licenze in musica/CREDITS.md).
     Si scaricano solo quando la musica è accesa, uno alla volta.
   - Ambiente ed effetti sono suonati dal browser (WebAudio), senza file e senza servizi esterni.
   - Voce: oggi la sintesi vocale del browser (gratuita, italiana se il dispositivo la ha).
     L'architettura prevede un fornitore remoto (TTS a pagamento) ma NON è collegato: vedi Suoni.voce.fornitori.
   ========================================================= */
(function(){"use strict";
const CHIAVE="ninetta-audio";
const BASE={musica:{on:false,vol:.6,modo:"auto"},ambiente:{on:false,vol:.5},effetti:{on:true,vol:.6},voce:{on:false,vol:1,fornitore:"browser",velocita:.95}};
let P;try{P=JSON.parse(localStorage.getItem(CHIAVE)||"null")}catch(e){P=null}
P=Object.assign({},JSON.parse(JSON.stringify(BASE)),P||{});
for(const k of Object.keys(BASE))P[k]=Object.assign({},BASE[k],P[k]||{});
const salva=()=>{try{localStorage.setItem(CHIAVE,JSON.stringify(P))}catch(e){}};
const ascolta=[];const avvisa=()=>ascolta.forEach(f=>{try{f(stato())}catch(e){}});
// la stessa versione di audio.js (?v=) va sui file musicali, così un brano cambiato non resta nella cache
const VER=(()=>{try{return new URL(document.currentScript.src).searchParams.get("v")||""}catch(e){return""}})();

/* ---------- contesto WebAudio: nasce solo dopo un gesto di chi gioca ---------- */
const A={ctx:null,master:null,bus:{},noise:null};
// il browser lascia partire l'audio solo dopo un gesto: creare o riprendere il contesto senza (come fa il primo
// pointerdown di un tocco, che non conta) riempie la console di «AudioContext was not allowed to start»
const gesto=()=>!navigator.userActivation||navigator.userActivation.isActive;
function apri(){
 if(A.ctx){if(A.ctx.state==="suspended"&&gesto())A.ctx.resume();return true}
 if(!gesto())return false;
 const C=window.AudioContext||window.webkitAudioContext;if(!C)return false;
 const c=A.ctx=new C();A.master=c.createGain();const comp=c.createDynamicsCompressor();A.master.connect(comp);comp.connect(c.destination);
 for(const k of["musica","ambiente","effetti"]){const g=c.createGain();g.gain.value=P[k].on?P[k].vol:0;g.connect(A.master);A.bus[k]=g}
 const nb=c.createBuffer(1,c.sampleRate*2,c.sampleRate),nd=nb.getChannelData(0);for(let i=0;i<nd.length;i++)nd[i]=Math.random()*2-1;A.noise=nb;
 return true}
function livello(k){
 if(k==="musica"&&!A.ctx){const el=MU.el[MU.att];if(el&&el.src!==SILENZIO)el.volume=P.musica.on?P.musica.vol:0;return}
 if(!A.ctx||!A.bus[k])return;const v=P[k].on?P[k].vol*(k==="musica"?.8:1):0;A.bus[k].gain.setTargetAtTime(v,A.ctx.currentTime,.08)}
function env(g,t,a,peak,dec){g.gain.setValueAtTime(0.0001,t);g.gain.exponentialRampToValueAtTime(peak,t+a);g.gain.exponentialRampToValueAtTime(0.0001,t+a+dec)}

/* =========================================================
   MUSICA: brani chill, liberi da diritti (CC0), che seguono l'ora del giorno
   - "auto": all'alba e di giorno i brani del mare, al tramonto e di notte quelli lenti. Il cambio d'ora non taglia
     un brano a metà: si aspetta che finisca e il successivo è quello dell'ora nuova.
   - Un brano scelto a mano gira in tondo. "file": una canzone di chi gioca, che resta nel browser.
   - I file passano da fetch → Blob → blob:, perché il cancello del sito non serve le richieste a pezzi (Range)
     e Safari senza quelle non suona un file da un indirizzo normale. La CSP ammette media-src blob:.
   - Due lettori fissi, sbloccati al primo gesto con un attimo di silenzio (regola di iOS: play() fuori da un gesto
     funziona solo su un lettore già avviato da un gesto), passano per WebAudio: volume e dissolvenze vanno anche su iPhone.
   ========================================================= */
const BRANI={
 mare:{nome:"Seaside Village",autore:"Karate Studios",file:"musica/seaside-village.mp3",fasi:["alba","giorno"]},
 bossa:{nome:"Bossa Town",autore:"Karate Studios",file:"musica/bossa-town.mp3",fasi:["giorno"]},
 villaggio:{nome:"Quiet Village",autore:"Holizna",file:"musica/quiet-village.mp3",fasi:["alba","tramonto","notte"]},
 casa:{nome:"A Place I Call Home",autore:"Tsorthan Grove",file:"musica/a-place-i-call-home.mp3",fasi:["tramonto","notte"]},
 calabrese:{nome:"Tarantella calabrese (1923)",autore:"Alessandro Verrecchia e Frank Di Meo",file:"musica/tarantella-calabrese-1923.mp3",fasi:["giorno","tramonto"]},
 zampogna:{nome:"Tarantella con zampogna (1917)",autore:"Michele Lentine e Antonio Papariello",file:"musica/tarantella-zampogna-1917.mp3",fasi:["giorno","tramonto"]}
};
// una scelta salvata che non esiste più (i brani generati di prima, o "la tua canzone" che non sopravvive al ricaricamento) torna su "auto"
if(P.musica.modo!=="auto"&&!BRANI[P.musica.modo])P.musica.modo="auto";
const MU={el:[null,null],g:[null,null],att:0,cur:null,tok:0,fase:"giorno",fileUrl:null,sbloccato:false,blob:{}};
let SILENZIO=null;
function silenzio(){if(SILENZIO)return SILENZIO;const n=800,b=new ArrayBuffer(44+n*2),d=new DataView(b),w=(o,s)=>{for(let i=0;i<s.length;i++)d.setUint8(o+i,s.charCodeAt(i))};
 w(0,"RIFF");d.setUint32(4,36+n*2,true);w(8,"WAVE");w(12,"fmt ");d.setUint32(16,16,true);d.setUint16(20,1,true);d.setUint16(22,1,true);
 d.setUint32(24,8000,true);d.setUint32(28,16000,true);d.setUint16(32,2,true);d.setUint16(34,16,true);w(36,"data");d.setUint32(40,n*2,true);
 return SILENZIO=URL.createObjectURL(new Blob([b],{type:"audio/wav"}))}
function lettore(i){if(MU.el[i])return MU.el[i];const el=new Audio();el.preload="auto";
 if(A.ctx){try{const s=A.ctx.createMediaElementSource(el),g=A.ctx.createGain();g.gain.value=0;s.connect(g);g.connect(A.bus.musica);MU.g[i]=g}catch(e){MU.g[i]=null}}
 el.addEventListener("ended",()=>{if(i===MU.att&&P.musica.on)suona(prossimo())});
 return MU.el[i]=el}
// va chiamata dentro un gesto (tocco, clic, tasto): dopo, i due lettori possono partire anche più tardi
function sbloccaLettori(){if(MU.sbloccato)return;MU.sbloccato=true;
 for(const i of[0,1]){const el=lettore(i);if(el.src)continue;el.src=silenzio();const p=el.play();
  if(p)p.then(()=>{if(el.src===SILENZIO)el.pause()}).catch(()=>{MU.sbloccato=false})}}
function urlBrano(k){if(!MU.blob[k])MU.blob[k]=fetch(BRANI[k].file+(VER?"?v="+encodeURIComponent(VER):""),{credentials:"same-origin"})
 .then(r=>{if(!r.ok)throw new Error("HTTP "+r.status);return r.blob()}).then(b=>URL.createObjectURL(b)).catch(e=>{delete MU.blob[k];throw e});
 return MU.blob[k]}
const fasePer=f=>Object.values(BRANI).some(b=>b.fasi.includes(f))?f:"giorno";
function listaFase(){const f=fasePer(MU.fase),l=Object.keys(BRANI).filter(k=>BRANI[k].fasi.includes(f));return l.length?l:Object.keys(BRANI)}
// il brano da suonare adesso; "nuovo" ignora quello in corso
function scelta(nuovo){const m=P.musica.modo;if(m==="file"&&MU.fileUrl)return"file";if(BRANI[m])return m;
 const l=listaFase();if(!nuovo&&l.includes(MU.cur))return MU.cur;return l[Math.floor(Math.random()*l.length)]}
function prossimo(){const m=P.musica.modo;if(m==="file"&&MU.fileUrl)return"file";if(BRANI[m])return m;
 const l=listaFase(),i=l.indexOf(MU.cur);return l[(i+1)%l.length]}
function volume(i,v,poiFerma){const el=MU.el[i],g=MU.g[i];if(!el)return;
 if(g&&A.ctx){g.gain.cancelScheduledValues(A.ctx.currentTime);g.gain.setTargetAtTime(v,A.ctx.currentTime,v?.5:.4)}
 else el.volume=v?P.musica.vol:0;
 if(poiFerma){if(!g)el.pause();else setTimeout(()=>{if(i!==MU.att||!MU.cur)el.pause()},2600)}}
function suona(k){if(!k)return;const tok=++MU.tok;MU.cur=k;avvisa();
 const fonte=k==="file"?Promise.resolve(MU.fileUrl):urlBrano(k);
 fonte.then(u=>{if(tok!==MU.tok||!P.musica.on)return;
  const vecchio=MU.att,nuovo=1-vecchio,el=lettore(nuovo);
  el.loop=k==="file"||!!BRANI[P.musica.modo];
  if(el.src!==u)el.src=u;try{el.currentTime=0}catch(e){}
  MU.att=nuovo;volume(nuovo,1);volume(vecchio,0,true);
  const p=el.play();if(p)p.catch(()=>{if(tok===MU.tok){MU.cur=null;avvisa()}}); // bloccato: riparte al prossimo tocco
 }).catch(()=>{if(tok===MU.tok){MU.cur=null;avvisa()}})}
function musicaAvvia(){apri();livello("musica");sbloccaLettori();
 const el=MU.el[MU.att];if(MU.cur&&el&&!el.paused&&el.src!==SILENZIO)return; // sta già suonando: niente da fare
 suona(scelta())}
function musicaFerma(){++MU.tok;MU.cur=null;volume(MU.att,0,true)}

/* =========================================================
   AMBIENTE: vento, mare, galline di giorno, grilli di notte (procedurale, leggero)
   ========================================================= */
const AM={nodi:null,fase:"giorno",tempo:"sereno",vento:.5,iv:null};
function ambienteAvvia(){if(!apri())return;livello("ambiente");if(AM.nodi)return;const c=A.ctx,b=A.bus.ambiente;
 const sorg=()=>{const s=c.createBufferSource();s.buffer=A.noise;s.loop=true;s.start(0,Math.random()*1.5);return s};
 // mare: rumore basso con onda lenta
 const mare=sorg(),mlp=c.createBiquadFilter(),mg=c.createGain(),lfo=c.createOscillator(),lg=c.createGain();
 mlp.type="lowpass";mlp.frequency.value=420;mg.gain.value=.16;lfo.frequency.value=.11;lg.gain.value=.09;lfo.connect(lg);lg.connect(mg.gain);mare.connect(mlp);mlp.connect(mg);mg.connect(b);lfo.start();
 // vento: rumore a banda che respira
 const vento=sorg(),vbp=c.createBiquadFilter(),vg=c.createGain(),l2=c.createOscillator(),l2g=c.createGain();
 vbp.type="bandpass";vbp.frequency.value=700;vbp.Q.value=.6;vg.gain.value=.05;l2.frequency.value=.07;l2g.gain.value=260;l2.connect(l2g);l2g.connect(vbp.frequency);vento.connect(vbp);vbp.connect(vg);vg.connect(b);l2.start();
 // pioggia: rumore alto, acceso solo quando piove
 const pio=sorg(),php=c.createBiquadFilter(),pg=c.createGain();php.type="highpass";php.frequency.value=2500;pg.gain.value=0;pio.connect(php);php.connect(pg);pg.connect(b);
 AM.nodi={vg,pg,mg};aggiornaAmbiente();
 ambienteIntervallo(!document.hidden)}
// grilli e galline: un colpo ogni 900 ms, solo mentre la scheda si vede (nascosta, l'intervallo si ferma)
function ambienteColpo(){if(!P.ambiente.on||!A.ctx)return;const t=A.ctx.currentTime;
 if(AM.fase==="notte"){if(Math.random()<.5)grillo(t)}else if(AM.tempo!=="pioggia"&&Math.random()<.12)gallina(t)}
function ambienteIntervallo(si){clearInterval(AM.iv);AM.iv=si?setInterval(ambienteColpo,900):null}
function aggiornaAmbiente(){if(!AM.nodi||!A.ctx)return;const t=A.ctx.currentTime;
 AM.nodi.vg.gain.setTargetAtTime(.025+AM.vento*.07,t,1);AM.nodi.pg.gain.setTargetAtTime(AM.tempo==="pioggia"?.09:0,t,1.5)}
function gallina(t){const c=A.ctx;for(let i=0;i<2+Math.floor(Math.random()*3);i++){const o=c.createOscillator(),g=c.createGain(),tt=t+i*.16;o.type="sawtooth";
 o.frequency.setValueAtTime(620+Math.random()*120,tt);o.frequency.exponentialRampToValueAtTime(380,tt+.09);const f=c.createBiquadFilter();f.type="bandpass";f.frequency.value=900;
 o.connect(f);f.connect(g);g.connect(A.bus.ambiente);env(g,tt,.01,.05,.1);o.start(tt);o.stop(tt+.15)}}
function grillo(t){const c=A.ctx;for(let i=0;i<3;i++){const o=c.createOscillator(),g=c.createGain(),tt=t+i*.07;o.frequency.value=4300+Math.random()*200;o.connect(g);g.connect(A.bus.ambiente);env(g,tt,.005,.012,.04);o.start(tt);o.stop(tt+.06)}}
function ambienteFerma(){/* il bus va a zero; i nodi restano pronti e non costano quasi nulla */}

/* =========================================================
   EFFETTI: timer, sfrigolio, tocco, pagina, festa
   ========================================================= */
function effetto(nome){if(!P.effetti.on||!apri())return;const c=A.ctx,t=c.currentTime,b=A.bus.effetti;
 const tono=(f,a,d,v,tipo,dt)=>{const o=c.createOscillator(),g=c.createGain();o.type=tipo||"sine";o.frequency.value=f;o.connect(g);g.connect(b);env(g,t+(dt||0),a,v,d);o.start(t+(dt||0));o.stop(t+(dt||0)+a+d+.05)};
 if(nome==="timer"){[0,.35,.7].forEach(dt=>{tono(1318,.005,.6,.25,"sine",dt);tono(2637,.005,.3,.06,"sine",dt)})}
 else if(nome==="tocco")tono(880,.003,.08,.08,"triangle");
 else if(nome==="pagina")tono(520,.003,.06,.05,"triangle");
 else if(nome==="festa"){[0,.12,.24,.36].forEach((dt,i)=>tono([523,659,784,1047][i],.005,.35,.12,"triangle",dt))}
 else if(nome==="sfrigolio"){const s=c.createBufferSource();s.buffer=A.noise;const f=c.createBiquadFilter(),g=c.createGain();f.type="highpass";f.frequency.value=3000;s.connect(f);f.connect(g);g.connect(b);
  g.gain.setValueAtTime(.0001,t);g.gain.exponentialRampToValueAtTime(.12,t+.2);g.gain.exponentialRampToValueAtTime(.0001,t+2.2);s.start(t,0,2.3)}}

/* =========================================================
   VOCE DELLA NONNA
   Fornitore "browser": speechSynthesis, voce italiana del dispositivo. Gratuito, qualità variabile.
   Fornitore "remoto": predisposto per un servizio TTS (ElevenLabs, Google…) chiamato dal server,
   mai dal browser con una chiave. NON è attivo: costa e richiede la decisione di Davide (decisioni aperte D-07).
   Se la voce non c'è o è spenta, resta il testo nel fumetto: niente si perde.
   ========================================================= */
const VO={voce:null,parlando:false};
function scegliVoce(){if(!("speechSynthesis" in window))return null;const vs=speechSynthesis.getVoices().filter(v=>/^it(-|_|$)/i.test(v.lang));
 VO.voce=vs.find(v=>/female|donna|alice|federica|elsa|isabella/i.test(v.name))||vs[0]||null;return VO.voce}
if("speechSynthesis" in window){scegliVoce();speechSynthesis.onvoiceschanged=scegliVoce}
const fornitori={
 browser:{nome:"Voce del dispositivo",disponibile:()=>"speechSynthesis" in window&&!!(VO.voce||scegliVoce()),
  parla(testo,fine){const u=new SpeechSynthesisUtterance(testo);u.lang="it-IT";if(VO.voce)u.voice=VO.voce;u.rate=P.voce.velocita;u.pitch=1.05;u.volume=P.voce.vol;
   u.onend=u.onerror=()=>{VO.parlando=false;fine&&fine()};VO.parlando=true;speechSynthesis.cancel();speechSynthesis.speak(u)},
  zitto(){try{speechSynthesis.cancel()}catch(e){}VO.parlando=false}},
 remoto:{nome:"Voce registrata (non attiva)",disponibile:()=>false,
  // contratto previsto: POST voce.php {testo} → audio/mpeg; il server tiene la chiave, il browser non la vede mai
  parla(testo,fine){fine&&fine()},zitto(){}}
};
function parla(testo,fine){if(!P.voce.on){fine&&fine();return false}const f=fornitori[P.voce.fornitore]||fornitori.browser;
 if(!f.disponibile()){fine&&fine();return false}f.parla(String(testo).replace(/[«»"]/g,""),fine);return true}
function zitto(){Object.values(fornitori).forEach(f=>f.zitto())}

/* ---------- API ---------- */
function stato(){const k=P.musica.on?MU.cur:null;
 return{canali:JSON.parse(JSON.stringify(P)),traccia:k==="file"?"La tua canzone":BRANI[k]?BRANI[k].nome:P.musica.on?"Musica":"",autore:BRANI[k]?BRANI[k].autore:"",
 voceDisponibile:fornitori.browser.disponibile(),fornitori:Object.entries(fornitori).map(([k,f])=>({k,nome:f.nome,disponibile:f.disponibile()})),file:!!MU.fileUrl}}
function imposta(canale,o){if(!P[canale])return;Object.assign(P[canale],o||{});salva();
 if(canale==="musica"){if(!P.musica.on)musicaFerma();else if(o&&o.modo){apri();livello("musica");sbloccaLettori();suona(scelta(true))}else musicaAvvia();livello("musica")}
 else if(canale==="ambiente"){if(P.ambiente.on)ambienteAvvia();livello("ambiente")}
 else if(canale==="effetti"){livello("effetti")}
 else if(canale==="voce"){if(!P.voce.on)zitto()}
 avvisa()}
window.Suoni={BRANI,stato,imposta,effetto,parla,zitto,
 parlando:()=>VO.parlando,
 suCambio:f=>ascolta.push(f),
 // il mondo dice l'ora e il tempo: la musica automatica e l'ambiente li seguono
 // (la musica automatica cambia brano a fine pezzo, senza tagliarlo)
 mondo(o){if(o.fase)MU.fase=AM.fase=o.fase;if(o.tempo)AM.tempo=o.tempo;if(o.vento!=null)AM.vento=o.vento;aggiornaAmbiente()},
 caricaFile(f){const vecchio=MU.fileUrl;MU.fileUrl=URL.createObjectURL(f);if(vecchio)setTimeout(()=>URL.revokeObjectURL(vecchio),4000);imposta("musica",{on:true,modo:"file"})},
 // dopo un ricaricamento i canali accesi ripartono solo al primo gesto (regola dei browser)
 sblocca(){if(!gesto())return;if(P.musica.on||P.ambiente.on||P.effetti.on){apri();if(P.musica.on)musicaAvvia();if(P.ambiente.on)ambienteAvvia();["musica","ambiente","effetti"].forEach(livello)}}
};
/* Scheda nascosta (altra scheda, schermo spento, app in secondo piano): niente deve suonare né consumare. Si sospende il
   contesto WebAudio, si mettono in pausa i due lettori della musica e la voce, si ferma l'intervallo dell'ambiente; al
   ritorno riparte solo ciò che girava prima di nascondersi (una musica spenta a mano resta spenta). */
const SOSPESO={ctx:false,mu:[false,false],voce:false};
document.addEventListener("visibilitychange",()=>{
 if(document.hidden){
  if(A.ctx&&A.ctx.state==="running"){SOSPESO.ctx=true;A.ctx.suspend().catch(()=>{})}
  for(const i of[0,1]){const el=MU.el[i];if(el&&!el.paused&&el.src!==SILENZIO){SOSPESO.mu[i]=true;el.pause()}}
  if(VO.parlando&&"speechSynthesis" in window){SOSPESO.voce=true;try{speechSynthesis.pause()}catch(e){}}
  ambienteIntervallo(false)}
 else{
  if(SOSPESO.ctx&&A.ctx){A.ctx.resume().catch(()=>{})}
  for(const i of[0,1]){const el=MU.el[i];if(SOSPESO.mu[i]&&el&&P.musica.on){const p=el.play();if(p)p.catch(()=>{})}}
  if(SOSPESO.voce&&"speechSynthesis" in window){try{speechSynthesis.resume()}catch(e){}}
  SOSPESO.ctx=false;SOSPESO.mu=[false,false];SOSPESO.voce=false;
  if(AM.nodi)ambienteIntervallo(true)}});
// Sul telefono il primo tocco (pointerdown, in gioco.js) non conta ancora come gesto per l'audio: lo sono il clic e
// il tasto, e la fine di un tocco o di un trascinamento (pointerup, touchend: girare la scena col dito basta). Qui si
// riprova anche con quelli; sblocca() non fa niente se tutto suona già e parte solo con un gesto vero (userActivation).
for(const t of["click","keydown","pointerup","touchend"])document.addEventListener(t,()=>{if(P.musica.on||P.ambiente.on)window.Suoni.sblocca()},{capture:true,passive:true});
})();
