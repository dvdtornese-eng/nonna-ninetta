/* Converte i modelli del gioco three.js (apps/nonna-ninetta/assets/models/*.glb) per Godot.
   - toglie meshopt e la quantizzazione (Godot 4.8 non li apre) e scrive in modelli/<nome>.glb la sola geometria,
     con ossa e animazioni;
   - le immagini escono in modelli/tex/: le KTX2 restano come sono (Godot le apre da sé e le tiene compresse nella
     scheda grafica), con la curva segnata «lineare»: con «sRGB» Godot 4.8 le espanderebbe in RGBA (4096² = 85 MB);
   - in modelli/<nome>.json: materiali (immagini e valori), istanze ripetute (EXT_mesh_gpu_instancing) ed extra dei nodi,
     che importa_modello.gd legge all'importazione.
   Uso: node strumenti/converti.mjs [nome…]   (serve npm: vedi strumenti/LEGGIMI.md) */
import {createRequire} from 'node:module';
import fs from 'node:fs';import path from 'node:path';import crypto from 'node:crypto';import {fileURLToPath,pathToFileURL} from 'node:url';
const req=createRequire(path.join(process.env.GLTF_LIB||'/home/claude/gltft','x.js'));
const imp=async n=>import(pathToFileURL(req.resolve(n)));
const {NodeIO}=await imp('@gltf-transform/core');const {ALL_EXTENSIONS}=await imp('@gltf-transform/extensions');
const {dequantize}=await imp('@gltf-transform/functions');const {MeshoptDecoder}=await imp('meshoptimizer');
await MeshoptDecoder.ready;
const QUI=path.dirname(fileURLToPath(import.meta.url)),DA=path.join(QUI,'../../apps/nonna-ninetta/assets/models'),A=path.join(QUI,'../modelli');
fs.mkdirSync(path.join(A,'tex'),{recursive:true});
const io=new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({'meshopt.decoder':MeshoptDecoder});
const pulito=s=>s.replace(/[^A-Za-z0-9_-]+/g,'_');
/** KTX2: il descrittore dei dati comincia al byte scritto in 48; dentro il primo blocco, transferFunction è il byte 14 */
function ktxLineare(b){b=Buffer.from(b);const d=b.readUInt32LE(48);if(b[d+4+10]===2)b[d+4+10]=1;return b}
const FILTRI={9728:'vicino',9984:'vicino'};
const elenco=fs.readdirSync(DA).filter(f=>f.endsWith('.glb')).map(f=>f.slice(0,-4)).filter(n=>process.argv.length<3||process.argv.slice(2).includes(n));
for(const nome of elenco){
 const doc=await io.read(path.join(DA,nome+'.glb')),r=doc.getRoot(),info={materiali:{},istanze:{},extra:{}};
 const usi=new Map();
 const img=(t,uso)=>{if(!t)return null;if(!usi.has(t)){
   const ktx=t.getMimeType()==='image/ktx2',dati=ktx?ktxLineare(t.getImage()):Buffer.from(t.getImage());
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
