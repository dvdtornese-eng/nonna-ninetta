# 07 · Audio e voce

`audio.js` espone `window.Suoni`. Quattro canali indipendenti, ciascuno con acceso/spento e volume,
salvati nel browser (`ninetta-audio`).

| Canale | All'avvio | Che cosa suona |
|---|---|---|
| Musica | spenta | Quattro brani chill veri in pubblico dominio (CC0), file MP3 in `apps/nonna-ninetta/musica/` (fonti e licenze in `musica/CREDITS.md`). In modalità automatica seguono la fase del giorno e cambiano solo a fine brano. Si può scegliere un brano, che allora gira in tondo, o caricarne uno proprio (resta nel browser). |
| Ambiente | spento | Mare, vento, pioggia, galline, grilli di notte, tutto generato. |
| Effetti | acceso, 60% | Timer, tocco, pagina, festa, sfrigolio. |
| Voce | spenta | La nonna legge le sue battute. |

L'audio parte solo dopo il primo tocco (regola dei browser). Il gioco non dipende dall'audio: ogni battuta è scritta.

## Musica

| Brano | Autore | Quando suona (modalità automatica) |
|---|---|---|
| Seaside Village | Karate Studios | alba, giorno |
| Bossa Town | Karate Studios | giorno |
| Quiet Village | Holizna | alba, tramonto, notte |
| A Place I Call Home | Tsorthan Grove | tramonto, notte |
| Tarantella calabrese (1923) | Alessandro Verrecchia e Frank Di Meo (disco Victor, Library of Congress) | giorno, tramonto |
| Tarantella con zampogna (1917) | Michele Lentine e Antonio Papariello (disco Victor, Library of Congress) | giorno, tramonto |

- **Licenze**: CC0 per i quattro di OpenGameArt; pubblico dominio per le due tarantelle d'epoca (dischi Victor 1917 e 1923, Library of Congress). Controllata sulla pagina di ogni brano. Vale anche per un'app a pagamento sull'App Store.
  Regole per aggiungerne altri in `apps/nonna-ninetta/musica/CREDITS.md` (niente NC, ND, SA, niente brani fatti con l'IA
  senza sapere con quale servizio).
- **Peso**: MP3 96 kbps, circa 10 MB in tutto, volume allineato a −18 LUFS. Si scaricano solo a musica accesa.
- **Come arrivano al lettore**: `fetch` → Blob → indirizzo `blob:`, perché il cancello del sito non risponde alle
  richieste a pezzi (Range) e Safari senza quelle non suona un MP3 da un indirizzo normale (la CSP ammette `media-src blob:`).
  Il `?v=` di `audio.js` va anche sui file musicali.
- **iPhone**: due lettori fissi sbloccati al primo gesto con un attimo di silenzio, passati per WebAudio: così volume e
  dissolvenze funzionano anche dove `audio.volume` non si può cambiare.

## Voce

- **browser** (attivo): `speechSynthesis` con una voce italiana del dispositivo. Gratis; la qualità cambia
  da telefono a telefono e alcune voci non ci sono.
- **remoto** (predisposto, spento, D-07): `POST voce.php` con il testo; il server chiama il servizio scelto
  con la chiave che tiene lui e rimanda l'audio. `voce.php` non esiste ancora: si scrive quando Davide sceglie
  il servizio (costi in `PIANO_IMPLEMENTAZIONE.md`).

La bocca della nonna si muove quando parla la voce o quando il fumetto scrive.
