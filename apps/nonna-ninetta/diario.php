<?php
/**
 * Il diario dell'apertura del gioco (lo scrive diario.js): serve a capire perché non si carica su un dispositivo che
 * da qui non si vede. Eseguita da gate.php, solo dopo l'accesso. Tiene le ultime 200 righe di soli dati tecnici in
 * _privato/dati/nonna-diario.txt (niente nome, niente indirizzo IP); si legge con il flusso «Leggi il diario».
 */
declare(strict_types=1);
require_once TORNIL_PRIVATO . '/db.php'; // utente_corrente()

const DIARIO_RIGHE = 200;

if (utente_corrente() === null) rispondi_json(['ok' => false], 401);
// solo richieste della pagina stessa: un altro sito non può mandare JSON senza il permesso del browser
if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST'
    || !str_starts_with((string) ($_SERVER['CONTENT_TYPE'] ?? ''), 'application/json')
    || !in_array($_SERVER['HTTP_SEC_FETCH_SITE'] ?? 'same-origin', ['same-origin', 'none'], true)) {
    rispondi_json(['ok' => false], 405);
}
session_write_close();

$d = json_decode((string) file_get_contents('php://input', false, null, 0, 4000), true);
if (!is_array($d)) rispondi_json(['ok' => false], 400);

$riga = ['quando' => gmdate('Y-m-d H:i:s')];
foreach (['giro' => 8, 'pagina' => 8, 'evento' => 40, 'secondi' => 10, 'dettaglio' => 300, 'browser' => 60, 'grafica' => 120] as $campo => $max) {
    $v = $d[$campo] ?? '';
    $v = is_scalar($v) ? (string) $v : '';
    $v = preg_replace(['~/p/[^/\s]+~', '/[\x00-\x1F\x7F]+/'], ['/p/…', ' '], $v) ?? '';
    $riga[$campo] = mb_substr($v, 0, $max);
}

$file = TORNIL_PRIVATO . '/dati/nonna-diario.txt';
$righe = is_file($file) ? (file($file, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) ?: []) : [];
$righe[] = json_encode($riga, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
file_put_contents($file, implode("\n", array_slice($righe, -DIARIO_RIGHE)) . "\n", LOCK_EX);
rispondi_json(['ok' => true]);
