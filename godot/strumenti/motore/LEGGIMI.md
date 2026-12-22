# Le nostre modifiche al motore

`shader-in-sottofondo.patch` si applica ai sorgenti di Godot 4.8 (la applica `.github/workflows/godot-motore.yml`; se cambia,
quel flusso va rilanciato su `main`, poi `pubblica.yml`: finché il motore nuovo non c'è si pubblica con quello ufficiale).

Perché: WebGL non conserva gli shader compilati, e Godot li compila tutti sul filo principale. Su un Mac di prova la pagina
restava bloccata fino a 20 secondi di fila e ne servivano 50 per aprirsi. La modifica:

1. non compila più in anticipo le quattro varianti «con tutto acceso» di ogni materiale, che nessuno usava (da 162 a 51 programmi);
2. fa compilare gli altri al browser in sottofondo (`KHR_parallel_shader_compile`), pochi per fotogramma; un pezzo non pronto usa
   una variante vicina o aspetta qualche fotogramma. Le ombre si compilano subito. Anche lo shader dello scheletro (personaggi)
   va in sottofondo: finché non c'è la posa non si calcola e si riprova al fotogramma dopo (era il blocco più lungo sul Mac, 4-5 s);
3. scrive in `window.ninettaDaPreparare` quanti ne mancano: `Pacchi.prepara()` tiene il velo finché non è zero.

Provarla in locale: sorgenti 4.8-stable, `patch -p1 < shader-in-sottofondo.patch`, Emscripten 6.0.12, `scons platform=web
target=template_release threads=no production=yes optimize=size lto=none build_profile=…` (6 minuti con 4 processori), poi
`MODELLO_WEB=….zip strumenti/pubblica.sh` e `strumenti/prova-tempi.mjs`.

## Lo scarico dei pacchi (corretto dopo l'esportazione)

`strumenti/scarico-continuo.mjs`, lanciato da `pubblica.sh`, cambia due punti di `index.js`. Il motore leggeva la rete
un pezzo per fotogramma, e il browser gli dà pezzi di pochi KB: con i fotogrammi lenti i pacchi arrivavano piano, con
la finestra coperta si fermavano (il «si blocca a metà» del 22/12). Ora la lettura continua da sé. Non serve ricompilare
il motore; se `index.js` cambia e il testo da correggere non c'è più, la pubblicazione si ferma.
