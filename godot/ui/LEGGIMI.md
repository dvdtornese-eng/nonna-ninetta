# Interfaccia

Tutto parte da `interfaccia.tscn` (la carica `nucleo/principale.gd`). Il tema è `tema.tres`, scritto da `genera_tema.gd`
(`godot --headless --path . -s res://ui/genera_tema.gd`): colori e misure si cambiano lì, mai nelle viste.

| File | Che cosa |
|---|---|
| `interfaccia.gd` | mette insieme le parti; `apri(vista, slug)`, indirizzo, Indietro, Esc, F, scena libera |
| `barra.gd`, `menu_luoghi.gd`, `luoghi.gd` | barra in alto (vento da 600; il tasto audio scrive il brano se ci sta, sennò scritta breve al cambio) e «Dove va la nonna» (l’invito alla voce aspetta che il menu si chiuda) |
| `fumetto.gd` | fumetto a pagine (36 lettere al secondo, sparisce dopo 7 s di silenzio, quando la nonna cambia luogo o se la pagina resta ferma troppo). Sulla scena bassa, se coprirebbe viso o busto, si fa stretto: 2-3 righe e «avanti» |
| `pannello.gd`, `maniglia.gd`, `bordo.gd`, `testata.gd`, `scorri.gd` | foglio a tre altezze / colonna; lista con inerzia |
| `comandi.gd` | «Come si gioca»: dito, oppure mouse e tastiera, e i tasti in alto. «?» in barra (sul telefono sotto, a sinistra), tasti «?» e F1 |
| `ingresso.gd`, `sfumatura.gd` | titolo d'ingresso sopra la masseria; il foglio che svanisce in fondo alla lista |
| `invito_voce.gd` | «Vuoi sentire la voce?» al primo tocco, una volta (`nn-invito`); `?invito=1` lo forza nelle prove |
| `pezzi/disegno_piatto.gd`, `disegno_cose.gd`, `disegno_forno.gd`, `disegno_tratti.gd` | il piatto disegnato: forma da categoria e nome, ingredienti veri dentro e accanto; una maglia sola, con la scritta «DISEGNO». Un ingrediente nuovo: una riga in `DisegnoCose.PAROLE` e il suo ramo in `disegna` |
| `atlante.gd`, `stile_atlante.gd` | l'immagine comune di icone e forme piatte, e il riquadro del tema che ci pesca |
| `moto.gd`, `schede.gd` | i piccoli movimenti (tasto, pagina, carte) e l'indicatore che scorre fra le schede |
| `avvisi.gd`, `misure.gd` | scritte brevi (mai su barra e schede: di lato in cima alla scena, sul telefono in fondo); soglie (colonna da 600, ma foglio sul tablet in piedi; girato sotto 500 di altezza) e tacca |
| `pezzi/` | i mattoni per chi scrive viste (`pezzi.gd`) |
| `viste/casa, mappa, impostazioni` | le viste di questo reparto |
| `icone/` | SVG propri, tratto bianco (il tema li colora) |

## Comandi: regole
Ciò che sta sopra la scena e si tocca ha `MOUSE_FILTER_STOP` **e** `mouse_force_pass_scroll_events = false`, sennò
rotella e dito arrivano alla camera (che ascolta `_unhandled_input`). Menu, guida e domande stanno nel gruppo
`sopra_tutto`, hanno `chiudi()` e si chiudono anche col tasto Indietro. Schermo intero: il tasto c'è solo dove il browser
lo permette (su iPhone no). Il fumetto gira intorno a `ingombri` (il «?», la scritta breve).

## Movimenti

Tutti fra 0,12 e 0,24 s, fatti con un Tween: a riposo non resta niente acceso e `Preferenze.calmo()` li ferma tutti.

- si muove solo il disegno (`offset_transform_*`), mai `position` o `scale`: i contenitori non li rimettono a posto, il
  dito tocca dove toccava e le prove misurano come prima;
- un tasto fatto con `Pezzi.bottone` si schiaccia (0,97) e col mouse si alza di 2 punti da sé; il `SopraCarta` muove la carta;
- la pagina nuova entra di lato (`interfaccia.verso_di`): fra le schede nel loro ordine, a fondo da destra, Indietro da sinistra;
  in cucina lo stesso fra un passo e l'altro (i tasti in fondo restano fermi);
- le carte entrano in cascata (`Moto.cascata`) quando la vista si apre, non scorrendo né filtrando.

## Cucina e piatto in tavola
Sul telefono, a foglio aperto, il foglio è tutto del passo (e poi del piatto): niente schede, si esce con la freccia in
testata. Le schede tornano a foglio chiuso e fuori di lì. In fondo stanno fermi: in cucina [freccia] [Lo faccio io]
[Avanti], sempre in quest'ordine; in tavola [Il quaderno] [Un'altra ricetta]. Dal piatto la freccia torna alla scheda.

## «Lo faccio io»
Mentre `CucinaMani` ha un gesto, barra e foglio escono di scena (`interfaccia.guarda_mani`, lo capisce dai figli
che nascono e se ne vanno nel gruppo `cucina_mani`); restano il lavoro, «Fai tu, nonna» ed Esc. Intanto `libero()`
è tutto lo schermo e `barra.fondo()` solo il margine, così il gesto si compone più largo.

## Misure che si rincorrono
Il posto della barretta del pannello è sempre tenuto (`SCROLL_MODE_RESERVE`, in `scorri.gd`): con `AUTO` la barretta
comparendo stringe le carte, che strette sono più basse, quindi sparisce e si riallarga, senza fine: «Message queue out
of memory» e il gioco muore. Vale per ogni contenuto la cui altezza segue la larghezza: non rimettere `AUTO`.
`strumenti/unita.sh test_blocco` conta i riordini alle altezze in cui succedeva.

