/* Nonna Ninetta · effetti (blocco 4 del rifacimento, 12/12/2026).
   Scritti in three.js, senza librerie (strada B della skill effekseer-vfx-web): EffekseerForWebGL vorrebbe
   WebAssembly o 626 KB di JavaScript, three.quarks chiede three r165 e oltre, three-nebula è ferma da anni.

   Due disegni in tutto per tutti gli effetti (B4.9 della specifica: al più 2 chiamate di disegno in più per scena):

   A. le particelle (particelle(), vita()): un solo THREE.Points per tutto il gioco, con al più 200 particelle vive
      (120 in qualità leggera). Ogni particella ha la sua «ricetta» (vita, misura, colori, alfa, forze) e un aspetto:
      sbuffo morbido che si sfrangia invecchiando (vapore, fumo, polvere, nuvola di farina), bagliore sommato alla luce
      (scintille, braci, lucciole), goccia d'acqua, granello. Sbuffi e bagliori stanno nello stesso disegno grazie
      all'alfa premoltiplicato: un bagliore scrive alfa 0 e quindi si somma, uno sbuffo copre. Array fissi, nessun
      oggetto nuovo a ogni fotogramma; pieno il pozzo, la particella nuova prende il posto della più vecchia.
      Le famiglie (B4.7): vapore dalla pentola, fumo dai comignoli e dalla bocca del forno quando si apre, scintille e
      braci del focolare, farina al tavolo, polvere dei passi sull'aia e sui sentieri, lucciole nelle sere d'estate,
      gocce del pozzo. Ogni sorgente tace oltre 30 m dalla camera, i comignoli oltre 70 m (stanno a 30-40 m da ogni
      postazione: vedi D-77). Con il risparmio dati resta solo la farina (risponde al tocco), come prima.
   B10 (15/12/2026): in questo stesso disegno stanno anche la pioggia (strisce affusolate, prima 700 segmenti in un disegno
      a parte di mondo.js) con gli spruzzi che battono a terra, e le foglie secche sotto gli ulivi (poche, ferme, piatte
      sul suolo). Sono tre aspetti nuovi dello shader: striscia (4), anello dello spruzzo (5), foglia lanceolata (6); e una
      scintilla filante (7). Le foglie e la pioggia stanno nelle caselle riservate come le lucciole (le scrive vita()).
   B. l'acqua del pozzo (acquaPozzo()): una maglia sola, al posto del filo d'acqua di prima (og_getto, nascosto):
      il getto, un nastro che esce dal becco del secchio, fa un piccolo arco e cade nella conca, con strisce che
      scorrono e il bordo morbido, sempre rivolto alla camera; sulla conca i cerchi che si allargano dove cade; a terra
      la chiazza bagnata degli spruzzi, che si asciuga in circa 20 secondi. Il tempo lo dà il gesto: il getto segue la
      scala di og_getto che la clip anima (scene_pozzo.py), le gocce il secchio. I numeri del pozzo arrivano dagli
      «extras» del gruppo og_pozzo (dati() della scena, chiave «acqua»). */
