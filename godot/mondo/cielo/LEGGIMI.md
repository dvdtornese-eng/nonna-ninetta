# Cielo, luce e mare

## Come è fatto
| File | Che cosa fa |
|---|---|
| `cielo.tscn` / `cielo.gd` | `WorldEnvironment` (cielo, ambiente, ACES, bagliore, nebbia, correzione colore) e una sola `DirectionalLight3D`: sole, poi luna |
| `tavolozza.gd` | **tutti i colori e le energie** per altezza del sole, con una riga per il mattino e una per la sera, poi tempo e stagione. Si ritocca qui |
| `cielo.gdshader` + `cielo_colori.gdshaderinc` | gradiente, alone, sole, luna con la fase di oggi, stelle, Via Lattea, nuvole, veli di pioggia. Il gradiente è lo stesso usato dal mare |
| `luci_festa.gd` | lanterna del portale e lucine (natale, immacolata), accese con `Ambiente.lampade_k` |
| `rumore.gd` | le due immagini di rumore, fatte all'avvio |
| `../mare/` | griglia fitta in riva e rada al largo, onde nel vertice, increspature per pixel, profondità e schiuma dalla distanza dalla riva (`Quote.altezza`) |

Il cielo non usa `TIME` né `LIGHT0_*`: la luce riflessa dal cielo si rifà solo quando `cielo.gd` cambia i parametri (4 volte al secondo).
Il mare è `unshaded`: non riceve luci né ombre e non costa passate in più.

## Numeri scelti
Tonemap AgX. Ombre ortogonali, atlante 1536 / 36 m (piena), 1024 / 28 m (leggera);
opacità 0,86, meno con le nuvole. Sole mai sotto `ALTEZZA_MINIMA_LUCE` (ombre non infinite). In leggera niente bagliore.

Di notte: riempimento blu (`cielo.gd`), e suolo, muri, intonaco e pozzo perdono colore (`notturno()` in
`materiali/comune-terra/`); le luci calde no. Stagioni: tinta di cielo, sole e distanza della foschia in `tavolozza.gd`/`cielo.gd`.

## Come si prova
```
godot --path . res://mondo/cielo/prova_luce.tscn -- --scatti=aia,costa,mare,portale,luna,sole,scia,su --ore=0.25,0.42,0.735,0.9 --cartella=/tmp/x --tempo=sereno
```
`controlla.sh` non compila gli shader: dopo averli toccati si guarda l'uscita di questa prova (cercare `SHADER ERROR`).

## Che cosa manca
Prova su telefono vero e nel browser (WebGL2); ritocco dei colori quando ci saranno terreno e vegetazione veri.

## Terzo giro
Maltempo d'inverno: `squarcio` in `tavolozza.gd` apre la coltre a chiazze (azzurro pulito, orli accesi); sole meno
smorzato (0,5 invece di 0,68) e luce più calda, perché il 22 dicembre è la vista di chi apre il gioco.

## Quarto giro: la notte e il primo sguardo

**Il fattore notte, per tutti** (lo scrive `nucleo/ambiente.gd`, si legge senza chiedere al cielo):

| Valore | Quanto | Per che cosa |
|---|---|---|
| `Ambiente.notte_k` / shader `ora_notte` | 0 di giorno, 1 già alle 19 (sole 0,2 sotto) | perdere colore, stelle |
| `Ambiente.lampade_k` | 0 → 1 poco prima e dopo il tramonto | **finestre, lanterne, lampade**: si moltiplica l'energia per questo |
| `-Ambiente.alto` | 0,3 crepuscolo, 0,6 prima notte, 1 notte fonda | graduare il buio dopo le 19 |

L'esposizione di notte è 1,0–1,15 (ACES/AgX): una luce calda con energia 1–2 non brucia la calce.

- Notte: luna forte (0,72) e poco satura, riempimento basso, così si leggono le ombre e la calce stacca dai campi.
  Il riempimento è viola al crepuscolo e ardesia in piena notte.
- `tavolozza.gd` ha una riga a −0,6 (prima notte) oltre a crepuscolo (−0,3), alba rosa e sera arancio-viola.
- Pioggia: meno grigio scuro, più riempimento e un filo di diaframma in più di giorno.
- La ripresa d'arrivo sta in `camera/camera.gd` (`ARRIVO_DA`, `ARRIVO_A`): da ponente verso levante, con la nonna al
  pozzo, la masseria a sinistra, mare e cielo a destra. Si lascia al primo giro, pizzico, cammino o ricetta.
