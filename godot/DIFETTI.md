# Difetti e mancanze per area (revisione del 22/12, prima dei reparti)

Visti con le foto in un browser senza scheda grafica: non provati su telefono. Ogni area corregge i suoi, in ordine; a chi trova
già a posto basta dirlo nella consegna. Il divario dal gioco di prima è piccolo sulle funzioni: pesa soprattutto la **qualità a vista**.

## cucina e interfaccia
1. Cucinare a mano è la scena principale e non regge: l'avambraccio passa dentro il tavolo, corpo tagliato, oggetti finti (12 foglie uguali, dischi bianchi, impasti clonati).
2. Telefono: nei passi la nonna sta nascosta dietro il suo fumetto e l'arco del pozzo; all'ingresso è piccola, tagliata, e fuori campo dopo circa 3 s.
3. Finale piatto: nessun piatto in 3D né festa («cheer» ricade su Idle, `fine.gd` non lo chiede).
4. L'anello del gesto sembra un bottone spento; il suggerimento dello spargere confonde.
5. La scheda della risposta in chat resta sopra le altre viste, ripete il fumetto, taglia la prima riga.
6. 10 ricette su 14 di prova mostrano il disegno generico; «Fammi vedere» ripete solo la clip (prima: mani più veloci e sbuffo di farina).
7. Il tasto audio non dice il brano; il vento si vede solo da 1100 punti (prima 600); il testo della ricetta non si copia; l'invito alla voce finisce sotto il menu «Dove va la nonna».

## personaggi e animali
1. Deciso da Davide (23/12): «deve rispettare il modello che ti ho dato». Resta il suo modello, senza ritocchi di età.
   Da guardare: vestito rumoroso e scritta del grembiule sfocata.
2. Va piano fra le stazioni: ferma dopo 3,5 s, ancora fuori dopo 9 s mentre il passo dice «al focolare».
3. Un solo gesto «Parla», nessuno camminando o alla stazione (prima 6); impastare, stendere, formare e spargere hanno la stessa clip, come soffriggere, mescolare, assaggiare e versare.
4. Dispensa e uliveto senza gesti propri; il riposo dopo 180 s non parte mai (D-12).
5. Asino deforme (collo ad anello, zampe fuse, criniera staccata); gatto in casa piatto come un tappeto che taglia la panca; cane bicolore da giocattolo senza ombra di contatto.

## mondo e casa
1. Belvedere spoglio; uliveto ridotto a quasi un albero sul mare; l'erba buca il cesto.
2. Notte grigio-blu piatta, poche luci calde, terra che pare neve. Inverno: alberi a fil di ferro, chiome a cartoncino, pietre in cima ai muretti sospese.
3. Sportello del forno nero come una lapide; la «dispensa» inquadra il forno; lastra turchese vicino al tavolo; cantina vuota.
4. Pizza napoletana senza piatto sul tavolo (`piatto_pizza-margherita` in `app-sorgenti/nonna-ninetta-3d/interni.py`).
5. Mancano le foglie d'autunno (prima: foglie secche sotto gli ulivi in ogni stagione).
6. Tetti, misura del 23/12 sera: immagini in scena 52 MB piena e 31 MB leggera (dentro). Leggera, vista d'arrivo: 122 chiamate (max 110), di cui 63 dell'interfaccia: tocca a cucina e interfaccia.

## effetti, audio e voci
1. Pioggia quasi invisibile, anelli bianchi duri degli schizzi, la nonna fa come se fosse asciutto.
2. La fune del pozzo pare un bastone bianco a zig-zag (`nonna/oggetti.gd`: chiedere a personaggi e animali).
3. Mancano gli anelli nel catino mentre si versa e la macchia bagnata che asciuga; il forno fuma sempre (prima solo a sportello aperto o mentre si apre).
4. Voci registrate per 89 ricette su 150. Al primo tocco il gioco è quasi muto (suoni d'ambiente).

## prove sui dispositivi
1. Mai provato su telefono o tablet veri.
2. Lettori di schermo coperti a metà; senza WebGL2 si cade su `leggi.html`, senza cucina, chat e timer.
3. Nessuna prova automatica per cielo, terra ed effetti.
4. Avvio: punti BR-04, 05, 06, 13 e IPAD-19 corretti il 23/12 (PR 33); scarichi in parallelo (PR 34). Da vedere su iPhone vero: tastiera e zoom dei campi.
