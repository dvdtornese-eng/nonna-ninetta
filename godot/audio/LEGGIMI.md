# Suono

`Suoni` (autoload, `suoni.gd`): quattro canali con bus propri, preferenze `ninetta-audio` (stesso formato del gioco
three.js), primo gesto, scheda nascosta, musica e ambiente che si abbassano quando parla la nonna.
Figli: `voce.gd`, `musica.gd` (+ `musica_web.gd` / `musica_nativa.gd`), `ambiente_sonoro.gd`, `effetti_sonori.gd`.

## Scelte per il web senza thread (modalità «campioni»)
Provate in Chrome senza schermo misurando ciò che arriva alle casse:
- vanno: WAV/OGG/MP3 creati da byte, `play(da)`, cicli, volume di lettore e di bus, muto del Master, attenuazione 3D con
  la camera che si muove, segnale `finished`;
- **non** vanno: `stream_paused` (il suono continua) → si ferma e si riparte dal punto; gli effetti dei bus
  (riverbero) → due copie in ritardo più piane (`Suoni.RIFLESSI`);
- un MP3 di 3,5 minuti costa 1,7 s di blocco al primo `play` (tutto decodificato in memoria) → la musica la suona il
  browser (`<audio>` + WebAudio), la voce decodifica una frase alla volta.

## Aggiungere un suono
Funzione in `sintesi.py`, riga in `main()`, rigenerare. Il nome `xxx` ha le varianti `xxx_1.ogg`, `xxx_2.ogg`…
Un gesto nuovo della nonna: un suono con lo stesso nome del gesto e il nome in `EffettiSonori.GESTI`.

## Manca / da provare
Ascolto vero su telefono e iPhone (volumi fra canali, timbro, musica con lo schermo bloccato).
