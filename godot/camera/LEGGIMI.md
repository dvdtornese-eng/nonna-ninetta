# Telecamera

`camera.tscn` (la carica `nucleo/principale.gd`). `camera.gd` tiene l'inseguimento e le firme usate dagli altri
(`fissa`, `mani`/`lascia_mani`, `inquadra`, `inquadra_libero`, `punto_fumetto`, `salta_dietro`, `guarda_animale`).

| File | Che cosa fa |
|---|---|
| `dito.gd` | un dito gira (scorre ancora dopo il distacco), due avvicinano (quello rimasto non gira), tocco e doppio tocco |
| `primo_piano.gd` | toccando un animale: 5 s di tre quarti sul muso, lo segue, il dito gli gira intorno, tocco altrove = indietro |
| `stanze.gd` | in casa: si cambia stanza solo per gli archi; camminando si sceglie da dove vederla |
| `ostacoli.gd` | raggi contro muri, volte e muretti; chiome come ellissoidi; mobili come scatole |
| `arrivo.gd` | discesa iniziale e ripresa da ponente |
| `mani.gd` | inquadratura ravvicinata sulle mani (cucina) |

Numeri: primo piano 42° di campo, l'animale riempie l'80% del lato corto della parte libera (misure in `MISURE`);
in casa camminando si cercano 1,8 m di distanza in pianta, mai meno di 1,35 m se c'è posto; 4,5 m/s al massimo.

Prove: `strumenti/unita.sh test_camera` (ferma e in cammino: niente muri, terreno, chiome, testa; dito; animali).
Foto: `nonna/inquadra.tscn` ha `tocca_animale`, `guarda_animale`, `tocca_punto`, `passa(s)` (senza scheda grafica
i fotogrammi sono uno al secondo: senza `passa` le sfumature non arrivano in fondo).
