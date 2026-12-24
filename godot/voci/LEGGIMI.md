# Voci registrate

La nonna parla con **VoxCPM2** (Apache 2.0): la voce è `riferimento.flac`, nata da una descrizione scritta (nessuna
persona copiata), scelta da Davide il 23/12 («C: voce alta»). Il gioco deve dire che è generata da un'IA.

- `genera.py` legge `dati/dialoghi.json` e il ricettario (`--ricette file.json`, vedi `semi.php`), registra ogni frase,
  la riascolta con Whisper e, se non si capisce, la rifà con un altro seme (fino a 3; ciò che resta sotto soglia si
  stampa «da riascoltare»). Serve `voxcpm==2.0.3 torch==2.8.0 faster-whisper num2words` e circa 20 s di calcolo per
  secondo di voce: tutto il ricettario sono circa 35 ore, quindi si divide con `--parte N --di M` su più macchine e poi
  si rilancia senza `--parte` con tutti i `cache/*.flac` insieme (non serve il modello). Sulle CPU senza istruzioni
  bfloat16 il modello va tenuto in float32 (lo fa già il programma).
- Su GitHub Actions (gratis, repository pubblico): il lavoro a pezzi è `.github/workflows/registra-voce.yml` nel commit
  8239efa (con `registra.json` e `ricette.json` in questa cartella); quello che aggiunge poche frasi riprendendo i pezzi
  già fatti è nel commit fc1910b (gli artefatti durano 7 giorni). Si toglie dopo ogni giro.
- `../audio/voci_fisse.mp3` (nel pck) e `ricette/<slug>.mp3` (**fuori dal pck**, scaricati ricetta per ricetta): un MP3
  mono 48 kbps per frase, uno dopo l'altro. Il gioco taglia il pezzo (posizione in byte e istanti in
  `../audio/indice_voce.gd`) e decodifica solo quello.
- Va rilanciato quando la redazione cambia un testo: fino ad allora quel testo lo dice la voce del dispositivo.
- Pronuncia: `testi.py`. Rifiniture (silenzi ai bordi, −18 LUFS, bocca): `trattamento.py`.
- Controllo: `verifica.py --ricette file.json [--trascrivi MODELLO_SHERPA]`.
