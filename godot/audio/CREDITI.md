# Crediti e licenze dell'audio

## Voce della nonna

È una **voce sintetica, generata da un'intelligenza artificiale**: nasce da una descrizione scritta e non imita né
riproduce nessuna persona reale.

| Che cosa | Autore | Licenza | Fonte |
|---|---|---|---|
| Modello di sintesi VoxCPM2 | OpenBMB | Apache 2.0 | https://huggingface.co/openbmb/VoxCPM2 |
| Whisper «small» con faster-whisper, solo per riascoltare le frasi | OpenAI, SYSTRAN | MIT | https://github.com/SYSTRAN/faster-whisper |

Il modello e i programmi servono solo a generare i file: **non** sono nel gioco. Nel gioco ci sono gli MP3 prodotti,
portati tutti a −18 LUFS. La voce di riferimento è `voci/riferimento.flac`. Per i testi senza registrazione si usa la
voce del dispositivo di chi gioca.

## Ambiente ed effetti

`audio/effetti/*.ogg`: tutti creati con la sintesi da `audio/sintesi.py` e `audio/sintesi_gesti.py` (opera di questo progetto, nessun campione altrui).
Sono sintetici anche la porta, il secchio al pozzo, le rondini, la civetta e la pioggia sul tetto: imitazioni, non registrazioni.

## Musica

I brani si scaricano da `../musica/` (`apps/nonna-ninetta/musica/`): autori, fonti e licenze in quel `CREDITS.md`.

Cinque sono composti per questo gioco (le note sono in `audio/brani.py`, che li rifà), compresa la «Pastorale di Natale»
che suona dall'8 dicembre al 6 gennaio, e suonati con il soundfont
**FluidR3 GM** di Frank Wen (licenza MIT) tramite fluidsynth, usato solo per generare. Gli altri sei sono in CC0 o
pubblico dominio.
