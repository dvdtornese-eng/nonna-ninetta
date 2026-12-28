<?php
/**
 * Nonna Ninetta risponde alle domande con l'IA del portale (Google Gemini, la stessa chiave dell'assistente).
 * Viene eseguita da gate.php solo dopo l'accesso (le funzioni del nucleo sono già caricate).
 *
 *   GET  /apps/nonna-ninetta/chiedi.php        → { ok, attiva }  (attiva = chiave IA configurata)
 *   POST /apps/nonna-ninetta/chiedi.php (JSON) → { ok, testo }
 *        corpo: { domanda, slug, contesto, storia: [{role: user|assistant, content}] }   intestazione: X-CSRF-Token
 *
 * Risposte ancorate al ricettario (dossier 7.4): il contesto verificato lo costruisce il SERVER dalla scheda
 * della ricetta (slug) o dalla ricetta più vicina alla domanda, con le sue fonti. Il browser non può iniettare fatti.
 * Le risposte sono mostrate nel gioco con l'etichetta «risposta scritta dall'IA» (trasparenza).
 *
 * Dal link pubblico non risponde (serve un account): il gioco usa allora le risposte già pronte della nonna.
 * Le istruzioni del personaggio stanno qui, sul server: il browser manda solo domanda e contesto.
 */
declare(strict_types=1);
require_once TORNIL_PRIVATO . '/assistente.php';
require_once __DIR__ . '/lib/ricettario.php';

const NONNA_ISTRUZIONI = "Sei Nonna Ninetta, nonna cuoca del Salento che vive in una masseria vicino a Otranto. "
    . "Parli italiano semplice e caldo con qualche parola salentina (\"beddhu meu\", \"bedda mia\", \"mena!\", \"sciamu\"), senza esagerare. "
    . "Rispondi in massimo 3 frasi brevi (al massimo 55 parole), testo semplice senza elenchi né markdown. "
    . "Per ricette, ingredienti, dosi, storia e origini usa SOLO il «Ricettario verificato» che ricevi nel messaggio. "
    . "Non inventare ricette, dosi, date, luoghi, nomi o fonti. Se l'informazione non c'è nel ricettario, dillo chiaramente "
    . "(\"questo nel mio ricettario non c'è\") e al massimo dai un consiglio pratico generico, dicendo che vale in generale. "
    . "Chi ti scrive sta giocando: non parlare mai di fonti, redazione, verifiche, schede da controllare o lavori in corso. "
    . "Se la domanda non riguarda la cucina rispondi con affetto in una frase e riporta il discorso in cucina. "
    . "Se ti chiedono se sei una persona o un programma, rispondi con sincerità che sei un personaggio del gioco e che le risposte le scrive un'intelligenza artificiale.";
const NONNA_LIMITE_MINUTO = 6;
const NONNA_LIMITE_GIORNO = 80;
// tetto di tutto il gioco in 24 ore, per tutti gli utenti insieme: protegge la quota gratuita dell'IA, che è una sola
// (D-104; il numero è una scelta prudente, da rivedere guardando il consumo vero della quota)
const NONNA_LIMITE_GLOBALE_GIORNO = 300;
// secondi che si aspetta ogni modello: due modelli in fila fanno al massimo ~40 s (prima 45 s × 2)
const NONNA_ATTESA_IA = 20;

$u = utente_corrente();
if ($u === null) {
    rispondi_json(['ok' => false, 'errore' => 'Per parlare con la nonna serve un account di tornil.'], 401);
}

$cfg = ia_config();
$attiva = $cfg['api_key'] !== '';
$metodo = $_SERVER['REQUEST_METHOD'] ?? 'GET';

if ($metodo === 'GET') {
    rispondi_json(['ok' => true, 'attiva' => $attiva]);
}
if ($metodo !== 'POST') {
    ia_json_err(405, 'Metodo non consentito.');
}
ia_controlla_richiesta();                       // origine e token CSRF
if (!$attiva) {
    ia_json_err(503, 'Adesso la nonna risponde solo con quello che c\'è nel ricettario.');
}
// La sessione si tiene aperta (e bloccata) finché lo script non la chiude: aspettando l'IA per decine di secondi ogni
// altra richiesta della stessa persona (ricettario, salvataggi) resterebbe in coda. Utente e token sono già letti:
// da qui in poi la sessione non serve più.
session_write_close();

