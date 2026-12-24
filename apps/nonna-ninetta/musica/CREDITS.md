# Crediti e licenze della musica

I quattro brani di OpenGameArt sono in **pubblico dominio** con la dedica **CC0 1.0**
(https://creativecommons.org/publicdomain/zero/1.0/): si possono usare in un gioco o in un'app a pagamento, anche
sull'App Store, senza permessi, senza pagare e senza obbligo di citare l'autore. Le due tarantelle d'epoca sono
registrazioni storiche in pubblico dominio (vedi sotto). Li citiamo tutti lo stesso, nel gioco
(Impostazioni → Crediti) e qui, per correttezza e perché uno degli autori lo chiede.

Licenze lette sulla pagina di ogni brano il 9/12/2026 (i quattro CC0) e il 16/12/2026 (le due tarantelle).

| File | Brano | Autore | Fonte | Licenza | Nota dell'autore sulla pagina |
|---|---|---|---|---|---|
| `seaside-village.mp3` | Seaside Village | Karate Studios | https://opengameart.org/content/seaside-village | CC0 | «A beautiful village basked in the glow of the sun reflecting off the ocean.» |
| `bossa-town.mp3` | Bossa Town | Karate Studios | https://opengameart.org/content/bossa-town | CC0 | «A nice Beach kinda town theme. Enjoy please credit» (chiede di essere citato: lo facciamo) |
| `quiet-village.mp3` | Quiet Village 1 (dalla raccolta «Quiet Village») | Holizna | https://opengameart.org/content/quiet-village-collection | CC0 | «This music is Public Domain CC0, so use it how you want!» |
| `a-place-i-call-home.mp3` | A Place I Call Home (versione loop) | Tsorthan Grove | https://opengameart.org/content/a-place-i-call-home | CC0 | «CC0 / Public Domain. No Rights Reserved. Free to use, no attribution required.» |
| `tarantella-calabrese-1923.mp3` | Tarantella Calabresa, disco Victor 73775, 1923 | Alessandro Verrecchia e Frank Di Meo | https://www.loc.gov/item/jukebox-65773/ | Pubblico dominio (registrazione del 1923, protezione USA di 100 anni finita nel 2023; in Italia 70 anni, finita nel 1993) | Library of Congress, National Jukebox; credito richiesto: Library of Congress, National Jukebox |
| `tarantella-zampogna-1917.mp3` | Tarantella (zampogna e ciaramella), disco Victor 69708, 1917 | Michele Lentine e Antonio Papariello | https://www.loc.gov/item/jukebox-25402/ | Pubblico dominio (registrazione del 1917) | Library of Congress, National Jukebox: «all recordings published prior to 1923 will enter the public domain and will be free to use and reuse»; credito richiesto: Library of Congress, National Jukebox |

Per la tarantella con zampogna la vita + 70 anni in Italia degli autori (Lentine e Papariello) non è verificata: rischio basso, da controllare.

## Brani composti per questo gioco (solo versione Godot)

| File | Brano | Autore | Fonte | Licenza |
|---|---|---|---|---|
| `alba-in-masseria.mp3` | Alba in masseria | questo progetto | `godot/audio/brani.py` | opera del progetto |
| `pizzica-della-nonna.mp3` | Pizzica della nonna | questo progetto | `godot/audio/brani.py` | opera del progetto |
| `serenata-sotto-la-pergola.mp3` | Serenata sotto la pergola | questo progetto | `godot/audio/brani.py` | opera del progetto |
| `barchetta-al-tramonto.mp3` | Barchetta al tramonto | questo progetto | `godot/audio/brani.py` | opera del progetto |
| `pastorale-di-natale.mp3` | Pastorale di Natale | questo progetto | `godot/audio/brani.py` | opera del progetto |

Gli strumenti sono quelli campionati del soundfont FluidR3 GM di Frank Wen, licenza MIT
(«I hereby release Fluid under the MIT license»), letta il 23/12/2026 nel pacchetto `fluid-soundfont-gm`.

## Come sono stati preparati

- Scaricati dai file originali delle pagine (FLAC o OGG) e convertiti in MP3 96 kbps stereo, 44,1 kHz, con ffmpeg.
- Volume allineato a circa −18 LUFS, con un limitatore a −1 dB: i brani suonano forti uguali e restano sotto la voce
  e gli effetti. Nessun altro cambiamento: niente tagli, niente remix.
- Le due tarantelle vengono dai file originali (WAV) del National Jukebox della Library of Congress: tagliato il
  silenzio iniziale e finale, dissolvenza breve, volume portato a circa −18 LUFS (un limitatore a −5 dB sul disco
  del 1923), mono perché i due canali della sorgente sono identici; MP3 96 kbps, 44,1 kHz. Nessun altro intervento.
- Peso totale circa 15 MB con i cinque del progetto. Il gioco li scarica solo quando la musica è accesa, uno alla volta.

## Brani scartati

- «Sunset Plains» (OpenGameArt, CC0): la pagina e gli altri brani dello stesso autore hanno i segni della musica
  generata con l'intelligenza artificiale. In quel caso i diritti dipendono dalle condizioni del servizio usato,
  che non conosciamo: per un'app da vendere è un dubbio che non serve correre.
- I brani di prima, fatti di toni sintetici dal codice del gioco (pizzica, tarantella, serenata), non ci sono più.
- Le altre due tarantelle trovate dalla ricerca, «Tarantella Siciliana» (The Three Vagrants, Victor 69341, 1917) e
  «Tarantella pazza» (Banda Alba, Victor 72362, 1919), restano fuori finché non si controllano le date di morte dei
  compositori (Frank Lucanese, B. Alba): la registrazione è in pubblico dominio, la composizione in Italia (vita + 70
  anni) non è provata.

## Per aggiungere un brano

Solo licenze che non lasciano dubbi per un'app a pagamento: CC0 o una licenza scritta che permetta l'uso commerciale
nelle app senza obblighi difficili da rispettare. Niente CC BY-NC (non commerciale), niente CC BY-ND, niente CC BY-SA
(obbligherebbe a condividere il gioco con la stessa licenza), niente brani fatti con l'IA senza sapere con che servizio.
Il brano va aggiunto in `BRANI` dentro `audio.js`, in questa tabella e nei crediti del gioco (`gioco.js`).
