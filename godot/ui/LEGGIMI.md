# Interfaccia

Tutto parte da `interfaccia.tscn` (la carica `nucleo/principale.gd`). Il tema è `tema.tres`, scritto da `genera_tema.gd`
(`godot --headless --path . -s res://ui/genera_tema.gd`): colori e misure si cambiano lì, mai nelle viste.

| File | Che cosa |
|---|---|
| `interfaccia.gd` | mette insieme le parti; `apri(vista, slug)`, indirizzo, Indietro, Esc, F, scena libera |
| `barra.gd`, `menu_luoghi.gd`, `luoghi.gd` | barra in alto e «Dove va la nonna» |
| `fumetto.gd` | fumetto a pagine (36 lettere al secondo, sparisce dopo 7 s di silenzio) |
| `pannello.gd`, `maniglia.gd`, `bordo.gd`, `testata.gd`, `scorri.gd` | foglio a tre altezze / colonna; lista con inerzia |
| `ingresso.gd`, `sfumatura.gd` | titolo d'ingresso sopra la masseria; il foglio che svanisce in fondo alla lista |
| `avvisi.gd`, `misure.gd` | scritte brevi; soglie (colonna da 600, girato sotto 500 di altezza) e tacca |
| `pezzi/` | i mattoni per chi scrive viste (`pezzi.gd`) |
| `viste/casa, mappa, impostazioni` | le viste di questo reparto |
| `icone/` | SVG propri, tratto bianco (il tema li colora) |

## Per chi scrive viste
`Pezzi.testo/titolo/sezione/bottone/largo/bottone_icona/chip/riga/griglia/riquadro/colonna/campo/interruttore/cursore/conferma/scheda_ricetta/etichetta/figura/durata`.
Il titolo della vista (`titolo`) lo mostra il pannello, con il tasto Indietro: non ripeterlo dentro.

## Numeri
Foglio: chiuso = solo le schede, metà = 55% (almeno 340), pieno = tutto. Colonna 320 … 65% dello schermo (max 960), ricordata in
`nn-larghezza`; stato in `nn-pannello`. A foglio pieno il disegno 3D si ferma (`disable_3d`).
La chat, se esiste `ui/chat/chat.tscn`, sta in fondo al pannello (telefono: solo a foglio pieno; girato: dietro il tasto);
se ha `apri_campo()` il tasto «Chiedi alla nonna» la chiama.

Fumetto: frase corta su una riga, lunga al più 300 punti; si sposta solo se la testa si muove di oltre 22 punti; non copre
il viso. «Risposta dell'IA» compare se la chat ha appena scritto quel testo con la sua etichetta. Le pagine arrivano contate da 1.

Ingresso: solo entrando dalla Casa, mai col movimento ridotto né nelle prove (`?intro=1` lo forza); sparisce 3 s dopo
`mondo_pronto`, al più tardi dopo 9 s, o al primo tocco.

Icone dei luoghi: `icone/luogo-<nome>.svg` (tratto bianco, 24×24, spessore 2). Righe che scorrono di lato: `Scorri` con `orizzontale`.

## Prove
`strumenti/unita.sh test_interfaccia`: cinque misure (nulla fuori schermo o tagliato, bersagli da 44, giro col Tab), dito
(lista e foglio), Esc, larghezza ricordata, menu e conferma. `?tacca=sopra,sotto,sinistra,destra` finge la tacca.

## Manca
Nel browser provato in Chromium con grafica software (tocchi finti), non su telefono vero né col lettore di schermo.
«Una tua canzone» del gioco di prima non c'è: serve un selettore di file nel ponte web e il canale in `Suoni`.
