# 02 · Esperienza di gioco

## Le viste (in `gioco.js`)

| Vista | Indirizzo | Che cosa c'è |
|---|---|---|
| Casa | `#` | Saluto del momento, ricette di stagione e della festa, "Nonna, cosa preparo?" |
| Archivio | `#archivio` | Ricerca per nome e filtri: categoria, classificazione, stagione, festa, tempo, difficoltà. |
| Ricetta | `#ricetta/<slug>` | Scheda intera: storia, ingredienti con porzioni, passi, varianti, fonti, stato di verifica. Preferita, salva, condividi. |
| Cucina | dalla scheda | Un passo alla volta; la nonna va nel luogo giusto e fa il gesto; timer dove serve. |
| Fine | dopo l'ultimo passo | La nonna serve al belvedere; la preparazione va nello storico. |
| Quaderno | `#quaderno` | Preferite, salvate, preparate, luoghi e feste incontrati. Nessun numero da battere. |
| Proponi | `#proponi` | Tre ricette scelte per stagione e festa del giorno, solo dal ricettario. |
| Mappa | `#mappa` | Schema dei territori delle ricette (coordinate approssimate dei comuni). |
| Impostazioni | `#impostazioni` | Quattro canali audio, qualità grafica, movimento, crediti, link alla redazione (solo amministratori). |

## Comandi

Tocco e tastiera. Sul telefono il foglio delle ricette si trascina con il dito dalla barra in alto fra tre
altezze (sola barra, metà schermo, tutto schermo); un tocco sulla maniglia o le frecce su e giù cambiano altezza.
Da 600 px in su il pannello sta a destra e il suo bordo sinistro si trascina (o si sposta con le frecce, Home e
Fine); la larghezza si ricorda. «Solo nonna» chiude il pannello e inquadra la nonna, «Ricette» lo riapre. La scena
resta visibile sopra (telefono) o a sinistra (tablet e PC) e la nonna sta al centro della parte libera; il suo
fumetto le sta sopra la testa (D-84). Toccare la nonna la fa voltare e rispondere con una battuta. Tasto F:
schermo intero.

## Senza audio, senza 3D, senza rete

- Ogni battuta è scritta nel fumetto, con le pagine se è lunga.
- Senza WebGL la scena non c'è, il resto funziona e un avviso lo dice.
- Le ricette restano in memoria nel browser (`ninetta-cache`): senza rete si cucina lo stesso; la chat
  risponde cercando nel ricettario salvato.
