# Cucina di Nonna Ninetta

Gioco 3D di cucina salentina per il telefono, il tablet e il computer, fatto con three.js senza librerie esterne.
Nonna Ninetta vive nella masseria e guida passo passo nelle ricette di un ricettario verificato, con le fonti di ogni ricetta.

Il gioco gira dentro [tornil.it](https://www.tornil.it), nell'area riservata: si apre dopo l'accesso al sito.

## Cartelle

| Cartella | Che cosa c'è |
|---|---|
| `apps/nonna-ninetta/` | Il gioco così come va sul sito (HTML, JavaScript, PHP del ricettario, modelli 3D, musica). Vedi il suo `LEGGIMI.md`. |
| `app-sorgenti/nonna-ninetta-3d/` | Gli script (Blender, Node) che preparano masseria, interni, animali, terreno e tessiture. |
| `app-sorgenti/nonna-ninetta-ktx2/` | Il trascodificatore KTX2 (Basis Universal) compilato in WebAssembly. |
| `docs/nonna-ninetta/` | Visione, esperienza di gioco, mondo 3D, ricettario, audio, prove e decisioni. |
| `strumenti/` | Le prove automatiche del gioco (girano sull'anteprima locale di tornil.it). |

## Pubblicazione

Ogni push su `main` che tocca `apps/nonna-ninetta/` passa dai controlli (`.github/workflows/verifica.yml`) e poi
viene caricato via FTP sul sito (`.github/workflows/pubblica.yml`). Le credenziali stanno nei Secrets del repository.

## Licenze

Le licenze dei materiali di terzi stanno accanto ai file: three.js e meshoptimizer (MIT), Basis Universal (Apache 2.0),
font (SIL OFL 1.1), musica e modelli di terzi (CC0), foto dei piatti (vedi `apps/nonna-ninetta/foto-piatti/CREDITS.md`).
I modelli Meshy della masseria e della nonna sono di Davide Tornese.
