<?php
/**
 * Il servizio del ricettario di Nonna Ninetta. Lo esegue gate.php (dopo l'accesso, o dal link pubblico in sola lettura).
 *
 * Letture (GET, ?azione=…): elenco, scheda, categorie, ingredienti, territori, media, mio, proponi.
 * Scritture personali (POST JSON con X-CSRF-Token): stato, preparata, scoperta, importa_locale.
 * Redazione (solo amministratore, POST con X-CSRF-Token): red.elenco, red.ricetta, red.salva_ricetta, red.stato,
 * red.salva_ingrediente, red.salva_fonte, red.salva_territorio, red.salva_variante, red.carica_media (multipart),
 * red.elimina_media, red.revisioni, red.catalogo.
 *
 * Risposte: { ok: true, … } oppure { ok: false, errore } con un codice HTTP adatto.
 */
declare(strict_types=1);
require_once __DIR__ . '/lib/ricettario.php';

$u = defined('TORNIL_APP_PUBBLICA') ? null : utente_corrente();
$metodo = $_SERVER['REQUEST_METHOD'] ?? 'GET';
$azione = (string) ($_GET['azione'] ?? '');

/** Corpo JSON fino a 256 KB (una ricetta lunga supera il limite di leggi_json). */
function nn_corpo(): array
{
    $grezzo = file_get_contents('php://input', false, null, 0, 262144);
    $d = json_decode($grezzo ?: '', true);
    return is_array($d) ? $d : [];
}

function nn_serve_account(?array $u): array
{
    if ($u === null) rispondi_json(['ok' => false, 'errore' => 'Per questa funzione serve un account di tornil.'], 401);
    return $u;
}

function nn_controlla_post(): void
{
    if (!origine_valida() || !csrf_valido($_SERVER['HTTP_X_CSRF_TOKEN'] ?? null)) {
        rispondi_json(['ok' => false, 'errore' => 'Richiesta non valida: ricarica la pagina.'], 403);
    }
}

/**
 * Risposta JSON con ETag, solo per «tutte» (centinaia di KB rifatti a ogni apertura del gioco). L'impronta è quella del
 * contenuto intero: cambia se cambia una ricetta, un'immagine, una fonte, ma anche se cambia l'account o la stagione
 * (la risposta dice «account» e «redazione»). Se il browser la rimanda in If-None-Match si risponde 304 senza corpo.
 * Cache-Control «private, no-cache»: il browser tiene la copia ma la fa sempre confermare, e una cache condivisa non
 * la tiene. L'ETag è «debole» (W/) e si confronta senza i suffissi che alcuni server aggiungono comprimendo (-gzip).
 * Il fetch del gioco (leggi() in gioco.js) non cambia: il browser aggiunge If-None-Match da solo e, su 304, consegna
 * al gioco la copia che ha, con stato 200.
 */
