# Piano di implementazione e costi

Il piano segue le fasi 0-7 del dossier. Le fasi 0-6 sono in questa PR; la fase 7 (lancio) aspetta Davide.
Prezzi consultati il 6/12/2026 sulle pagine ufficiali; vanno ricontrollati prima di accendere un servizio.

## Fasi

| Fase | Contenuto | Stato |
|---|---|---|
| 0. Audit | `AUDIT_INIZIALE.md`, `MATRICE_GAP.md`, questo piano | ✅ |
| 1. Dati | Tabelle `nn_*`, sei ricette con fonti, API `ricettario.php` | ✅ |
| 2. Redazione | `redazione.html`: stati, revisioni, fonti, territori, media con licenza | ✅ |
| 3. Gioco | Archivio con filtri, scheda, cucina passo passo, quaderno, mappa, condivisione | ✅ |
| 4. Nonna | Macchina a stati, saluti contestuali, dialoghi senza fatti inventati | ✅ |
| 5. Mondo e audio | Nove luoghi, animali, stagioni, meteo, feste; modelli GLB; quattro canali audio | ✅ |
| 6. IA | Risposte solo dal ricettario, etichetta IA, risposte di riserva senza IA | ✅ |
| 7. Lancio | Rilettura delle ricette, prova su telefono, parere legale sull'avviso IA, merge | ⏳ Davide |

## Costi

### Oggi: zero euro in più

Tutto gira sull'hosting Aruba che c'è già. La voce è quella del browser (gratis, qualità variabile da
dispositivo a dispositivo). L'IA è la stessa chiave Gemini dell'assistente del portale, con i limiti del gioco
(6 domande al minuto, 80 al giorno per persona).

Attenzione: sul piano **gratuito** di Gemini, Google può usare i contenuti per migliorare i suoi modelli.
Le domande dei giocatori finirebbero lì. Per un sito pubblico conviene il piano a pagamento (vedi sotto) o
lasciare la chat solo a chi ha un account e avvisarlo.

### Se si vuole una voce migliore (fase futura, non attiva)

Il contratto è già pronto in `audio.js` (fornitore `remoto`, chiamata a un `voce.php` che tiene la chiave sul server).

| Servizio | Prezzo | Stima per 1.000 battute della nonna (circa 80.000 caratteri) |
|---|---|---|
| Google Cloud TTS Standard / WaveNet | 4 $ per milione di caratteri, primi 4 milioni al mese gratis | gratis entro la soglia |
| Google Cloud TTS Neural2 | 16 $ per milione | circa 1,3 $ |
| Google Chirp 3 HD | 30 $ per milione | circa 2,4 $ |
| Gemini 2.5 Flash TTS | 0,50 $ input / 10 $ output per milione di token | dipende dalla durata audio |
| ElevenLabs | gratis 10.000 caratteri; Starter 6 $, Creator 22 $, Pro 99 $ al mese; a consumo 0,08 $ (Multilingual v2) o 0,04 $ (Flash) per 1.000 caratteri | circa 3-6 $ |

Le battute fisse della nonna (`dialoghi.js`) si possono generare **una volta** e salvare come file audio:
così il costo è solo iniziale e il gioco non chiama nessun servizio mentre si gioca.

### Se si vuole un'IA a pagamento per la chat

| Modello | Prezzo per milione di token (input / output) | Nota |
|---|---|---|
| Gemini 3.1 Flash-Lite | 0,25 $ / 1,50 $ | Basta per risposte brevi dal ricettario. |
| Gemini 3.5 Flash | 1,50 $ / 9 $ | Più capace, costa sei volte tanto. |

Stima con Flash-Lite: una domanda con il contesto del ricettario è circa 3.000 token in entrata e 200 in uscita,
quindi meno di un millesimo di dollaro. Mille domande al mese costano meno di un dollaro.

## Lavoro che resta (non in questa PR)

1. Rilettura delle sei ricette da parte della redazione (D-03).
2. Animazioni di cucina per la nonna GLB (mescolare, impastare, versare) da Meshy.
3. Prova su un telefono vero e su un tablet.
4. Parere legale sull'avviso IA (AI Act art. 50; data di applicazione [DA VERIFICARE], il calendario UE è stato discusso nel 2025-2026) e sulla privacy della chat.
5. Altre ricette: solo dalla redazione, con fonti.
