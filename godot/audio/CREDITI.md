# Crediti e licenze dell'audio

## Voce della nonna

È una **voce sintetica**: non imita e non riproduce nessuna persona reale scelta da noi.

| Che cosa | Autore | Licenza | Fonte |
|---|---|---|---|
| Modello di sintesi Kokoro-82M, voce italiana `if_sara` | hexgrad | Apache 2.0 | https://huggingface.co/hexgrad/Kokoro-82M |
| kokoro-onnx (programma che lo esegue) | thewh1teagle | MIT | https://github.com/thewh1teagle/kokoro-onnx |
| eSpeak NG (dal testo ai suoni, usato solo per generare) | progetto eSpeak NG | GPL 3 | https://github.com/espeak-ng/espeak-ng |

Il modello e i programmi servono solo a generare i file: **non** sono nel gioco. Nel gioco ci sono gli MP3 prodotti,
dopo il trattamento di `voci/trattamento.py` (tono più basso, ritmo più lento, grana, compressione, −18 LUFS).
Per i testi senza registrazione si usa la voce del dispositivo di chi gioca.

## Ambiente ed effetti

`audio/effetti/*.ogg`: tutti creati con la sintesi da `audio/sintesi.py` e `audio/sintesi_gesti.py` (opera di questo progetto, nessun campione altrui).
Sono sintetici anche la porta, il secchio al pozzo, le rondini, la civetta e la pioggia sul tetto: imitazioni, non registrazioni.

## Musica

I brani si scaricano da `../musica/` (`apps/nonna-ninetta/musica/`): autori, fonti e licenze in quel `CREDITS.md`.

Quattro sono composti per questo gioco (le note sono in `audio/brani.py`, che li rifà) e suonati con il soundfont
**FluidR3 GM** di Frank Wen (licenza MIT) tramite fluidsynth, usato solo per generare. Gli altri sei sono in CC0 o
pubblico dominio.