(function(){
"use strict";
const lin=c=>c.map(v=>Math.pow(v/255,2.2));          // i colori delle ricette sono scritti in sRGB, lo shader lavora lineare

/* ---------------- A. le particelle ---------------- */

// gli sbuffi: quattro macchie morbide in una tessitura 2×2 da 128 px, disegnate una volta (niente immagini da scaricare).
// Il rosso è la densità: alta al centro, con buchi di rumore, così alzando la soglia lo sbuffo si sfrangia (erosione).
function macchie(THREE){
 const n=128,h=n/2,c=document.createElement("canvas");c.width=c.height=n;const g=c.getContext("2d"),im=g.createImageData(n,n);
 let sd=11;const r=()=>(sd=(sd*16807)%2147483647)/2147483647;
 const rum=[];for(let i=0;i<17*17;i++)rum.push(r());
 const vn=(x,y)=>{const i=Math.floor(x),j=Math.floor(y),fx=x-i,fy=y-j,u=fx*fx*(3-2*fx),v=fy*fy*(3-2*fy),q=(a,b)=>rum[((b%16+16)%16)*17+((a%16+16)%16)];
  return(q(i,j)*(1-u)+q(i+1,j)*u)*(1-v)+(q(i,j+1)*(1-u)+q(i+1,j+1)*u)*v};
 for(let cel=0;cel<4;cel++){const ox=(cel%2)*h,oy=(cel>>1)*h,P=[];for(let k=0;k<8;k++)P.push([.3+r()*.4,.3+r()*.4,.14+r()*.16]);
  const sx=r()*9,sy=r()*9;
  for(let y=0;y<h;y++)for(let x=0;x<h;x++){const u=(x+.5)/h,v=(y+.5)/h;let a=0;for(const[px,py,pr]of P){const d=Math.hypot(u-px,v-py)/pr;a+=Math.max(0,1-d*d)}
   const nn=vn(u*4+sx,v*4+sy)*.6+vn(u*9+sy,v*9+sx)*.4;
   const rr=Math.hypot(u-.5,v-.5)*2*(.78+.5*vn(u*3+sy*.7,v*3+sx*.7));   // il bordo non è un cerchio: lo sposta il rumore
   const d=Math.hypot(u-.5,v-.5)*2;   // e comunque a zero prima del bordo della cella (se no lo sbuffo esce quadrato)
   a=Math.min(1,a*.5)*Math.max(0,1-rr*rr)*Math.max(0,1-d*d)*(.4+.8*nn);
   const i=((oy+y)*n+ox+x)*4,b=Math.round(Math.min(1,a)*255);im.data[i]=im.data[i+1]=im.data[i+2]=b;im.data[i+3]=255}}
 g.putImageData(im,0,0);const t=new THREE.CanvasTexture(c);t.encoding=THREE.LinearEncoding;return t}

// opz: max (particelle in tutto), riservate (le prime N le muove chi chiama: le lucciole), puntoMax (px, dal dispositivo)
function particelle(THREE,scene,opz){
 const MAX=opz.max,RIS=opz.riservate||0;
 const pos=new Float32Array(MAX*3),col=new Float32Array(MAX*4),dat=new Float32Array(MAX*4);
 const vel=new Float32Array(MAX*3),eta=new Float32Array(MAX),dur=new Float32Array(MAX),ric=new Uint8Array(MAX),
  sca=new Float32Array(MAX),ang=new Float32Array(MAX),vang=new Float32Array(MAX),sem=new Float32Array(MAX),giu=new Float32Array(MAX);
 const RIC=[];let prox=RIS,vive=0,viveDin=0,area=0;const qA=new THREE.Vector3();
 const geo=new THREE.BufferGeometry();
 geo.setAttribute("position",new THREE.BufferAttribute(pos,3));geo.setAttribute("aCol",new THREE.BufferAttribute(col,4));geo.setAttribute("aDat",new THREE.BufferAttribute(dat,4));
 for(const k of["position","aCol","aDat"])geo.attributes[k].setUsage(THREE.DynamicDrawUsage);
 const U={uPx:{value:600},uMax:{value:256},uT:{value:0},uMappa:{value:macchie(THREE)}};
 const mat=new THREE.ShaderMaterial({uniforms:THREE.UniformsUtils.merge([THREE.UniformsLib.fog,{}]),transparent:true,depthWrite:false,fog:true,
  // alfa premoltiplicato: colore·alfa + sotto·(1-alfa). Lo sbuffo copre, il bagliore (alfa 0) si somma
  blending:THREE.CustomBlending,blendEquation:THREE.AddEquation,blendSrc:THREE.OneFactor,blendDst:THREE.OneMinusSrcAlphaFactor,
  vertexShader:"attribute vec4 aCol,aDat;uniform float uPx,uMax;varying vec4 vCol;varying vec4 vDat;varying float vFlat,vPx;\n#include <fog_pars_vertex>\n"+
   "void main(){vec4 mvPosition=modelViewMatrix*vec4(position,1.);gl_Position=projectionMatrix*mvPosition;float z=max(.05,-mvPosition.z);"+
   // vicinissimo alla camera sfuma (skill, 4.3); piccolissimo resta di un pixel e mezzo ma più trasparente (4.2)
   "float px=aDat.x*uPx/z,a=aCol.a*smoothstep(.12,.5,z);if(px<1.5){a*=px/1.5;px=1.5;}"+
   // piattezza: quanto una cosa distesa a terra (foglia, anello) si schiaccia in verticale vista dalla camera (non meno di un terzo: le foglie secche sono arricciate, a raso non spariscono).
   // Il tetto di grandezza a un terzo (aDat.y fra 4 e 5) vale solo per la pioggia, tipo 4: una goccia vicina non diventa un riquadro (D-88)
   "px=min(px,aDat.y>3.99&&aDat.y<4.99?uMax*.3:uMax);vFlat=clamp(abs(normalize(position-cameraPosition).y),.35,1.);vPx=px;"+
   "vCol=vec4(aCol.rgb,a);vDat=aDat;gl_PointSize=a>.002?px:0.;\n#include <fog_vertex>\n}",
  fragmentShader:"uniform sampler2D uMappa;uniform float uT;varying vec4 vCol;varying vec4 vDat;varying float vFlat,vPx;\n#include <fog_pars_fragment>\n"+
   "void main(){vec2 p=gl_PointCoord-.5;float t=floor(vDat.y+.01),cel=floor(fract(vDat.y)*4.+.5),s=sin(vDat.z),c=cos(vDat.z),a,add=0.;vec3 col=vCol.rgb;"+
   "if(t<.5){"+
    // sbuffo: macchia ruotata, sfrangiata dall'età (soglia che sale), più chiara in alto (luce dall'alto)
    "vec2 q=vec2(c*p.x-s*p.y,s*p.x+c*p.y)+.5;if(q.x<0.||q.y<0.||q.x>1.||q.y>1.)discard;"+
    "float m=texture2D(uMappa,(q+vec2(mod(cel,2.),floor(cel*.5)))*.5).r;a=smoothstep(vDat.w,vDat.w+.45,m)*(.55+.45*m);"+
    "col*=mix(.8,1.12,1.-gl_PointCoord.y);"+
   "}else if(t<1.5){"+
    // bagliore: nucleo quasi bianco piccolo, corpo del colore, alone morbido
    "float r=length(p)*2.;if(r>1.)discard;a=exp(-r*r*6.)*.8+(1.-r)*(1.-r)*.35;col=mix(col,vec3(1.,.97,.9),smoothstep(.3,0.,r)*.55);add=1.;"+
    // sfarfallio: ogni brace ha il suo ritmo (dat.w = quanto), così non brillano tutte insieme
    "a*=1.-vDat.w*(.5+.5*sin(uT*(14.+30.*fract(vDat.z*3.1))+vDat.z*17.));"+
   "}else if(t<2.5){"+
    // goccia: corpo chiaro trasparente, un punto di luce in alto a sinistra, bordo morbido
    "float r=dot(p*2.,p*2.);if(r>1.)discard;float l=smoothstep(.35,0.,length(p*2.-vec2(-.3,-.35)));col=mix(vec3(.55,.68,.75),vec3(1.),.35+.65*l);a=(1.-r)*(.55+.45*l);"+
   "}else if(t<3.5){"+
    "float r=length(p)*2.;if(r>1.)discard;a=1.-smoothstep(.45,1.,r);"+
   "}else if(t<4.5){"+
    // striscia di pioggia: sottile, più larga e chiara verso la testa (in basso), coda che sfuma. vDat.w = larghezza / lunghezza
    "float h=gl_PointCoord.y,wf=max(vDat.w,.75/vPx)*(.35+.65*h),x=abs(p.x)/wf;a=(1.-smoothstep(.4,1.,x))*pow(h,1.1)*(1.-smoothstep(.96,1.,h));col=mix(col,vec3(1.),h*.5);"+
   "}else if(t<5.5){"+
    // anello dello spruzzo: disteso a terra, quindi schiacciato in verticale come lo vede la camera
    "vec2 q=vec2(p.x,p.y/vFlat)*2.;float r=length(q);if(r>1.)discard;a=smoothstep(.35,.7,r)*(1.-smoothstep(.7,1.,r));"+
   "}else if(t<6.5){"+
    // foglia secca: lanceolata, appena curva, con la nervatura; distesa a terra (angolo in vDat.z, tonalità in vDat.w)
    "vec2 q=vec2(p.x,p.y/vFlat)*2.;float s2=sin(vDat.z),c2=cos(vDat.z);q=vec2(c2*q.x-s2*q.y,s2*q.x+c2*q.y);"+
    "float u=q.x;if(abs(u)>1.)discard;float v=q.y-.09*u*u,hw=.34*pow(1.-u*u,.7),d=hw-abs(v);a=smoothstep(0.,.05,d);if(a<.01)discard;"+
    "col*=(.78+.34*vDat.w)*(.8+.3*smoothstep(-hw,hw,v))*(1.-.32*smoothstep(.06,0.,abs(v)))*mix(.72,1.,smoothstep(0.,.14,d));"+
   "}else{"+
    // scintilla filante: una goccia di luce allungata in verticale, più viva in testa (in alto), con sfarfallio
    "float r=length(vec2(p.x*2.6,p.y)*2.);if(r>1.)discard;float h=1.-gl_PointCoord.y;a=(exp(-r*r*5.)*.85+(1.-r)*(1.-r)*.3)*(.35+.65*h);col=mix(col,vec3(1.,.96,.86),smoothstep(.3,0.,r)*h*.6);add=1.;"+
    "a*=1.-vDat.w*(.5+.5*sin(uT*(20.+34.*fract(vDat.z*3.1))+vDat.z*17.));"+
   "}a*=vCol.a;if(a<.004)discard;"+
   "gl_FragColor=vec4(col,1.);\n#include <tonemapping_fragment>\n#include <encodings_fragment>\n"+
   // la nebbia: lo sbuffo va verso il suo colore, il bagliore si spegne
   "#ifdef USE_FOG\n#ifdef FOG_EXP2\nfloat ff=1.-exp(-fogDensity*fogDensity*vFogDepth*vFogDepth);\n#else\nfloat ff=smoothstep(fogNear,fogFar,vFogDepth);\n#endif\n"+
   "gl_FragColor.rgb=mix(gl_FragColor.rgb,fogColor,ff*(1.-add));a*=1.-ff*add;\n#endif\n"+
   "gl_FragColor=vec4(gl_FragColor.rgb*a,a*(1.-add));}"});
 Object.assign(mat.uniforms,U);
 const punti=new THREE.Points(geo,mat);punti.frustumCulled=false;punti.renderOrder=5;punti.visible=false;scene.add(punti);

 // ricetta: tipo (0 sbuffo, 1 bagliore, 2 goccia, 3 granello), vita [a,b] s, misura [inizio, fine] m (diametro) e mk (curva),
 // colori (2-4 tappe sRGB lungo la vita), alfa (massimo), tin (s per accendersi), fo (frazione di vita da cui sfuma),
 // grav (m/s², negativa = sale), attrito (1/s), vento (quanto lo porta il vento), turb (m/s di ondeggiamento),
 // ero (quanto si sfrangia a fine vita), luce (1 = la tinge tutta la luce della scena, 0 = brilla da sé; in mezzo: in parte), rot (rad/s)
 function ricetta(r){r.i=RIC.length;r.c=r.colori.map(lin);r.mk=r.mk||1;r.tin=r.tin||.05;r.fo=r.fo==null?.5:r.fo;r.grav=r.grav||0;r.attrito=r.attrito||0;
  r.vento=r.vento||0;r.turb=r.turb||0;r.turbF=r.turbF||0;r.tremo=r.tremo||0;r.ero=r.ero||0;r.luce=r.luce==null?1:r.luce;r.rot=r.rot||0;RIC.push(r);return r}
 // una particella nuova: posizione, velocità; durata (0 = dalla ricetta), scala della misura, terra (sotto muore)
 function nasci(r,x,y,z,vx,vy,vz,durata,scala,terra){
  const i=prox;prox++;if(prox>=MAX)prox=RIS;
  pos[i*3]=x;pos[i*3+1]=y;pos[i*3+2]=z;vel[i*3]=vx;vel[i*3+1]=vy;vel[i*3+2]=vz;eta[i]=0;
  dur[i]=durata>0?durata:r.vita[0]+Math.random()*(r.vita[1]-r.vita[0]);ric[i]=r.i;sca[i]=scala||1;sem[i]=Math.random();
  ang[i]=Math.random()*6.283;vang[i]=(Math.random()-.5)*2*r.rot;giu[i]=terra==null?-1e9:terra;
  dat[i*4+1]=r.tipo+(Math.floor(Math.random()*4))*.25}
 // le riservate le scrive chi chiama
 function scrivi(i,x,y,z,rgb,a,misura,tipo,angolo,extra){pos[i*3]=x;pos[i*3+1]=y;pos[i*3+2]=z;col[i*4]=rgb[0];col[i*4+1]=rgb[1];col[i*4+2]=rgb[2];col[i*4+3]=a;
  dat[i*4]=misura;dat[i*4+1]=tipo;dat[i*4+2]=angolo||0;dat[i*4+3]=extra||0}
 const cam=new THREE.Vector3(),avanti=new THREE.Vector3();
 function tick(dt,camera,T,luce,vento,altezzaSchermo,misura){
  U.uPx.value=altezzaSchermo*.5/Math.tan(camera.fov*Math.PI/360);U.uMax.value=Math.min(altezzaSchermo*.3,opz.puntoMax||256);
  const lr=luce.r,lg=luce.g,lb=luce.b,wx=vento?vento.x:0,wz=vento?vento.z:0;vive=0;viveDin=0;U.uT.value=T%173;
  for(let i=RIS;i<MAX;i++){
   if(dur[i]<=0){if(col[i*4+3]!==0){col[i*4+3]=0;dat[i*4]=0}continue}
   eta[i]+=dt;const f=eta[i]/dur[i];
   if(f>=1||pos[i*3+1]<giu[i]){dur[i]=0;col[i*4+3]=0;dat[i*4]=0;continue}
   const r=RIC[ric[i]],k=r.attrito?Math.exp(-r.attrito*dt):1;
   vel[i*3+1]-=r.grav*dt;vel[i*3]*=k;vel[i*3+1]*=k;vel[i*3+2]*=k;
   let x=pos[i*3]+(vel[i*3]+wx*r.vento)*dt,y=pos[i*3+1]+vel[i*3+1]*dt,z=pos[i*3+2]+(vel[i*3+2]+wz*r.vento)*dt;
   if(r.turb){const s=sem[i]*40,tb=r.turb*(1+r.turbF*(f-.3));x+=Math.sin(T*1.7+s+y*2.1)*tb*dt;z+=Math.cos(T*1.3+s*.7+y*2.6)*tb*dt}
   pos[i*3]=x;pos[i*3+1]=y;pos[i*3+2]=z;
   // colore lungo le tappe, alfa che si accende e sfuma, misura che cresce
   const n=r.c.length-1,u=n?Math.min(n-1e-6,f*n):0,j=Math.floor(u),w=u-j,c0=r.c[j],c1=r.c[Math.min(n,j+1)];
   let R=c0[0]+(c1[0]-c0[0])*w,G=c0[1]+(c1[1]-c0[1])*w,B=c0[2]+(c1[2]-c0[2])*w;if(r.luce){const q=r.luce;R*=1+(lr-1)*q;G*=1+(lg-1)*q;B*=1+(lb-1)*q}
   const fo=f<=r.fo?0:(f-r.fo)/(1-r.fo),a=r.alfa*Math.min(1,eta[i]/r.tin)*(1-fo*fo*(3-2*fo));
   col[i*4]=R;col[i*4+1]=G;col[i*4+2]=B;col[i*4+3]=a;
   dat[i*4]=(r.misura[0]+(r.misura[1]-r.misura[0])*(1-Math.pow(1-f,r.mk)))*sca[i];
   ang[i]+=vang[i]*dt;dat[i*4+2]=ang[i];dat[i*4+3]=r.tremo||r.ero*f*f;vive++;viveDin++}
  for(let i=0;i<RIS;i++)if(col[i*4+3]>0)vive++;
  punti.visible=vive>0;
  if(vive){geo.attributes.position.needsUpdate=geo.attributes.aCol.needsUpdate=geo.attributes.aDat.needsUpdate=true}
  // per le prove: quanta parte dello schermo coprono le particelle (somma dei dischi, in schermi)
  if(misura){area=0;camera.getWorldPosition(cam);camera.getWorldDirection(avanti);const L=camera.aspect*altezzaSchermo*altezzaSchermo;
   for(let i=0;i<MAX;i++){if(!(col[i*4+3]>0))continue;const z=(pos[i*3]-cam.x)*avanti.x+(pos[i*3+1]-cam.y)*avanti.y+(pos[i*3+2]-cam.z)*avanti.z;if(z<.05)continue;
    qA.set(pos[i*3],pos[i*3+1],pos[i*3+2]).project(camera);if(Math.abs(qA.x)>1.15||Math.abs(qA.y)>1.15)continue;
    const px=Math.min(dat[i*4+1]>3.99&&dat[i*4+1]<4.99?U.uMax.value*.3:U.uMax.value,Math.max(1.5,dat[i*4]*U.uPx.value/z));area+=Math.PI*px*px/4/L}}}
 return {nasci,scrivi,ricetta,tick,punti,MAX,RIS,conta:()=>vive,contaDin:()=>viveDin,area:()=>area};
}

/* Le famiglie del blocco 4 (B4.7) e le loro sorgenti. s è lo stato che mondo.js riempie a ogni fotogramma:
   T, dentro, notte (0..1), stagione, pioggia, vento (Vector3), luce (Color lineare: quanto è illuminato un fumo qui),
   pentola, brace, fornoBocca, fornoFuori (Vector3 nel mondo, o null), fornoAperto (0..1 mentre lo sportello è aperto),
   piedi ([Vector3, Vector3] punte dei piedi), terra (y del suolo sotto la nonna), cammina, polvere (0..1 qui),
   centro (dove stanno le lucciole), suolo(x,z) (altezza del terreno). */
function vita(THREE,scene,opz){
 const leggera=!!opz.leggera,risp=!!opz.risparmio,NL=risp?0:leggera?12:24,K=leggera?.6:1;
 // caselle riservate (le scrive vita(), non il pozzo): lucciole, foglie secche, pioggia. Il pozzo delle particelle «vive»
 // resta com'era (200 in piena, 120 in leggera, lucciole comprese): le foglie e la pioggia si aggiungono, sempre nello stesso disegno
 const CAP=leggera?8:14,NF=risp?0:3*CAP,NP=risp?150:leggera?600:1100,RIS=NL+NF+NP;
 const P=particelle(THREE,scene,{max:(leggera?120:200)+NF+NP,riservate:RIS,puntoMax:opz.puntoMax});
 const R=Math.random,V3=THREE.Vector3;
 const RC={
  vapore:P.ricetta({tipo:0,vita:[1.4,2.1],misura:[.07,.46],mk:1.4,colori:[[238,238,240],[212,219,228]],alfa:.16,tin:.2,fo:.2,grav:-.3,attrito:.9,turb:.14,ero:.75,rot:.4}),
  // B10.2: il fumo del comignolo parte scuro e bruno, vira al grigio e poi quasi si fonde col cielo; ondeggia di più salendo (turbF)
  fumo:P.ricetta({tipo:0,vita:[6,9],misura:[.26,2.8],mk:2.2,colori:[[84,76,69],[128,121,115],[164,161,158],[190,189,188]],alfa:.4,tin:.3,fo:.35,grav:-.06,attrito:.35,vento:.9,turb:.2,turbF:2,ero:.65,rot:.25}),
  // B10.2: il fumo del forno esce caldo (tinta bruna), si schiarisce salendo, cresce e si sfilaccia; nasce piano (tin) e sfuma da metà vita
  fornoFumo:P.ricetta({tipo:0,vita:[1.9,2.8],misura:[.08,.58],mk:1.7,colori:[[142,112,86],[104,96,90],[150,145,141],[182,179,176]],alfa:.4,tin:.22,fo:.2,grav:-.4,attrito:1.2,turb:.06,turbF:2.2,ero:.7,rot:.5}),
  // B10.2: le scintille sono gocce di luce filanti (tipo 7, allungate in verticale) che sfarfallano e passano da bianco-giallo ad arancio e a rosso spento;
  // le braci sono più piccole e tonde, con un sfarfallio lento
  scintilla:P.ricetta({tipo:7,vita:[.7,1.5],misura:[.07,.03],colori:[[255,246,220],[255,176,80],[220,92,30],[96,32,12]],alfa:1,tin:.02,fo:.5,grav:-.6,attrito:1.5,turb:.35,tremo:.55,luce:0}),
  brace:P.ricetta({tipo:1,vita:[1.6,2.6],misura:[.014,.007],colori:[[255,196,96],[226,98,32],[84,26,10]],alfa:.85,tin:.2,fo:.4,grav:-.25,attrito:1,turb:.25,tremo:.35,luce:0}),
  farina:P.ricetta({tipo:3,vita:[1.2,1.8],misura:[.017,.014],colori:[[252,251,248]],alfa:.9,tin:.02,fo:.7,turb:.02,luce:.5}),
  nuvola:P.ricetta({tipo:0,vita:[1.1,1.7],misura:[.07,.3],mk:1.5,colori:[[252,251,248]],alfa:.34,tin:.08,fo:.2,grav:.05,attrito:2,turb:.05,ero:.55,rot:.8,luce:.6}),
  polvere:P.ricetta({tipo:0,vita:[1,1.6],misura:[.1,.42],mk:2,colori:[[200,184,162],[218,207,192]],alfa:.5,tin:.08,fo:.25,grav:.08,attrito:2.2,vento:.35,turb:.1,ero:.55,rot:.7}),
  goccia:P.ricetta({tipo:2,vita:[.4,.6],misura:[.01,.01],colori:[[255,255,255]],alfa:1,tin:.04,fo:0,grav:9.8,luce:0}),
  // B10: l'anello dell'acqua che batte a terra con la pioggia (nasce piccolo e si allarga in un terzo di secondo)
  spruzzo:P.ricetta({tipo:5,vita:[.3,.45],misura:[.03,.2],mk:1,colori:[[236,242,248]],alfa:.85,tin:.01,fo:.1,luce:.6})};
 const LUC=lin([200,255,110]),lucc=[];
 for(let i=0;i<NL;i++)lucc.push({x:0,y:0,z:0,f:R()*6.28,g:R()*6.28,per:2+R()*2.5,off:R(),vita:0});
 const COMIGNOLI=opz.comignoli||[],acc=new Float32Array(10),pr=[[0,0],[0,0]],cam=new V3(),dirC=new V3();
 const sstep=(a,b,x)=>{const t=Math.max(0,Math.min(1,(x-a)/(b-a)));return t*t*(3-2*t)};

 /* ---- la pioggia (B10.1): strisce affusolate, ognuna con la sua lunghezza e velocità. Stanno ferme nel mondo (se la camera
    si sposta, la pioggia no) dentro un cubo attorno alla camera: uscite da un lato rientrano dall'altro, cadute sotto il
    cubo rientrano in alto. Prima erano 700 segmenti di linea in un disegno a parte (mondo.js); ora sono nei punti. */
 const PI0=NL+NF,BX=8,BH=12,pX=new Float32Array(NP),pY=new Float32Array(NP),pZ=new Float32Array(NP),pV=new Float32Array(NP),pL=new Float32Array(NP),pA=new Float32Array(NP);
 for(let j=0;j<NP;j++){pV[j]=9+R()*4;pL[j]=.3+R()*.28;pA[j]=.55+R()*.45}
 const PIO=lin([205,224,238]);let piovuto=false,pInit=false,nPio=0;
 function pioggia(dt,s,camera){
  const piove=!!s.pioggia&&!s.dentro;
  if(!piove){if(piovuto){for(let j=0;j<NP;j++)P.scrivi(PI0+j,0,-1e4,0,PIO,0,0,4,0);piovuto=false;nPio=0}return}
  piovuto=true;const cx=cam.x,cy=cam.y,cz=cam.z;
  if(!pInit){for(let j=0;j<NP;j++){pX[j]=cx+(R()*2-1)*BX;pZ[j]=cz+(R()*2-1)*BX;pY[j]=cy-5+R()*BH}pInit=true}
  // pallida e azzurra, in parte tinta dalla luce (di notte meno, ma resta visibile sul buio)
  const L=s.luce,rr=PIO[0]*(.45+.55*L.r),gg=PIO[1]*(.45+.55*L.g),bb=PIO[2]*(.45+.55*L.b),col=[rr,gg,bb];nPio=NP;
  for(let j=0;j<NP;j++){
   if(dt>0)pY[j]-=pV[j]*dt;
   // il cubo segue la camera: ciò che ne esce rientra dal lato opposto (anche dopo un salto della camera, per questo il resto della divisione)
   let dx=pX[j]-cx,dz=pZ[j]-cz,yy=pY[j]-(cy-5);
   if(dx>BX||dx<-BX){dx=((dx+BX)%(2*BX)+2*BX)%(2*BX)-BX;pX[j]=cx+dx}
   if(dz>BX||dz<-BX){dz=((dz+BX)%(2*BX)+2*BX)%(2*BX)-BX;pZ[j]=cz+dz}
   if(yy<0||yy>BH){yy=(yy%BH+BH)%BH;pY[j]=cy-5+yy}
   const fa=(1-sstep(BX*.55,BX,Math.hypot(dx,dz)))*sstep(0,1.2,yy)*(1-sstep(BH-1.2,BH,yy))*sstep(2.2,4,Math.hypot(dx,pY[j]-cy,dz)); // vicino alla camera niente: un rettangolo grande per ogni goccia costerebbe troppo al telefono
   P.scrivi(PI0+j,pX[j],pY[j],pZ[j],col,pA[j]*fa,pL[j],4,0,.015)}
  // gli spruzzi: anelli a terra, davanti a chi guarda (dentro il pozzo delle particelle «vive», quindi si contano con quelle)
  if(dt>0&&!risp&&s.quota){camera.getWorldDirection(dirC);const az=Math.atan2(dirC.z,dirC.x);
   for(let n=quante(6,(leggera?50:100),dt);n>0;n--){const a=az+(R()-.5)*1.9,r=1.4+Math.sqrt(R())*8,x=cx+Math.cos(a)*r,z=cz+Math.sin(a)*r,y=s.quota(x,z)+.02;
    if(cy-y<14)P.nasci(RC.spruzzo,x,y,z,0,0,0,0,.8+.5*R(),null)}}}

 /* ---- le foglie secche sotto gli ulivi (B10.1, nuove): poche, ferme, distese a terra attorno ai tre ulivi più vicini entro
    27 m dalla camera (distanza vera, anche in altezza) (oltre, niente; con il risparmio dati niente). Ogni foglia ha il suo tronco, la sua misura e la sua
    tinta; quando cambiano gli ulivi vicini le foglie dei lontani sfumano e le libere vanno ai nuovi. Con la stagione
    cambia quante se ne vedono (più in autunno, meno in primavera); con la pioggia sono più scure (bagnate). */
 const FO=[],FOGC=[lin([204,152,84]),lin([178,124,66]),lin([192,162,98])],STAG={autunno:1,inverno:.8,estate:.6,primavera:.45};
 for(let k=0;k<NF;k++)FO.push({t:-1,x:0,y:0,z:0,rot:0,m:.07,v:.5,a:0,c:FOGC[k%3]});
 let fT=0,fSet=[];
 function foglie(dt,s){
  if(!NF)return;
  const U=s.ulivi,att=!!U&&!s.dentro&&!!s.quota;fT-=dt;
  if(att&&fT<=0){fT=.4;
   const b=[[1e9,-1],[1e9,-1],[1e9,-1]];
   for(let n=0;n<U.length/3;n++){const dx=U[n*3]-cam.x,dy=U[n*3+1]+1.5-cam.y,dz=U[n*3+2]-cam.z,d=dx*dx+dy*dy+dz*dz;if(d>729||d>=b[2][0])continue;b[2]=[d,n];b.sort((p,q)=>p[0]-q[0])}
   const prima=fSet.length===0;fSet=b.filter(e=>e[1]>=0).map(e=>e[1]);
   const cnt=new Map(fSet.map(n=>[n,0]));
   for(const f of FO)if(cnt.has(f.t))cnt.set(f.t,cnt.get(f.t)+1);
   for(const f of FO){if(cnt.has(f.t)||f.a>.02)continue;         // libera: la prende il tronco che ne ha meno (sotto il tetto)
    let best=-1,bc=CAP;for(const[n,c]of cnt)if(c<bc){bc=c;best=n}
    if(best<0)continue;
    const a=R()*6.28,r=.4+Math.pow(R(),.7)*2.2,x=U[best*3]+Math.cos(a)*r,z=U[best*3+2]+Math.sin(a)*r;
    f.t=best;f.x=x;f.z=z;f.y=s.quota(x,z)+.012;f.rot=R()*6.28;f.m=.24+R()*.12;f.v=R();f.c=FOGC[Math.floor(R()*3)];cnt.set(best,bc+1);
    if(prima)f.a=1}}               // appena arrivati vicino agli ulivi le foglie sono già lì, non spuntano
  if(!att&&fSet.length){fSet=[];fT=0}
  const L=s.luce,lim=NF*(STAG[s.stagione]||.6),bagnato=s.pioggia?.72:1;
  for(let k=0;k<NF;k++){const f=FO[k],vuole=att&&f.t>=0&&fSet.includes(f.t)&&k<lim?1:0;
   f.a+=(vuole-f.a)*Math.min(1,dt*3);
   if(f.a<.01){P.scrivi(NL+k,0,-1e4,0,f.c,0,0,6,0);continue}
   P.scrivi(NL+k,f.x,f.y,f.z,[f.c[0]*L.r*bagnato,f.c[1]*L.g*bagnato,f.c[2]*L.b*bagnato],f.a*.96,f.m,6,f.rot,f.v)}}
 let fornoPrima=0;
 const vicino=(p,d)=>p&&cam.distanceToSquared(p)<d*d;
 // un ritmo continuo (n al secondo) diventa un numero intero di nascite per fotogramma
 const quante=(k,ritmo,dt)=>{acc[k]+=ritmo*dt;const n=Math.floor(acc[k]);acc[k]-=n;return n};

 function tick(dt,camera,s,altezzaSchermo,misura){
  camera.getWorldPosition(cam);
  if(!risp&&dt>0){
   if(s.dentro){
    // vapore dalla pentola: sale, si allarga e sfuma (al posto delle 5 carte di prima, che erano 5 disegni)
    if(vicino(s.pentola,30))for(let n=quante(0,7.5*K,dt);n>0;n--){const a=R()*6.28,r=R()*.06;
     P.nasci(RC.vapore,s.pentola.x+Math.cos(a)*r,s.pentola.y-.05,s.pentola.z+Math.sin(a)*r,(R()-.5)*.07,.3+R()*.15,(R()-.5)*.07)}
    // il focolare: scintille (ogni tanto uno scoppiettio di 4-7) e braci che galleggiano
    if(vicino(s.brace,30)){let n=quante(1,2*K,dt);if(R()<dt*.15)n+=4+Math.floor(R()*4*K);
     for(;n>0;n--){const a=R()*6.28,r=R()*.07;P.nasci(RC.scintilla,s.brace.x+Math.cos(a)*r,s.brace.y+.03,s.brace.z+Math.sin(a)*r,(R()-.5)*.3,.6+R()*.7,(R()-.5)*.3)}
     for(n=quante(2,1*K,dt);n>0;n--){const a=R()*6.28,r=R()*.1;P.nasci(RC.brace,s.brace.x+Math.cos(a)*r,s.brace.y+.05,s.brace.z+Math.sin(a)*r,(R()-.5)*.1,.2+R()*.2,(R()-.5)*.1)}}
    // il forno: quando lo sportello si apre esce uno sbuffo di caldo e di fumo, poi un filo finché resta aperto
    if(vicino(s.fornoBocca,30)&&s.fornoFuori){const ap=s.fornoAperto||0;let n=quante(3,ap>.5?2.5*K:0,dt);if(ap>.5&&fornoPrima<=.5)n+=Math.round(10*K);
     const b=s.fornoBocca,o=s.fornoFuori;
     for(;n>0;n--)P.nasci(RC.fornoFumo,b.x+o.x*.02+(R()-.5)*.12,b.y+.26+R()*.04,b.z+o.z*.02+(R()-.5)*.12,o.x*(.15+R()*.15)+(R()-.5)*.06,.15+R()*.15,o.z*(.15+R()*.15)+(R()-.5)*.06)}
    fornoPrima=s.fornoAperto||0}
   else{
    // i comignoli: fumo che esce veloce, rallenta, si allarga e va col vento
    COMIGNOLI.forEach((c,k)=>{if(!vicino(c.p,70))return;for(let n=quante(4+k,c.forza*3*K,dt);n>0;n--){const a=R()*6.28,r=R()*.18;
     P.nasci(RC.fumo,c.p.x+Math.cos(a)*r,c.p.y,c.p.z+Math.sin(a)*r,(R()-.5)*.15,.9+R()*.3,(R()-.5)*.15,0,.8+R()*.4*c.forza)}});
    // la polvere dei passi: al passo (la punta del piede torna a terra) due sbuffi bassi che si allargano
    if(s.cammina&&s.piedi&&s.polvere>0&&!s.pioggia&&vicino(s.piedi[0],30)){
     for(let k=0;k<2;k++){const p=s.piedi[k],h=p.y-s.terra;
      // con isteresi: la punta (l'osso sta a 4-5 cm da terra in appoggio) si arma sopra 9 cm e fa polvere scendendo sotto 6
      if(h>.09)pr[k][0]=1;
      else if(pr[k][1]&&pr[k][0]&&h<.06){pr[k][0]=0;const q=(s.stagione==="inverno"?.4:s.stagione==="estate"?1:.7)*s.polvere;
       for(let m=0;m<3;m++){const a=R()*6.28,vv=.3+R()*.25;P.nasci(RC.polvere,p.x+Math.cos(a)*.06,s.terra+.03,p.z+Math.sin(a)*.06,Math.cos(a)*vv,.12+R()*.15,Math.sin(a)*vv,0,.6+.5*q)}}
      pr[k][1]=1}}
    else pr[0][1]=pr[1][1]=0}}
  // le lucciole: d'estate, di sera e di notte, all'aperto e senza pioggia. Vagano piano attorno a dove sta la nonna e
  // si accendono a lampi (presto accese, piano spente), ognuna col suo ritmo
  const kL=(!s.dentro&&s.stagione==="estate"&&!s.pioggia&&s.centro)?Math.max(0,Math.min(1,(s.notte-.25)/.5)):0;
  for(let i=0;i<NL;i++){const L=lucc[i];
   if(kL<=0){P.scrivi(i,0,-1e4,0,LUC,0,0,1);L.vita=0;continue}
   if(L.vita<=0||Math.hypot(L.x-s.centro.x,L.z-s.centro.z)>11){const a=R()*6.28,r=2.5+R()*7;L.x=s.centro.x+Math.cos(a)*r;L.z=s.centro.z+Math.sin(a)*r;
    L.y=(s.suolo?s.suolo(L.x,L.z):0)+.3+R()*1.5;L.vita=12+R()*20}
   L.vita-=dt;const t=s.T;
   const x=L.x+Math.sin(t*.31+L.f)*.6+Math.sin(t*.73+L.g)*.25,y=L.y+Math.sin(t*.47+L.g)*.25,z=L.z+Math.cos(t*.29+L.f)*.6+Math.cos(t*.61+L.f)*.25;
   const ph=((t/L.per+L.off)%1+1)%1,b=Math.min(1,ph/.06)*(1-Math.min(1,Math.max(0,(ph-.18)/.3)));
   P.scrivi(i,x,y,z,LUC,b*kL*Math.min(1,L.vita),.08,1,0)}
  pioggia(dt,s,camera);foglie(dt,s);
  P.tick(dt,camera,s.T,s.luce,s.dentro?null:s.vento,altezzaSchermo,misura)}

 // la farina al tavolo: granelli che scendono e si posano a «giu», e con i gesti grandi una nuvoletta
 function farina(p,n,spread,giu){
  for(let k=0;k<n;k++)P.nasci(RC.farina,p.x+(R()-.5)*.05,p.y,p.z+(R()-.5)*.05,(R()-.5)*spread,-.2-R()*.4,(R()-.5)*spread,0,1,giu);
  if(n>=3||R()<.15)P.nasci(RC.nuvola,p.x,p.y-.03,p.z,(R()-.5)*.1,-.08,(R()-.5)*.1,0,n>=6?1.6:1,giu)}
 // le gocce del pozzo (le muove acquaPozzo(), nel mondo)
 function goccia(x,y,z,vx,vy,vz,durata,misura,terra){P.nasci(RC.goccia,x,y,z,vx,vy,vz,durata,misura/.01,terra)}
 return {tick,farina,goccia,P,conti:()=>{const ris=P.conta()-P.contaDin(),fo=FO.filter(f=>f.a>.01).length;return{vive:P.conta(),dinamiche:P.contaDin(),riservate:ris,pioggia:nPio,foglie:fo,lucciole:Math.max(0,ris-nPio-fo)}}};
}

/* ---------------- B. l'acqua del pozzo ---------------- */
// opz.particelle: il sistema di vita() (le gocce stanno lì); senza, il pozzo non fa gocce
function acquaPozzo(THREE, gruppo, ancora, opz){
 const t=n=>gruppo.getObjectByName(n);
 const getto=t("og_getto"),secchio=t("og_secchio"),sAcqua=t("og_secchio_acqua"),conca=t("og_conca"),cAcqua=t("og_conca_acqua");
 const d=(gruppo.userData&&gruppo.userData.acqua)||null;
 if(!getto||!secchio||!sAcqua||!cAcqua||!d)return null;
 getto.traverse(o=>{if(o.isMesh)o.visible=false});                 // il filo di prima: lo sostituisce il nastro
 const V3=THREE.Vector3,FX=opz&&opz.particelle;
 const vA=new V3(),vB=new V3(),vC=new V3(),vE=new V3(),vT=new V3(),vS=new V3(),vV=new V3(),vQ=new V3(),w1=new V3(),w2=new V3();
 const unif={uT:{value:0}};

 // una maglia: prima i due quadrati (cerchi sulla conca, chiazza a terra), poi il nastro del getto (N tratti, due
 // vertici per punto). aTipo: 0 nastro, 1 cerchi, 2 chiazza. Si disegnano in quest'ordine, il getto sopra i cerchi
 const N=18,NV=(N+1)*2,pos=new Float32Array((NV+8)*3),uv=new Float32Array((NV+8)*2),tipo=new Float32Array(NV+8),idx=[];
 for(let i=0;i<=N;i++)uv.set([0,i/N,1,i/N],i*4);
 uv.set([-1,-1,1,-1,1,1,-1,1,-1,-1,1,-1,1,1,-1,1],NV*2);tipo.fill(1,NV,NV+4);tipo.fill(2,NV+4,NV+8);
 idx.push(NV,NV+1,NV+2,NV,NV+2,NV+3,NV+4,NV+5,NV+6,NV+4,NV+6,NV+7);
 for(let i=0;i<N;i++){const a=i*2;idx.push(a,a+1,a+2,a+1,a+3,a+2)}
 const g=new THREE.BufferGeometry();g.setAttribute("position",new THREE.BufferAttribute(pos,3));g.setAttribute("uv",new THREE.BufferAttribute(uv,2));
 g.setAttribute("aTipo",new THREE.BufferAttribute(tipo,1));g.setIndex(idx);
 const uA={uT:unif.uT,uA:{value:0},uCerchi:{value:0},uBagnato:{value:0},uImp:{value:new THREE.Vector2()}};
 const m=new THREE.ShaderMaterial({uniforms:THREE.UniformsUtils.merge([THREE.UniformsLib.fog,{}]),transparent:true,depthWrite:false,side:THREE.DoubleSide,fog:true,
  polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2,
  vertexShader:"attribute float aTipo;varying vec2 vUv;varying float vTipo;\n#include <fog_pars_vertex>\nvoid main(){vUv=uv;vTipo=aTipo;vec4 mvPosition=modelViewMatrix*vec4(position,1.);gl_Position=projectionMatrix*mvPosition;\n#include <fog_vertex>\n}",
  fragmentShader:"uniform float uT,uA,uCerchi,uBagnato;uniform vec2 uImp;varying vec2 vUv;varying float vTipo;\n#include <fog_pars_fragment>\n"+
   "float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}"+
   "float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}"+
   "void main(){vec4 c;"+
   "if(vTipo<.5){float x=abs(vUv.x*2.-1.);"+
    // il getto: strisce che scorrono giù (due scale di rumore allungate), in cima esce pieno, in fondo si sfilaccia
    "float s=n(vec2(vUv.x*5.,vUv.y*9.-uT*7.))*.6+n(vec2(vUv.x*11.,vUv.y*23.-uT*13.))*.4;"+
    "float bordo=1.-smoothstep(.45,1.,x),anima=1.-smoothstep(0.,.5,x);"+
    "float a=bordo*(.46+.40*s+.18*anima)*uA*(1.-.35*smoothstep(.6,1.,vUv.y))*smoothstep(0.,.06,vUv.y+.06);"+
    "c=vec4(mix(vec3(.42,.56,.62),vec3(.93,.97,1.),clamp(s*.75+anima*.35,0.,1.)),a);"+
   "}else{float r=length(vUv);if(r>1.)discard;"+
    "if(vTipo<1.5){"+
     // cerchi: tre onde che partono dal punto in cui cade il getto e si allargano fino al bordo della conca
     "float d=length(vUv-uImp),o=0.;for(int k=0;k<3;k++){float f=fract(uT*.9+float(k)/3.);float rr=f*1.3;o+=(1.-f)*smoothstep(.06,0.,abs(d-rr));}"+
     "c=vec4(vec3(.92,.96,1.),o*.45*uCerchi*smoothstep(1.,.85,r));"+
    "}else{"+
     // la chiazza: un bordo frastagliato che si ritira verso il centro mentre asciuga
     "float b=n(vUv*3.5+7.)*.55+n(vUv*9.)*.45;float lim=uBagnato*(.55+.45*b);"+
     "c=vec4(vec3(.16,.13,.11),.38*smoothstep(lim,lim-.25,r)*step(.01,uBagnato));"+
   "}}if(c.a<.003)discard;gl_FragColor=c;\n#include <tonemapping_fragment>\n#include <encodings_fragment>\n#include <fog_fragment>\n}"});
 Object.assign(m.uniforms,uA);
 const acqua=new THREE.Mesh(g,m);acqua.frustumCulled=false;acqua.renderOrder=2;acqua.visible=false;ancora.add(acqua);
 const quad=(k,cx,cy,cz,rag)=>{pos.set([cx-rag,cy,cz+rag,cx+rag,cy,cz+rag,cx+rag,cy,cz-rag,cx-rag,cy,cz-rag],(NV+k*4)*3)};

 // ---- lo stato
 const SC_GETTO=d.getto||1.5789;                     // la scala x di og_getto quando il getto è pieno (K·1,5)
 let bagnato=0,secchioPrima=null,dopoVersa=0,giaVersava=false;
 const loc=(o,v)=>ancora.worldToLocal(o.getWorldPosition(v));
 // una goccia nasce nello spazio dell'ancora (come le misure del pozzo) e vive nel mondo, con le altre particelle
 function nasci(x,y,z,vx,vy,vz,durata,misura,terra){if(!FX)return;
  w1.set(x,y,z);ancora.localToWorld(w1);w2.set(x+vx*.01,y+vy*.01,z+vz*.01);ancora.localToWorld(w2);w2.sub(w1).multiplyScalar(100);
  vQ.set(x,terra,z);ancora.localToWorld(vQ);FX.goccia(w1.x,w1.y,w1.z,w2.x,w2.y,w2.z,durata,misura*ancora.scale.x,vQ.y)}
 const R=Math.random;

 function tick(dt,camera){
  ancora.getWorldPosition(vQ);const lontano=camera.position.distanceTo(vQ)>30||!ancora.visible;
  if(lontano||!(dt>0)){acqua.visible=false;return}
  unif.uT.value+=dt;
  ancora.updateMatrixWorld(true);
  // quanto versa adesso (0..1) e dove: becco, punto d'arrivo sulla conca, verso del secchio
  const gt=Math.max(0,Math.min(1,getto.scale.x/SC_GETTO));
  loc(getto,vA);loc(cAcqua,vE);loc(secchio,vS);
  cAcqua.getWorldScale(vV);const ragConca=vV.x/ancora.scale.x;            // raggio dell'acqua nella conca, nello spazio dell'ancora
  vT.set(vA.x-vS.x,0,vA.z-vS.z);if(vT.lengthSq()<1e-6)vT.set(0,0,1);vT.normalize();   // da dove esce: dal centro del secchio verso il becco
  vB.copy(vE).addScaledVector(vT,ragConca*.18);vB.y=vE.y;                  // cade un poco più in là del becco, dentro la conca
  // 1. il nastro: curva di Bézier quadratica becco → (un po' avanti) → conca, larghezza che cala scendendo
  const versa=gt>.02;
  if(versa){
   vC.copy(vA).addScaledVector(vT,.06);vC.y=vA.y-.02;
   camera.getWorldPosition(vQ);ancora.worldToLocal(vQ);
   for(let i=0;i<=N;i++){const u=i/N,w=1-u;
    const x=w*w*vA.x+2*w*u*vC.x+u*u*vB.x,y=w*w*vA.y+2*w*u*vC.y+u*u*vB.y,z=w*w*vA.z+2*w*u*vC.z+u*u*vB.z;
    const tx=2*w*(vC.x-vA.x)+2*u*(vB.x-vC.x),ty=2*w*(vC.y-vA.y)+2*u*(vB.y-vC.y),tz=2*w*(vC.z-vA.z)+2*u*(vB.z-vC.z);
    // il lato: perpendicolare alla curva e alla direzione della camera
    let sx=ty*(vQ.z-z)-tz*(vQ.y-y),sy=tz*(vQ.x-x)-tx*(vQ.z-z),sz=tx*(vQ.y-y)-ty*(vQ.x-x);const l=Math.hypot(sx,sy,sz)||1;
    const lar=(.026-.010*u)*(.35+.65*gt)/l;
    pos.set([x-sx*lar,y-sy*lar,z-sz*lar,x+sx*lar,y+sy*lar,z+sz*lar],i*6)}
   uA.uA.value=Math.min(1,gt*1.4)}
  else{pos.fill(0,0,NV*3);uA.uA.value=0}                                   // senza getto il nastro non ha area: niente da disegnare
  // 2. le gocce che nascono: spruzzi dove cade il getto (fino a ~35 al secondo), gocce dal secchio bagnato
  if(gt>.15&&R()<dt*35*gt){const a=R()*6.283,v=.25+R()*.35;
   nasci(vB.x+Math.cos(a)*.015,vB.y+.005,vB.z+Math.sin(a)*.015,Math.cos(a)*v,.7+R()*.9,Math.sin(a)*v,.35+R()*.25,.007+R()*.006,vE.y)}
  const p=sAcqua.scale.y;                                                  // l'acqua nel secchio (scene_pozzo: pieno)
  if(secchioPrima){const vy=(vS.y-secchioPrima.y)/dt;
   // gocciola: quando è appena uscito pieno dal pozzo e sale o sta sospeso sopra la cimasa, e per qualche secondo dopo il versamento
   const fuori=vS.y>d.cimasa-.25;if(gt>.05)giaVersava=true;else if(giaVersava){giaVersava=false;dopoVersa=4}
   dopoVersa=Math.max(0,dopoVersa-dt);
   const ritmo=(p>.5&&fuori?(vy>.05?7:3):0)+(dopoVersa>0?3*dopoVersa/4:0);
   if(ritmo>0&&R()<dt*ritmo){const a=R()*6.283,r=d.fondo*(.6+.4*R());
    nasci(vS.x+Math.cos(a)*r,vS.y+.01,vS.z+Math.sin(a)*r,0,-.1,0,1.2,.006+R()*.003,0)}}
  secchioPrima=(secchioPrima||new V3()).copy(vS);
  // 3. cerchi e chiazza: la chiazza si bagna mentre versa (fino a 1) e si asciuga in ~20 s
  if(gt>.1)bagnato=Math.min(1,bagnato+dt*gt*.6);else bagnato=Math.max(0,bagnato-dt/20);
  uA.uCerchi.value+=((gt>.1?1:0)-uA.uCerchi.value)*Math.min(1,dt*3);
  uA.uImp.value.set((vB.x-vE.x)/Math.max(ragConca,1e-3),-(vB.z-vE.z)/Math.max(ragConca,1e-3));
  quad(0,vE.x,vE.y+.003,vE.z,ragConca);
  // la chiazza: intorno alla conca, un po' verso il pozzo (dove cadono gli spruzzi e le gocce)
  if(conca){loc(conca,vC);quad(1,vC.x,vC.y+.004,vC.z,ragConca*2.4+.08)}
  uA.uBagnato.value=bagnato;g.attributes.position.needsUpdate=true;
  // si disegna solo se c'è qualcosa da vedere: il getto, i cerchi o la pietra ancora bagnata
  acqua.visible=versa||uA.uCerchi.value>.005||bagnato>.005}
 return {tick,oggetti:[acqua]};
}
window.NNEffetti={acquaPozzo,vita,particelle};
})();
