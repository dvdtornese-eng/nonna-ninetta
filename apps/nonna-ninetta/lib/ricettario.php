<?php
/**
 * Ricettario di Nonna Ninetta: tabelle, letture, scritture della redazione e stato personale delle ricette.
 *
 * Sta in lib/: gate.php non esegue mai i file di questa cartella da soli, li carica solo ricettario.php e chiedi.php.
 * Le tabelle hanno il prefisso nn_ e nascono da sole (CREATE TABLE IF NOT EXISTS), come quelle degli altri moduli:
 * nessuna migrazione numerata in db.php, niente tocca le tabelle esistenti. Per toglierle: DROP TABLE nn_* (vedi
 * docs/nonna-ninetta/06_ARCHITETTURA_E_DATABASE.md, «Ritorno indietro»).
 *
 * Chi può fare cosa (decisione del dossier, 4.9): leggono tutti le ricette pubblicate (anche dal link pubblico);
 * scrive, revisiona e pubblica solo l'amministratore; lo stato personale (preferite, salvate, cronologia) lo vede e lo
 * cambia solo il suo proprietario.
 */
declare(strict_types=1);
require_once TORNIL_PRIVATO . '/db.php';

const NN_STATI = ['bozza', 'revisione', 'pubblicata', 'archiviata'];
const NN_CLASSI = ['tradizionale', 'variante', 'moderna'];
const NN_STAGIONI = ['primavera', 'estate', 'autunno', 'inverno'];
const NN_STATI_UTENTE = ['preferita', 'salvata', 'vista', 'preparata'];
const NN_TIPI_FONTE = ['libro', 'sito', 'articolo', 'ente', 'altro'];
const NN_TIPI_MEDIA = ['foto', 'schema', 'mappa'];
const NN_LUOGHI = ['tavola', 'focolare', 'forno', 'orto', 'pozzo', 'belvedere', 'sala', 'cantina'];
const NN_AZIONI = ['wait', 'water', 'pick', 'cut', 'plate', 'pour', 'stir', 'knead', 'roll', 'shape', 'fry', 'taste', 'oven', 'cheer', 'sprinkle'];
const NN_MEDIA_MAX = 8 * 1024 * 1024;   // 8 MB per immagine
const NN_MIME_MEDIA = ['image/jpeg' => 'jpg', 'image/png' => 'png', 'image/webp' => 'webp'];
const NN_MEDIA_MAX_PIXEL = 24_000_000;  // oltre i 24 milioni di pixel (circa 5500×4400) l'immagine non si accetta
const NN_MINIATURA_MAX_PIXEL = 12_000_000; // oltre i 12 milioni di pixel GD non apre l'immagine per la miniatura: si serve l'originale

/**
 * La tabella delle scoperte (storie, oggetti, feste e territori trovati da chi gioca). Una sola definizione, usata dal
 * database nuovo e dalla correzione una tantum dei database già in uso: così il risultato è lo stesso.
 */
const NN_SQL_SCOPERTE = <<<'SQL'
    nn_scoperte (
        utente_id INTEGER NOT NULL REFERENCES utenti(id) ON DELETE CASCADE,
        tipo      TEXT NOT NULL CHECK (tipo IN ('storia','oggetto','festa','territorio')),
        chiave    TEXT NOT NULL,
        creato    TEXT NOT NULL DEFAULT (datetime('now')),
        PRIMARY KEY (utente_id, tipo, chiave)
    )
    SQL;

/* ------------------------------------------------------------------ tabelle */

function nn_tabelle(): void
{
    static $fatto = false;
    if ($fatto) return;
    $fatto = true;
    db()->exec(<<<'SQL'
        CREATE TABLE IF NOT EXISTS nn_categorie (
            slug   TEXT PRIMARY KEY,
            nome   TEXT NOT NULL,
            ordine INTEGER NOT NULL DEFAULT 0
        );
        CREATE TABLE IF NOT EXISTS nn_ricette (
            id               INTEGER PRIMARY KEY,
            slug             TEXT NOT NULL UNIQUE,
            titolo           TEXT NOT NULL,
            titolo_dialetto  TEXT,
            descrizione      TEXT NOT NULL DEFAULT '',
            storia           TEXT NOT NULL DEFAULT '',
            origine          TEXT NOT NULL DEFAULT '',
            categoria        TEXT REFERENCES nn_categorie(slug),
            classificazione  TEXT NOT NULL DEFAULT 'tradizionale' CHECK (classificazione IN ('tradizionale','variante','moderna')),
            porzioni         INTEGER NOT NULL DEFAULT 4 CHECK (porzioni > 0),
            unita_porzioni   TEXT NOT NULL DEFAULT 'persone',
            tempo_preparazione INTEGER,
            tempo_cottura    INTEGER,
            tempo_attesa     INTEGER,
            difficolta       INTEGER NOT NULL DEFAULT 1 CHECK (difficolta BETWEEN 1 AND 3),
            stagioni         TEXT NOT NULL DEFAULT '[]',
            festivita        TEXT NOT NULL DEFAULT '[]',
            temperature      TEXT NOT NULL DEFAULT '[]',
            utensili         TEXT NOT NULL DEFAULT '[]',
            tecniche         TEXT NOT NULL DEFAULT '[]',
            consigli         TEXT NOT NULL DEFAULT '',
            passi            TEXT NOT NULL DEFAULT '[]',
            frase_inizio     TEXT NOT NULL DEFAULT '',
            frase_fine       TEXT NOT NULL DEFAULT '',
            colori           TEXT NOT NULL DEFAULT '[]',
            allergeni        TEXT,
            nutrizione       TEXT,
            immagine_id      INTEGER,
            stato            TEXT NOT NULL DEFAULT 'bozza' CHECK (stato IN ('bozza','revisione','pubblicata','archiviata')),
            verifica         TEXT NOT NULL DEFAULT '',
            autore_id        INTEGER REFERENCES utenti(id) ON DELETE SET NULL,
            approvato_da     INTEGER REFERENCES utenti(id) ON DELETE SET NULL,
            pubblicata_il    TEXT,
            creato           TEXT NOT NULL DEFAULT (datetime('now')),
            aggiornato       TEXT NOT NULL DEFAULT (datetime('now'))
        );
        CREATE INDEX IF NOT EXISTS nn_ricette_stato ON nn_ricette (stato, categoria);
        CREATE TABLE IF NOT EXISTS nn_ingredienti (
            id            INTEGER PRIMARY KEY,
            slug          TEXT NOT NULL UNIQUE,
            nome          TEXT NOT NULL,
            nomi_locali   TEXT NOT NULL DEFAULT '[]',
            alias         TEXT NOT NULL DEFAULT '[]',
            descrizione   TEXT NOT NULL DEFAULT '',
            stagionalita  TEXT NOT NULL DEFAULT '[]',
            provenienza   TEXT NOT NULL DEFAULT '',
            caratteristiche TEXT NOT NULL DEFAULT '',
            sostituzioni  TEXT NOT NULL DEFAULT '',
            aggiornato    TEXT NOT NULL DEFAULT (datetime('now'))
        );
        CREATE TABLE IF NOT EXISTS nn_ricetta_ingredienti (
            ricetta_id     INTEGER NOT NULL REFERENCES nn_ricette(id) ON DELETE CASCADE,
            ordine         INTEGER NOT NULL,
            ingrediente_id INTEGER NOT NULL REFERENCES nn_ingredienti(id),
            quantita       REAL,
            unita          TEXT NOT NULL DEFAULT '',
            nota           TEXT NOT NULL DEFAULT '',
            facoltativo    INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (ricetta_id, ordine)
        );
        CREATE INDEX IF NOT EXISTS nn_ri_ingrediente ON nn_ricetta_ingredienti (ingrediente_id);
        CREATE TABLE IF NOT EXISTS nn_territori (
            id          INTEGER PRIMARY KEY,
            slug        TEXT NOT NULL UNIQUE,
            regione     TEXT NOT NULL DEFAULT 'Puglia',
            provincia   TEXT,
            comune      TEXT,
            localita    TEXT,
            descrizione TEXT NOT NULL DEFAULT '',
            lat         REAL,
            lon         REAL
        );
        CREATE TABLE IF NOT EXISTS nn_ricetta_territori (
            ricetta_id   INTEGER NOT NULL REFERENCES nn_ricette(id) ON DELETE CASCADE,
            territorio_id INTEGER NOT NULL REFERENCES nn_territori(id),
            legame       TEXT NOT NULL DEFAULT 'diffusione' CHECK (legame IN ('origine','origine attribuita','diffusione')),
            nota         TEXT NOT NULL DEFAULT '',
            PRIMARY KEY (ricetta_id, territorio_id)
        );
        CREATE TABLE IF NOT EXISTS nn_varianti (
            id            INTEGER PRIMARY KEY,
            ricetta_id    INTEGER NOT NULL REFERENCES nn_ricette(id) ON DELETE CASCADE,
            territorio_id INTEGER REFERENCES nn_territori(id),
            nome          TEXT NOT NULL,
            descrizione   TEXT NOT NULL DEFAULT '',
            differenze    TEXT NOT NULL DEFAULT '',
            verifica      TEXT NOT NULL DEFAULT 'da verificare',
            stato         TEXT NOT NULL DEFAULT 'bozza' CHECK (stato IN ('bozza','revisione','pubblicata','archiviata'))
        );
        CREATE TABLE IF NOT EXISTS nn_fonti (
            id           INTEGER PRIMARY KEY,
            chiave       TEXT NOT NULL UNIQUE,
            tipo         TEXT NOT NULL DEFAULT 'sito' CHECK (tipo IN ('libro','sito','articolo','ente','altro')),
            titolo       TEXT NOT NULL,
            autore       TEXT NOT NULL DEFAULT '',
            ente         TEXT NOT NULL DEFAULT '',
            editore      TEXT NOT NULL DEFAULT '',
            pubblicata   TEXT NOT NULL DEFAULT '',
            url          TEXT NOT NULL DEFAULT '',
            riferimento  TEXT NOT NULL DEFAULT '',
            consultata   TEXT NOT NULL DEFAULT '',
            note         TEXT NOT NULL DEFAULT ''
        );
        CREATE TABLE IF NOT EXISTS nn_ricetta_fonti (
            ricetta_id INTEGER NOT NULL REFERENCES nn_ricette(id) ON DELETE CASCADE,
            fonte_id   INTEGER NOT NULL REFERENCES nn_fonti(id),
            supporta   TEXT NOT NULL DEFAULT '',
            PRIMARY KEY (ricetta_id, fonte_id)
        );
        CREATE TABLE IF NOT EXISTS nn_variante_fonti (
            variante_id INTEGER NOT NULL REFERENCES nn_varianti(id) ON DELETE CASCADE,
            fonte_id    INTEGER NOT NULL REFERENCES nn_fonti(id),
            supporta    TEXT NOT NULL DEFAULT '',
            PRIMARY KEY (variante_id, fonte_id)
        );
        CREATE TABLE IF NOT EXISTS nn_media (
            id          INTEGER PRIMARY KEY,
            tipo        TEXT NOT NULL CHECK (tipo IN ('foto','schema','mappa')),
            archivio    TEXT NOT NULL UNIQUE,
            mime        TEXT NOT NULL,
            titolo      TEXT NOT NULL DEFAULT '',
            didascalia  TEXT NOT NULL DEFAULT '',
            alt         TEXT NOT NULL DEFAULT '',
            licenza     TEXT NOT NULL,
            attribuzione TEXT NOT NULL,
            entita      TEXT NOT NULL CHECK (entita IN ('ricetta','ingrediente','territorio')),
            entita_id   INTEGER NOT NULL,
            autore_id   INTEGER REFERENCES utenti(id) ON DELETE SET NULL,
            creato      TEXT NOT NULL DEFAULT (datetime('now'))
        );
        CREATE INDEX IF NOT EXISTS nn_media_entita ON nn_media (entita, entita_id);
        CREATE TABLE IF NOT EXISTS nn_revisioni (
            id        INTEGER PRIMARY KEY,
            entita    TEXT NOT NULL,
            entita_id INTEGER NOT NULL,
            dati      TEXT NOT NULL,
            nota      TEXT NOT NULL DEFAULT '',
            autore_id INTEGER REFERENCES utenti(id) ON DELETE SET NULL,
            creato    TEXT NOT NULL DEFAULT (datetime('now'))
        );
        CREATE INDEX IF NOT EXISTS nn_revisioni_entita ON nn_revisioni (entita, entita_id, id);
        CREATE TABLE IF NOT EXISTS nn_stato_utente (
            utente_id  INTEGER NOT NULL REFERENCES utenti(id) ON DELETE CASCADE,
            ricetta_id INTEGER NOT NULL REFERENCES nn_ricette(id) ON DELETE CASCADE,
            stato      TEXT NOT NULL CHECK (stato IN ('preferita','salvata','vista','preparata')),
            creato     TEXT NOT NULL DEFAULT (datetime('now')),
            aggiornato TEXT NOT NULL DEFAULT (datetime('now')),
            PRIMARY KEY (utente_id, ricetta_id, stato)
        );
        CREATE TABLE IF NOT EXISTS nn_preparazioni (
            id         INTEGER PRIMARY KEY,
            utente_id  INTEGER NOT NULL REFERENCES utenti(id) ON DELETE CASCADE,
            ricetta_id INTEGER NOT NULL REFERENCES nn_ricette(id) ON DELETE CASCADE,
            porzioni   INTEGER,
            quando     TEXT NOT NULL DEFAULT (datetime('now'))
        );
        CREATE INDEX IF NOT EXISTS nn_preparazioni_utente ON nn_preparazioni (utente_id, quando);
    SQL);
    db()->exec('CREATE TABLE IF NOT EXISTS ' . NN_SQL_SCOPERTE);
    nn_correggi_scoperte();
    nn_semina();
    nn_semina_aggiunte();
    nn_semina_salento_2();
    nn_semina_artusi();
    nn_correggi_artusi();
    nn_correggi_salento_2();
    nn_avvisi_uova_crude();
    nn_pubblica_lotti();
    nn_semina_classici();   // prima delle foto: una foto aggiunta per un classico deve trovarlo
    nn_semina_foto_piatti();
    nn_testi_gioco();
    nn_solo_ricette_libere();
    nn_foto_classici();
    nn_attese_scritte();
}

/**
 * Esegue $f in una transazione che prende subito il blocco di scrittura (BEGIN IMMEDIATE). Serve alle funzioni «una
 * tantum» (semine e correzioni): dopo una pubblicazione due richieste simultanee le trovano entrambe da fare; con una
 * transazione normale la seconda scopre il blocco solo alla prima scrittura e salta fuori SQLITE_BUSY (errore 500).
 * Così la seconda aspetta (fino a 15 secondi) e poi, riletta la marca dentro $f, non trova più niente da fare.
 * Se una transazione è già aperta (la redazione che salva) $f gira dentro quella, che resta di chi l'ha aperta.
 */
function nn_scrittura_esclusiva(callable $f): void
{
    // PDO::inTransaction() non vede un BEGIN dato con exec() (PHP 8.3, pdo_sqlite): la transazione nostra si segna a parte,
    // altrimenti un errore dentro $f non la annullerebbe e la richiesta continuerebbe dentro una transazione aperta.
    static $dentro = false;
    $pdo = db();
    if ($dentro || $pdo->inTransaction()) { $f(); return; }
    $attesa = (int) $pdo->query('PRAGMA busy_timeout')->fetchColumn();
    $pdo->exec('PRAGMA busy_timeout = 15000');
    try {
        $pdo->exec('BEGIN IMMEDIATE');
    } finally {
        $pdo->exec('PRAGMA busy_timeout = ' . $attesa);
    }
    $dentro = true;
    try {
        $f();
        $pdo->exec('COMMIT');
    } catch (Throwable $e) {
        try { $pdo->exec('ROLLBACK'); } catch (Throwable) { /* già annullata da SQLite */ }
        throw $e;
    } finally {
        $dentro = false;
    }
}

/** Il valore di una marca in nn_meta, o null se non c'è (la tabella nn_meta nasce al bisogno). */
function nn_marca(string $chiave): ?string
{
    db()->exec('CREATE TABLE IF NOT EXISTS nn_meta (chiave TEXT PRIMARY KEY, valore TEXT NOT NULL)');
    $r = db_uno('SELECT valore FROM nn_meta WHERE chiave = ?', [$chiave]);
    return $r ? (string) $r['valore'] : null;
}

/** Marca della correzione di nn_scoperte (16/12): la tabella accetta anche il tipo «territorio». */
const NN_CORREZIONE_SCOPERTE = '1';

/**
 * Le prime tabelle nn_scoperte avevano CHECK (tipo IN ('storia','oggetto','festa')): le scoperte di territorio che il
 * gioco manda venivano scartate in silenzio da INSERT OR IGNORE. SQLite non cambia un CHECK sul posto: la tabella si
 * rifà (la vecchia prende un altro nome, la nuova nasce con la stessa definizione dei database nuovi, i dati si copiano,
 * la vecchia si toglie). Una volta sola (nn_meta.correzione_scoperte), in una transazione: o tutto o niente.
 * Se la tabella ha già il CHECK giusto (database nuovo) si segna soltanto la marca.
 */
