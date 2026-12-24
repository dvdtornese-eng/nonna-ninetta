<?php
/**
 * Spedisce alla pagina i file grossi del gioco (motore e pacchi) meglio di come farebbe il cancello del sito, che lo esegue
 * dopo aver controllato chi chiede (gate.php, anche dal link pubblico):
 * - il motore viaggia in Brotli, un quarto più leggero del gzip, ai browser che lo capiscono;
 * - un file spedito resta in memoria un anno: il suo indirizzo contiene l'impronta del contenuto, quindi se cambia il file
 *   cambia l'indirizzo. Prima, dopo un'ora, a ogni apertura si richiedevano tutti per sentirsi dire «è uguale».
 *
 * GET ?n=<nome>&v=<impronta del file>[&b=<impronta del gemello .br>]. L'impronta si ricontrolla qui: durante una
 * pubblicazione i file cambiano uno alla volta, e uno sbagliato tenuto un anno non si aggiusterebbe più. Se qualcosa non
 * torna risponde 404 e scarichi.js chiede il file per la strada di sempre. L'intestazione X-Ninetta dice «sono io».
 */
declare(strict_types=1);

// finché la sessione è aperta PHP mette in fila le richieste della stessa persona, e qui ne arrivano cinque insieme
if (session_status() === PHP_SESSION_ACTIVE) session_write_close();

/** Il parametro se è una stringa della forma giusta, sennò ''. */
function spedisci_dato(string $nome, string $forma): string
{
    $v = $_GET[$nome] ?? '';
    return is_string($v) && preg_match($forma, $v) === 1 ? $v : '';
}

function spedisci_uguale(string $file, string $impronta): bool
{
    return $impronta !== '' && is_file($file) && str_starts_with((string) hash_file('sha256', $file), $impronta);
}

$nome = spedisci_dato('n', '/^[a-z0-9-]+(\.wasm\.gz|\.pck\.gz|\.pck)$/D');
$file = __DIR__ . '/' . $nome;
$gemello = preg_replace('/\.gz$/D', '.br', $file);
$capisce = preg_match('/\bbr\b(?!\s*;\s*q=0(\.0*)?\s*(,|$))/i', (string) ($_SERVER['HTTP_ACCEPT_ENCODING'] ?? '')) === 1;
$brotli = $nome !== '' && $gemello !== $file && $capisce && spedisci_uguale($gemello, spedisci_dato('b', '/^[0-9a-f]{10}$/D'));
if ($brotli) $file = $gemello;
elseif ($nome === '' || !spedisci_uguale($file, spedisci_dato('v', '/^[0-9a-f]{10}$/D'))) {
    http_response_code(404);
    header('Content-Type: text/plain; charset=utf-8');
    header('Cache-Control: private, no-store');
    exit('Pagina non trovata.');
}

// niente ricompressione e niente file intero nella memoria di PHP
ini_set('zlib.output_compression', '0');
while (ob_get_level() > 0) ob_end_clean();
header('X-Ninetta: 1');
header('Content-Type: application/octet-stream');
header('Cache-Control: private, max-age=31536000, immutable');
header('Vary: Accept-Encoding');
header_remove('Pragma');
header_remove('Expires');
if ($brotli) header('Content-Encoding: br');
header('Content-Length: ' . filesize($file));
if (($_SERVER['REQUEST_METHOD'] ?? 'GET') !== 'HEAD') readfile($file);
