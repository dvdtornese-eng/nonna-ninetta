# 05 · Ricettario e dati

## Tabelle (prefisso `nn_`, create da `nn_tabelle()` in `lib/ricettario.php`)

| Tabella | Contenuto |
|---|---|
| `nn_categorie` | Categorie fisse (pane, pasta, legumi, verdure, fritti, dolci, feste, conserve, secondi). |
| `nn_ricette` | Titolo, nome dialettale, classificazione (tradizionale, variante, moderna), stato, storia, passi, stagioni, festività, tempo, difficoltà, porzioni, colori del piatto, nota di verifica. |
| `nn_ingredienti` | Catalogo unico: slug, nome, nomi locali, stagionalità. |
| `nn_ricetta_ingredienti` | Quantità e unità per ricetta. |
| `nn_territori`, `nn_ricetta_territori` | Comuni e zone, con coordinate approssimate. |
| `nn_varianti`, `nn_variante_fonti` | Varianti di una ricetta con le loro fonti. |
| `nn_fonti`, `nn_ricetta_fonti` | Fonti (tipo, titolo, ente, URL, data di consultazione) e che cosa ciascuna conferma. |
| `nn_media` | Immagini con licenza e attribuzione obbligatorie. |
| `nn_revisioni` | Ogni salvataggio e cambio di stato, con autore e nota. |
| `nn_stato_utente` | Preferite e salvate per persona. |
| `nn_preparazioni` | Storico delle ricette cucinate. |
| `nn_scoperte` | Luoghi, oggetti, feste e storie incontrati (per il quaderno). |

## API (`ricettario.php`)

Lettura (anche dal link pubblico): `elenco` con filtri, `scheda`, `tutte`, `categorie`, `ingredienti`,
`territori`, `proponi`, `media`. Con account: `mio`, `stato`, `preparata`, `scoperta`, `importa_locale`.
Redazione (solo amministratori, POST con CSRF): `red.elenco`, `red.catalogo`, `red.ricetta`,
`red.salva_ricetta`, `red.stato`, `red.salva_ingrediente`, `red.salva_fonte`, `red.salva_territorio`,
`red.salva_variante`, `red.carica_media`, `red.elimina_media`, `red.revisioni`.

## Le sei ricette iniziali (`lib/semi.php`)

Frisa, fave e cicorie, pittule, ciceri e tria, sagne 'ncannulate, pasticciotto leccese, con 11 fonti aperte e
lette il 6/12/2026. Ciò che le fonti non dicevano è stato tolto. Si caricano solo se il ricettario è vuoto.

## Le 44 ricette aggiunte (`lib/semi-salento.php`)

Antipasti, zuppe, pesce, paste fatte in casa, carni, verdure, pane e lievitati, dolci delle feste e conserve del
Salento, ognuna presa da una scheda di Salentonline.it (portale del Salento, Clio, Lecce) consultata il 6/12/2026,
riscritta con parole nostre e legata alla sua scheda come fonte. Quando la scheda cita un libro (La cucina rusciara,
Ricettario salentino di Patrizia Pacella Coluccia) il libro è segnato nel riferimento ma non è stato letto.
Una ricetta è classificata «moderna» (spaghetti con gli sprusciani), alcune «variante», le altre «tradizionale».
`nn_semina_aggiunte()` le aggiunge una volta sola anche a un ricettario già pieno (segno in `nn_meta`, chiave
`semi_salento`): le ricette che esistono già non si toccano. Tutte nascono pubblicate con la nota «revisione della
redazione da fare» (D-23).

## Le 25 ricette del lotto B8-1 (`lib/semi-salento-2.php`)

Altre 25 schede di Salentonline.it (consultate il 15/12/2026), tutte in stato «revisione»: non si vedono nel gioco finché
la redazione non le approva. Stesso metodo del lotto precedente (una fonte per ricetta, testo riscritto, quantità vuota
dove la scheda non la dà). Categorie nuove: «Minestre e brodi» e «Bevande e liquori». `nn_semina_salento_2()` le aggiunge
una volta sola (segno in `nn_meta`, chiave `semi_salento_2`). Vedi D-87.

## Le 75 ricette dei lotti B8-2, 3 e 4 (`lib/semi-artusi-*.php`)

Tutte da «La scienza in cucina» di Pellegrino Artusi, 25ª edizione (Firenze, 1922), 790 ricette, testo digitale Project
Gutenberg n. 59047, letto il 16/12/2026. Tre file da 25, tutti in stato «revisione». `lib/semi-artusi-aiuti.php` contiene
la fonte unica e gli aiuti per scrivere le schede (`$i`, `$p`, `$ricetta`). Ogni scheda cita il suo numero di ricetta nel
libro, e il numero è stato riscontrato sul testo. Classificazione «tradizionale», nessun territorio (il gioco mappa solo
la Puglia). L'origine è il luogo che dà il titolo, altrimenti «Italia». Categorie nuove: «Salse e sughi» e «Risotti e riso».
`nn_semina_artusi()` le aggiunge una volta sola (segni in `nn_meta`, chiavi `semi_artusi_*`), con `nn_semina_lotto()`,
la stessa funzione che serve il lotto 1. Vedi D-89.

Il caricatore non riscrive le ricette già presenti. Le correzioni del 16/12 (torta di ricotta, torta di zucca, bracioline)
si applicano con `nn_correggi_artusi()` (marca `2026-12-16b`, esito in `nn_meta.correzione_artusi_esito`). Ogni voce cambia
solo se il testo è ancora quello del seme e la ricetta è in «revisione»: le modifiche della redazione non si toccano.
Le correzioni future per ricette già nel database vanno messe in una funzione così, non nel seme.
