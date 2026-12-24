# Nonna Ninetta in Godot — architettura, standard e reparti

Godot **4.8**, GDScript tipizzato, renderer **Compatibility** (WebGL2), web **senza thread**. Il gioco three.js
(`../apps/nonna-ninetta/*.js`) è il riferimento: ciò che lì funziona, qui c'è e si vede meglio. Resta online finché questo non lo eguaglia.

## 1. Regole di avvio, correzione, verifica

| Che cosa | Comando (da `godot/`) |
|---|---|
| Importare e controllare script, scene, shader | `strumenti/controlla.sh` (prima di ogni commit) |
| Prove senza schermo (GUT, `prove/unita/test_*.gd`) | `strumenti/unita.sh [test_nome]` (tutte: in 4 parti insieme, circa 2 minuti) |
| Vedere il gioco (foto, tocchi, misure) | `strumenti/prova.sh 390x844 '[{"attendi":"mondo_pronto"},{"salta":"pozzo"},{"aspetta":1},{"foto":"/tmp/x.png"},{"misure":"pozzo"}]' --densita=2 --tocco=1 --ora=0.42` |
| Giocare col motore di Safari | `node strumenti/prova-iphone.mjs --apri "xvfb-run -a /usr/lib/x86_64-linux-gnu/webkit2gtk-4.1/MiniBrowser"` (pacchetto `webkit2gtk-driver`, con `WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS=1` se si è root), oppure Actions → «Prova col motore di Safari» |
| Solo una parte | aggiungere `--senza=mare,animali,…` (nomi delle scene in `nucleo/principale.gd`) |
| Parametri | `ora stagione tempo giorno qualita(piena,leggera) calmo tocco densita vista server` (web: `?ora=0.42&…`) |
| Rifare i modelli dai GLB del gioco three.js | `node strumenti/converti.mjs [nome…]` |
| Esportare per il web | `strumenti/pubblica.sh` (reparto web) |

Correggere: riprodurre con `prova.sh` o una prova GUT, correggere la causa, rilanciare la prova che la copre. Niente prove spente.
Verificare: `controlla.sh` + `unita.sh` + foto guardate davvero (telefono 390×844, computer 1280×800) + `misure` nei tetti (§4).

## 2. Aree, cartelle e proprietari

Un thread per area; **un solo integratore** (thread «Porta il gioco su Godot») unisce, pubblica e cambia struttura e contratti.
Chi scrive dove è in [`PROPRIETA.json`](PROPRIETA.json) (controllo: `node godot/strumenti/proprieta.mjs`, già dentro `controlla.sh`).
Ciò che serve in un file altrui si chiede all'integratore; le firme pubbliche di §3 non si cambiano, si possono solo aggiungere funzioni.

| Area | Cartelle | Reparti di §5 |
|---|---|---|
| **integratore** | `nucleo/ gioco.tscn project.godot pacchi.cfg web/ addons/ strumenti/{motore,pubblica.sh,pacchi.mjs…} ../.github ../.claude ../apps` | web |
| **mondo e casa** | `mondo/ casa/` e i loro `materiali/`, `modelli/` | cielo, terra, verde, casa |
| **personaggi e animali** | `nonna/ animali/` e i loro `materiali/`, `modelli/` | nonna, vita (animali) |
| **cucina e interfaccia** | `cucina/ ui/ camera/ dati/ web/leggi*` | interfaccia, ricettario, cucina |
| **effetti, audio e voci** | `effetti/ audio/ voci/` | vita (effetti), suono |
| **prove sui dispositivi** | `strumenti/` (il resto) `prove/` | web (prove) |

`prove/unita/`, `docs/` e i file dei crediti sono di tutti. Difetti assegnati: [`DIFETTI.md`](DIFETTI.md).

I materiali: `strumenti/importa_modello.gd` li crea da `modelli/<nome>.json`; se esiste `materiali/<modello>/<materiale>.tres`
(`ShaderMaterial` o altro) usa quello. Dopo aver aggiunto un `.tres` il modello va reimportato (cancellare la sua voce in `.godot/imported/`
o toccare il `.glb`). `materiali/comuni/` vale per tutti i modelli.

