# 10 · Tecnica, prestazioni, accessibilità

## Regole del sito rispettate

- Tutto in locale: three.js r149, GLTFLoader, font, modelli. Nessun CDN.
- CSP: nessuno script e nessuno stile scritto nell'HTML; `gioco.js` costruisce l'interfaccia con classi di `stile.css`.
- Nessuna chiave nel front-end: la chiave dell'IA resta sul server.
- PHP eseguito da `gate.php` dopo l'accesso; `lib/` non si esegue direttamente.

## Pesi

| Parte | Peso |
|---|---|
| Codice del gioco (JS + CSS) | circa 150 KB, più 100 KB di GLTFLoader |
| three.js r149 | circa 600 KB |
| Modelli GLB | 33 MB in tutto, caricati solo in qualità piena e uno alla volta dopo l'avvio |

## Qualità grafica

Automatica: leggera se il dispositivo ha 4 core o meno, 4 GB o meno, risparmio dati o movimento ridotto.
Si cambia nelle impostazioni; `?qualita=leggera` la forza per una visita.

## Accessibilità

- Testo per tutto: fumetto, passi, timer scritti.
- Pulsanti veri (`<button>`), etichette sui controlli, focus visibile.
- Movimento ridotto rispettato (`prefers-reduced-motion` e impostazione del gioco): camera più ferma.
- Contrasto del foglio chiaro su testo scuro, misurato in D-103 e corretto dove era sotto la soglia: giallo/olive sul foglio 4,85
  (era 3,79), testo «muto» 4,77 (era 4,45), interruttore spento 4,20 su carta e 3,71 su pietra (era 2,58; per i comandi serve 3).
  I valori sono quelli del tema attuale: se cambiano i colori, si rimisurano.
- Aree di tocco: col dito (`pointer:coarse`) ogni comando ha almeno 44 × 44 px (chip in alto, maniglia, interruttori, tasti, schede,
  filtri, porzioni); dove il disegno resta piccolo l'area si allarga con un `::after` invisibile. Col mouse niente cambia.
- Telefono stretto (320 px): «← tornil» e «♪ Suoni» diventano la sola icona, con il nome per il lettore di schermo («Torna a tornil»,
  «Suoni e voce»), così la barra in alto sta su una riga e «Giorno · 13:50» non si taglia.
- Nomi dei comandi che cominciano col testo che si vede (WCAG 2.5.3): il chip della fase si chiama «Giorno · 13:50 · …».
- Il fumetto spento (dopo 7 secondi di silenzio) non è raggiungibile col Tab né letto dal lettore di schermo; Esc nel campo
  «Chiedi alla nonna» toglie solo il fuoco dal campo (sul telefono girato lo chiude), il pannello resta.
