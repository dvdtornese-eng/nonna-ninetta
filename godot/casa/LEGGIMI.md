# Casa (reparto casa)

Cucina, sala e cantina. `casa.tscn` sta sotto «Dentro» (y = 0 al pavimento, mondo a y = -200).

## Come è fatta
- `casa.gd` (`class_name Casa`): monta tutto, stanze visibili, taglio, ambiente sulla camera dentro/fuori.
- `modello.gd`: modello `interni(-leggera)`, maglie ridotte, guscio diviso in tre, vino non disegnato, materiali nel nostro shader,
  arredi uniti per stanza e materiale. **Gli arredi non si possono più muovere uno per uno** (chi ha bisogno di un oggetto mobile lo chiede).
- `luci.gd` (≤ 4 accese: cucina fuoco+lampada+porta, le altre stanze lampada+finestra; niente ombre, vedi sotto), `fuoco.gd`
  (focolare, forno, faville), `aria.gd` (fasci, macchie, polvere), `lampade.gd`.
- `materiali/interni/`: `superficie` (taglio a retino, fuliggine, rimbalzo, riflesso finto, brace), `vista` (cortile e cielo dietro porta e finestre), effetti.

## Per gli altri reparti (`Casa.attiva`, posizioni globali)
`ancora(luogo)` (+z = davanti della nonna), `camera_di(luogo)`, `punto(&"TOCCO_…")`, `stanza_di(p)`, `stanza_aabb(stanza)`,
`varchi()`, `fuoco(&"focolare"|&"forno", 0..1)`, `stanze_visibili()`.
Luoghi: tavola focolare forno dispensa sala cantina porta_dentro tagliere. Stanze: cantina cucina sala.

Gesti di chi gioca (`mani.gd`): `punto`/`posto(&"SPIANATOIA"|&"TAGLIERE"|&"PENTOLA")` (+z = davanti della nonna),
`camera_mani(nome)` (dal lato opposto del piano), `nascondi(nome o gruppo, si)` con i gruppi panini, ciotola, tagliere, pentola.
La nonna al tavolo porta una sua spianatoia con l'impasto (oggetto suo): copre quella della casa.

- `taglio`: bordo netto; il retino c'è solo mentre un muro si apre o si chiude (0,2 s).
- `forno.gd` conci e bocca accesa; `ombra.gd` ombra sotto nonna e gatto; `scalda.gd` (parte da sola, `Casa.scalda()`);
  `luci.gd` ha un chiarore davanti al viso della nonna, più forte la sera.

## Numeri scelti
- Niente ombre dalle lampade: con l'ombra del fuoco si misuravano 380 000 triangoli e 138 chiamate. Il contatto è cotto nelle tessiture.
- Una maglia sola per qualità, dentro `modelli/interni*.glb`. Dopo ogni conversione dei modelli, da `godot/`:
  `node strumenti/converti.mjs interni interni-leggera && node casa/strumenti/cuoci.mjs` (serve bpy, `BPY=…`).
  Le scansioni sono ricotte nell'atlante `tex/interni-cotto*.ktx2`; botte degli agrumi intera (ridotta si sfaccetta).
- Misure (gioco vero, 760×480, senza interfaccia/animali/verde): piena 72-136 mila triangoli, 16-93 chiamate;
  leggera al tavolo 66 mila e 40. **Il tetto di 95 mila / 60 non è rispettato** in piena quando si vedono tre stanze.

## Prove
GUT: `strumenti/unita.sh test_casa`. Foto: nel gioco vero con `strumenti/prova.sh` (le foto di `casa/strumenti/foto.sh`
escono nere dopo l'unione: da rivedere).

## Manca
- Stare nei 95 mila triangoli: spegnere meglio le stanze viste di sbieco, ridurre a parte le sole foglie della botte.
- Verifica nel browser vero (WebGL2), su telefono vero e con il suono.
