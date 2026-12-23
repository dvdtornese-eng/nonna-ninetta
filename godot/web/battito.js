/* L'orologio di chi carica in secondo piano (vedi web/avvio.js): un battito ogni volta che la pagina ha finito il
   precedente. Sta in un file a parte, da Worker, perché i timer della pagina nascosta il browser li rallenta. */
onmessage = () => setTimeout(() => postMessage(0), 16);
