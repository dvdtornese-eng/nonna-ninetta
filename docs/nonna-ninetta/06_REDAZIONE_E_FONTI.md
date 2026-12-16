# 06 · Redazione e fonti

`redazione.html` si apre dalle impostazioni del gioco. Ogni azione è controllata sul server: possono usarla solo il proprietario e gli amministratori.

## Flusso

1. **Bozza**: si scrive la ricetta (ingredienti una riga ciascuno, passi in righe, festività, territori, fonti).
2. **Revisione**: un'altra persona rilegge.
3. **Pubblicata**: visibile nel gioco. Il server rifiuta la pubblicazione se non c'è almeno una fonte.
4. **Archiviata**: sparisce dal gioco, resta nel database con la sua storia.

Ogni salvataggio e ogni cambio di stato crea una riga in `nn_revisioni`, con autore e una nota facoltativa.

## Fonti

Ogni fonte ha tipo (libro, sito, articolo, ente, altro), titolo, ente o autore, URL, data di consultazione.
Il legame ricetta-fonte dice **che cosa** quella fonte conferma (campo `supporta`). Nel gioco i link alle fonti
si aprono solo se sono http o https.

Una testimonianza orale (una nonna vera, una zia) è una fonte di tipo "altro": si scrive chi è, dove e quando,
con il suo permesso. Mai il cognome o l'indirizzo senza consenso.

## Ingredienti

Prima di creare un ingrediente il server cerca lo stesso slug e poi lo stesso nome (senza maiuscole):
così non nascono doppioni come "olio-evo" e "Olio extravergine d'oliva".

## Media

Il caricamento chiede licenza e attribuzione; senza, viene rifiutato. Le immagini stanno nella cartella dei dati (`_privato/dati/nonna-ninetta/media`) e si servono solo se la ricetta
è pubblicata o se chi guarda è della redazione.
