/* Converte i modelli del gioco three.js (apps/nonna-ninetta/assets/models/*.glb) per Godot.
   - toglie meshopt e la quantizzazione (Godot 4.8 non li apre) e scrive in modelli/<nome>.glb la sola geometria,
     con ossa e animazioni;
   - le immagini escono in modelli/tex/: le KTX2 restano come sono (Godot le apre da sé e le tiene compresse nella
     scheda grafica), con la curva segnata «lineare»: con «sRGB» Godot 4.8 le espanderebbe in RGBA (4096² = 85 MB);
   - in modelli/<nome>.json: materiali (immagini e valori), istanze ripetute (EXT_mesh_gpu_instancing) ed extra dei nodi,
     che importa_modello.gd legge all'importazione.
   Uso: node strumenti/converti.mjs [nome…]   (serve npm: vedi strumenti/LEGGIMI.md) */
import {createRequire} from 'node:module';
import {execFileSync} from 'node:child_process';import os from 'node:os';
import fs from 'node:fs';import path from 'node:path';import crypto from 'node:crypto';import {fileURLToPath,pathToFileURL} from 'node:url';
const req=createRequire(path.join(process.env.GLTF_LIB||'/home/claude/gltft','x.js'));
const imp=async n=>import(pathToFileURL(req.resolve(n)));
const {NodeIO}=await imp('@gltf-transform/core');const {ALL_EXTENSIONS}=await imp('@gltf-transform/extensions');
const {dequantize}=await imp('@gltf-transform/functions');const {MeshoptDecoder}=await imp('meshoptimizer');
await MeshoptDecoder.ready;
const sharp=(await imp('sharp')).default;
const BASISU=path.join(process.env.GLTF_LIB||'/home/claude/gltft','node_modules/basisu/bin/linux/x64/basisu');
const QUI=path.dirname(fileURLToPath(import.meta.url)),DA=path.join(QUI,'../../apps/nonna-ninetta/assets/models'),A=path.join(QUI,'../modelli');
fs.mkdirSync(path.join(A,'tex'),{recursive:true});
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const pulito=s=>s.replace(/[^A-Za-z0-9_-]+/g,'_');
/** KTX2: il descrittore dei dati comincia al byte scritto in 48; dentro il primo blocco, transferFunction è il byte 14 */
function ktxLineare(b){b=Buffer.from(b);const d=b.readUInt32LE(48);if(b[d+4+10]===2)b[d+4+10]=1;return b}
/** Decodifica il livello grande di una KTX2 col programma basisu, riempie i colori sotto la trasparenza (senza, le mipmap
 *  tirano dentro il colore dello sfondo e le foglie hanno il bordo sbiadito) e scrive un WebP con alfa. */
