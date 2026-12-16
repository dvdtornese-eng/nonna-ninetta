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
- Contrasto del foglio chiaro su testo scuro. [DA VERIFICARE] misura del contrasto con uno strumento.