/** Testo pulito dai caratteri di controllo e tagliato a $max caratteri. */
function nonna_testo(mixed $v, int $max): string
{
    $s = preg_replace('/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/u', '', is_string($v) ? $v : '') ?? '';
    return mb_substr(trim($s), 0, $max);
}

$d = ia_leggi_json();
$domanda = nonna_testo($d['domanda'] ?? '', 400);
if ($domanda === '') {
    ia_json_err(400, 'Domanda vuota.');
}
$contesto = nonna_testo($d['contesto'] ?? '', 300);   // solo dove si trova nel gioco (passo, schermata)
$slug = nonna_testo($d['slug'] ?? '', 80);
// il contesto verificato viene dal database, non dal browser
try {
    $ricettario = nn_contesto_ia($slug !== '' ? $slug : null, $domanda);
} catch (Throwable $e) {
    $ricettario = '';
}

// ultimi scambi della conversazione (al massimo 8), che deve cominciare con una domanda
$storia = [];
foreach (array_slice(is_array($d['storia'] ?? null) ? $d['storia'] : [], -8) as $m) {
    if (!is_array($m)) continue;
    $testo = nonna_testo($m['content'] ?? '', 600);
    if ($testo === '') continue;
    $ruolo = ($m['role'] ?? '') === 'assistant' ? 'assistant' : 'user';
    if (!$storia && $ruolo === 'assistant') continue;
    $storia[] = ['role' => $ruolo, 'content' => $testo];
}
$storia[] = ['role' => 'user', 'content' => "Ricettario verificato:\n" . ($ricettario !== '' ? $ricettario : '(vuoto)') . "\n\n"
    . ($contesto !== '' ? "Nel gioco: $contesto\n\n" : '') . "Domanda: $domanda"];

// limiti propri del gioco, separati da quelli della chat dell'assistente
$db = ia_db();
$chiave = 'nonna:' . $u['username'];
if (ia_eventi_recenti($db, $chiave, 60) >= NONNA_LIMITE_MINUTO
    || ia_eventi_recenti($db, $chiave, 86400) >= NONNA_LIMITE_GIORNO) {
    ia_json_err(429, 'Troppe domande in poco tempo.');
}
// tetto globale: tutte le domande del gioco nelle ultime 24 ore (le chiavi «nonna:<utente>» di eventi_limite)
if ((int) ia_q($db, "SELECT COUNT(*) FROM eventi_limite WHERE chiave LIKE 'nonna:%' AND ts > ?", [time() - 86400])->fetchColumn() >= NONNA_LIMITE_GLOBALE_GIORNO) {
    ia_json_err(429, 'La nonna oggi ha risposto a tante domande ed è un po\' stanca: riprova domani, beddhu meu.');
}
ia_registra_evento($db, $chiave);

$cfg['istruzioni'] = NONNA_ISTRUZIONI;
$cfg['max_token_risposta'] = 4096; // margine per il ragionamento del modello: la risposta resta corta per le istruzioni
$cfg['timeout'] = NONNA_ATTESA_IA;

try {
    $esito = ia_chiama_ia($cfg, $storia);
} catch (ErroreIA $e) {
    ia_registra_errore('Nonna Ninetta: ' . $e->getMessage());
    $codice = $e->getCode();
    if ($codice === 429) ia_json_err(429, 'La nonna oggi ha risposto a tante domande: riprova domani.');
    if ($codice === 451) ia_json_err(422, 'Domanda non accettata dai filtri.');
    ia_json_err(502, 'L\'IA non ha risposto.');
}
ia_registra_consumo($db, (string) $u['username'], $esito['token_in'], $esito['token_out']);
rispondi_json(['ok' => true, 'testo' => mb_substr($esito['testo'], 0, 1200)]);
