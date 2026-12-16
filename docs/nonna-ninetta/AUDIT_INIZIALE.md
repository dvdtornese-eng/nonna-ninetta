# Audit iniziale di Nonna Ninetta (6 dicembre 2026)

Stato del gioco su `main` prima di questo lavoro (commit `b2f0b88`, con i modelli low poly appena aggiunti).

## Che cosa c'era

- **Un gioco 3D in tre file**: `index.html` (12 KB), `gioco.js` (81 KB, tutto in un file), `chiedi.php`.
  three.js r149 in locale, font in locale, nessun CDN. Lo script era già fuori dall'HTML (CSP rispettata).
- **Sei ricette scritte nel codice** (frisa, fave e cicorie, pittule, ciceri e tria, sagne 'ncannulate,
  pasticciotto) dentro un array `R` di `gioco.js`. Nessuna fonte, nessuna classificazione, nessuno stato.
  Le note della nonna sui passi contenevano affermazioni storiche e gastronomiche senza fonte
  (per esempio i pescatori che bagnavano le frise nell'acqua di mare).
- **Scena procedurale**: masseria, focolare, forno, orto, pozzo, belvedere; ciclo del giorno; vento; bandiera.
  La nonna era fatta di primitive; i 19 GLB della cartella `assets/models/` non erano caricati da nessuno.
- **Musica WebAudio** generata (pizzica, tarantella, serenata) con un solo interruttore: niente canali separati.
- **Progressi** come "grembiuli" (un conteggio) nel `localStorage` del browser: si perdevano cambiando dispositivo.
- **Chat con l'IA** (`chiedi.php`, Gemini del portale): istruzioni del personaggio con "Tifi per il Lecce" e
  "Non dire mai di essere un'intelligenza artificiale"; nessun legame con un ricettario verificato.

## Problemi rispetto al dossier

| Gravità | Problema | Dove |
|---|---|---|
| Alta | L'IA poteva inventare ricette e origini e aveva l'ordine di negare di essere un'IA. In contrasto con il dossier e con la trasparenza richiesta dall'AI Act (art. 50, da verificare con un legale). | `chiedi.php` |
| Alta | Ricette nel codice: nessuna fonte, nessuna revisione, nessuno poteva correggerle senza un programmatore. | `gioco.js` |
| Alta | Note sui passi con fatti non verificati. | `gioco.js` |
| Media | Progressi solo nel browser e a conteggio (grembiuli): non c'erano preferite, salvate, storico. | `gioco.js` |
| Media | Nessun filtro (stagione, festa, tempo, difficoltà, tradizione) e nessuna scheda condivisibile. | — |
| Media | Un solo canale audio; nessuna voce; il gioco era comunque leggibile senza suono. | `gioco.js` |
| Media | La nonna non aveva stati: parlava e camminava a comando, senza riposo né saluti legati al momento. | `gioco.js` |
| Bassa | Modelli GLB presenti ma non usati; nessuna qualità leggera per telefoni deboli. | `assets/models/` |
| Bassa | Mancavano sala da pranzo e cantina tra gli ambienti chiesti. | scena |

## Che cosa andava tenuto

La scena procedurale (leggera e già bella), la musica generata, il calendario giorno/notte, la CSP pulita,
le risposte di riserva senza IA, il link pubblico `/p/<token>/`. Il lavoro le ha conservate e spostate in file
separati invece di riscriverle da zero.