function nn_rispondi_con_etag(array $dati): never
{
    $json = json_encode($dati, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    $etag = 'W/"' . substr(sha1($json), 0, 32) . '"';
    intestazioni_sicurezza();
    header_remove('Pragma');
    header_remove('Expires');
    header('Cache-Control: private, no-cache');
    header('Vary: Cookie');
    header('ETag: ' . $etag);
    $chiesti = preg_split('/\s*,\s*/', trim((string) ($_SERVER['HTTP_IF_NONE_MATCH'] ?? ''))) ?: [];
    foreach ($chiesti as $c) {
        if (preg_replace('/-(gzip|br|deflate)"$/', '"', preg_replace('/^W\//', '', $c)) === substr($etag, 2)) {
            http_response_code(304);
            exit;
        }
    }
    http_response_code(200);
    header('Content-Type: application/json; charset=utf-8');
    echo $json;
    exit;
}

function nn_stagione_oggi(): string
{
    $m = (int) date('n');
    return match (true) { $m >= 3 && $m <= 5 => 'primavera', $m >= 6 && $m <= 8 => 'estate', $m >= 9 && $m <= 11 => 'autunno', default => 'inverno' };
}

try {
    /* ------------------------------------------------------------ letture */
    if ($metodo === 'GET') {
        switch ($azione) {
            case '':
            case 'elenco':
                $f = array_intersect_key($_GET, array_flip(['q', 'categoria', 'classificazione', 'stagione', 'festivita', 'difficolta', 'tempo', 'ingrediente', 'territorio']));
                rispondi_json(['ok' => true, 'ricette' => nn_elenco($f), 'stagione_oggi' => nn_stagione_oggi(),
                               'account' => $u !== null, 'redazione' => nn_e_redazione($u)]);
            case 'scheda':
                $r = nn_scheda(nn_testo($_GET['slug'] ?? '', 80), $u);
                if (!$r) rispondi_json(['ok' => false, 'errore' => 'Ricetta non trovata.'], 404);
                rispondi_json(['ok' => true, 'ricetta' => $r]);
            case 'tutte':
                // Tutte le schede pubblicate in una volta: il gioco le tiene in memoria per cucinare senza attese.
                $schede = array_values(array_filter(array_map(fn ($r) => nn_scheda($r['slug'], null), nn_elenco([]))));
                nn_rispondi_con_etag(['ok' => true, 'ricette' => $schede, 'categorie' => nn_categorie(), 'stagione_oggi' => nn_stagione_oggi(),
                                      'account' => $u !== null, 'redazione' => nn_e_redazione($u)]);
            case 'categorie':
                rispondi_json(['ok' => true, 'categorie' => nn_categorie()]);
            case 'ingredienti':
                rispondi_json(['ok' => true, 'ingredienti' => nn_ingredienti()]);
            case 'territori':
                rispondi_json(['ok' => true, 'territori' => nn_territori()]);
            case 'mio':
                rispondi_json(['ok' => true] + nn_mio(nn_serve_account($u)));
            case 'proponi':
                rispondi_json(['ok' => true] + nn_proponi((string) ($_GET['q'] ?? ''), nn_stagione_oggi()));
            case 'media':
                $m = nn_media_visibile(nn_int($_GET['id'] ?? null) ?? 0, $u);
                $file = $m ? nn_cartella_media() . '/' . basename((string) $m['archivio']) : '';
                if (!$m || !is_file($file)) rispondi_json(['ok' => false, 'errore' => 'Immagine non trovata.'], 404);
                // &m=1: miniatura larga 400 px in WebP per le carte del gioco (blocco 6); se il server non sa farla, l'originale
                if (($_GET['m'] ?? '') === '1' && ($mini = nn_miniatura_media($file)) !== null) { $file = $mini; $m['mime'] = 'image/webp'; }
                intestazioni_sicurezza();
                header('Content-Type: ' . $m['mime']);
                header('Content-Length: ' . filesize($file));
                header('Cache-Control: private, max-age=86400');
                header('X-Content-Type-Options: nosniff');
                readfile($file);
                exit;
        }
        rispondi_json(['ok' => false, 'errore' => 'Azione sconosciuta.'], 400);
    }

    if ($metodo !== 'POST') rispondi_json(['ok' => false, 'errore' => 'Metodo non consentito.'], 405);
    nn_controlla_post();
    $u = nn_serve_account($u);

    /* ------------------------------------------------------------ redazione */
    if (str_starts_with($azione, 'red.')) {
        if (!nn_e_redazione($u)) rispondi_json(['ok' => false, 'errore' => 'Solo la redazione può farlo.'], 403);
        if ($azione === 'red.carica_media') {
            $id = nn_carica_media($_FILES['file'] ?? [], $_POST, $u);
            rispondi_json(['ok' => true, 'id' => $id]);
        }
        $d = nn_corpo();
        switch ($azione) {
            case 'red.elenco':
                rispondi_json(['ok' => true, 'ricette' => nn_elenco(['stato' => $d['stato'] ?? '', 'q' => $d['q'] ?? ''], true)]);
            case 'red.catalogo':
                nn_tabelle();
                rispondi_json(['ok' => true, 'categorie' => nn_categorie(), 'ingredienti' => nn_ingredienti(true), 'territori' => nn_territori(),
                               'fonti' => db_tutti('SELECT * FROM nn_fonti ORDER BY titolo COLLATE NOCASE'),
                               'luoghi' => NN_LUOGHI, 'azioni' => NN_AZIONI, 'classi' => NN_CLASSI, 'stagioni' => NN_STAGIONI, 'stati' => NN_STATI]);
            case 'red.ricetta':
                $r = nn_scheda(nn_testo($d['slug'] ?? '', 80), $u);
                if (!$r) rispondi_json(['ok' => false, 'errore' => 'Ricetta non trovata.'], 404);
                rispondi_json(['ok' => true, 'ricetta' => $r]);
            case 'red.salva_ricetta':
                // un corpo come {"ricetta":"x"} non è una ricetta: errore chiaro (422) e non un TypeError
                if (!is_array($d['ricetta'] ?? null)) nn_errore('La ricetta non è nel formato giusto.');
                $pdo = db();
                $pdo->beginTransaction();
                try {
                    $id = nn_salva_ricetta($d['ricetta'], $u, nn_testo($d['nota'] ?? '', 300));
                    $pdo->commit();
                } catch (Throwable $e) { $pdo->rollBack(); throw $e; }
                rispondi_json(['ok' => true, 'id' => $id, 'slug' => db_uno('SELECT slug FROM nn_ricette WHERE id = ?', [$id])['slug']]);
            case 'red.stato':
                nn_cambia_stato(nn_int($d['id'] ?? null) ?? 0, (string) ($d['stato'] ?? ''), $u, nn_testo($d['nota'] ?? '', 300));
                rispondi_json(['ok' => true]);
            case 'red.salva_ingrediente':
                rispondi_json(['ok' => true, 'id' => nn_salva_ingrediente($d, $u)]);
            case 'red.salva_fonte':
                rispondi_json(['ok' => true, 'id' => nn_salva_fonte($d, $u)]);
            case 'red.salva_territorio':
                rispondi_json(['ok' => true, 'id' => nn_salva_territorio($d, $u)]);
            case 'red.salva_variante':
                rispondi_json(['ok' => true, 'id' => nn_salva_variante($d, $u)]);
            case 'red.elimina_media':
                nn_elimina_media(nn_int($d['id'] ?? null) ?? 0, $u);
                rispondi_json(['ok' => true]);
            case 'red.revisioni':
                $entita = nn_testo($d['entita'] ?? 'ricetta', 20);
                rispondi_json(['ok' => true, 'revisioni' => db_tutti(
                    'SELECT r.id, r.nota, r.creato, u.username AS autore FROM nn_revisioni r LEFT JOIN utenti u ON u.id = r.autore_id
                     WHERE r.entita = ? AND r.entita_id = ? ORDER BY r.id DESC LIMIT 50', [$entita, nn_int($d['id'] ?? null) ?? 0])]);
        }
        rispondi_json(['ok' => false, 'errore' => 'Azione sconosciuta.'], 400);
    }

    /* ------------------------------------------------------------ stato personale */
    $d = nn_corpo();
    $rid = function () use ($d): int {
        $r = db_uno("SELECT id FROM nn_ricette WHERE slug = ? AND stato = 'pubblicata'", [nn_testo($d['slug'] ?? '', 80)]);
        if (!$r) nn_errore('Ricetta non trovata.');
        return (int) $r['id'];
    };
    nn_tabelle();
    switch ($azione) {
        case 'stato':
            nn_imposta_stato($u, $rid(), (string) ($d['stato'] ?? ''), !empty($d['attivo']));
            rispondi_json(['ok' => true] + nn_mio($u));
        case 'preparata':
            $nuova = nn_registra_preparazione($u, $rid(), nn_int($d['porzioni'] ?? null, 1, 500));
            rispondi_json(['ok' => true, 'registrata' => $nuova]);
        case 'scoperta':
            nn_registra_scoperta($u, (string) ($d['tipo'] ?? ''), (string) ($d['chiave'] ?? ''));
            rispondi_json(['ok' => true]);
        case 'importa_locale':
            // Le ricette finite salvate nel browser dalla versione precedente del gioco (localStorage «ninetta»).
            // I vecchi nomi corti diventano gli indirizzi nuovi; ciò che non si riconosce si ignora.
            $vecchi = ['frisa' => 'friselle-di-casa', 'fave' => 'fave-bianche-e-cicorie', 'pittule' => 'pittule-salentine',
                       'ciceri' => 'ciceri-e-tria-salentini', 'sagne' => 'sagne-ncannulate-al-pomodoro', 'pasticciotto' => 'pasticciotto-leccese'];
            $fatte = 0;
            foreach (array_slice(is_array($d['fatte'] ?? null) ? $d['fatte'] : [], 0, 50) as $k) {
                $slug = is_string($k) ? ($vecchi[$k] ?? nn_slug($k)) : '';   // una voce che non è un testo si ignora
                $r = db_uno("SELECT id FROM nn_ricette WHERE slug = ? AND stato = 'pubblicata'", [$slug]);
                if (!$r) continue;
                db_esegui("INSERT OR IGNORE INTO nn_stato_utente (utente_id, ricetta_id, stato) VALUES (?, ?, 'preparata')", [$u['id'], $r['id']]);
                $fatte++;
            }
            rispondi_json(['ok' => true, 'importate' => $fatte] + nn_mio($u));
    }
    rispondi_json(['ok' => false, 'errore' => 'Azione sconosciuta.'], 400);
} catch (ErroreRicettario $e) {
    rispondi_json(['ok' => false, 'errore' => $e->getMessage()], 422);
} catch (Throwable $e) {
    // qualunque altro guasto (tipi sbagliati, database occupato…): i dettagli vanno nel registro del server, mai nella risposta
    error_log('Nonna Ninetta, ricettario.php [' . $azione . ']: ' . get_class($e) . ': ' . $e->getMessage() . ' (' . basename($e->getFile()) . ':' . $e->getLine() . ')');
    rispondi_json(['ok' => false, 'errore' => 'Qualcosa non ha funzionato: riprova fra poco.'], 500);
}
