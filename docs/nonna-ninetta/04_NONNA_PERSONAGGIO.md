# 04 · La nonna (personaggio e macchina a stati)

## Stati (`nonna.js`)

| Stato | Quando | Che cosa fa |
|---|---|---|
| AttivitaQuotidiana | di base | Va da un luogo all'altro e fa il gesto del posto. |
| SalutoContestuale | all'apertura e al cambio di fase | Saluta secondo ora, stagione, tempo e festa, senza fermare nulla. |
| Cucina | durante una ricetta | Va nel luogo del passo, fa il gesto, legge la nota del passo. |
| Spiegazione | quando legge una scheda o una risposta | Parla a pagine nel fumetto. |
| Interazione | tocco, chat | Si volta, risponde, poi torna a quello che faceva. |
| Riposo | dopo 180 secondi senza input | Va al belvedere e si siede; il primo tocco la sveglia. |

I passaggi permessi stanno nella tabella `PASSAGGI`; un passaggio non permesso viene rifiutato e registrato
(si vede con `NinettaProva.storia()`). Ogni cambio manda l'evento `nonna:stato`.

## I gesti nei luoghi

In cinque luoghi la nonna fa un lavoro vero, con i suoi oggetti, scritto a mano fotogramma per fotogramma
(`app-sorgenti/nonna-ninetta-3d/animazioni/`):

| Luogo | Che cosa fa | Durata |
|---|---|---|
| Pozzo | Slega la corda, cala il secchio, lo riempie, lo tira su in quattro bracciate, versa nella conca, rilega la corda | 20 s |
| Orto | Si piega, torce e strappa un cespo di cicoria, lo scuote, lo lascia nel cesto, si asciuga la fronte, si pulisce le mani | 13 s |
| Focolare | Prende il mestolo, gira il sugo, si volta verso la stanza, soffia, assaggia, fa di sì, rimette il mestolo | 15 s |
| Tavola | Impasta sulla spianatoia (spinge, ripiega, gira la pasta), sparge una presa di farina, si pulisce le mani | 14 s |
| Belvedere | Fa ombra agli occhi, scorre l'orizzonte, mani sulle reni, si stira la schiena | 14 s |

## Come cammina

Cammina su strade lisce: parte con un arco, prende gli angoli in curva (più strette dentro casa) e rallenta prima di
fermarsi; il passo della camminata va con la sua velocità, così i piedi non scivolano. Quando deve voltarsi da ferma
lo fa a piccoli passi (un quarto di giro, mezzo giro…), mai ruotando sui piedi. Arriva al suo posto già girata verso
il lavoro. Se le si chiede di andare mentre ha le mani occupate (la corda, il mestolo), finisce quel pezzo e poi va.

Quando gira da sola per la masseria va solo in questi cinque luoghi e riparte a gesto finito (una o due volte il
gesto, poi via), mai a metà. Negli altri posti (dispensa, forno, cantina) restano i gesti generici di prima,
finché non avranno una scena loro. Mentre fa il gesto la camera guarda le mani e il viso, sopra il pannello.

## Quando la si tocca

- **Primo tocco: saluta.** Se non ha niente in mano lascia il lavoro, si raddrizza, si gira verso chi gioca e
  saluta con la mano; poi riprende da dove era. Se chi gioca le sta di lato o dietro si volta a piccoli passi, saluta
  e torna al lavoro allo stesso modo (fino a 6 secondi); finché saluta non parte per un altro luogo. Se tiene la corda, il secchio, il mestolo o la cicoria non molla:
  gira la testa da sopra la spalla e fa un cenno col capo. Mentre cammina alza il braccio dalla parte di chi gioca.
  Dice una delle battute `tocco`.
- **Secondo tocco, entro 40 secondi: cambia posto.** Lascia quello che sta facendo e va in un altro dei cinque
  luoghi (7 volte su 10 dalla stessa parte della porta), con una battuta `vado` per quel luogo.
- In cucina, durante una ricetta, il tocco fa solo il saluto: la ricetta decide dove sta.
- Il tocco vale anche un po' fuori dalla sagoma (30 cm intorno al corpo): sul telefono è piccola.

## Voce e carattere

- Italiano semplice, qualche parola dialettale. Affettuosa, mai invadente.
- **Le battute fisse (`dialoghi.js`) non contengono fatti sul cibo**: parlano di tempo, di luoghi, di stati
  d'animo. I fatti (storia, origini, feste) vengono solo dalle schede del ricettario, con la loro fonte.
- Se una cosa non è nel ricettario, la nonna lo dice ("Questo non lo trovo nel mio ricettario, e non voglio inventare").
