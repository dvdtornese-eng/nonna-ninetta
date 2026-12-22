# Voci registrate

    TORNIL_UTENTE=… TORNIL_PASSWORD=… nice -n 15 /home/claude/voci/v/bin/python genera.py
    /home/claude/voci/v/bin/python verifica.py --ricette ricettario.json

`genera.py` legge `dati/dialoghi.json` e il ricettario dell'anteprima e rifà solo ciò che è cambiato (`cache/`).
Va rilanciato quando la redazione cambia un testo: fino ad allora quel testo lo dice la voce del dispositivo.

- `../audio/voci_fisse.mp3` (nel pck) e `ricette/<slug>.mp3` (**fuori dal pck**, da pubblicare in `voci/` accanto alla
  pagina): un MP3 mono 32 kbps per frase, uno dopo l'altro. Il file intero si ascolta; il gioco taglia il pezzo
  (posizione in byte e istanti in `../audio/indice_voce.gd`) e decodifica solo quello.
- Pronuncia: `testi.py` (riscritture per dialetto e unità, correzioni sui fonemi).
- Trattamento (`trattamento.py`, `NONNA`): passo di Kokoro 0,93; tono ×0,92 (F0 da circa 224 a circa 205 Hz); tremolio
  e grana leggeri; calore a 230 Hz; compressione 2,5:1; −18 LUFS. Confrontate quattro ricette su cinque frasi: tutte
  capite allo stesso modo da Whisper (le differenze erano solo sul dialetto), scelta una via di mezzo fra quelle provate.
