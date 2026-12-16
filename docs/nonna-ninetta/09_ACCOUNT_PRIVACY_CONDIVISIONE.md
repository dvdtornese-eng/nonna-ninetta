# 09 · Account, privacy e condivisione

## Che cosa si salva

| Dato | Con account | Senza account / link pubblico |
|---|---|---|
| Preferite, salvate | `nn_stato_utente` sul server | `localStorage` `ninetta-locale` |
| Ricette cucinate | `nn_preparazioni` (data, porzioni) | `ninetta-locale` |
| Luoghi, feste, storie incontrati | `nn_scoperte` | `ninetta-locale` |
| Preferenze audio e grafica | nel browser | nel browser |

Al primo accesso con un account, i dati del browser (anche i vecchi "grembiuli" di `ninetta`) si importano
sul server con `importa_locale`.

## Privacy

- All'IA vanno la domanda, le ultime battute della chat e le schede del ricettario: niente nome, niente storico delle ricette.
- Le domande alla nonna non si salvano nel database del gioco; si registrano solo il numero di domande (per i limiti) e i token consumati, come per l'assistente.
- Nessun tracciamento, nessuna risorsa esterna.

## Condivisione

Il pulsante "Condividi" usa la condivisione del telefono o copia il link. Il link è
`/apps/nonna-ninetta/#ricetta/<slug>` (o `/p/<token>/#ricetta/<slug>` dal link pubblico): stabile e senza
dati di chi lo manda.
