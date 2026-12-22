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

## Numeri scelti
- Niente ombre dalle lampade: con l'ombra del fuoco si misuravano 380 000 triangoli e 138 chiamate. Il contatto è cotto nelle tessiture.
- Ridurre le maglie: `GLTF_LIB=/home/claude/gltft node casa/strumenti/alleggerisci.mjs` (scrive `mesh/`), poi `strumenti/controlla.sh`.
  Ciotola e botte degli agrumi si riducono poco (le tessiture si sfaldano); le bottiglie per niente.

## Prove
`casa/strumenti/foto.sh 390x844 scatti.json [--qualita=leggera]` (formato in testa a `prova_casa.gd`). Macchina carica: una foto può chiedere 30 s.

## Manca
- Ombra di contatto sotto la nonna (la fa chi fa la nonna, o la casa se richiesto).
- Verifica nel browser vero (WebGL2), su telefono vero e con il suono.