## Larghezze, tacca, tastiera
Nessun contenuto allarga il pannello: la lista non scorre di lato e chi è più largo si taglia, quindi nelle viste si va a
capo (`Pezzi.riga()`), senza larghezze fisse che non crescono col testo. `prove/unita/test_impaginazione.gd` apre tutte le
viste a cinque misure, con testo normale e «molto grande», e fallisce se qualcosa esce o è tagliato; poi una prova per difetto.
Tastiera a schermo: `Misure.tastiera()` (nel browser da `visualViewport`); mentre si scrive il pannello sale e, se lo
spazio è poco, toglie schede e titolo. Il fuoco da tastiera lo insegue `scorri.gd` (non `follow_focus` del motore).

## Per chi scrive viste
`Pezzi.testo/titolo/sezione/bottone/largo/bottone_icona/chip/riga/griglia/riquadro/colonna/campo/interruttore/cursore/conferma/scheda_ricetta/etichetta/figura/durata`.
Il titolo della vista (`titolo`) lo mostra il pannello, con il tasto Indietro: non ripeterlo dentro.

## Numeri
La colonna parte larga il 42% dello schermo (400…680) finché non la si trascina. Foglio: chiuso = solo le schede, metà = 55% (42% sul tablet in piedi; almeno 340), pieno = tutto. Colonna 320 … 65% dello schermo (max 960), ricordata in
`nn-larghezza`; stato in `nn-pannello`. A foglio pieno il foglio arriva fin sopra la tacca e il disegno 3D si ferma (`disable_3d`).
La chat, se esiste `ui/chat/chat.tscn`, sta in fondo al pannello (telefono: solo a foglio pieno; girato: dietro il tasto);
se ha `apri_campo()` il tasto «Chiedi alla nonna» la chiama.

Fumetto: frase corta su una riga, lunga al più 300 punti; si sposta solo se la testa si muove di oltre 22 punti; non copre
il viso (se il posto non c'è sceglie quello che ne copre meno; il carattere scende fino a 15). «Risposta dell'IA» compare se la chat ha appena scritto quel testo con la sua etichetta. Le pagine arrivano contate da 1.

Ingresso: solo entrando dalla Casa, mai col movimento ridotto né nelle prove (`?intro=1` lo forza); sparisce 3 s dopo
`mondo_pronto`, al più tardi dopo 9 s, o al primo tocco.

Icone dei luoghi: `icone/luogo-<nome>.svg` (tratto bianco, 24×24, spessore 2). Righe che scorrono di lato: `Scorri` con `orizzontale`.

## Grandezza del testo, IA, versione da leggere
`grandezza.gd`: normale 1, grande 1,18, molto grande 1,35 (`ninetta-pref`, voce `testo`): un tema con le sole misure dei
caratteri, messo su pannello e fumetto (le schede si fermano a 1,15). Barra, menu e conferme restano normali.
`fumetto.segna_ia(si)` mette «Risposta dell'IA»; il fumetto evita viso e mani (mano destra e il suo specchio).
`Pezzi.versione_da_leggere(slug)` apre `leggi.html` accanto al gioco.

## Chiamate di disegno
Il motore mette in una chiamata sola i rettangoli di fila che pescano dalla stessa immagine; ogni `StyleBoxFlat`,
ogni `draw_polygon` e ogni icona in un file suo ne costano una a testa. Per questo:
- icone, angoli tondi, orli, ombre e tinta unita stanno in un'immagine sola (`atlante.gd`, riempita a gioco acceso);
- il tema usa `StileAtlante` (stessi nomi di `StyleBoxFlat`); un fondo trasparente è `StyleBoxEmpty`, non si disegna;
- chi disegna a mano usa `Atlante.pieno/orlo/rettangolo/cerchio/sfuma`, non `draw_rect` o `draw_style_box` piatti.
L'anello del fuoco resta di `StyleBoxFlat` (uno alla volta, solo da tastiera). Spezzano la fila le scritte (una
immagine per carattere e corpo), le foto e i ritagli delle liste che scorrono.

Misure (solo interfaccia, 3D spento, senza fumetto), prima → dopo. 390×844 leggera: arrivo 71→35, orto 64→32,
cucina 66→34. 1280×800: arrivo 112→69, cucina 87→56, ricettario 89→63, impostazioni 91→61.

## Prove
`strumenti/unita.sh test_interfaccia`: cinque misure (nulla fuori schermo o tagliato, bersagli da 44, giro col Tab), dito
(lista e foglio), Esc, larghezza ricordata, menu e conferma, testo molto grande,
mani scoperte, Home e Fine sul bordo, stagione dalla data. `?tacca=sopra,sotto,sinistra,destra` finge la tacca.

## Manca
La camera si gira e si avvicina solo con dito o mouse, non da tastiera (come nel gioco di prima).
Schermo intero, tacca, tastiera a schermo (e dove Godot mette il suo campo HTML) e uscita dal titolo quando la pagina toglie
il velo non provati su Safari vero.
A 320×568 con testo molto grande l'ultimo passo in cucina lascia circa una riga di testo prima di scorrere.
Nel browser provato in Chromium con grafica software (tocchi finti), non su telefono vero né col lettore di schermo.
La ricetta si copia col tasto «Copia il testo» (`DisplayServer.clipboard_set`): negli appunti del browser non è provato.
«Una tua canzone»: provata in Chromium (selettore e scelta), non ascoltata; su Safari/iOS il selettore si apre dopo il tocco e non nel tocco: da verificare.