## 3. Contratti

- **`Eventi`** — bus dei segnali (`nucleo/eventi.gd`): cose che succedono. Mai chiamare un altro reparto se basta un segnale.
- **`Ambiente`** — ora, sole, luna, vento, stagione, tempo, festa. Si legge ogni fotogramma. Gli stessi valori negli shader come
  `global uniform float ora_giorno, ora_crepuscolo, ora_notte; global uniform vec3 vento; global uniform float tempo_mondo;`.
- **`Preferenze`** — `qualita()`, `leggera()`, `calmo()`, `telefono`, `tocco`, `densita`; segnale `cambiate`.
- **`Gioco`** — `nonna: Nonna`, `camera: CameraNonna`, `fuori`, `dentro`, `interfaccia`, `in_cucina`. Può mancare chiunque: controllare.
- **`Pacchi`**, **`Ricettario`**, **`Suoni`**, **`Rete`** (indirizzi), **`Memoria`** (localStorage), **`Ponte`** (browser), **`Quote`** (altezze), **`Calendario`**.
- **Spazio**: metri, Y in alto, origine al pozzo, mare a sud (+Z). Gli interni stanno a `Quote.INTERNI_Y` (−200): le scene di `casa/` usano
  coordinate locali con y=0 al pavimento (la radice «Dentro» è già spostata).
- **Dentro/fuori**: `Eventi.dentro_fuori(bool)`, emesso solo dalla nonna, dietro il velo nero della porta. `principale.gd` accende e spegne
  le radici. Il sole e il cielo si spengono da soli dentro; la casa mette e toglie il suo `Environment` con `Gioco.camera.environment`.
- **Tocco nel mondo**: solo la camera ascolta `_unhandled_input`; se il dito tocca la nonna → `Eventi.nonna_toccata` e `Gioco.nonna.tocco()`.
- **Fumetto**: la nonna decide le pagine (`Eventi.battuta/discorso/discorso_finito/pensa`), l'interfaccia le disegna in `Gioco.camera.punto_fumetto()`,
  `Suoni` le legge. La bocca segue `Suoni.bocca()` se c'è voce, altrimenti le lettere.
- **Viste**: `class Vista` (`ui/vista.gd`), aperte da `Gioco.interfaccia.apri(nome, slug)`. Si costruiscono **solo** con `Pezzi` (`ui/pezzi/pezzi.gd`)
  e le varianti del tema: chi scrive una vista non sceglie mai colori o caratteri.
- **Cucina**: la vista emette `Eventi.passo_ricetta(slug, i, passo)` e mette `Gioco.in_cucina`; la nonna va nel luogo del passo (`passo.stazione`).
- **Gesti**: le clip della nonna emettono `Eventi.gesto(nome, posizione)`: effetti e suoni ascoltano. Nomi: `farina taglio secchio_giu secchio_su
  versa_acqua legna mescola vapore zappa semina soffia passo_ghiaia` (altri si aggiungono in `nonna/LEGGIMI.md`).
- **Pacchi**: nomi `base fuori nonna vita casa nitido voci` (`nitido`: ciò che in piena può arrivare a gioco aperto; `Pacchi.appena(&"nitido", …)`). In `nucleo/principale.gd` c'è chi arriva quando.

## 4. Standard di qualità (vale per tutti)

**Riferimento artistico**: Salento, calce bianca che scalda al tramonto, ombre azzurre, terra rossa, ulivi d'argento, mare turchese; casa di tufo e
volte a stella, fuoco vero. Realismo caldo, mai cartone, mai plastica. Le foto del gioco three.js sono in `/mnt/project-files/riferimenti-threejs/`: il risultato
qui dev'essere **almeno** pari e poi migliore. Un difetto visibile a occhio si corregge prima di consegnare.

- **Immagine**: tonemap e correzione colore stabili in tutte le ore; niente bianchi bruciati sulla calce, niente neri chiusi; ombre morbide e stabili (niente
  sfarfallio), contatto a terra di ogni oggetto (ombra o AO cotta); niente cuciture, bande o texture stirate a vista; nebbia leggera di profondità.
