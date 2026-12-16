# Matrice dei gap: dossier, stato di partenza, stato dopo questa PR

Legenda: ✅ fatto · 🟡 fatto in parte o in modo provvisorio · ❌ non fatto · ⚖️ da verificare fuori dal codice.

| Requisito del dossier | Prima | Dopo | Note |
|---|---|---|---|
| Nessuna riscrittura inutile | — | ✅ | Scena, musica e calendario originali conservati e spostati in `mondo.js`/`audio.js`. |
| Ricette curate solo dagli amministratori | ❌ ricette nel codice | ✅ | `redazione.html`, controllo `nn_e_redazione()` sul server. |
| Classificazione e fonti per ogni ricetta | ❌ | ✅ | Senza fonti la pubblicazione è rifiutata (provato). |
| Stati e revisioni | ❌ | ✅ | bozza → revisione → pubblicata → archiviata; tabella `nn_revisioni`. |
| Nessuna origine inventata | ❌ note senza fonte | 🟡 | Sei ricette riscritte sulle fonti citate; ciò che le fonti non dicevano è stato tolto (capperi sulla frisa, patata nelle fave…). Ogni legame ricetta-fonte dice che cosa conferma. Una persona della redazione deve rileggerle (D-03). |
| Catalogo ingredienti senza doppioni | ❌ | ✅ | Slug unico, ricerca anche per nome (corretto un doppione in redazione). |
| Filtri: nome, categoria, stagione, festa, tempo, difficoltà, tradizione | ❌ | ✅ | Archivio con filtri combinabili; provato il filtro inverno. |
| Media con licenza e attribuzione | ❌ | ✅ | Caricamento rifiutato senza licenza e autore. |
| IA ancorata al database, dice quando non sa | ❌ | ✅ | `nn_contesto_ia()` sul server; prompt nuovo; risposte etichettate "scritta dall'IA". |
| IA dichiarata come IA | ❌ ordine opposto | ✅ ⚖️ | Tolto "non dire mai di essere un'IA". Testo esatto dell'avviso da verificare con un legale (AI Act art. 50). |
| Nessun servizio a pagamento | ✅ | ✅ | Voce del browser; voce remota predisposta e spenta. |
| Nonna come macchina a stati | ❌ | ✅ | Sei stati, passaggi permessi in tabella, transizioni rifiutate registrate. |
| Saluta senza interrompere | ❌ | ✅ | Il saluto aspetta che il fumetto sia libero e non ferma la cucina. |
| Quattro canali audio indipendenti | ❌ uno solo | ✅ | Musica, ambiente, effetti, voce; volumi salvati nel browser. |
| Funziona senza audio | ✅ | ✅ | Tutto è scritto; audio spento all'avvio tranne gli effetti. |
| Account: preferite, salvate, storico | ❌ grembiuli nel browser | ✅ | Sul server con account; nel browser senza; vecchi progressi importati. |
| Condivisione con URL stabili senza dati privati | ❌ | ✅ | `#ricetta/<slug>`. |
| Niente punteggi, livelli, classifiche | ❌ conteggio grembiuli | ✅ | Il quaderno è una collezione, non una gara. |
| Stagioni, meteo, feste con luci e oggetti | 🟡 solo giorno/notte | ✅ 🟡 | Stagioni sull'orto e sugli alberi, pioggia e nuvole, lucine dall'8/12 al 6/1. Il meteo è simulato, non reale (D-08). |
| Animali: gatti, cani, asino, galline, pulcini | 🟡 | ✅ | Tutti presenti e animati. |
| Ambienti: cucina, sala, orto, uliveto, forno, pozzo, cantina | 🟡 mancavano sala, uliveto, cantina | ✅ | Nove luoghi raggiungibili dalla nonna. |
| Modelli low poly integrati | ❌ | ✅ 🟡 | Nonna GLB animata e 18 oggetti; solo in qualità piena (D-06). |
| Telefono per primo | 🟡 | 🟡 | Qualità leggera automatica e scena spostata sopra il foglio. Da provare su un telefono vero. |
| Gesti di cucina della nonna GLB | ❌ | 🟡 | Il modello ha solo Walking/Running/Skill_01/Dance: si usano quelli. Servono animazioni nuove da Meshy. |
| Voce naturale della nonna | ❌ | 🟡 | Voce del browser (qualità variabile). Voce remota pronta nel contratto, non accesa. |
