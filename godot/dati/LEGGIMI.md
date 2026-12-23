# Ricettario

## Come è fatto
- `ricettario.gd` (autoload `Ricettario`): stato e regole. `rete_ricettario.gd` HTTP; `stato_personale.gd` preferite, quaderno,
  migrazione; `ricerca.gd` ricerca, filtri, ingredienti di un passo; `risposte.gd` la nonna senza IA; `formati.gd`;
  `cucina_salvata.gd` (chiave `nn-cucina-<slug>`, 2 giorni); `timer_cucina.gd` (conta con l'orologio);
  `timer_in_corso.gd` (`Ricettario.timer`: i timer avviati continuano cambiando passo o vista, suonano ovunque,
  si salvano nella voce `timer` della cucina e si ritrovano dopo una ricarica);
  `sveglia.gd` (a scheda nascosta avvisa `web/ponte.js`: `sveglia(ms, testo)` e `togliSveglia()`: titolo che lampeggia,
  notifica solo se il permesso c'è già; il suono lo fa il gioco al ritorno).
- Memoria: `ninetta-cache`, `ninetta-locale`, `ninetta` e `nn-cucina-*` hanno lo stesso formato del gioco three.js.
- Viste: `ui/viste/{archivio,ricetta,cucina,fine,quaderno,proponi}`; chat autonoma `ui/chat/chat.tscn` (`apri_campo()`).
- Liste: `ElencoRicette` tiene solo le carte delle righe in vista; la carta è `Pezzi.scheda_ricetta`.
- In cucina Indietro, «Lo faccio io» e Avanti stanno accanto al contenitore che scorre (non dentro), così restano in vista
  (`ViaRicette.in_colonna`: lo scorrimento è avvolto dalla sfumatura, i pezzi fermi vanno accanto a quella).
- IA: al 429 si dice la frase del server; al 403 (gettone scaduto) si rinnova la sessione e si riprova una volta.
  «Proponi» senza rete capisce veloce, dolce, stagione e festa (parole in `ricerca.gd`, le stesse della chat).
- Rete: la scadenza si conta a fotogrammi (al più 0,5 s l'uno), le ricette si chiedono due volte prima di dire «Senza rete»,
  e mai sopra la schermata d'attesa. Il fumetto non ripete la nota già scritta nel passo.
  Senza nessuna ricetta (né copia salvata) si riprova da soli ogni 10 s (`ritenta`): la scheda d'errore se ne va con la rete.
- «In questo passo»: se la scheda ha due volte lo stesso ingrediente vale la parte di cui parla il passo (prima parola
  della nota: «frolla», «crema»); «tuorli» e «albumi» sono le uova.

## Usarlo da fuori
`Ricettario.assicura()` · segnali `caricato`, `mio_cambiato` · `ricette`, `di_stagione()`, `festa`, `ricetta(slug)` ·
riprendi la cucina: `CucinaSalvata.in_sospeso(Ricettario.ricette)` e poi `apri("cucina", slug)` · l'avviso di rete: `ViaRicette.box_rete()`.

## Come si prova
- `strumenti/unita.sh test_ricettario` (dati veri in `prove/dati/`, rete finta).
- `NN_UTENTE=… NN_PASSWORD=… dati/prova_rete.sh` (anteprima vera: rimette a posto la preferita che tocca).
- `dati/banco.sh 390x844 '<passi>'`: le viste da sole, con le foto. Nel gioco intero: `strumenti/prova.sh` con
  `--cookie="$(dati/cookie_prova.sh)" --server=http://127.0.0.1:8000/apps/nonna-ninetta/godot/` (senza foto: `FotoRete` non manda il cookie).

## Scheda e cucina
- Foto grande: sempre con `ParteRicetta.credito(m)` (autore, opera, licenza per intero, collegamenti che si aprono). Nelle carte solo la foto.
- Uova crude: la frase sta in `verifica`; `ParteRicetta.avviso_uova(r)` e `passo_con_uova(r)` la mettono nella scheda e nel passo.
- `ViaRicette.fissa(vista, pezzo, in_cima)` tiene fermo un pezzo sopra o sotto lo scorrimento (indice, «Cuciniamola», Indietro/Avanti).
- **Per il reparto CUCINA**: «Lo faccio io» cerca il nodo nel gruppo `&"cucina_mani"` (in mancanza, un nodo di nome `CucinaMani`)
  e usa `si_puo(passo)`, `comincia(passo, finito)`, `lascia()`. Mettete `add_to_group(&"cucina_mani")` in `_enter_tree` e la
  scena `cucina/cucina.tscn` nel gioco (`CucinaMani` deve essere un nodo vivo).

## Quantità e ricerca (più del gioco di prima)
- Senza numero si legge l'unità della scheda («un pizzico»); singolari e plurali seguono le porzioni; ¼ ½ ¾, 1/3 2/3.
- Il filtro del tempo lascia fuori le ricette senza tempo di lavoro e cottura (81 su 150 nell'anteprima).
- Nella ricerca viene prima chi ha la parola nel nome; se non esce niente si riprova senza l'ultima vocale.

## Che cosa manca
- Nel browser provato solo in Chromium senza schermo: su un telefono vero no (tastiera, vibrazione, voce, schermo acceso, notifica).
- `ricettario.php` taglia l'unità a 20 caratteri: nel gioco le frasi monche non si mostrano («q.b.» o la parte intera).
  La correzione vera è in `apps/nonna-ninetta/lib/ricettario.php` (e nei dati già seminati).
- Col telefono girato restano circa 135 punti per il passo: servirebbe nascondere le schede del pannello in cucina.
- Android non permette la notifica senza service worker: lì resta il titolo che lampeggia.
