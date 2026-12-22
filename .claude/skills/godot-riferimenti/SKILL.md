---
name: godot-riferimenti
description: Guide Godot 4 (shader, 3D, animazione, interfaccia, effetti, audio, telefono, web). Leggere solo il file che serve.
---
# Guide Godot, una per volta

Prese da github.com/jame581/godotprompter (commit 27fb5b2, MIT, vedi `LICENSE`), solo GDScript (tolto il C#; le sottocartelle
`references/` dell'originale non sono copiate). Non valgono contro `godot/ARCHITETTURA.md`: qui si gira in **WebGL2 senza thread**.

| Reparto | File in `references/` |
|---|---|
| mondo e casa | `3d-essentials` `shader-basics` `godot-optimization` |
| personaggi e animali | `animation-system` `state-machine` `ai-navigation` |
| cucina e interfaccia | `godot-ui` `responsive-ui` `input-handling` `tween-animation` `camera-system` |
| effetti, audio e voci | `particles-vfx` `audio-system` |
| prove sui dispositivi | `mobile-development` `web-export` |

Cercare prima con `grep -n '^## ' references/<nome>.md` e leggere solo la sezione utile.
Documentazione ufficiale, se non basta: github.com/godotengine/godot-docs (ramo 4.8).
