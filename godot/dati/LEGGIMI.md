# Ricettario

## Come è fatto
- `ricettario.gd` (autoload `Ricettario`): stato e regole. `rete_ricettario.gd` HTTP; `stato_personale.gd` preferite, quaderno,
  migrazione; `ricerca.gd` ricerca, filtri, ingredienti di un passo; `risposte.gd` la nonna senza IA; `formati.gd`;
  `cucina_salvata.gd` (chiave `nn-cucina-<slug>`, 2 giorni); `timer_cucina.gd` (conta con l'orologio).
- Memoria: `ninetta-cache`, `ninetta-locale`, `ninetta` e `nn-cucina-*` hanno lo stesso formato del gioco three.js.
- Viste: `ui/viste/{archivio,ricetta,cucina,fine,quaderno,proponi}`; chat autonoma `ui/chat/chat.tscn` (`apri_campo()`).
- Liste: `ElencoRicette` tiene solo le carte delle righe in vista; la carta è `Pezzi.scheda_ricetta`.
- In cucina Indietro e Avanti stanno accanto al contenitore che scorre (non dentro), così restano in vista.

## Usarlo da fuori
`Ricettario.assicura()` · segnali `caricato`, `mio_cambiato` · `ricette`, `di_stagione()`, `festa`, `ricetta(slug)` ·
riprendi la cucina: `CucinaSalvata.in_sospeso(Ricettario.ricette)` e poi `apri("cucina", slug)` · l'avviso di rete: `ViaRicette.box_rete()`.

## Come si prova
- `strumenti/unita.sh test_ricettario` (dati veri in `prove/dati/`, rete finta).
- `NN_UTENTE=… NN_PASSWORD=… dati/prova_rete.sh` (anteprima vera: rimette a posto la preferita che tocca).
- `dati/banco.sh 390x844 '<passi>'`: le viste da sole, con le foto. Nel gioco intero: `strumenti/prova.sh` con
  `--cookie="$(dati/cookie_prova.sh)" --server=http://127.0.0.1:8000/apps/nonna-ninetta/godot/` (senza foto: `FotoRete` non manda il cookie).

## Che cosa manca
- Mai provato nel browser (cookie, `localStorage`, vibrazione, condivisione, schermo acceso).
- Il timer non suona mentre la scheda è nascosta: se ne accorge al ritorno.
- L'indice della scheda non resta in cima mentre si scorre.