- **Animazione**: nessuno scatto fra clip (fusioni 0,25-0,5 s), piedi che non scivolano (≤ 3 cm), mani sugli oggetti (≤ 3 cm), sguardo vivo, respiro.
  Usare ciò che Godot offre: `AnimationTree`, `LookAtModifier3D`, `TwoBoneIK3D`/`FABRIK3D`, `SpringBoneSimulator3D`.
- **Interfaccia**: un sistema solo (tema), animazioni brevi con `Tween` (120-240 ms, ferme se `Preferenze.calmo()`), bersagli ≥ 44 punti, contrasto ≥ 4,5:1,
  tutto usabile da tastiera, niente testo tagliato da 320 punti in su, scorrimento col dito naturale.
- **Audio**: spazio 3D per ciò che ha un posto, riverbero in casa, la musica si abbassa quando parla la nonna, nessun clic a inizio e fine, volumi coerenti.
- **Codice**: GDScript tipizzato, `snake_case`, commenti in italiano che spiegano il perché, niente numeri magici senza unità, file sotto ~400 righe, niente
  `get_node` lunghi (`%Nome`), niente lavoro inutile in `_process` (fermi quando `not is_visible_in_tree()`). Nessuna allocazione per fotogramma nei cicli caldi.
- **Tetti** (misure con `misure`): `piena` ≤ 350.000 triangoli e ≤ 160 chiamate; `leggera` ≤ 200.000 e ≤ 110; immagini in memoria ≤ 96 MB piena, ≤ 56 MB leggera
  (si leggono con `{"memoria":25}`, voce «immagini in scena»: `immagini_mb` di `misure` ci somma i buffer di disegno, che crescono con la finestra).
  Scaricato prima di vedere la masseria: ≤ 15 MB piena, ≤ 14 MB leggera (motore ridotto compreso, in Brotli).
- **WebGL2**: niente compute, niente SDFGI/SSAO/decal/volumetrici; `GPUParticles3D` sì (senza trail e collisioni), `CPUParticles3D` per pochi pezzi; `texture` con
  alfa in WebP/PNG, non KTX2. Gli shader si compilano al primo uso: tutto ciò che compare dopo va fatto vedere una volta dietro la schermata d'attesa.
- **Vincoli del sito**: niente CDN, CSP `script-src 'self' 'wasm-unsafe-eval'` (mai `JavaScriptBridge.eval`), i `.json/.md/.csv` fuori dal pck non si servono,
  dal link pubblico `/p/<token>/` si gioca in sola lettura (`Rete.pubblico()`).
- **Contenuto**: niente dati inventati (`[DA VERIFICARE]`), niente punti, livelli o classifiche, le frasi fisse della nonna non dicono fatti sulle ricette, le risposte
  dell'IA sono segnate, il gioco funziona senza audio. Repo pubblico: solo materiali CC0/CC BY/MIT/OFL/Apache con riga in `CREDITS.md`; mai chiavi o dati personali.

## 5. Reparti: che cosa consegna ognuno

Riferimenti: sezioni di `../apps/nonna-ninetta/mondo.js` indicate (righe) e le guide della skill `.claude/skills/godot-riferimenti`
(si legge solo il file che serve).

1. **cielo** — cielo a shader con sole, luna, stelle, Via Lattea, nuvole che si muovono e si colorano; sole/luna direzionali con ombre stabili; `WorldEnvironment`
   (tonemap, nebbia, glow leggero, correzione colore per ora); pioggia vista nel cielo e umidità; stagioni; lucine di festa; lanterna. Mare con onde, profondità,
   riflesso del sole, schiuma sulla riva. (65-307, 371-390, 800-816, 940-975). Guide: rendering-pipeline, shader-basics, 3d-essentials.
