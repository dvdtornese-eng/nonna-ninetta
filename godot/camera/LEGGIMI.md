# Telecamera

`camera.tscn` (la carica `nucleo/principale.gd`). `camera.gd` tiene l'inseguimento e le firme usate dagli altri
(`fissa`, `mani`/`lascia_mani`, `inquadra`, `inquadra_libero`, `punto_fumetto`, `salta_dietro`, `guarda_animale`).

| File | Che cosa fa |
|---|---|
| `dito.gd` | un dito gira (scorre ancora dopo il distacco), due avvicinano (quello rimasto non gira), tocco e doppio tocco |
| `primo_piano.gd` | toccando un animale: 5 s di tre quarti sul muso, lo segue, il dito gli gira intorno, tocco altrove = indietro |
| `stanze.gd` | in casa: si cambia stanza solo per gli archi; camminando si sceglie da dove vederla |
| `ostacoli.gd` | raggi contro muri, volte e muretti; chiome come ellissoidi; mobili come scatole; l'arco del pozzo mentre lei cammina |
| `arrivo.gd` | discesa iniziale (lei non esce mai dall'inquadratura) e ripresa da ponente; dove la parte libera ha un lato sotto i 500 punti (telefono, iPad in piedi) si punta lei e si stringe (e la discesa parte più vicina) |
| `mani.gd` | inquadratura ravvicinata sulle mani (cucina); se di lei resterebbe in campo un pezzo senza testa, la toglie finché si cucina |
| `veduta.gd` | la striscia del telefono (parte libera alta meno di 500 punti): quanti metri ci devono stare, testa al 45% per il fumetto sopra, camere diverse al pozzo (conca) e alla dispensa. La colonna stretta su uno schermo in piedi (l'iPad ora ha il foglio in basso): si allarga finché ci stanno 1,5 m in larghezza, con la testa quasi a metà. `POSTO`: le camere di un luogo scelte qui (focolare, orto, tagliere, forno); `VERSO`: lo sguardo spostato verso il mobile (forno); `ALTA_LARGA_AL`: sugli schermi larghi, dove la camera è vicina |

Il fumetto (`ui/fumetto.gd`): sulla scena bassa sta in forma compatta (freccia di fianco al testo, pagina in cima), scansa
il «?» di lato invece di scendere su di lei, e col primo piano su un animale si nasconde (il discorso va avanti).

Numeri: primo piano 42° di campo, l'animale riempie l'80% del lato corto della parte libera (misure in `MISURE`);
in casa camminando si cercano 1,8 m di distanza in pianta, mai meno di 1,35 m se c'è posto; 4,5 m/s al massimo.

Prove: `strumenti/unita.sh test_camera` (ferma e in cammino: niente muri, terreno, chiome, testa; dito; animali).
Foto: senza scheda grafica i fotogrammi sono uno al secondo e la camera avanza di 0,05 s a fotogramma: per le foto
si chiama `passo_camera` (e `passo_mondo` della nonna) da un nodo di prova, sennò le sfumature non arrivano in fondo.
