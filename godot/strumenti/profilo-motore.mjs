#!/usr/bin/env node
/* Il «profilo di compilazione» del motore ridotto, ricavato da ciò che il progetto usa: stampa il JSON per
   scons build_profile=… (vedi .github/workflows/godot-motore.yml). Prudente: toglie solo classi e moduli di un
   elenco di candidati, e solo se nessuno script, scena o risorsa li nomina.
   Uso: node strumenti/profilo-motore.mjs > profilo.gdbuild */
import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const PROGETTO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const SALTA = new Set(['.godot', 'addons', 'strumenti', 'esporta', 'prove', 'web']);
let testo = fs.readFileSync(path.join(PROGETTO, 'project.godot'), 'utf8');
(function leggi(dir) {
  for (const v of fs.readdirSync(dir, {withFileTypes: true})) {
    if (v.isDirectory()) { if (!(dir === PROGETTO && SALTA.has(v.name))) leggi(path.join(dir, v.name)); }
    else if (/\.(gd|tscn|tres|gdshader)$/.test(v.name)) testo += '\n' + fs.readFileSync(path.join(dir, v.name), 'utf8');
  }
})(PROGETTO);
const usa = re => re.test(testo);
const usaClasse = c => usa(new RegExp('\\b' + c + '\\b'));

const CLASSI = [
  'VehicleBody3D', 'VehicleWheel3D', 'SoftBody3D', 'GraphEdit', 'GraphNode', 'GraphFrame', 'FileDialog', 'ColorPicker', 'ColorPickerButton',
  'CodeEdit', 'VideoStreamPlayer', 'TileMap', 'TileMapLayer', 'ParallaxBackground', 'Parallax2D', 'Skeleton2D', 'Polygon2D',
  'Decal', 'VoxelGI', 'LightmapGI', 'FogVolume', 'OccluderInstance3D', 'MultiplayerSynchronizer', 'MultiplayerSpawner',
];
const opzioni = {disable_xr: true};
const nodi = (chiave, re) => { if (!usa(re)) opzioni[chiave] = true; };
nodi('disable_physics_2d', /\b(RigidBody2D|StaticBody2D|CharacterBody2D|Area2D|CollisionShape2D|RayCast2D|PhysicsServer2D)\b/);
nodi('disable_physics_3d', /\b(RigidBody3D|StaticBody3D|CharacterBody3D|Area3D|CollisionShape3D|RayCast3D|PhysicsServer3D|PhysicsRayQueryParameters3D|SpringBoneSimulator3D|direct_space_state)\b/);
nodi('disable_navigation_2d', /\bNavigation\w*2D\b/);
nodi('disable_navigation_3d', /\bNavigation\w*(3D|Mesh)\b/);

const moduli = ['openxr', 'mobile_vr', 'camera', 'csg', 'gridmap', 'godot_physics_2d', 'godot_physics_3d', 'jolt_physics', 'enet', 'websocket',
  'webrtc', 'upnp', 'theora', 'raycast', 'lightmapper_rd', 'xatlas_unwrap', 'vhacd', 'bmp', 'tga', 'tinyexr', 'fbx', 'gltf', 'msdfgen',
  'jsonrpc', 'objectdb_profiler', 'betsy', 'etcpak', 'cvtt', 'glslang', 'text_server_adv'];
const SE_NOMINATI = {multiplayer: /\bMultiplayer\w+\b|@rpc/, visual_shader: /\bVisualShader/, noise: /\b(FastNoiseLite|NoiseTexture)/,
  regex: /\bRegEx/, zip: /\bZIP(Reader|Packer)/, mbedtls: /\b(Crypto|CryptoKey|HMACContext|TLSOptions|AESContext)\b/,
  interactive_music: /\bAudioStream(Interactive|Playlist|Synchronized)\b/};
for (const m of moduli) opzioni[`module_${m}_enabled`] = false;
for (const [m, re] of Object.entries(SE_NOMINATI)) if (!usa(re)) opzioni[`module_${m}_enabled`] = false;
opzioni.module_text_server_fb_enabled = true; // il testo italiano non ha bisogno del motore di testo complesso

process.stdout.write(JSON.stringify({type: 'build_profile', disabled_classes: CLASSI.filter(c => !usaClasse(c)).sort(), disabled_build_options: opzioni}, null, 1) + '\n');