2. **terra** — suolo con shader a più strati (terra rossa, erba secca, pietra, sentieri, aia), bagnato con la pioggia, foglie d'autunno; edifici con intonaco vivo, sporco
   e umido; muretti a secco; pozzo; Ape e bici; oggetti dell'aia. (114-200, 1220-1289, 1490-1582). Guide: shader-basics, 3d-essentials, godot-optimization.
3. **verde** — ulivi secolari, fichi d'india, orto, vigna, erbe, gerani: vento per specie dagli shader, LOD (modello → impostore) senza salti, campagna fino
   all'orizzonte, stagioni, ombre a terra. (1290-1489). Guide: godot-optimization, shader-basics, procedural-generation.
4. **casa** — cucina, sala, cantina: luce da finestre e porte secondo l'ora, focolare e forno accesi (fiamma, brace, luce viva), lampade, polvere nei raggi, stanze
   che si accendono e si spengono con la nonna, taglio dei muri davanti alla camera, riflessi. (71-80, 308-334, 1150-1219, 1648-1720). Guide: 3d-essentials, rendering-pipeline.
5. **nonna** — macchina a stati, percorsi, cammino a curve, porta e velo, gesti nei luoghi con oggetti in mano, saluti, sguardo, bocca, occhi, IK, tessuti; camera che la segue
   (inseguimento, orbita col dito, zoom, collisioni, parte libera dello schermo). (335-369, 541-797, 817-905, 1583-1647, 1753-1910; `nonna.js`). Guide: animation-system, state-machine, camera-system.
6. **vita** — asino, cane, gatto, galline, gallo, pulcini, rondini, farfalle, lucciole con comportamenti credibili; effetti: farina, vapore, acqua, scintille, fumo del
   camino, polvere, foglie, pioggia e schizzi. (391-540, `effetti.js`). Guide: particles-vfx, ai-navigation, animation-system, `effekseer-vfx-skill`.
7. **interfaccia** — `tema.tres`, `Pezzi`, icone, barra in alto (ora, tempo, audio, schermo intero), fumetto, pannello (foglio su telefono a tre altezze, colonna su
   tablet e computer), navigazione con indirizzo e tasto Indietro, avvisi, viste Casa, Mappa, Impostazioni; menu «Dove va la nonna». (`gioco.js`, `stile.css`). Guide: godot-ui, responsive-ui, hud-system, tween-animation, input-handling.
8. **ricettario** — `Ricettario` completo (rete, copia locale, account, CSRF), archivio con ricerca e filtri, ricetta, cucina guidata con timer e ripresa, fine, quaderno,
   proponi, chat con IA segnata. (`gioco.js` 54-300, 381-490, 539-567; `ricettario.php`, `chiedi.php`). Guide: web-services, save-load, dialogue-system.
9. **suono** — quattro canali, musica per ora e stagione, ambiente (cicale, mare, vento, fuoco, grilli, pioggia) nello spazio, effetti dei gesti, passi per terreno,
   **voce sintetica** della nonna per frasi fisse e ricette (`voci/`), volume → bocca. (`audio.js`, `dialoghi.js`). Guide: audio-system.
10. **web** — pagina HTML propria con schermata d'attesa, `ponte.js`, motore compresso, pacchi separati, tastiera del telefono, prove nel browser col cancello vero del
    sito e CSP, foto e misure automatiche, compilazione e pubblicazione da GitHub Actions. Guide: web-export, export-pipeline, mobile-development, godot-testing.

## 6. Metodo

- Ogni area parte da `origin/main` aggiornato, lavora sul proprio ramo e spinge solo quello. Su `main` scrive solo l'integratore.
- Consegna piccola e frequente: ramo, commit, cosa è verificato, cosa no, cosa serve da altri (skill `.claude/skills/ninetta-reparto`).
- L'integratore controlla l'area (`proprieta.mjs --ramo … --area …`), il profilo del motore, `controlla.sh`, `unita.sh`, il giro sul web,
  poi unisce e pubblica. Revisione da un agente diverso da chi ha scritto (`.claude/agents/ninetta-revisore.md`).
- Ogni cartella principale ha un `LEGGIMI.md` corto: come è fatta, numeri scelti, come si prova, che cosa manca.
