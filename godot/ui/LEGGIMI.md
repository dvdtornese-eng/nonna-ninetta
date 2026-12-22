# Interfaccia

Tutto parte da `interfaccia.tscn` (la carica `nucleo/principale.gd`). Il tema è `tema.tres`, scritto da `genera_tema.gd`
(`godot --headless --path . -s res://ui/genera_tema.gd`): colori e misure si cambiano lì, mai nelle viste.

| File | Che cosa |
|---|---|
| `interfaccia.gd` | mette insieme le parti; `apri(vista, slug)`, indirizzo, Indietro, Esc, F, scena libera |
| `barra.gd`, `menu_luoghi.gd`, `luoghi.gd` | barra in alto e «Dove va la nonna» |
| `fumetto.gd` | fumetto a pagine (36 lettere al secondo, sparisce dopo 7 s di silenzio) |
| `pannello.gd`, `maniglia.gd`, `bordo.gd`, `testata.gd`, `scorri.gd` | foglio a tre altezze / colonna; lista con inerzia |
| `avvisi.gd`, `misure.gd` | scritte brevi; soglie (colonna da 600, girato sotto 500 di altezza) e tacca |
| `pezzi/` | i mattoni per chi scrive viste (`pezzi.gd`) |
| `viste/casa, mappa, impostazioni` | le viste di questo reparto |
| `icone/` | SVG propri, tratto bianco (il tema li colora) |

## Per chi scrive viste
`Pezzi.testo/titolo/sezione/bottone/largo/bottone_icona/chip/riga/griglia/riquadro/colonna/campo/interruttore/cursore/conferma/scheda_ricetta/etichetta/figura/durata`.
Il titolo della vista (`titolo`) lo mostra il pannello, con il tasto Indietro: non ripeterlo dentro.

## Numeri
Foglio: chiuso = solo le schede, metà = 52% (almeno 300), pieno = tutto. Colonna 320 … 65% dello schermo (max 960), ricordata in
`nn-larghezza`; stato in `nn-pannello`. A foglio pieno il disegno 3D si ferma (`disable_3d`).
La chat, se esiste `ui/chat/chat.tscn`, sta in fondo al pannello (telefono: solo a foglio pieno; girato: dietro il tasto);
se ha `apri_campo()` il tasto «Chiedi alla nonna» la chiama.

## Prove
`strumenti/unita.sh test_interfaccia`: cinque misure (nulla fuori schermo o tagliato, bersagli da 44, giro col Tab), dito
(lista e foglio), Esc, larghezza ricordata, menu e conferma. `?tacca=sopra,sotto,sinistra,destra` finge la tacca.

## Manca
Provato solo in nativo (Linux, senza scheda grafica): nel browser, su telefono vero e col lettore di schermo no.
«Una tua canzone» del gioco di prima non c'è.