function nn_correggi_scoperte(): void
{
    if (nn_marca('correzione_scoperte') === NN_CORREZIONE_SCOPERTE) return;
    nn_scrittura_esclusiva(function () {
        if (nn_marca('correzione_scoperte') === NN_CORREZIONE_SCOPERTE) return;
        $sql = (string) (db_uno("SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'nn_scoperte'")['sql'] ?? '');
        if ($sql !== '' && !str_contains($sql, "'territorio'")) {
            $pdo = db();
            // un resto di una prova interrotta non può esserci (la transazione lo avrebbe annullato), ma non costa controllare
            $pdo->exec('DROP TABLE IF EXISTS nn_scoperte_vecchia');
            $pdo->exec('ALTER TABLE nn_scoperte RENAME TO nn_scoperte_vecchia');
            $pdo->exec('CREATE TABLE ' . NN_SQL_SCOPERTE);
            $pdo->exec('INSERT INTO nn_scoperte (utente_id, tipo, chiave, creato) SELECT utente_id, tipo, chiave, creato FROM nn_scoperte_vecchia');
            $pdo->exec('DROP TABLE nn_scoperte_vecchia');
        }
        db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['correzione_scoperte', NN_CORREZIONE_SCOPERTE]);
    });
}

/** Prima volta: categorie, fonti, territori, ingredienti e ricette iniziali (lib/semi.php). Non riscrive mai ciò che c'è. */
function nn_semina(): void
{
    if (db_uno('SELECT 1 FROM nn_categorie LIMIT 1')) return;
    nn_scrittura_esclusiva(function () {
        if (db_uno('SELECT 1 FROM nn_categorie LIMIT 1')) return;   // riletto dentro il blocco: un'altra richiesta può averla fatta
        $semi = require __DIR__ . '/semi.php';
        foreach ($semi['categorie'] as $i => [$slug, $nome]) {
            db_esegui('INSERT INTO nn_categorie (slug, nome, ordine) VALUES (?, ?, ?)', [$slug, $nome, $i]);
        }
        foreach ($semi['fonti'] as $f) nn_salva_fonte($f, null);
        foreach ($semi['territori'] as $t) nn_salva_territorio($t, null);
        foreach ($semi['ingredienti'] as $g) nn_salva_ingrediente($g, null);
        foreach ($semi['ricette'] as $r) {
            $id = nn_salva_ricetta($r, null, 'Ricetta iniziale (lib/semi.php)');
            db_esegui("UPDATE nn_ricette SET stato = ?, pubblicata_il = CASE WHEN ? = 'pubblicata' THEN datetime('now') END WHERE id = ?",
                [$r['stato'], $r['stato'], $id]);
        }
    });
}


/**
 * Ricette aggiunte dopo la prima semina (lib/semi-salento.php). Entra solo ciò che manca: una ricetta, fonte,
 * territorio o categoria con lo stesso slug o la stessa chiave resta com'è, così le modifiche della redazione
 * non vengono mai riscritte. Gira una volta per versione del file (nn_meta.semi_salento).
 */
const NN_SEMI_SALENTO = '2026-12-06a';
function nn_semina_aggiunte(): void
{
    if (nn_marca('semi_salento') === NN_SEMI_SALENTO) return;
    nn_scrittura_esclusiva(function () {
        if (nn_marca('semi_salento') === NN_SEMI_SALENTO) return;   // riletta dentro il blocco
        $semi = require __DIR__ . '/semi-salento.php';
        $ordine = (int) (db_uno('SELECT COALESCE(MAX(ordine), 0) AS m FROM nn_categorie')['m'] ?? 0);
        foreach ($semi['categorie'] as [$slug, $nome]) {
            if (!db_uno('SELECT 1 FROM nn_categorie WHERE slug = ?', [$slug])) db_esegui('INSERT INTO nn_categorie (slug, nome, ordine) VALUES (?, ?, ?)', [$slug, $nome, ++$ordine]);
        }
        foreach ($semi['fonti'] as $f) if (!db_uno('SELECT 1 FROM nn_fonti WHERE chiave = ?', [$f['chiave']])) nn_salva_fonte($f, null);
        foreach ($semi['territori'] as $t) if (!db_uno('SELECT 1 FROM nn_territori WHERE slug = ?', [$t['slug']])) nn_salva_territorio($t, null);
        foreach ($semi['ricette'] as $r) {
            if (db_uno('SELECT 1 FROM nn_ricette WHERE slug = ?', [$r['slug']])) continue;
            $id = nn_salva_ricetta($r, null, 'Ricetta aggiunta (lib/semi-salento.php)');
            db_esegui("UPDATE nn_ricette SET stato = ?, pubblicata_il = CASE WHEN ? = 'pubblicata' THEN datetime('now') END WHERE id = ?",
                [$r['stato'], $r['stato'], $id]);
        }
        db_esegui("INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES ('semi_salento', ?)", [NN_SEMI_SALENTO]);
    });
}

/**
 * Un lotto di ricette aggiunte dopo la semina (blocco B8): un file con le schede, tutte in «revisione».
 * Entra solo ciò che manca (per slug o chiave): nulla di ciò che la redazione ha scritto viene toccato.
 * Il marcatore (nn_meta, chiave $chiave) fa girare ogni lotto una volta sola per versione del file.
 */
function nn_semina_lotto(string $file, string $chiave, string $marca): void
{
    if (nn_marca($chiave) === $marca) return;
    nn_scrittura_esclusiva(function () use ($file, $chiave, $marca) {
        if (nn_marca($chiave) === $marca) return;   // riletta dentro il blocco
        $semi = require __DIR__ . '/' . $file;
        $ordine = (int) (db_uno('SELECT COALESCE(MAX(ordine), 0) AS m FROM nn_categorie')['m'] ?? 0);
        foreach ($semi['categorie'] as [$slug, $nome]) {
            if (!db_uno('SELECT 1 FROM nn_categorie WHERE slug = ?', [$slug])) db_esegui('INSERT INTO nn_categorie (slug, nome, ordine) VALUES (?, ?, ?)', [$slug, $nome, ++$ordine]);
        }
        foreach ($semi['fonti'] as $f) if (!db_uno('SELECT 1 FROM nn_fonti WHERE chiave = ?', [$f['chiave']])) nn_salva_fonte($f, null);
        foreach ($semi['territori'] as $t) if (!db_uno('SELECT 1 FROM nn_territori WHERE slug = ?', [$t['slug']])) nn_salva_territorio($t, null);
        foreach ($semi['ricette'] as $r) {
            if (db_uno('SELECT 1 FROM nn_ricette WHERE slug = ?', [$r['slug']])) continue;
            $id = nn_salva_ricetta($r, null, 'Ricetta aggiunta (lib/' . $file . ')');
            // lo stato resta quello scritto nel file («revisione»): la pubblicazione dei lotti sta in nn_pubblica_lotti()
            db_esegui("UPDATE nn_ricette SET stato = ?, pubblicata_il = CASE WHEN ? = 'pubblicata' THEN datetime('now') END WHERE id = ?",
                [$r['stato'], $r['stato'], $id]);
        }
        db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', [$chiave, $marca]);
    });
}

/**
 * Foto dei piatti (B6.6, D-96): una foto per ricetta, solo per il piatto esatto (lib/foto-piatti.php). Ogni foto va
 * nella cartella dei media con la sua riga in nn_media (licenza e attribuzione sempre presenti) e diventa la foto
 * principale se la ricetta non ne ha una. Il marcatore (nn_meta, chiave foto_piatti) la fa girare una volta per versione:
 * ogni volta aggiunge solo le foto dei giri nuovi (campo «giro», 1 se manca), così quelle tolte dalla redazione non tornano.
 */
const NN_VERSIONE_FOTO_PIATTI = '8';

function nn_semina_foto_piatti(): void
{
    if (nn_marca('foto_piatti') === NN_VERSIONE_FOTO_PIATTI) return;
    try {
        nn_scrittura_esclusiva(function () {
            if (nn_marca('foto_piatti') === NN_VERSIONE_FOTO_PIATTI) return;   // riletta dentro il blocco
            $pdo = db();
            $fatto = (int) nn_marca('foto_piatti');
            foreach (require __DIR__ . '/foto-piatti.php' as $f) {
                if (($f['giro'] ?? 1) <= $fatto) continue;
                $ricetta = db_uno('SELECT id, titolo, immagine_id FROM nn_ricette WHERE slug = ?', [$f['ricetta']]);
                if (!$ricetta) { error_log('Foto dei piatti: ricetta assente, ' . $f['ricetta']); continue; }
                $nome = 'piatto-' . $f['file'];
                if (db_uno('SELECT 1 FROM nn_media WHERE archivio = ?', [$nome])) continue;
                db_esegui('INSERT INTO nn_media (tipo, archivio, mime, titolo, didascalia, alt, licenza, attribuzione, entita, entita_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
                    ['foto', $nome, 'image/webp', $f['titolo'] ?? $ricetta['titolo'], $f['didascalia'] ?? $ricetta['titolo'], $f['alt'] ?? $ricetta['titolo'],
                     $f['licenza'], $f['attribuzione'], 'ricetta', $ricetta['id']]);
                $id = (int) $pdo->lastInsertId();
                // la copia viene dopo la riga: se fallisce, il rollback toglie anche la riga
                if (!copy(__DIR__ . '/../foto-piatti/' . $f['file'], nn_cartella_media() . '/' . $nome)) throw new RuntimeException('copia non riuscita: ' . $f['file']);
                // l'immagine generata (giri 4-8) prende il posto della foto vera messa qui dal gioco, non di una caricata dalla redazione
                $da_cambiare = $ricetta['immagine_id'] === null || (str_starts_with($nome, 'piatto-ia')
                    && db_uno("SELECT 1 FROM nn_media WHERE id = ? AND archivio LIKE 'piatto-%'", [$ricetta['immagine_id']]));
                if ($da_cambiare) db_esegui('UPDATE nn_ricette SET immagine_id = ? WHERE id = ?', [$id, $ricetta['id']]);
            }
            db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['foto_piatti', NN_VERSIONE_FOTO_PIATTI]);
        });
    } catch (Throwable $e) {
        // una foto mancante non deve fermare il ricettario: la transazione è annullata, si riprova alla richiesta successiva
        error_log('Foto dei piatti non salvate: ' . $e->getMessage());
    }
}

/** Secondo lotto (B8, lib/semi-salento-2.php): 25 schede di Salentonline.it. */
const NN_SEMI_SALENTO_2 = '2026-12-15a';
function nn_semina_salento_2(): void
{
    nn_semina_lotto('semi-salento-2.php', 'semi_salento_2', NN_SEMI_SALENTO_2);
}

/** Lotti 2-4 (B8): 75 ricette da «La scienza in cucina» di Artusi, 25ª ed. 1922 (lib/semi-artusi-aiuti.php). */
const NN_SEMI_ARTUSI = '2026-12-16a';
function nn_semina_artusi(): void
{
    nn_semina_lotto('semi-artusi-primi.php', 'semi_artusi_primi', NN_SEMI_ARTUSI);
    nn_semina_lotto('semi-artusi-secondi.php', 'semi_artusi_secondi', NN_SEMI_ARTUSI);
    nn_semina_lotto('semi-artusi-dolci.php', 'semi_artusi_dolci', NN_SEMI_ARTUSI);
}

/* ----------------------------------------- correzione una tantum dei lotti Artusi */

/** Marca della correzione sul database esistente (16/12, PR #172). Cambiarla la rifa una volta. */
const NN_CORREZIONE_ARTUSI = '2026-12-16b';

/**
 * Il caricatore non riscrive le ricette già presenti (salta gli slug esistenti), quindi le tre correzioni
 * del 16/12 si applicano qui. Ogni voce scatta solo se il testo è ancora quello del seme e la ricetta è
 * in «revisione»: se la redazione l'ha già cambiato, non si tocca. L'esito va in nn_meta.
 */
function nn_correggi_artusi(): void
{
    if (nn_marca('correzione_artusi') === NN_CORREZIONE_ARTUSI) return;
    nn_scrittura_esclusiva(function () {
        if (nn_marca('correzione_artusi') === NN_CORREZIONE_ARTUSI) return;   // riletta dentro il blocco
        $esito = [
            'torta-di-ricotta' => nn_corr_torta_ricotta(),
            'torta-di-zucca-gialla' => nn_corr_torta_zucca(),
            'scaloppine-alla-livornese' => nn_corr_scaloppine(),
        ];
        db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['correzione_artusi_esito', nn_json($esito)]);
        db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['correzione_artusi', NN_CORREZIONE_ARTUSI]);
    });
}

/** Cambia un campo solo se vale ancora il testo del seme. Ritorna 'ok', 'gia' (già nuovo) o 'saltato'. */
function nn_corr_campo(mixed &$contenitore, string $campo, string $vecchio, string $nuovo): string
{
    $attuale = (string) ($contenitore[$campo] ?? '');
    if ($attuale === $vecchio) {
        $contenitore[$campo] = $nuovo;
        return 'ok';
    }
    return $attuale === $nuovo ? 'gia' : 'saltato';
}

/** La ricetta, se esiste ed è ancora in revisione; altrimenti null (non si tocca nulla). */
function nn_corr_ricetta(string $slug): ?array
{
    $r = db_uno('SELECT id, stato, passi, verifica FROM nn_ricette WHERE slug = ?', [$slug]);
    return $r && $r['stato'] === 'revisione' ? $r : null;
}

/** Torta di ricotta (639): il composto ha il procedimento del libro (663) e la verifica non dice più «va completato». */
function nn_corr_torta_ricotta(): array|string
{
    $r = nn_corr_ricetta('torta-di-ricotta');
    if (!$r) return 'assente o non in revisione';
    $passi = nn_dec($r['passi']) ?? [];
    if (!isset($passi[0])) return 'passi diversi dal seme';
    $campi = ['verifica' => (string) $r['verifica']];
    $esito = [
        'testo' => nn_corr_campo($passi[0], 'testo',
            'Prepara il composto come per il Budino di ricotta del libro (ricetta 663). Prima pesta le mandorle con una chiara d\'uovo e passale al setaccio.',
            'Pesta le mandorle con una chiara d\'uovo e passale al setaccio. Passa la ricotta allo staccio se è dura o a grumi e mescolala con le mandorle. Aggiungi lo zucchero e le uova frullate a parte.'),
        'nota' => nn_corr_campo($passi[0], 'nota',
            '[DA VERIFICARE] il procedimento del composto è nella ricetta 663, non qui.', ''),
        'verifica' => nn_corr_campo($campi, 'verifica',
            'Fonte: Artusi, La scienza in cucina (25ª ed., 1922), ricetta n. 639, dal testo digitale Project Gutenberg (ebook 59047), letto il 16/12/2026. Testo riscritto, dosi del libro. Porzioni provvisorie se il libro non le dà. Revisione della redazione da fare. Il libro dice di preparare il composto come il Budino di ricotta (ricetta 663) e di usare la pasta matta (ricetta 153): quelle ricette non sono in questa scheda, quindi il procedimento del composto e le dosi della pasta vanno completati [DA VERIFICARE].',
            'Fonte: Artusi, La scienza in cucina (25ª ed., 1922), ricetta n. 639, dal testo digitale Project Gutenberg (ebook 59047), letto il 16/12/2026. Testo riscritto, dosi del libro. Porzioni provvisorie se il libro non le dà. Revisione della redazione da fare. Il procedimento del composto viene dal Budino di ricotta (ricetta 663 del libro) ed è ora riportato nella scheda. Il libro dà la pasta matta (ricetta 153) solo come «farina, acqua e sale in proporzione»: dosi non date [DA VERIFICARE].'),
    ];
    if (in_array('ok', $esito, true)) {
        db_esegui('UPDATE nn_ricette SET passi = ?, verifica = ? WHERE id = ?', [nn_json($passi), $campi['verifica'], $r['id']]);
    }
    return $esito;
}

/** Torta di zucca (640): il rimando «come la Torta di ricotta» è del libro, quindi il marcatore esce. */
function nn_corr_torta_zucca(): string
{
    $r = nn_corr_ricetta('torta-di-zucca-gialla');
    if (!$r) return 'assente o non in revisione';
    $passi = nn_dec($r['passi']) ?? [];
    if (!isset($passi[4])) return 'passi diversi dal seme';
    $esito = nn_corr_campo($passi[4], 'nota', '[DA VERIFICARE] vedi ricetta 639.', '');
    if ($esito === 'ok') db_esegui('UPDATE nn_ricette SET passi = ? WHERE id = ?', [nn_json($passi), $r['id']]);
    return $esito;
}

/** Scaloppine (302): la nota della braciola dice quello che il libro scrive davvero («di carne grossa»). */
function nn_corr_scaloppine(): string
{
    $r = nn_corr_ricetta('scaloppine-alla-livornese');
    if (!$r) return 'assente o non in revisione';
    $vecchia = 'Il libro non dà il tipo di carne né il peso. [DA VERIFICARE]';
    $nuova = 'Il libro dice solo «di carne grossa»: il peso non è dato. [DA VERIFICARE]';
    if (db_esegui('UPDATE nn_ricetta_ingredienti SET nota = ? WHERE ricetta_id = ? AND nota = ?', [$nuova, $r['id'], $vecchia]) > 0) return 'ok';
    return db_uno('SELECT 1 FROM nn_ricetta_ingredienti WHERE ricetta_id = ? AND nota = ?', [$r['id'], $nuova]) ? 'gia' : 'saltato';
}

