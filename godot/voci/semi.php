<?php
// Scrive in JSON tutte le ricette dei semi (lib/semi*.php, con le correzioni), in qualunque stato, passando dalle stesse
// funzioni del sito su un database usa e getta: il database vero non si tocca.
//   php semi.php <copia del codice di _privato di tornil, con dati/ vuota> <uscita.json>
declare(strict_types=1);
[, $privato, $uscita] = $argv;
if (is_file("$privato/dati/tornil.sqlite")) { fwrite(STDERR, "La cartella dati deve essere vuota: non si usa un database esistente.\n"); exit(1); }
require "$privato/db.php";
require __DIR__ . '/../../apps/nonna-ninetta/lib/ricettario.php';
nn_tabelle();
$admin = ['id' => 1, 'ruolo' => 'admin', 'admin' => 1];
$schede = [];
foreach (db_tutti('SELECT slug, stato FROM nn_ricette ORDER BY slug') as $r) {
    $s = nn_scheda($r['slug'], $admin);
    if (!$s) { $s = db_uno('SELECT * FROM nn_ricette WHERE slug = ?', [$r['slug']]); foreach (['passi', 'festivita'] as $c) $s[$c] = nn_dec($s[$c]); }
    $schede[] = $s;
}
file_put_contents($uscita, json_encode(['ricette' => $schede], JSON_UNESCAPED_UNICODE));
echo count($schede), " ricette\n";