async function webpDaKtx2(dati){
 const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'ktx-'));fs.writeFileSync(path.join(tmp,'a.ktx2'),Buffer.from(dati));
 execFileSync(BASISU,['-unpack','a.ktx2'],{cwd:tmp,stdio:'ignore'});
 const f=fs.readdirSync(tmp).find(n=>/unpacked_rgba_BC7_RGBA_0_0000\.png$/.test(n));
 const {data,info}=await sharp(path.join(tmp,f)).ensureAlpha().raw().toBuffer({resolveWithObject:true});
 fs.rmSync(tmp,{recursive:true,force:true});
 riempi(data,info.width,info.height);
 return sharp(data,{raw:{width:info.width,height:info.height,channels:4}}).webp({quality:92,alphaQuality:100,exact:true,effort:6}).toBuffer();
}
/** «push-pull»: a ogni pixel trasparente il colore medio dei pixel pieni più vicini, presi da copie sempre più piccole */
function riempi(px,l,a){
 const livelli=[{p:Float32Array.from({length:l*a*4},(_,i)=>{const k=i&~3,al=px[k+3]/255;return i%4===3?al:px[i]*al}),l,a}];
 while(livelli.at(-1).l>1||livelli.at(-1).a>1){const g=livelli.at(-1),nl=Math.max(1,g.l>>1),na=Math.max(1,g.a>>1),p=new Float32Array(nl*na*4);
  for(let y=0;y<na;y++)for(let x=0;x<nl;x++)for(let dy=0;dy<2;dy++)for(let dx=0;dx<2;dx++){const o=(Math.min(g.a-1,y*2+dy)*g.l+Math.min(g.l-1,x*2+dx))*4;for(let c=0;c<4;c++)p[(y*nl+x)*4+c]+=g.p[o+c]/4}
  livelli.push({p,l:nl,a:na})}
 for(let y=0;y<a;y++)for(let x=0;x<l;x++){const o=(y*l+x)*4;if(px[o+3]>=250)continue;
  for(let n=1;n<livelli.length;n++){const g=livelli[n],q=(Math.min(g.a-1,y>>n)*g.l+Math.min(g.l-1,x>>n))*4,al=g.p[q+3];
   if(al>.02){const t=px[o+3]/255;for(let c=0;c<3;c++)px[o+c]=Math.round(px[o+c]*t+g.p[q+c]/al*(1-t));break}}}
}
const FILTRI={9728:'vicino',9984:'vicino'};
const elenco=fs.readdirSync(DA).filter(f=>f.endsWith('.glb')).map(f=>f.slice(0,-4)).filter(n=>process.argv.length<3?!/^(ape|bici)/.test(n):process.argv.slice(2).includes(n)); // Ape e bici sono rifatte a mano: senza nome non si toccano
for(const nome of elenco){
 const doc=await io.read(path.join(DA,nome+'.glb')),r=doc.getRoot(),info={materiali:{},istanze:{},extra:{}};
 const usi=new Map();
 // le KTX2 con trasparenza (il fogliame) Godot 4.8 le espande male (ASTC_HDR→RGBAHalf): diventano WebP con alfa
 const conAlfa=new Map();
 for(const m of r.listMaterials()){const t=m.getBaseColorTexture();if(t&&m.getAlphaMode()!=='OPAQUE'&&t.getMimeType()==='image/ktx2')conAlfa.set(t,await webpDaKtx2(t.getImage()))}
 const img=(t,uso)=>{if(!t)return null;if(!usi.has(t)){
   const ktx=t.getMimeType()==='image/ktx2'&&!conAlfa.has(t),dati=conAlfa.get(t)??(ktx?ktxLineare(t.getImage()):Buffer.from(t.getImage()));
   const f=`${pulito(t.getName()||'img')}-${crypto.createHash('sha1').update(dati).digest('hex').slice(0,8)}.${ktx?'ktx2':'webp'}`;
   fs.writeFileSync(path.join(A,'tex',f),dati);usi.set(t,f)}
  return usi.get(t)};
 // KHR_texture_transform (viene dalle UV quantizzate): si applica alle UV, una volta per attributo
 const fatte=new Set();
 for(const me of r.listMeshes())for(const p of me.listPrimitives()){const m=p.getMaterial(),i=m&&(m.getBaseColorTextureInfo()||m.getNormalTextureInfo()),tr=i&&i.getExtension('KHR_texture_transform'),uv=p.getAttribute('TEXCOORD_0');
  if(tr&&uv&&!fatte.has(uv)){const n=uv.clone();const[ox,oy]=tr.getOffset(),[sx,sy]=tr.getScale(),rot=tr.getRotation();if(rot)throw new Error('rotazione UV non prevista in '+nome);
   const v=[0,0],a=new Float32Array(uv.getCount()*2);for(let k=0;k<uv.getCount();k++){uv.getElement(k,v);a[k*2]=v[0]*sx+ox;a[k*2+1]=v[1]*sy+oy}
   uv.setNormalized(false).setArray(a);fatte.add(uv);n.dispose()}}
 for(const m of r.listMaterials()){const fine=m.getExtension('KHR_materials_transmission'),sp=m.getExtension('KHR_materials_specular'),bi=m.getBaseColorTextureInfo();
  info.materiali[m.getName()||'materiale']={colore:img(m.getBaseColorTexture()),normali:img(m.getNormalTexture()),orm:img(m.getMetallicRoughnessTexture()),emissione:img(m.getEmissiveTexture()),occlusione:img(m.getOcclusionTexture()),
   base:m.getBaseColorFactor(),emette:m.getEmissiveFactor(),ruvido:m.getRoughnessFactor(),metallo:m.getMetallicFactor(),alfa:m.getAlphaMode(),taglio:m.getAlphaCutoff(),due:m.getDoubleSided(),normale:m.getNormalScale(),
   ripeti:!bi||bi.getWrapS()===10497,trasmissione:fine?fine.getTransmissionFactor():0,speculare:sp?sp.getSpecularFactor():1};
  for(const t of['BaseColor','Normal','MetallicRoughness','Emissive','Occlusion'])m[`set${t}Texture`](null)}
 for(const n of r.listNodes()){const g=n.getExtension('EXT_mesh_gpu_instancing');
  if(g){const T=g.getAttribute('TRANSLATION'),R=g.getAttribute('ROTATION'),S=g.getAttribute('SCALE'),c=g.listAttributes()[0].getCount(),v=[],a=[0,0,0],q=[0,0,0,1],s=[1,1,1];
   for(let k=0;k<c;k++){T&&T.getElement(k,a);R&&R.getElement(k,q);S&&S.getElement(k,s);v.push(...[...a,...q,...s].map(x=>+x.toFixed(5)))}
   info.istanze[n.getName()]=v;n.setExtension('EXT_mesh_gpu_instancing',null)}
  if(Object.keys(n.getExtras()).length){info.extra[n.getName()]=n.getExtras();n.setExtras({})}}
 for(const t of r.listTextures())t.dispose();
 await doc.transform(dequantize());
 for(const e of r.listExtensionsUsed())e.dispose();
 for(const m of r.listMaterials())m.setExtras({});
 await io.write(path.join(A,nome+'.glb'),doc);
 fs.writeFileSync(path.join(A,nome+'.json'),JSON.stringify(info));
 console.log(nome.padEnd(28),(fs.statSync(path.join(A,nome+'.glb')).size/1e6).toFixed(2)+' MB',usi.size+' immagini',Object.keys(info.istanze).length+' gruppi ripetuti')}
// le scale a zero della nonna diventano 0,0001: Godot non sa ricavare una rotazione da una matrice nulla
execFileSync('python3',[path.join(QUI,'../nonna/sana_modello.py')],{stdio:'inherit'});
