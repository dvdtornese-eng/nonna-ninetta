# Casa (reparto casa)

Cucina, sala e cantina. `casa.tscn` sta sotto «Dentro» (y = 0 al pavimento, mondo a y = -200).

## Come è fatta
- `casa.gd` (`class_name Casa`): monta tutto, stanze visibili, taglio, ambiente sulla camera dentro/fuori.
- `modello.gd`: modello `interni(-leggera)`, maglie ridotte, guscio diviso in tre, vino non disegnato, materiali nel nostro shader,
  arredi uniti per stanza e materiale. **Gli arredi non si possono più muovere uno per uno** (chi ha bisogno di un oggetto mobile lo chiede).
- `luci.gd` (≤ 4 accese: cucina fuoco+lampada+porta, le altre stanze lampada+finestra; niente ombre, vedi sotto), `fuoco.gd`
  (focolare, forno, faville), `aria.gd` (fasci, macchie, polvere), `lampade.gd`.
- `pulizia.gd`: dal guscio si tolgono i pezzi staccati che stanno in `SCATOLE` (oggetti rovinati dalla semplificazione);
  `dettagli*.gd` li rifanno con `forme.gd`/`cose.gd` e l'atlante `materiali/interni/dettagli.webp` (`strumenti/dettagli_tex.py`):
  due maglie per stanza, più lancette, pendolo e lampada a petrolio in sala. **Se si rifà il modello, si controllano le scatole**
  (la prova `test_casa_dettagli` dice se un oggetto non si trova più).
- `materiali/interni/`: `superficie` (taglio a retino, fuliggine, rimbalzo, riflesso finto, brace), `vista` (cortile e cielo dietro porta e finestre), effetti.

## Per gli altri reparti (`Casa.attiva`, posizioni globali)
`ancora(luogo)` (+z = davanti della nonna), `camera_di(luogo)`, `punto(&"TOCCO_…")`, `stanza_di(p)`, `stanza_aabb(stanza)`,
`varchi()`, `fuoco(&"focolare"|&"forno", 0..1)`, `stanze_visibili()`.
Luoghi: tavola focolare forno dispensa sala cantina porta_dentro tagliere. Stanze: cantina cucina sala.

Gesti di chi gioca (`mani.gd`): `punto`/`posto(&"SPIANATOIA"|&"TAGLIERE"|&"PENTOLA")` (+z = davanti della nonna),
`camera_mani(nome)` (dal lato opposto del piano), `nascondi(nome o gruppo, si)` con i gruppi panini, ciotola, tagliere, pentola.
La nonna al tavolo porta una sua spianatoia con l'impasto (oggetto suo): copre quella della casa.

- `taglio`: bordo netto; il retino c'è solo mentre un muro si apre o si chiude (0,2 s).
- `ombra.gd` ombra sotto nonna e gatto; `scalda.gd` (parte da sola, `Casa.scalda()`);
  `luci.gd` ha un chiarore davanti al viso della nonna, più forte la sera.

## Terzo giro: forno, ciotola, grana
- **Forno**: `modelli/interni-forno.glb` (`strumenti/forno.py`, bpy). Il forno vecchio non si disegna (`VECCHIO_FORNO` in `modello.gd`).
  La bocca è dove stava (`TOCCO_forno_bocca`); dietro c'è la camera vera con la brace (`bagliore` e `brace` nello shader).
  Il chiusino che copre la bocca è della nonna (`og_chiusino`): si apre con la clip «Forno».
- **Ciotola** di pomodori: `modelli/interni-oggetti.glb` (`strumenti/oggetti.py`), gruppo `ciotola` (si toglie come prima).
- **Grana** vicina di tavolo, spianatoia, tagliere, pavimenti e forno: `materiali/interni/dettaglio.webp` (`strumenti/grana.py`),
  R venature, G farina, B pietra; valori in `GRANA` (`modello.gd`).
- `strumenti/snellisci.mjs` (lo chiama `cuoci.mjs`): via la vecchia ciotola e il piatto di pasta, bottiglie in due materiali.
- Qualità leggera: di una stanza vista solo da un arco si disegnano muri e pezzi grandi (`GRANDI`).

## Numeri scelti
- Niente ombre dalle lampade: con l'ombra del fuoco si misuravano 380 000 triangoli e 138 chiamate. Il contatto è cotto nelle tessiture.
- Una maglia sola per qualità, dentro `modelli/interni*.glb`. Dopo ogni conversione dei modelli, da `godot/`:
  `node strumenti/converti.mjs interni interni-leggera && node casa/strumenti/cuoci.mjs` (serve bpy, `BPY=…`).
  Le scansioni sono ricotte nell'atlante `tex/interni-cotto*.ktx2`; botte degli agrumi intera (ridotta si sfaccetta).
- Misure della casa (1280×800, senza interfaccia/animali/verde, nonna nascosta, vista larga):
  piena cucina 73 mila triangoli e 55 chiamate, sala 31 mila/22, cantina 40 mila/18;
  leggera cucina 58 mila/40 (quarto giro), sala 22 mila/22, cantina 34 mila/18.
  Immagini della casa circa 41 MB in piena (21 sono l'atlante 4096 del guscio).

## Quarto giro
- **Porta da fuori** (`esterno.gd`, la casa lo mette sotto «Fuori» quando arriva il suo pacco): luce sommata nel vano e
  sotto l'arco del portale, chiarore sulla soglia e due lanterne; segue `lampade_k`.
  La luce puntiforme vicino alla porta è la lanterna del cielo. Le finestre accese sono di terra (`finestre.gd`).
- **Lucine** in sala (`lucine.gd`): stesse date del filo sul portale (`Ambiente.festa`), due disegni.
- **Cucina in leggera**: `snellisci.mjs` mette otto arredi nell'atlante dei cibi (`interni-cotto-leggera`): disegni della
  casa da 45 a 40 (totale della scena con la nonna 78 → 73, prova a 1280×800 senza verde, animali e interfaccia).
  Rilanciare `snellisci.mjs` da solo semplifica ancora un poco la botte: si lancia solo dopo `cuoci.mjs`.
- Tolti il piatto intagliato sul tavolo (sembrava un centrino) e le vecchie camere `CAM_GESTO`.

## Luce, stagioni, pioggia
La luce diffusa (`LuciCasa.diffusa`) non scende mai sotto il leggibile: le nuvole la ingrigiscono solo di giorno.
`vista.gdshader` legge `stagione` (0 inverno … 3 autunno), `coperto` e `piove`.

## Prove
GUT: `strumenti/unita.sh test_casa` e `test_casa_dettagli`. Foto: nel gioco con `strumenti/prova.sh`; della casa sola con
`casa/strumenti/foto.sh` (negli scatti anche `da`, `a`, `ora`, `tempo`, `stagione`, `taglio`, `senza_nonna`).

## Manca
- Le inquadrature da telefono stanno in `camera/` e `nonna/luoghi.gd`: fumetto e foglio coprono mezza stanza.
- Il chiusino della nonna a riposo copre la bocca accesa (reparto nonna).
- Verifica nel browser vero (WebGL2), su telefono vero e con il suono.
