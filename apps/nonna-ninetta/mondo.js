/* =========================================================
   NONNA NINETTA — il mondo 3D della masseria
   Il mondo è la masseria vera di Davide: le case vengono dal suo GLB Meshy; terreno, suoli, muretti, scogliera,
   piante, pozzo e animali sono rifatti da zero con gli script di app-sorgenti/nonna-ninetta-3d (LEGGIMI.md).
   Qui li monto: suoli e intonaco nello shader (onBeforeCompile), piante e uliveti ripetuti (instancing), animali
   con ossa e AnimationMixer, riflessi del cielo (PMREM) sui materiali lucidi. Dentro casa ci sono gli interni arredati
   (cucina, sala, cantina), un secondo GLB fatto in Blender con mobili CC0 di Poly Haven e gli accessori
   Meshy di Davide. La nonna entra e esce dal portale del cortile: il passaggio è una dissolvenza.
   three.js r149 (globale THREE, file locali, niente CDN). Questo file disegna e anima il mondo e basta:
   non conosce ricette, audio o testi. Parla col gioco (gioco.js) attraverso l'oggetto ctx:
     ctx.qualita      "piena" | "leggera" (ombre, antialias, GLB più leggeri, fotogrammi)
     ctx.calmo        true = movimento ridotto (animali fermi)
     ctx.tick(dt)     ogni fotogramma (fumetti, voce)
     ctx.staParlando() / ctx.boccaAperta() / ctx.inCucina()
     ctx.toccoNonna() quando si tocca la nonna
     ctx.suGiro(k)    la nonna è partita verso la postazione k durante il giro quotidiano
     ctx.hud({...})   fase del giorno, ora e vento per la barra in alto
     ctx.ogniTanto()  ogni ~2 secondi (musica che segue l'ora)
     ctx.suTesta(x,y,ok) a ogni fotogramma: dove sta sullo schermo il punto sopra la testa (per il fumetto)
     ctx.modelli      cartella dei modelli GLB (default "assets/models/")
   Restituisce W: goTo, cheer, boost, lookCam, phaseKey, phaseName, imposta, avanzaFase,
   pausa, qualita, stazioni, giro, stazione, inquadra, salta.
   Le stagioni, il tempo e le feste cambiano luci e oggetti, non duplicano il mondo (dossier 8.6).
   ========================================================= */
