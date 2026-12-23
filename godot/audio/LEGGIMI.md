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

## Suoni continui
`Suoni.continuo(&"mestolo" | &"versa" | &"friggere", quanto 0…1, dove := null)`: ciclo `<nome>_1.ogg`, 0 = sfuma e si ferma, si può
chiamare a ogni fotogramma. I gesti `versa_vino` / `versa_fine` lo aprono e lo chiudono da sé (si chiude comunque dopo 8 s).

Al pozzo `versa_acqua` apre il ciclo `secchiata` (stesso meccanismo, `EffettiSonori.VERSATE`): dura fino a `versa_fine`
(2,4 s nella clip; si chiude comunque dopo 3,5 s).

## Porta, cielo e tetto
- `porta`: a ogni `Eventi.dentro_fuori`, anche quando la nonna compare di colpo dall'altra parte (`salta`). Senza posto:
  il passaggio è dietro il velo nero.
- Voci sparse (`AmbienteSonoro.SPARSE`, regole in `puo_cantare`): rondini di giorno in primavera ed estate (le stesse
  condizioni di `animali/volanti.gd`), civetta di notte fra gli ulivi (ogni 30-80 s), un gallo lontano all'alba (quello
  dell'aia canta al cambio di fase, `animali/animali.gd`). Con la pioggia tacciono tutti; in casa non partono.
- Pioggia in casa: ciclo `amb_tetto`, ovattato già nel file, al posto di `amb_pioggia`.

Effetti in più: `foglio` (il pannello cambia altezza), `voltapagina` (cambio pagina, piano), `pala` (forno).

Brani nuovi: note in `brani.py` (`python3 brani.py` rifà gli mp3; `--controlla` guarda solo le note). Finito un brano,
in «auto» passano 12 s di soli suoni (`RESPIRO_S`); i dischi del 1917 e 1923 suonano solo scelti a mano.

## La tua canzone
`Suoni.musica.scegli_canzone()` apre il selettore (`web/ponte.js`); il file resta nel browser (blob:), modo `file`,
`musica.ripeti` acceso di partenza; spento, finita la canzone si torna ad «auto».

## Paesaggio e gesti
- Voci sparse in più: campane (mattina, mezzogiorno, tramonto), gregge di giorno, raganelle al pozzo nelle notti calde,
  cane lontano la sera, onde singole; con la pioggia tacciono, in casa non partono.
- Tuono: `Suoni.ambiente.tuono(ritardo_s, forza)`, lo chiama `effetti/lampi.gd`; in casa arriva ovattato.
- Forza per famiglia di suoni: `LIVELLO_DB` in `effetti_sonori.gd` (la controlla `misura.py`). Le varianti escono
  tutte prima di ripetersi.
- Si rigenera con `python3 sintesi.py [prefisso …]` (paesaggio e cicli) e `python3 sintesi_gesti.py` (solo i passi).

## Il pacco «voci» (web)
Effetti, ambiente e frasi fisse stanno in `voci-comune.pck`: lo apre `Suoni` a `tutto_pronto`. Le voci delle ricette
sono file sciolti in `voci/ricette/` accanto alla pagina.

## Mix, misurato alle casse (Chromium, telefono, preferenze di partenza; LUFS / picco dBFS)
voce −21 / −7 · ambiente fuori −32 / −20, in casa −44 · musica (0,45) −28 / −12 · effetti −32 / −10 · tutto insieme
(due contesti: Godot −25 / −11, musica −25 / −15). Nessun picco sopra −7 dBFS: il limitatore in uscita non serve
(e sul web «campioni» i bus non ne avrebbero). Nessun salto da clic.
Queste misure alle casse sono di prima di porta, secchiata, rondini, civetta e tetto: per i file vale `misura.py`
(picco vero dei file in `effetti/` al massimo −3,9 dBFS, bordi e giunzioni dei cicli a posto).

## Controllare i file
`python misura.py` (stesse librerie di `sintesi.py`): picco vero sopra −3 dBFS, primo o ultimo campione sopra −40 dBFS,
salto alla giunzione dei cicli. «guai 0» è la regola.

## Aggiungere un suono
Funzione in `sintesi_gesti.py` (gesti, passi, interfaccia) o `sintesi.py` (ambiente, animali), riga in `main()` di
`sintesi.py`, rigenerare. Il nome `xxx` ha le varianti `xxx_1.ogg`, `xxx_2.ogg`…
Un gesto nuovo della nonna: un suono con lo stesso nome del gesto e il nome in `EffettiSonori.GESTI`.

## Manca / da provare
Ascolto vero su telefono e iPhone (volumi fra canali, timbro, musica con lo schermo bloccato).
Passi: il terreno si indovina dalla posizione (`EffettiSonori.suolo`), `mondo/terra` non espone il tipo di suolo.
Interiezioni senza parole («mh», canticchiare): non messe, non c'è modo di giudicare a orecchio se suonano finte.
