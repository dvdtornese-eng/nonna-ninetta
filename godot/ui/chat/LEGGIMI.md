# Quaderno, «cosa preparo?» e chat

- `ui/chat/chat.gd`: il campo «Chiedi alla nonna» e lo storico. La risposta la dice la nonna nel fumetto; lo storico
  si apre col tasto della conversazione (e intanto il fumetto aspetta), si chiude cambiando pagina o abbassando il
  foglio. Le ricette nominate diventano tasti in una riga sola. Le risposte dell'IA sono segnate, le altre dicono
  «Dal ricettario». Girato il telefono lo storico non c'è (si legge il fumetto).
- `dati/risposte.gd` capisce di che cosa si parla (ricetta nominata o aperta, piatto che non c'è, «cosa cucino?»);
  `dati/risposte_ricetta.gd` risponde su una ricetta con i soli campi della scheda. Per una domanda nuova: una riga lì e
  un caso in `prove/unita/test_quaderno_chat.gd`. Mai una frase che aggiunga fatti.
- `ui/viste/quaderno.gd`, `ui/viste/proponi.gd`.

Prove: `strumenti/unita.sh test_quaderno_chat`.

## Che cosa manca
- Note personali: non ci sono né qui né nel gioco di prima; per tenerle sull'account servirebbe un'azione in `ricettario.php`.
- «Cosa preparo?» senza rete (`dati/ricerca.gd`, `proponi`) guarda solo le parole: non capisce «veloce», «dolce», stagione
  e festa come il server. La chat sì.
- Tastiera vera del telefono non provata (solo pagina stretta a 390×460).