(function(){"use strict";
const $=s=>document.querySelector(s);
// stessa versione dei link in index.html (?v=…): la aggiungo anche a GLB e mappa delle altezze, così dopo una
// pubblicazione il browser non tiene i modelli vecchi (la nonna ha lo stesso nome file ma clip nuove)
const VER=(((document.currentScript&&document.currentScript.src)||"").match(/[?&]v=[^&#]+/)||[""])[0].replace(/^&/,"?");
function rng(seed){let s=seed;return()=>{s=(s*16807)%2147483647;return(s-1)/2147483646}}
window.Mondo={avvia(ctx){
ctx=Object.assign({inCucina:()=>false,staParlando:()=>false,boccaAperta:()=>false},ctx||{});
if(!window.THREE){const l=$("#load");if(l)l.innerHTML="Non riesco a caricare la grafica 3D.<small>Il ricettario funziona lo stesso: apri l'archivio.</small>";return null}
const Q=ctx.qualita==="leggera"?"leggera":"piena",leggera=Q==="leggera";
THREE.ColorManagement.legacyMode=false;
const V3=THREE.Vector3,col=c=>new THREE.Color(c);
const canvas=$("#c");
const renderer=new THREE.WebGLRenderer({canvas,antialias:!leggera,powerPreference:leggera?"low-power":"high-performance"});
// sul telefono (tocco e lato corto sotto i 700 px) in piena il tetto è 1,5: con 1,75 e l'antialiasing i pixel da riempire
// sono un terzo di più e a occhio non si nota; tablet e PC restano a 1,75
const TELEFONO=matchMedia("(pointer:coarse)").matches&&Math.min(screen.width,screen.height)<700;
renderer.setPixelRatio(leggera?1:Math.min(devicePixelRatio,TELEFONO?1.5:1.75));
renderer.outputEncoding=THREE.sRGBEncoding;renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.05;
renderer.shadowMap.enabled=!leggera;renderer.shadowMap.type=THREE.PCFSoftShadowMap;renderer.shadowMap.autoUpdate=false;   // lo decide passo(), a ogni fotogramma
const scene=new THREE.Scene();scene.fog=new THREE.Fog(0xbfd8e8,60,620);
const camera=new THREE.PerspectiveCamera(48,1,.1,2000);camera.position.set(40,30,60);
// fuori (masseria, campagna, mare, animali) e dentro (interni) non si vedono mai insieme: si accende solo quello dove sta la nonna
const FUORI=new THREE.Group();scene.add(FUORI);
const INT_Y=-200;const INT=new THREE.Group();INT.position.set(0,INT_Y,0);INT.visible=false;scene.add(INT);

/* ---- texture procedurali: solo per la campagna intorno alla masseria e per la nonna disegnata di riserva ---- */
function tex(w,h,draw,rep){const c=document.createElement("canvas");c.width=w;c.height=h;draw(c.getContext("2d"),w,h);const t=new THREE.CanvasTexture(c);t.encoding=THREE.sRGBEncoding;t.anisotropy=4;if(rep){t.wrapS=t.wrapT=THREE.RepeatWrapping;t.repeat.set(rep[0],rep[1])}return t}
const R0=rng(5);
function speck(g,w,h,n,cols,smin,smax){for(let i=0;i<n;i++){g.fillStyle=cols[i%cols.length];g.globalAlpha=.15+R0()*.35;const s=smin+R0()*(smax-smin);g.fillRect(R0()*w,R0()*h,s,s)}g.globalAlpha=1}
const tRock=tex(256,256,(g,w,h)=>{g.fillStyle="#d9ccb0";g.fillRect(0,0,w,h);speck(g,w,h,4000,["#b8a988","#efe4cc","#9a8b6c"],1,5);g.strokeStyle="rgba(110,95,70,.45)";for(let i=0;i<40;i++){g.beginPath();g.moveTo(R0()*w,R0()*h);g.lineTo(R0()*w,R0()*h);g.stroke()}},[40,1]);
const tApron=tex(128,128,(g,w,h)=>{g.fillStyle="#f6f2ea";g.fillRect(0,0,w,h);for(let y=8;y<h;y+=24)for(let x=(y/24%2)*12+6;x<w;x+=24){g.fillStyle="#2f6f96";for(let k=0;k<5;k++){g.beginPath();g.arc(x+Math.cos(k*1.26)*3.5,y+Math.sin(k*1.26)*3.5,2.6,0,7);g.fill()}g.fillStyle="#f2c94c";g.beginPath();g.arc(x,y,1.6,0,7);g.fill()}},[2,2]);

/* ---- materiali ---- */
const M=(o)=>new THREE.MeshStandardMaterial(Object.assign({roughness:.9,metalness:0},o));
const mat={rock:M({map:tRock}),dark:M({color:0x1d1a17}),red:M({color:0xc23a1e,roughness:.5}),
 lucina:new THREE.MeshBasicMaterial({color:0xffd27a})};
function mesh(geo,m,x,y,z,parent,o){const me=new THREE.Mesh(geo,m);me.position.set(x||0,y||0,z||0);if(!o||o.cast!==false)me.castShadow=true;me.receiveShadow=true;(parent||scene).add(me);return me}
const box=(w,h,d)=>new THREE.BoxGeometry(w,h,d);

/* ---- luci ---- */
const hemi=new THREE.HemisphereLight(0xbfd8ff,0x8a6a40,.6);scene.add(hemi);
const sun=new THREE.DirectionalLight(0xfff1dc,2);sun.castShadow=true;sun.shadow.mapSize.set(leggera?512:2048,leggera?512:2048);
Object.assign(sun.shadow.camera,{left:-22,right:22,top:22,bottom:-22,near:1,far:180});sun.shadow.bias=-.0006;sun.shadow.normalBias=.04;scene.add(sun,sun.target);
// lanterna sul portale del cortile: si accende al tramonto
const lanterna=new THREE.PointLight(0xffb36b,0,14,1.6);lanterna.position.set(12.3,3.2,-6.4);FUORI.add(lanterna);
// luci di casa: le posizioni vengono dagli Empty «L_*» degli interni, queste sono quelle di partenza
const LUCI_INT={fuoco:[0xff8a3a,1.5,7,1.6,[0,.8,-2]],cucina:[0xffd9a8,1.1,12,1.4,[0,3,0]],sala:[0xffd9a8,1.05,11,1.4,[6.7,2.9,-.3]],
 cantina:[0xffb070,.95,9,1.5,[-6.3,2.7,0]],porta:[0xfff3e0,.8,6,1.6,[0,2.2,2.2]]};
const LI={};for(const k in LUCI_INT){const[c,i,d,dec,p]=LUCI_INT[k];const l=new THREE.PointLight(c,i,d,dec);l.position.set(p[0],p[1],p[2]);l.userData.base=i;INT.add(l);LI[k]=l}

/* ---- cielo ---- */
const skyU={top:{value:col(0x3d7fd0)},hor:{value:col(0xbfdcf0)},sunCol:{value:col(0xfff0c8)},sunDir:{value:new V3(0,1,0)},sunVis:{value:1},moonDir:{value:new V3(0,-1,0)},night:{value:0},
 nubeL:{value:col(0xffffff)},nubeO:{value:col(0xb8c4d0)},uCop:{value:.38},uDeriva:{value:new THREE.Vector2(0,0)}};
// nuvole: un velo di rumore frattale proiettato su un piano alto e fatto scorrere dal vento (niente oggetti in scena);
// il lato verso il sole è più chiaro, verso l'orizzonte si stringono e sfumano nella foschia, che fa sparire la riga del mare
const sky=new THREE.Mesh(new THREE.SphereGeometry(900,32,16),new THREE.ShaderMaterial({uniforms:skyU,side:THREE.BackSide,depthWrite:false,fog:false,
 vertexShader:"varying vec3 vD;void main(){vD=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}",
 fragmentShader:"uniform vec3 top,hor,sunCol,sunDir,moonDir,nubeL,nubeO;uniform float sunVis,night,uCop;uniform vec2 uDeriva;varying vec3 vD;"+
 "float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}"+
 "float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1.,0.)),f.x),mix(h2(i+vec2(0.,1.)),h2(i+vec2(1.,1.)),f.x),f.y);}"+
 "float fbm(vec2 p){float s=0.,a=.5;for(int i=0;i<"+(leggera?4:5)+";i++){s+=a*vn(p);p=p*2.07+vec2(3.1,1.7);a*=.5;}return s;}"+
 "void main(){vec3 d=normalize(vD);float h=clamp(d.y,0.,1.);vec3 c=mix(hor,top,pow(h,.5));if(d.y<0.)c=hor;float s=max(dot(d,sunDir),0.);float cop=0.;"+
 "if(d.y>.004){vec2 q=d.xz/(d.y+.09)*.85+uDeriva;float n=fbm(q);cop=smoothstep(1.-uCop,1.18-uCop,n)*smoothstep(.004,.16,d.y);"+
 "float lu=clamp((n-fbm(q+normalize(sunDir.xz+1e-4)*.3))*3.5+.55,0.,1.);vec3 nc=mix(nubeO,nubeL,lu)+sunCol*pow(s,5.)*.3*sunVis;c=mix(c,nc,cop*.94);}"+
 "c=mix(c,hor,exp(-max(d.y,0.)*8.)*.6);"+
 "c+=sunCol*(pow(s,900.)*6.*(1.-cop)+pow(s,10.)*.45+pow(s,2.)*.08)*sunVis;float m=max(dot(d,moonDir),0.);c+=vec3(.7,.75,.9)*(pow(m,2500.)*3.*(1.-cop)+pow(m,40.)*.15)*night;"+
 "gl_FragColor=vec4(c,1.);gl_FragColor=linearToOutputTexel(gl_FragColor);}"}));
sky.renderOrder=-10;scene.add(sky);
/* riflessi: un cielo semplice (azzurro in alto, chiaro all'orizzonte, terra sotto) filtrato una volta con PMREM, solo
   per i materiali lucidi (rame, ferro, acqua, mare): gli altri restano come sono. La forza segue il giorno. */
const RIFL={tex:null,mat:[]};
function riflessiCielo(){const g=new THREE.SphereGeometry(10,32,16),c=[],p=g.attributes.position,top=col(0x5f96d8),hor=col(0xd9e6ef),ter=col(0x7a6a52),t=new THREE.Color();
 for(let i=0;i<p.count;i++){const y=p.getY(i)/10;if(y>=0)t.copy(hor).lerp(top,Math.pow(y,.6));else t.copy(hor).lerp(ter,Math.min(1,-y*4));c.push(t.r,t.g,t.b)}
 g.setAttribute("color",new THREE.Float32BufferAttribute(c,3));
 const es=new THREE.Scene();es.add(new THREE.Mesh(g,new THREE.MeshBasicMaterial({vertexColors:true,side:THREE.BackSide})));
 try{const pm=new THREE.PMREMGenerator(renderer);RIFL.tex=pm.fromScene(es,0).texture;pm.dispose()}catch(e){}g.dispose()}
riflessiCielo();
function riflette(m,k){if(!RIFL.tex||!m)return;m.envMap=RIFL.tex;m.userData.rifl=k;m.envMapIntensity=k;m.needsUpdate=true;RIFL.mat.push(m)}
const starGeo=new THREE.BufferGeometry(),sp=[];for(let i=0;i<1200;i++){const u=R0()*2*Math.PI,v=Math.acos(R0()*.95);sp.push(Math.sin(v)*Math.cos(u)*850,Math.cos(v)*850,Math.sin(v)*Math.sin(u)*850)}
starGeo.setAttribute("position",new THREE.Float32BufferAttribute(sp,3));
const starMat=new THREE.PointsMaterial({color:0xffffff,size:1.6,sizeAttenuation:false,transparent:true,opacity:0,fog:false,depthWrite:false});
const stars=new THREE.Points(starGeo,starMat);sky.add(stars);
const sunDisc=new THREE.Mesh(new THREE.SphereGeometry(16,24,12),new THREE.MeshBasicMaterial({color:0xfff2c4,fog:false}));scene.add(sunDisc);
const moon=new THREE.Mesh(new THREE.SphereGeometry(9,24,12),new THREE.MeshBasicMaterial({color:0xe9edf6,fog:false}));scene.add(moon);

/* ---- nuvole: stanno nel cielo (vedi skyU), quante dipende dal tempo (imposta) ---- */
const COPERTURA={sereno:.36,nuvoloso:.62,pioggia:.86},nubeT=new THREE.Color();

/* =========================================================
   LA MASSERIA DI DAVIDE E LA CAMPAGNA INTORNO
   Il GLB è un plastico (terra tagliata ai bordi, mare a sud). Lo porto a scala reale (×50, il pozzo
   è stato riportato in scala in Blender) con l'origine al pozzo; intorno metto campagna e mare
   alla stessa quota, così i bordi del plastico non si vedono.
   ========================================================= */
const MAS={S:50,pos:new V3(4,3.9,-2.5),x0:-31.75,x1:39.75,z0:-50.5,z1:45.5,costa:35,pronto:false};
const TERRA_Y=.12,MARE_Y=-2.85;
/* ---- il suolo: un solo materiale per il terreno della masseria e per la campagna intorno ----
   Quattro suoli disegnati da zero (app-sorgenti/nonna-ninetta-3d/tessiture.py): terra rossa, prato, chianche, sterrato.
   Ogni immagine ha il colore in RGB e l'altezza in A: dove due suoli si incontrano vince il più alto (le pietre della
   terra rossa spuntano nel prato, l'erba cresce tra le chianche). Quale suolo e dove lo dice «suolo-miscela» (R terra,
   G prato, B chianche, il resto sterrato), disegnata sulla pianta della masseria; fuori dal plastico la campagna è terra
   rossa e prato a chiazze grandi. Le coordinate sono quelle del mondo: niente UV, nessuna cucitura tra terreno e campagna. */
const tl=new THREE.TextureLoader(),SUOLO_DIR=(ctx.modelli||"assets/models/");
function tx(nome,srgb,ripeti){return new Promise(ok=>{const t=tl.load(SUOLO_DIR+nome+VER,()=>ok(t),undefined,()=>ok(t));
 if(srgb)t.encoding=THREE.sRGBEncoding;if(ripeti){t.wrapS=t.wrapT=THREE.RepeatWrapping;t.anisotropy=leggera?2:8}else{t.flipY=false}})}
const SU={uS0:{value:null},uS1:{value:null},uS2:{value:null},uS3:{value:null},uN01:{value:null},uN23:{value:null},uMis:{value:null},uCol:{value:null},
 uRett:{value:new THREE.Vector4(-31.75,-50.5,1/71.5,1/96)},uScala:{value:new THREE.Vector4(1/2.5,1/2.2,1/3,1/2.2)},uVerde:{value:0},uPom:{value:1}};
const suoloPronto=Promise.all([
 ...[0,1,2,3].map(i=>tx((leggera?"suolo-l":"suolo-")+i+".webp",true,true).then(t=>SU["uS"+i].value=t)),
 ...(leggera?[]:[["uN01","suolo-n01.webp"],["uN23","suolo-n23.webp"]].map(([k,f])=>tx(f,false,true).then(t=>SU[k].value=t))),
 tx("suolo-miscela.webp",false,false).then(t=>SU.uMis.value=t),tx("suolo-colore.webp",true,false).then(t=>SU.uCol.value=t)]);
const matSuolo=new THREE.MeshStandardMaterial({roughness:.96,metalness:0});
if(leggera)matSuolo.defines={LEGGERA:""};
matSuolo.onBeforeCompile=sh=>{Object.assign(sh.uniforms,SU);
 sh.vertexShader=sh.vertexShader.replace("#include <common>","#include <common>\nvarying vec3 vMondo;varying vec3 vNorW;")
  .replace("#include <worldpos_vertex>","#include <worldpos_vertex>\nvMondo=(modelMatrix*vec4(transformed,1.)).xyz;vNorW=normalize(mat3(modelMatrix)*objectNormal);");
 sh.fragmentShader=sh.fragmentShader.replace("#include <common>",`#include <common>
uniform sampler2D uS0,uS1,uS2,uS3,uMis,uCol;uniform vec4 uRett,uScala;uniform float uVerde,uPom;
#ifndef LEGGERA
uniform sampler2D uN01,uN23;
#endif
varying vec3 vMondo;varying vec3 vNorW;
vec4 suoloB;vec2 suoloP[4],suoloG[2];
float h21(vec2 q){return fract(sin(dot(q,vec2(127.1,311.7)))*43758.5453);}
float vn(vec2 q){vec2 i=floor(q),f=fract(q);f=f*f*(3.-2.*f);
 return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+1.),f.x),f.y);}`)
 .replace("#include <map_fragment>",`{
 vec2 p=(vMondo.xz-uRett.xy)*uRett.zw;
 // dentro il plastico comanda la miscela disegnata; verso i bordi sfuma nella campagna (6 m)
 float bordo=min(min(p.x,1.-p.x)/uRett.z,min(p.y,1.-p.y)/uRett.w),kp=smoothstep(0.,6.,bordo);
 float n1=vn(vMondo.xz*.045)*.65+vn(vMondo.xz*.13)*.35,n2=vn(vMondo.xz*.21+7.3)*.6+vn(vMondo.xz*.6)*.4;
 // la campagna intorno: appezzamenti di 26 × 18 m (stessa funzione di tipoCampo in JS), girati appena, con i bordi
 // mossi; ognuno è arato (terra rossa a solchi), prato, o uliveto (terra e erba); fra l'uno e l'altro un muretto
 vec2 q=mat2(.98,-.2,.2,.98)*vMondo.xz;
 q+=vec2(vn(vMondo.xz*.05),vn(vMondo.xz*.05+3.1))*4.-2.;float rk=floor(q.y/18.);q.x+=mod(rk,2.)*11.+rk*3.7;
 vec2 ci=floor(q/vec2(26.,18.)),cf=fract(q/vec2(26.,18.));
 float tipo=fract(fract(ci.x*.1234+ci.y*.3871+.17)*(37.7+ci.x*1.3-ci.y*.7));
 vec2 dm=min(cf,1.-cf)*vec2(26.,18.);float dbordo=min(dm.x,dm.y);
 // il muretto è una riga larga 60 cm: da lontano, quando un pixel copre più di lei, la riga si spezzava a trattini. fw è quanto terreno copre un pixel (anche di sbieco): la riga si allarga e si attenua
 // insieme, così da lontano resta un filo grigio continuo; lo stesso per i solchi degli arati, che facevano righe
 #if __VERSION__>=300||defined(GL_OES_standard_derivatives)
 float fw=max(.1,fwidth(dbordo)),fq=fwidth(q.y)*2.4;
 #else
 float fw=max(.1,length(vViewPosition)*.012),fq=0.;
 #endif
 float muro=(1.-smoothstep(.3-fw,.3+fw,dbordo+.12*n2))*min(1.,.3/fw);
 vec3 campagna=tipo<.38?vec3(1.,0.,0.):tipo<.72?vec3(.15,.85,0.):vec3(.6+.3*smoothstep(.4,.7,n1),.4-.3*smoothstep(.4,.7,n1),0.);
 float solchi=tipo<.38?sin(q.y*2.4+tipo*40.)*(1.-smoothstep(.6,1.6,fq)):0.,ombraMuro=(1.-smoothstep(.55,1.5+fw,dbordo))*(1.-muro);
 vec3 m=mix(campagna,texture2D(uMis,clamp(p,0.,1.)).rgb,kp);
 vec4 w=vec4(m,max(0.,1.-m.r-m.g-m.b));w/=max(w.x+w.y+w.z+w.w,1e-3);
 suoloP[0]=vMondo.xz*uScala.x;suoloP[1]=vMondo.xz*uScala.y;suoloP[2]=vMondo.xz*uScala.z;suoloP[3]=vMondo.xz*uScala.w;
 // le chianche in rilievo (B2.2, solo piena e WebGL2): il raggio della vista scende nell'altezza delle chianche (A di uS2)
 // a passi e il punto toccato sposta le coordinate, così le fughe stanno davvero più in basso; solo entro 15 m.
 // Le derivate si prendono prima del ramo: dentro il ramo la scelta del mipmap non sarebbe sicura.
 #if __VERSION__>=300
 vec2 g1=dFdx(suoloP[2]),g2=dFdy(suoloP[2]);suoloG[0]=g1;suoloG[1]=g2;
 #define TS2(u) textureGrad(uS2,u,g1,g2)
 #else
 #define TS2(u) texture2D(uS2,u)
 #endif
 #if !defined(LEGGERA) && __VERSION__>=300
 {vec3 vd=cameraPosition-vMondo;float dist=length(vd);vd/=dist;
  float k=uPom*(1.-smoothstep(7.,15.,dist))*smoothstep(.02,.15,w.z);
  // di sbieco servono più passi (8 dall'alto, fino a 20 radenti), poi 4 dimezzamenti fra l'ultimo punto sopra e il
  // primo sotto: senza, gli orli delle fughe uscivano a dente di sega
  // Di sbieco lo spostamento si ferma a quello di 24° sopra l'orizzonte. L'altezza delle chianche è sfumata in
  // tessiture.py: a puntini faceva gli orli delle lastre a dente di sega.
  if(k>.001){float nS=floor(mix(20.,8.,clamp(vd.y,0.,1.))),st=1./nS;vec2 dP=-vd.xz/max(vd.y,.4)*(.025*uScala.z*k*st);
   #define TH(u) textureGrad(uS2,u,g1,g2).a
   vec2 uv=suoloP[2],uvA=uv;float hl=1.,h=TH(uv),hA=h,hlA=hl;
   for(int i=0;i<20;i++){if(h>=hl||float(i)>=nS)break;uvA=uv;hA=h;hlA=hl;hl-=st;uv+=dP;h=TH(uv);}
   for(int j=0;j<4;j++){vec2 um=(uv+uvA)*.5;float lm=(hl+hlA)*.5,hm=TH(um);
    if(hm>=lm){uv=um;hl=lm;h=hm;}else{uvA=um;hlA=lm;hA=hm;}}
   float d1=h-hl,d0=hA-hlA;suoloP[2]=mix(uv,uvA,clamp(d1/(d1-d0+1e-4),0.,1.));}}
 #endif
 vec4 c0=texture2D(uS0,suoloP[0]),c1=texture2D(uS1,suoloP[1]),c2=TS2(suoloP[2]),c3=texture2D(uS3,suoloP[3]);
 // erba: verde d'inverno e di primavera, secca d'estate
 float l1=dot(c1.rgb,vec3(.3,.59,.11));c1.rgb=mix(c1.rgb,vec3(l1)*vec3(.74,1.04,.5)*1.12,uVerde);
 // vince il suolo più alto dove i pesi si contendono il posto (altezza in A)
 vec4 a=w*(1.+2.*vec4(c0.a,c1.a,c2.a,c3.a));float ma=max(max(a.x,a.y),max(a.z,a.w))-.28;
 vec4 b=max(a-ma,0.);b/=max(b.x+b.y+b.z+b.w,1e-4);suoloB=b;
 vec3 c=c0.rgb*b.x+c1.rgb*b.y+c2.rgb*b.z+c3.rgb*b.w;
 // il colore Meshy visto dall'alto schiarisce o scurisce a grandi macchie; fuori dal plastico lo fa il rumore
 vec3 mc=texture2D(uCol,clamp(p,0.,1.)).rgb;float lm=dot(mc,vec3(.3,.55,.15));
 c*=mix(.86+.28*n2,clamp(lm/.42,.78,1.22),kp*.6);
 c*=1.-(1.-kp)*(.09*solchi+.22*ombraMuro);
 // il muretto si dipinge sopra, grigio di pietra a chiazze: passato dalla miscela dei suoli usciva a pezzi (vince il
 // suolo più alto) e bianco come le chianche
 c=mix(c,vec3(.15,.14,.125)*(.75+.5*n2),muro*(1.-kp));   // colore lineare: ~0,42 in sRGB
 diffuseColor.rgb*=c;}`);
 if(!leggera)sh.fragmentShader=sh.fragmentShader.replace("#include <normal_fragment_maps>",`{
 vec2 nx=vec2(0.);
 if(suoloB.x>0.)nx+=suoloB.x*(texture2D(uN01,suoloP[0]).rg*2.-1.);
 if(suoloB.y>0.)nx+=suoloB.y*(texture2D(uN01,suoloP[1]).ba*2.-1.);
 // le chianche hanno le coordinate spostate dal rilievo: la normale si legge con le derivate di prima dello spostamento
 #if __VERSION__>=300
 if(suoloB.z>0.)nx+=suoloB.z*(textureGrad(uN23,suoloP[2],suoloG[0],suoloG[1]).rg*2.-1.);
 #else
 if(suoloB.z>0.)nx+=suoloB.z*(texture2D(uN23,suoloP[2]).rg*2.-1.);
 #endif
 if(suoloB.w>0.)nx+=suoloB.w*(texture2D(uN23,suoloP[3]).ba*2.-1.);
 vec3 ng=normalize(vNorW),tg=normalize(vec3(1.,0.,0.)-ng*ng.x),bt=normalize(vec3(0.,0.,1.)-ng*ng.z);
 vec3 nw=normalize(tg*nx.x*1.3+bt*nx.y*1.3+ng*sqrt(max(.05,1.-dot(nx,nx))));
 normal=normalize((viewMatrix*vec4(nw,0.)).xyz);}`)};
// la campagna: tre fasce poco sotto il terreno (nord, ovest, est). Il terreno della masseria va 14 m oltre il plastico
// e scende fino a loro; a sud la costa la fa il terreno con la sua scogliera (muri.glb), per questo lì niente fasce.
const EXT=14;
for(const[x0,x1,z0,z1]of[[-500,500,-500,MAS.z0-EXT+1],[-500,MAS.x0-EXT+1,MAS.z0-EXT,MAS.costa],[MAS.x1+EXT-1,500,MAS.z0-EXT,MAS.costa]]){
 const g=new THREE.PlaneGeometry(x1-x0,z1-z0,1,1).rotateX(-Math.PI/2);mesh(g,matSuolo,(x0+x1)/2,TERRA_Y-.05,(z0+z1)/2,FUORI,{cast:false})}
// scogliere sulla costa ai due lati del plastico
for(const[x0,x1]of[[-500,MAS.x0-EXT+.1],[MAS.x1+EXT-.1,500]]){const g=new THREE.PlaneGeometry(x1-x0,TERRA_Y-MARE_Y+.6,60,2);
 const p=g.attributes.position;for(let i=0;i<p.count;i++)p.setZ(i,(Math.sin(p.getX(i)*.9)*.25+R0()*.3)*(p.getY(i)<0?1:.3));g.computeVertexNormals();
 mesh(g,mat.rock,(x0+x1)/2,(TERRA_Y+MARE_Y-.6)/2,MAS.costa,FUORI,{cast:false})}
// mare: vicino al plastico onde basse, lontano più mosse. Le onde le muove la scheda grafica (niente calcoli per
// vertice a ogni fotogramma); increspature fini nella luce, acqua più chiara sul basso fondale e schiuma che batte
// sugli scogli, guidate dalla distanza dalla riva (costaTessitura, quando arriva la mappa delle altezze). Al largo
// l'acqua vista dall'alto è scura: il colore lo fanno i riflessi del cielo, più forti quando si guarda di sbieco.
// in leggera la griglia è più rada (64×36, celle di 8 m: 4.600 triangoli invece di 12.500, D-70); le onde lunghe
// del largo restano, le increspature le fa la luce
const seaGeo=new THREE.PlaneGeometry(520,300,leggera?64:104,leggera?36:60);seaGeo.rotateX(-Math.PI/2);
const seaMat=new THREE.MeshStandardMaterial({color:0x1f6f8f,roughness:.22,metalness:.15});
// la tessitura della riva copre solo il plastico e 40 m ai lati, a celle di 25 cm (prima 1,56 m su 1 km: la schiuma usciva a
// gradini); fuori la riva è dritta a z = MAS.costa e la distanza la calcola lo shader (D-110)
const COSTA_T={x0:MAS.x0-40,x1:MAS.x1+40,z0:MAS.costa-6,z1:MAS.costa+54,passo:.25};
const SEA_U={uT:{value:0},uA:{value:.3},uL:{value:1},uCosta:{value:null},uCostaZ:{value:MAS.costa},
 uCostaR:{value:new THREE.Vector4(COSTA_T.x0,COSTA_T.z0,1/(COSTA_T.x1-COSTA_T.x0),1/(COSTA_T.z1-COSTA_T.z0))}};
{const t=new THREE.DataTexture(new Uint8Array([255,255,255,255]),1,1,THREE.RGBAFormat);t.needsUpdate=true;SEA_U.uCosta.value=t}
seaMat.onBeforeCompile=sh=>{Object.assign(sh.uniforms,SEA_U);
 sh.vertexShader=sh.vertexShader.replace("#include <common>","#include <common>\nattribute float aOnda;uniform float uT,uA;varying vec3 vMare;")
  .replace("#include <beginnormal_vertex>","float oA=uA*aOnda,o1=position.x*.15+uT*1.1+position.z*.08,o2=position.z*.37+uT*1.7+position.x*.05,o3=(position.x+position.z)*.6+uT*2.4;"+
   "float oc1=cos(o1)*.5,oc2=cos(o2)*.35,oc3=cos(o3)*.15;vec3 objectNormal=normalize(vec3(-oA*(oc1*.15+oc2*.05+oc3*.6),1.,-oA*(oc1*.08+oc2*.37+oc3*.6)));")
  .replace("#include <begin_vertex>","vec3 transformed=vec3(position);transformed.y+=oA*(sin(o1)*.5+sin(o2)*.35+sin(o3)*.15);vMare=(modelMatrix*vec4(transformed,1.)).xyz;");
 sh.fragmentShader=sh.fragmentShader.replace("#include <common>","#include <common>\nuniform float uT,uL,uCostaZ;uniform sampler2D uCosta;uniform vec4 uCostaR;varying vec3 vMare;"+
   "float mh(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}"+
   "float mn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mh(i),mh(i+vec2(1.,0.)),f.x),mix(mh(i+vec2(0.,1.)),mh(i+vec2(1.,1.)),f.x),f.y);}")
  .replace("#include <color_fragment>","#include <color_fragment>\n"+
   "vec2 cuv=(vMare.xz-uCostaR.xy)*uCostaR.zw;float dc=(cuv.x<0.||cuv.x>1.||cuv.y<0.||cuv.y>1.)?clamp(vMare.z-uCostaZ,0.,31.9):texture2D(uCosta,cuv).r*31.9;"+
   // rumore a valori: da solo disegna macchie squadrate lungo gli assi; n1 ruotato e n2 somma di due griglie
   // ruotate fra loro, riportata al contrasto di una sola (D-110)
   "float n1=mn(mat2(.8,-.6,.6,.8)*vMare.xz*.35+vec2(uT*.13,uT*.07)),"+
   "n2=clamp((mn(vMare.xz*1.7-vec2(uT*.31,uT*.19))+mn(mat2(.6,.8,-.8,.6)*vMare.xz*2.1+vec2(uT*.23,-uT*.27))-1.)*1.4+.5,0.,1.);"+
   "float fr=sin(dc*1.25-uT*1.5+n1*4.)*.5+.5;"+
   "float sch=max((1.-smoothstep(.2,2.4+n1*1.5,dc))*(.55+.45*n2),smoothstep(.72,.97,fr)*(1.-smoothstep(.6,4.2,dc))*n2);"+
   "sch*=smoothstep(.25,.55,n2*.7+n1*.5)*.95;"+
   "diffuseColor.rgb=mix(diffuseColor.rgb*vec3(.85,1.32,1.22),diffuseColor.rgb*.62,smoothstep(1.,18.,dc));"+
   "diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.86,.9,.92)*uL,sch);")
  .replace("#include <roughnessmap_fragment>","#include <roughnessmap_fragment>\nroughnessFactor=mix(roughnessFactor,.95,sch);")
  .replace("#include <metalnessmap_fragment>","#include <metalnessmap_fragment>\nmetalnessFactor*=1.-sch;")
  .replace("#include <normal_fragment_maps>","#include <normal_fragment_maps>\n"+
   "{vec2 w=vMare.xz+vec2(n1,n1*.7-.35)*2.6,g=vec2(0.);float t=uT;"+
   "g+=vec2(.8,.6)*cos(dot(w,vec2(.8,.6))*1.9+t*2.1)*.05;g+=vec2(-.5,.86)*cos(dot(w,vec2(-.5,.86))*3.1+t*2.9)*.04;"+
   "g+=vec2(.95,-.31)*cos(dot(w,vec2(.95,-.31))*5.3+t*3.7)*.035;g+=vec2(.2,.98)*cos(dot(w,vec2(.2,.98))*8.7+t*4.6)*.022;"+
   "g*=(.3+.9*n1)*(1.-sch)/(1.+length(vMare-cameraPosition)*.015);normal=normalize(normal-(viewMatrix*vec4(g.x,0.,g.y,0.)).xyz);}")};
seaMat.customProgramCacheKey=()=>"mare5";
const sea=mesh(seaGeo,seaMat,4,MARE_Y,MAS.costa+150-6,FUORI,{cast:false});riflette(seaMat,.55);
{const p=seaGeo.attributes.position,k=new Float32Array(p.count);for(let i=0;i<p.count;i++){const x=p.getX(i)+4,z=p.getZ(i)+MAS.costa+144;
 const dx=Math.max(MAS.x0-x,0,x-MAS.x1),dz=Math.max(0,z-MAS.z1);k[i]=THREE.MathUtils.smoothstep(Math.hypot(dx,dz),3,40)}
 seaGeo.setAttribute("aOnda",new THREE.BufferAttribute(k,1))}
{const g=new THREE.PlaneGeometry(3000,1700).rotateX(-Math.PI/2);g.setAttribute("aOnda",new THREE.BufferAttribute(new Float32Array(4),1));
 mesh(g,seaMat,0,MARE_Y-.3,MAS.costa-6+850,FUORI,{cast:false})}
// la distanza dalla riva in metri (fino a 32), in una tessitura sopra il mare (riquadro COSTA_T, celle di 25 cm):
// terra è dove la mappa delle altezze sta sopra l'acqua. Due passate di distanza «a scacchiera» (chamfer) bastano.
function costaTessitura(){const C=COSTA_T,nx=Math.round((C.x1-C.x0)/C.passo),nz=Math.round((C.z1-C.z0)/C.passo),x0=C.x0,z0=C.z0,
 ax=(C.x1-C.x0)/nx,az=(C.z1-C.z0)/nz,ad=Math.hypot(ax,az),N=nx*nz,D=new Float32Array(N);
 for(let k=0;k<nz;k++)for(let i=0;i<nx;i++)D[k*nx+i]=altezza(x0+(i+.5)*ax,z0+(k+.5)*az)>MARE_Y+.15?0:1e9;
 for(let k=0;k<nz;k++)for(let i=0;i<nx;i++){const j=k*nx+i;let v=D[j];if(i>0)v=Math.min(v,D[j-1]+ax);
  if(k>0){v=Math.min(v,D[j-nx]+az);if(i>0)v=Math.min(v,D[j-nx-1]+ad);if(i<nx-1)v=Math.min(v,D[j-nx+1]+ad)}D[j]=v}
 for(let k=nz-1;k>=0;k--)for(let i=nx-1;i>=0;i--){const j=k*nx+i;let v=D[j];if(i<nx-1)v=Math.min(v,D[j+1]+ax);
  if(k<nz-1){v=Math.min(v,D[j+nx]+az);if(i<nx-1)v=Math.min(v,D[j+nx+1]+ad);if(i>0)v=Math.min(v,D[j+nx-1]+ad)}D[j]=v}
 const px=new Uint8Array(N*4);for(let j=0;j<N;j++){const v=Math.min(255,Math.round(D[j]*8));px[j*4]=px[j*4+1]=px[j*4+2]=v;px[j*4+3]=255}
 const t=new THREE.DataTexture(px,nx,nz,THREE.RGBAFormat);t.magFilter=THREE.LinearFilter;t.minFilter=THREE.LinearFilter;t.needsUpdate=true;
 const vecchia=SEA_U.uCosta.value;SEA_U.uCosta.value=t;if(vecchia)vecchia.dispose()}

/* ---- mappa delle altezze (fatta in Blender con raggi dall'alto, assets/models/masseria-altezze.json) ---- */
const ALT={d:null};
function altezza(x,z){const d=ALT.d;
 if(x<MAS.x0||x>MAS.x1||z<MAS.z0||z>MAS.z1)return z<MAS.costa?TERRA_Y:MARE_Y;
 if(!d)return 0;
 const fx=(x-d.x0)/d.passo,fz=(z-d.z0)/d.passo,i=Math.max(0,Math.min(d.nx-2,Math.floor(fx))),k=Math.max(0,Math.min(d.nz-2,Math.floor(fz)));
 const tx=Math.min(1,Math.max(0,fx-i)),tz=Math.min(1,Math.max(0,fz-k));const g=(a,b)=>{const v=d.h[b*d.nx+a];return v==null?MARE_Y*100:v};
 return((g(i,k)*(1-tx)+g(i+1,k)*tx)*(1-tz)+(g(i,k+1)*(1-tx)+g(i+1,k+1)*tx)*tz)/100}

/* =========================================================
   INTERNI (cucina al centro, sala a est, cantina a ovest; porta a sud)
   Coordinate locali del gruppo INT, in metri. Le postazioni vere vengono dagli Empty «ST_*» e «CAM_*»
   del GLB: spostare un mobile in Blender sposta anche la postazione. Queste sono quelle di partenza.
   ========================================================= */
const STANZE=[{x0:-3.6,x1:3.6},{x0:3.95,x1:9.4},{x0:-8.6,x1:-3.95}];
const INT_ST={tavola:[0,1.05,Math.PI,[1.6,1.75,2.5]],focolare:[0,-1.3,Math.PI,[1.9,1.7,.6]],forno:[-2,-.7,Math.PI+Math.PI/6,[-.6,1.7,1.2]],
 dispensa:[-2.3,1.3,-Math.PI/2,[-.4,1.7,2.4]],sala:[6.7,1.2,Math.PI,[8.3,1.75,2.4]],cantina:[-7.1,1.2,0,[-5.5,1.75,-.1]],porta_dentro:[0,2.2,0,[1.5,1.8,-.8]],
 tagliere:[0,1.05,Math.PI,[1.6,1.75,2.5]]};
// il tagliere sta sul tavolo alla destra della spianatoia: è la postazione della tavola spostata di lato (stesso Empty
// ST_tavola, LATO dai dati della scena del taglio). Ci si va per tagliare («cut»), vedi goTo
const ST_DI={porta_dentro:"porta",tagliere:"tavola"};
// di quanto la postazione si avvicina al mobile, perché le mani della nonna arrivino agli oggetti del gesto (gli stessi
// numeri stanno in app-sorgenti/nonna-ninetta-3d/animazioni/scene_focolare.py e scene_tavola.py). La camera resta dov'è.
const VICINO={focolare:.44,tavola:.16,sala:.84,forno:.15,tagliere:.16,cantina:.15};
// e di quanto si sposta di lato (verso la sua sinistra; negativo: verso la destra). I numeri veri arrivano col modello
// (dati della scena: vicino, lato); questi servono finché il modello non è caricato.
const LATO={tagliere:-.52};
// dove il gesto si vede male dalla camera messa in Blender, la camera del luogo è questa (relativa alla nonna): alla tavola
// sta dall'altra parte del tavolo, così chi gioca vede il viso e le mani nella pasta; alla sala dall'altra parte del
// tavolo e un poco a est, perché il vaso in mezzo non copra il posto apparecchiato; al forno dalla sua destra, un poco
// indietro: si vedono la bocca, il palmo davanti al caldo e lo sportello tenuto al fianco. Al tagliere di fronte, un poco
// alla sua destra: la lama, le dita a artiglio sulla zucchina, le fette e la ciotola. In cantina davanti alla sua sinistra,
// lontana (2,7 m): da dietro la schiena coprirebbe la brocca sotto la cannella; così sul telefono si vede tutta, accovacciata
// con la brocca sotto il getto e poi in piedi con la brocca al naso (la «mira» della scena si sposta con il gesto).
const CAM_GESTO={tavola:[-1.35,1.6,-1.85],sala:[1.75,1.8,-.95],forno:[1.6,1.55,-.24],tagliere:[.5,1.5,-1.65],cantina:[2.5,1.55,.9]};

/* =========================================================
   POSTAZIONI E PERCORSI
   Un grafo di punti: la nonna va da un punto all'altro sul percorso più corto. Fuori i punti seguono
   i sentieri del plastico (controllati sulla mappa delle altezze), dentro girano intorno al tavolo.
   L'arco tra «porta_fuori» e «porta_dentro» è il portale: lì si passa con una dissolvenza.
   ========================================================= */
const NODI={},ARCHI={},ST={};
function nodo(n,x,z,dentro){NODI[n]={p:new V3(x,dentro?INT_Y:0,z),dentro:!!dentro};ARCHI[n]=ARCHI[n]||[]}
function arco(a,b,porta){ARCHI[a].push([b,!!porta]);ARCHI[b].push([a,!!porta])}
// fuori: [x, z, direzione dello sguardo, camera relativa alla nonna]
const FUORI_ST={pozzo:[0,.7,Math.PI,[2.8,1.6,.9]],orto:[-12.15,2.3,-Math.PI/2,[-1.2,1.5,-2.6]],uliveto:[2.75,28,-Math.PI/2,[2,1.8,-1.4]],
 belvedere:[5,31.5,0,[1.4,1.6,-3]],porta_fuori:[12.25,-5.5,Math.PI,[2,1.7,3.1]]};
for(const k in FUORI_ST){const[x,z,f,c]=FUORI_ST[k];nodo(k,x,z,false);ST[k]={face:f,cam:new V3(c[0],c[1],c[2]),dentro:false}}
for(const[n,x,z]of[["piazza",5,.5],["verso_orto",-4.5,4],["sentiero",8,5],["sentiero_sud",8,23.5],["costa",6.5,27.5]])nodo(n,x,z,false);
arco("pozzo","piazza");arco("piazza","porta_fuori");arco("pozzo","verso_orto");arco("verso_orto","orto");arco("piazza","sentiero");
arco("sentiero","sentiero_sud");arco("sentiero_sud","costa");arco("costa","uliveto");arco("costa","belvedere");
for(const k in INT_ST){const[x0,z0,f,c]=INT_ST[k],v=VICINO[k]||0,l=LATO[k]||0,x=x0+Math.sin(f)*v+Math.cos(f)*l,z=z0+Math.cos(f)*v-Math.sin(f)*l;nodo(k,x,z,true);ST[k]={face:f,cam:CAM_GESTO[k]?new V3().fromArray(CAM_GESTO[k]):new V3(c[0]-x,c[1],c[2]-z),dentro:true}}
// dentro casa il tavolo è un'isola: un anello gira intorno (k_so, k_sud, k_se, k_ne, k_n, k_no) e le postazioni sono diramazioni.
// La corsia a nord del tavolo (k_ne, k_n, k_no) sta a 65 cm dal bordo, a metà fra il tavolo e lo sgabello; gli archi delle stanze
// si infilano dove il passaggio è libero: l'arco ovest a nord della pignata, la sala dal lato sud del tavolo (D-100: prima
// k_ne→focolare tagliava lo sgabello pieghevole e k_so→arco_ovest sfiorava la pignata; ora, fuori dai 90 cm intorno alle
// postazioni, il centro della nonna resta ad almeno 29 cm da ogni mobile, misurato passo per passo su tutte le coppie).
for(const[n,x,z]of[["k_sud",0,1.7],["k_se",1.9,1.4],["k_ne",1.9,-.65],["k_so",-1.8,1.5],["k_no",-1.8,-.65],["k_n",0,-.65],["arco_est",3,0],["sala_ovest",4.6,0],["sala_s",6.1,1],["k_ov",-2.2,-.3],["arco_ovest",-3,-.3],["cantina_est",-4.6,0]])nodo(n,x,z,true);
arco("porta_dentro","k_sud");arco("k_sud","tavola");arco("k_sud","tagliere");arco("k_se","tagliere");arco("tavola","tagliere");arco("k_sud","k_se");arco("k_sud","k_so");arco("k_se","k_ne");
arco("k_ne","k_n");arco("k_n","k_no");arco("k_n","focolare");arco("k_se","arco_est");arco("k_ne","arco_est");arco("arco_est","sala_ovest");arco("sala_ovest","sala_s");arco("sala_s","sala");arco("k_so","dispensa");arco("k_so","k_no");
arco("k_no","forno");arco("k_so","k_ov");arco("k_no","k_ov");arco("k_ov","arco_ovest");arco("arco_ovest","cantina_est");arco("cantina_est","cantina");
arco("porta_fuori","porta_dentro",true);
delete ST.porta_fuori;delete ST.porta_dentro;   // sono passaggi, non postazioni
function percorso(da,a){
 const dist={},prev={},todo=new Set(Object.keys(NODI));for(const k of todo)dist[k]=Infinity;dist[da]=0;
 while(todo.size){let u=null;for(const k of todo)if(u===null||dist[k]<dist[u])u=k;todo.delete(u);if(u===a||dist[u]===Infinity)break;
  for(const[v,porta]of ARCHI[u]){const w=porta?2:NODI[u].p.distanceTo(NODI[v].p);if(dist[u]+w<dist[v]){dist[v]=dist[u]+w;prev[v]=u}}}
 if(dist[a]===Infinity)return[];const out=[];let c=a;while(c!==da){out.unshift(c);c=prev[c]}return out}
const passaPorta=(a,b)=>ARCHI[a]&&ARCHI[a].some(([v,p])=>v===b&&p);
function stanzaDi(x){const lx=x;return STANZE.find(s=>lx>=s.x0-.3&&lx<=s.x1+.3)||STANZE[0]}

/* =========================================================
   STAGIONI, TEMPO E FESTE: cambiano luci e oggetti, non il mondo (dossier 8.6)
   ========================================================= */
// lucine (dall'Immacolata all'Epifania, D-11): sul portale del cortile e in sala sopra il cassettone
const lucine=[];
function filo(par,a,b,n,cala){for(let i=0;i<=n;i++){const t=i/n;const l=mesh(new THREE.SphereGeometry(.04,6,4),mat.lucina,a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t-Math.sin(t*Math.PI)*cala,a.z+(b.z-a.z)*t,par,{cast:false});l.visible=false;lucine.push(l)}}
filo(INT,new V3(5.1,2.45,-2.62),new V3(8.3,2.45,-2.62),18,.25);
// il filo del portale pende sotto il cornicione, fra i due pilastri, sul lato del cortile (misure di case.py:
// cornicione da 5,3 m, pilastri fino a x 10,25 e da 15,75, facciata a z -7,75). Prima seguiva la mappa delle altezze,
// che dal 7/12 ha solo il terreno: le lucine finivano a terra (D-51). Si appende ancora quando la mappa è pronta.
function filoPortale(){filo(FUORI,new V3(10.35,5.24,-7.15),new V3(15.65,5.24,-7.15),22,.32);imposta()}
// pioggia: dal 15/12 (B10) sta nel disegno unico delle particelle (effetti.js, vita(): strisce e spruzzi); qui resta solo AMB.tempo
const AMB={stagione:"estate",tempo:"sereno",festa:null};
const VERDE={primavera:.75,estate:0,autunno:.3,inverno:.6};   // quanto è verde l'erba
function imposta(o){Object.assign(AMB,o||{});
 SU.uVerde.value=VERDE[AMB.stagione]||0;if(typeof VEG!=="undefined")vegStagione();
 const luci=AMB.festa==="immacolata"||AMB.festa==="natale";lucine.forEach(l=>l.visible=luci);
 skyU.uCop.value=COPERTURA[AMB.tempo]??.36;
}

/* =========================================================
   ANIMALI: galline e pulcini nella piazza del pozzo, un gatto che dorme sul gradino del pozzo e uno
   davanti al focolare, il cane davanti al portale, l'asino tra gli ulivi sulla costa. Solo decorativi.
   ========================================================= */
const ANI=[];const calmo=!!ctx.calmo;
function zampe(g,y,n,w,d,m){const l=[];for(let i=0;i<n;i++){const z=mesh(new THREE.CylinderGeometry(w,w*.8,y,6),m,(i%2?1:-1)*d[0],y/2,(i<2?1:-1)*d[1],g);l.push(z)}return l}
function gallina(x,z,colore){const g=new THREE.Group();g.position.set(x,0,z);FUORI.add(g);const c=M({color:colore,roughness:.85});
 const corpo=mesh(new THREE.SphereGeometry(.14,12,8),c,0,.22,0,g);corpo.scale.set(.85,.8,1.15);
 const coda=mesh(new THREE.ConeGeometry(.07,.14,6),c,0,.32,-.15,g);coda.rotation.x=-.7;
 const testa=new THREE.Group();testa.position.set(0,.33,.13);g.add(testa);mesh(new THREE.SphereGeometry(.065,10,8),c,0,0,0,testa);
 mesh(box(.015,.05,.06),mat.red,0,.06,0,testa);mesh(new THREE.ConeGeometry(.018,.05,6).rotateX(Math.PI/2),M({color:0xe8b23a}),0,-.005,.07,testa);
 mesh(new THREE.SphereGeometry(.018,6,4),mat.red,0,-.04,.05,testa);
 const gambe=[-.04,.04].map(x=>mesh(new THREE.CylinderGeometry(.008,.008,.12,4),M({color:0xe8b23a}),x,.06,0,g));
 const a={g,testa,gambe,tipo:"gallina",specie:"gallina",tinta:colore,vel:.35,zona:[1,6,-1.2,4],tg:new V3(x,0,z),t:R0()*3,becca:0,pulcini:[]};ANI.push(a);return a}
function pulcino(madre,i){const g=new THREE.Group();FUORI.add(g);const c=M({color:0xf4d35e,roughness:.9});
 mesh(new THREE.SphereGeometry(.05,8,6),c,0,.06,0,g);mesh(new THREE.SphereGeometry(.032,8,6),c,0,.11,.03,g);mesh(new THREE.ConeGeometry(.008,.02,4).rotateX(Math.PI/2),M({color:0xe8932a}),0,.11,.065,g);
 g.position.copy(madre.g.position).add(new V3((i-1)*.2,0,-.3));const a={g,tipo:"pulcino",specie:"pulcino",madre,off:new V3((i-1)*.22,0,-.28-.1*(i%2)),t:R0()*3};ANI.push(a)}
function felino(x,z,colore,cane){const g=new THREE.Group();g.position.set(x,0,z);FUORI.add(g);const c=M({color:colore,roughness:.9});const s=cane?1.6:1;
 const corpo=new THREE.Group();g.add(corpo);
 const b=mesh(new THREE.CapsuleGeometry(.08*s,.22*s,4,8).rotateX(Math.PI/2),c,0,.2*s,0,corpo);
 const testa=new THREE.Group();testa.position.set(0,.3*s,.2*s);corpo.add(testa);mesh(new THREE.SphereGeometry(.075*s,10,8),c,0,0,0,testa);
 if(cane){mesh(box(.06*s,.05*s,.08*s),c,0,-.02*s,.08*s,testa);for(const x of[-.06,.06]){const o=mesh(box(.03*s,.08*s,.05*s),M({color:0x5a3a22}),x*s,.02*s,-.01,testa);o.rotation.z=x>0?-.3:.3}
  mesh(new THREE.SphereGeometry(.012*s,6,4),mat.dark,0,-.01*s,.12*s,testa)}
 else{for(const x of[-.045,.045])mesh(new THREE.ConeGeometry(.025,.06,4),c,x,.07,0,testa);mesh(new THREE.SphereGeometry(.008,6,4),M({color:0xd98a8a}),0,-.01,.073,testa)}
 for(const x of[-.03,.03])mesh(new THREE.SphereGeometry(.009*s,6,4),cane?mat.dark:M({color:0x9fbf4a,emissive:0x223300}),x*s,.015*s,.065*s,testa,{cast:false});
 const coda=new THREE.Group();coda.position.set(0,.24*s,-.18*s);corpo.add(coda);const cm=mesh(new THREE.CylinderGeometry(.012*s,.018*s,.2*s,6),c,0,.09*s,-.03*s,coda);cm.rotation.x=-.5;
 const gambe=[];for(const[x,z]of[[-.05,.12],[.05,.12],[-.05,-.12],[.05,-.12]])gambe.push(mesh(new THREE.CylinderGeometry(.015*s,.013*s,.16*s,6),c,x*s,.08*s,z*s,corpo));
 const a={g,corpo,testa,coda,gambe,tipo:cane?"cane":"gatto",specie:cane?"cane":"gatto",tinta:cane?null:colore,s,dorme:!cane,t:R0()*5,vel:.4,zona:null,tg:null};ANI.push(a);return a}
function asino(x,z){const g=new THREE.Group();g.position.set(x,0,z);FUORI.add(g);const c=M({color:0x8d877f,roughness:.95}),cs=M({color:0xd8d2c8,roughness:.95});
 mesh(box(.45,.5,1.1),c,0,.95,0,g);const testa=new THREE.Group();testa.position.set(0,1.25,.55);g.add(testa);
 const collo=mesh(box(.22,.5,.25),c,0,-.05,.05,testa);collo.rotation.x=.6;mesh(box(.2,.22,.45),c,0,.12,.3,testa);mesh(box(.18,.16,.12),cs,0,.08,.55,testa);
 for(const x of[-.07,.07]){const o=mesh(box(.05,.32,.07),c,x,.38,.15,testa);o.rotation.z=x>0?-.15:.15}
 const coda=new THREE.Group();coda.position.set(0,1.1,-.55);g.add(coda);mesh(new THREE.CylinderGeometry(.02,.03,.45,6),c,0,-.22,0,coda);
 const gambe=[];for(const[x,zz]of[[-.15,.4],[.15,.4],[-.15,-.4],[.15,-.4]])gambe.push(mesh(new THREE.CylinderGeometry(.05,.045,.72,6),c,x,.36,zz,g));
 const a={g,testa,coda,gambe,tipo:"asino",specie:"asino",vel:.25,zona:[19,28,2.5,9],tg:new V3(x,0,z),t:R0()*5,bruca:0};ANI.push(a);return a}
const ZONA_GALLINE=[3.6,10,-3.2,3];
{const h=[gallina(5,0,0xf2ebe0),gallina(7.5,2,0x9a5a2e),gallina(6,-2,0xe9dfcf),gallina(9,-1,0x7a4a26)];h.forEach(g=>{g.zona=ZONA_GALLINE;g.tg.copy(g.g.position)});
 for(let i=0;i<3;i++)pulcino(h[0],i);for(let i=0;i<2;i++)pulcino(h[1],i);
 const gallo=gallina(8,1,0xffffff);gallo.specie="gallo";gallo.tinta=null;gallo.zona=ZONA_GALLINE;gallo.tg.copy(gallo.g.position);gallo.vel=.4}
const gatto1=felino(-3.6,4.8,0x3a3330);gatto1.sopra=1.06;gatto1.g.rotation.y=1.5707;          // dorme in cima al muretto della vigna
const gatto2=felino(1.2,-1.85,0xd9822b);FUORI.remove(gatto2.g);INT.add(gatto2.g);gatto2.g.rotation.y=-.6;gatto2.dentro=true;  // davanti al focolare
const cane=felino(9.6,-4.9,0x8a5a32,true);cane.g.rotation.y=.3;
const asino1=asino(16,28.5);asino1.zona=[12,22,26.6,30.5];asino1.tg.copy(asino1.g.position);
/* Le bestie vere: un GLB per specie (app-sorgenti/nonna-ninetta-3d/animali.py), con scheletro e clip per nome
   (cammina, becca, ferma, dorme, seduto, sdraiato, scodinzola, bruca). Ogni bestia ha la sua copia della pelle e
   del suo scheletro; il materiale «pelo» si tinge (galline bianche e rosse, gatto nero e gatto rosso). Finché il
   modello non arriva, o se non arriva, restano le bestie disegnate qui sopra. */
const qA=new THREE.Quaternion(),qB=new THREE.Quaternion();
function clonaPelle(src){const da=new Map(),a=new Map(),cl=src.clone();
 const ls=[],lc=[];src.traverse(o=>ls.push(o));cl.traverse(o=>lc.push(o));ls.forEach((o,i)=>{da.set(lc[i],o);a.set(o,lc[i])});
 cl.traverse(o=>{if(!o.isSkinnedMesh)return;const s=da.get(o);o.skeleton=s.skeleton.clone();o.bindMatrix.copy(s.bindMatrix);
  o.skeleton.bones=s.skeleton.bones.map(b=>a.get(b));o.bind(o.skeleton,o.bindMatrix)});
 return cl}
// misura delle bestie modellate rispetto alla nonna (1,615 m), D-51: l'asino del GLB ha il garrese a 1 m, un'asina di
// Martina Franca ne ha 1,27; il gallo arriva a 77 cm con la cresta, uno vero a 65-70. Il passo cresce con la bestia
// (stessa cadenza della clip, i piedi non scivolano).
const SCALA_BESTIA={asino:1.25,gallo:.88};
/* Ogni bestia del GLB è una maglia con lo scheletro fatta di 3-4 primitive (pelo, becco, occhi, cresta, ognuna col
   suo materiale): 3-4 chiamate di disegno a bestia, 46 in tutto, il doppio con le ombre. unisciBestia() le fonde in
   una sola (D-70): le parti diverse dal pelo portano il colore del loro materiale nell'attributo «tinta» (rgb e
   peso), che lo shader del pelo mette al posto del suo colore; i colori dei vertici (COLOR_0, le macchie del pelo) e
   la tessitura, se c'è, restano. Il modello non cambia; vale anche per i GLB che arriveranno. */
function tintaBestia(m){m.onBeforeCompile=sh=>{
  sh.vertexShader=sh.vertexShader.replace("#include <common>","#include <common>\nattribute vec4 tinta;varying vec4 vTinta;")
   .replace("#include <begin_vertex>","#include <begin_vertex>\nvTinta=tinta;");
  sh.fragmentShader=sh.fragmentShader.replace("#include <common>","#include <common>\nvarying vec4 vTinta;")
   .replace("#include <map_fragment>","#include <map_fragment>\ndiffuseColor.rgb=mix(diffuseColor.rgb,vTinta.rgb,vTinta.a);")};
 m.customProgramCacheKey=()=>"tinta-bestia";m.needsUpdate=true;return m}
function unisciBestia(scena){if(scena.userData.unita)return;scena.userData.unita=true;
 const gruppi=new Map();scena.traverse(o=>{if(o.isSkinnedMesh&&o.parent){if(!gruppi.has(o.parent))gruppi.set(o.parent,[]);gruppi.get(o.parent).push(o)}});
 for(const parti of gruppi.values()){if(parti.length<2)continue;
  const base=parti.find(p=>p.material&&p.material.map)||parti[0],ossa=base.skeleton.bones;
  if(!parti.every(p=>p.skeleton.bones.length===ossa.length&&p.skeleton.bones.every((b,i)=>b===ossa[i])&&p.bindMatrix.equals(base.bindMatrix)&&!p.geometry.morphAttributes.position))continue;
  let nv=0,ni=0;for(const p of parti){const g=p.geometry;nv+=g.attributes.position.count;ni+=g.index?g.index.count:g.attributes.position.count}
  const cs=base.geometry.attributes.color?base.geometry.attributes.color.itemSize:0,C=cs?new Float32Array(nv*cs).fill(1):null;
  const P=new Float32Array(nv*3),Nn=new Float32Array(nv*3),U=new Float32Array(nv*2),SI=new Uint16Array(nv*4),SW=new Float32Array(nv*4),T=new Float32Array(nv*4),I=nv<65536?new Uint16Array(ni):new Uint32Array(ni);
  let v0=0,i0=0;
  for(const p of parti){const g=p.geometry,at=g.attributes,n=at.position.count,c=p===base?null:p.material&&p.material.color;
   for(let i=0;i<n;i++){const j=v0+i;P[j*3]=at.position.getX(i);P[j*3+1]=at.position.getY(i);P[j*3+2]=at.position.getZ(i);
    if(at.normal){Nn[j*3]=at.normal.getX(i);Nn[j*3+1]=at.normal.getY(i);Nn[j*3+2]=at.normal.getZ(i)}
    if(at.uv){U[j*2]=at.uv.getX(i);U[j*2+1]=at.uv.getY(i)}
    if(C&&at.color){C[j*cs]=at.color.getX(i);C[j*cs+1]=at.color.getY(i);C[j*cs+2]=at.color.getZ(i);if(cs>3)C[j*cs+3]=at.color.itemSize>3?at.color.getW(i):1}
    const si=at.skinIndex,sw=at.skinWeight;SI[j*4]=si.getX(i);SI[j*4+1]=si.getY(i);SI[j*4+2]=si.getZ(i);SI[j*4+3]=si.getW(i);
    SW[j*4]=sw.getX(i);SW[j*4+1]=sw.getY(i);SW[j*4+2]=sw.getZ(i);SW[j*4+3]=sw.getW(i);
    if(c){T[j*4]=c.r;T[j*4+1]=c.g;T[j*4+2]=c.b;T[j*4+3]=1}}
   if(g.index)for(let i=0;i<g.index.count;i++)I[i0+i]=g.index.getX(i)+v0;else for(let i=0;i<n;i++)I[i0+i]=v0+i;
   i0+=g.index?g.index.count:n;v0+=n}
  const geo=new THREE.BufferGeometry(),BA=THREE.BufferAttribute;
  geo.setAttribute("position",new BA(P,3));geo.setAttribute("normal",new BA(Nn,3));geo.setAttribute("uv",new BA(U,2));
  if(C)geo.setAttribute("color",new BA(C,cs));geo.setAttribute("skinIndex",new BA(SI,4));geo.setAttribute("skinWeight",new BA(SW,4));geo.setAttribute("tinta",new BA(T,4));
  geo.setIndex(new BA(I,1));geo.computeBoundingSphere();
  base.geometry=geo;base.material=tintaBestia(base.material);for(const p of parti)if(p!==base)p.parent.remove(p)}}
function vesti(a,gl){unisciBestia(gl.scene);const m=clonaPelle(gl.scene);
 const sc=SCALA_BESTIA[a.specie]||1;if(sc!==1){m.scale.setScalar(sc);if(a.vel)a.vel*=sc}
 a.g.children.forEach(c=>c.visible=false);
 /* D-79: le bestie si tagliavano mai (frustumCulled false) e costavano ~52 mila triangoli anche quando nessuna era in
    vista (sera d'estate al pozzo: 351 mila, sopra il tetto). La sfera della posa di riposo, misurata contro i vertici
    con la pelle applicata, sta a 0,03-0,5 m dalla bestia vera: la allargo (×1,5 + 10 cm, una volta per geometria,
    condivisa fra le bestie della stessa specie) e lascio che three le tagli, anche nel passo delle ombre. */
 m.traverse(o=>{if(!o.isMesh)return;o.castShadow=!leggera;o.receiveShadow=true;
  const gs=o.geometry;if(!gs.userData.sferaLarga){if(!gs.boundingSphere)gs.computeBoundingSphere();gs.boundingSphere.radius=gs.boundingSphere.radius*1.5+.1;gs.userData.sferaLarga=true}
  o.frustumCulled=true;
  if(o.material&&o.material.name==="pelo"&&a.tinta!=null){o.material=o.material.clone();o.material.color.setHex(a.tinta);
   if(o.geometry.attributes.tinta)tintaBestia(o.material)}
  if(o.isSkinnedMesh)a.pelle=o});
 a.g.add(m);a.mixer=new THREE.AnimationMixer(m);a.azioni={};a.clip=null;
 for(const c of gl.animations)a.azioni[c.name.slice(c.name.indexOf("_")+1)]=a.mixer.clipAction(c);
 a.osso=n=>{let b=null;m.traverse(o=>{if(o.isBone&&o.name===n)b=o});return b};
 if(a.tipo==="cane"){a.ossoTesta=a.osso("testa");a.tBase=new THREE.Quaternion();a.tScritta=new THREE.Quaternion(2,0,0,0)}
 a.vestito=true}
function clip(a,nome,sfuma){if(!a.vestito||a.clip===nome)return;const dopo=a.azioni[nome];if(!dopo)return;
 const prima=a.azioni[a.clip];dopo.reset();dopo.setEffectiveWeight(1);dopo.time=R0()*dopo.getClip().duration;dopo.play();
 if(prima)prima.crossFadeTo(dopo,sfuma==null?.3:sfuma,false);a.clip=nome}
function caricaAnimali(carica){const prese={};
 for(const a of ANI){const sp=a.specie;if(!sp)continue;
  (prese[sp]=prese[sp]||carica(sp+".glb")).then(gl=>vesti(a,gl)).catch(()=>{/* resta la bestia disegnata */})}}
function aniTick(dt,T){
 const fuori=FUORI.visible;
 for(const a of ANI){if(a.dentro?fuori:!fuori)continue;a.t+=dt;const v=a.vestito;
  if(a.tipo==="pulcino"){const tg=tmpV.copy(a.madre.g.position).add(a.off);const d=tg.sub(a.g.position);d.y=0;const L=d.length();
   const va=L>.05&&!calmo;
   if(va){a.g.position.addScaledVector(d.normalize(),Math.min(L,dt*(L>.5?.9:.3)));a.g.rotation.y=Math.atan2(d.x,d.z)}
   a.g.position.y=altezza(a.g.position.x,a.g.position.z)+(v?0:Math.abs(Math.sin(a.t*9))*.02*(L>.1?1:0));
   if(v){if(va&&L>.12)clip(a,"cammina",.15);else if(a.clip==="cammina"||!a.clip||R0()<dt*.3)clip(a,R0()<.5?"becca":"ferma",.25);a.mixer.update(dt)}
   continue}
  if(a.tipo==="gallina"||a.tipo==="asino"){
   const d=tmpV.copy(a.tg).sub(a.g.position);d.y=0;const L=d.length();const ferma=a.becca>0||a.bruca>0;let va=false;
   if(a.tipo==="gallina"&&a.becca>0){a.becca-=dt;if(!v)a.testa.rotation.x=.9*Math.max(0,Math.sin(a.t*14))}else if(a.tipo==="gallina"&&!v)a.testa.rotation.x=0;
   if(a.tipo==="asino"){if(a.bruca>0)a.bruca-=dt;if(!v){a.testa.rotation.x+=((a.bruca>0?1.1:0)-a.testa.rotation.x)*dt*2;a.coda.rotation.z=.25*Math.sin(a.t*1.3)}}
   if(!ferma&&L>.08&&!calmo){va=true;d.normalize();a.g.position.addScaledVector(d,dt*a.vel);let df=Math.atan2(d.x,d.z)-a.g.rotation.y;df=Math.atan2(Math.sin(df),Math.cos(df));a.g.rotation.y+=df*Math.min(1,dt*5);
    if(!v)(a.gambe||[]).forEach((gm,i)=>gm.rotation.x=.5*Math.sin(a.t*(a.tipo==="asino"?5:10)+i*Math.PI))}
   else{if(!v)(a.gambe||[]).forEach(gm=>gm.rotation.x=0);
    if(!ferma&&R0()<dt*.4){const z=a.zona;a.tg.set(z[0]+R0()*(z[1]-z[0]),0,z[2]+R0()*(z[3]-z[2]));if(a.tipo==="gallina"&&R0()<.6)a.becca=1+R0()*1.5;if(a.tipo==="asino"&&R0()<.6)a.bruca=4+R0()*5}}
   a.g.position.y=altezza(a.g.position.x,a.g.position.z);
   if(v){clip(a,va?"cammina":a.becca>0?"becca":a.bruca>0?"bruca":"ferma");a.mixer.update(dt)}}
  if(a.tipo==="gatto"){if(!a.dentro)a.g.position.y=altezza(a.g.position.x,a.g.position.z)+(a.sopra||0);
   if(v){clip(a,"dorme");a.mixer.update(dt)}
   else{a.coda.rotation.z=.4*Math.sin(a.t*.6);a.corpo.scale.y=1+.03*Math.sin(a.t*1.8);a.corpo.position.y=-.06;a.testa.rotation.x=.4}}
  if(a.tipo==="cane"){const vicino=N.position.distanceTo(a.g.position)<4;a.g.position.y=altezza(a.g.position.x,a.g.position.z);
   if(v){clip(a,vicino?"scodinzola":"sdraiato",.5);a.mixer.update(dt);
    // la testa segue la nonna, sommata alla clip: si riparte dalla posa della clip (stesso rimedio della nonna)
    const o=a.ossoTesta;if(o){const q=o.quaternion;if(a.tScritta.equals(q))q.copy(a.tBase);a.tBase.copy(q);
     if(vicino){const l=a.g.worldToLocal(tmpV2.copy(N.position));a.guarda=(a.guarda||0)+(Math.max(-.7,Math.min(.7,Math.atan2(l.x,l.z)))-(a.guarda||0))*Math.min(1,dt*4)}
     else a.guarda=(a.guarda||0)*(1-Math.min(1,dt*2));
     if(a.guarda){o.parent.getWorldQuaternion(qA).invert();q.premultiply(qB.setFromAxisAngle(tmpV2.set(0,1,0).applyQuaternion(qA),a.guarda))}a.tScritta.copy(q)}}
   else{a.corpo.scale.y=1+.025*Math.sin(a.t*1.6);
    a.coda.rotation.z=(vicino?.7:.25)*Math.sin(a.t*(vicino?16:3));a.testa.rotation.x+=((vicino?-.2:.35)-a.testa.rotation.x)*dt*3;a.gambe.forEach(gm=>gm.rotation.x=1.4);a.corpo.position.y=-.1*a.s;
    if(vicino){const l=a.g.worldToLocal(N.position.clone());a.testa.rotation.y=Math.max(-.8,Math.min(.8,Math.atan2(l.x,l.z)))}}}
 }}

/* =========================================================
   LA NONNA (disegnata con primitive: si vede solo finché non arriva il GLB, o se non arriva)
   ========================================================= */
const skin=M({color:0xd9a07a,roughness:.62}),skinD=M({color:0xc58a63,roughness:.65}),hairM=M({color:0xd8d3cc,roughness:.75}),
 dressM=M({color:0x24222b,roughness:.85}),apronM=M({map:tApron,roughness:.85}),stock=M({color:0x3a3530,roughness:.7}),shoe=M({color:0x1a1512,roughness:.5}),
 gold=M({color:0xe2b543,metalness:.8,roughness:.3}),eyeW=M({color:0xf4efe8,roughness:.3}),iris=M({color:0x3a2416,roughness:.2}),lipM=M({color:0xb0605a,roughness:.5}),mouthIn=M({color:0x4a1616,roughness:.8}),
 cheekM=M({color:0xe08f80,roughness:.6,transparent:true,opacity:.55}),browM=M({color:0x9c958c}),glassM=M({color:0x6b5a46,metalness:.6,roughness:.3});
const N=new THREE.Group();scene.add(N);
const hips=new THREE.Group();hips.position.y=.9;N.add(hips);
function leg(x){const p=new THREE.Group();p.position.set(x,0,0);hips.add(p);mesh(new THREE.CylinderGeometry(.05,.042,.86,10),stock,0,-.43,0,p);const s=mesh(box(.09,.07,.2),shoe,0,-.87,.04,p);return p}
const legL=leg(.085),legR=leg(-.085);
const skirt=mesh(new THREE.CylinderGeometry(.19,.31,.66,20,1,true),dressM,0,-.27,0,hips);skirt.material.side=THREE.DoubleSide;
const apronLow=mesh(new THREE.CylinderGeometry(.198,.315,.6,16,1,true,-1,2),apronM,0,-.26,0,hips);
const spine=new THREE.Group();hips.add(spine);
mesh(new THREE.CylinderGeometry(.165,.19,.5,18),dressM,0,.25,0,spine);
const bust=mesh(new THREE.SphereGeometry(.15,16,10),dressM,0,.31,.03,spine);bust.scale.set(1.15,.85,.95);
mesh(new THREE.CylinderGeometry(.172,.198,.42,16,1,true,-.8,1.6),apronM,0,.2,.012,spine);
mesh(new THREE.SphereGeometry(.13,12,8),apronM,0,.33,.06,spine).scale.set(.95,.8,.75);
for(const x of[-.07,.07]){const st=mesh(box(.025,.02,.26),apronM,x,.47,0,spine);st.rotation.x=.2}
for(const x of[-.17,.17])mesh(new THREE.SphereGeometry(.075,12,8),dressM,x,.43,0,spine);
mesh(new THREE.CylinderGeometry(.045,.05,.12,10),skinD,0,.55,0,spine);
const neckl=mesh(new THREE.TorusGeometry(.06,.008,6,20).rotateX(Math.PI/2.4),M({color:0xc4473a,roughness:.4}),0,.5,.02,spine);
// testa
const head=new THREE.Group();head.position.set(0,.66,0);spine.add(head);
const skull=mesh(new THREE.SphereGeometry(.112,24,18),skin,0,0,0,head);skull.scale.set(.93,1.1,1);
mesh(new THREE.SphereGeometry(.08,16,10),skin,0,-.06,.03,head).scale.set(1,.8,1);
const hairCap=mesh(new THREE.SphereGeometry(.12,24,14,0,Math.PI*2,0,Math.PI*.52),hairM,0,.012,-.012,head);hairCap.rotation.x=-.42;hairCap.scale.set(.96,1.08,1.02);
mesh(new THREE.SphereGeometry(.058,14,10),hairM,0,.08,-.09,head);
for(const x of[-.105,.105]){mesh(new THREE.SphereGeometry(.024,8,6),skinD,x,-.005,0,head).scale.set(.5,1,.8);mesh(new THREE.SphereGeometry(.008,8,6),gold,x*1.02,-.035,.005,head)}
const eyes=[];for(const x of[-.038,.038]){const e=new THREE.Group();e.position.set(x,.018,.088);head.add(e);
 mesh(new THREE.SphereGeometry(.017,12,8),eyeW,0,0,0,e,{cast:false}).scale.set(1,.75,.6);mesh(new THREE.SphereGeometry(.0095,10,8),iris,0,0,.008,e,{cast:false});mesh(new THREE.SphereGeometry(.0025,6,4),M({color:0xffffff,emissive:0xffffff}),.004,.004,.016,e,{cast:false});
 mesh(new THREE.SphereGeometry(.019,12,6,0,Math.PI*2,0,Math.PI*.45),skinD,0,.002,0,e,{cast:false}).scale.set(1,.8,.7);eyes.push(e);
 const b=mesh(box(.036,.006,.008),browM,x,.052,.1,head,{cast:false});b.rotation.z=x>0?-.18:.18;
 mesh(new THREE.TorusGeometry(.024,.0022,6,20),glassM,x,.016,.112,head,{cast:false});
 const tm=mesh(box(.002,.003,.11),glassM,x*2.6,.02,.06,head,{cast:false})}
mesh(box(.016,.003,.003),glassM,0,.02,.112,head,{cast:false});
const nose=mesh(new THREE.SphereGeometry(.019,12,8),skin,0,-.012,.106,head);nose.scale.set(.85,1.2,1);
for(const x of[-.055,.055])mesh(new THREE.SphereGeometry(.03,10,8),cheekM,x,-.03,.08,head,{cast:false});
const mouth=new THREE.Group();mouth.position.set(0,-.055,.094);head.add(mouth);
const mIn=mesh(new THREE.SphereGeometry(.022,12,8),mouthIn,0,0,0,mouth,{cast:false});mIn.scale.set(1.15,.15,.45);
const lipU=mesh(new THREE.CapsuleGeometry(.0055,.03,4,8).rotateZ(Math.PI/2),lipM,0,.005,.006,mouth,{cast:false});
const lipD=mesh(new THREE.CapsuleGeometry(.0065,.026,4,8).rotateZ(Math.PI/2),lipM,0,-.006,.006,mouth,{cast:false});
// braccia e mani
function makeArm(side){const sh=new THREE.Group();sh.position.set(.2*side,.43,0);spine.add(sh);
 mesh(new THREE.CapsuleGeometry(.052,.2,4,10),dressM,0,-.14,0,sh);
 const el=new THREE.Group();el.position.y=-.29;sh.add(el);
 mesh(new THREE.CapsuleGeometry(.038,.17,4,10),skin,0,-.12,0,el);mesh(new THREE.CylinderGeometry(.05,.046,.05,12),apronM,0,-.02,0,el);
 const wr=new THREE.Group();wr.position.y=-.25;el.add(wr);
 mesh(box(.072,.08,.03),skin,0,-.04,0,wr);
 const fingers=[];for(let i=0;i<4;i++){const f=new THREE.Group();f.position.set((-.026+i*.0175)*side,-.078,0);wr.add(f);mesh(new THREE.CapsuleGeometry(.0085,.036+(i===1||i===2?.008:0),3,6),skin,0,-.025,0,f,{cast:false});fingers.push(f)}
 const th=new THREE.Group();th.position.set(.036*side,-.03,.01);wr.add(th);mesh(new THREE.CapsuleGeometry(.009,.03,3,6),skin,0,-.02,0,th,{cast:false});th.rotation.z=.5*side;
 return{sh,el,wr,fingers,th,side}}
const armL=makeArm(1),armR=makeArm(-1);
N.traverse(o=>{if(o.isMesh)o.castShadow=true});

/* ---- posa ---- */
const KEYS=["sp","hp","hy","bob","legL","legR","skirt","mouth"];for(const s of["L","R"])for(const k of["sx","sy","sz","el","wx","wz","curl","thumb","point"])KEYS.push(s+k);
const cur={},tgt={};KEYS.forEach(k=>cur[k]=tgt[k]=0);
function rest(P){for(const k of KEYS)P[k]=0;for(const s of["L","R"]){P[s+"sz"]=.1;P[s+"el"]=-.18;P[s+"curl"]=.3;P[s+"thumb"]=.3}}
function arm(P,s,o){for(const k in o)P[s+k]=o[k]}
const sin=Math.sin,cos=Math.cos;
function actPose(P,a,t,spd){t*=spd;
 switch(a){
 case"knead":P.sp=.35;arm(P,"L",{sx:-.75+.22*sin(t*4),el:-.55,wx:-.4,curl:.5,sz:.15});arm(P,"R",{sx:-.75+.22*sin(t*4+3.1),el:-.55,wx:-.4,curl:.5,sz:.15});P.hp=.35;break;
 case"roll":P.sp=.3;{const v=.25*sin(t*2.6);arm(P,"L",{sx:-.85+v,el:-.35+v*.6,wx:-.2,curl:.3,sz:.22});arm(P,"R",{sx:-.85+v,el:-.35+v*.6,wx:-.2,curl:.3,sz:.22})}P.hp=.35;break;
 case"shape":P.sp=.28;arm(P,"L",{sx:-.7,el:-.6,curl:.6,sz:.12});arm(P,"R",{sx:-.7+.15*sin(t*6),el:-.6+.2*cos(t*6),curl:.6,sz:.12});P.hp=.35;break;
 case"cut":P.sp=.25;arm(P,"R",{sx:-.7+.35*Math.max(0,sin(t*7)),el:-.95,curl:.85,sz:.1});arm(P,"L",{sx:-.6,el:-.6,curl:.4,sz:.15});P.hp=.35;break;
 case"sprinkle":P.sp=.15;arm(P,"R",{sx:-1.15,el:-.7,wx:.3*sin(t*10),curl:.75,thumb:.9,sz:.1});arm(P,"L",{sx:-.6,el:-.5,curl:.3,sz:.15});P.hp=.3;break;
 case"stir":case"fry":P.sp=.2;{const f=a==="fry"?2.2:3.5;arm(P,"R",{sx:-.75+.18*cos(t*f),sz:.15+.2*sin(t*f),el:-.8,curl:.9,thumb:.8});arm(P,"L",{sx:-.2,sz:.35,el:-1.1,sy:-.6,curl:.4})}P.hp=.3;break;
 case"taste":{const p=(t%4)/4;P.sp=.1;arm(P,"R",p<.45?{sx:-.45,el:-2.2,sy:.5,curl:.8,thumb:.8}:{sx:-.75+.18*cos(t*3.5),sz:.25,el:-.8,curl:.9});arm(P,"L",{sx:-.2,sz:.35,el:-1.1,sy:-.6,curl:.4});P.hp=p<.45?-.1:.25}break;
 case"pick":P.sp=.85+.1*sin(t*1.5);arm(P,"L",{sx:-.5+.25*sin(t*3),el:-.3,curl:.4+.4*sin(t*3)});arm(P,"R",{sx:-.5+.25*sin(t*3+2),el:-.3,curl:.4+.4*sin(t*3+2)});P.hp=.2;break;
 case"oven":P.sp=.25;arm(P,"L",{sx:-1.25+.15*sin(t*1.6),el:-.15,curl:.6,sz:.15});arm(P,"R",{sx:-1.25+.15*sin(t*1.6),el:-.15,curl:.6,sz:.15});break;
 case"plate":P.sp=.05;arm(P,"L",{sx:-.5,el:-1.05,sy:-.3,curl:.2,sz:.15});arm(P,"R",{sx:-.5,el:-1.05,sy:-.3,curl:.2,sz:.15});P.hp=.15;break;
 case"water":P.sp=.2;{const u=sin(t*2.5)*.5+.5;arm(P,"L",{sx:-1.7+.8*u,el:-.4,curl:.9,sz:.1});arm(P,"R",{sx:-.9-.8*u,el:-.4,curl:.9,sz:.1})}P.hp=-.1;break;
 case"pour":P.sp=.2;arm(P,"R",{sx:-.95,el:-.6,wz:.6+.3*sin(t*2),curl:.7});arm(P,"L",{sx:-.6,el:-.9,curl:.5});P.hp=.25;break;
 case"cheer":{arm(P,"L",{sx:-2.4+.3*sin(t*8),sz:.5,el:-.4,curl:0,thumb:0});arm(P,"R",{sx:-2.4+.3*sin(t*8+1),sz:.5,el:-.4,curl:0,thumb:0});P.sp=-.08;P.bob=.03*Math.abs(sin(t*8))}break;
 default:/*wait*/ arm(P,"L",{sx:-.35,sy:-.9,el:-1.45,curl:.4,sz:.15});arm(P,"R",{sx:-.35,sy:-.9,el:-1.45,curl:.4,sz:.15});P.sp=.02}
}
const GESTI=["aperte","borsa","indica","gira","conta","giunte","aperte","borsa"];
function gesture(P,g,t,oneHand){
 const L=oneHand?null:"L";
 switch(g){
 case"aperte":for(const[s,ph]of[["R",0],["L",1.3]]){if(s==="L"&&!L)continue;arm(P,s,{sx:-.55+.14*sin(t*3+ph),sz:.45+.12*sin(t*2.2+ph),el:-.95+.15*sin(t*3.3+ph),wz:.35,wx:-.2,curl:.05,thumb:.1})}P.sp=-.03;break;
 case"borsa":arm(P,"R",{sx:-.62,el:-1.55+.2*sin(t*13),sy:.35,curl:1.15,thumb:1.2,wx:.25});if(L)arm(P,"L",{sx:-.2,sz:.25,el:-.6,curl:.3});break;
 case"indica":arm(P,"R",{sx:-1.25+.12*sin(t*3),el:-.35,sz:.1,point:1,curl:1,thumb:.9});if(L)arm(P,"L",{sx:-.3,el:-.8,curl:.4,sz:.2});break;
 case"gira":for(const[s,ph]of[["R",0],["L",Math.PI]]){if(s==="L"&&!L)continue;arm(P,s,{sx:-.55+.22*cos(t*5+ph),sz:.25+.2*sin(t*5+ph),el:-1.1+.22*sin(t*5+ph),curl:.15,wz:.4})}break;
 case"conta":arm(P,"R",{sx:-.62,el:-1.3+.08*sin(t*7),sy:.55,point:1,curl:1,thumb:.9});if(L)arm(P,"L",{sx:-.72,el:-1.05,sy:-.35,curl:.1,thumb:0,wz:.6});break;
 case"giunte":for(const s of["R","L"]){if(s==="L"&&!L)continue;arm(P,s,{sx:-.72+.15*sin(t*8),sy:-.65,el:-1.6,curl:.1,thumb:.1})}P.hp=-.08;break;
 }}

/* ---- la nonna sul percorso ----
   Il cammino è una fila di pezzi (NS.pezzi):
   - «via»: un tratto da camminare, già liscio: un arco alla partenza, archi agli angoli, campionato ogni 2 cm con
     direzione, curvatura e velocità (accelera, rallenta in curva e prima di fermarsi). Mentre cammina guarda sempre
     dove va, e la camminata va al passo della velocità (la clip Walking accelera e rallenta con lei): i piedi non
     scivolano.
   - «gira»: si volta sul posto a piccoli passi (GiraS45…GiraD135, Gira180 di scene_base.py), mai ruotando sui piedi
     fermi. La clip muove i piedi; la direzione del corpo la porta qui il gioco, con lo stesso profilo della clip.
   - «porta»: il portale di casa. Il buio scende mentre cammina verso la porta e si alza mentre cammina già dall'altra parte.
   Arriva alla postazione da dietro, con 70 cm in linea retta nella direzione del gesto: si ferma già girata giusta. */
const NS={pos:new V3(0,0,.7),face:Math.PI,nodo:"pozzo",station:"pozzo",act:"water",walkPh:0,moving:false,boostT:0,cheerT:0,gest:"aperte",gestT:0,blinkT:2,blink:0,lookCamT:0,idleT:8,dentro:false,prima:"",giri:1,giriDi:"",oltreT:0,
 pezzi:[],v:0,verso:"",voluto:null,attesaPorta:0};
N.position.copy(NS.pos);N.rotation.y=NS.face;
// vNat: la velocità a cui la clip Walking (0,8 s, un passo per lato) non fa scivolare i piedi a timeScale 1, misurata dal
// banco di prova (strumenti/prova-nonna-mondo.mjs: «velocitaNaturaleMps»). Le curve: raggio 0,8 m fuori, 0,4 dentro.
const CAMM={passo:.02,vF:1.3,vD:1.05,acc:1.6,dec:1.4,lat:1.2,curvaF:.65,curvaD:.5,rF:.8,rD:.4,vMin:.07,avvicina:.7,
 soglia:30*Math.PI/180,spigolo:125*Math.PI/180,vNat:1.766,giri:[45,90,135,180],profilo:[.06,.94],liscia:.16};
const avvolgi=a=>Math.atan2(Math.sin(a),Math.cos(a)),rotta=(a,b)=>Math.atan2(b.x-a.x,b.z-a.z);
// il profilo del giro: lo stesso di profilo_giro() in scene_base.py (smootherstep fra 6% e 94% della clip)
function profiloGiro(u){const[a,b]=CAMM.profilo,x=Math.max(0,Math.min(1,(u-a)/(b-a)));return x*x*x*(x*(x*6-15)+10)}
// un giro sul posto di «ang» radianti (+ a sinistra). esatto=false: si gira dell'angolo della clip più vicina e il resto
// lo fa l'arco di partenza (i piedi della clip combaciano col corpo); esatto=true: si gira proprio di «ang».
function pezzoGira(ang,esatto){
 const g=Math.abs(ang)*180/Math.PI;let a=CAMM.giri[0];for(const x of CAMM.giri)if(Math.abs(x-g)<Math.abs(a-g))a=x;
 const nome=a===180?"Gira180":(ang>=0?"GiraS":"GiraD")+a,az=G.azioni[nome];
 // Gira180 si volta a sinistra: mezzo giro a destra lo fa dall'altra parte (si arriva girata uguale)
 let fatto=esatto?ang:(ang>=0?1:-1)*a*Math.PI/180;if(a===180&&fatto<0)fatto+=2*Math.PI;
 return{tipo:"gira",ang:fatto,clip:az?nome:"",dur:az?az.getClip().duration:.5+Math.abs(fatto)/Math.PI*.8,t:0,h0:0}}
// un tratto da camminare: g sono i punti {x,z,nodo}, h0 la direzione di partenza (null: quella del primo tratto),
// v0 la velocità di partenza; continua: alla fine non si ferma (il portale). Rende la direzione d'arrivo.
function pezzoVia(P,g,h0,v0,dentro,continua){
 const pt=[g[0]];for(let i=1;i<g.length;i++){const q=pt[pt.length-1];if(Math.hypot(g[i].x-q.x,g[i].z-q.z)>.01)pt.push(g[i]);else if(g[i].nodo)q.nodo=g[i].nodo}
 if(pt.length<2)return h0==null?NS.face:h0;
 const R=dentro?CAMM.rD:CAMM.rF,ds=CAMM.passo,X=[],Z=[],H=[],K=[],marchi=[];
 let h=h0==null?rotta(pt[0],pt[1]):h0;
 // ferma e girata lontano dal primo tratto: si volta prima a passi
 const r0=avvolgi(rotta(pt[0],pt[1])-h);
 if(v0<.2&&Math.abs(r0)>CAMM.soglia){const gp=pezzoGira(r0,false);P.push(gp);h=avvolgi(h+gp.ang)}
 let x=pt[0].x,z=pt[0].z;X.push(x);Z.push(z);H.push(h);K.push(0);
 const metti=(nx,nz,nh,k)=>{x=nx;z=nz;h=nh;X.push(x);Z.push(z);H.push(h);K.push(k)};
 // arco di partenza: curva verso il primo punto con curvatura al più 1/R (più stretta se il punto è vicino)
 {const Tp=pt[1],d=Math.hypot(Tp.x-x,Tp.z-z),e0=avvolgi(Math.atan2(Tp.x-x,Tp.z-z)-h);
  if(Math.abs(e0)>.004){const Rr=Math.max(.15,Math.min(R,d/(2*Math.sin(Math.min(Math.abs(e0),Math.PI/2)))*.6)),dmax=ds/Rr,nmax=Math.ceil((d+2)/ds);
   for(let i=0;i<nmax;i++){const e=avvolgi(Math.atan2(Tp.x-x,Tp.z-z)-h);if(Math.abs(e)<.003)break;const dh=Math.sign(e)*Math.min(Math.abs(e),dmax),hm=h+dh/2;
    metti(x+Math.sin(hm)*ds,z+Math.cos(hm)*ds,h+dh,Math.abs(dh)/ds)}}}
 const dritto=(tx,tz)=>{const L=Math.hypot(tx-x,tz-z);if(L<1e-4)return;const n=Math.max(1,Math.ceil(L/ds)),hh=Math.atan2(tx-x,tz-z),x0=x,z0=z;
  for(let j=1;j<=n;j++)metti(x0+(tx-x0)*j/n,z0+(tz-z0)*j/n,hh,0)};
 let i=1;
 for(;i<pt.length-1;i++){const A=pt[i],B=pt[i+1],ha=Math.atan2(A.x-x,A.z-z),hb=rotta(A,B),d=avvolgi(hb-ha);
  const Lin=Math.hypot(A.x-x,A.z-z),Lout=Math.hypot(B.x-A.x,B.z-A.z);
  if(Math.abs(d)>CAMM.spigolo){   // spigolo troppo stretto per una curva: si ferma, si volta a passi e riparte
   dritto(A.x,A.z);if(A.nodo)marchi.push([X.length-1,A.nodo]);break}
  if(Math.abs(d)<.01){dritto(A.x,A.z);if(A.nodo)marchi.push([X.length-1,A.nodo]);continue}
  const tg=Math.tan(Math.abs(d)/2);let t=R*tg;t=Math.min(t,.9*Lin,.5*Lout);const Rr=t/tg;
  dritto(A.x-Math.sin(ha)*t,A.z-Math.cos(ha)*t);
  const n=Math.max(2,Math.ceil(Rr*Math.abs(d)/ds)),dh=d/n,pas=Rr*Math.abs(d)/n,ex=A.x+Math.sin(hb)*t,ez=A.z+Math.cos(hb)*t;
  for(let j=1;j<=n;j++){const hm=h+dh/2;if(j===n)metti(ex,ez,hb,1/Rr);else metti(x+Math.sin(hm)*pas,z+Math.cos(hm)*pas,h+dh,1/Rr);if(A.nodo&&j===Math.ceil(n/2))marchi.push([X.length-1,A.nodo])}}
 const spezza=i<pt.length-1;
 if(!spezza){const U=pt[pt.length-1];dritto(U.x,U.z);if(U.nodo)marchi.push([X.length-1,U.nodo])}
 // la direzione del corpo entra ed esce dalle curve a poco a poco (media su ±CAMM.liscia m): fra un tratto dritto e un
 // arco la curvatura cambia di colpo e il corpo, girando all'improvviso, darebbe uno scatto a spalle e mani. Inizio e
 // fine restano quelli giusti (arriva girata verso il lavoro).
 {const m=Math.round(CAMM.liscia/ds),n=H.length;for(let j=1;j<n;j++)H[j]=H[j-1]+avvolgi(H[j]-H[j-1]);
  const c=H.slice();for(let j=1;j<n-1;j++){const w=Math.min(m,j,n-1-j);let a=0;for(let q=j-w;q<=j+w;q++)a+=c[q];H[j]=a/(2*w+1)}}
 // la velocità: avanti accelera (e in curva non supera la spinta laterale), indietro frena in tempo per l'arrivo
 const n=X.length,S=new Float32Array(n),V=new Float32Array(n),vm=dentro?CAMM.vD:CAMM.vF,vc=dentro?CAMM.curvaD:CAMM.curvaF;
 for(let j=1;j<n;j++)S[j]=S[j-1]+Math.hypot(X[j]-X[j-1],Z[j]-Z[j-1]);
 const lim=j=>K[j]>1e-3?Math.min(vm,Math.max(vc,Math.sqrt(CAMM.lat/K[j]))):vm;
 V[0]=Math.min(v0,vm);for(let j=1;j<n;j++)V[j]=Math.min(lim(j),Math.sqrt(V[j-1]*V[j-1]+2*CAMM.acc*(S[j]-S[j-1])));
 V[n-1]=continua&&!spezza?Math.min(V[n-1],vm):0;for(let j=n-2;j>=0;j--)V[j]=Math.min(V[j],Math.sqrt(V[j+1]*V[j+1]+2*CAMM.dec*(S[j+1]-S[j])));
 P.push({tipo:"via",X:new Float32Array(X),Z:new Float32Array(Z),H:new Float32Array(H),S,V,L:S[n-1],marchi,j:0,s:0,continua:continua&&!spezza});
 if(spezza){const A=pt[i],hb=rotta(A,pt[i+1]);P.push(pezzoGira(avvolgi(hb-h),true));return pezzoVia(P,pt.slice(i),hb,0,dentro,continua)}
 return H[n-1]}
// il piano intero: dal punto in cui è (s0: x, z, h, v, dentro, da = l'ultimo nodo passato) lungo la strada fino a «meta»
function pianifica(s0,strada,meta){
 const P=[],st=ST[meta];let g=[{x:s0.x,z:s0.z,nodo:null}],h=s0.h,v=s0.v,dentro=s0.dentro,prec=s0.da;
 for(const n of strada){const q=NODI[n].p;
  if(prec&&passaPorta(prec,n)){pezzoVia(P,g,h,v,dentro,true);P.push({tipo:"porta",verso:n});g=[{x:q.x,z:q.z,nodo:n}];dentro=NODI[n].dentro;h=null;v=dentro?CAMM.vD:CAMM.vF}
  else g.push({x:q.x,z:q.z,nodo:n});prec=n}
 // l'avvicinamento: un punto 70 cm dietro la postazione, se ci si arriva senza spigoli
 if(st&&g.length>=2){const S=g[g.length-1],f=st.face,A={x:S.x-Math.sin(f)*CAMM.avvicina,z:S.z-Math.cos(f)*CAMM.avvicina,nodo:null},Q=g[g.length-2];
  if(Math.hypot(A.x-Q.x,A.z-Q.z)>.35&&Math.abs(avvolgi(f-rotta(Q,A)))<=CAMM.spigolo&&Math.hypot(S.x-Q.x,S.z-Q.z)>CAMM.avvicina)g.splice(g.length-1,0,A)}
 const hf=g.length>=2?pezzoVia(P,g,h,v,dentro,false):(h==null?NS.face:h);
 // se arriva storta (o non si è mossa), l'ultimo giro a passi
 if(st){const r=avvolgi(st.face-hf);if(Math.abs(r)>CAMM.soglia)P.push(pezzoGira(r,true))}
 return P}
// va a «name» per fare «act». Mentre è nel gesto di un luogo aspetta di avere le mani libere (vedi puoLasciare);
// mentre si volta o passa la porta, la nuova meta aspetta la fine del pezzo.
function goTo(name,act){
 if(name==="tavola"&&act==="cut"&&ST.tagliere)name="tagliere";      // a tagliare si sposta al tagliere
 const s=ST[name];if(!s)return;
 if(NS.station===name&&!NS.moving){NS.act=act||"wait";NS.voluto=null;return}
 const p0=NS.pezzi[0];
 if(!NS.moving&&!puoLasciare()||NS.moving&&p0&&p0.tipo!=="via"||PORTA.attiva){NS.voluto={name,act};return}
 NS.voluto=null;NS.act=act||"wait";
 if(NS.station!==name)NS.prima=NS.station;
 NS.station=name;ripianifica()}
function ripianifica(){
 const meta=NS.station,p0=NS.pezzi[0];
 if(!NS.moving||!p0||p0.tipo!=="via"){const str=NS.nodo===meta?[meta]:percorso(NS.nodo,meta);NS.pezzi=pianifica({x:NS.pos.x,z:NS.pos.z,h:N.rotation.y,v:0,dentro:NS.dentro,da:NS.nodo},str,meta)}
 else{   // sta camminando: o va avanti fino al prossimo nodo, o (se è molto più corto) frena, si volta e torna indietro
  const lung=(da,a)=>{const p=percorso(da,a);let L=0,q=NODI[da].p;for(const n of p){L+=passaPorta(da,n)?2:NODI[n].p.distanceTo(q);q=NODI[n].p;da=n}return L};
  const verso=versoDi(p0)||NS.nodo,avanti=Math.hypot(NODI[verso].p.x-NS.pos.x,NODI[verso].p.z-NS.pos.z)+(verso===meta?0:lung(verso,meta)),
   indietro=Math.hypot(NODI[NS.nodo].p.x-NS.pos.x,NODI[NS.nodo].p.z-NS.pos.z)+(NS.nodo===meta?0:lung(NS.nodo,meta));
  const h=N.rotation.y,v=NS.v;
  if(indietro<avanti-1&&NS.nodo!==verso){
   const db=v*v/(2*CAMM.dec),bx=NS.pos.x+Math.sin(h)*db,bz=NS.pos.z+Math.cos(h)*db,P=[];
   pezzoVia(P,[{x:NS.pos.x,z:NS.pos.z},{x:bx,z:bz}],h,v,NS.dentro,false);
   NS.pezzi=P.concat(pianifica({x:bx,z:bz,h,v:0,dentro:NS.dentro,da:NS.nodo},[NS.nodo].concat(NS.nodo===meta?[]:percorso(NS.nodo,meta)),meta))}
  else NS.pezzi=pianifica({x:NS.pos.x,z:NS.pos.z,h,v,dentro:NS.dentro,da:NS.nodo},(verso===NS.nodo?[]:[verso]).concat(verso===meta?[]:percorso(verso,meta)),meta)}
 NS.moving=NS.pezzi.length>0;if(NS.pezzi[0])avviaPezzo();
 if(!NS.moving)NS.face=ST[meta].face}
// nel gesto di un luogo può andarsene solo con le mani libere (gli intervalli «libera» della scena): così il secchio,
// il mestolo o la cicoria non le volano via di mano. Se il prossimo intervallo è lontano, il gesto accelera un po'.
function puoLasciare(){if(G.saluto&&G.saluto.tutto)return false;   // finisce di salutare, poi va
 const g=gestoQui();if(!g||G.stato!==g||!G.azioni[g])return true;
 const t=G.azioni[g].time,lib=(ANCORE[NS.station]&&ANCORE[NS.station].userData.libera)||[];return!lib.length||lib.some(([a,b])=>t>=a&&t<=b)}
function attesaLibera(){const g=gestoQui(),az=g&&G.azioni[g];if(!az||G.stato!==g)return 0;const t=az.time,d=az.getClip().duration,lib=(ANCORE[NS.station]&&ANCORE[NS.station].userData.libera)||[];
 let m=Infinity;for(const[a]of lib){const w=a>=t?a-t:a+d-t;if(w<m)m=w}return m}
// il portale: dissolvenza, salto dentro/fuori casa, dissolvenza. Dentro si entra solo quando gli interni sono arrivati.
const velo=document.createElement("div");velo.setAttribute("aria-hidden","true");
velo.style.cssText="position:fixed;inset:0;background:#120d08;opacity:0;pointer-events:none;transition:opacity .35s;z-index:0";
canvas.insertAdjacentElement("afterend",velo);
const PORTA={attiva:false,fase:"",t:0};
// dentro casa il cielo non si vede (porte e finestre hanno i loro pannelli di luce): non si disegna, stelle comprese
function dentroFuori(d){NS.dentro=d;INT.visible=d;FUORI.visible=!d;sky.visible=!d}
function avviaPezzo(){const p=NS.pezzi[0];if(p.tipo==="gira"){p.t=0;p.h0=N.rotation.y}}
function prossimoPezzo(){NS.pezzi.shift();
 if(NS.pezzi[0])avviaPezzo();else{NS.moving=false;NS.v=0;NS.face=ST[NS.station]?ST[NS.station].face:N.rotation.y}}
// il prossimo nodo verso cui cammina (per cambiare strada a metà)
function versoDi(p){if(!p||p.tipo!=="via")return"";const m=p.marchi.find(([k])=>p.S[k]>p.s);if(m)return m[1];
 const q=NS.pezzi.find((x,i)=>i>0&&x.tipo==="via"&&x.marchi.length);return q?q.marchi[0][1]:NS.station}
function muovi(dt){
 if(PORTA.attiva&&PORTA.fase==="luce"){PORTA.t+=dt;if(PORTA.t>.35)PORTA.attiva=false}
 // la meta che aspettava: le mani libere nel gesto, la fine del giro sul posto o della porta
 if(NS.voluto&&!PORTA.attiva){const p0=NS.pezzi[0];if(NS.moving?p0&&p0.tipo==="via":puoLasciare()){const v=NS.voluto;NS.voluto=null;goTo(v.name,v.act)}}
 // aspettando le mani libere, un gesto lungo accelera un poco (mai durante il saluto, che lo ferma)
 {const g=gestoQui(),az=g&&G.stato===g&&G.azioni[g];if(az&&!G.saluto)az.timeScale=NS.voluto&&attesaLibera()>4?1.35:1}
 if(!NS.moving){NS.v=0;return}
 const p=NS.pezzi[0];if(!p){NS.moving=false;return}
 if(p.tipo==="gira"){NS.v=0;p.t+=dt;const u=Math.min(1,p.t/p.dur);NS.face=avvolgi(p.h0+p.ang*profiloGiro(u));N.rotation.y=NS.face;if(p.t>=p.dur)prossimoPezzo();return}
 if(p.tipo==="porta"){NS.v=0;
  if(!PORTA.attiva){PORTA.attiva=true;PORTA.fase="buio";PORTA.t=0;velo.style.opacity=1}
  PORTA.t+=dt;const n=NODI[p.verso];
  if(n.dentro&&!INTERNI.pronto){if(INTERNI.errore||PORTA.t>25){PORTA.attiva=false;velo.style.opacity=0;NS.pezzi=[];NS.moving=false;NS.voluto=null;NS.station="";goTo("pozzo","water")}return}
  if(PORTA.t<.36)return;
  NS.nodo=p.verso;dentroFuori(n.dentro);NS.pos.set(n.p.x,n.dentro?INT_Y:altezza(n.p.x,n.p.z),n.p.z);
  const q=NS.pezzi[1];if(q&&q.tipo==="via"){NS.face=q.H[0];N.rotation.y=NS.face;NS.v=q.V[0]}N.position.copy(NS.pos);
  camSalta();velo.style.opacity=0;PORTA.fase="luce";PORTA.t=0;prossimoPezzo();return}
 // un tratto di strada
 const v=Math.max(CAMM.vMin,p.V[p.j]+(p.V[Math.min(p.j+1,p.V.length-1)]-p.V[p.j])*Math.min(1,(p.s-p.S[p.j])/Math.max(1e-6,p.S[Math.min(p.j+1,p.S.length-1)]-p.S[p.j])));
 p.s+=v*dt;NS.v=v;NS.walkPh+=dt*v*5.4;
 while(p.j<p.S.length-2&&p.S[p.j+1]<=p.s)p.j++;
 for(const[k,nodo]of p.marchi)if(k<=p.j+1&&p.S[k]<=p.s){NS.nodo=nodo}
 NS.verso=versoDi(p);
 // il buio comincia mentre cammina verso la porta
 const dopo=NS.pezzi[1];if(dopo&&dopo.tipo==="porta"&&!PORTA.attiva&&p.L-p.s<=v*.4){PORTA.attiva=true;PORTA.fase="buio";PORTA.t=0;velo.style.opacity=1}
 if(p.s>=p.L){const k=p.X.length-1;NS.pos.x=p.X[k];NS.pos.z=p.Z[k];NS.face=p.H[k];N.rotation.y=NS.face;
  if(dopo&&dopo.tipo==="porta"){PORTA.t=.36}prossimoPezzo();return}
 const j=p.j,j1=Math.min(j+1,p.X.length-1),u=Math.min(1,(p.s-p.S[j])/Math.max(1e-6,p.S[j1]-p.S[j]));
 NS.pos.x=p.X[j]+(p.X[j1]-p.X[j])*u;NS.pos.z=p.Z[j]+(p.Z[j1]-p.Z[j])*u;NS.face=avvolgi(p.H[j]+avvolgi(p.H[j1]-p.H[j])*u);N.rotation.y=NS.face}

/* ---- farina (B4.7, D-77): granelli e nuvolette li disegna il sistema unico di effetti.js (FX, più sotto) ---- */
const tmpV=new V3();
// giu = l'altezza a cui il granello si posa e sparisce (se non detta: la spianatoia alla tavola, se no il pavimento)
function emitFlour(pos,n,spread,giu){if(!FX)return;if(giu===undefined)giu=NS.dentro?INT_Y+(NS.station==="tavola"&&!NS.moving?.87:.05):.05;FX.farina(pos,n,spread,giu)}

/* =========================================================
   GIORNO / NOTTE E VENTO
   ========================================================= */
/* =========================================================
   GIORNO / NOTTE E VENTO
   ========================================================= */
const now=new Date();const D={t:(now.getHours()+now.getMinutes()/60)/24,ff:null,day:0};
const VENTI=[["Scirocco",135],["Tramontana",0],["Maestrale",315],["Levante",90],["Libeccio",225],["Grecale",45]];
const PH=[["alba",.255],["giorno",.42],["tramonto",.735],["notte",.9]];
function phaseKey(t=D.t){return t>=.2&&t<.29?"alba":t>=.29&&t<.69?"giorno":t>=.69&&t<.77?"tramonto":"notte"}
const PHN={alba:"Alba",giorno:"Giorno",tramonto:"Tramonto",notte:"Notte"};
function avanzaFase(){const k=phaseKey(),i=PH.findIndex(p=>p[0]===k);let tg=PH[(i+1)%4][1];if(tg<D.t)tg+=1;D.ff=tg}
const KC={night:{top:col(0x070f24),hor:col(0x1a2747),sea:col(0x0a1826)},
 dawn:{top:col(0x47679a),hor:col(0xf2a983),sea:col(0x3d5d7c)},dusk:{top:col(0x334f86),hor:col(0xf07b45),sea:col(0x2c4866)},
 day:{top:col(0x2f74c8),hor:col(0xc5def0),sea:col(0x1d6c8c)}};
const tc1=new THREE.Color(),tc2=new THREE.Color(),tc3=new THREE.Color();
function lerpC(out,a,b,k){return out.copy(a).lerp(b,k)}
const windVec=new V3();let windName="Scirocco",windStr=.5;

/* =========================================================
   CAMERA E INTERAZIONE
   ========================================================= */
/* =========================================================
   CAMERA E INTERAZIONE
   ========================================================= */
const camS={yaw:0,pitch:0,zoom:1,pos:camera.position.clone(),look:new V3(0,1.4,0)};
const ptrs=new Map();let pinch0=0,zoom0=1,downAt=0,downPos=null,lastTap=0;
canvas.addEventListener("pointerdown",e=>{canvas.setPointerCapture(e.pointerId);ptrs.set(e.pointerId,{x:e.clientX,y:e.clientY});downAt=performance.now();downPos={x:e.clientX,y:e.clientY};
 if(ptrs.size===2){const[a,b]=[...ptrs.values()];pinch0=Math.hypot(a.x-b.x,a.y-b.y);zoom0=camS.zoom}});
canvas.addEventListener("pointermove",e=>{const p=ptrs.get(e.pointerId);if(!p)return;
 if(ptrs.size===1){camS.yaw-=(e.clientX-p.x)*.006;camS.pitch=Math.max(-.6,Math.min(.9,camS.pitch+(e.clientY-p.y)*.004))}
 p.x=e.clientX;p.y=e.clientY;
 if(ptrs.size===2){const[a,b]=[...ptrs.values()];camS.zoom=Math.max(.55,Math.min(2.2,zoom0*pinch0/Math.max(20,Math.hypot(a.x-b.x,a.y-b.y))))}});
const ray=new THREE.Raycaster(),ndc=new THREE.Vector2();
canvas.addEventListener("pointerup",e=>{ptrs.delete(e.pointerId);
 if(downPos&&performance.now()-downAt<300&&Math.hypot(e.clientX-downPos.x,e.clientY-downPos.y)<10){
  const t=performance.now();if(t-lastTap<320){camS.yaw=0;camS.pitch=0;camS.zoom=1}lastTap=t;
  ndc.set(e.clientX/innerWidth*2-1,-(e.clientY/innerHeight)*2+1);ray.setFromCamera(ndc,camera);
  // la nonna sul telefono è piccola: vale anche il tocco che le passa a un palmo
  const vicino=ray.ray.distanceSqToSegment(tmpV.copy(NS.pos).setY(NS.pos.y+.25),tmpV2.copy(NS.pos).setY(NS.pos.y+1.55))<.3*.3;
  if(vicino||ray.intersectObject(N,true).length){NS.lookCamT=4;ctx.toccoNonna&&ctx.toccoNonna()}}});
canvas.addEventListener("pointercancel",e=>ptrs.delete(e.pointerId));
canvas.addEventListener("wheel",e=>{e.preventDefault();camS.zoom=Math.max(.55,Math.min(2.2,camS.zoom*(1+e.deltaY*.001)))},{passive:false});

// il pannello copre il basso (telefono) o la destra (tablet e PC): sposto il centro della vista nella parte libera. Il
// pannello si trascina (blocco 6, D-84), quindi leggo quanto copre davvero invece di una misura fissa. gioco.js manda
// «nn:pannello» mentre lo si trascina o cambia misura: lì si ricalcola solo il centro, senza toccare la tela (cambiare la
// misura della tela a ogni fotogramma la svuota). #sheet è fixed: si guarda getClientRects, non offsetParent.
function centra(){const w=innerWidth,h=innerHeight,sh=$("#sheet"),r=sh&&sh.getClientRects().length?sh.getBoundingClientRect():null;let ox=0,oy=0;
 if(r&&r.width<w*.8)ox=Math.min(w*.3,Math.max(0,w-r.left)/2);   // pannello laterale a destra
 else if(r)oy=Math.min(h*.3,Math.max(0,h-r.top)/2);               // foglio che sale dal basso
 camera.setViewOffset(w,h,ox,oy,w,h);camera.updateProjectionMatrix()}
// cambiare la misura della tela la svuota e ricrea i buffer: se la misura è quella di prima (la barra degli indirizzi
// che si muove, un evento ripetuto) non si tocca niente
let tw=0,th=0;
function resize(){const w=innerWidth,h=innerHeight;if(w===tw&&h===th)return;tw=w;th=h;renderer.setSize(w,h,false);camera.aspect=w/h;camera.fov=w<h?56:44;centra()}
// ruotando il telefono la misura giusta arriva in ritardo (soprattutto su iPhone): si ricontrolla dopo un attimo
addEventListener("resize",resize);addEventListener("orientationchange",()=>setTimeout(resize,200));addEventListener("nn:pannello",centra);resize();

/* =========================================================
   CICLO PRINCIPALE
   ========================================================= */
const clock=new THREE.Clock();let T=0,frame=0;const headW=new V3(),handW=new V3(),fwd=new V3(),offV=new V3(),tmpV2=new V3();
let introT=0,fermaCam=false;
// la camera che la nonna vorrebbe adesso (posizione), con i limiti di stanza o di terreno
function camVoluta(out){
 if(introT>0){return out.set(NS.pos.x+24,NS.pos.y+20,NS.pos.z+30)}
 const s=ST[NS.station];
 if(NS.moving||!s){fwd.set(Math.sin(N.rotation.y),0,Math.cos(N.rotation.y));const dietro=NS.dentro?2.3:3.4,lato=NS.dentro?.9:1.6;
  offV.copy(fwd).multiplyScalar(dietro).add(tmpV2.set(fwd.z*lato,NS.dentro?1.6:1.75,-fwd.x*lato))}
 else offV.copy(s.cam);
 offV.applyAxisAngle(ASSE_Y,camS.yaw);offV.multiplyScalar(camS.zoom);offV.y+=camS.pitch*2;
 out.copy(NS.pos).add(offV);
 if(NS.dentro){const r=stanzaDi(NS.pos.x);out.x=Math.max(r.x0+.25,Math.min(r.x1-.25,out.x));out.z=Math.max(-2.55,Math.min(2.55,out.z));out.y=Math.max(INT_Y+.5,Math.min(INT_Y+3.2,out.y))}
 else out.y=Math.max(out.y,altezza(out.x,out.z)+.7,NS.pos.y+.4);
 return out}
// la camera va dove deve girando intorno alla nonna (angolo, distanza e altezza ciascuno per conto suo): quando deve
// passare dall'altra parte, per esempio dal davanti della tavola alle sue spalle mentre riparte, non le passa attraverso
function camVerso(want,k){const p=camS.pos,ox=p.x-NS.pos.x,oz=p.z-NS.pos.z,wx=want.x-NS.pos.x,wz=want.z-NS.pos.z,r0=Math.hypot(ox,oz),r1=Math.hypot(wx,wz);
 if(introT>0||r0<.05||r1<.05||r0>40){p.lerp(want,k);return}
 const a0=Math.atan2(ox,oz);let da=Math.atan2(wx,wz)-a0;da=Math.atan2(Math.sin(da),Math.cos(da));
 const a=a0+da*k,r=r0+(r1-r0)*k;p.set(NS.pos.x+Math.sin(a)*r,p.y+(want.y-p.y)*k,NS.pos.z+Math.cos(a)*r);
 if(NS.dentro){const st=stanzaDi(NS.pos.x);p.x=Math.max(st.x0+.25,Math.min(st.x1-.25,p.x));p.z=Math.max(-2.55,Math.min(2.55,p.z))}}
function testaW(out){return(G.testa&&G.pronta?G.testa.getWorldPosition(out):head.getWorldPosition(out))}
function camSalta(){camVoluta(camS.pos);camera.position.copy(camS.pos);testaW(camS.look);camS.look.y-=.12;camera.lookAt(camS.look)}
// solo per le prove (?prova=1): passo del mondo fisso e fotogrammi senza disegno, per misure che non dipendono
// da quanti fotogrammi al secondo fa il browser (senza scheda video sono 5-7 e il mondo rallenterebbe)
let DT_FISSO=0,NON_DISEGNARE=false;
// Contatore delle prove (solo con ?prova=1): fotogrammi al secondo, triangoli e chiamate dell'ultimo disegno, memoria
// stimata delle immagini sulla scheda video (KTX2: i byte dei livelli; le altre larghezza × altezza × 4, +33% per le mipmap;
// dal 15/12 anche gli atlanti degli impostori, che stanno nelle uniform e non nelle mappe del materiale) e MB scaricati.
// Si aggiorna due volte al secondo; la memoria si ricalcola ogni 3 s perché deve girare tutta la scena.
const CONTA=/[?&]prova=1/.test(location.search)?(()=>{
 const el=document.createElement("div");el.id="contatore";el.setAttribute("aria-hidden","true");document.body.appendChild(el);
 const MAPPE=["map","normalMap","roughnessMap","metalnessMap","aoMap","emissiveMap","alphaMap","bumpMap","lightMap"];
 let n=0,t0=performance.now(),mem=0,memT=-1e9;
 function memoria(){const viste=new Set();let b=0;scene.traverse(o=>{const ms=o.material?[].concat(o.material):[];
  for(const m of ms){const u=m.userData&&m.userData.imp;
   for(const t of MAPPE.map(k=>m[k]).concat(u?[u.uAtl.value,u.uAtlN.value]:[])){if(!t||viste.has(t))continue;viste.add(t);const im=t.image;
    // le tessiture KTX2 (compresse) pesano quanto i loro livelli già pronti; le altre RGBA, +33% per le mipmap
    if(t.mipmaps&&t.mipmaps.length&&t.mipmaps[0].data)b+=t.mipmaps.reduce((a,l)=>a+l.data.byteLength,0);
    else if(im&&im.width)b+=im.width*im.height*4*(t.generateMipmaps===false?1:1.33)}}});return b/1048576}
 function scaricati(){let b=0;for(const r of performance.getEntriesByType("resource"))b+=r.transferSize||r.encodedBodySize||0;return b/1048576}
 return()=>{n++;const t=performance.now();if(t-t0<500)return;const fps=n*1000/(t-t0);n=0;t0=t;
  if(t-memT>3000){mem=memoria();memT=t}
  const r=renderer.info.render;
  el.textContent=`${fps.toFixed(0)} fps · ${(r.triangles/1000).toFixed(0)}k triangoli · ${r.calls} chiamate · immagini ~${mem.toFixed(0)} MB · scaricati ${scaricati().toFixed(1)} MB`}
})():null;
// ombre del sole: la mappa da 2048 la ridisegno io (autoUpdate spento) solo quando la luce che la usa conta: vedi passo()
let ombreAgg=true,ombreN=0;
const LUCE_GIORNO=new THREE.Color(1,1,1),LUCE_CREP=new THREE.Color(1,.62,.42);
// oggetti di lavoro di passo() e camVoluta(): costanti a livello di modulo, così a ogni fotogramma non se ne crea nessuno
const BIANCO=new THREE.Color(1,1,1),SOLE_DIR=new V3(),VENTO_DA=new V3(),LOC_V=new V3(),ASSE_Y=new V3(0,1,0);
const TW_SUOLO=new THREE.Color(0xc4a07a);   // luce rimandata dal suolo caldo all'alba e al tramonto
function passo(){
 const dv=Math.min(clock.getDelta(),.05),dt=DT_FISSO||dv;T+=dt;frame++;
 ctx.tick&&ctx.tick(dt);
 aniTick(dt,T);if(introT>0)introT-=dt;

 /* giorno */
 if(D.ff!=null){D.t+=dt*.18;if(D.t>=D.ff){D.t=D.ff;D.ff=null}}else D.t+=dt/480;
 if(D.t>=1){D.t-=1;D.day++;if(D.ff!=null)D.ff-=1}   // senza questo, passando dalla notte all'alba il tempo correva per sempre
 const ang=(D.t-.25)*Math.PI*2,el=Math.sin(ang);
 const sd=SOLE_DIR.set(-Math.cos(ang),Math.max(-1,el)*.85,-.55).normalize();
 skyU.sunDir.value.copy(sd);skyU.moonDir.value.copy(sd).multiplyScalar(-1).setY(Math.abs(sd.y)*.9+.12).normalize();
 const dayK=THREE.MathUtils.smoothstep(el,-.05,.35),twK=1-Math.min(1,Math.abs(el)/.3),nightK=THREE.MathUtils.smoothstep(-el,-.02,.2);
 const morning=D.t<.5,tw=morning?KC.dawn:KC.dusk;
 FXS.notte=nightK;
 // quanto è illuminato un fumo qui (dentro: il fuoco e le lampade; fuori: dal blu della notte al giorno, caldo al crepuscolo)
 if(NS.dentro)FXS.luce.setRGB(.95,.78,.63);else{FXS.luce.setRGB(.10,.12,.18).lerp(LUCE_GIORNO,dayK);if(twK>0)FXS.luce.lerp(LUCE_CREP,twK*(1-nightK)*.5)}
 lerpC(tc1,KC.night.top,KC.day.top,dayK);lerpC(tc2,KC.night.hor,KC.day.hor,dayK);lerpC(tc3,KC.night.sea,KC.day.sea,dayK);
 tc1.lerp(tw.top,twK*.7);tc2.lerp(tw.hor,twK*.9);tc3.lerp(tw.sea,twK*.7);
 skyU.top.value.copy(tc1);skyU.hor.value.copy(tc2);scene.fog.color.copy(tc2);seaMat.color.copy(tc3);
 skyU.sunVis.value=THREE.MathUtils.smoothstep(el,-.12,.05);skyU.sunCol.value.setHSL(.09-twK*.04,.9,.6+dayK*.2);skyU.night.value=nightK;
 starMat.opacity=nightK*.9;stars.visible=starMat.opacity>.01;sky.position.copy(camera.position);   // di giorno le stelle non si disegnano
 sunDisc.position.copy(camera.position).addScaledVector(sd,800);sunDisc.material.color.setHSL(.1-twK*.05,1,.75+dayK*.15);sunDisc.visible=el>-.08;
 moon.position.copy(camera.position).addScaledVector(skyU.moonDir.value,820);moon.visible=nightK>.05;
 const isSun=el>-.04;const ld=isSun?sd:skyU.moonDir.value;
 FICO_SOLE.value=isSun?FICO_LUCE.sole:0;   // la correzione dei fichi lontani vale solo per il sole (D-86)
 sun.position.copy(N.position).addScaledVector(ld,70);sun.target.position.copy(N.position);
 sun.intensity=isSun?THREE.MathUtils.smoothstep(el,-.04,.25)*2.1:nightK*.32;
 sun.color.setHSL(isSun?.08+dayK*.03:.62,isSun?.85-dayK*.45:.4,isSun?.62+dayK*.25:.75);
 // all'alba e al tramonto (E5, D-62) il sole è basso e la luce del cielo deve tenere leggibili le ombre vicino alla camera
 const twL=twK*(1-nightK);
 hemi.color.copy(tc1).lerp(BIANCO,.5);hemi.groundColor.set(0x9a8462).lerp(TW_SUOLO,twL);hemi.intensity=.25+dayK*.38+nightK*.12+twL*.5;
 for(const m of RIFL.mat)m.envMapIntensity=m.userData.rifl*(.12+.88*dayK);
 renderer.toneMappingExposure=.9+dayK*.12+nightK*.35+twL*.3;
 const lampK=THREE.MathUtils.smoothstep(-el,-.15,.1);
 lanterna.intensity=lampK*2.4;
 // tempo della masseria: con le nuvole e la pioggia la luce cala
 if(AMB.tempo!=="sereno"){const k=AMB.tempo==="pioggia"?.4:.7;sun.intensity*=k;hemi.intensity*=.5+k*.5}
 // dentro casa: il sole entra poco (con le ombre lo ferma la volta), fanno luce il fuoco e le lampade
 if(NS.dentro){sun.intensity*=leggera?.0:.35;hemi.intensity=.18+dayK*.16;hemi.color.set(0xffe2c0);hemi.groundColor.set(0x6a5644);renderer.toneMappingExposure=1.05;
  const f=.8+.25*Math.sin(T*17)+.15*Math.sin(T*29);LI.fuoco.intensity=LI.fuoco.userData.base*(1+lampK*.3)*f;FUOCO_U.uT.value=T%600;FUOCO_U.uK.value=f;
  LI.cucina.intensity=LI.cucina.userData.base*(.75+lampK*.5);LI.sala.intensity=LI.sala.userData.base*(.75+lampK*.5);LI.cantina.intensity=LI.cantina.userData.base;
  LI.porta.intensity=LI.porta.userData.base*dayK;LI.porta.color.copy(tc2);
  // porta e finestre (D-106): l'emissione a 1,85 con il 40% di bianco bruciava il cielo in un bianco piatto; ora 1,3 al massimo
  // e il 15% di bianco, e il cielo azzurro del pannello (interni.py, sfondo_png) si legge a tutte le ore
  if(INTERNI.luceGiorno){for(const m of INTERNI.luceGiorno){m.emissive.copy(tc2).lerp(BIANCO,dayK*.15);m.emissiveIntensity=.25+dayK*1.05}}
 }
 // la mappa delle ombre si ridisegna solo se la luce del sole (o della luna) conta: ai crepuscoli, quando scende quasi a
 // zero, resta l'ultima, che con quella luce non si vede. Isteresi (si spegne sotto .02, si riaccende sopra .04) perché
 // non oscilli; ai primi due fotogrammi si disegna comunque. castShadow non si tocca: ricompilerebbe gli shader.
 ombreAgg=sun.intensity>(ombreAgg?.02:.04)||ombreN<2;if(ombreAgg)ombreN++;renderer.shadowMap.needsUpdate=ombreAgg;

 /* vento */
 const wi=D.day%VENTI.length;windName=VENTI[wi][0];const wa=VENTI[wi][1]*Math.PI/180;
 windStr=.45+.3*Math.sin(T*.13)+.15*Math.sin(T*.71);VEG.U.uT.value=T;VEG.U.uVento.value=windStr;
 const from=VENTO_DA.set(-Math.cos(wa),0,-Math.sin(wa)).normalize();windVec.copy(from).multiplyScalar(-windStr);
 // le nuvole scorrono col vento (il disegno si sposta al contrario del punto da cui si guarda), schiarite dal giorno
 {const u=skyU.uDeriva.value;u.x=(u.x-windVec.x*dt*.004)%300;u.y=(u.y-windVec.z*dt*.004)%300;
  const pio=AMB.tempo==="pioggia";skyU.nubeL.value.copy(tc2).lerp(BIANCO,(pio?.18:.42)*dayK+.12);
  if(twK>0)skyU.nubeL.value.lerp(skyU.sunCol.value,twK*.35);
  nubeT.copy(skyU.nubeL.value).multiplyScalar(pio?.55:.7);skyU.nubeO.value.copy(nubeT).lerp(tc1,.12)}

 /* mare */
 SEA_U.uT.value=T%3600;SEA_U.uA.value=.18+windStr*.35;
 SEA_U.uL.value=.16+.84*dayK;   // la schiuma prende la luce del giorno: di notte è scura come l'acqua (D-105)

 /* nonna: movimento */
 muovi(dt);
 const yT=NS.dentro?INT_Y:altezza(NS.pos.x,NS.pos.z);NS.pos.y+=(yT-NS.pos.y)*Math.min(1,dt*12);if(Math.abs(yT-NS.pos.y)>3)NS.pos.y=yT;
 // durante il saluto intero si volta verso chi gioca e poi torna al lavoro coi giri preparati da preparaVolta() (gli
 // oggetti restano dove sono: non ha niente in mano); se no guarda dove dice la postazione
 const sl=G.saluto;
 if(!NS.moving){if(sl&&sl.rot&&!G.forza)N.rotation.y=salutoRotta(sl);else N.rotation.y+=avvolgi(NS.face-N.rotation.y)*Math.min(1,dt*6)}
 N.position.copy(NS.pos);
 // attività quotidiana: quando non si cucina la nonna va da un posto all'altro (macchina a stati in nonna.js)
 // Dove ha un gesto suo riparte quando l'ha finito (una volta, a volte due) e mai a metà: nei primi istanti del giro
 // dopo ha le mani sul grembiule. Altrove resta un po' e poi va.
 // Se una meta chiesta aspetta le mani libere (NS.voluto) non ne sceglie un'altra: goTo la sovrascriverebbe e la
 // nonna, finito il gesto, andrebbe in un luogo a caso invece che dove l'ha mandata la ricetta o il tocco.
 if(!ctx.inCucina()&&!NS.moving&&!NS.voluto&&!PORTA.attiva&&!ctx.staParlando()&&!giroFermo&&MAS.pronto&&!G.saluto){
  const g=gestoQui(),az=g&&G.stato===g?G.azioni[g]:null;let via;
  if(az){if(NS.giriDi!==NS.station){NS.giriDi=NS.station;NS.giri=Math.random()<.35?2:1}via=G.cicli>=NS.giri&&az.time<.9}
  else{NS.idleT-=dt;via=NS.idleT<=0}
  if(via){NS.idleT=14+Math.random()*12;NS.giriDi="";const k=prossimoLuogo();if(k){goTo(k,AZ_GIRO[k]);ctx.suGiro&&ctx.suGiro(k)}}}

 /* nonna: posa (la nonna disegnata di riserva; con la nonna vera serve per lo sguardo) */
 rest(tgt);const tA=T*(1+(NS.boostT>0?1.2:0));if(NS.boostT>0)NS.boostT-=dt;
 const talk=ctx.staParlando();
 if(NS.moving){const ph=NS.walkPh;tgt.legL=.45*Math.sin(ph);tgt.legR=-.45*Math.sin(ph);tgt.bob=.018*Math.abs(Math.sin(ph));tgt.skirt=.06*Math.sin(ph);
  arm(tgt,"L",{sx:-.3*Math.sin(ph),el:-.35,sz:.12,curl:.4});arm(tgt,"R",{sx:.3*Math.sin(ph),el:-.35,sz:.12,curl:.4});tgt.sp=.06;
  if(talk){NS.gestT-=dt;if(NS.gestT<=0){NS.gest=GESTI[Math.floor(Math.random()*GESTI.length)];NS.gestT=1.3+Math.random()}gesture(tgt,NS.gest,T,true)}}
 else if(NS.cheerT>0){NS.cheerT-=dt;actPose(tgt,"cheer",T,1)}
 else{const busy=NS.act!=="wait";const cyc=(T%6)/6;
  if(talk&&(!busy||cyc<.62)){NS.gestT-=dt;if(NS.gestT<=0){NS.gest=GESTI[Math.floor(Math.random()*GESTI.length)];NS.gestT=1.2+Math.random()*1.1}gesture(tgt,NS.gest,T,false)}
  else actPose(tgt,NS.act,tA,1);}
 // sguardo
 camera.getWorldPosition(tmpV);const loc=N.worldToLocal(LOC_V.copy(tmpV));let hy=Math.atan2(loc.x,loc.z);const lookC=talk||NS.lookCamT>0;if(NS.lookCamT>0)NS.lookCamT-=dt;
 const oltre=NS.oltreT>0;if(oltre)NS.oltreT-=dt;   // saluta col capo senza lasciare il lavoro: si gira di più, anche verso chi le sta dietro
 G.guarda=lookC?(oltre?2:Math.abs(hy)<1.75?1:0):0;G.annuisce=talk?.07*Math.sin(T*5.5):0;   // per la nonna vera: vedi sguardoTick
 if(lookC&&Math.abs(hy)<1.6){tgt.hy=Math.max(-.75,Math.min(.75,hy));tgt.hp+=G.annuisce-.05}
 else if(NS.station==="belvedere"&&!NS.moving&&NS.act==="wait"&&!G.pronta)tgt.hy=.6*Math.sin(T*.3);
 // bocca
 tgt.mouth=ctx.boccaAperta()?(.3+.7*Math.abs(Math.sin(T*16))*(.55+.45*Math.sin(T*4.3))):0;
 const k=1-Math.exp(-dt*10),km=1-Math.exp(-dt*25);
 for(const key of KEYS)cur[key]+=(tgt[key]-cur[key])*(key==="mouth"?km:k);
 hips.position.y=.9+cur.bob;spine.rotation.x=cur.sp;head.rotation.set(cur.hp,cur.hy,0);legL.rotation.x=cur.legL;legR.rotation.x=cur.legR;skirt.rotation.x=cur.skirt;apronLow.rotation.x=cur.skirt;
 for(const A of[armL,armR]){const s=A.side>0?"L":"R",m=A.side;
  A.sh.rotation.set(cur[s+"sx"],cur[s+"sy"]*m,cur[s+"sz"]*m);A.el.rotation.x=cur[s+"el"];A.wr.rotation.set(cur[s+"wx"],0,cur[s+"wz"]*m);
  A.fingers.forEach((f,i)=>{f.rotation.x=-(cur[s+"curl"]*(i===1&&cur[s+"point"]>.5?0:1))*1.3*(i===1&&cur[s+"point"]>.5?0:1)});A.th.rotation.x=-cur[s+"thumb"]*.9}
 mIn.scale.y=.12+cur.mouth*.85;lipD.position.y=-.006-cur.mouth*.016;
 NS.blinkT-=dt;if(NS.blinkT<=0){NS.blink=.13;NS.blinkT=2+Math.random()*3.5}if(NS.blink>0)NS.blink-=dt;eyes.forEach(e=>e.scale.y=NS.blink>0?.12:1);
 if(G.mixer)glbTick(dt,talk);
 // farina al tavolo. Con il gesto «Tavola» piove dalle dita solo quando la nonna la sparge (l'intervallo lo scrive
 // scene_tavola.py negli «extras» del gruppo) e si posa sulla spianatoia; con la nonna disegnata resta com'era.
 const alTavolo=!NS.moving&&NS.station==="tavola";
 if(alTavolo&&G.stato==="Tavola"){const pv=ANCORE.tavola&&ANCORE.tavola.userData.piove,t=G.azioni.Tavola.time;
  if(pv&&t>pv[0]&&t<pv[1]&&frame%2===0){G.manoD.getWorldPosition(handW);handW.y-=.07;emitFlour(handW,2,.1,INT_Y+.87)}}
 else if(alTavolo&&(NS.act==="sprinkle"||NS.act==="knead"||NS.act==="roll"||NS.boostT>0)&&!talk){(G.manoD&&G.pronta?G.manoD:armR.wr).getWorldPosition(handW);if(frame%3===0)emitFlour(handW,NS.act==="sprinkle"?3:1,.25)}

 /* camera */
 testaW(headW);
 const want=camVoluta(tmpV);
 // guarda la testa della nonna; durante il gesto di un luogo guarda il punto scritto dalla scena («mira»), più in
 // basso: sul telefono il pannello copre il basso dello schermo e così mani e viso stanno tutti e due nella parte libera.
 // Una scena può dare più punti con il loro tempo ([[t,x,y,z],…]: in cantina giù mentre è accovacciata, su quando annusa)
 const aM=ANCORE[NS.station],gM=!NS.moving&&!PORTA.attiva&&gestoQui();let mira=aM&&gM&&G.stato===gM&&!(G.saluto&&G.saluto.tutto)&&aM.userData.mira;
 if(mira&&Array.isArray(mira[0])){const t=G.azioni[gM].time;let m=mira[0];for(const e of mira)if(e[0]<=t)m=e;mira=m.slice(1)}
 if(mira)aM.localToWorld(tmpV2.fromArray(mira));else tmpV2.copy(headW).y-=.12;
 const kc=1-Math.exp(-dt*(introT>0?.9:NS.moving?1.6:2.4));camVerso(want,kc);camS.look.lerp(tmpV2,1-Math.exp(-dt*(introT>0?2:mira?2.5:4)));
 if(!fermaCam){camera.position.copy(camS.pos);camera.lookAt(camS.look)}
 // il fumetto del gioco sta vicino alla testa: dove cade sullo schermo un punto poco sopra la testa (x, y in pixel;
 // ok falso se è dietro la camera o fuori dallo schermo)
 if(ctx.suTesta){camera.updateMatrixWorld();tmpV2.copy(headW);tmpV2.y+=.3;tmpV2.project(camera);
  const ok=tmpV2.z<1&&Math.abs(tmpV2.x)<1.05&&Math.abs(tmpV2.y)<1.05;ctx.suTesta((tmpV2.x+1)/2*innerWidth,(1-tmpV2.y)/2*innerHeight,ok)}

 /* HUD */
 if(frame%15===0){const h=Math.floor(D.t*24),m=Math.floor((D.t*24-h)*60),pk=phaseKey();
  ctx.hud&&ctx.hud({fase:pk,nome:PHN[pk],ora:`${String(h).padStart(2,"0")}:${String(m).padStart(2,"0")}`,vento:windName})}
 if(frame%120===0&&ctx.ogniTanto)ctx.ogniTanto();

 if(FX){FXS.T=T;FXS.dentro=NS.dentro;FXS.stagione=AMB.stagione;FXS.pioggia=AMB.tempo==="pioggia";
  FXS.cammina=!!(NS.moving&&!NS.dentro&&G.pronta&&G.piedi);
  if(FXS.cammina){G.piedi[0].getWorldPosition(FXS.piedi[0]);G.piedi[1].getWorldPosition(FXS.piedi[1]);FXS.terra=NS.pos.y;FXS.polvere=polvereQui(NS.pos.x,NS.pos.z)}
  FXS.centro.copy(NS.pos);
  // il forno è aperto da quando il chiusino lascia la bocca a quando la nonna lo rimette (scene_forno.py: ~2,45 s e ~9,3 s)
  const tf=G.stato==="Forno"&&G.azioni.Forno?G.azioni.Forno.time:-1;FXS.fornoAperto=tf>2.45&&tf<9.3?1:0;
  FX.tick(dt,camera,FXS,renderer.domElement.height,MISURA_FX)}
 vegLod();stanzeTick();
 if(!NON_DISEGNARE){renderer.render(scene,camera);if(CONTA)CONTA()}
}
/* =========================================================
   MODELLI GLB
   masseria(.glb | -leggera.glb)  il plastico di Davide (Meshy), alleggerito in Blender e gltfpack
   interni(.glb | -leggera.glb)   cucina, sala, cantina: volte, calce, focolare fatti nel cloud (interni.py); mobili CC0 Poly Haven, accessori Meshy
   nonna-ninetta.glb              la nonna (Meshy, 66 ossa) con le clip fatte in Blender
   terreno / muri(-leggera.glb)   il suolo e i muretti; le varianti leggere le fa leggere.mjs (meshoptimizer)
   ape-camper-arancione / bici-vintage  in piazza, solo in qualità piena
   Crediti e licenze: assets/models/CREDITS.md
   ========================================================= */
const AZ_GIRO={tavola:"sprinkle",tagliere:"cut",focolare:"stir",forno:"oven",orto:"pick",pozzo:"water",belvedere:"wait",sala:"plate",cantina:"pour",uliveto:"pick",dispensa:"touch"};
let giroFermo=false;
// sguardo: le ossa che girano verso chi gioca (testa e collo), ciascuna con la sua parte; saluto: il saluto in corso
// (vedi saluta()); cicli: quante volte ha finito il gesto del luogo da quando l'ha cominciato
const G={mixer:null,azioni:{},stato:"",forza:null,testa:null,manoD:null,pronta:false,sguardo:[],saluto:null,cicli:0,tPrima:0,
 guarda:0,guardaW:0,guardaMax:.7,guardaLato:0,annuisce:0,fRif:null,assi:null};
const INTERNI={pronto:false,errore:false,luceGiorno:null,pentola:new V3(.1,.95,-2.25)};
/* ---- fuoco del focolare (I1, I2, D-66). Il vapore, le scintille e le braci stanno in effetti.js (B4.7, D-77). Le fiamme: carte
   verticali incrociate sopra la brace, disegnate tutte nello shader (rumore che sale), sommate alla luce; la brace
   pulsa a chiazze. Niente immagini da scaricare, nessuna luce nuova: tremano con la luce «fuoco» che c'era già. */
const FUOCO_U={uT:{value:0},uK:{value:1}};
const matFiamma=new THREE.ShaderMaterial({uniforms:{uT:FUOCO_U.uT,uK:FUOCO_U.uK,uS:{value:0}},transparent:true,depthWrite:false,blending:THREE.AdditiveBlending,side:THREE.DoubleSide,
 vertexShader:"varying vec2 vUv;void main(){vUv=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}",
 fragmentShader:`varying vec2 vUv;uniform float uT,uK,uS;
float h(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1.,0.)),f.x),mix(h(i+vec2(0.,1.)),h(i+vec2(1.,1.)),f.x),f.y);}
void main(){vec2 p=vUv;float t=uT+uS*7.3;
 float d=n(vec2(p.x*4.+uS*5.,p.y*3.5-t*2.4))*.6+n(vec2(p.x*9.-uS*3.,p.y*7.-t*3.9))*.4;
 float x=abs((p.x-.5)*2.+(d-.5)*.7*p.y);float w=mix(.85,.08,pow(p.y,.8))*(.75+.35*uK);
 float a=(1.-smoothstep(w*.45,w,x))*smoothstep(0.,.07,p.y)*(1.-smoothstep(.25+d*.55,.95,p.y/(.7+.3*uK)));
 vec3 c=mix(vec3(.95,.28,.04),vec3(1.,.8,.4),smoothstep(.35,.9,a)*(1.-p.y));
 gl_FragColor=vec4(c,a*.9);}`});
const fiamme=[];
// la brace: chiazze che si accendono e si spengono (emissivo moltiplicato, resta sotto 1 come vuole la brace)
function braceViva(mm){mm.onBeforeCompile=sh=>{sh.uniforms.uT=FUOCO_U.uT;
 sh.vertexShader=sh.vertexShader.replace("#include <common>","#include <common>\nvarying vec3 vBr;").replace("#include <project_vertex>","#include <project_vertex>\nvBr=position;");
 sh.fragmentShader=sh.fragmentShader.replace("#include <common>","#include <common>\nuniform float uT;varying vec3 vBr;"+
  "float bh(vec3 p){p=fract(p*.3183+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}"+
  "float bn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(bh(i),bh(i+vec3(1,0,0)),f.x),mix(bh(i+vec3(0,1,0)),bh(i+vec3(1,1,0)),f.x),f.y),mix(mix(bh(i+vec3(0,0,1)),bh(i+vec3(1,0,1)),f.x),mix(bh(i+vec3(0,1,1)),bh(i+vec3(1,1,1)),f.x),f.y),f.z);}")
  .replace("#include <emissivemap_fragment>","#include <emissivemap_fragment>\n{float b=bn(vBr*26.+vec3(0.,uT*.5,uT*.3))*.65+bn(vBr*61.-vec3(uT*.9,0.,0.))*.35;"+
   "totalEmissiveRadiance*=.25+1.15*smoothstep(.3,.75,b);}")};mm.customProgramCacheKey=()=>"brace-viva";mm.needsUpdate=true}
function accendiFuoco(m){let br=null;m.traverse(o=>{if(o.isMesh&&o.material&&o.material.name==="brace")br=o});if(!br)return;
 braceViva(br.material);const bb=new THREE.Box3().setFromObject(br),c=bb.getCenter(new V3());c.y=bb.max.y-.015;INT.worldToLocal(c);INTERNI.brace=c.clone();
 const nf=leggera?2:3;for(let i=0;i<nf;i++){const mf=matFiamma.clone();mf.uniforms.uT=FUOCO_U.uT;mf.uniforms.uK=FUOCO_U.uK;mf.uniforms.uS.value=i*.37+.1;
  const f=new THREE.Mesh(new THREE.PlaneGeometry(.3,.3).translate(0,.15,0),mf);f.position.copy(c);f.rotation.y=i*Math.PI/nf;f.renderOrder=2;INT.add(f);fiamme.push(f)}
 m.traverse(o=>{if(o.isMesh&&o.material&&o.material.name==="interni_casa")conFuliggine(o.material,INT.localToWorld(c.clone()))})}
/* La fuliggine del focolare (B2.2): le pareti dentro la bocca nere, più in alto e più in fondo più scure; sopra, il
   fumo che esce dal bordo della bocca annerisce la cappa a ventaglio e si perde salendo; attorno alla brace la
   cenere chiara sul piano. Tutto in coordinate del mondo rispetto alla cima della brace (uFul): la casa è un pezzo
   solo (interni_casa), così il conto è lo stesso ovunque ma il nero cade solo attorno al fuoco. */
function conFuliggine(mm,pos){if(mm.userData.fuliggine)return;mm.userData.fuliggine=1;const prima=mm.onBeforeCompile;
 mm.onBeforeCompile=(sh,r)=>{if(prima)prima.call(mm,sh,r);sh.uniforms.uFul={value:pos};
  sh.vertexShader=sh.vertexShader.replace("#include <common>","#include <common>\nvarying vec3 vWpF;")
   .replace("#include <worldpos_vertex>","#include <worldpos_vertex>\nvWpF=(modelMatrix*vec4(transformed,1.)).xyz;");
  sh.fragmentShader=sh.fragmentShader.replace("#include <common>","#include <common>\nuniform vec3 uFul;varying vec3 vWpF;")
   .replace("#include <map_fragment>",`#include <map_fragment>
 {vec3 d=vWpF-uFul;float ax=abs(d.x);
  float boc=(1.-smoothstep(.85,1.2,ax))*(1.-smoothstep(.05,.4,d.z))*smoothstep(-.12,.45,d.y)*(1.-smoothstep(1.1,1.45,d.y))*(1.-.45*smoothstep(-.6,-.3,d.z));
  float w=.36+.34*max(d.y-1.,0.);
  float pen=exp(-ax*ax/(w*w))*smoothstep(.9,1.3,d.y)*(1.-smoothstep(1.5,3.,d.y))*(1.-smoothstep(.6,1.3,d.z));
  float f=clamp(max(boc*(.72+.5*smoothstep(.1,.75,d.y)),pen*.95),0.,.97)*(.9+.1*sin(d.x*7.3+sin(d.y*5.1)*1.7)*sin(d.y*3.7+d.x*2.));
  float cen=(1.-smoothstep(.15,.75,length(d.xz)))*(1.-smoothstep(.04,.14,abs(d.y+.03)));
  diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.032,.028,.025),f);
  diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.46,.44,.42),cen*.55);}`)};
 const k=mm.customProgramCacheKey?mm.customProgramCacheKey():"";mm.customProgramCacheKey=()=>k+"fuliggine";mm.needsUpdate=true}
/* Il rimbalzo del pavimento (D-106). Sotto le mensole, i vasi e i ripiani il lato di sotto guarda in giù: nessuna luce
   della casa lo prende (i punti luce stanno più in alto e la luce del cielo, per chi guarda in giù, è quella del suolo,
   quasi zero), così usciva nero pieno. Le facce che guardano in giù, sotto l'imposta delle volte (2,15-2,45 m da terra:
   sopra, le volte hanno già la loro luce), prendono un po' della luce che risale dal pavimento: il colore del cielo di
   dentro, in proporzione, perciò di notte è poca. Muri e pavimenti non guardano in giù, le volte stanno più in alto:
   il resto della casa resta com'era. Nessun disegno in più: è un'aggiunta allo shader di interni_casa. */
const RIMB_U={uRimb:{value:.7}};
function conRimbalzo(mm){if(mm.userData.rimbalzo)return;mm.userData.rimbalzo=1;const prima=mm.onBeforeCompile;
 mm.onBeforeCompile=(sh,r)=>{if(prima)prima.call(mm,sh,r);sh.uniforms.uRimb=RIMB_U.uRimb;
  sh.vertexShader=sh.vertexShader.replace("#include <common>","#include <common>\nvarying float vQRb;")
   .replace("#include <worldpos_vertex>","#include <worldpos_vertex>\nvQRb=(modelMatrix*vec4(transformed,1.)).y-("+INT_Y.toFixed(1)+");");
  sh.fragmentShader=sh.fragmentShader.replace("#include <common>","#include <common>\nuniform float uRimb;varying float vQRb;")
   .replace("#include <lights_fragment_end>",`#include <lights_fragment_end>
 #if NUM_HEMI_LIGHTS>0
 {float giu=clamp(-dot(normal,normalize((viewMatrix*vec4(0.,1.,0.,0.)).xyz)),0.,1.);
  reflectedLight.indirectDiffuse+=diffuseColor.rgb*hemisphereLights[0].skyColor*(RECIPROCAL_PI*uRimb*giu*giu*(1.-smoothstep(2.15,2.45,vQRb)));}
 #endif`)};
 const k=mm.customProgramCacheKey?mm.customProgramCacheKey():"";mm.customProgramCacheKey=()=>k+"rimbalzo";mm.needsUpdate=true}
const risparmio=!!(navigator.connection&&navigator.connection.saveData);
/* ---- effetti (B4.7, D-77): vapore, fumo dei comignoli e del forno, scintille e braci, farina, polvere dei passi,
   lucciole e gocce del pozzo in UN solo disegno (effetti.js). FXS è quello che il mondo gli racconta a ogni fotogramma. */
const COMIGNOLI=[{p:new V3(9.2,9.68,-35.2),forza:1},{p:new V3(20.6,9.38,-37.4),forza:.5}];   // case.py «comignoli», poco sopra la lastra
const FX=window.NNEffetti&&NNEffetti.vita?NNEffetti.vita(THREE,scene,{leggera,risparmio,comignoli:COMIGNOLI,
 puntoMax:renderer.getContext().getParameter(renderer.getContext().ALIASED_POINT_SIZE_RANGE)[1]}):null;
const FXS={T:0,dentro:false,notte:0,stagione:"estate",pioggia:false,vento:windVec,luce:new THREE.Color(1,1,1),
 pentola:null,brace:null,fornoBocca:null,fornoFuori:null,fornoAperto:0,piedi:[new V3(),new V3()],terra:0,cammina:false,polvere:0,
 centro:new V3(),suolo:(x,z)=>altezza(x,z),
 quota:(x,z)=>quotaSuolo(x,z),ulivi:null};   // quota: l'altezza del suolo anche fuori dal plastico (spruzzi, foglie); ulivi: x,y,z di ogni ulivo (lo riempie montaAlberi)
let MISURA_FX=false;
// quanta polvere alzano i passi qui: le zone di terreno.py (chianche, sterrato, terra rossa; sul prato niente)
const POLV={rett:[[0.3,21.2,-27.3,-10.2],[-9.5,0.5,-9.5,-7.2]],ell:[[3.5,-2,10.5,5.8],[12.3,-6.5,3.2,2.2]],rossa:[[-30.2,-1.6,5.2,21.8],[16.4,37.2,4.2,21.8]],
 linee:[[[-0.2,3.5],[-0.2,23],2.6],[[5.5,1.5],[8,5],[8,23.5],[6.5,27.5],[5,31.5],2.2],[[-30,23.5],[37,23.5],1.6],[[-9,2.8],[-4.5,4],[-10.5,3.6],1.8],[[12.2,-5],[8,-1],2.5]]};
function polvereQui(x,z){
 const inR=r=>x>=r[0]&&x<=r[1]&&z>=r[2]&&z<=r[3];
 if(POLV.rett.some(inR)||POLV.ell.some(e=>((x-e[0])/e[2])**2+((z-e[1])/e[3])**2<=1))return .3;   // chianche: quasi niente
 for(const L of POLV.linee){const w=L[L.length-1]/2;for(let i=0;i<L.length-2;i++){const[ax,az]=L[i],[bx,bz]=L[i+1],vx=bx-ax,vz=bz-az;
  const t=Math.max(0,Math.min(1,((x-ax)*vx+(z-az)*vz)/(vx*vx+vz*vz)));if(Math.hypot(x-ax-t*vx,z-az-t*vz)<=w)return 1}}
 return POLV.rossa.some(inR)?.8:0}
function adatta(obj,lato){
 // i modelli Meshy hanno il lato lungo ~1,9: li porto alla misura vera e li appoggio a terra
 const g=new THREE.Group();g.add(obj);
 let b=new THREE.Box3().setFromObject(obj);const s=new V3();b.getSize(s);obj.scale.multiplyScalar(lato/Math.max(s.x,s.y,s.z,1e-6));
 b=new THREE.Box3().setFromObject(obj);const c=new V3();b.getCenter(c);obj.position.set(-c.x,-b.min.y,-c.z);
 obj.traverse(o=>{if(o.isMesh){o.castShadow=!leggera;o.receiveShadow=!leggera}});return g}
/* ---- la grana dell'intonaco (intonaco.py): la tessitura cotta di Meshy da vicino è sfocata. Ci stendo sopra un
   dettaglio a calce in coordinate del mondo, proiettato sui tre assi (niente UV, niente cuciture): pennellate,
   granelli, crepe sottili, macchie larghe e l'umido che sale da terra. Il colore resta quello della masseria: il
   dettaglio lo scala attorno a 1. In qualità leggera solo il colore (tre letture), senza le normali. */
const INT_U={uDet:{value:null},uDetN:{value:null}};
const intonacoPronto=Promise.all([tx("intonaco.webp",false,true).then(t=>INT_U.uDet.value=t),
 ...(leggera?[]:[tx("intonaco-n.webp",false,true).then(t=>INT_U.uDetN.value=t)])]);
function conIntonaco(mm){if(!mm||mm.userData.intonaco)return;mm.userData.intonaco=1;if(leggera)mm.defines=Object.assign(mm.defines||{},{LEGGERA:""});
 mm.onBeforeCompile=sh=>{Object.assign(sh.uniforms,INT_U);
  sh.vertexShader=sh.vertexShader.replace("#include <common>","#include <common>\nvarying vec3 vMondoI;varying vec3 vNorI;")
   .replace("#include <worldpos_vertex>","#include <worldpos_vertex>\nvMondoI=(modelMatrix*vec4(transformed,1.)).xyz;vNorI=normalize(mat3(modelMatrix)*objectNormal);");
  sh.fragmentShader=sh.fragmentShader.replace("#include <common>",`#include <common>
uniform sampler2D uDet;
#ifndef LEGGERA
uniform sampler2D uDetN;
#endif
varying vec3 vMondoI;varying vec3 vNorI;vec3 triB;vec2 triX,triY,triZ;`)
  .replace("#include <map_fragment>",`#include <map_fragment>
 {triB=pow(abs(vNorI),vec3(4.));triB/=triB.x+triB.y+triB.z;
  triX=vMondoI.zy*.62;triY=vMondoI.xz*.62;triZ=vMondoI.xy*.62;
  vec3 d=texture2D(uDet,triX).rgb*triB.x+texture2D(uDet,triY).rgb*triB.y+texture2D(uDet,triZ).rgb*triB.z;
  vec3 dl=texture2D(uDet,triX*.21).rgb*triB.x+texture2D(uDet,triY*.21).rgb*triB.y+texture2D(uDet,triZ*.21).rgb*triB.z;
  float k=.55+.9*d.r;k*=.87+.26*dl.g;
  // colature (D-64): righe verticali di sporco lasciate dalla pioggia, una sola lettura stirata in altezza
  // sull'asse del muro; a chiazze, così nessun tratto di 2 x 2 m resta tutto uguale
  float uS=triB.x>triB.z?vMondoI.z:vMondoI.x;
  float colat=smoothstep(.56,.8,texture2D(uDet,vec2(uS*.55,vMondoI.y*.035+.3)).g)*(1.-triB.y)*(.3+.7*dl.r);
  k*=1.-.14*colat;
  // l'umido e la terra che salgono dal piede dei muri (solo sulle pareti, non sui terrazzi)
  float piede=(1.-smoothstep(.2,1.35,vMondoI.y-.3*dl.g))*(1.-triB.y);
  diffuseColor.rgb*=k*(1.-.3*piede*(.6+.8*dl.g));
  diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(.93,.9,.84),.5*piede);
  // a nord (-z) il piede resta in ombra e prende il verde delle alghe (B2.2), a chiazze come le colature
  float nordI=smoothstep(.2,.8,-vNorI.z*(gl_FrontFacing?1.:-1.));
  diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(.72,.84,.64),.8*piede*nordI*(.45+.9*dl.r));}`);
  if(!leggera)sh.fragmentShader=sh.fragmentShader.replace("#include <normal_fragment_maps>",`#include <normal_fragment_maps>
 {vec3 nx=texture2D(uDetN,triX).xyz*2.-1.,ny=texture2D(uDetN,triY).xyz*2.-1.,nz=texture2D(uDetN,triZ).xyz*2.-1.;
  vec3 pw=triB.x*vec3(0.,nx.y,nx.x)+triB.y*vec3(ny.x,0.,ny.y)+triB.z*vec3(nz.x,nz.y,0.);
  normal=normalize(normal+.55*(viewMatrix*vec4(pw,0.)).xyz);}`)}}
function montaMasseria(gl){const m=gl.scene;   // masseria-edifici.glb è già in metri e nelle coordinate del gioco
 m.traverse(o=>{if(o.isMesh){o.castShadow=!leggera;o.receiveShadow=!leggera;const mm=o.material;if(mm){mm.roughness=.92;mm.metalness=0;conIntonaco(mm)}}});
 FUORI.add(m);MAS.pronto=true}
/* ---- muri.glb (muri.py): muretti a secco, pietre di copertura (istanze, una chiamata di disegno), scogliera.
   Da vicino i fianchi dei muretti hanno il rilievo vero: «parallasse» sull'altezza delle pietre, che sta nell'alfa
   della mappa delle normali (i vuoti sono profondi ~6 cm). La base tangente la ricavo dalle derivate in schermo, come
   fa three.js per le normali. Solo in qualità piena e con WebGL2 (textureGrad); da 8 a 16 m il rilievo si spegne. */
const RILIEVO=!leggera&&renderer.capabilities.isWebGL2;
function conRilievo(m){const sost=c=>THREE.ShaderChunk[c].replace(/vUv/g,"uvP");
 m.onBeforeCompile=sh=>{sh.fragmentShader=sh.fragmentShader.replace("#include <map_fragment>",`vec2 uvP=vUv;
#undef UVS
#define UVS uvP
 {float kP=1.-smoothstep(8.,16.,length(vViewPosition));
  if(kP>0.){vec3 q0=dFdx(-vViewPosition),q1=dFdy(-vViewPosition);vec2 s0=dFdx(vUv),s1=dFdy(vUv);
   vec3 Nv=normalize(vNormal)*(float(gl_FrontFacing)*2.-1.);vec3 q1p=cross(q1,Nv),q0p=cross(Nv,q0);
   vec3 Tv=q1p*s0.x+q0p*s1.x,Bv=q1p*s0.y+q0p*s1.y;float det=max(dot(Tv,Tv),dot(Bv,Bv));float sc=det==0.?0.:inversesqrt(det);
   vec3 Vv=normalize(vViewPosition);vec3 Vt=vec3(dot(Vv,Tv*sc),dot(Vv,Bv*sc),dot(Vv,Nv));
   float passi=mix(20.,8.,clamp(Vt.z,0.,1.));float strato=1./passi;   // più passi quando lo si guarda di sbieco
   vec2 delta=Vt.xy/max(Vt.z,.42)*(.026*kP)/passi;
   vec2 uc=vUv;float prof=0.,hm=1.-textureGrad(normalMap,uc,s0,s1).a;
   for(int i=0;i<20;i++){if(prof>=hm||float(i)>=passi)break;uc-=delta;hm=1.-textureGrad(normalMap,uc,s0,s1).a;prof+=strato;}
   vec2 ua=uc+delta,ub=uc;float pa=prof-strato,pb=prof;              // poi cinque dimezzamenti fra gli ultimi due passi
   for(int j=0;j<5;j++){vec2 um=(ua+ub)*.5;float pm=(pa+pb)*.5;if(pm>=1.-textureGrad(normalMap,um,s0,s1).a){ub=um;pb=pm;}else{ua=um;pa=pm;}}
   uvP=(ua+ub)*.5;}}
`+sost("map_fragment")).replace("#include <normal_fragment_maps>",sost("normal_fragment_maps"))};
 m.customProgramCacheKey=()=>"rilievo-muro";m.needsUpdate=true}
/* La pelle dei muretti a secco.
   - Testate (B2.2): le facce in fondo ai muretti hanno le coordinate di un bordo solo e la tessitura ci girava ad
     anelli a righe. Dove la tessitura è stirata (area in coordinate molto più piccola dell'area nel mondo: sui fianchi
     sono 0,25 per metro quadro) la prendo proiettata sul piano della faccia, stessa densità dei fianchi (2 m per giro).
   - Cima (E1, D-63): la tessitura dei fianchi gira sopra il muro e in cima le pietre sembravano messe di taglio. Dove
     la faccia guarda in alto la tessitura si prende dall'alto (coordinate del mondo), ruotata, con la terra scura fra
     i sassi dove l'altezza delle pietre è bassa. In piena le pietre di copertura vere stanno sopra; in leggera è questa
     la cima che si vede (prima in leggera non si applicava: il pezzo della tessitura non era ancora aperto).
   - Muschio e licheni (B2.2): muschio verde scuro nelle fessure e sui fianchi che guardano a nord (-z), a chiazze di
     un paio di metri; licheni a macchiette sulle facce delle pietre, grigio-verdi, gialli in cima dove batte il sole. */
const RUMORE_MURO=`float hM(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float vnM(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hM(i),hM(i+vec2(1.,0.)),f.x),mix(hM(i+vec2(0.,1.)),hM(i+1.),f.x),f.y);}
`;
function cimaMuro(m){const prima=m.onBeforeCompile;m.extensions=Object.assign(m.extensions||{},{derivatives:true});
 m.onBeforeCompile=(sh,r)=>{if(prima)prima(sh,r);
  if(!sh.fragmentShader.includes("diffuseColor *= sampledDiffuseColor;"))sh.fragmentShader=sh.fragmentShader.replace("#include <map_fragment>",THREE.ShaderChunk.map_fragment);
  sh.vertexShader=sh.vertexShader.replace("#include <common>","#include <common>\nvarying vec3 vWpM,vNwM;")
   .replace("#include <project_vertex>","#include <project_vertex>\nvWpM=(modelMatrix*vec4(transformed,1.)).xyz;vNwM=mat3(modelMatrix)*objectNormal;");
  sh.fragmentShader=sh.fragmentShader.replace("#include <common>","#include <common>\nvarying vec3 vWpM,vNwM;\n#define UVS vUv\n"+RUMORE_MURO)
   .replace("void main() {",`void main() {
 vec2 uvM=vUv;
 {vec3 px=dFdx(vWpM),py=dFdy(vWpM);vec2 ux=dFdx(vUv),uy=dFdy(vUv);
  if(abs(ux.x*uy.y-ux.y*uy.x)<.02*length(cross(px,py))){vec3 n=normalize(vNwM);vec2 t=vec2(-n.z,n.x);
   t=dot(t,t)>.01?normalize(t):vec2(1.,0.);uvM=vec2(dot(vWpM.xz,t),vWpM.y)*.5;}}
#define vUv uvM
`)
   .replace("diffuseColor *= sampledDiffuseColor;",`{vec3 nWM=normalize(vNwM)*(gl_FrontFacing?1.:-1.);   // i muri sono a due facce: la normale vera è quella del lato visto
    float kC=smoothstep(.55,.85,nWM.y),hP=.6;
    #ifdef USE_NORMALMAP
    hP=texture2D(normalMap,UVS).a;
    #endif
    if(kC>0.){vec2 pc=vWpM.xz*.5;pc=vec2(pc.x*.8+pc.y*.6,pc.y*.8-pc.x*.6)+.37;vec4 cc=texture2D(map,pc);
     #ifdef USE_NORMALMAP
     float hc=texture2D(normalMap,pc).a;cc.rgb=mix(cc.rgb*vec3(.55,.46,.36),cc.rgb,smoothstep(.2,.55,hc));hP=mix(hP,hc,kC);
     #endif
     sampledDiffuseColor.rgb=mix(sampledDiffuseColor.rgb,cc.rgb,kC);}
    float fess=1.-smoothstep(.1,.42,hP),nord=smoothstep(-.1,.7,-nWM.z)*(1.-kC);
    float ch=vnM(vWpM.xz*.8+vWpM.y*.5)*.6+vnM(vWpM.xz*2.9-vWpM.y*1.7)*.4;
    float mus=clamp((nord*(.3+.7*fess)+.3*kC*fess)*smoothstep(.3,.62,ch)*1.5,0.,1.);
    float lu=dot(sampledDiffuseColor.rgb,vec3(.3,.59,.11));
    sampledDiffuseColor.rgb=mix(sampledDiffuseColor.rgb,vec3(.21,.27,.09)*(.3+.95*lu),mus*.75);
    float li=smoothstep(.66,.82,vnM(vWpM.xz*7.3+vWpM.y*5.9))*smoothstep(.45,.7,hP);
    sampledDiffuseColor.rgb=mix(sampledDiffuseColor.rgb,mix(vec3(.66,.68,.58),vec3(.78,.6,.27),kC*.7),li*(.45+.25*nord+.2*kC));}
   diffuseColor *= sampledDiffuseColor;`)};
 const k=m.customProgramCacheKey?m.customProgramCacheKey():"";m.customProgramCacheKey=()=>k+"cima-muro";m.needsUpdate=true}
// le pietre di copertura (sei maglie a istanze, ~37.000 triangoli) non fanno ombra: la fa già il muro sotto, e così
// il passo delle ombre non le ridisegna (D-70, tetto dei triangoli in qualità piena)
function montaMuri(gl){gl.scene.traverse(o=>{if(!o.isMesh)return;o.castShadow=!leggera&&!o.isInstancedMesh;o.receiveShadow=true;const m=o.material;
  if(o.isInstancedMesh&&leggera)o.visible=false;            // in qualità leggera niente pietre di copertura vere
  if(m){m.metalness=0;m.roughness=.93;if(RILIEVO&&m.name==="muro"&&m.normalMap)conRilievo(m);if(m.name==="muro"&&m.map)cimaMuro(m)}});FUORI.add(gl.scene)}
/* ---- pozzo.glb (pozzo.py): vera in pietra leccese, basamento a lastre, arco in ferro con la carrucola, secchio
   di rame, pila accanto. L'acqua e il rame un po' lucidi; il resto opaco come la pietra. */
function montaPozzo(gl){gl.scene.traverse(o=>{if(!o.isMesh)return;const m=o.material,n=(m&&m.name)||"";
  o.castShadow=!leggera&&!/acqua|canna/.test(n);o.receiveShadow=true;
  if(/acqua/.test(n)){m.roughness=.04;m.metalness=0;riflette(m,1)}else if(n==="rame")riflette(m,.9);else if(n==="ferro")riflette(m,.5)});FUORI.add(gl.scene)}
function montaTerreno(gl){gl.scene.traverse(o=>{if(o.isMesh){o.material=matSuolo;o.receiveShadow=true;o.castShadow=false}});FUORI.add(gl.scene)}
/* ---- vegetazione.glb (pipeline piante.py): ogni pianta è una maglia ripetuta con EXT_mesh_gpu_instancing.
   Foglie ed erba sono «carte» con trasparenza: le ritaglio (alphaTest, niente ordinamento), le muovo col vento nel
   vertex shader (più in alto, più si muovono; fase diversa per ogni istanza) e non giro la normale sul retro, perché
   le normali sono già piegate verso l'esterno della chioma; l'ombra del cuore della chioma è dipinta nei vertici.
   La stagione decide cosa si vede. Tre tecniche tengono basso il conto dei triangoli:
   - cartelli (billboard): ogni ciuffo d'erba è una carta sola che si gira verso la camera attorno al suo piede;
   - densità con la distanza: ogni ciuffo ha la sua distanza di taglio, fra uErba.x e uErba.y; avvicinandosi al taglio
     si rimpicciolisce fino a sparire, così il prato si dirada piano e non si vede il bordo;
   - LOD con impostori ottaedrici (impostori.py): ulivi e fichi d'India lontani sono un rettangolo rivolto alla camera
     con sopra la vista giusta dell'albero, presa da un atlante di 8×8 viste e illuminata dal sole dell'ora con le
     normali cotte. Fra LOD[0] e LOD[1] metri la maglia vera e l'impostore si scambiano a puntini (dither): niente salti. */
const LOD=leggera?[20,23.5]:[39,43];   // leggera: impostori da 20 m (erano 24, D-70: tetto dei triangoli)
const VEG={U:{uT:{value:0},uVento:{value:.5},uSecco:{value:0},uAutunno:{value:0},uLod:{value:new THREE.Vector2(LOD[0],LOD[1])},
 uErba:{value:new THREE.Vector2(leggera?26:55,leggera?62:120)}},parti:[]};
const VEG_AMP={foglie:.022,foglie_vite:.05,erba:.28};
const CORTECCIA_K=1.0;   // lo stesso per il legno: 1,0 come la chioma (con 2,0 i tronchi diventavano chiari e pallidi di notte)
const CHIOMA_K=1.0;   // quanta luce di cielo senza direzione prende una foglia (1 = come una foglia rivolta al cielo)
function materialeVeg(m){if(!m||m.userData.veg)return m;m.userData.veg=1;m.metalness=0;
 if(m.name==="corteccia_fico"){m.color.set(0xb4aea2);if(m.normalScale)m.normalScale.set(.35,.35)}
 // la corteccia (fico e ulivo) vista da sotto la chioma restava nera: luce di cielo senza direzione anche sul legno (D-105)
 if(/^corteccia/.test(m.name)){const prima=m.onBeforeCompile;m.onBeforeCompile=(sh,r)=>{prima.call(m,sh,r);
   sh.fragmentShader=sh.fragmentShader.replace("#include <lights_fragment_end>","#include <lights_fragment_end>\n"+luceChioma(CORTECCIA_K,false))};
  m.customProgramCacheKey=()=>"veg"+m.name+"-cielo";return m}
 const amp=VEG_AMP[m.name];if(amp===undefined)return m;
 m.transparent=false;m.alphaTest=.5;m.depthWrite=true;m.side=THREE.DoubleSide;m.roughness=m.name==="erba"?.95:.8;
 m.onBeforeCompile=sh=>{Object.assign(sh.uniforms,VEG.U);sh.uniforms.uAmp={value:amp};
  sh.vertexShader="uniform float uT,uVento,uAmp;uniform vec2 uErba;varying float vAlt;\n"+sh.vertexShader.replace("#include <begin_vertex>",`#include <begin_vertex>
   vAlt=clamp(position.y*2.5,0.,1.);
   #ifdef USE_INSTANCING
    vec3 ip=instanceMatrix[3].xyz;
   #else
    vec3 ip=vec3(0.);
   #endif
   float hh=max(position.y,0.),ph=ip.x*.37+ip.z*.23;
   float sw=sin(uT*1.9+ph+position.x*1.7)+.5*sin(uT*3.1+ph*1.3+position.z*2.3);
   transformed.x+=sw*uVento*uAmp*hh;transformed.z+=cos(uT*1.6+ph+position.y)*uVento*uAmp*.7*hh;`);
  // l'erba: cartello attorno al piede, un po' piegato all'indietro quando la camera guarda dall'alto; taglio con la distanza
  if(m.name==="erba")sh.vertexShader=sh.vertexShader.replace("#include <project_vertex>",`vec4 mvPosition=vec4(transformed,1.);
   #ifdef USE_INSTANCING
    vec3 vc=cameraPosition-(modelMatrix*vec4(ip,1.)).xyz;float de=length(vc);vc/=de;
    float he=fract(sin(dot(ip.xz,vec2(12.9898,78.233)))*43758.5453),tg=mix(uErba.x,uErba.y,he);
    float ke=length(instanceMatrix[0].xyz)*(1.-smoothstep(tg*.75,tg,de));
    vec3 rd=normalize(vec3(vc.z,0.,-vc.x)),sue=normalize(vec3(0.,1.,0.)-vc*vc.y*.55);
    mvPosition=vec4(ip+(rd*transformed.x*(fract(he*7.31)>.5?1.:-1.)+sue*transformed.y)*ke,1.);
   #endif
   mvPosition=modelViewMatrix*mvPosition;gl_Position=projectionMatrix*mvPosition;`);
  sh.fragmentShader="uniform float uSecco,uAutunno;varying float vAlt;\n"+sh.fragmentShader
   .replace("#include <lights_fragment_end>","#include <lights_fragment_end>\n"+traslucenza(m.name==="erba"?.08:m.name==="foglie_vite"?.09:.16,false)+
    // l'erba non è uno specchio: con il sole basso di fronte alla camera il riflesso sui cartelli la sbiancava (alba, D-105)
    "\n"+(m.name==="erba"?"reflectedLight.directSpecular=vec3(0.);":"")+(m.name==="foglie"?luceChioma(CHIOMA_K,false):""))
   .replace("#include <normal_fragment_begin>",THREE.ShaderChunk.normal_fragment_begin.replace("normal = normal * faceDirection;",""))
   .replace("#include <map_fragment>",`#include <map_fragment>
   float lu=dot(diffuseColor.rgb,vec3(.33));`+(m.name==="erba"?"diffuseColor.rgb=mix(diffuseColor.rgb,lu*vec3(1.45,1.22,.7),uSecco)*mix(vec3(.4,.47,.33),vec3(.74,.8,.56),vAlt);":
    m.name==="foglie_vite"?"diffuseColor.rgb=mix(diffuseColor.rgb,lu*vec3(1.9,1.1,.32),uAutunno);":"")+
    // bordo delle foglie vicine: i pixel dove la trasparenza è ancora a metà hanno il colore sbiadito dello sfondo della
    // tessitura e disegnavano un alone chiaro; li scurisco, solo da vicino (da lontano il bordo è già mescolato dal filtro) (D-105)
    (m.name==="erba"?"":"\n{float bd=max(1.-smoothstep(.5,.98,diffuseColor.a),smoothstep(.05,.25,fwidth(diffuseColor.a)));diffuseColor.rgb*=1.-.5*bd*(1.-smoothstep(5.,16.,length(vViewPosition)));}"))};
 m.customProgramCacheKey=()=>"veg"+m.name+(m.name==="erba"?"-opaca":m.name==="foglie"?"-chioma-bordo":"-bordo");return m}
/* Foglie in controluce (B2.3): le foglie sono sottili e il sole che sta dietro passa attraverso. Dopo le luci aggiungo
   una luce dal retro: tanto più forte quanto più la camera guarda verso il sole attraverso la foglia, giallo-verde,
   già ombreggiata (directLight è il sole, con la sua ombra: il cuore della chioma resta scuro). Negli impostori conta
   solo dove il colore è verde (le foglie, non il tronco): conta il rapporto verde/rosso, non la differenza, che nelle
   foglie scure in lineare resta sotto 0,05 e spegneva metà del controluce dell'ulivo lontano (D-83). La stessa prova
   (FOGLIA) sceglie in impostori.py le foglie da tingere. */
// le foglie nell'atlante degli impostori: il verde passa il rosso (in lineare la corteccia sta sotto 0,75, le foglie sopra 1)
const FOGLIA_GLSL="#define FOGLIA(c) smoothstep(.85,1.,(c).g/max((c).r,1e-3))\n";
/* Ombra della chioma sul tronco dell'ulivo lontano (D-83): l'albero vero a 40 m ha il tronco nell'ombra della sua
   chioma, l'impostore non riceve ombre e il tronco usciva 2,6 volte più chiaro (in lineare, sole alle 9 e alle 15).
   Col sole alto tolgo quasi tutta la luce diretta dove l'atlante non è foglia; al tramonto il sole entra di lato e il
   tronco vero torna chiaro, quindi l'effetto si spegne col sole basso. */
const OMBRA_TRONCO=`#if NUM_DIR_LIGHTS > 0
 {float tr=(1.-FOGLIA(diffuseColor.rgb))*smoothstep(.05,.35,dot(directLight.direction,normalize((viewMatrix*vec4(0.,1.,0.,0.)).xyz)))*.8;
  reflectedLight.directDiffuse*=1.-tr;reflectedLight.directSpecular*=1.-tr;}
 #endif`;
/* Luce del fico d'India lontano (D-86). Misurata nel gioco: pianta vera e impostore nello stesso punto, a tempo fermo,
   solo i punti interni delle pale, luce del sole, luce del cielo e colore senza luce letti a parte (script e numeri in
   rifacimento-12-12/blocco2/fichi/). FICO_LUCE per qualità:
   - alb, solo in piena: il colore per canale (l'atlante esce un po' diverso dalla pianta), giusto entro l'1% dalle tre
     altezze di camera provate (4,6°, 7° e 20°);
   - sole, solo in piena: l'impostore non ha le ombre che le pale vere si fanno fra loro, quindi col sole basso prende
     più luce del vero. La luce del sole si toglie in proporzione a quanto il sole è basso: kd = 1 − sole·(1 − sa/0,84),
     sa = seno dell'altezza tenuto fra 0,14 (tramonto) e 0,84 (mezzogiorno, kd 1). Il valore è scelto con la camera bassa
     come nel gioco (4,6° sopra l'orizzonte; la camera del gioco non sale oltre 7-8° su un fico a 41 m) e provato a 7° su
     ore e direzioni mai usate per sceglierlo. Guardando dall'alto (20°) servirebbe circa 0,47: un valore scelto così
     farebbe scuri i fichi visti dal basso. Di notte (la luce direzionale è la luna) FICO_SOLE va a 0 in passo(): niente
     correzione, come prima. Il fattore moltiplica tutta la luce diretta, quindi al crepuscolo tocca anche le lanterne
     accese: non misurato.
   In leggera nessun fattore, solo le normali cotte al posto della cupola. Il colore a 7° peggiorava (l'impostore lì è già
   un po' più scuro del vero e il colore lo scuriva ancora); nove numeri per sole e cielo davano circa un punto in meno di
   errore su tre prove su quattro e uno in più a 4,6°: troppo poco per tenerli. Resta, in tutte e due, una differenza di
   pianta in pianta (le ombre dei muretti, della casa, delle pale) che nessun fattore toglie. */
const FICO_LUCE=leggera?{alb:[1,1,1],sole:0}:{alb:[1.027,1.01,.981],sole:.23};
const FICO_SOLE={value:FICO_LUCE.sole};   // uniform condivisa dai due fichi, a 0 di notte (passo)
const LUCE_FICO=`#if NUM_DIR_LIGHTS > 0
 {float sa=clamp(dot(directLight.direction,normalize((viewMatrix*vec4(0.,1.,0.,0.)).xyz)),.14,.84),kd=1.-uFicoSole*(1.-sa/.84);
  reflectedLight.directDiffuse*=kd;reflectedLight.directSpecular*=kd;}
 #endif`;
/* Luce di chioma (D-105): dentro una chioma il cielo arriva da ogni parte tra le foglie, ma il modello di luce vede solo
   la normale della foglia: dal lato in ombra restava il solo cielo sulla foglia scura e la chioma lontana (impostore) o
   vista dall'alto diventava una macchia nera, molto più scura del prato. Aggiungo un po' di luce del cielo senza
   direzione (stessa emisferica, quindi segue ora e meteo) sul colore della foglia; negli impostori solo dove c'è foglia. */
function luceChioma(k,soloVerde){return `#if NUM_HEMI_LIGHTS > 0
 reflectedLight.indirectDiffuse+=diffuseColor.rgb*hemisphereLights[0].skyColor*(${k.toFixed(2)}*RECIPROCAL_PI)*${soloVerde?"FOGLIA(diffuseColor.rgb)":"1."};
 #endif`}
// l'impostore dell'ulivo ha foglie e tronco nella stessa immagine: stessa luce dell'albero vero, CHIOMA_K sulle foglie e
// CORTECCIA_K sul tronco, altrimenti al cambio fra pianta vera e impostore il tronco cambia colore
function luceChiomaImp(){return `#if NUM_HEMI_LIGHTS > 0
 reflectedLight.indirectDiffuse+=diffuseColor.rgb*hemisphereLights[0].skyColor*(RECIPROCAL_PI*mix(${CORTECCIA_K.toFixed(2)},${CHIOMA_K.toFixed(2)},FOGLIA(diffuseColor.rgb)));
 #endif`}
function traslucenza(k,soloVerde){return `#if NUM_DIR_LIGHTS > 0
 {float bk=saturate(dot(normalize(-vViewPosition),directLight.direction));bk=bk*bk*(.7+.3*bk)+.04;
  float vf=${soloVerde?"FOGLIA(diffuseColor.rgb)":"1."};
  reflectedLight.directDiffuse+=diffuseColor.rgb*vec3(1.,1.06,.7)*directLight.color*bk*${k.toFixed(2)}*vf;}
 #endif`}
// quali parti si vedono in ogni stagione (le altre sempre)
const VEG_STAGIONI=[[/^erba_secca/,["estate","autunno"]],[/^vite\d_foglie/,["primavera","estate","autunno"]],[/_uva/,["estate","autunno"]],[/^mandorlo_fiori/,["primavera"]],
 [/^mandorlo_foglie|^fico_foglie|^melograno_foglie/,["primavera","estate","autunno"]],[/^melograno_frutti/,["autunno"]],[/^ficoindia\d_frutti/,["estate","autunno"]]];
// in qualità leggera se ne disegna solo una parte (l'ordine delle istanze è già mescolato)
// in leggera si disegna solo una parte delle istanze. Le viti (D-70) sono la pianta più cara (tronco da 160 triangoli,
// 292 piante): resta una vite ogni due, scelte a passo alterno lungo i filari (alterna()), con l'uva su metà di loro
const VEG_LEGGERA=[[/^erba/,.55],[/^orto_/,.6],[/^vite\d_(tronco|foglie)/,.5],[/^vite\d_uva/,.25]];
// riordina le istanze: prima le pari, poi le dispari. Tronco, foglie e uva della stessa vite hanno lo stesso indice,
// quindi restano insieme; tagliando il conto a metà resta una pianta ogni due lungo tutta la vigna
function alterna(im){const a=im.instanceMatrix.array,n=im.count,c=a.slice(0,n*16);let k=0;
 for(const pari of[0,1])for(let i=pari;i<n;i+=2)a.set(c.subarray(i*16,i*16+16),(k++)*16);im.instanceMatrix.needsUpdate=true}
function vegStagione(){const st=AMB.stagione;VEG.U.uSecco.value=st==="estate"?.75:st==="autunno"?.3:0;VEG.U.uAutunno.value=st==="autunno"?.85:0;
 for(const p of VEG.parti){const r=VEG_STAGIONI.find(([re])=>re.test(p.name));p.visible=!r||r[1].includes(st)}}
/* il passaggio a puntini fra maglia e impostore: un rumore fisso sullo schermo (interleaved gradient noise) decide,
   punto per punto, chi dei due si disegna; la maglia scarta dove l'impostore tiene, e viceversa */
const IGN="float ign(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}\n";
function conLod(m){const prima=m.onBeforeCompile,ch=m.customProgramCacheKey();
 m.onBeforeCompile=(sh,r)=>{prima.call(m,sh,r);sh.uniforms.uLod=VEG.U.uLod;
  sh.vertexShader="uniform vec2 uLod;varying float vLod;\n"+sh.vertexShader.replace("#include <begin_vertex>",`#include <begin_vertex>
   #ifdef USE_INSTANCING
    vLod=smoothstep(uLod.x,uLod.y,distance(cameraPosition,(modelMatrix*instanceMatrix*vec4(0.,1.5,0.,1.)).xyz));
   #else
    vLod=0.;
   #endif`);
  sh.fragmentShader="varying float vLod;\n"+IGN+sh.fragmentShader.replace("#include <map_fragment>","#include <map_fragment>\n if(ign(gl_FragCoord.xy)<vLod)discard;")};
 m.customProgramCacheKey=()=>ch+"|lod";return m}
/* il materiale dell'impostore. C e R: centro e raggio dell'albero (come li calcola impostori.py). La direzione da cui
   si guarda l'albero (portata nel suo sistema, tolta la rotazione dell'istanza) sceglie le quattro viste vicine
   nell'atlante; ogni vista si legge proiettando il punto del rettangolo sulla sua base (destra, alto) e le quattro si
   mescolano pesate con la loro trasparenza. In qualità leggera: una vista sola, atlante a metà, normale a cupola (i fichi d'India: le normali cotte, D-86). */
const pianoImp=new THREE.PlaneGeometry(1,1);
function matImpostore(tipo,C,R,pronto){const ulivo=/^ulivo/.test(tipo),fico=/^ficoindia/.test(tipo),px=ulivo?128:64;
 const U={uImpC:{value:C},uImpR:{value:R},uImpG:{value:new THREE.Vector2(8,leggera?px/2:px)},uAtl:{value:null},uAtlN:{value:null},uLod:VEG.U.uLod};
 if(fico)Object.assign(U,{uFicoAlb:{value:new THREE.Vector3(...FICO_LUCE.alb)},uFicoSole:FICO_SOLE});
 const m=new THREE.MeshStandardMaterial({roughness:.85,metalness:0,alphaTest:.4,side:THREE.DoubleSide});m.name="imp_"+tipo;m.userData.imp=U;
 if(leggera)m.defines={LEGGERA:""};
 // i fichi d'India hanno le normali vere anche in leggera (D-86): con la cupola le pale, quasi tutte in piedi, prendevano
 // 1,7 volte la luce vera alle 9, 2,5 volte a mezzogiorno e 0,9 al tramonto. L'atlante delle normali dei fichi è piccolo (512 px)
 if(fico)m.defines=Object.assign(m.defines||{},{FICO:""});
 const normali=!leggera||fico;
 let manca=normali?2:1;const ok=t=>{if(t.image&&--manca===0)pronto()};
 // in piena gli ulivi hanno le viste da 256 px in KTX2 (D-83); se il KTX2 non si apre, il WebP da 128. Il lato di una
 // vista (uImpG.y, per il margine di mezzo punto dentro la casella) si legge dall'immagine arrivata
 const colore=!leggera&&ulivo&&window.NNKtx2?NNKtx2.carica(SUOLO_DIR+tipo+"-imp.ktx2"+VER).catch(()=>tx(tipo+"-imp.webp",true)):tx(tipo+(leggera?"-imp-l.webp":"-imp.webp"),true);
 colore.then(t=>{t.anisotropy=leggera?1:4;if(t.image&&t.image.width)U.uImpG.value.y=t.image.width/U.uImpG.value.x;U.uAtl.value=t;ok(t)});
 if(normali)tx(tipo+"-imp-n.webp",false).then(t=>{U.uAtlN.value=t;ok(t)});
 m.onBeforeCompile=sh=>{Object.assign(sh.uniforms,U);
  sh.vertexShader=`uniform vec3 uImpC;uniform float uImpR;uniform vec2 uImpG,uLod;
varying vec4 vQa,vQb,vImpF,vImpR;varying float vLod;
vec3 impDir(vec2 f){vec2 p=2.*f/(uImpG.x-1.)-1.;vec3 d=vec3((p.x-p.y)*.5,0.,(p.x+p.y)*.5);d.y=max(1.-abs(d.x)-abs(d.z),0.);return normalize(d);}
vec2 impQ(vec3 o,vec3 d){vec3 rx=normalize(vec3(d.z,0.,-d.x));return vec2(dot(o,rx),dot(o,cross(d,rx)))/(2.*uImpR)+.5;}
`+sh.vertexShader.replace("#include <begin_vertex>",`
   float isc=length(instanceMatrix[0].xyz);vec2 cs=vec2(instanceMatrix[0].x,-instanceMatrix[0].z)/isc;   // coseno e seno del giro dell'istanza
   vLod=smoothstep(uLod.x,uLod.y,distance(cameraPosition,(modelMatrix*instanceMatrix*vec4(0.,1.5,0.,1.)).xyz));
   vec3 dw=cameraPosition-(modelMatrix*instanceMatrix*vec4(uImpC,1.)).xyz;
   vec3 dl=normalize(vec3(cs.x*dw.x-cs.y*dw.z,dw.y,cs.y*dw.x+cs.x*dw.z));dl.y=max(dl.y,.02);dl=normalize(dl);
   vec3 oc=dl/(abs(dl.x)+abs(dl.y)+abs(dl.z));
   vec2 gg=clamp(vec2(oc.x+oc.z,oc.z-oc.x)*.5+.5,0.,1.)*(uImpG.x-1.),f0=min(floor(gg),uImpG.x-2.),fr=gg-f0;
   vec3 rxv=normalize(vec3(dl.z,0.,-dl.x)),off=(position.x*rxv+position.y*cross(dl,rxv))*2.*uImpR;
   #ifdef LEGGERA
    f0+=step(.5,fr);vQa=vec4(impQ(off,impDir(f0)),0.,0.);vQb=vec4(0.);
   #else
    vQa=vec4(impQ(off,impDir(f0)),impQ(off,impDir(f0+vec2(1.,0.))));
    vQb=vec4(impQ(off,impDir(f0+vec2(0.,1.))),impQ(off,impDir(f0+vec2(1.,1.))));
   #endif
   vImpF=vec4(f0,fr);vImpR=vec4(cs,position.xy*2.);
   vec3 transformed=uImpC+off;`);
  sh.fragmentShader=FOGLIA_GLSL+`uniform sampler2D uAtl;uniform vec2 uImpG;varying vec4 vQa,vQb,vImpF,vImpR;varying float vLod;
#if !defined(LEGGERA)||defined(FICO)
uniform sampler2D uAtlN;vec2 iu0,iu1,iu2,iu3;vec4 iw;
#endif
#ifdef FICO
uniform vec3 uFicoAlb;uniform float uFicoSole;
#endif
vec2 impUv(vec2 q,vec2 f){float e=.5/uImpG.y;q=clamp(q,e,1.-e);return (f+vec2(q.x,1.-q.y))/uImpG.x;}
`+IGN+sh.fragmentShader.replace("#include <map_fragment>",`
   #ifdef LEGGERA
    diffuseColor=texture2D(uAtl,impUv(vQa.xy,vImpF.xy));
   #else
    {vec2 fr=vImpF.zw,f0=vImpF.xy;iw=vec4((1.-fr.x)*(1.-fr.y),fr.x*(1.-fr.y),(1.-fr.x)*fr.y,fr.x*fr.y);
     iu0=impUv(vQa.xy,f0);iu1=impUv(vQa.zw,f0+vec2(1.,0.));iu2=impUv(vQb.xy,f0+vec2(0.,1.));iu3=impUv(vQb.zw,f0+vec2(1.,1.));
     vec4 c0=texture2D(uAtl,iu0),c1=texture2D(uAtl,iu1),c2=texture2D(uAtl,iu2),c3=texture2D(uAtl,iu3);
     iw*=vec4(c0.a,c1.a,c2.a,c3.a);float at=iw.x+iw.y+iw.z+iw.w;
     diffuseColor=vec4((c0.rgb*iw.x+c1.rgb*iw.y+c2.rgb*iw.z+c3.rgb*iw.w)/max(at,1e-4),at);}
   #endif
   #ifdef FICO
    diffuseColor.rgb*=uFicoAlb;
   #endif
   if(ign(gl_FragCoord.xy)>=vLod)discard;`)
  .replace("#include <normal_fragment_maps>",`
   #if defined(LEGGERA)&&defined(FICO)
    {vec3 nl=normalize(texture2D(uAtlN,impUv(vQa.xy,vImpF.xy)).xyz*2.-1.+vec3(0.,1e-4,0.));
     normal=normalize(mat3(viewMatrix)*vec3(vImpR.x*nl.x+vImpR.y*nl.z,nl.y,-vImpR.y*nl.x+vImpR.x*nl.z));}
   #elif defined(LEGGERA)
    normal=normalize(vec3(vImpR.zw*.9,.55)+mat3(viewMatrix)*vec3(0.,.35,0.));
   #else
    {vec3 nl=(texture2D(uAtlN,iu0).xyz*2.-1.)*iw.x+(texture2D(uAtlN,iu1).xyz*2.-1.)*iw.y+(texture2D(uAtlN,iu2).xyz*2.-1.)*iw.z+(texture2D(uAtlN,iu3).xyz*2.-1.)*iw.w;
     nl=normalize(nl+vec3(0.,1e-4,0.));
     normal=normalize(mat3(viewMatrix)*vec3(vImpR.x*nl.x+vImpR.y*nl.z,nl.y,-vImpR.y*nl.x+vImpR.x*nl.z));}
   #endif`);
  if(ulivo)sh.fragmentShader=sh.fragmentShader.replace("#include <lights_fragment_end>","#include <lights_fragment_end>\n"+traslucenza(.16,true)+"\n"+luceChiomaImp()+"\n"+OMBRA_TRONCO);
  if(fico&&FICO_LUCE.sole)sh.fragmentShader=sh.fragmentShader.replace("#include <lights_fragment_end>","#include <lights_fragment_end>\n"+LUCE_FICO)};
 m.customProgramCacheKey=()=>ulivo?"imp-ulivo-chioma2":fico?"imp-fico-sole":"imp";return m}
/* gli ulivi della campagna: negli appezzamenti a uliveto (tipoCampo è la stessa formula dello shader del suolo), in
   file regolari. Quasi tutti sono lontani e quindi impostori: per questo ce ne sono tanti, anche in qualità leggera. */
function tipoCampo(ci,ck){const a=ci*.1234+ck*.3871+.17,f=a-Math.floor(a),v=f*(37.7+ci*1.3-ck*.7);return v-Math.floor(v)}
function campagnaUlivi(){const P=[],rg=(()=>{let s=7;return()=>(s=(s*16807)%2147483647)/2147483647})();
 for(let ci=-14;ci<=14;ci++)for(let ck=-18;ck<=10;ck++){if(tipoCampo(ci,ck)<.72)continue;
  for(let qx=ci*26+4.5;qx<=(ci+1)*26-4.5;qx+=5.6)for(let qy=ck*18+4.5;qy<=(ck+1)*18-4.4;qy+=4.6){
   const off=(((ck%2)+2)%2)*11+ck*3.7,a=qx-off+(rg()-.5)*1.2,b=qy+(rg()-.5)*1.2,x=.98*a-.2*b,z=.2*a+.98*b;
   const fuoriPlastico=x<MAS.x0-EXT-3||x>MAS.x1+EXT+3||z<MAS.z0-EXT-3;
   if(fuoriPlastico&&z<MAS.costa-6&&Math.hypot(x,z)<(leggera?190:270))P.push([x,z])}}
 P.sort((p,q)=>Math.hypot(p[0],p[1])-Math.hypot(q[0],q[1]));P.length=Math.min(P.length,leggera?300:800);return P}
/* l'erba dei campi intorno alla masseria: ciuffi sparsi negli appezzamenti a prato (tanti) e a uliveto (pochi), con la
   stessa carta dell'erba del plastico. Fuori dal plastico il terreno scende piano alla quota della campagna in 10 m. */
function quotaSuolo(x,z){const cx=Math.max(MAS.x0,Math.min(MAS.x1,x)),cz=Math.max(MAS.z0,Math.min(MAS.z1,z));
 const k=Math.min(1,Math.max(MAS.x0-x,x-MAS.x1,MAS.z0-z,0)/10),s=k*k*(3-2*k);return altezza(cx,cz)*(1-s)+TERRA_Y*s}
function erbaCampagna(erba){if(!erba||!ALT.d)return;const P=[],rg=(()=>{let s=11;return()=>(s=(s*16807)%2147483647)/2147483647})();
 for(let ci=-7;ci<=7;ci++)for(let ck=-9;ck<=6;ck++){const t=tipoCampo(ci,ck);if(t<.38)continue;
  const off=(((ck%2)+2)%2)*11+ck*3.7;
  for(let j=t<.72?170:45;j>0;j--){const a=ci*26+2.8+rg()*20.4-off,b=ck*18+2.8+rg()*12.4,x=.98*a-.2*b,z=.2*a+.98*b;
   const plastico=x>MAS.x0-1.2&&x<MAS.x1+1.2&&z>MAS.z0-1.2;
   if(!plastico&&z<MAS.costa-3&&Math.hypot(x-4,z+2)<120)P.push([x,z,rg()])}}
 for(let i=P.length-1;i>0;i--){const j=Math.floor(rg()*(i+1)),t=P[i];P[i]=P[j];P[j]=t}
 P.length=Math.min(P.length,leggera?1800:5000);
 const im=new THREE.InstancedMesh(erba.geometry,erba.material,P.length),m4=new THREE.Matrix4(),v=new V3(),q=new THREE.Quaternion(),sc=new V3();
 P.forEach(([x,z,r],i)=>{m4.compose(v.set(x,quotaSuolo(x,z)-.02,z),q,sc.setScalar(.9+.8*r));im.setMatrixAt(i,m4)});
 im.name="erba_campagna";im.frustumCulled=false;im.castShadow=im.receiveShadow=false;FUORI.add(im)}
/* gli alberi con il LOD. Per ogni tipo tengo tutte le posizioni (E) e due gruppi di istanze: le maglie vere per i
   vicini e l'impostore per i lontani; vegLod li riempie di nuovo quando la camera si è spostata di mezzo metro. */
const ALB=[],lodP=new V3(1e9,0,0);
function montaAlberi(gruppi){const P=campagnaUlivi(),m4=new THREE.Matrix4(),qq=new THREE.Quaternion(),sc=new V3(),pos=new V3(),su=new V3(0,1,0),v=new V3();
 const tipi=Object.keys(gruppi).sort(),ul=tipi.filter(t=>/^ulivo/.test(t));
 for(const tipo of tipi){const parti=gruppi[tipo],src=parti[0],E=[];
  for(let i=0;i<src.count;i++){src.getMatrixAt(i,m4);m4.premultiply(src.matrixWorld);E.push(...m4.elements)}
  const k=ul.indexOf(tipo);
  if(k>=0)P.forEach(([x,z],i)=>{if(i%ul.length!==k)return;const r=Math.abs((Math.sin(i*12.9898)*43758.5453)%1);
   qq.setFromAxisAngle(su,r*6.28);sc.setScalar(.85+.3*r);m4.compose(pos.set(x,TERRA_Y-.05,z),qq,sc);E.push(...m4.elements)});
  // centro e raggio: la scatola che contiene tronco e chioma (senza i frutti) e il vertice più lontano dal suo centro
  const corpo=parti.filter(o=>!/_frutti$/.test(o.name)),bb=new THREE.Box3();
  for(const o of corpo){o.geometry.computeBoundingBox();bb.union(o.geometry.boundingBox)}
  const C=bb.getCenter(new V3());let R=0;
  for(const o of corpo){const p=o.geometry.attributes.position;for(let i=0;i<p.count;i++)R=Math.max(R,v.fromBufferAttribute(p,i).distanceTo(C))}
  const a={tipo,n:E.length/16,E:new Float32Array(E),parti:[],imp:null,C,R};
  for(const o of parti){const mc=o.material.clone();mc.userData={};
   const im=new THREE.InstancedMesh(o.geometry,conLod(materialeVeg(mc)),a.n);im.name=o.name;im.frustumCulled=false;im.count=0;
   im.instanceMatrix.setUsage(THREE.DynamicDrawUsage);im.castShadow=!leggera;im.receiveShadow=VEG_AMP[mc.name]===undefined;
   o.parent.remove(o);FUORI.add(im);VEG.parti.push(im);a.parti.push(im)}
  a.imp=new THREE.InstancedMesh(pianoImp,matImpostore(tipo,C,R,()=>{a.imp.visible=true}),a.n);a.imp.name="imp_"+tipo;a.imp.count=0;
  a.imp.instanceMatrix.setUsage(THREE.DynamicDrawUsage);a.imp.frustumCulled=false;a.imp.castShadow=a.imp.receiveShadow=false;a.imp.visible=false;
  FUORI.add(a.imp);ALB.push(a)}
 {const U=[];for(const a of ALB)if(/^ulivo/.test(a.tipo))for(let i=0;i<a.n;i++)U.push(a.E[i*16+12],a.E[i*16+13],a.E[i*16+14]);FXS.ulivi=new Float32Array(U)}   // dove stanno le foglie secche (effetti.js)
 lodP.set(1e9,0,0)}
function vegLod(){if(!ALB.length||!FUORI.visible)return;const c=camera.position;if(lodP.distanceToSquared(c)<.2)return;lodP.copy(c);
 const d0=LOD[0]-2.5,d1=LOD[1]+2.5;
 for(const a of ALB){let nv=0,nl=0;const E=a.E,I=a.imp.instanceMatrix.array;
  for(let i=0;i<a.n;i++){const o=i*16,dx=E[o+12]-c.x,dy=E[o+13]+1.5-c.y,dz=E[o+14]-c.z,d=Math.sqrt(dx*dx+dy*dy+dz*dz),riga=E.subarray(o,o+16);
   if(d<d1){for(const p of a.parti)p.instanceMatrix.array.set(riga,nv*16);nv++}
   if(d>d0){I.set(riga,nl*16);nl++}}
  for(const p of a.parti){p.count=nv;p.instanceMatrix.needsUpdate=true}
  a.imp.count=nl;a.imp.instanceMatrix.needsUpdate=true}}
// l'erba oltre la riva: i ciuffi del plastico sono stati messi con la costa di prima (dritta a z = 35); ora la riva ha cale e
// promontori (terreno.py, D-107): dove rientra un ciuffo resterebbe sospeso sull'acqua, e sulla fascia di sterrato di riva
// (1,5-3 m) l'erba è fuori posto. Si tiene solo quello che ha terra 1,8 m più a sud (la mappa delle altezze dice «mare» oltre la riva).
function senzaErbaSulMare(o){if(!ALT.d||!o.isInstancedMesh||!/^erba/.test(o.name))return;const a=o.instanceMatrix.array;let k=0;
 for(let i=0;i<o.count;i++){const b=i*16;if(altezza(a[b+12],a[b+14]+1.8)<MARE_Y+1.2)continue;if(k!==i)a.copyWithin(k*16,b,b+16);k++}
 o.count=k;o.instanceMatrix.needsUpdate=true}
function montaVegetazione(gl){FUORI.add(gl.scene);gl.scene.updateMatrixWorld(true);
 const gruppi={},tutte=[];gl.scene.traverse(o=>{if(o.isMesh)tutte.push(o)});
 for(const o of tutte){const n=o.name||"",t=o.isInstancedMesh&&(n.match(/^(ulivo\d|ficoindia\d)_/)||[])[1];
  if(t){(gruppi[t]=gruppi[t]||[]).push(o);continue}       // gli alberi con il LOD li monta montaAlberi
  VEG.parti.push(o);o.material=materialeVeg(o.material);
  const carta=VEG_AMP[o.material.name]!==undefined;
  // i tronchi delle viti non fanno ombra (D-70): 47 mila triangoli in meno nella passata delle ombre, e l'ombra di un
  // fusto alto un metro e grosso tre dita sotto le foglie non si vede
  o.castShadow=!leggera&&!/^erba|^orto_|^geranio|^vite\d_tronco/.test(n);o.receiveShadow=!carta;
  senzaErbaSulMare(o);
  if(leggera&&o.isInstancedMesh){if(/^vite\d_/.test(n))alterna(o);const r=VEG_LEGGERA.find(([re])=>re.test(n));if(r)o.count=Math.ceil(o.count*r[1])}}
 montaAlberi(gruppi);erbaCampagna(tutte.find(o=>o.name==="erba"));vegStagione()}
/* ---- la nonna vera (nonna-ninetta.glb) e i suoi gesti ----
   Clip e oggetti di scena li fa app-sorgenti/nonna-ninetta-3d/animazioni/ (il LEGGIMI lì spiega come).
   Nel modello, accanto allo scheletro, ci sono i gruppi «og_<luogo>»: gli oggetti di quel luogo (il secchio e la corda
   del pozzo, il cesto dell'orto…). Qui escono dal modello e vanno a stare nel loro luogo, fermi nel mondo. La clip
   del luogo muove insieme le ossa e gli oggetti: per questo la radice delle animazioni è GR, che li contiene tutti. */
const GR=new THREE.Group(),ANCORE={};
function montaNonna(gl){
 const m=gl.scene;m.traverse(o=>{if(o.isMesh||o.isSkinnedMesh){o.castShadow=true;o.receiveShadow=true;o.frustumCulled=false}
  if(o.isBone&&/Head$/.test(o.name))G.testa=o;if(o.isBone&&/Neck$/.test(o.name))G.collo=o;if(o.isBone&&/RightHand$/.test(o.name))G.manoD=o;
  if(o.isBone&&/LeftToeBase$/.test(o.name))G.piedeS=o;if(o.isBone&&/RightToeBase$/.test(o.name))G.piedeD=o});
 if(G.piedeS&&G.piedeD)G.piedi=[G.piedeS,G.piedeD];
 for(const osso of[G.testa,G.collo])if(osso)G.sguardo.push({osso,base:new THREE.Quaternion(),scritta:new THREE.Quaternion(2,2,2,2)});
 if(G.testa){m.updateMatrixWorld(true);const qm=m.getWorldQuaternion(new THREE.Quaternion()),petto=(G.collo||G.testa).parent;
  const inv=o=>o.getWorldQuaternion(new THREE.Quaternion()).invert(),asse=(x,y,z,o)=>new V3(x,y,z).applyQuaternion(qm).applyQuaternion(inv(o)).normalize();
  G.assi={testa:asse(0,0,1,G.testa),av:asse(0,0,1,petto),su:asse(0,1,0,petto),la:asse(1,0,0,petto)}}
 scene.add(GR);GR.add(N);
 for(const o of m.children.slice()){const k=(o.name.match(/^og_(.+)$/)||[])[1];if(!k||!ST[k])continue;
  const a=new THREE.Group();a.scale.setScalar(.95);a.add(o);a.userData=o.userData||{};GR.add(a);ANCORE[k]=a;montaOggetti(k,o);if(k==="pozzo"){montaCorda(o,a);if(!risparmio&&window.NNEffetti)ACQUA=NNEffetti.acquaPozzo(THREE,o,a,{leggera,particelle:FX,altezza:()=>renderer.domElement.height})}}
 m.scale.setScalar(.95);N.add(m);hips.visible=false;
 G.mixer=new THREE.AnimationMixer(GR);
 for(const c of gl.animations)G.azioni[c.name]=G.mixer.clipAction(c);
 // i giri sul posto si fanno una volta e restano sull'ultimo passo finché non comincia la clip dopo
 for(const k in G.azioni)if(/^Gira/.test(k)){G.azioni[k].setLoop(THREE.LoopOnce,1);G.azioni[k].clampWhenFinished=true}
 const a0=G.azioni.Idle;if(a0){a0.play();G.stato="Idle"}G.pronta=true}
// gli oggetti di un luogo: ombre, riflessi del rame e dell'acqua. Sono maglie rigide mosse dalla clip (nodi, non
// ossa): la scatola si sposta con loro, quindi si possono scartare quando stanno fuori dall'inquadratura (D-70: prima
// si disegnavano sempre tutti, quelli di cucina anche dall'aia e dalla cantina, ~20 chiamate di disegno di troppo)
function montaOggetti(k,gruppo){gruppo.traverse(o=>{if(!o.isMesh)return;const mm=o.material,n=(mm&&mm.name)||"";
  o.castShadow=!leggera&&!/acqua|filo/.test(n);o.receiveShadow=true;o.frustumCulled=!o.isSkinnedMesh;
  if(/acqua/.test(n)){mm.roughness=.05;riflette(mm,1)}else if(n==="rame")riflette(mm,.9)})}
/* la corda del pozzo non è una maglia del modello: è un tubo che si ritende a ogni fotogramma. Parte dal manico del
   secchio (og_corda_s), gira sulla carrucola, scende alle mani (og_corda_a e og_corda_b: li muove la clip, dove la
   nonna stringe), fa una pancia (og_corda_v) fino al gancio sulla cimasa e da lì cade sulla matassa a terra.
   I punti fermi (carrucola, gancio, coda) arrivano dagli «extras» del gruppo: li scrive scene_pozzo.py. */
// gli effetti dell'acqua al pozzo (effetti.js, blocco 4 del 12/12): getto, gocce, cerchi nella conca, terra bagnata
let ACQUA=null;
const CORDA={N:25,L:5,p:[],v:[new V3(),new V3(),new V3(),new V3()],t:new V3(),n:new V3(),b:new V3()};
function montaCorda(gruppo,ancora){const d=gruppo.userData&&gruppo.userData.corda;if(!d)return;
 const t=n=>gruppo.getObjectByName(n),C=CORDA;C.d=d;C.nodi=[t("og_corda_s"),t("og_corda_a"),t("og_corda_b"),t("og_corda_v")];if(C.nodi.some(o=>!o))return;
 const g=new THREE.BufferGeometry(),n=C.N*C.L,idx=[];
 g.setAttribute("position",new THREE.BufferAttribute(new Float32Array(n*3),3));g.setAttribute("normal",new THREE.BufferAttribute(new Float32Array(n*3),3));
 for(let i=0;i<C.N-1;i++)for(let k=0;k<C.L;k++){const a=i*C.L+k,b=i*C.L+(k+1)%C.L;idx.push(a,b,b+C.L,a,b+C.L,a+C.L)}
 g.setIndex(idx);for(let i=0;i<C.N;i++)C.p.push(new V3());
 const mt=t("og_matassa"),m0=mt&&mt.material?mt.material:new THREE.MeshStandardMaterial({color:0x9a7a4f,roughness:.95});
 const m=m0.clone();m.side=THREE.DoubleSide;C.m=new THREE.Mesh(g,m);C.m.frustumCulled=false;C.m.castShadow=!leggera;C.m.receiveShadow=true;ancora.add(C.m);C.ancora=ancora}
function cordaTick(){const C=CORDA;if(!C.m||!C.ancora.visible)return;const an=C.ancora,d=C.d,P=C.p,[cx,cy,cz]=d.ruota,r=d.raggio;
 an.updateMatrixWorld(true);
 const[S,A,B,V]=C.nodi.map((o,i)=>an.worldToLocal(o.getWorldPosition(C.v[i])));
 // dove la corda tocca la ruota (che sta nel piano x-y): dal secchio a sinistra, dalle mani a destra, e l'arco sopra
 const tocca=(p,segno)=>{const dx=p.x-cx,dy=p.y-cy;return Math.atan2(dy,dx)+segno*Math.acos(Math.min(1,r/Math.hypot(dx,dy)))};
 let f1=tocca(S,-1),f2=tocca(A,1),k=0;while(f1<f2)f1+=2*Math.PI;while(f1-f2>2*Math.PI)f1-=2*Math.PI;
 P[k++].copy(S);for(let i=0;i<=8;i++){const f=f1+(f2-f1)*i/8;P[k++].set(cx+r*Math.cos(f),cy+r*Math.sin(f),cz)}
 P[k++].copy(A);P[k++].copy(B);
 const curva=(a,c,b,n)=>{for(let i=1;i<=n;i++){const u=i/n,w=1-u;P[k++].set(w*w*a.x+2*w*u*c[0]+u*u*b[0],w*w*a.y+2*w*u*c[1]+u*u*b[1],w*w*a.z+2*w*u*c[2]+u*u*b[2])}};
 curva(B,[V.x,V.y,V.z],d.gancio,6);P[k++].set(d.coda[0][0],d.coda[0][1],d.coda[0][2]);curva(P[k-1],d.coda[1],d.coda[2],6);
 // il tubo: a ogni punto un anello di L vertici, con la normale portata avanti da un punto all'altro
 const pos=C.m.geometry.attributes.position,nor=C.m.geometry.attributes.normal,t=C.t,n=C.n,b=C.b,rag=d.spessore;n.set(0,0,1);
 for(let i=0;i<C.N;i++){const a=P[Math.max(i-1,0)],c=P[Math.min(i+1,C.N-1)];tmpV.subVectors(c,a);if(tmpV.lengthSq()>1e-10)t.copy(tmpV).normalize();
  n.addScaledVector(t,-n.dot(t));if(n.lengthSq()<1e-6)n.set(t.y,-t.x,0);n.normalize();b.crossVectors(t,n);
  for(let j=0;j<C.L;j++){const f=2*Math.PI*j/C.L,ca=Math.cos(f),sa=Math.sin(f),x=n.x*ca+b.x*sa,y=n.y*ca+b.y*sa,z=n.z*ca+b.z*sa,q=i*C.L+j;
   nor.setXYZ(q,x,y,z);pos.setXYZ(q,P[i].x+x*rag,P[i].y+y*rag,P[i].z+z*rag)}}
 pos.needsUpdate=true;nor.needsUpdate=true}
// ogni fotogramma: gli oggetti stanno nel loro luogo (dentro casa si vedono solo da dentro)
function ancoreTick(){for(const k in ANCORE){const a=ANCORE[k],s=ST[k],q=NODI[k].p;a.visible=s.dentro===NS.dentro;
  a.position.set(q.x,s.dentro?INT_Y:altezza(q.x,q.z),q.z);a.rotation.y=s.face}}
function montaInterni(gl){const m=gl.scene;INT.add(m);INT.updateMatrixWorld(true);
 const luci=new Set();
 m.traverse(o=>{if(o.isMesh){o.castShadow=!leggera;o.receiveShadow=!leggera;const mm=o.material;if(mm&&/luce_porta|cielo_finestra/.test(mm.name||""))luci.add(mm);if(mm&&mm.name==="interni_casa")conRimbalzo(mm);if(mm&&mm.name==="rame"&&!mm.envMap)riflette(mm,.45)}});
 INTERNI.luceGiorno=[...luci];
 const loc=(o,out)=>INT.worldToLocal(o.getWorldPosition(out)),q=new THREE.Quaternion(),d=new V3();
 // postazioni e camere dagli Empty ST_* e CAM_* (la nonna guarda verso il +Y di Blender, che qui è -Z locale)
 for(const k in INT_ST){const nome=ST_DI[k]||k,e=m.getObjectByName("ST_"+nome);if(!e)continue;
  loc(e,tmpV);e.getWorldQuaternion(q);d.set(0,0,-1).applyQuaternion(q);const f=Math.atan2(d.x,d.z),ud=(ANCORE[k]&&ANCORE[k].userData)||{};
  const v=ud.vicino!=null?ud.vicino:(VICINO[k]||0),l=ud.lato!=null?ud.lato:(LATO[k]||0);
  tmpV.x+=Math.sin(f)*v+Math.cos(f)*l;tmpV.z+=Math.cos(f)*v-Math.sin(f)*l;const n=NODI[k];n.p.set(tmpV.x,INT_Y,tmpV.z);
  const st=ST[k];if(!st)continue;st.face=f;
  const c=!CAM_GESTO[k]&&m.getObjectByName("CAM_"+nome);if(c){loc(c,tmpV2);st.cam.set(tmpV2.x-tmpV.x,tmpV2.y,tmpV2.z-tmpV.z)}}
 for(const k in LI){const e=m.getObjectByName("L_"+k);if(e)loc(e,LI[k].position)}
 const pf=m.getObjectByName("pentola_fuoco");if(pf){loc(pf,INTERNI.pentola);INTERNI.pentola.y+=.35}
 accendiFuoco(m);
 FXS.pentola=INT.localToWorld(INTERNI.pentola.clone());
 if(INTERNI.brace)FXS.brace=INT.localToWorld(INTERNI.brace.clone());
 {const fb=m.getObjectByName("TOCCO_forno_bocca");if(fb&&NODI.forno){FXS.fornoBocca=fb.getWorldPosition(new V3());
  const o=new V3(NODI.forno.p.x-FXS.fornoBocca.x,0,NODI.forno.p.z-FXS.fornoBocca.z);if(o.lengthSq()>1e-6)FXS.fornoFuori=o.normalize()}}
 // cantina (D-67): la botte con gli agrumi (accessorio Meshy di Davide, "Baked.001") nella penombra era una massa scura;
 // la sua stessa tessitura le fa da luce tenue, così si leggono doghe, cerchi e frutti senza aggiungere luci
 m.traverse(o=>{if(!o.isMesh||!o.material||o.material.name!=="Baked.001"||!o.material.map)return;const mm=o.material.clone();
  mm.emissiveMap=mm.map;mm.emissive.setRGB(1,.76,.52);mm.emissiveIntensity=.32;o.material=mm});
 // la pentola sul fuoco resta scoperchiata (la nonna ci gira il mestolo): il suo coperchio sta posato sulla pietra del camino
 const sposta=(o,dx,dy,dz)=>{o.getWorldPosition(tmpV);tmpV.x+=dx;tmpV.y+=dy;tmpV.z+=dz;o.parent.worldToLocal(tmpV);o.position.copy(tmpV)};
 const smalto=[];m.traverse(o=>{if(o.isMesh&&o.material&&o.material.name==="pot_enamel_01")smalto.push([o,new THREE.Box3().setFromObject(o)])});
 if(smalto.length===2){smalto.sort((a,b)=>a[1].min.y-b[1].min.y);const[o,b]=smalto[1];sposta(o,.32,INT_Y+.452-b.min.y,.21)}
 // sulla tavola la spianatoia sta davanti alla nonna: la brocca e il piatto di legno le fanno posto
 for(const[mat,dx,dz]of[["Baked",.06,-.2],["carved_wooden_plate",-.05,-.06]]){let o=null;m.traverse(x=>{if(!o&&x.isMesh&&x.material&&x.material.name===mat)o=x});if(o)sposta(o,dx,0,dz)}
 arrediPerStanza(m);
 INTERNI.pronto=true}
/* ---- stanze e archi (D-70). Le tre stanze stanno in fila lungo x (misure di interni.py: STANZE e aperture):
   cantina | cucina | sala, coi muri divisori a x = ±3,775 e un arco in ciascuno. Dentro casa niente nasconde ciò che
   sta dietro un muro: dalla sala si disegnavano anche le botti della cantina e le ceste della dispensa. Ogni arredo
   (le maglie piccole del GLB, non il guscio della casa) appartiene alla stanza del suo centro. Si disegna se sta nella
   stanza della camera; se sta in un'altra, solo se la sua sfera, vista dalla camera, cade nel rettangolo dello schermo
   che si vede attraverso gli archi (il rettangolo di ogni arco, 10 cm di margine, stretto arco dopo arco). Pochi conti
   a fotogramma, solo quando si è dentro. */
const MURI_X=[-3.775,3.775],VARCHI=[{x:-3.775,z:.75,h:2.45},{x:3.775,z:.8,h:2.65}],ARREDI=[];
const stanzaArredo=x=>x<MURI_X[0]?0:x>MURI_X[1]?2:1;
function arrediPerStanza(m){m.updateMatrixWorld(true);const sf=new THREE.Sphere();
 m.traverse(o=>{if(!o.isMesh||o.isSkinnedMesh||!o.frustumCulled)return;const g=o.geometry;if(!g.boundingSphere)g.computeBoundingSphere();
  sf.copy(g.boundingSphere).applyMatrix4(o.matrixWorld);INT.worldToLocal(sf.center);if(sf.radius>2.5)return;   // il guscio della casa resta sempre
  ARREDI.push({o,c:sf.center.clone(),r:sf.radius,st:stanzaArredo(sf.center.x)})});
 for(const a of ANI)if(a.dentro)ARREDI.push({o:a.g,c:a.g.position.clone().setY(.25),r:.6,st:stanzaArredo(a.g.position.x)})}  // il gatto che dorme al focolare non si muove
const _pc=new V3(),_pv=new V3(),RETT=[null,null,null];
// rettangolo dello schermo (x0,y0,x1,y1 da -1 a 1) che si vede attraverso l'arco, stretto con quello di prima
function rettArco(arco,R){let x0=1,y0=1,x1=-1,y1=-1;
 for(const[z,y]of[[-arco.z,0],[arco.z,0],[arco.z,arco.h],[-arco.z,arco.h]]){
  _pv.set(arco.x,y,z).add(INT.position).applyMatrix4(camera.matrixWorldInverse);
  if(_pv.z>-.05)return R;                       // un angolo dell'arco è dietro la camera: non si stringe niente
  _pv.applyMatrix4(camera.projectionMatrix);x0=Math.min(x0,_pv.x);y0=Math.min(y0,_pv.y);x1=Math.max(x1,_pv.x);y1=Math.max(y1,_pv.y)}
 return[Math.max(R[0],x0),Math.max(R[1],y0),Math.min(R[2],x1),Math.min(R[3],y1)]}
function nelRett(A,R){if(R[0]>=R[2]||R[1]>=R[3])return false;
 _pv.copy(A.c).add(INT.position).applyMatrix4(camera.matrixWorldInverse);const d=-_pv.z;if(d<A.r+.05)return true;
 const P=camera.projectionMatrix.elements,sx=A.r*P[0]/d*1.25,sy=A.r*P[5]/d*1.25;
 _pv.applyMatrix4(camera.projectionMatrix);return _pv.x+sx>R[0]&&_pv.x-sx<R[2]&&_pv.y+sy>R[1]&&_pv.y-sy<R[3]}
/* anche gli oggetti di scena dei luoghi di casa (og_<luogo>, nel GLB della nonna, che arriva quando vuole): una sfera
   per luogo intorno agli oggetti fermi, 60 cm più larga perché nel gesto la nonna li sposta. Si segnano la prima volta
   che le ancore stanno già in casa (le mette ancoreTick). Si nasconde il gruppo dentro l'ancora, mai l'ancora: quella
   la accende e la spegne ancoreTick a ogni fotogramma. */
const OG_FATTI=new Set();let OG_TUTTI=false;
function oggettiPerStanza(){let manca=0;for(const k in ANCORE){if(OG_FATTI.has(k)||!ST[k]||!ST[k].dentro)continue;const a=ANCORE[k],o=a.children[0];
  if(!o)continue;if(a.position.y>INT_Y+1){manca++;continue}a.updateWorldMatrix(true,true);const b=new THREE.Box3().setFromObject(o);OG_FATTI.add(k);if(b.isEmpty())continue;
  const sf=b.getBoundingSphere(new THREE.Sphere());sf.center.sub(INT.position);ARREDI.push({o,c:sf.center,r:sf.radius+.6,st:stanzaArredo(sf.center.x)})}
 OG_TUTTI=!manca&&Object.keys(ANCORE).length>0}  // le ancore arrivano tutte insieme con la nonna
let TAGLIO=true;   // ?prova=1: __mondo.taglio(false) disegna tutto, per confrontare le foto
function stanzeTick(){if(!INT.visible||!ARREDI.length)return;if(!OG_TUTTI)oggettiPerStanza();if(!TAGLIO){for(const A of ARREDI)A.o.visible=true;return}
 camera.updateMatrixWorld();const sc=stanzaArredo(_pc.copy(camera.position).sub(INT.position).x);RETT[sc]=null;
 for(const v of[-1,1]){let R=[-1,-1,1,1];for(let s=sc+v;s>=0&&s<=2;s+=v){const arco=VARCHI[v>0?s-1:s];
  R=Math.abs(_pc.x-arco.x)<.3?R:rettArco(arco,R);RETT[s]=R}}
 for(const A of ARREDI)A.o.visible=A.st===sc||nelRett(A,RETT[A.st])}
function caricaMondo(){
 const lo=$("#load"),piccolo=lo&&lo.querySelector("small");
 const fallisce=()=>{if(lo){lo.innerHTML="Non riesco a caricare la masseria 3D.<small>Il ricettario funziona lo stesso: apri l'archivio.</small>";setTimeout(()=>lo.classList.add("gone"),4000)}};
 if(!THREE.GLTFLoader)return fallisce();
 const base=ctx.modelli||"assets/models/",loader=new THREE.GLTFLoader();
 // le maglie sono compresse con meshoptimizer (comprimi.mjs, passo 20): il decodificatore è WebAssembly, permesso solo
 // a questo gioco nella sua CSP (apps.json, scelta di Davide del 12/12). Senza decodificatore i modelli non si aprono.
 if(window.MeshoptDecoder)loader.setMeshoptDecoder(window.MeshoptDecoder);else console.warn("Nonna Ninetta: manca il decodificatore delle maglie");
 // le immagini dei modelli sono KTX2 (ktx2/ktx2.js, blocco 2, D-78): restano compresse sulla scheda video. Il
 // trascodificatore è nostro (trascodifica.wasm, senza codice generato) perché quello di three.js vuole 'unsafe-eval'.
 if(window.NNKtx2){NNKtx2.prepara(renderer);loader.setKTX2Loader(NNKtx2)}else console.warn("Nonna Ninetta: manca il trascodificatore delle immagini");
 const carica=(nome,prog)=>new Promise((ok,ko)=>loader.load(base+nome+VER,ok,prog,ko));
 const alt=fetch(base+"masseria-altezze.json"+VER).then(r=>{if(!r.ok)throw new Error(r.status);return r.json()}).then(d=>{ALT.d=d}).catch(()=>{});
 const mas=carica(leggera||risparmio?"masseria-edifici-leggera.glb":"masseria-edifici.glb",e=>{if(piccolo&&e.total)piccolo.textContent="Apro la masseria: "+Math.round(e.loaded/e.total*100)+"%"});
 // in leggera terreno e muretti semplificati (leggere.mjs, D-70): 43 mila triangoli e quasi 1 MB in meno
 const ter=carica(leggera?"terreno-leggera.glb":"terreno.glb").then(montaTerreno);
 const muri=carica(leggera?"muri-leggera.glb":"muri.glb").then(montaMuri).catch(()=>{});
 carica("pozzo.glb").then(montaPozzo).catch(()=>{});
 const non=carica("nonna-ninetta.glb").then(montaNonna).catch(()=>{/* resta la nonna disegnata */});
 Promise.all([mas,alt,ter,muri,suoloPronto,intonacoPronto]).then(([gl])=>{
  montaMasseria(gl);filoPortale();costaTessitura();
  if(!NS.dentro){NS.pos.y=altezza(NS.pos.x,NS.pos.z);N.position.copy(NS.pos)}
  // la masseria si vede tutta dall'alto, poi la camera scende dalla nonna
  introT=3.4;camS.pos.set(NS.pos.x+44,NS.pos.y+38,NS.pos.z+56);camS.look.set(6,0,-6);
  if(lo)lo.classList.add("gone");
  carica("vegetazione.glb").then(montaVegetazione).catch(()=>{});
  if(!risparmio)caricaAnimali(carica);
  return non}).then(()=>carica(leggera||risparmio?"interni-leggera.glb":"interni.glb")).then(montaInterni).then(()=>nonnaHD(carica)).catch(e=>{if(!MAS.pronto)fallisce();else INTERNI.errore=true});
 // l'ape e la bici nella piazza, dopo, in qualità piena e senza risparmio dati. «lato» è il lato lungo in metri:
 // l'ape 2,6 (cabina alta 1,65, porta 1,15), la bici 1,85 (ruote di 0,67 m, da 28 pollici; D-51)
 if(leggera||risparmio)return;
 setTimeout(()=>{for(const[f,lato,x,z,ry]of[["ape-camper-arancione",2.6,-4.5,-6.6,.45],["bici-vintage",1.85,-8.6,-9.35,Math.PI/2]])
  carica(f+".glb").then(gl=>{const g=adatta(gl.scene,lato);g.position.set(x,altezza(x,z),z);g.rotation.y=ry;FUORI.add(g)}).catch(()=>{})},6000)}
/* B2.4, D-80: in piena la nonna prende colore 2048 e normali 1024 (nel GLB della nonna ci sono 1024 e 512, che bastano
   alla leggera). nonna-ninetta-hd.glb ha solo le due immagini appese a un triangolo (nonna_hd.mjs, passo 22): arriva
   dopo la casa, così il primo caricamento resta com'era, e le immagini piccole si buttano. Se non arriva resta la nonna
   di prima. */
function nonnaHD(carica){if(leggera||risparmio||!G.pronta)return;
 return carica("nonna-ninetta-hd.glb").then(gl=>{let hd=null;gl.scene.traverse(o=>{if(o.isMesh&&o.material&&o.material.name==="Material_0")hd=o.material});
  if(!hd)return;const usate=new Set();
  N.traverse(o=>{const m=o.material;if(!o.isSkinnedMesh||!m||m.name!=="Material_0")return;
   for(const k of["map","normalMap"])if(hd[k]&&m[k]!==hd[k]){if(m[k])usate.add(m[k]);hd[k].anisotropy=m[k]?m[k].anisotropy:1;m[k]=hd[k]}});
  for(const t of usate)t.dispose();G.hd=true}).catch(()=>{})}
// che cosa fa la nonna ferma in ogni postazione → quale clip. I luoghi di GESTO hanno un gesto tutto loro, con i
// loro oggetti (pozzo, orto, focolare, tavola, belvedere, sala, forno, tagliere, cantina); altrove restano i gesti generici.
// Al focolare anche «pour» (in pentola con l'acqua), «wait» (cuoce un'ora) e «shape» (a cucchiaiate nell'olio): lei
// sta alla pentola, gira e assaggia, invece delle mani nel vuoto del gesto generico; al belvedere «plate» è il riposo
// prima di mangiare (D-61).
const GESTO={pozzo:["Pozzo",["water"]],orto:["Orto",["pick"]],focolare:["Focolare",["stir","fry","taste","pour","wait","shape"]],
 tavola:["Tavola",["knead","roll","shape","sprinkle"]],belvedere:["Belvedere",["wait","plate"]],sala:["Sala",["plate"]],
 forno:["Forno",["oven"]],tagliere:["Taglia",["cut"]],cantina:["Cantina",["pour"]]};
const CLIP_ATTO={wait:"Idle",water:"Versa",pick:"Prendi",cut:"Tocca",plate:"Tocca",pour:"Versa",stir:"Tocca",knead:"Tocca",roll:"Tocca",shape:"Tocca",
 fry:"Tocca",taste:"Tocca",oven:"Tocca",cheer:"Idle",sprinkle:"Tocca",touch:"Tocca"};
function gestoQui(){const g=GESTO[NS.station];return g&&g[1].includes(NS.act)&&G.azioni[g[0]]?g[0]:""}
function clipOra(talk){
 if(G.forza)return G.forza.nome;
 const p=NS.pezzi[0];if(NS.moving&&p&&p.tipo==="gira")return p.clip||"Idle";
 if(NS.moving||PORTA.attiva)return"Walking";
 const g=gestoQui();if(g)return g;
 if(talk&&(NS.act==="wait"||(T%6)/6<.62)&&G.azioni.Parla)return"Parla";
 return CLIP_ATTO[NS.act]||"Tocca";
}
// quanto dura il passaggio da una clip all'altra: corto fra camminata e giri a passi (i piedi devono combaciare),
// più lungo quando comincia o lascia il gesto di un luogo (il busto si china, le mani vanno agli oggetti)
const GESTI_LUOGO=new Set(Object.values(GESTO).map(g=>g[0]));
function sfuma(a,b){const g=x=>/^Gira/.test(x);
 if(a==="Walking"&&g(b)||g(a)&&b==="Walking")return .2;
 if(GESTI_LUOGO.has(b))return .5;
 if(GESTI_LUOGO.has(a)&&b==="Walking")return .45;
 if(a==="Walking"&&b==="Idle")return .4;
 return .35}
function glbTick(dt,talk){
 ancoreTick();
 const st=clipOra(talk);
 if(st!==G.stato&&G.azioni[st]){const prima=G.azioni[G.stato],dopo=G.azioni[st];
  dopo.reset();dopo.timeScale=1;dopo.setEffectiveWeight(1);dopo.play();if(prima&&prima!==dopo)prima.crossFadeTo(dopo,sfuma(G.stato,st),false);G.stato=st;G.cicli=0;G.tPrima=0;
  // cambia gesto mentre saluta: il gesto di prima riprende il suo passo e il saluto intero si spegne subito
  const s=G.saluto;if(s){if(s.base){s.base.timeScale=1;s.base=null}if(s.tutto)s.t=Math.max(s.t,s.dur-.45)}}
 // il saluto si somma a ciò che sta facendo: il suo peso sale e scende morbido, e intanto il gesto del luogo si ferma
 // (così gli oggetti restano dove sono) e poi riprende. Un peso alto vince quasi del tutto sulle ossa che il saluto muove.
 const s=G.saluto;
 if(s&&!G.forza){s.t+=dt;const b=.97*Math.min(liscio(s.t/(s.tutto?.45:.3)),liscio((s.dur-s.t)/.45)),W=b/(1-b);
  if(s.fasi)fasiSaluto(s,W);else s.az.setEffectiveWeight(W);
  if(s.base)s.base.timeScale=1-Math.min(liscio(s.t/.3),liscio((s.dur-s.t)/.3));
  if(s.t>=s.dur)fineSaluto()}
 // la camminata va al passo della velocità: a timeScale 1 la clip fa vNat m/s, così i piedi non scivolano
 if(G.stato==="Walking"&&G.azioni.Walking)G.azioni.Walking.timeScale=Math.max(.06,NS.v/CAMM.vNat);   // anche negli ultimi passi, quando rallenta
 if(G.forza){const az=G.azioni[G.forza.nome];if(az){G.mixer.stopAllAction();az.play();az.time=G.forza.t;G.mixer.update(0)}}
 else G.mixer.update(dt);
 // quante volte ha finito il gesto di questo luogo (il giro riparte a gesto finito, non a metà)
 const gq=gestoQui();if(gq&&G.stato===gq){const t=G.azioni[gq].time;if(t<G.tPrima-.5)G.cicli++;G.tPrima=t}
 cordaTick();if(ACQUA)ACQUA.tick(dt,camera);
 // lo sguardo verso chi gioca, sommato all'animazione. Se l'osso ha ancora il valore scritto da noi (nessuna clip lo
 // ha riscritto in questo fotogramma), riparto dalla posa di prima: altrimenti la somma si accumulerebbe.
 if(!G.forza)sguardoTick(dt);
}
/* Lo sguardo verso chi gioca, sommato all'animazione. La testa (e per una parte il collo) si orienta NELLO SPAZIO verso
   la camera: così funziona anche quando è china sulla pentola o sull'orto, dove girare l'osso sul suo asse le
   piegava la testa sulla spalla. Fin dove arriva lo decide il petto: 40° di lato quando parla o la si tocca, 78° nel
   cenno da sopra la spalla (ha le mani occupate e chi gioca le sta dietro). Negli intervalli «testa» scritti dalla
   scena (la mano alla fronte, il mestolo alla bocca) lo sguardo si spegne: lì la testa deve restare dov'è.
   Se l'osso ha ancora il valore scritto da noi (nessuna clip lo ha riscritto in questo fotogramma) riparto dalla
   posa di prima, altrimenti la rotazione si accumulerebbe. */
const qS1=new THREE.Quaternion(),qS2=new THREE.Quaternion(),qS3=new THREE.Quaternion(),qS4=new THREE.Quaternion(),qS5=new THREE.Quaternion(),qS6=new THREE.Quaternion();
const vS1=new V3(),vS2=new V3(),vS3=new V3(),vS4=new V3();
function sguardoTick(dt){
 const H=G.testa,C=G.collo,A=G.assi;if(!H||!A)return;
 for(const o of G.sguardo){const q=o.osso.quaternion;if(o.scritta.equals(q))q.copy(o.base);o.base.copy(q)}
 const g=gestoQui(),sl=G.saluto;let vuole=G.guarda,occupata=false;
 // negli intervalli «testa» della scena la testa la muove il lavoro: niente sguardo verso chi gioca, salvo il cenno,
 // che lì resta breve (poco giro, quasi niente su e giù) perché col busto chino un collo girato sopra la spalla pare staccato
 if(vuole&&g&&G.stato===g&&!(sl&&sl.tutto)){const t=G.azioni[g].time,v=(ANCORE[NS.station]&&ANCORE[NS.station].userData.testa)||[];
  if(v.some(x=>t>=x[0]-.3&&t<=x[1]+.15)){if(sl&&sl.nome==="Cenno")occupata=true;else vuole=0}}
 const k=1-Math.exp(-dt*7);G.guardaW+=((vuole?1:0)-G.guardaW)*k;if(vuole)G.guardaMax+=((occupata?.42:vuole>1?1.36:.7)-G.guardaMax)*k;
 const w=G.guardaW;
 (C||H).parent.getWorldQuaternion(qS1);                                   // il petto, nel mondo
 qS2.copy(qS1);if(C)qS2.multiply(C.quaternion);                           // il collo
 qS3.copy(qS2).multiply(H.quaternion);                                    // la testa
 vS1.copy(A.testa).applyQuaternion(qS3);                                  // dove guarda adesso
 // il riferimento da cui parte la rotazione segue la testa con un filo di ritardo; durante il cenno resta fermo,
 // così il «sì» col capo si vede sopra lo sguardo invece di esserne cancellato
 if(!G.fRif)G.fRif=vS1.clone();else if(!(sl&&sl.nome==="Cenno"&&sl.t<sl.dur-.35))G.fRif.lerp(vS1,1-Math.exp(-dt*12)).normalize();
 if(w>.003){
  H.getWorldPosition(vS2);camera.getWorldPosition(vS3).sub(vS2).normalize();
  vS4.copy(vS3).applyQuaternion(qS5.copy(qS1).invert());                  // la camera vista dal petto
  let gira=Math.atan2(vS4.dot(A.la),vS4.dot(A.av)),alza=Math.asin(Math.max(-1,Math.min(1,vS4.dot(A.su))));
  if(Math.abs(gira)>2.6&&G.guardaLato)gira=Math.abs(gira)*G.guardaLato;G.guardaLato=gira<0?-1:1;   // dietro di lei: non cambia spalla a ogni passo della camera
  const mx=G.guardaMax,fuori=Math.abs(gira)>mx,ma=occupata?.15:.5;gira=Math.max(-mx,Math.min(mx,gira));alza=Math.max(fuori?.04:-ma,Math.min(ma,alza));
  vS4.copy(A.av).multiplyScalar(Math.cos(alza)*Math.cos(gira)).addScaledVector(A.la,Math.cos(alza)*Math.sin(gira)).addScaledVector(A.su,Math.sin(alza)).applyQuaternion(qS1);
  qS4.setFromUnitVectors(G.fRif,vS4);                                     // l'arco intero, nel mondo
  qS5.identity().slerp(qS4,w);qS6.identity().slerp(qS4,w*.6);             // la testa lo fa tutto, il collo per tre quinti (come posa.py)
  if(C){C.quaternion.copy(qS1).invert().multiply(qS6).multiply(qS2);qS2.premultiply(qS6)}
  H.quaternion.copy(qS2).invert().multiply(qS5).multiply(qS3);
 }
 // il «sì» mentre parla; e, solo con i gesti generici di una volta, la testa china sul lavoro
 const giu=G.annuisce*.8*w+(G.stato==="Tocca"||G.stato==="Prendi"||G.stato==="Versa"?cur.hp*.8:0);if(giu)H.rotation.x+=giu;
 for(const o of G.sguardo)o.scritta.copy(o.osso.quaternion);
}
const liscio=x=>x<=0?0:x>=1?1:x*x*(3-2*x);
/* Il saluto quando la si tocca. Sceglie da sé come:
   - mentre cammina, o dove non ha un gesto suo: alza il braccio dalla parte di chi gioca (SalutoD, SalutoS);
   - nel gesto di un luogo, quando non ha niente in mano (gli intervalli «libera» scritti dalla scena): lascia il lavoro,
     si raddrizza, si volta verso chi gioca e saluta con la mano (SalutoT, tutto il corpo);
   - quando tiene la corda o il mestolo: non li molla, guarda da sopra la spalla e saluta col capo (Cenno). */
function saluta(){NS.lookCamT=4;if(!G.pronta||G.saluto||G.forza||PORTA.attiva)return"";
 const g=gestoQui(),nelGesto=!NS.moving&&!!g&&G.stato===g;let nome;
 if(nelGesto){const t=G.azioni[g].time,lib=(ANCORE[NS.station]&&ANCORE[NS.station].userData.libera)||[];nome=lib.some(v=>t>=v[0]&&t<=v[1])?"SalutoT":"Cenno"}
 else{camera.getWorldPosition(tmpV);nome=N.worldToLocal(tmpV).x>0?"SalutoS":"SalutoD"}
 const az=G.azioni[nome];if(!az)return"";
 az.reset();az.setLoop(THREE.LoopOnce,1);az.setEffectiveWeight(0);az.play();
 G.saluto={az,nome,t:0,dur:az.getClip().duration-.04,base:nelGesto?G.azioni[g]:null,tutto:nome==="SalutoT"};
 if(G.saluto.tutto)preparaVolta(G.saluto);
 if(nome==="Cenno")NS.oltreT=3.2;
 return nome}
/* Il saluto intero si volta verso chi gioca e poi torna al lavoro, senza girare sui piedi fermi:
   - meno di VOLTA_PASSI: il corpo gira mentre la clip SalutoT fa i suoi due passettini, all'inizio e alla fine;
   - di più: prima un giro a piccoli passi (GiraS…, GiraD…, Gira180 come nel cammino), poi il saluto già girata, poi un
     altro giro per tornare com'era. Le clip le guida fasiSaluto() a tempo (ognuna nella sua fase), il corpo salutoRotta().
   La testa guarda chi gioca finché non comincia il giro di ritorno. */
const VOLTA_PASSI=50*Math.PI/180;
function preparaVolta(s){
 camera.getWorldPosition(tmpV);const h0=N.rotation.y,a=avvolgi(Math.atan2(tmpV.x-NS.pos.x,tmpV.z-NS.pos.z)-h0),dS=s.dur;
 s.h0=h0;
 if(Math.abs(a)<VOLTA_PASSI){s.rot=[{da:.04,dur:.6,ang:a},{da:dS-.75,dur:.6,ang:avvolgi(NS.face-h0-a)}];NS.lookCamT=dS-.75;return}
 const g1=pezzoGira(a,true),g2=pezzoGira(avvolgi(NS.face-h0-g1.ang),true),a1=G.azioni[g1.clip],a2=G.azioni[g2.clip];
 if(!a1||!a2){s.rot=[{da:.04,dur:.6,ang:a},{da:dS-.75,dur:.6,ang:avvolgi(NS.face-h0-a)}];NS.lookCamT=dS-.75;return}
 const t1=g1.dur,t2=t1+dS;s.dur=t2+g2.dur;
 s.rot=[{da:0,dur:g1.dur,ang:g1.ang},{da:t2,dur:g2.dur,ang:g2.ang}];
 s.fasi=[{az:a1,da:0,a:t1},{az:s.az,da:t1,a:t2},{az:a2,da:t2,a:s.dur}];
 for(const f of s.fasi){if(f.az!==s.az){f.az.reset();f.az.setEffectiveWeight(0);f.az.play()}f.az.timeScale=0}
 NS.lookCamT=t2}
// la direzione del corpo durante il saluto intero: quella di partenza più i giri già fatti (stesso profilo delle clip)
function salutoRotta(s){let h=s.h0;for(const r of s.rot)h+=r.ang*profiloGiro((s.t-r.da)/r.dur);return h}
// le clip delle fasi a tempo: ognuna fa il suo pezzo e passa la mano alla seguente in 0,3 s. Una clip usata da due fasi
// (Gira180 all'andata e al ritorno) la prende la fase che conta di più in quell'istante.
function fasiSaluto(s,W){const scelta=new Map(),n=s.fasi.length;
 s.fasi.forEach((f,i)=>{const q=Math.min(i?liscio((s.t-f.da+.15)/.3):1,i<n-1?liscio((f.a-s.t+.15)/.3):1),c=scelta.get(f.az);
  if(!c||q>c.q)scelta.set(f.az,{q,tempo:Math.max(0,Math.min(f.az.getClip().duration,s.t-f.da))})});
 for(const[az,c]of scelta){az.time=c.tempo;az.setEffectiveWeight(W*c.q)}}
// il saluto finisce (o lo si interrompe): le clip si fermano e il gesto del luogo riprende il suo passo
function fineSaluto(){const s=G.saluto;if(!s)return;
 for(const f of s.fasi||[{az:s.az}]){f.az.stop();f.az.timeScale=1}
 if(s.base)s.base.timeScale=1;if(s.rot)N.rotation.y=avvolgi(N.rotation.y);G.saluto=null}
// i luoghi del giro libero: quelli che hanno un gesto tutto loro (se il modello non è arrivato, tutte le postazioni)
function luoghiGiro(){const v=Object.keys(GESTO).filter(k=>ST[k]&&G.azioni[GESTO[k][0]]);return v.length>1?v:Object.keys(ST)}
// dove va adesso: non dove sta e, se può, non dove stava prima; più spesso resta dalla stessa parte della porta
function prossimoLuogo(){const qui=NODI[NS.station],tutte=luoghiGiro().filter(k=>k!==NS.station&&!(qui&&NODI[k]&&NODI[k].p.distanceTo(qui.p)<1)),nuove=tutte.filter(k=>k!==NS.prima),rosa=nuove.length?nuove:tutte;
 const stessa=rosa.filter(k=>ST[k].dentro===NS.dentro),ks=stessa.length&&Math.random()<.7?stessa:rosa;return ks[Math.floor(Math.random()*ks.length)]||""}
// secondo tocco: lascia quello che fa (o la strada che ha preso) e va in un altro luogo. Rende il luogo, o "" se non può
function cambia(){if(PORTA.attiva||!MAS.pronto)return"";const k=prossimoLuogo();if(!k)return"";NS.idleT=14+Math.random()*12;NS.giriDi="";goTo(k,AZ_GIRO[k]);return k}

/* =========================================================
   API PER IL GIOCO E AVVIO
   ========================================================= */
let rafId=0,fermo=false,ultimo=0,perso=false;
function loop(ts){if(fermo||perso||document.hidden){rafId=0;return}rafId=requestAnimationFrame(loop);
 if(leggera&&ts-ultimo<31)return; // in qualità leggera bastano ~30 fotogrammi al secondo
 ultimo=ts;passo()}
function riparti(){if(!rafId&&!fermo&&!perso&&!document.hidden){clock.getDelta();rafId=requestAnimationFrame(loop)}}
document.addEventListener("visibilitychange",riparti);
// il telefono può togliere la scheda video alla pagina (memoria scarsa, scheda in secondo piano a lungo). three.js
// rifà da solo programmi, texture e buffer quando il contesto torna (prima di questi due ascoltatori, che sono
// registrati dopo i suoi); qui ci si ferma finché manca e, al ritorno, si rifanno i riflessi del cielo (sono un disegno
// fatto una volta nella memoria della scheda, che si è persa) e si riparte
canvas.addEventListener("webglcontextlost",e=>{e.preventDefault();perso=true;cancelAnimationFrame(rafId);rafId=0},false);
canvas.addEventListener("webglcontextrestored",()=>{perso=false;
 const vecchia=RIFL.tex;riflessiCielo();if(RIFL.tex&&RIFL.tex!==vecchia){for(const m of RIFL.mat)m.envMap=RIFL.tex}
 riparti()},false);
const W={goTo:(k,act)=>goTo(k,act),cheer:()=>{NS.cheerT=1.8},boost:()=>{NS.boostT=1.2;(G.manoD&&G.pronta?G.manoD:armR.wr).getWorldPosition(handW);emitFlour(handW,8,.6)},lookCam:()=>{NS.lookCamT=6},
 // saluta(): saluta chi l'ha toccata (rende il nome del saluto scelto); cambia(): va in un altro luogo (rende quale)
 saluta,cambia,inCammino:()=>NS.moving||PORTA.attiva,
 phaseKey:()=>phaseKey(),phaseName:()=>PHN[phaseKey()]+", vento di "+windName,
 imposta,avanzaFase,qualita:Q,stazioni:()=>Object.keys(ST),
 giro:b=>{giroFermo=!b},
 // pausa: quando una scheda copre tutto lo schermo il mondo non si disegna
 pausa:b=>{fermo=!!b;if(!fermo)riparti()},
 stazione:()=>NS.station,
 // inquadra: «Solo nonna» del pannello. La camera torna davanti a lei, un po' più vicina
 inquadra:()=>{camS.yaw=0;camS.pitch=0;camS.zoom=.72;NS.lookCamT=3},
 // salta: la nonna compare subito nella postazione (movimento ridotto, prove)
 salta:(k,act)=>{const s=ST[k];if(!s)return;const n=NODI[k];fineSaluto();PORTA.attiva=false;velo.style.opacity=0;NS.station=k;NS.nodo=k;NS.act=act||AZ_GIRO[k]||"wait";NS.pezzi=[];NS.voluto=null;NS.v=0;NS.moving=false;
  dentroFuori(n.dentro);NS.pos.set(n.p.x,n.dentro?INT_Y:altezza(n.p.x,n.p.z),n.p.z);NS.face=s.face;N.rotation.y=s.face;N.position.copy(NS.pos);introT=0;camSalta()}};
// per le prove automatiche (?prova=1): il mondo si guida dalla console
if(/[?&]prova=1/.test(location.search))window.__mondo=Object.assign({vista:(p,l)=>{introT=0;fermaCam=!!p;if(p){camera.position.set(p[0],p[1],p[2]);camera.lookAt(l[0],l[1],l[2])}},stato:()=>({NS,INTERNI:INTERNI.pronto,MAS:MAS.pronto,G,cur,cam:camera.position.toArray()}),taglio:b=>{TAGLIO=!!b},scena:()=>scene,
 // clip(nome,t): ferma la nonna su un istante di una clip (per guardare un gesto fotogramma per fotogramma); clip() la libera
 clip:(nome,t)=>{G.forza=nome?{nome,t:t||0}:null},
 altezza:(x,z)=>altezza(x,z),
 // rend(): il renderer di three (prove: ombre, perdita del contesto); sole(): luce e se le ombre si aggiornano
 rend:()=>renderer,sole:()=>({i:sun.intensity,agg:ombreAgg,aggiornate:ombreN}),
 // fx(true): gli effetti misurano anche l'area che coprono; fx() dice quante particelle ci sono e quanta area
 fx:m=>{if(m!=null)MISURA_FX=!!m;return FX?{vive:FX.P.conta(),...FX.conti(),area:FX.P.area(),s:FXS}:null},
 ora:t=>{D.t=t;D.ff=null},
 // dtFisso(1/30): ogni fotogramma avanza di 1/30 s; passi(n, ogni): n passi senza disegno, ogni(i) dopo ciascuno
 dtFisso:v=>{DT_FISSO=v||0},
 // fotogramma(): un passo del mondo CON il disegno (per i video a passo fisso, col giro fermo da pausa(true));
 // tempo(n): ms medi per fotogramma disegnato, aspettando che la scheda video (o swiftshader) abbia finito
 fotogramma:()=>passo(),tempo:n=>{const gl=renderer.getContext(),px=new Uint8Array(4);gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,px);const t0=performance.now();for(let i=0;i<n;i++)passo();gl.readPixels(0,0,1,1,gl.RGBA,gl.UNSIGNED_BYTE,px);return(performance.now()-t0)/n},passi:(n,ogni)=>{NON_DISEGNARE=true;try{for(let i=0;i<n;i++){passo();if(ogni)ogni(i)}}finally{NON_DISEGNARE=false}},
 nonna:()=>({N,G,ANCORE,ST,camera,altezza:(x,z)=>altezza(x,z),INT_Y}),lod:(a,b)=>{LOD[0]=a;LOD[1]=b;VEG.U.uLod.value.set(a,b);lodP.set(1e9,0,0)},conti:()=>({...renderer.info.render,tessiture:renderer.info.memory.textures,geometrie:renderer.info.memory.geometries,programmi:(renderer.info.programs||[]).length,alberi:ALB.map(a=>[a.tipo,a.n,a.parti[0].count,a.imp.count,a.imp.visible,+a.R.toFixed(3)])})},W);
camS.pos.copy(camera.position);
imposta(ctx.ambiente||{});
riparti();
caricaMondo();
return W;

}};
})();