/* ------------------------------------------------------------------ aiuti */

function nn_json(mixed $v): string
{
    return json_encode($v, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
}

function nn_dec(?string $s): mixed
{
    if ($s === null || $s === '') return null;
    return json_decode($s, true);
}

/** Testo pulito dai caratteri di controllo e tagliato a $max caratteri. */
function nn_testo(mixed $v, int $max = 2000): string
{
    $s = preg_replace('/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/u', '', is_scalar($v) ? (string) $v : '') ?? '';
    return mb_substr(trim($s), 0, $max);
}

function nn_slug(string $s): string
{
    $s = mb_strtolower($s);
    $s = strtr($s, ['à' => 'a', 'è' => 'e', 'é' => 'e', 'ì' => 'i', 'ò' => 'o', 'ù' => 'u', "'" => '-', '’' => '-']);
    $s = preg_replace('/[^a-z0-9]+/', '-', $s) ?? '';
    return trim($s, '-') ?: 'voce';
}

/** Lista di stringhe brevi da un valore qualsiasi (array o testo separato da virgole o a capo). */
function nn_lista(mixed $v, int $max = 40, int $lung = 200): array
{
    if (is_string($v)) $v = preg_split('/[\n,]+/', $v) ?: [];
    if (!is_array($v)) return [];
    $out = [];
    foreach ($v as $x) {
        $t = nn_testo($x, $lung);
        if ($t !== '') $out[] = $t;
        if (count($out) >= $max) break;
    }
    return $out;
}

function nn_int(mixed $v, ?int $min = null, ?int $max = null): ?int
{
    if ($v === null || $v === '' || !is_numeric($v)) return null;
    $n = (int) $v;
    if ($min !== null) $n = max($min, $n);
    if ($max !== null) $n = min($max, $n);
    return $n;
}

class ErroreRicettario extends RuntimeException {}

function nn_errore(string $msg): never
{
    throw new ErroreRicettario($msg);
}

function nn_e_redazione(?array $u): bool
{
    return $u !== null && ($u['ruolo'] ?? '') === 'amministratore';
}

function nn_revisione(string $entita, int $id, array $dati, ?array $u, string $nota = ''): void
{
    db_esegui('INSERT INTO nn_revisioni (entita, entita_id, dati, nota, autore_id) VALUES (?, ?, ?, ?, ?)',
        [$entita, $id, nn_json($dati), nn_testo($nota, 300), $u['id'] ?? null]);
}

/* ------------------------------------------------------------------ lettura */

/** Le ricette in elenco, con i filtri del dossier (4.8). $tutte = anche bozze e archiviate (solo redazione). */
function nn_elenco(array $f, bool $tutte = false): array
{
    nn_tabelle();
    $dove = [];
    $par = [];
    if (!$tutte) $dove[] = "r.stato = 'pubblicata'";
    elseif (!empty($f['stato']) && in_array($f['stato'], NN_STATI, true)) { $dove[] = 'r.stato = ?'; $par[] = $f['stato']; }
    $q = nn_testo($f['q'] ?? '', 80);
    if ($q !== '') {
        $dove[] = '(r.titolo LIKE ? OR IFNULL(r.titolo_dialetto, \'\') LIKE ? OR r.descrizione LIKE ?)';
        array_push($par, "%$q%", "%$q%", "%$q%");
    }
    if (!empty($f['categoria'])) { $dove[] = 'r.categoria = ?'; $par[] = nn_testo($f['categoria'], 40); }
    if (!empty($f['classificazione']) && in_array($f['classificazione'], NN_CLASSI, true)) { $dove[] = 'r.classificazione = ?'; $par[] = $f['classificazione']; }
    if (!empty($f['stagione']) && in_array($f['stagione'], NN_STAGIONI, true)) {
        $dove[] = "(r.stagioni = '[]' OR EXISTS (SELECT 1 FROM json_each(r.stagioni) WHERE value = ?))";
        $par[] = $f['stagione'];
    }
    if (!empty($f['festivita'])) {
        $dove[] = 'EXISTS (SELECT 1 FROM json_each(r.festivita) WHERE json_extract(value, \'$.chiave\') = ?)';
        $par[] = nn_testo($f['festivita'], 40);
    }
    if (($d = nn_int($f['difficolta'] ?? null, 1, 3)) !== null) { $dove[] = 'r.difficolta <= ?'; $par[] = $d; }
    if (($t = nn_int($f['tempo'] ?? null, 1, 100000)) !== null) {
        $dove[] = '(IFNULL(r.tempo_preparazione,0) + IFNULL(r.tempo_cottura,0)) <= ?';
        $par[] = $t;
    }
    // Ricerca per ingrediente e per comune: il database la regge, l'interfaccia non la mostra (dossier 4.8, documento 11).
    if (!empty($f['ingrediente'])) {
        $dove[] = 'EXISTS (SELECT 1 FROM nn_ricetta_ingredienti ri JOIN nn_ingredienti i ON i.id = ri.ingrediente_id WHERE ri.ricetta_id = r.id AND (i.slug = ? OR i.nome LIKE ?))';
        array_push($par, nn_testo($f['ingrediente'], 60), '%' . nn_testo($f['ingrediente'], 60) . '%');
    }
    if (!empty($f['territorio'])) {
        $dove[] = 'EXISTS (SELECT 1 FROM nn_ricetta_territori rt JOIN nn_territori t ON t.id = rt.territorio_id WHERE rt.ricetta_id = r.id AND t.slug = ?)';
        $par[] = nn_testo($f['territorio'], 60);
    }
    $sql = 'SELECT r.id, r.slug, r.titolo, r.titolo_dialetto, r.descrizione, r.categoria, r.classificazione, r.porzioni,
                   r.unita_porzioni, r.tempo_preparazione, r.tempo_cottura, r.tempo_attesa, r.difficolta, r.stagioni,
                   r.festivita, r.colori, r.immagine_id, r.stato, r.aggiornato
            FROM nn_ricette r' . ($dove ? ' WHERE ' . implode(' AND ', $dove) : '') . ' ORDER BY r.titolo COLLATE NOCASE';
    return array_map('nn_riga_breve', db_tutti($sql, $par));
}

function nn_riga_breve(array $r): array
{
    foreach (['stagioni', 'festivita', 'colori'] as $k) $r[$k] = nn_dec($r[$k]) ?? [];
    foreach (['id', 'porzioni', 'difficolta', 'tempo_preparazione', 'tempo_cottura', 'tempo_attesa', 'immagine_id'] as $k) {
        $r[$k] = $r[$k] === null ? null : (int) $r[$k];
    }
    return $r;
}

/** La scheda completa di una ricetta. Una ricetta non pubblicata si legge solo dalla redazione. */
function nn_scheda(string $slug, ?array $u): ?array
{
    nn_tabelle();
    $r = db_uno('SELECT * FROM nn_ricette WHERE slug = ?', [$slug]);
    if (!$r) return null;
    if ($r['stato'] !== 'pubblicata' && !nn_e_redazione($u)) return null;
    $out = nn_riga_breve($r);
    foreach (['storia', 'origine', 'consigli', 'frase_inizio', 'frase_fine', 'verifica', 'pubblicata_il', 'creato'] as $k) $out[$k] = $r[$k];
    foreach (['temperature', 'utensili', 'tecniche', 'passi'] as $k) $out[$k] = nn_dec($r[$k]) ?? [];
    $out['allergeni'] = nn_dec($r['allergeni']);
    $out['nutrizione'] = nn_dec($r['nutrizione']);
    $out['ingredienti'] = array_map(fn ($i) => [
        'slug' => $i['slug'], 'nome' => $i['nome'], 'quantita' => $i['quantita'] === null ? null : (float) $i['quantita'],
        'unita' => $i['unita'], 'nota' => $i['nota'], 'facoltativo' => (bool) $i['facoltativo'],
    ], db_tutti('SELECT ri.*, i.slug, i.nome FROM nn_ricetta_ingredienti ri JOIN nn_ingredienti i ON i.id = ri.ingrediente_id
                 WHERE ri.ricetta_id = ? ORDER BY ri.ordine', [$r['id']]));
    $out['fonti'] = db_tutti('SELECT f.chiave, f.tipo, f.titolo, f.autore, f.ente, f.editore, f.pubblicata, f.url, f.riferimento,
                                     f.consultata, f.note, rf.supporta
                              FROM nn_ricetta_fonti rf JOIN nn_fonti f ON f.id = rf.fonte_id WHERE rf.ricetta_id = ? ORDER BY f.id', [$r['id']]);
    $out['territori'] = db_tutti('SELECT t.slug, t.regione, t.provincia, t.comune, t.localita, t.lat, t.lon, rt.legame, rt.nota
                                  FROM nn_ricetta_territori rt JOIN nn_territori t ON t.id = rt.territorio_id WHERE rt.ricetta_id = ?', [$r['id']]);
    $statoVar = nn_e_redazione($u) ? '' : " AND v.stato = 'pubblicata'";
    $varianti = db_tutti("SELECT v.*, t.slug AS territorio, t.comune, t.provincia FROM nn_varianti v LEFT JOIN nn_territori t ON t.id = v.territorio_id
                          WHERE v.ricetta_id = ?$statoVar ORDER BY v.id", [$r['id']]);
    foreach ($varianti as &$v) {
        $v['fonti'] = db_tutti('SELECT f.chiave, f.titolo, f.autore, f.url, f.consultata, vf.supporta FROM nn_variante_fonti vf
                                JOIN nn_fonti f ON f.id = vf.fonte_id WHERE vf.variante_id = ?', [$v['id']]);
    }
    unset($v);
    $out['varianti'] = $varianti;
    // se c'è un'immagine generata, le foto vere e le versioni generate prima restano in archivio ma non escono
    $out['media'] = db_tutti("SELECT id, tipo, titolo, didascalia, alt, licenza, attribuzione FROM nn_media m WHERE entita = 'ricetta' AND entita_id = ?
        AND NOT (archivio LIKE 'piatto-%' AND EXISTS (SELECT 1 FROM nn_media i WHERE i.entita = 'ricetta' AND i.entita_id = m.entita_id
                 AND i.archivio LIKE 'piatto-ia%' AND (m.archivio NOT LIKE 'piatto-ia%' OR i.id > m.id)))
        ORDER BY id", [$r['id']]);
    return nn_e_redazione($u) ? $out : nn_per_chi_gioca($out);
}

/**
 * La scheda come la vede chi gioca. Fonti, note di lavoro e firme restano nell'archivio e in redazione.html: da qui non
 * escono, così non si leggono nemmeno guardando i dati. Le frasi di sicurezza restano: quella sulle uova crude il gioco
 * la cerca in «verifica», le altre stanno già in testa ai «consigli».
 */
function nn_per_chi_gioca(array $r): array
{
    $frasi = fn (?string $t): array => preg_split('/(?<=[.!?])(?<!\b[A-Z]\.)\s+/u', trim((string) $t), -1, PREG_SPLIT_NO_EMPTY) ?: [];
    // via i segni di lavoro e le frasi che parlano di come è nata la scheda invece che di cucina
    $pulito = fn (?string $t): string => implode(' ', array_filter(
        $frasi(preg_replace('/\s*\[DA VERIFICARE[^\]]*\]/iu', '', (string) $t)),
        fn ($f) => !preg_match('/^(versione|ricetta) di |^dal(la raccolta| ricettario| libro)\b|\b(il libro|(la|nella) scheda|scheda di|(la|le) font[ei]|la redazione|l.autore|salentonline|wikipedia|dissapore)\b/iu', $f)));
    // una nota che dice solo «la quantità non è data» a chi cucina non serve
    $nota = fn (?string $t): string => implode(' ', array_filter($frasi($pulito($t)), fn ($f) => !preg_match('/\bnon (è |sono )?dat[aeio]\b/iu', $f)));

    $r['verifica'] = implode(' ', array_filter($frasi($r['verifica']), fn ($f) =>
        preg_match('/uov|tuorl|album/iu', $f) && preg_match('/crud/iu', $f)));
    $r['fonti'] = [];
    foreach (['descrizione', 'storia', 'origine', 'consigli'] as $k) $r[$k] = $pulito($r[$k]);
    foreach ($r['ingredienti'] as &$i) $i['nota'] = $nota($i['nota']);
    unset($i);
    foreach ($r['passi'] as &$p) {
        $p['testo'] = trim(preg_replace('/\s*\[DA VERIFICARE[^\]]*\]/iu', '', (string) ($p['testo'] ?? '')) ?? '');
        $p['nota'] = $nota($p['nota'] ?? '');
    }
    unset($p);
    foreach ($r['territori'] as &$t) $t['nota'] = '';
    unset($t);
    foreach ($r['varianti'] as &$v) {
        $v['descrizione'] = $nota($v['descrizione']);
        $v['differenze'] = $nota($v['differenze']);
        $v['verifica'] = '';
        $v['fonti'] = [];
    }
    unset($v);
    foreach ($r['media'] as &$m) {
        if (!preg_match('/^illustrazione/iu', (string) $m['licenza'])) continue;   // le foto vere tengono autore e licenza: vanno detti
        $m['licenza'] = 'Illustrazione';
        $m['attribuzione'] = 'Creata con l\'IA: non è una fotografia del piatto.';
    }
    unset($m);
    unset($r['autore_id'], $r['approvato_da'], $r['pubblicata_il'], $r['creato']);
    return $r;
}

function nn_categorie(): array
{
    nn_tabelle();
    return db_tutti('SELECT c.slug, c.nome, (SELECT COUNT(*) FROM nn_ricette r WHERE r.categoria = c.slug AND r.stato = \'pubblicata\') AS ricette
                     FROM nn_categorie c ORDER BY c.ordine');
}

function nn_ingredienti(bool $tutti = false): array
{
    nn_tabelle();
    $filtro = $tutti ? '' : " WHERE EXISTS (SELECT 1 FROM nn_ricetta_ingredienti ri JOIN nn_ricette r ON r.id = ri.ricetta_id WHERE ri.ingrediente_id = i.id AND r.stato = 'pubblicata')";
    $righe = db_tutti("SELECT i.* FROM nn_ingredienti i$filtro ORDER BY i.nome COLLATE NOCASE");
    return array_map(function ($i) {
        foreach (['nomi_locali', 'alias', 'stagionalita'] as $k) $i[$k] = nn_dec($i[$k]) ?? [];
        $i['ricette'] = db_tutti("SELECT r.slug, r.titolo FROM nn_ricetta_ingredienti ri JOIN nn_ricette r ON r.id = ri.ricetta_id
                                  WHERE ri.ingrediente_id = ? AND r.stato = 'pubblicata' GROUP BY r.id ORDER BY r.titolo", [$i['id']]);
        return $i;
    }, $righe);
}

function nn_territori(): array
{
    nn_tabelle();
    $righe = db_tutti('SELECT * FROM nn_territori ORDER BY provincia, comune');
    foreach ($righe as &$t) {
        $t['ricette'] = db_tutti("SELECT r.slug, r.titolo, rt.legame FROM nn_ricetta_territori rt JOIN nn_ricette r ON r.id = rt.ricetta_id
                                  WHERE rt.territorio_id = ? AND r.stato = 'pubblicata' ORDER BY r.titolo", [$t['id']]);
    }
    unset($t);
    return $righe;
}

/* ------------------------------------------------------------------ scritture della redazione */

/** Crea o aggiorna una ricetta con ingredienti, fonti e territori. Restituisce l'id. Lo stato non cambia da qui. */
function nn_salva_ricetta(array $d, ?array $u, string $nota = ''): int
{
    nn_tabelle_senza_semi();
    $titolo = nn_testo($d['titolo'] ?? '', 120);
    if ($titolo === '') nn_errore('La ricetta ha bisogno di un nome.');
    $slug = nn_slug(nn_testo($d['slug'] ?? '', 80) ?: $titolo);
    $categoria = nn_testo($d['categoria'] ?? '', 40) ?: null;
    if ($categoria !== null && !db_uno('SELECT 1 FROM nn_categorie WHERE slug = ?', [$categoria])) nn_errore('Categoria sconosciuta.');
    $classe = in_array($d['classificazione'] ?? '', NN_CLASSI, true) ? $d['classificazione'] : 'tradizionale';
    $passi = [];
    foreach (is_array($d['passi'] ?? null) ? $d['passi'] : [] as $p) {
        if (!is_array($p)) continue;   // un corpo malformato (un passo che è un testo, un numero) si salta
        $t = nn_testo($p['testo'] ?? '', 600);
        if ($t === '') continue;
        $passi[] = [
            'testo' => $t,
            'nota' => nn_testo($p['nota'] ?? '', 400),
            'luogo' => in_array($p['luogo'] ?? '', NN_LUOGHI, true) ? $p['luogo'] : 'tavola',
            'azione' => in_array($p['azione'] ?? '', NN_AZIONI, true) ? $p['azione'] : 'wait',
            'timer' => nn_int($p['timer'] ?? null, 1, 86400),
        ];
        if (count($passi) >= 40) break;
    }
    $festivita = [];
    foreach (is_array($d['festivita'] ?? null) ? $d['festivita'] : [] as $fe) {
        $nome = nn_testo(is_array($fe) ? ($fe['nome'] ?? '') : $fe, 80);
        if ($nome === '') continue;
        $festivita[] = ['chiave' => nn_slug(is_array($fe) ? ($fe['chiave'] ?? $nome) : $nome), 'nome' => $nome,
                        'data' => nn_testo(is_array($fe) ? ($fe['data'] ?? '') : '', 20)];
    }
    $stagioni = array_values(array_intersect(nn_lista($d['stagioni'] ?? []), NN_STAGIONI));
    $colori = array_values(array_filter(nn_lista($d['colori'] ?? [], 3, 7), fn ($c) => preg_match('/^#[0-9a-f]{6}$/i', $c) === 1));
    $campi = [
        'slug' => $slug, 'titolo' => $titolo, 'titolo_dialetto' => nn_testo($d['titolo_dialetto'] ?? '', 120) ?: null,
        'descrizione' => nn_testo($d['descrizione'] ?? '', 1000), 'storia' => nn_testo($d['storia'] ?? '', 4000),
        'origine' => nn_testo($d['origine'] ?? '', 1000), 'categoria' => $categoria, 'classificazione' => $classe,
        'porzioni' => nn_int($d['porzioni'] ?? 4, 1, 500) ?? 4,
        'unita_porzioni' => in_array($d['unita_porzioni'] ?? '', ['persone', 'pezzi'], true) ? $d['unita_porzioni'] : 'persone',
        'tempo_preparazione' => nn_int($d['tempo_preparazione'] ?? null, 0, 10000),
        'tempo_cottura' => nn_int($d['tempo_cottura'] ?? null, 0, 10000),
        'tempo_attesa' => nn_int($d['tempo_attesa'] ?? null, 0, 525600),   // fino a un anno: i liquori aspettano mesi
        'difficolta' => nn_int($d['difficolta'] ?? 1, 1, 3) ?? 1,
        'stagioni' => nn_json($stagioni), 'festivita' => nn_json($festivita),
        'temperature' => nn_json(nn_lista($d['temperature'] ?? [], 10)),
        'utensili' => nn_json(nn_lista($d['utensili'] ?? [])), 'tecniche' => nn_json(nn_lista($d['tecniche'] ?? [])),
        'consigli' => nn_testo($d['consigli'] ?? '', 2000), 'passi' => nn_json($passi),
        'frase_inizio' => nn_testo($d['frase_inizio'] ?? '', 300), 'frase_fine' => nn_testo($d['frase_fine'] ?? '', 300),
        'colori' => nn_json($colori), 'verifica' => nn_testo($d['verifica'] ?? '', 1000),
        'allergeni' => isset($d['allergeni']) && $d['allergeni'] !== null ? nn_json(nn_lista($d['allergeni'], 20)) : null,
        'nutrizione' => isset($d['nutrizione']) && is_array($d['nutrizione']) ? nn_json($d['nutrizione']) : null,
    ];
    $id = nn_int($d['id'] ?? null);
    $altro = db_uno('SELECT id FROM nn_ricette WHERE slug = ?', [$slug]);
    if ($altro && (int) $altro['id'] !== $id) nn_errore('Esiste già una ricetta con questo indirizzo (slug).');
    if ($id) {
        if (!db_uno('SELECT 1 FROM nn_ricette WHERE id = ?', [$id])) nn_errore('Ricetta non trovata.');
        $set = implode(', ', array_map(fn ($k) => "$k = ?", array_keys($campi)));
        db_esegui("UPDATE nn_ricette SET $set, aggiornato = datetime('now') WHERE id = ?", [...array_values($campi), $id]);
    } else {
        $campi['autore_id'] = $u['id'] ?? null;
        $col = implode(', ', array_keys($campi));
        $seg = implode(', ', array_fill(0, count($campi), '?'));
        db_esegui("INSERT INTO nn_ricette ($col) VALUES ($seg)", array_values($campi));
        $id = (int) db()->lastInsertId();
    }
    // ingredienti: per slug (catalogo unico, dossier 4.6); un ingrediente nuovo nasce con il solo nome
    if (array_key_exists('ingredienti', $d)) {
        db_esegui('DELETE FROM nn_ricetta_ingredienti WHERE ricetta_id = ?', [$id]);
        $ordine = 0;
        foreach (is_array($d['ingredienti']) ? $d['ingredienti'] : [] as $i) {
            if (!is_array($i)) continue;
            $nome = nn_testo($i['nome'] ?? '', 80);
            $islug = nn_slug(nn_testo($i['slug'] ?? '', 80) ?: $nome);
            if ($islug === 'voce' && $nome === '') continue;
            // prima per indirizzo, poi per nome: il catalogo non deve avere doppioni (dossier 4.6)
            $riga = db_uno('SELECT id FROM nn_ingredienti WHERE slug = ?', [$islug])
                ?: ($nome !== '' ? db_uno('SELECT id FROM nn_ingredienti WHERE nome = ? COLLATE NOCASE', [$nome]) : null);
            $iid = $riga ? (int) $riga['id'] : nn_salva_ingrediente(['slug' => $islug, 'nome' => $nome ?: $islug], $u);
            $q = $i['quantita'] ?? null;
            db_esegui('INSERT INTO nn_ricetta_ingredienti (ricetta_id, ordine, ingrediente_id, quantita, unita, nota, facoltativo) VALUES (?, ?, ?, ?, ?, ?, ?)',
                [$id, $ordine++, $iid, is_numeric($q) && $q > 0 ? (float) $q : null, nn_testo($i['unita'] ?? '', 20),
                 nn_testo($i['nota'] ?? '', 120), !empty($i['facoltativo']) ? 1 : 0]);
        }
    }
    if (array_key_exists('fonti', $d)) {
        db_esegui('DELETE FROM nn_ricetta_fonti WHERE ricetta_id = ?', [$id]);
        foreach (is_array($d['fonti']) ? $d['fonti'] : [] as $f) {
            if (!is_array($f)) continue;
            $fonte = db_uno('SELECT id FROM nn_fonti WHERE chiave = ?', [nn_testo($f['chiave'] ?? '', 60)]);
            if (!$fonte) nn_errore('Fonte sconosciuta: ' . nn_testo($f['chiave'] ?? '', 60));
            db_esegui('INSERT OR REPLACE INTO nn_ricetta_fonti (ricetta_id, fonte_id, supporta) VALUES (?, ?, ?)',
                [$id, $fonte['id'], nn_testo($f['supporta'] ?? '', 1000)]);
        }
    }
    if (array_key_exists('territori', $d)) {
        db_esegui('DELETE FROM nn_ricetta_territori WHERE ricetta_id = ?', [$id]);
        foreach (is_array($d['territori']) ? $d['territori'] : [] as $t) {
            if (!is_array($t)) continue;
            $ter = db_uno('SELECT id FROM nn_territori WHERE slug = ?', [nn_testo($t['slug'] ?? '', 60)]);
            if (!$ter) nn_errore('Territorio sconosciuto: ' . nn_testo($t['slug'] ?? '', 60));
            $legame = in_array($t['legame'] ?? '', ['origine', 'origine attribuita', 'diffusione'], true) ? $t['legame'] : 'diffusione';
            db_esegui('INSERT OR REPLACE INTO nn_ricetta_territori (ricetta_id, territorio_id, legame, nota) VALUES (?, ?, ?, ?)',
                [$id, $ter['id'], $legame, nn_testo($t['nota'] ?? '', 300)]);
        }
    }
    if (array_key_exists('varianti', $d)) {
        foreach (is_array($d['varianti']) ? $d['varianti'] : [] as $v) if (is_array($v)) nn_salva_variante($v + ['ricetta_id' => $id], $u);
    }
    nn_revisione('ricetta', $id, $d, $u, $nota);
    return $id;
}

/** Le tabelle senza la semina (la semina stessa usa le funzioni di scrittura). */
function nn_tabelle_senza_semi(): void
{
    if (!db_uno("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'nn_ricette'")) nn_tabelle();
}

/**
 * Passaggi di stato (dossier 4.9: revisione → approvazione → pubblicazione → archiviazione).
 * Per pubblicare servono almeno una fonte e la nota di verifica: una ricetta senza fonti non esce (dossier 4.5).
 */
function nn_cambia_stato(int $id, string $stato, array $u, string $nota = ''): void
{
    nn_tabelle();
    if (!in_array($stato, NN_STATI, true)) nn_errore('Stato sconosciuto.');
    $r = db_uno('SELECT id, stato, verifica FROM nn_ricette WHERE id = ?', [$id]);
    if (!$r) nn_errore('Ricetta non trovata.');
    if ($stato === 'pubblicata') {
        $fonti = (int) (db_uno('SELECT COUNT(*) AS n FROM nn_ricetta_fonti WHERE ricetta_id = ?', [$id])['n'] ?? 0);
        if ($fonti === 0) nn_errore('Per pubblicare servono fonti: aggiungine almeno una.');
        if (trim((string) $r['verifica']) === '') nn_errore('Per pubblicare scrivi la nota di verifica editoriale.');
    }
    db_esegui("UPDATE nn_ricette SET stato = ?, aggiornato = datetime('now'),
               approvato_da = CASE WHEN ? = 'pubblicata' THEN ? ELSE approvato_da END,
               pubblicata_il = CASE WHEN ? = 'pubblicata' THEN datetime('now') ELSE pubblicata_il END WHERE id = ?",
        [$stato, $stato, $u['id'], $stato, $id]);
    nn_revisione('ricetta', $id, ['stato' => $stato, 'da' => $r['stato']], $u, $nota ?: "Stato: {$r['stato']} → $stato");
}

function nn_salva_ingrediente(array $d, ?array $u): int
{
    $nome = nn_testo($d['nome'] ?? '', 80);
    if ($nome === '') nn_errore('L\'ingrediente ha bisogno di un nome.');
    $slug = nn_slug(nn_testo($d['slug'] ?? '', 80) ?: $nome);
    $campi = [
        'slug' => $slug, 'nome' => $nome, 'nomi_locali' => nn_json(nn_lista($d['nomi_locali'] ?? [])),
        'alias' => nn_json(nn_lista($d['alias'] ?? [])), 'descrizione' => nn_testo($d['descrizione'] ?? '', 2000),
        'stagionalita' => nn_json(array_values(array_intersect(nn_lista($d['stagionalita'] ?? []), NN_STAGIONI))),
        'provenienza' => nn_testo($d['provenienza'] ?? '', 500), 'caratteristiche' => nn_testo($d['caratteristiche'] ?? '', 1000),
        'sostituzioni' => nn_testo($d['sostituzioni'] ?? '', 1000),
    ];
    // Un ingrediente non si duplica sotto un altro nome (dossier 4.6): stesso nome o alias già usato = errore.
    $doppione = db_uno('SELECT id, slug FROM nn_ingredienti WHERE (slug = ? OR nome = ? COLLATE NOCASE) AND slug <> ?', [$slug, $nome, nn_testo($d['slug_originale'] ?? $slug, 80)]);
    $esiste = db_uno('SELECT id FROM nn_ingredienti WHERE slug = ?', [nn_testo($d['slug_originale'] ?? $slug, 80)]);
    if ($doppione && (!$esiste || (int) $doppione['id'] !== (int) $esiste['id'])) nn_errore('Questo ingrediente esiste già: ' . $doppione['slug']);
    if ($esiste) {
        $set = implode(', ', array_map(fn ($k) => "$k = ?", array_keys($campi)));
        db_esegui("UPDATE nn_ingredienti SET $set, aggiornato = datetime('now') WHERE id = ?", [...array_values($campi), $esiste['id']]);
        $id = (int) $esiste['id'];
    } else {
        db_esegui('INSERT INTO nn_ingredienti (' . implode(', ', array_keys($campi)) . ') VALUES (' . implode(', ', array_fill(0, count($campi), '?')) . ')', array_values($campi));
        $id = (int) db()->lastInsertId();
    }
    if ($u !== null) nn_revisione('ingrediente', $id, $d, $u);
    return $id;
}

function nn_salva_fonte(array $d, ?array $u): int
{
    $titolo = nn_testo($d['titolo'] ?? '', 300);
    if ($titolo === '') nn_errore('La fonte ha bisogno di un titolo.');
    $url = nn_testo($d['url'] ?? '', 500);
    if ($url !== '' && !preg_match('#^https?://#i', $url)) nn_errore('L\'indirizzo della fonte deve cominciare con http:// o https://');
    $chiave = nn_slug(nn_testo($d['chiave'] ?? '', 60) ?: $titolo);
    $campi = [
        'chiave' => $chiave, 'tipo' => in_array($d['tipo'] ?? '', NN_TIPI_FONTE, true) ? $d['tipo'] : 'sito', 'titolo' => $titolo,
        'autore' => nn_testo($d['autore'] ?? '', 200), 'ente' => nn_testo($d['ente'] ?? '', 200), 'editore' => nn_testo($d['editore'] ?? '', 200),
        'pubblicata' => nn_testo($d['pubblicata'] ?? '', 40), 'url' => $url, 'riferimento' => nn_testo($d['riferimento'] ?? '', 500),
        'consultata' => nn_testo($d['consultata'] ?? '', 40), 'note' => nn_testo($d['note'] ?? '', 2000),
    ];
    $esiste = db_uno('SELECT id FROM nn_fonti WHERE chiave = ?', [$chiave]);
    if ($esiste) {
        $set = implode(', ', array_map(fn ($k) => "$k = ?", array_keys($campi)));
        db_esegui("UPDATE nn_fonti SET $set WHERE id = ?", [...array_values($campi), $esiste['id']]);
        $id = (int) $esiste['id'];
    } else {
        db_esegui('INSERT INTO nn_fonti (' . implode(', ', array_keys($campi)) . ') VALUES (' . implode(', ', array_fill(0, count($campi), '?')) . ')', array_values($campi));
        $id = (int) db()->lastInsertId();
    }
    if ($u !== null) nn_revisione('fonte', $id, $d, $u);
    return $id;
}

function nn_salva_territorio(array $d, ?array $u): int
{
    $comune = nn_testo($d['comune'] ?? '', 80) ?: null;
    $provincia = nn_testo($d['provincia'] ?? '', 80) ?: null;
    $localita = nn_testo($d['localita'] ?? '', 80) ?: null;
    $slug = nn_slug(nn_testo($d['slug'] ?? '', 60) ?: ($localita ?? $comune ?? $provincia ?? 'puglia'));
    $lat = is_numeric($d['lat'] ?? null) ? (float) $d['lat'] : null;
    $lon = is_numeric($d['lon'] ?? null) ? (float) $d['lon'] : null;
    if ($lat !== null && ($lat < 39 || $lat > 42.5)) nn_errore('Latitudine fuori dalla Puglia.');
    if ($lon !== null && ($lon < 14.5 || $lon > 19)) nn_errore('Longitudine fuori dalla Puglia.');
    $campi = ['slug' => $slug, 'regione' => nn_testo($d['regione'] ?? 'Puglia', 40) ?: 'Puglia', 'provincia' => $provincia,
              'comune' => $comune, 'localita' => $localita, 'descrizione' => nn_testo($d['descrizione'] ?? '', 1000), 'lat' => $lat, 'lon' => $lon];
    $esiste = db_uno('SELECT id FROM nn_territori WHERE slug = ?', [$slug]);
    if ($esiste) {
        $set = implode(', ', array_map(fn ($k) => "$k = ?", array_keys($campi)));
        db_esegui("UPDATE nn_territori SET $set WHERE id = ?", [...array_values($campi), $esiste['id']]);
        $id = (int) $esiste['id'];
    } else {
        db_esegui('INSERT INTO nn_territori (' . implode(', ', array_keys($campi)) . ') VALUES (' . implode(', ', array_fill(0, count($campi), '?')) . ')', array_values($campi));
        $id = (int) db()->lastInsertId();
    }
    if ($u !== null) nn_revisione('territorio', $id, $d, $u);
    return $id;
}

function nn_salva_variante(array $d, ?array $u): int
{
    $rid = nn_int($d['ricetta_id'] ?? null);
    if (!$rid || !db_uno('SELECT 1 FROM nn_ricette WHERE id = ?', [$rid])) nn_errore('Ricetta della variante non trovata.');
    $nome = nn_testo($d['nome'] ?? '', 120);
    if ($nome === '') nn_errore('La variante ha bisogno di un nome.');
    $ter = !empty($d['territorio']) ? db_uno('SELECT id FROM nn_territori WHERE slug = ?', [nn_testo($d['territorio'], 60)]) : null;
    $stato = in_array($d['stato'] ?? '', NN_STATI, true) ? $d['stato'] : 'bozza';
    $fonti = is_array($d['fonti'] ?? null) ? $d['fonti'] : [];
    if ($stato === 'pubblicata' && !$fonti) nn_errore('Una variante pubblicata deve avere almeno una fonte.');
    $campi = ['ricetta_id' => $rid, 'territorio_id' => $ter['id'] ?? null, 'nome' => $nome, 'descrizione' => nn_testo($d['descrizione'] ?? '', 2000),
              'differenze' => nn_testo($d['differenze'] ?? '', 2000), 'verifica' => nn_testo($d['verifica'] ?? 'da verificare', 300), 'stato' => $stato];
    $id = nn_int($d['id'] ?? null);
    if (!$id) {
        $gia = db_uno('SELECT id FROM nn_varianti WHERE ricetta_id = ? AND nome = ?', [$rid, $nome]);
        $id = $gia ? (int) $gia['id'] : null;
    }
    if ($id) {
        $set = implode(', ', array_map(fn ($k) => "$k = ?", array_keys($campi)));
        db_esegui("UPDATE nn_varianti SET $set WHERE id = ?", [...array_values($campi), $id]);
    } else {
        db_esegui('INSERT INTO nn_varianti (' . implode(', ', array_keys($campi)) . ') VALUES (' . implode(', ', array_fill(0, count($campi), '?')) . ')', array_values($campi));
        $id = (int) db()->lastInsertId();
    }
    db_esegui('DELETE FROM nn_variante_fonti WHERE variante_id = ?', [$id]);
    foreach ($fonti as $f) {
        if (!is_array($f)) continue;
        $fonte = db_uno('SELECT id FROM nn_fonti WHERE chiave = ?', [nn_testo($f['chiave'] ?? '', 60)]);
        if (!$fonte) nn_errore('Fonte sconosciuta: ' . nn_testo($f['chiave'] ?? '', 60));
        db_esegui('INSERT OR REPLACE INTO nn_variante_fonti (variante_id, fonte_id, supporta) VALUES (?, ?, ?)', [$id, $fonte['id'], nn_testo($f['supporta'] ?? '', 1000)]);
    }
    if ($u !== null) nn_revisione('variante', $id, $d, $u);
    return $id;
}

/* ------------------------------------------------------------------ immagini (con licenza e attribuzione obbligatorie) */

function nn_cartella_media(): string
{
    return cartella_dati('nonna-ninetta/media');
}

/** Salva un'immagine caricata. Licenza e attribuzione sono obbligatorie (dossier 4.7 e 7.2, tabella Media). */
function nn_carica_media(array $file, array $d, array $u): int
{
    nn_tabelle();
    if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK || !is_uploaded_file($file['tmp_name'] ?? '')) nn_errore('Caricamento non riuscito.');
    if (($file['size'] ?? 0) > NN_MEDIA_MAX) nn_errore('Immagine troppo grande (al massimo 8 MB).');
    $mime = (new finfo(FILEINFO_MIME_TYPE))->file($file['tmp_name']) ?: '';
    if (!isset(NN_MIME_MEDIA[$mime])) nn_errore('Formato non ammesso: servono JPG, PNG o WebP.');
    $misure = @getimagesize($file['tmp_name']);
    if ($misure === false) nn_errore('Il file non è un\'immagine valida.');
    // un PNG di 20000×20000 pesa pochi MB ma aprirlo in memoria ne vuole più di un gigabyte: si rifiuta subito
    if ($misure[0] * $misure[1] > NN_MEDIA_MAX_PIXEL) {
        nn_errore('Immagine troppo grande: ' . $misure[0] . '×' . $misure[1] . ' pixel. Al massimo 24 milioni di pixel (circa 5500×4400): riducila e riprova.');
    }
    $licenza = nn_testo($d['licenza'] ?? '', 120);
    // illustrazione fatta con l'IA (scelta di Davide del 12/12, regole in B6.6 della specifica): il gioco la riconosce
    // dalla licenza che comincia con «Illustrazione» e la scrive sotto l'immagine. Caricarla è l'approvazione della redazione.
    if (!empty($d['illustrazione']) && $licenza !== '' && stripos($licenza, 'illustrazione') !== 0) $licenza = nn_testo('Illustrazione IA · ' . $licenza, 120);
    $attribuzione = nn_testo($d['attribuzione'] ?? '', 300);
    if ($licenza === '' || $attribuzione === '') nn_errore('Licenza e attribuzione sono obbligatorie.');
    $entita = in_array($d['entita'] ?? '', ['ricetta', 'ingrediente', 'territorio'], true) ? $d['entita'] : nn_errore('Collegamento non valido.');
    $eid = nn_int($d['entita_id'] ?? null) ?? nn_errore('Collegamento non valido.');
    $tabella = ['ricetta' => 'nn_ricette', 'ingrediente' => 'nn_ingredienti', 'territorio' => 'nn_territori'][$entita];
    if (!db_uno("SELECT 1 FROM $tabella WHERE id = ?", [$eid])) nn_errore('Voce collegata non trovata.');
    $nome = bin2hex(random_bytes(12)) . '.' . NN_MIME_MEDIA[$mime];
    if (!move_uploaded_file($file['tmp_name'], nn_cartella_media() . '/' . $nome)) nn_errore('Non riesco a salvare il file.');
    db_esegui('INSERT INTO nn_media (tipo, archivio, mime, titolo, didascalia, alt, licenza, attribuzione, entita, entita_id, autore_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [in_array($d['tipo'] ?? '', NN_TIPI_MEDIA, true) ? $d['tipo'] : 'foto', $nome, $mime, nn_testo($d['titolo'] ?? '', 200),
         nn_testo($d['didascalia'] ?? '', 500), nn_testo($d['alt'] ?? '', 300), $licenza, $attribuzione, $entita, $eid, $u['id']]);
    $id = (int) db()->lastInsertId();
    if ($entita === 'ricetta' && !empty($d['principale'])) db_esegui('UPDATE nn_ricette SET immagine_id = ? WHERE id = ?', [$id, $eid]);
    nn_revisione('media', $id, $d + ['archivio' => $nome], $u);
    return $id;
}

function nn_elimina_media(int $id, array $u): void
{
    $m = db_uno('SELECT * FROM nn_media WHERE id = ?', [$id]);
    if (!$m) nn_errore('Immagine non trovata.');
    db_esegui('UPDATE nn_ricette SET immagine_id = NULL WHERE immagine_id = ?', [$id]);
    db_esegui('DELETE FROM nn_media WHERE id = ?', [$id]);
    $file = nn_cartella_media() . '/' . basename((string) $m['archivio']);
    @unlink($file);
    @unlink(nn_nome_miniatura($file));
    @unlink(preg_replace('/\.webp$/', '.fallito', nn_nome_miniatura($file)));
    nn_revisione('media', $id, ['eliminata' => true] + $m, $u);
}

/** Dove sta la miniatura di un'immagine: accanto all'originale, «<nome>-400.webp». */
function nn_nome_miniatura(string $file): string
{
    return preg_replace('/\.[a-z0-9]+$/i', '', $file) . '-400.webp';
}

/**
 * Miniatura larga 400 px in WebP per le carte del gioco (blocco 6, B6.6). Si fa la prima volta che serve e poi si
 * riusa. Torna null (e si serve l'originale) se il server non ha GD con WebP o se l'immagine è troppo grande da aprire
 * in memoria: oltre 12 milioni di pixel (NN_MINIATURA_MAX_PIXEL) GD userebbe più di 48 MB e con memory_limit 128M
 * un'immagine più grande può far finire lo script in errore fatale.
 *
 * Un file-marca «<nome>-400.fallito» si crea PRIMA di aprire l'immagine e si toglie solo a miniatura riuscita: se GD
 * fallisce o lo script muore per la memoria, la marca resta e le richieste dopo servono subito l'originale invece di
 * riprovare (e morire) a ogni apertura. Una marca più vecchia dell'originale non conta: se il file è cambiato si riprova.
 * Per non tenere due copie in memoria si riduce prima e si ruota dopo (la ruotata è già piccola).
 */
function nn_miniatura_media(string $file): ?string
{
    $dest = nn_nome_miniatura($file);
    if (is_file($dest) && filemtime($dest) >= filemtime($file)) return $dest;
    if (!function_exists('imagewebp') || !function_exists('imagecreatefromstring')) return null;
    $marca = preg_replace('/\.webp$/', '.fallito', $dest);
    if (is_file($marca) && filemtime($marca) >= filemtime($file)) return null;
    $info = @getimagesize($file);
    if ($info === false || $info[0] * $info[1] > NN_MINIATURA_MAX_PIXEL) return null;
    @touch($marca);
    $img = false;
    $bin = @file_get_contents($file);
    if ($bin !== false) { $img = @imagecreatefromstring($bin); unset($bin); }
    if ($img === false) return null;
    // le foto del telefono dicono nei dati EXIF come vanno girate: GD non lo fa da solo
    $giro = 0;
    if (($info[2] ?? 0) === IMAGETYPE_JPEG && function_exists('exif_read_data')) {
        $o = (int) ((@exif_read_data($file) ?: [])['Orientation'] ?? 1);
        $giro = [3 => 180, 6 => -90, 8 => 90][$o] ?? 0;
    }
    imagepalettetotruecolor($img);
    // la larghezza di 400 px vale per l'immagine già girata: con un giro di 90 gradi è l'altezza di quella non girata
    $lato = abs($giro) === 90 ? imagesy($img) : imagesx($img);
    if ($lato > 400) {
        $s = abs($giro) === 90
            ? imagescale($img, max(1, (int) round(imagesx($img) * 400 / imagesy($img))), 400, IMG_BICUBIC)
            : imagescale($img, 400, max(1, (int) round(imagesy($img) * 400 / imagesx($img))), IMG_BICUBIC);
        imagedestroy($img);
        if ($s === false) return null;
        $img = $s;
    }
    if ($giro && ($g = imagerotate($img, $giro, 0)) !== false) { imagedestroy($img); $img = $g; }
    imagealphablending($img, false);
    imagesavealpha($img, true);
    $tmp = $dest . '.' . bin2hex(random_bytes(4)) . '.tmp';
    $ok = @imagewebp($img, $tmp, 78);
    imagedestroy($img);
    if (!$ok || !@rename($tmp, $dest)) { @unlink($tmp); return null; }
    @unlink($marca);
    return $dest;
}

/** Un'immagine si vede se la sua voce è visibile: per una ricetta, se è pubblicata (o se guarda la redazione). */
function nn_media_visibile(int $id, ?array $u): ?array
{
    nn_tabelle();
    $m = db_uno('SELECT * FROM nn_media WHERE id = ?', [$id]);
    if (!$m) return null;
    if (nn_e_redazione($u)) return $m;
    if ($m['entita'] === 'ricetta') {
        return db_uno("SELECT 1 FROM nn_ricette WHERE id = ? AND stato = 'pubblicata'", [$m['entita_id']]) ? $m : null;
    }
    return $m;
}

/* ------------------------------------------------------------------ stato personale (preferite, salvate, cronologia) */

function nn_ricetta_pubblicata(int $id): bool
{
    return (bool) db_uno("SELECT 1 FROM nn_ricette WHERE id = ? AND stato = 'pubblicata'", [$id]);
}

function nn_imposta_stato(array $u, int $rid, string $stato, bool $attivo): void
{
    nn_tabelle();
    if (!in_array($stato, NN_STATI_UTENTE, true) || $stato === 'preparata') nn_errore('Stato non valido.');
    if (!nn_ricetta_pubblicata($rid)) nn_errore('Ricetta non trovata.');
    if ($attivo) {
        db_esegui("INSERT INTO nn_stato_utente (utente_id, ricetta_id, stato) VALUES (?, ?, ?)
                   ON CONFLICT (utente_id, ricetta_id, stato) DO UPDATE SET aggiornato = datetime('now')", [$u['id'], $rid, $stato]);
    } else {
        db_esegui('DELETE FROM nn_stato_utente WHERE utente_id = ? AND ricetta_id = ? AND stato = ?', [$u['id'], $rid, $stato]);
    }
}

/** Una preparazione finita: entra nella cronologia (dossier 6.1). Al massimo una ogni 10 minuti per ricetta, per non gonfiarla. */
function nn_registra_preparazione(array $u, int $rid, ?int $porzioni): bool
{
    nn_tabelle();
    if (!nn_ricetta_pubblicata($rid)) nn_errore('Ricetta non trovata.');
    if (db_uno("SELECT 1 FROM nn_preparazioni WHERE utente_id = ? AND ricetta_id = ? AND quando > datetime('now', '-10 minutes')", [$u['id'], $rid])) return false;
    db_esegui('INSERT INTO nn_preparazioni (utente_id, ricetta_id, porzioni) VALUES (?, ?, ?)', [$u['id'], $rid, $porzioni]);
    db_esegui("INSERT INTO nn_stato_utente (utente_id, ricetta_id, stato) VALUES (?, ?, 'preparata')
               ON CONFLICT (utente_id, ricetta_id, stato) DO UPDATE SET aggiornato = datetime('now')", [$u['id'], $rid]);
    return true;
}

function nn_registra_scoperta(array $u, string $tipo, string $chiave): void
{
    nn_tabelle();
    if (!in_array($tipo, ['storia', 'oggetto', 'festa', 'territorio'], true)) nn_errore('Scoperta non valida.');
    $chiave = nn_slug(nn_testo($chiave, 60));
    db_esegui('INSERT OR IGNORE INTO nn_scoperte (utente_id, tipo, chiave) VALUES (?, ?, ?)', [$u['id'], $tipo, $chiave]);
}

/** Tutto lo stato personale di chi chiede, e di nessun altro. */
function nn_mio(array $u): array
{
    nn_tabelle();
    $stati = db_tutti("SELECT r.slug, s.stato, s.aggiornato FROM nn_stato_utente s JOIN nn_ricette r ON r.id = s.ricetta_id
                       WHERE s.utente_id = ? AND r.stato = 'pubblicata' ORDER BY s.aggiornato DESC", [$u['id']]);
    $per = ['preferita' => [], 'salvata' => [], 'vista' => [], 'preparata' => []];
    foreach ($stati as $s) $per[$s['stato']][] = $s['slug'];
    return [
        'preferite' => $per['preferita'], 'salvate' => $per['salvata'], 'viste' => $per['vista'], 'preparate' => $per['preparata'],
        'cronologia' => db_tutti("SELECT r.slug, r.titolo, p.porzioni, p.quando FROM nn_preparazioni p JOIN nn_ricette r ON r.id = p.ricetta_id
                                  WHERE p.utente_id = ? ORDER BY p.quando DESC LIMIT 100", [$u['id']]),
        'scoperte' => db_tutti('SELECT tipo, chiave, creato FROM nn_scoperte WHERE utente_id = ? ORDER BY creato', [$u['id']]),
    ];
}

/* ------------------------------------------------------------------ «Nonna, cosa preparo?» (dossier 5.6) */

/** Che cosa è «carne», «pesce», «uova»… si riconosce dai nomi degli ingredienti (dall'inizio della parola). */
const NN_CIBI = [
    'carne'   => 'carne|carni|manzo|bue|vitell|maiale|suin|agnell|capretto|montone|pollo|polli|pollastr|gallin|cappon|tacchin|coniglio|piccion|fegat|rigagli|animelle|cervell|midollo|lingua|trippa|ossobuco|ossa|creste|bistecc|costolett|salsicc|salame|salami|mortadell|cotechin|zampon|prosciutt|pancett|guancial|speck|lardo|strutto|cotenn|brodo(?! vegetale| di verdur)|gelatina|colla di pesce',
    'pesce'   => 'pesce|pesci|acciug|alici|tonno|baccal|merluzz|cozz|vongol|seppi|polpo|polipo|calamar|totan|gamber|scamp|aragost|ostric|anguill|sarda|sarde|sardin|trigli|sogliol|spigol|orata|cefalo|frutti di mare|ricci di mare|colla di pesce',
    'maiale'  => 'maiale|suin|strutto|lardo|pancett|guancial|prosciutt|salsicc|salame|salami|mortadell|cotechin|zampon|cotenn|speck',
    'uova'    => 'uov|tuorl|album|chiare|maionese|pan di spagna|savoiard|pasta frolla|crema',
    'latte'   => 'latte(?! di mandorl)|burro(?! di cacao)|panna|formagg|cacio|parmigian|pecorin|ricott|mozzarell|mascarpon|provol|groviera|gruviera|scamorz|stracchin|raviggiol|besciamell|pasta frolla|pasta sfoglia|crema',
    'formaggio' => 'formagg|cacio|parmigian|pecorin|ricott|mozzarell|mascarpon|provol|groviera|gruviera|scamorz|stracchin|raviggiol',
    'glutine' => 'farin(?!a di riso|a di mais|a di patate)|semol|pane|panin|pangrattat|pasta(?! di mandorl)|maccheron|spaghett|orecchiett|tagliatell|pappardell|sagne|orzo|farro|grano|savoiard|biscott|pan di spagna|frisell|crusca|ostie|besciamell|birra|lievito \(pasta',
    'alcol'   => 'alcol|(?<!aceto di )vino|marsala|rum|cognac|liquor|alchermes|alkermes|maraschino|acquavite|rosolio|birra|brandy|grappa',
    'miele'   => 'miele',
    'pasta'   => 'semol|maccheron|spaghett|orecchiett|tagliatell|pappardell|sagne|pasta(?! frolla| sfoglia| matta| di mandorl| di pane)',
    'zucchero' => 'zucchero|pasta frolla|pan di spagna|savoiard|marmellata|confettura|confettini|candit|cotognata',
];

/** Parole della domanda che non dicono che cosa si cerca (senza accenti e apostrofi già tolti). */
const NN_PAROLE_VUOTE = ['nonna', 'cosa', 'che', 'con', 'per', 'del', 'dei', 'della', 'delle', 'degli', 'dello', 'nel', 'nella', 'nelle',
    'alla', 'alle', 'allo', 'agli', 'dal', 'dalla', 'sul', 'sulla', 'una', 'uno', 'gli', 'non', 'mio', 'mia', 'miei', 'anche', 'poco',
    'molto', 'tanto', 'troppo', 'bene', 'come', 'quale', 'quali', 'quanto', 'quando', 'dove', 'questo', 'questa', 'quello', 'quella',
    'sono', 'sei', 'abbiamo', 'avete', 'hai', 'voglio', 'vorrei', 'voglia', 'puoi', 'posso', 'devo', 'faccio', 'fare', 'fai', 'farei',
    'preparo', 'prepara', 'preparare', 'preparazione', 'cucino', 'cucinare', 'cucina', 'mangio', 'mangiare', 'consigli', 'consiglia',
    'consigliami', 'proponi', 'proponimi', 'dammi', 'dimmi', 'fammi', 'metto', 'mette', 'serve', 'usare', 'uso', 'qualcosa', 'qualche',
    'piatto', 'piatti', 'ricetta', 'ricette', 'stasera', 'stamattina', 'oggi', 'domani', 'pranzo', 'cena', 'casa', 'frigo', 'avanzo',
    'avanzi', 'buono', 'buona', 'semplice', 'facile', 'leggero', 'leggera', 'caldo', 'calda', 'fresco', 'fresca', 'sale', 'acqua',
    'pepe', 'puo', 'cucini', 'deve', 'cuocere', 'cuoce', 'vuole', 'tempo', 'fretta', 'accendere', 'tutto', 'solo', 'magari', 'grazie', 'ciao', 'ospiti', 'bambini', 'famiglia', 'tradizione'];

/** «primo», «contorno»… → le categorie del ricettario. */
const NN_PORTATE = [
    'primo' => ['pasta', 'minestre', 'risotti'], 'primi' => ['pasta', 'minestre', 'risotti'], 'secondo' => ['secondi'], 'secondi' => ['secondi'],
    'contorno' => ['verdure'], 'contorni' => ['verdure'], 'verdura' => ['verdure'], 'verdure' => ['verdure'],
    'antipasto' => ['antipasti'], 'antipasti' => ['antipasti'], 'minestra' => ['minestre'], 'minestre' => ['minestre'],
    'risotto' => ['risotti'], 'risotti' => ['risotti'], 'fritto' => ['fritti'], 'fritti' => ['fritti'], 'fritta' => ['fritti'],
    'legumi' => ['legumi'], 'conserva' => ['conserve'], 'conserve' => ['conserve'], 'bevanda' => ['bevande'], 'bevande' => ['bevande'],
    'dolce' => ['dolci'], 'dolci' => ['dolci'], 'colazione' => ['dolci'], 'merenda' => ['dolci'],
];

/** Espressione che trova la parola al singolare o al plurale («ceci», «uova», «arancia»), e non le parole più lunghe. */
function nn_cerca_parola(string $w): string
{
    $radice = rtrim($w, 'aeiou');
    if (str_ends_with($radice, 'h')) $radice = substr($radice, 0, -1);
    if (mb_strlen($radice) < 3) return '/\b' . preg_quote($w, '/') . '\b/u';
    return '/\b' . preg_quote($radice, '/') . '(h?[aeiou]|ia|io|ie)\b/u';
}

/**
 * Le ricette che rispondono alla richiesta («veloce», «con i ceci», «senza forno», «vegetariano»…).
 * «senza X», vegetariano e vegano scartano sempre; il resto deve esserci tutto. La stagione ordina soltanto.
 * Se niente risponde, `trovate` è falso e si rendono le più vicine, mai una di quelle scartate.
 */
function nn_proponi(string $richiesta, ?string $stagioneOggi = null, int $quante = 3): array
{
    nn_tabelle();
    $senzaAccenti = ['à' => 'a', 'è' => 'e', 'é' => 'e', 'ì' => 'i', 'ò' => 'o', 'ù' => 'u', "'" => ' ', '’' => ' '];
    $piano = fn (string $t): string => strtr(mb_strtolower($t), $senzaAccenti);
    $q = ' ' . $piano(nn_testo($richiesta, 300)) . ' ';

    // 1. quello che non si vuole: si toglie dalla domanda, così «niente dolci» non diventa «un dolce»
    $vietati = [];
    if (preg_match('/\bvegan/u', $q)) $vietati = ['carne', 'pesce', 'uova', 'latte', 'miele'];
    elseif (preg_match('/\bvegetarian/u', $q)) $vietati = ['carne', 'pesce'];
    $q = preg_replace('/\b(vegan|vegetarian)\w*/u', ' ', $q);
    if (preg_match('/\bceliac/u', $q)) $vietati[] = 'glutine';
    $q = preg_replace('/\bceliac\w*/u', ' ', $q);
    $senzaFretta = preg_match('/\b(senza|nessuna|non ho|niente) fretta\b/u', $q) === 1;
    $senzaTempo = preg_match('/\b(non ho|senza) (molto |tanto |troppo )?tempo\b/u', $q) === 1;
    $q = preg_replace('/\b(senza|nessuna|non ho|niente) fretta\b|\b(non ho|senza) (molto |tanto |troppo )?tempo\b/u', ' ', $q);
    $articoli = '(?:(?:il|lo|la|i|gli|le|l|un|uno|una|di|del|dello|della|dei|degli|delle|usare|accendere|mettere|mangiare) +)*';
    $nega = '/\b(?:senza|niente|non (?:ho|mangio|voglio|uso|posso mangiare|posso usare)|(?:intoller|allerg)\w* +(?:a|al|alla|alle|agli|ai|all)) +' . $articoli . '([a-z]+)/u';
    while (preg_match($nega, $q, $m, PREG_OFFSET_CAPTURE)) {
        $vietati[] = $m[1][0];
        $da = $m[0][1];
        $a = $da + strlen($m[0][0]);
        // «senza uova e burro», «senza carne né pesce»: anche le parole legate alla prima
        while (preg_match('/\G(?: *, *| +(?:e|ne|o) +)' . $articoli . '([a-z]+)/u', $q, $altra, 0, $a)
            && !in_array($altra[1], NN_PAROLE_VUOTE, true) && !isset(NN_PORTATE[$altra[1]])
            && !preg_match('/^(veloc|presto|subito|di|senza|niente|stagion|fest)/', $altra[1])) {
            $vietati[] = $altra[1];
            $a += strlen($altra[0]);
        }
        $q = substr($q, 0, $da) . ' ' . substr($q, $a);
    }

    // 2. quello che si chiede
    $veloce = $senzaTempo || (!$senzaFretta && preg_match('/\b(veloc\w*|presto|fretta|poco tempo|subito|svelt\w*|rapid\w*)\b/u', $q) === 1);
    $stagione = null;
    foreach (['primavera' => 'primaver', 'estate' => 'estate|estiv', 'autunno' => 'autunn', 'inverno' => 'invern'] as $nome => $re) {
        if (preg_match("/\b($re)/u", $q)) $stagione = $nome;
    }
    if (!$stagione && preg_match('/\bstagion/u', $q)) $stagione = $stagioneOggi;
    $feste = [];
    foreach (['natale' => 'natal', 'pasqua' => 'pasqua', 'immacolata' => 'immacolat', 'san giuseppe' => 'giuseppe', 'san martino' => 'martino', 'carnevale' => 'carneval'] as $nome => $re) {
        if (preg_match("/\b($re)/u", $q)) $feste[] = $nome;
    }
    $festa = !$feste && preg_match('/\bfest[ae]\b/u', $q) === 1;
    $q = preg_replace('/\b(veloc\w*|presto|poco tempo|subito|svelt\w*|rapid\w*|primaver\w*|estate|estiv\w*|autunn\w*|invern\w*|stagion\w*|natal\w*|pasqua\w*|immacolat\w*|san giuseppe|san martino|carneval\w*|fest[ae]|secondo me)\b/u', ' ', $q);
    $portate = [];
    $parole = [];
    foreach (preg_split('/[^a-z]+/', $q, -1, PREG_SPLIT_NO_EMPTY) as $w) {
        if (isset(NN_PORTATE[$w])) $portate = array_merge($portate, NN_PORTATE[$w]);
        elseif (strlen($w) >= 3 && !in_array($w, NN_PAROLE_VUOTE, true)) $parole[] = $w;
    }
    $parole = array_unique($parole);

    // 3. le ricette, con i nomi degli ingredienti e quello che serve per «forno»
    $nomi = array_column(db_tutti("SELECT ri.ricetta_id, GROUP_CONCAT(i.nome, ' ; ') AS nomi FROM nn_ricetta_ingredienti ri
                                   JOIN nn_ingredienti i ON i.id = ri.ingrediente_id JOIN nn_ricette r ON r.id = ri.ricetta_id
                                   WHERE r.stato = 'pubblicata' GROUP BY ri.ricetta_id"), 'nomi', 'ricetta_id');
    $forno = [];
    foreach (db_tutti("SELECT id, titolo, passi, utensili FROM nn_ricette WHERE stato = 'pubblicata'") as $r) {
        $passi = nn_dec($r['passi']) ?? [];
        $dice = $piano($r['titolo'] . ' ' . implode(' ', array_column($passi, 'testo')) . ' ' . implode(' ', nn_dec($r['utensili']) ?? []));
        $forno[$r['id']] = in_array('forno', array_column($passi, 'luogo'), true) || preg_match('/\bforno\b|\binforn|\bsforn/u', $dice) === 1;
    }

    $lista = [];
    foreach (nn_elenco([]) as $r) {
        $titolo = $piano($r['titolo'] . ' ' . ($r['titolo_dialetto'] ?? ''));
        $cibo = $titolo . ' ; ' . $piano($nomi[$r['id']] ?? '');
        foreach ($vietati as $v) {
            $gruppo = ['uovo' => 'uova', 'latticini' => 'latte', 'lattosio' => 'latte', 'formaggi' => 'formaggio', 'alcool' => 'alcol'][$v] ?? $v;
            $si = match (true) {
                $v === 'forno' => $forno[$r['id']] ?? false,
                $v === 'dolci' || $v === 'dolce' => $r['categoria'] === 'dolci',
                isset(NN_CIBI[$gruppo]) => preg_match('/\b(' . NN_CIBI[$gruppo] . ')/u', $cibo) === 1,
                default => preg_match(nn_cerca_parola($v), $cibo) === 1,
            };
            if ($si) continue 2;
        }
        $tempo = (int) $r['tempo_preparazione'] + (int) $r['tempo_cottura'];
        $vuole = [];   // ogni richiesta riconosciuta: vera o falsa per questa ricetta
        if ($veloce) $vuole[] = $tempo > 0 && $tempo + (int) $r['tempo_attesa'] <= 30;
        if ($portate) $vuole[] = in_array($r['categoria'], $portate, true);
        if ($stagione) $vuole[] = in_array($stagione, $r['stagioni'], true);
        $sue = $piano(implode(' ', array_merge(array_column($r['festivita'], 'nome'), array_column($r['festivita'], 'chiave'))));
        if ($festa) $vuole[] = (bool) $r['festivita'];
        if ($feste) $vuole[] = (bool) array_filter($feste, fn ($f) => str_contains(str_replace('-', ' ', $sue), $f));
        $nominate = 0;
        $nelTitolo = 0;
        foreach ($parole as $w) {
            // «ho del pesce», «con la carne»: valgono tutti i pesci e le carni, non solo la parola (la colla di pesce no)
            $re = in_array($w, ['carne', 'pesce', 'formaggio', 'pasta'], true) ? '/\b(' . NN_CIBI[$w] . ')/u' : nn_cerca_parola($w);
            if (preg_match($re, str_replace('colla di pesce', 'gelatina', $cibo))) $nominate++;
            if (preg_match($re, $titolo)) $nelTitolo++;
        }
        $lista[] = ['r' => $r, 'nominate' => $nominate, 'titolo' => $nelTitolo, 'chieste' => count(array_filter($vuole)),
            'tutte' => !in_array(false, $vuole, true), 'ora' => $stagioneOggi && in_array($stagioneOggi, $r['stagioni'], true),
            'pietanza' => in_array($r['categoria'], ['salse', 'conserve', 'bevande', 'pane'], true) ? 0 : ($r['categoria'] === 'dolci' ? 1 : 2)];
    }
    // prima chi risponde a più cose; a parità quelle di stagione e le pietanze, poi il titolo (l'elenco è già in ordine)
    usort($lista, fn ($a, $b) => [$b['nominate'], $b['chieste'], $b['titolo'], $b['ora'], $b['pietanza']]
        <=> [$a['nominate'], $a['chieste'], $a['titolo'], $a['ora'], $a['pietanza']]);
    $buone = array_values(array_filter($lista, fn ($x) => $x['tutte'] && (!$parole || $x['nominate'] > 0)));
    if ($parole && $buone) $buone = array_values(array_filter($buone, fn ($x) => $x['nominate'] === $buone[0]['nominate']));
    // nessuna richiesta («cosa preparo?»): si propone quel che è di stagione
    if (!$parole && !$vietati && !$veloce && !$portate && !$stagione && !$festa && !$feste) {
        $buone = array_values(array_filter($buone, fn ($x) => $x['ora']));
    }
    return ['trovate' => (bool) $buone, 'ricette' => array_map(fn ($x) => ['slug' => $x['r']['slug'], 'titolo' => $x['r']['titolo'],
        'punti' => $x['nominate'] + $x['chieste']], array_slice($buone ?: $lista, 0, $quante))];
}

/** Contesto verificato per l'IA: la scheda della ricetta con le sue fonti, in testo breve (dossier 7.4). */
function nn_contesto_ia(?string $slug, string $domanda): string
{
    nn_tabelle();
    $righe = [];
    $r = $slug ? nn_scheda($slug, null) : null;
    if (!$r) {
        $proposta = nn_proponi($domanda, null, 1);
        // «la frittata si può fare senza uova?»: si parla proprio del piatto che «senza» scarterebbe
        if (!$proposta['trovate']) $proposta = nn_proponi(preg_replace('/\b(senza|non ho|niente)\s+\w+/iu', ' ', $domanda), null, 1);
        if ($proposta['trovate']) $r = nn_scheda($proposta['ricette'][0]['slug'], null);
    }
    $catalogo = array_map(fn ($x) => $x['titolo'], nn_elenco([]));
    $righe[] = 'Ricette del ricettario (solo queste esistono): ' . implode(', ', $catalogo) . '.';
    if ($r) {
        $ingr = array_map(fn ($i) => ($i['quantita'] !== null ? rtrim(rtrim(number_format($i['quantita'], 1, ',', ''), '0'), ',') . ' ' . $i['unita'] . ' ' : '') . $i['nome'], $r['ingredienti']);
        $righe[] = "Ricetta: {$r['titolo']}" . ($r['titolo_dialetto'] ? " ({$r['titolo_dialetto']})" : '') . ", per {$r['porzioni']} {$r['unita_porzioni']}.";
        $righe[] = 'Ingredienti: ' . implode('; ', $ingr) . '.';
        $righe[] = 'Passi: ' . implode(' ', array_map(fn ($p, $i) => ($i + 1) . ') ' . $p['testo'], $r['passi'], array_keys($r['passi'])));
        if ($r['storia'] !== '') $righe[] = 'Storia: ' . $r['storia'];
        if ($r['origine'] !== '') $righe[] = 'Origine: ' . $r['origine'];
        if ($r['consigli'] !== '') $righe[] = 'Consigli e avvisi di sicurezza (se servono, dilli sempre): ' . trim($r['verifica'] . ' ' . $r['consigli']);
        elseif ($r['verifica'] !== '') $righe[] = 'Avviso di sicurezza (dillo sempre, se serve): ' . $r['verifica'];
    }
    return mb_substr(implode("\n", $righe), 0, 6000);
}

/* ----------------------------------------- correzione una tantum del lotto 1 (fedeltà alle schede) */

/** Marca della correzione di fedeltà del lotto 1 (16/12): sette ricette rilette con le loro schede Salentonline. */
const NN_CORREZIONE_SALENTO_2 = '2026-12-16c';

/**
 * Il caricatore salta le ricette già presenti: le correzioni del lotto 1 si applicano qui, una volta sola.
 * Ogni voce scatta solo se il testo è ancora quello del seme (o è già quello nuovo): se la redazione l'ha
 * cambiato, non si tocca. L'esito va in nn_meta.
 */
function nn_correggi_salento_2(): void
{
    if (nn_marca('correzione_salento_2') === NN_CORREZIONE_SALENTO_2) return;
    try {
        nn_scrittura_esclusiva(function () {
            if (nn_marca('correzione_salento_2') === NN_CORREZIONE_SALENTO_2) return;   // riletta dentro il blocco
            $esito = ['composta-di-castagne' => nn_corr_composta_marroni()];
            foreach (nn_corr_salento_2_voci() as $slug => $voci) {
                $esito[$slug] = nn_corr_salento_2_ricetta($slug, $voci);
            }
            db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['correzione_salento_2_esito', nn_json($esito)]);
            db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['correzione_salento_2', NN_CORREZIONE_SALENTO_2]);
        });
    } catch (Throwable $e) {
        // una correzione di testi non deve fermare il ricettario: la transazione è annullata, si riprova alla richiesta successiva
        error_log('Correzione del lotto 1 non applicata: ' . $e->getMessage());
    }
}

/** Marca degli avvisi sulle uova crude (21/12). */
const NN_UOVA_CRUDE = '2026-12-21a';

/**
 * Tre dolci usano uova che non si cuociono e la nota deve dirlo a chi mangia. Al salame di Nutella l'avviso l'aveva tolto
 * per sbaglio la correzione del 16/12 (la scheda non lo dice, ma l'impasto resta crudo); agli altri due mancava. Si aggiunge
 * una volta sola, in qualunque stato sia la ricetta, dopo la frase del seme: se la redazione ha riscritto la nota, o già
 * parla di crudo, non si tocca.
 */
function nn_avvisi_uova_crude(): void
{
    if (nn_marca('uova_crude') === NN_UOVA_CRUDE) return;
    $avvisi = [   // slug => [frase del seme, avviso]
        'salame-di-nutella' => ['Non dice quanto cioccolato si scioglie e quanto si taglia a pezzi.', 'Le uova nell\'impasto sono crude.'],
        'salame-cioccolato-freddo' => ['Il burro è nell\'elenco della scheda ma non compare nel procedimento.', 'I tuorli nell\'impasto sono crudi.'],
        'ciambella-ripiena' => ['il tempo di preparazione non è dato.', 'I tuorli nella crema di ricotta sono crudi.'],
    ];
    try {
        nn_scrittura_esclusiva(function () use ($avvisi) {
            if (nn_marca('uova_crude') === NN_UOVA_CRUDE) return;   // riletta dentro il blocco
            foreach ($avvisi as $slug => [$frase, $avviso]) {
                $r = db_uno('SELECT id, verifica FROM nn_ricette WHERE slug = ?', [$slug]);
                if (!$r || str_contains($r['verifica'], 'crud') || !str_contains($r['verifica'], $frase)) continue;
                db_esegui("UPDATE nn_ricette SET verifica = ?, aggiornato = datetime('now') WHERE id = ?",
                    [str_replace($frase, "$frase $avviso", $r['verifica']), $r['id']]);
            }
            db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['uova_crude', NN_UOVA_CRUDE]);
        });
    } catch (Throwable $e) {
        error_log('Avvisi sulle uova crude non salvati: ' . $e->getMessage());
    }
}

/** Marca della pubblicazione dei lotti 2-4 (D-114). */
const NN_PUBBLICAZIONE_LOTTI = '2026-12-22a';

/**
 * Le 100 ricette dei lotti Salento 2 e Artusi, nate in «revisione», diventano pubblicate: scelta dell'amministratore del
 * 22/12/2026 (D-114). Una volta sola, dopo le correzioni dei testi. Valgono le stesse condizioni di nn_cambia_stato()
 * (almeno una fonte e la nota di verifica). Bozze e archiviate restano come sono, e una ricetta che poi la redazione
 * rimette in revisione non torna fuori da sola.
 * Nella stessa transazione, così nessuna esce senza, si aggiungono gli avvisi per chi cucina davvero (nn_avvisi_lotti()).
 */
function nn_pubblica_lotti(): void
{
    if (nn_marca('pubblicazione_lotti') === NN_PUBBLICAZIONE_LOTTI) return;
    // prima le correzioni dei testi (agiscono solo su ricette in revisione) e gli avvisi sulle uova: se una non è riuscita, si riprova quella
    if (nn_marca('correzione_artusi') !== NN_CORREZIONE_ARTUSI || nn_marca('correzione_salento_2') !== NN_CORREZIONE_SALENTO_2
        || nn_marca('uova_crude') !== NN_UOVA_CRUDE) return;
    try {
        nn_scrittura_esclusiva(function () {
            if (nn_marca('pubblicazione_lotti') === NN_PUBBLICAZIONE_LOTTI) return;   // riletta dentro il blocco
            nn_avvisi_lotti();
            foreach (['semi-salento-2.php', 'semi-artusi-primi.php', 'semi-artusi-secondi.php', 'semi-artusi-dolci.php'] as $file) {
                foreach ((require __DIR__ . '/' . $file)['ricette'] as $s) {
                    $r = db_uno("SELECT id, verifica FROM nn_ricette WHERE slug = ? AND stato = 'revisione'", [$s['slug']]);
                    if (!$r) continue;
                    if (trim((string) $r['verifica']) === '' || !db_uno('SELECT 1 FROM nn_ricetta_fonti WHERE ricetta_id = ?', [$r['id']])) {
                        error_log('Pubblicazione dei lotti: senza fonte o nota di verifica, ' . $s['slug']);
                        continue;
                    }
                    db_esegui("UPDATE nn_ricette SET stato = 'pubblicata', pubblicata_il = datetime('now'), aggiornato = datetime('now') WHERE id = ?", [$r['id']]);
                    nn_revisione('ricetta', (int) $r['id'], ['stato' => 'pubblicata', 'da' => 'revisione'], null,
                        'Pubblicazione dei lotti 2-4 scelta dall\'amministratore il 22/12/2026');
                }
            }
            db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['pubblicazione_lotti', NN_PUBBLICAZIONE_LOTTI]);
        });
    } catch (Throwable $e) {
        error_log('Pubblicazione dei lotti non riuscita: ' . $e->getMessage());
    }
}

/**
 * Avvisi di sicurezza che il libro e le schede non danno. Le uova crude si dicono nella nota di verifica, con una frase
 * sola («I tuorli … sono crudi.»): la versione Godot la cerca lì. Gli altri vanno in testa ai consigli, subito dopo il
 * procedimento. Se il campo parla già della cosa (la parola della seconda colonna) non si tocca.
 * Fonti: baccalà, D.M. Salute 17/7/2013 (96 ore a −18 °C); mandorle amare, parere EFSA sui glicosidi cianogenici (2019);
 * pomodoro, linee guida dell'Istituto Superiore di Sanità sulle conserve fatte in casa.
 */
function nn_avvisi_lotti(): void
{
    $mandorle = 'Usa solo mandorle dolci, con un po\' di aroma di mandorla se vuoi. Le mandorle amare liberano cianuro, soprattutto crude, e nessuno ha verificato che la dose di questa ricetta sia sicura, meno che mai per i bambini.';
    $voci = [   // slug, parola che dice che c'è già, campo, avviso
        ['salsa-maionese', 'crud', 'verifica', 'I due tuorli della salsa sono crudi.'],
        ['insalata-russa', 'crud', 'verifica', 'I tuorli della maionese sono crudi.'],
        ['pesce-lesso', 'crud', 'verifica', 'Nella versione decorata i tuorli della maionese sono crudi.'],
        ['carpaccio-baccala-morsello', '96 ore', 'consigli', 'Qui il baccalà resta crudo e il limone non elimina i parassiti: se non è già stato congelato, tienilo prima almeno 96 ore nel congelatore a −18 °C.'],
        ['gnocchi-polpa-ricci', 'crud', 'consigli', 'I ricci qui restano crudi: servono freschissimi e comprati da un rivenditore.'],
        ['amaretti', 'cianuro', 'consigli', $mandorle],
        ['ricciarelli-di-siena', 'cianuro', 'consigli', $mandorle],
        ['torta-di-ricotta', 'cianuro', 'consigli', $mandorle],
        ['latte-di-mandorle', 'cianuro', 'consigli', $mandorle],   // del primo lotto: era già pubblicata, senza avviso
        ['conserva-di-pomodoro-senza-sale', 'Istituto Superiore', 'consigli', 'Non rifare questo metodo in casa: è quello del libro, di più di cent\'anni fa, con la caldaia di rame e i tappi di sughero. Per la tua conserva segui le linee guida dell\'Istituto Superiore di Sanità: vasetti con il tappo nuovo, chiusi e poi bolliti coperti d\'acqua per i minuti che indicano; una volta aperti, in frigorifero per circa una settimana. Un vasetto gonfio non si assaggia. Da qui parla il libro.'],
    ];
    foreach ($voci as [$slug, $parola, $campo, $avviso]) {
        $r = db_uno('SELECT id, verifica, consigli FROM nn_ricette WHERE slug = ?', [$slug]);
        if (!$r || str_contains((string) $r[$campo], $parola)) continue;
        $testo = trim($campo === 'verifica' ? "{$r[$campo]} $avviso" : "$avviso {$r[$campo]}");
        db_esegui("UPDATE nn_ricette SET $campo = ?, aggiornato = datetime('now') WHERE id = ?", [$testo, $r['id']]);
    }
    // frasi del seme che contraddicono gli avvisi: si cambiano solo se sono ancora quelle
    $frasi = [   // slug, campo, da, a
        ['latte-di-mandorle', 'consigli', ' Le mandorle amare vanno usate in poche unità, come dice la ricetta.', ''],
        ['conserva-di-pomodoro-senza-sale', 'consigli', 'da consumare presto: aperte durano anche 12 o 13 giorni.', 'da consumare presto.'],
        ['conserva-di-pomodoro-senza-sale', 'verifica', 'casalinga va controllata prima di pubblicare la scheda [DA VERIFICARE]', 'casalinga non è verificata [DA VERIFICARE]'],
    ];
    foreach ($frasi as [$slug, $campo, $da, $a]) db_esegui("UPDATE nn_ricette SET $campo = replace($campo, ?, ?) WHERE slug = ?", [$da, $a, $slug]);
}

/** Le voci per ricetta: 'da' è il testo del seme, 'a' quello corretto. Passi: 'passo' => true cerca il testo tra i passi. */
function nn_corr_salento_2_voci(): array
{
    return [
        'carpaccio-baccala-morsello' => [
            ['campo' => 'consigli', 'da' => 'Il baccalà dev\'essere già ammollato e senza sale in eccesso: assaggia prima di salare. Servi ben freddo.',
             'a' => 'Il baccalà dev\'essere già bagnato e morbido: assaggia per vedere se è abbastanza salato e, se serve, regola di sale. Prima di servire, lascialo marinare almeno 4 ore in frigorifero.'],
            ['passo' => true, 'da' => 'Spina il baccalà e ricava i filetti.', 'a' => 'Spina il baccalà, ricava i filetti e risciacquali.'],
        ],
        'zuppa-gamberoni-minestrina' => [
            ['campo' => 'titolo', 'da' => 'Zuppa di gamberoni come brodo per la minestrina', 'a' => 'Zuppa di gamberoni come brodo per minestrina'],
            ['campo' => 'stagioni', 'da' => ['estate'], 'a' => []],
        ],
        'pastina-brodo-gallina' => [
            ['passo' => true, 'da' => 'Grattugia l\'impasto sulla grattugia: si sbriciola in pezzetti. Lasciali asciugare per 4-5 ore.',
             'a' => 'Stacca dei pezzettini d\'impasto, comprimili su una grattugia e lasciali sbriciolare. Lasciali riposare per 4-5 ore.'],
            ['passo' => true, 'da' => 'Cuoci la gallina in acqua fredda con cipolla, sedano, carota, patata e prezzemolo, schiumando.',
             'a' => 'Taglia la gallina a pezzi e cuocila in acqua fredda con cipolla, sedano, carota, patata e prezzemolo, schiumando. A cottura finita togli la gallina e le verdure dal brodo.'],
            ['passo' => true, 'da' => 'Filtra il brodo con un telo di lino e riportalo a bollore.',
             'a' => 'Filtra il brodo prima con il passino e poi con il telo di lino, e riportalo a bollore.'],
        ],
        'dolcetti-con-cioccolato' => [
            ['passo' => true, 'da' => 'Togli dal fuoco, incorpora la farina e, piano piano, il burro fuso.',
             'a' => 'Togli dal fuoco e, continuando a frustare, aggiungi lentamente la farina e il burro fuso senza far smontare il composto.'],
        ],
        'cioccolatini-gianduia' => [
            ['passo' => true, 'da' => 'Versa negli stampini e batti leggermente per far uscire le bolle.',
             'a' => 'Versa subito nello stampo, meglio appoggiato su un vassoio, e batti in modo da far uscire le bolle d\'aria.'],
            ['passo' => true, 'da' => 'Lascia rapprendere a temperatura ambiente, sforma e conserva in luogo fresco, non in frigo.',
             'a' => 'Lascia rapprendere a temperatura ambiente, sforma e conserva in una scatola in un luogo fresco.'],
        ],
        'salame-di-nutella' => [
            ['campo' => 'utensili', 'da' => ['carta forno', 'bagnomaria', 'ciotola'], 'a' => ['carta forno']],
            ['campo' => 'consigli', 'da' => 'La scheda suggerisce di servirlo con crema fredda.', 'a' => 'La scheda suggerisce di servirlo con crema pasticcera fredda.'],
            ['campo' => 'frase_fine', 'da' => 'Con una crema fredda accanto.', 'a' => 'Con una crema pasticcera fredda accanto.'],
            ['passo' => true, 'da' => 'Sbriciola finemente i biscotti tenuti da parte e spargili su un foglio di carta forno.',
             'a' => 'Sbriciola finemente i biscotti tenuti da parte e spargili su un foglio di carta da forno o alluminio.'],
        ],
        'buche-de-noel' => [
            ['campo' => 'descrizione', 'da' => 'Rotolo di pasta biscotto al limone ripieno di panna e composta di castagne al Grand Marnier.',
             'a' => 'Rotolo di pasta biscotto al limone ripieno di panna e composta di marroni al Grand Marnier.'],
            ['campo' => 'storia', 'da' => 'Ricetta di Clarissa Quarta pubblicata da Salentonline: la scheda la dice equivalente del nostro tronchetto di Natale, con ripieno di crema di castagne.',
             'a' => 'Ricetta di Clarissa Quarta pubblicata da Salentonline: la scheda la dice equivalente del nostro tronchetto di Natale, con ripieno di crema di marroni.'],
            ['campo' => 'frase_fine', 'da' => 'Decorato con la panna rimasta.', 'a' => 'Decorato con ciuffetti di panna montata.'],
            ['passo' => true, 'da' => 'Rovescia su un panno umido, arrotola e lascia raffreddare circa 40 minuti.',
             'a' => 'Rovescia su un canovaccio umido, arrotola e mettilo in frigorifero per circa 40 minuti.'],
            ['passo' => true, 'da' => 'Monta la panna e unisci la composta di castagne mescolata con il Grand Marnier.',
             'a' => 'Monta la panna e unisci la composta di marroni mescolata con il Grand Marnier.'],
            ['passo' => true, 'da' => 'Srotola, spalma, riarrotola; copri con la panna rimasta o taglia in 2-3 pezzi e decora.',
             'a' => 'Srotola, spalma, riarrotola; copri con la crema rimasta o taglia in 2-3 pezzi per traverso e ricopri con la crema. In tutti e due i casi decora con ciuffetti di panna montata.'],
        ],
    ];
}

/** Cambia un valore solo se è ancora quello del seme. Ritorna 'ok', 'gia' (già nuovo) o 'saltato'. */
function nn_corr_valore(mixed &$valore, mixed $da, mixed $a): string
{
    if ($valore === $da) { $valore = $a; return 'ok'; }
    if ($valore === $a) return 'gia';
    return 'saltato';
}

/** Applica le voci a una ricetta ancora in revisione. Scrive solo se almeno una voce è 'ok'. */
function nn_corr_salento_2_ricetta(string $slug, array $voci): array|string
{
    $r = db_uno('SELECT id, stato, passi, verifica, titolo, descrizione, storia, consigli, frase_inizio, frase_fine, utensili, stagioni FROM nn_ricette WHERE slug = ?', [$slug]);
    if (!$r || $r['stato'] !== 'revisione') return 'assente o non in revisione';
    $c = [
        'titolo' => (string) $r['titolo'], 'descrizione' => (string) $r['descrizione'], 'storia' => (string) $r['storia'],
        'consigli' => (string) $r['consigli'], 'frase_inizio' => (string) $r['frase_inizio'], 'frase_fine' => (string) $r['frase_fine'],
        'verifica' => (string) $r['verifica'], 'utensili' => nn_dec($r['utensili']) ?? [], 'stagioni' => nn_dec($r['stagioni']) ?? [],
        'passi' => nn_dec($r['passi']) ?? [],
    ];
    $esito = [];
    foreach ($voci as $n => $v) {
        if (!empty($v['passo'])) {
            $trovati = array_keys(array_filter($c['passi'], fn ($p) => ($p['testo'] ?? null) === $v['da']));
            if (count($trovati) === 1) {
                $c['passi'][$trovati[0]]['testo'] = $v['a'];
                $esito[$n] = 'ok';
            } else {
                $nuovo = array_filter($c['passi'], fn ($p) => ($p['testo'] ?? null) === $v['a']);
                $esito[$n] = $nuovo ? 'gia' : 'saltato';
            }
            continue;
        }
        $esito[$n] = nn_corr_valore($c[$v['campo']], $v['da'], $v['a']);
    }
    if (in_array('ok', $esito, true)) {
        db_esegui(
            'UPDATE nn_ricette SET titolo = ?, descrizione = ?, storia = ?, consigli = ?, frase_inizio = ?, frase_fine = ?, verifica = ?, utensili = ?, stagioni = ?, passi = ? WHERE id = ?',
            [$c['titolo'], $c['descrizione'], $c['storia'], $c['consigli'], $c['frase_inizio'], $c['frase_fine'], $c['verifica'],
             nn_json($c['utensili']), nn_json($c['stagioni']), nn_json($c['passi']), $r['id']]
        );
    }
    return $esito;
}

/** Composta di castagne → di marroni (scheda 144). Cambia nome e slug dell'ingrediente, non i suoi collegamenti (per id). */
function nn_corr_composta_marroni(): string
{
    $vecchio = db_uno('SELECT id, nome FROM nn_ingredienti WHERE slug = ?', ['composta-di-castagne']);
    if (!$vecchio) return 'assente';
    if ($vecchio['nome'] !== 'Composta di castagne') return 'saltato';   // nome cambiato dalla redazione
    if (!nn_corr_ricetta('buche-de-noel')) return 'saltato';             // ricetta non più in revisione: il testo resta com'è
    if (db_uno('SELECT 1 FROM nn_ingredienti WHERE slug = ?', ['composta-di-marroni'])) return 'saltato';
    db_esegui('UPDATE nn_ingredienti SET slug = ?, nome = ? WHERE id = ?', ['composta-di-marroni', 'Composta di marroni', $vecchio['id']]);
    return 'ok';
}

/* ----------------------------------------- testi per chi gioca (lib/testi-gioco.php) */

/**
 * Chi gioca non deve leggere rimandi alle fonti né note di lavoro, e i nomi devono essere quelli di oggi. Una volta sola
 * (nn_meta.testi_gioco), dopo semine e correzioni: database nuovi e in uso arrivano agli stessi testi. Un valore cambia
 * solo se è ancora quello di prima (impronta) o se contiene ancora una nota interna: un ritocco pulito della redazione resta.
 * Gli indirizzi (slug), la nota di verifica e le fonti non si toccano.
 */
// i giri di correzioni, in ordine: segno in nn_meta => [versione, file]
const NN_TESTI_GIOCO = ['testi_gioco' => ['2026-12-29a', 'testi-gioco.php'], 'testi_gioco_2' => ['2026-12-29b', 'testi-gioco-2.php'],
    'testi_gioco_3' => ['2026-12-29c', 'testi-gioco-3.php']];
const NN_NOTA_INTERNA = '/DA VERIFICARE|\bfont[ei]\b|\blibro\b|\bscheda\b|redazion|Artusi|Salentonline|Wikipedia|ricetta n\.|Claude/iu';

function nn_testi_gioco(): void
{
    foreach (NN_TESTI_GIOCO as $segno => [$versione, $file]) {
        if (nn_marca($segno) === $versione) continue;
        try {
            nn_scrittura_esclusiva(function () use ($segno, $versione, $file) {
                if (nn_marca($segno) === $versione) return;   // riletta dentro il blocco
                $esito = ['saltati' => [], 'assenti' => []];
                foreach (require __DIR__ . '/' . $file as $slug => $voci) nn_testi_ricetta($slug, $voci, $esito);
                db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', [$segno . '_esito', nn_json($esito)]);
                // se manca qualche ricetta (un lotto non ancora seminato) si riprova alla prossima richiesta
                if (!$esito['assenti']) db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', [$segno, $versione]);
            });
        } catch (Throwable $e) {
            error_log('Testi per chi gioca non applicati: ' . $e->getMessage());
        }
        if (nn_marca($segno) !== $versione) return;   // il giro dopo parte dal risultato di questo
    }
}

/** Il valore nuovo se quello attuale è ancora quello di prima (o ha una nota interna), altrimenti quello attuale. */
function nn_testo_nuovo(string $attuale, array $voce, string $dove, array &$esito): string
{
    [$impronta, $nuovo] = $voce;
    if (substr(md5($attuale), 0, 8) === $impronta || preg_match(NN_NOTA_INTERNA, $attuale)) return $nuovo;
    if ($attuale !== $nuovo) $esito['saltati'][] = $dove;
    return $attuale;
}

function nn_testi_ricetta(string $slug, array $voci, array &$esito): void
{
    $r = db_uno('SELECT * FROM nn_ricette WHERE slug = ?', [$slug]);
    if (!$r) { $esito['assenti'][] = $slug; return; }
    $id = (int) $r['id'];
    $titoloPrima = (string) $r['titolo'];

    $campi = [];
    foreach ($voci['c'] ?? [] as $k => $v) $campi[$k] = nn_testo_nuovo((string) $r[$k], $v, "$slug.$k", $esito);
    if (($campi['titolo_dialetto'] ?? null) === '') $campi['titolo_dialetto'] = null;
    foreach ($voci['l'] ?? [] as $k => [$impronta, $nuovo]) {
        if (substr(md5(nn_json(nn_dec($r[$k]) ?? [])), 0, 8) === $impronta) $campi[$k] = nn_json($nuovo);
        else $esito['saltati'][] = "$slug.$k";
    }
    if (!empty($voci['p'])) {
        $passi = nn_dec($r['passi']) ?? [];
        foreach ($voci['p'] as $n => $cambi) {
            if (!isset($passi[$n])) { $esito['saltati'][] = "$slug.passo$n"; continue; }
            foreach ($cambi as $k => $v) {
                $testo = nn_testo_nuovo((string) ($passi[$n][$k] ?? ''), $v, "$slug.passo$n.$k", $esito);
                $passi[$n][$k] = $k === 'timer' ? ((int) $testo ?: null) : $testo;
            }
        }
        $campi['passi'] = nn_json($passi);
    }
    if (!empty($voci['P'])) {
        [$impronta, $nuovi] = $voci['P'];
        if (substr(md5(implode("\n", array_column(nn_dec($r['passi']) ?? [], 'testo'))), 0, 8) === $impronta) $campi['passi'] = nn_json($nuovi);
        else $esito['saltati'][] = "$slug.passi";
    }
    if (!empty($voci['n']) && !str_contains((string) $r['verifica'], $voci['n'])) $campi['verifica'] = trim($r['verifica'] . ' ' . $voci['n']);
    if ($campi) {
        $set = implode(', ', array_map(fn ($k) => "$k = ?", array_keys($campi)));
        db_esegui("UPDATE nn_ricette SET $set, aggiornato = datetime('now') WHERE id = ?", [...array_values($campi), $id]);
    }

    // le immagini generate prendono titolo e testo alternativo dal nome della ricetta
    if (isset($campi['titolo']) && $campi['titolo'] !== $titoloPrima) {
        db_esegui("UPDATE nn_media SET titolo = REPLACE(titolo, ?, ?), didascalia = REPLACE(didascalia, ?, ?), alt = REPLACE(alt, ?, ?)
                   WHERE entita = 'ricetta' AND entita_id = ? AND archivio LIKE 'piatto-ia%'",
            [$titoloPrima, $campi['titolo'], $titoloPrima, $campi['titolo'], $titoloPrima, $campi['titolo'], $id]);
    }

    $righe = db_tutti('SELECT ri.*, i.nome FROM nn_ricetta_ingredienti ri JOIN nn_ingredienti i ON i.id = ri.ingrediente_id
                       WHERE ri.ricetta_id = ? ORDER BY ri.ordine', [$id]);
    $impronta = fn (array $g) => substr(md5($g['nome'] . '|' . $g['unita'] . '|' . $g['nota']), 0, 8);
    $ingrediente = function (string $nome): int {
        $g = db_uno('SELECT id FROM nn_ingredienti WHERE slug = ?', [nn_slug($nome)])
            ?: db_uno('SELECT id FROM nn_ingredienti WHERE nome = ? COLLATE NOCASE', [$nome]);
        return $g ? (int) $g['id'] : nn_salva_ingrediente(['slug' => nn_slug($nome), 'nome' => $nome], null);
    };
    foreach ($voci['i'] ?? [] as $n => [$prima, $nuova]) {
        $g = $righe[$n] ?? null;
        if (!$g || ($impronta($g) !== $prima && !preg_match(NN_NOTA_INTERNA, $g['nome'] . ' ' . $g['nota']))) { $esito['saltati'][] = "$slug.ingrediente$n"; continue; }
        db_esegui('UPDATE nn_ricetta_ingredienti SET ingrediente_id = ?, quantita = ?, unita = ?, nota = ? WHERE ricetta_id = ? AND ordine = ?',
            [isset($nuova['nome']) ? $ingrediente($nuova['nome']) : $g['ingrediente_id'],
             array_key_exists('quantita', $nuova) ? $nuova['quantita'] : $g['quantita'],
             $nuova['unita'] ?? $g['unita'], $nuova['nota'] ?? $g['nota'], $id, $g['ordine']]);
    }
    foreach ($voci['togli'] ?? [] as $n => $prima) {
        $g = $righe[$n] ?? null;
        if ($g && $impronta($g) === $prima) db_esegui('DELETE FROM nn_ricetta_ingredienti WHERE ricetta_id = ? AND ordine = ?', [$id, $g['ordine']]);
        else $esito['saltati'][] = "$slug.togli$n";
    }
    foreach ($voci['a'] ?? [] as $g) {
        $iid = $ingrediente($g['nome']);
        if (db_uno('SELECT 1 FROM nn_ricetta_ingredienti WHERE ricetta_id = ? AND ingrediente_id = ?', [$id, $iid])) continue;
        $ordine = 1 + (int) db_uno('SELECT COALESCE(MAX(ordine), -1) AS m FROM nn_ricetta_ingredienti WHERE ricetta_id = ?', [$id])['m'];
        db_esegui('INSERT INTO nn_ricetta_ingredienti (ricetta_id, ordine, ingrediente_id, quantita, unita, nota) VALUES (?, ?, ?, ?, ?, ?)',
            [$id, $ordine, $iid, $g['quantita'], $g['unita'], $g['nota']]);
    }

    if (!empty($voci['v'])) {
        $varianti = db_tutti('SELECT * FROM nn_varianti WHERE ricetta_id = ? ORDER BY id', [$id]);
        foreach ($voci['v'] as $n => $cambi) {
            if (!isset($varianti[$n])) { $esito['saltati'][] = "$slug.variante$n"; continue; }
            foreach ($cambi as $k => $v) {
                db_esegui("UPDATE nn_varianti SET $k = ? WHERE id = ?", [nn_testo_nuovo((string) $varianti[$n][$k], $v, "$slug.variante$n.$k", $esito), $varianti[$n]['id']]);
            }
        }
    }
}

/* ------------------------------------------------------------------ solo ricette da fonti libere */

const NN_SOLO_LIBERE = '2026-12-29a';

/** Mette in archivio, una volta sola, le ricette di lib/ricette-nascoste.php: il gioco e l'IA vedono solo le pubblicate. */
function nn_solo_ricette_libere(): void
{
    if (nn_marca('solo_libere') === NN_SOLO_LIBERE) return;
    try {
        nn_scrittura_esclusiva(function () {
            if (nn_marca('solo_libere') === NN_SOLO_LIBERE) return;   // riletta dentro il blocco
            $assenti = 0;
            foreach (require __DIR__ . '/ricette-nascoste.php' as $slug) {
                $r = db_uno('SELECT id, stato FROM nn_ricette WHERE slug = ?', [$slug]);
                if (!$r) { $assenti++; continue; }
                if ($r['stato'] === 'archiviata') continue;
                db_esegui("UPDATE nn_ricette SET stato = 'archiviata', aggiornato = datetime('now') WHERE id = ?", [$r['id']]);
                nn_revisione('ricetta', (int) $r['id'], ['stato' => 'archiviata', 'da' => $r['stato']], null, 'Fonte non libera: esce dal gioco.');
            }
            if (!$assenti) db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['solo_libere', NN_SOLO_LIBERE]);
        });
    } catch (Throwable $e) {
        error_log('Ricette non libere non messe in archivio: ' . $e->getMessage());
    }
}

/** Classici salentini riscritti da fonti libere (lib/semi-classici.php): entrano già pubblicati, una volta sola. */
const NN_SEMI_CLASSICI = '2026-12-29a';
function nn_semina_classici(): void
{
    try {
        nn_semina_lotto('semi-classici.php', 'semi_classici', NN_SEMI_CLASSICI);
    } catch (Throwable $e) {
        error_log('Classici non caricati: ' . $e->getMessage());
    }
}

/**
 * I classici nuovi ereditano la foto del piatto identico uscito dal gioco (nuovo => vecchio), una volta sola. La riga di
 * nn_media si sposta, perché una foto si vede solo se è di una ricetta pubblicata. Chi ha già una foto non si tocca.
 */
const NN_FOTO_CLASSICI = '2026-12-29a';
function nn_foto_classici(): void
{
    if (nn_marca('foto_classici') === NN_FOTO_CLASSICI) return;
    try {
        nn_scrittura_esclusiva(function () {
            if (nn_marca('foto_classici') === NN_FOTO_CLASSICI) return;   // riletta dentro il blocco
            $da = ['pittule-salentine' => 'pittule', 'purceddhruzzi-di-natale' => 'purceddhruzzi', 'pasticciotto-leccese' => 'pasticciotto',
                'mustazzoli' => 'mustaccioli', 'cuddhura-con-l-uovo' => 'puddhiche-cu-loe', 'ciceri-e-tria-salentini' => 'ciceri-e-tria',
                'fave-bianche-e-cicorie' => 'fave-e-cicorie', 'sagne-ncannulate-al-pomodoro' => 'sagne-ncannulate', 'polpo-alla-pignatta' => 'polpo-a-pignata',
                'zuppa-gallipolina' => 'zuppa-di-pesce-gallipoli', 'agnello-al-forno-alla-leccese' => 'agnello-patate-forno', 'friselle-di-casa' => 'frisa',
                'taralli-al-vino-bianco' => 'taralli-finocchio'];
            foreach ($da as $nuovo => $vecchio) {
                $n = db_uno('SELECT id, immagine_id FROM nn_ricette WHERE slug = ?', [$nuovo]);
                $v = db_uno('SELECT id, immagine_id FROM nn_ricette WHERE slug = ?', [$vecchio]);
                if (!$n || !$v || $n['immagine_id'] !== null || $v['immagine_id'] === null) continue;
                db_esegui("UPDATE nn_media SET entita_id = ? WHERE id = ? AND entita = 'ricetta'", [$n['id'], $v['immagine_id']]);
                db_esegui('UPDATE nn_ricette SET immagine_id = ? WHERE id = ?', [$v['immagine_id'], $n['id']]);
                db_esegui('UPDATE nn_ricette SET immagine_id = NULL WHERE id = ?', [$v['id']]);
            }
            db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['foto_classici', NN_FOTO_CLASSICI]);
        });
    } catch (Throwable $e) {
        error_log('Foto dei classici non spostate: ' . $e->getMessage());
    }
}

/**
 * Attese che i passi dicono e la scheda non riportava (minuti; il minimo detto: «uno o due giorni» è un giorno).
 * «Diverse ore» (ciarlotta) e «qualche ora» (pasticcio di maccheroni) non hanno un numero: restano senza.
 */
const NN_ATTESE = '2026-12-29a';

function nn_attese_scritte(): void
{
    if (nn_marca('attese_scritte') === NN_ATTESE) return;
    try {
        nn_scrittura_esclusiva(function () {
            if (nn_marca('attese_scritte') === NN_ATTESE) return;   // riletta dentro il blocco
            $attese = ['nocino' => 40 * 1440, 'rosolio-di-cedro' => 24 * 1440 /* 8 giorni + 1 + 15 */, 'conserva-di-aranci' => 3 * 1440,
                'vitello-tonnato' => 1440, 'ciambelle-ossia-buccellati' => 16 * 60 /* due lievitate di 8 ore */, 'biscotti-teneri' => 1440,
                'sapa' => 1440, 'pollo-alla-cacciatora' => 30];
            $assenti = 0;
            foreach ($attese as $slug => $minuti) {
                if (!db_uno('SELECT id FROM nn_ricette WHERE slug = ?', [$slug])) { $assenti++; continue; }
                // solo dove è vuoto: quello scritto a mano in redazione resta
                db_esegui("UPDATE nn_ricette SET tempo_attesa = ?, aggiornato = datetime('now') WHERE slug = ? AND tempo_attesa IS NULL", [$minuti, $slug]);
            }
            if (!$assenti) db_esegui('INSERT OR REPLACE INTO nn_meta (chiave, valore) VALUES (?, ?)', ['attese_scritte', NN_ATTESE]);
        });
    } catch (Throwable $e) {
        error_log('Attese non scritte: ' . $e->getMessage());
    }
}
