<?php
/**
 * Ricette aggiunte il 15/12/2026 (blocco B8, lotto 1), caricate da nn_semina_salento_2() anche su un ricettario già pieno:
 * entra solo ciò che manca (per slug o chiave), nulla di ciò che la redazione ha già scritto viene toccato.
 *
 * Fonte unica di questo lotto: le schede di Salentonline.it (Clio, Lecce), ognuna con il suo autore. Claude le ha aperte
 * e lette una per una il 15/12/2026 e ha riscritto ingredienti e procedimento con parole proprie. Le dosi sono quelle
 * della scheda; dove la scheda non le dà, la quantità resta vuota. «q.b.» compare solo dove lo scrive la scheda.
 * Nessuna storia, data o leggenda aggiunta: «storia» riporta solo ciò che la scheda dice.
 *
 * STATO: tutte le ricette entrano in «revisione», quindi restano nascoste finché la redazione non le approva.
 * Classificazione: «tradizionale» o «variante» per i piatti salentini presentati come tali; «moderna» per i dolci
 * e le bevande che la scheda offre come ricetta di casa o d'autore senza legarli alla tradizione del Salento
 * (torte al cacao, salami di cioccolato, plum cake, bûche): la redazione decide se tenerli nel ricettario.
 *
 * Scartata in questo lotto: la scheda 136, «Lavatu (Lievito madre)» (Luciana Pisanello, Parabita): non è un piatto
 * e non ha dosi, solo un rapporto fra farina e acqua.
 */
declare(strict_types=1);

$verifica = 'Una sola fonte (scheda Salentonline.it), aperta e letta da Claude il 15/12/2026; testo riscritto. Revisione della redazione da fare.';
$verificaPorz = $verifica . ' La scheda non dice per quante persone: il numero delle porzioni è provvisorio.';
$fonte = fn (int $id, string $titolo, string $autore, string $rif = '', string $nota = '') => [
    'chiave' => 'salentonline-' . $id, 'tipo' => 'sito', 'titolo' => $titolo . ' (scheda ricetta)', 'autore' => $autore,
    'ente' => 'Salentonline.it, il portale del Salento (Clio, Lecce)', 'url' => 'http://www.salentonline.it/ricette/dettagli.php?id_elemento=' . $id,
    'riferimento' => $rif, 'consultata' => '2026-12-15',
    'note' => trim(($rif !== '' ? 'La scheda dice che la ricetta è tratta da: ' . $rif . '. Il libro non è stato consultato direttamente. ' : '') . $nota),
];
$i = fn (string $nome, $q = null, string $u = '', ?string $slug = null, bool $fac = false, string $nota = '') =>
    array_filter(['slug' => $slug, 'nome' => $nome, 'quantita' => $q, 'unita' => $u, 'facoltativo' => $fac ?: null, 'nota' => $nota ?: null], fn ($v) => $v !== null);
$p = fn (string $testo, string $luogo, string $azione, ?int $timer = null, string $nota = '') =>
    array_filter(['testo' => $testo, 'luogo' => $luogo, 'azione' => $azione, 'timer' => $timer, 'nota' => $nota ?: null], fn ($v) => $v !== null);
$rus = 'La cucina rusciara, a cura di A. E. Foscarini (Conte Editore)';
$blu = 'Blu di Puglia di Lilli Maiolo (Conte Editore)';
// ingredienti già nel catalogo: stesso slug, niente doppioni
$olio = fn ($q = null, $u = '') => ['slug' => 'olio-evo', 'nome' => 'Olio extravergine d\'oliva', 'quantita' => $q, 'unita' => $u];
$sale = ['slug' => 'sale', 'nome' => 'Sale'];
$pepe = ['slug' => 'pepe', 'nome' => 'Pepe nero'];
$aglio = fn ($q = null, $u = 'spicchi') => ['slug' => 'aglio', 'nome' => 'Aglio', 'quantita' => $q, 'unita' => $q ? $u : ''];
$cipolla = fn ($q = null, $u = '') => ['slug' => 'cipolla', 'nome' => 'Cipolla', 'quantita' => $q, 'unita' => $u];
$peperoncino = ['nome' => 'Peperoncino piccante'];
$prezzemolo = fn ($q = null, $u = '') => ['nome' => 'Prezzemolo', 'quantita' => $q, 'unita' => $q ? $u : ''];
$uova = fn ($q = null, $u = '') => ['slug' => 'uova', 'nome' => 'Uova', 'quantita' => $q, 'unita' => $q ? $u : ''];
$zucchero = fn ($q = null, $u = 'g') => ['slug' => 'zucchero', 'nome' => 'Zucchero', 'quantita' => $q, 'unita' => $q ? $u : ''];
$farina = fn ($q = null, $u = 'g') => ['slug' => 'farina', 'nome' => 'Farina', 'quantita' => $q, 'unita' => $q ? $u : ''];
$burro = fn ($q = null, $u = 'g') => ['slug' => 'burro', 'nome' => 'Burro', 'quantita' => $q, 'unita' => $q ? $u : ''];
$limone = fn ($q = null, $u = '') => ['slug' => 'limone', 'nome' => 'Limone', 'quantita' => $q, 'unita' => $q ? $u : ''];
$pomodorini = fn ($q = null, $u = '') => ['slug' => 'pomodorini', 'nome' => 'Pomodorini', 'quantita' => $q, 'unita' => $u];

$S = [
    'categorie' => [['minestre', 'Minestre e brodi'], ['bevande', 'Bevande e liquori']],
    // I territori già presenti non si toccano: il caricamento inserisce solo quelli che mancano.
    'territori' => [
        ['slug' => 'lecce', 'provincia' => 'Lecce', 'comune' => 'Lecce', 'lat' => 40.35, 'lon' => 18.17, 'descrizione' => 'Capoluogo della provincia di Lecce.'],
        ['slug' => 'gallipoli', 'provincia' => 'Lecce', 'comune' => 'Gallipoli', 'lat' => 40.06, 'lon' => 17.99, 'descrizione' => 'Città della costa ionica del Salento.'],
        ['slug' => 'sannicola', 'provincia' => 'Lecce', 'comune' => 'Sannicola', 'lat' => 40.09, 'lon' => 18.07, 'descrizione' => 'Comune della provincia di Lecce.'],
    ],
    'fonti' => [],
    'ricette' => [],
];
// $R(ricetta, fonte [, territorio]): registra la fonte e accoda la ricetta in «revisione» (nascosta fino all'approvazione).
$R = function (array $r, array $f, string $terr = 'salento') use (&$S, $verifica) {
    $S['fonti'][$f['chiave']] = $f;
    $S['ricette'][] = $r + ['verifica' => $verifica, 'stato' => 'revisione', 'unita_porzioni' => 'persone',
        'territori' => [['slug' => $terr, 'legame' => 'diffusione']],
        // ogni ricetta è legata alla sua scheda: senza fonte una ricetta non si pubblica
        'fonti' => [['chiave' => $f['chiave'], 'supporta' => 'Ingredienti, dosi e procedimento, riscritti con parole nostre a partire da questa scheda.']]];
};

/* ======================================================= ANTIPASTI */
$R(['slug' => 'carpaccio-baccala-morsello', 'titolo' => 'Carpaccio di baccalà morsello', 'categoria' => 'antipasti', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 2, 'tempo_preparazione' => 20, 'tempo_attesa' => 240, 'stagioni' => [],
    'verifica' => $verificaPorz,
    'descrizione' => 'Baccalà già dissalato, tagliato a fettine sottilissime e lasciato marinare in olio, limone, aglio e peperoncino.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline come antipasto.', 'origine' => 'Salento.',
    'utensili' => ['coltello affilato', 'piatto da portata'], 'tecniche' => ['marinatura a freddo'],
    'consigli' => 'Il baccalà dev\'essere già bagnato e morbido: assaggia per vedere se è abbastanza salato e, se serve, regola di sale. Prima di servire, lascialo marinare almeno 4 ore in frigorifero.',
    'frase_inizio' => 'Il baccalà qui non si cuoce: si affetta sottile e lo cuociono limone e riposo.', 'frase_fine' => 'Freddo, con il suo olio.',
    'colori' => ['#f1e6d0', '#7a9a3f', '#d9b13b'],
    'ingredienti' => [$i('Baccalà morsello già dissalato', 500, 'g'), $aglio(2), $peperoncino, $prezzemolo(), $olio(), $i('Origano', null, '', 'origano'), $i('Succo di limone', 2, 'limoni'), $sale],
    'passi' => [$p('Spina il baccalà, ricava i filetti e risciacquali.', 'tavola', 'cut'),
        $p('Affetta i filetti sottilissimi con un coltello ben tagliente e disponili in un piatto.', 'tavola', 'cut'),
        $p('Copri con olio a filo, l\'aglio a lamelle, il peperoncino, il prezzemolo tritato e l\'origano.', 'tavola', 'pour'),
        $p('Versa il succo dei due limoni e assaggia per decidere se serve altro sale.', 'tavola', 'taste'),
        $p('Lascia marinare in frigorifero per almeno quattro ore, poi servi.', 'cantina', 'wait', 14400)]],
    $fonte(87, 'Carpaccio di baccalà morsello', 'Antonio Piceci'));

$R(['slug' => 'rivoltata-cime-rape-uova-patate', 'titolo' => 'Rivoltata di cime di rape, uova e patate', 'titolo_dialetto' => 'rreutàta', 'categoria' => 'antipasti', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_preparazione' => 20, 'stagioni' => ['autunno', 'inverno'],
    'verifica' => $verificaPorz . ' Tempo di cottura non dato dalla scheda.',
    'descrizione' => 'Cime di rapa e patate a fettine stufate nel tegame con aglio e peperoncino, chiuse da uova sbattute con pecorino.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline; la scheda riporta il nome dialettale «rreutàta».', 'origine' => 'Salento.',
    'utensili' => ['casseruola', 'ciotola', 'frusta o forchetta'], 'tecniche' => ['stufatura'],
    'consigli' => 'Della cima di rapa si usano i cuori e le foglie più tenere. Se il fondo si asciuga troppo si aggiunge qualche mestolo di acqua bollente.',
    'frase_inizio' => 'Cime di rapa e patate nello stesso tegame: poi le uova chiudono tutto.', 'frase_fine' => 'Calda, appena le uova si sono rapprese.',
    'colori' => ['#4f7a3a', '#e8cf8a', '#d9a05b'],
    'ingredienti' => [$i('Cime di rapa', 1, 'kg'), $i('Patate', 300, 'g', 'patate'), $uova(6), $i('Pecorino dolce grattugiato'), $olio(.5, 'bicchiere'), $aglio(1), $peperoncino, $sale],
    'passi' => [$p('Pulisci le cime di rapa tenendo i cuori e le foglie tenere. Affetta le patate sottili.', 'tavola', 'cut'),
        $p('Metti cime e patate nella casseruola con l\'olio, l\'aglio a lamelle, sale e peperoncino.', 'focolare', 'stir'),
        $p('Cuoci a fuoco moderato; se si asciuga aggiungi un mestolo di acqua bollente alla volta.', 'focolare', 'wait'),
        $p('Sbatti le uova con il pecorino e un pizzico di sale e versale nel tegame a verdure cotte.', 'focolare', 'pour'),
        $p('Quando le uova sono rapprese, porta in tavola ben calda.', 'sala', 'plate')]],
    $fonte(89, 'Rivoltata di cime di rape, uova e patate', 'Antonio Piceci'));

/* ======================================================= MINESTRE E BRODI */
$R(['slug' => 'brodo-ripieno', 'titolo' => 'Brodo ripieno', 'categoria' => 'minestre', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'stagioni' => ['inverno'],
    'verifica' => $verifica . ' Tempi di cottura del brodo non dati dalla scheda. L\'aglio sta nel procedimento ma non nell\'elenco della fonte.',
    'descrizione' => 'Brodo di vitello con polpettine di carne lessa cotte dentro e, alla fine, uova sbattute con parmigiano fatte rapprendere nel brodo.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['pentola grande', 'colino', 'ciotola'], 'tecniche' => ['brodo di carne', 'polpettine nel brodo'],
    'consigli' => 'La carne parte dall\'acqua fredda; il sale si mette dopo cinque minuti. Col brodo filtrato si fanno anche altre minestre.',
    'frase_inizio' => 'Brodo di carne, polpettine e uova: la minestra delle feste.', 'frase_fine' => 'Calda, con il parmigiano sopra.',
    'colori' => ['#e0b44c', '#a65a3a', '#f1e6d0'],
    'ingredienti' => [$i('Muscolo di vitello', 1, 'kg'), $i('Pancia di vitello', 1, 'kg'), $cipolla(1, 'grande'), $i('Patata', 1, 'grande', 'patate'), $i('Prezzemolo', 1, 'ciuffo', null, false, 'legato con il filo'), $i('Sedano', 1, 'costa', 'sedano'), $i('Carota', 1, 'pezzo'), $sale,
        $i('Carne lessa mista', 300, 'g', null, false, 'per le polpettine'), array_merge($uova(1), ['nota' => 'per le polpettine']), $i('Pangrattato'), $prezzemolo(), $i('Parmigiano grattugiato', null, '', null, false, 'per le polpettine'), $aglio(.5),
        array_merge($uova(6), ['nota' => 'per finire il brodo']), $i('Parmigiano grattugiato', 6, 'cucchiai', null, false, 'per le uova'), $i('Prezzemolo', 1, 'cucchiaio', null, false, 'tritato, per le uova')],
    'passi' => [$p('Metti la carne in acqua fredda con cipolla, patata, sedano, carota e il prezzemolo legato. Porta a bollore.', 'focolare', 'water'),
        $p('Dopo cinque minuti sala. Cuoci finché la carne è tenera, poi filtra il brodo.', 'focolare', 'wait'),
        $p('Trita 300 g di carne lessa mista e impastala con un uovo, pangrattato, prezzemolo, parmigiano e mezzo spicchio d\'aglio.', 'tavola', 'knead'),
        $p('Forma palline piccole e sode e cuocile nel brodo che bolle per 8-10 minuti.', 'focolare', 'shape', 600),
        $p('Sbatti sei uova con sei cucchiai di parmigiano, sale e un cucchiaio di prezzemolo, versa nel brodo e mescola finché si rapprendono.', 'focolare', 'stir'),
        $p('Servi calda.', 'sala', 'plate')]],
    $fonte(106, 'Brodo ripieno', 'Antonio Piceci'));

$R(['slug' => 'zuppa-frutti-di-mare-diavola', 'titolo' => 'Zuppa di frutti di mare piccanti alla diavola', 'categoria' => 'minestre', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 2, 'stagioni' => [],
    'verifica' => $verifica . ' Tempi non dati dalla scheda. «Noci»: la scheda scrive solo «noci» fra i frutti di mare, senza spiegare di quale mollusco si tratti. La scheda dice «olio d\'oliva», qui extravergine: da confermare.',
    'descrizione' => 'Cozze, noci, vongole e fasolari aperti «a lampa» con aglio, finocchietto e peperoncino; si serve con pane raffermo tostato e fritto.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['casseruola larga', 'colino', 'padella'], 'tecniche' => ['apertura dei molluschi a lampa'],
    'consigli' => 'Il pane fritto va aggiunto a tavola, per non farlo ammorbidire. La scheda elenca fra gli ingredienti anche l\'olio al peperoncino ma non dice quando usarlo: la redazione deve chiarirlo.',
    'frase_inizio' => 'Una zuppa di mare con il diavolo in corpo: peperoncino, pepe e finocchietto.', 'frase_fine' => 'Il pane fritto sopra, all\'ultimo.',
    'colori' => ['#c8402f', '#e8cf8a', '#2f5a6b'],
    'ingredienti' => [$i('Cozze', 700, 'g'), $i('Noci (frutti di mare)', 1, 'kg', null, false, 'così scritto nella scheda'), $i('Vongole', 1, 'kg'), $i('Fasolari', 1, 'kg'), $aglio(2), $i('Finocchietto selvatico', 1, 'cucchiaino'),
        $olio(2, 'cucchiai'), $i('Olio al peperoncino'), $i('Peperoncino secco', 1, 'cucchiaino'), $i('Peperoncini freschi interi', 2), $i('Pepe nero in grani', 1, 'cucchiaio'),
        $prezzemolo(), $i('Pomodori', 50, 'g'), $sale, $i('Pane raffermo', 5, 'fette'), $olio(.5, 'bicchiere')],
    'passi' => [$p('Metti i molluschi nella casseruola con l\'aglio, il finocchietto, due cucchiai d\'olio, il peperoncino secco, uno o due peperoncini freschi interi, i grani di pepe, il prezzemolo e 50 g di pomodori a pezzetti.', 'focolare', 'stir'),
        $p('Versa quattro mestoli di acqua bollente e lascia che i molluschi si aprano.', 'focolare', 'water'),
        $p('Filtra il liquido, sgusci i molluschi e rimettili nel loro brodo.', 'tavola', 'pick'),
        $p('Tosta le cinque fette di pane, tagliale a dadini e friggile in mezzo bicchiere d\'olio con un po\' di peperoncino. Scolale su carta.', 'focolare', 'fry'),
        $p('Servi la zuppa calda con il pane fritto aggiunto a tavola.', 'sala', 'plate')]],
    $fonte(114, 'Zuppa di frutti di mare piccanti alla diavola', 'Antonio Piceci'));

$R(['slug' => 'zuppa-gamberoni-minestrina', 'titolo' => 'Zuppa di gamberoni come brodo per minestrina', 'categoria' => 'minestre', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_cottura' => 10, 'stagioni' => [],
    'verifica' => $verifica . ' Quantità di pasta e di sale non date dalla scheda.',
    'descrizione' => 'Gamberoni rosolati e poi cotti in un sugo leggero di pomodorini, cipollotto e basilico, che fa da brodo per una pastina.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline. La scheda dice che il brodo serve per cuocerci una minestrina di pasta piccola.', 'origine' => 'Salento.',
    'utensili' => ['padella larga o casseruola'], 'tecniche' => ['rosolatura', 'brodo di pesce veloce'],
    'consigli' => 'Per fare la minestrina non si spegne il fuoco: si aggiunge la pasta cruda e altra acqua bollente salata.',
    'frase_inizio' => 'Dodici gamberoni, pochi pomodorini e un brodo che profuma di mare.', 'frase_fine' => 'Con la pastina dentro, bollente.',
    'colori' => ['#e0704a', '#c8402f', '#7a9a3f'],
    'ingredienti' => [$i('Gamberoni freschi', 12), $olio(.5, 'bicchiere'), $prezzemolo(), $aglio(1), $i('Basilico', 2, 'foglie', 'basilico'), $pomodorini(300, 'g'), $i('Cipollotto fresco', 1, 'piccolo'), $sale, $peperoncino, $i('Pasta piccola per minestrina')],
    'passi' => [$p('Rosola i gamberoni nell\'olio da entrambi i lati e tienili da parte.', 'focolare', 'fry'),
        $p('Nello stesso olio metti i pomodorini pelati e senza semi, l\'aglio schiacciato, il cipollotto ad anelli, il sale e un tocco di peperoncino.', 'focolare', 'stir'),
        $p('Rimetti i gamberoni, aggiungi due mestoli di acqua bollente e il basilico spezzettato, e cuoci circa 10 minuti.', 'focolare', 'wait', 600),
        $p('Per la minestrina, aggiungi la pasta cruda e altra acqua bollente salata senza spegnere il fuoco, e cuoci fino a cottura.', 'focolare', 'stir')]],
    $fonte(116, 'Zuppa di gamberoni come brodo per minestrina', 'Antonio Piceci'));

$R(['slug' => 'pastina-brodo-gallina', 'titolo' => 'Pastina fatta in casa col brodo di gallina', 'categoria' => 'minestre', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_attesa' => 240, 'stagioni' => ['inverno'],
    'verifica' => $verificaPorz . ' La scheda non dà la quantità della gallina né i tempi di cottura.',
    'descrizione' => 'Impasto di semola, uova, prezzemolo e pecorino grattugiato a briciole, lasciato asciugare e cotto nel brodo di gallina.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['grattugia', 'pentola', 'telo di lino'], 'tecniche' => ['pasta fresca a briciole', 'brodo di gallina'],
    'consigli' => 'Il riposo dell\'impasto grattugiato è di 4-5 ore. Il brodo si filtra con un telo di lino e si schiuma durante la cottura.',
    'frase_inizio' => 'La pastina si grattugia a mano e il brodo è di gallina ruspante.', 'frase_fine' => 'Parmigiano sopra, e a tavola.',
    'colori' => ['#e8cf8a', '#d9a05b', '#7a9a3f'],
    'ingredienti' => [$i('Farina di semola', 500, 'g'), $uova(4, 'intere'), $i('Tuorlo', 1), $prezzemolo(4, 'cucchiai tritati'), $i('Pecorino stagionato grattugiato', 80, 'g'), $sale, $pepe,
        $i('Gallina ruspante piccola'), $cipolla(), $i('Sedano', 1, 'costa piccola', 'sedano'), $i('Carota', 1, 'piccola'), $i('Patata', 1, '', 'patate'), $prezzemolo(), $i('Parmigiano grattugiato')],
    'passi' => [$p('Disponi la semola a fontana; al centro metti le quattro uova intere e il tuorlo, il prezzemolo, il pecorino, sale e pepe. Impasta.', 'tavola', 'knead'),
        $p('Stacca dei pezzettini d\'impasto, comprimili su una grattugia e lasciali sbriciolare. Lasciali riposare per 4-5 ore.', 'tavola', 'wait', 14400),
        $p('Taglia la gallina a pezzi e cuocila in acqua fredda con cipolla, sedano, carota, patata e prezzemolo, schiumando. A cottura finita togli la gallina e le verdure dal brodo.', 'focolare', 'water'),
        $p('Filtra il brodo prima con il passino e poi con il telo di lino, e riportalo a bollore.', 'focolare', 'pour'),
        $p('Cuoci la pastina nel brodo, poi servi con il parmigiano.', 'focolare', 'stir')]],
    $fonte(103, 'Pastina fatta in casa col brodo di gallina', 'Antonio Piceci'));

/* ======================================================= PRIMI DI PASTA */
$R(['slug' => 'conchigliette-ragu-cernia', 'titolo' => 'Conchigliette fatte in casa con il ragù di cernia', 'titolo_dialetto' => 'scaddhozze', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 1, 'stagioni' => [],
    'verifica' => $verifica . ' La scheda non dà la quantità di pasta né i tempi.',
    'descrizione' => 'Pasta fatta in casa a forma di piccole conchiglie irregolari, cotta nel ragù bianco di cernia e mangiata col cucchiaio.',
    'storia' => 'La scheda spiega che le «scaddhozze» erano le orecchiette venute male: si fanno piccole e irregolari e si fanno asciugare. Versione di Antonio Piceci.', 'origine' => 'Salento.',
    'utensili' => ['casseruola', 'cucchiaio'], 'tecniche' => ['pasta fresca', 'ragù di pesce bianco'],
    'consigli' => 'La scheda abbina un vino rosso giovane, servito a temperatura ambiente.',
    'frase_inizio' => 'Le scaddhozze sono le orecchiette storte: ma nel ragù di cernia sono perfette.', 'frase_fine' => 'Col cucchiaio, che il sugo è bianco e abbondante.',
    'colori' => ['#f1e6d0', '#d9a05b', '#7a9a3f'],
    'ingredienti' => [$i('Cernia', 1, 'kg'), $olio(.5, 'bicchiere'), $aglio(.5), $i('Pomodori «te pendula»', 100, 'g'), $i('Cipolla porraia (sponzale)', 1, 'piccola'), $i('Basilico', 2, 'foglie', 'basilico'), $i('Vino bianco secco', 1, 'bicchiere'), $peperoncino, $prezzemolo(3, 'cucchiai tritati'), $i('Scaddhozze (pasta fatta in casa)')],
    'passi' => [$p('Taglia la cernia a pezzi e mettila in casseruola con l\'olio, mezzo spicchio d\'aglio a lamelle, i pomodori a spicchi, lo sponzale ad anelli e il basilico.', 'focolare', 'stir'),
        $p('Fai rosolare, sfuma col vino bianco e prosegui con mestoli di acqua bollente: il sugo resta bianco.', 'focolare', 'pour'),
        $p('Togli le spine dal pesce, rimetti la polpa nel sugo e unisci peperoncino e prezzemolo.', 'tavola', 'pick'),
        $p('Cuoci le scaddhozze direttamente nel ragù e servi con il cucchiaio.', 'focolare', 'stir')]],
    $fonte(90, 'Conchigliette fatte in casa con il ragù di cernia', 'Antonio Piceci'));

$R(['slug' => 'gnocchetti-ricci-di-mare', 'titolo' => 'Gnocchetti ai ricci di mare', 'titolo_dialetto' => 'gnocchetti a li rizzi de mare', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 2, 'tempo_cottura' => 15, 'stagioni' => [],
    'verifica' => $verifica . ' La scheda non dà la quantità di gnocchetti. La scheda dice 4/5 spicchi d\'aglio: qui 4, da confermare. La scheda dice «olio d\'oliva», qui extravergine.',
    'descrizione' => 'Sugo di pomodoro con le lingue arancioni dei ricci di mare e il loro liquido, per condire gli gnocchetti.',
    'storia' => 'Dal libro Blu di Puglia di Lilli Maiolo (Conte Editore), come riporta la scheda.', 'origine' => 'Salento.',
    'utensili' => ['coltello', 'padella', 'pentola'], 'tecniche' => ['apertura dei ricci'],
    'consigli' => 'Dei ricci si usano le lingue arancioni, tenute insieme al loro liquido. La pasta si cuoce a parte.',
    'frase_inizio' => 'Cinquanta ricci aperti sul bordo del mare: il liquido è già sugo.', 'frase_fine' => 'Prezzemolo sopra, e subito a tavola.',
    'colori' => ['#e8913a', '#c8402f', '#5a3a4a'],
    'ingredienti' => [$i('Ricci di mare', 50), $i('Gnocchetti (pasta)'), $olio(), $aglio(4), $i('Pomodori pelati', .5, 'kg'), $prezzemolo(), $i('Origano', 1, 'pizzico', 'origano'), $i('Sale', null, 'q.b.', 'sale')],
    'passi' => [$p('Apri i ricci e raccogli le lingue arancioni insieme al liquido.', 'tavola', 'cut'),
        $p('Fai soffriggere l\'aglio nell\'olio, poi unisci i pomodori pelati, un pizzico d\'origano e il sale.', 'focolare', 'stir'),
        $p('A metà cottura del sugo aggiungi le lingue dei ricci e un po\' di acqua di mare. Cuoci per 15 minuti.', 'focolare', 'wait', 900),
        $p('Cuoci a parte gli gnocchetti, condiscili col sugo e guarnisci con prezzemolo.', 'focolare', 'plate')]],
    $fonte(76, 'Gnocchetti a li rizzi de mare', 'Lilli Maiolo - Blu di Puglia', $blu));

$R(['slug' => 'gnocchi-polpa-ricci', 'titolo' => 'Gnocchi di patate con polpa fresca di ricci di mare', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 1, 'stagioni' => [],
    'verifica' => $verifica . ' La scheda elenca 200 ricci ma nel procedimento usa la polpa di 70: la redazione deve chiarire il numero. Tempi non dati. La scheda dice «olio d\'oliva», qui extravergine.',
    'descrizione' => 'Gnocchi di patate conditi con un sugo veloce di pomodorini, gamberetti crudi e polpa di riccio, aggiunta a fuoco spento.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['padella larga', 'pentola'], 'tecniche' => ['sugo veloce'],
    'consigli' => 'La polpa dei ricci va aggiunta con il fuoco spento. Gli gnocchi si scolano quando vengono a galla.',
    'frase_inizio' => 'Il riccio non si cuoce: gli basta il calore del sugo che riposa.', 'frase_fine' => 'Gnocchi e mare, nello stesso piatto.',
    'colori' => ['#e8913a', '#f1e6d0', '#c8402f'],
    'ingredienti' => [$i('Gnocchi di patate', 1, 'kg'), $i('Ricci di mare', 200), $i('Pomodorini «pendolini»', 150, 'g'), $olio(6, 'cucchiai'), $i('Cipolla porraia (sponzale)', 1), $aglio(1), $i('Gamberetti crudi sgusciati', 300, 'g'), $sale, $peperoncino, $i('Timo'), $prezzemolo(2, 'cucchiai tritati')],
    'passi' => [$p('Soffriggi nell\'olio i pomodorini in quattro con lo sponzale ad anelli e uno spicchio d\'aglio schiacciato.', 'focolare', 'stir'),
        $p('Aggiungi i gamberetti sgusciati, sale, un poco di peperoncino e il timo.', 'focolare', 'stir'),
        $p('Spegni il fuoco, unisci due cucchiai di prezzemolo e la polpa dei ricci, e lascia riposare.', 'focolare', 'stir'),
        $p('Lessa gli gnocchi e scolali quando vengono a galla; saltali nel sugo e servi.', 'focolare', 'plate')]],
    $fonte(91, 'Gnocchi di patate con polpa fresca di ricci di mare', 'Antonio Piceci', '', 'Il procedimento nella pagina è ripetuto due volte: qui è usato una volta sola.'));

$R(['slug' => 'linguine-frutti-di-mare-gallipolina', 'titolo' => 'Linguine con i frutti di mare alla gallipolina', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'stagioni' => [],
    'verifica' => $verifica . ' Il vino bianco è nell\'elenco della scheda ma il procedimento non lo usa. Tempi non dati.',
    'descrizione' => 'Linguine saltate in un sugo di pomodoro pelato con vongole e noci aperte in padella, finite con basilico e pepe.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline, con il titolo «alla gallipolina».', 'origine' => 'Gallipoli (Lecce).',
    'utensili' => ['casseruola larga con coperchio', 'pentola'], 'tecniche' => ['apertura dei molluschi'],
    'consigli' => 'I molluschi si battono per far uscire la sabbia. Si scola la pasta al dente direttamente nel sugo.',
    'frase_inizio' => 'Vongole e noci di Gallipoli, e il basilico strappato a mano.', 'frase_fine' => 'Una macinata di pepe nero e via.',
    'colori' => ['#c8402f', '#e8cf8a', '#7a9a3f'],
    'ingredienti' => [$i('Linguine', 400, 'g'), $i('Vongole', 700, 'g'), $i('Noci (frutti di mare)', 500, 'g', null, false, 'così scritto nella scheda'), $aglio(2), $prezzemolo(), $olio(.5, 'bicchiere'), $i('Pomodori pelati senza liquido', 300, 'g'), $sale, $pepe, $i('Basilico', 5, 'foglie', 'basilico'), $i('Vino bianco secco')],
    'passi' => [$p('Batti i molluschi per far uscire la sabbia.', 'tavola', 'wait'),
        $p('Fai dorare uno spicchio d\'aglio nell\'olio fino al color ambra e toglilo.', 'focolare', 'fry'),
        $p('Aggiungi il pomodoro schiacciato, un cucchiaio di prezzemolo, l\'altro spicchio a lamelle e i molluschi. Copri e lascia 10 minuti a freddo.', 'focolare', 'stir', 600),
        $p('Lessa le linguine. Intanto accendi il fuoco sotto i molluschi, sala, e spegni quando si aprono.', 'focolare', 'wait'),
        $p('Scola la pasta al dente nel sugo, unisci il basilico spezzato e il pepe, e servi.', 'sala', 'plate')]],
    $fonte(93, 'Linguine con i frutti di mare alla gallipolina', 'Antonio Piceci'), 'gallipoli');

$R(['slug' => 'vermicelli-sugo-granchi', 'titolo' => 'Vermicelli col sugo di granchi', 'categoria' => 'pasta', 'classificazione' => 'tradizionale',
    'porzioni' => 5, 'difficolta' => 1, 'stagioni' => [],
    'verifica' => $verifica . ' Porzioni date come «5/6». La scheda non dà la quantità di vermicelli né i tempi; il libro citato non è stato consultato.',
    'descrizione' => 'Sugo di pomodoro in cui si rosolano e poi si cuociono i granchi, per condire i vermicelli.',
    'storia' => 'La scheda la riprende da La cucina rusciara, a cura di A. E. Foscarini (Conte Editore); indica i granchi con il nome «cauri».', 'origine' => 'Salento.',
    'utensili' => ['casseruola ampia', 'colino'], 'tecniche' => ['sugo di crostacei'],
    'consigli' => 'I granchi si tolgono quando diventano rossi e si rimettono nel sugo a metà cottura.',
    'frase_inizio' => 'I cauri si rosolano nell\'olio finché diventano rossi.', 'frase_fine' => 'Vermicelli al dente nel sugo di granchi.',
    'colori' => ['#c8402f', '#d9a05b', '#e8cf8a'],
    'ingredienti' => [$i('Vermicelli'), $i('Granchi (cauri)', 1, 'kg'), $i('Pomodori pelati', 500, 'g'), $olio(150, 'g'), $cipolla(100, 'g'), $aglio(), $prezzemolo()],
    'passi' => [$p('Scalda l\'olio fino a farlo fumare, poi unisci la cipolla tagliata finissima.', 'focolare', 'fry'),
        $p('Quando la cipolla è bionda aggiungi i granchi e toglili appena diventano rossi.', 'focolare', 'fry'),
        $p('Nello stesso olio metti i pomodori tritati e cuoci piano; a metà cottura unisci aglio e prezzemolo, poi i granchi.', 'focolare', 'stir'),
        $p('Finisci la cottura del sugo e condisci i vermicelli cotti al dente.', 'focolare', 'plate')]],
    $fonte(121, 'Vermicelli col sugo di granchi', 'A. E. Foscarini (a cura di)', $rus));

/* ======================================================= SECONDI */
$R(['slug' => 'costolette-agnello-brace', 'titolo' => 'Costolette di agnello alla brace', 'categoria' => 'secondi', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_attesa' => 240, 'tempo_cottura' => 7, 'stagioni' => [],
    'verifica' => $verifica,
    'descrizione' => 'Dodici costolette marinate in olio, aglio e origano, grigliate sulla brace e coperte da un trito di capperi, acciughe, prezzemolo e limone.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['brace o griglia', 'ciotola'], 'tecniche' => ['marinatura', 'cottura alla brace'],
    'consigli' => 'Sulle braci si getta un po\' d\'origano prima di mettere la carne. Tempi: 4 minuti da un lato e 3 dall\'altro.',
    'frase_inizio' => 'Marinatura lunga, brace viva e una salsina di capperi e acciughe.', 'frase_fine' => 'Con la salsa versata sopra, ancora fumanti.',
    'colori' => ['#a65a3a', '#7a9a3f', '#e0b44c'],
    'ingredienti' => [$i('Costolette di agnello', 12), $olio(.5, 'bicchiere'), $aglio(3), $i('Origano', 3, 'cucchiaini', 'origano'), $sale, $pepe, $prezzemolo(3, 'cucchiai tritati'), $i('Capperi', 2, 'cucchiai'), $i('Acciughe sott\'olio', 2), $i('Succo di limone', 2, 'limoni')],
    'passi' => [$p('In una ciotola schiaccia l\'aglio nell\'olio, aggiungi due cucchiaini d\'origano, sale e pepe e sbatti.', 'tavola', 'stir'),
        $p('Immergi le costolette nella marinata per due ore, poi giralle e lasciale altre due ore.', 'tavola', 'wait', 14400),
        $p('Accendi la brace, getta sopra un po\' d\'origano e griglia le costolette 4 minuti da un lato e 3 dall\'altro.', 'focolare', 'fry', 420),
        $p('Trita i capperi con le acciughe, mescola con il prezzemolo e il succo dei limoni, e versa sulle costolette.', 'tavola', 'pour')]],
    $fonte(119, 'Costolette di agnello alla brace', 'Antonio Piceci'));

/* ======================================================= BEVANDE */
$R(['slug' => 'rosolio-di-limone', 'titolo' => 'Rosolio di limone', 'categoria' => 'bevande', 'classificazione' => 'tradizionale',
    'porzioni' => 20, 'unita_porzioni' => 'persone', 'difficolta' => 1, 'stagioni' => [],
    'verifica' => $verificaPorz . ' La scheda non dà il numero di porzioni né i tempi in minuti: usa «circa una settimana», «circa 20 giorni» e «un paio di mesi». Il libro citato non è stato consultato.',
    'descrizione' => 'Liquore di scorza di limone messa in infusione nell\'alcol, poi addolcito con sciroppo di zucchero e lasciato maturare.',
    'storia' => 'La scheda la riprende da La cucina rusciara (Foscarini, Conte Editore) e dice che non mancava ai pranzi di nozze in molti paesi del Leccese.', 'origine' => 'Provincia di Lecce.',
    'utensili' => ['barattolo di vetro', 'carta da filtro', 'bottiglia di vetro scuro con tappo ben chiuso'], 'tecniche' => ['infusione', 'filtratura'],
    'consigli' => 'Le scorze si tolgono sottili, senza la parte bianca. La carta da filtro si bagna prima sotto l\'acqua corrente.',
    'frase_inizio' => 'Poca scorza, tanta pazienza: il rosolio si fa col tempo.', 'frase_fine' => 'Per i brindisi di nozze.',
    'colori' => ['#e8d44a', '#f1e6d0', '#7a9a3f'],
    'ingredienti' => [$i('Alcol a 95°', 500, 'g'), $i('Acqua', 350, 'g', 'acqua'), $zucchero(400), $i('Scorza di limone', 100, 'g')],
    'passi' => [$p('Pela i limoni a strisce sottili, senza la parte bianca.', 'tavola', 'cut'),
        $p('Metti le scorze nell\'alcol e lasciale in infusione per circa una settimana.', 'cantina', 'wait'),
        $p('Sciogli lo zucchero nell\'acqua calda; togli le scorze dall\'alcol e uniscilo allo sciroppo.', 'focolare', 'pour'),
        $p('Fai riposare circa 20 giorni, poi filtra con carta da filtro bagnata.', 'cantina', 'wait'),
        $p('Imbottiglia in vetro scuro ben chiuso e lascia maturare un paio di mesi.', 'cantina', 'wait')]],
    $fonte(122, 'Rosolio di limone', 'A. E. Foscarini (a cura di)', $rus));

$R(['slug' => 'caffe-in-ghiaccio', 'titolo' => 'Caffè in ghiaccio', 'categoria' => 'bevande', 'classificazione' => 'tradizionale',
    'porzioni' => 1, 'difficolta' => 1, 'stagioni' => ['estate'],
    'verifica' => $verifica . ' La scheda non dà quantità («a seconda della dimensione della caffettiera»). Porzioni provvisorie.',
    'descrizione' => 'Caffè appena fatto, zuccherato e versato bollente in un bicchiere già pieno di pezzi di ghiaccio duro.',
    'storia' => 'La scheda attribuisce l\'invenzione ad Antonio Quarta del Bar Avio di Lecce, vicino al teatro Politeama, e dice che il caffè fresco non perde profumo e il ghiaccio duro non lo annacqua. Si può dolcificare con latte di mandorla.', 'origine' => 'Lecce.',
    'utensili' => ['caffettiera', 'bicchiere'], 'tecniche' => ['caffè versato sul ghiaccio'],
    'consigli' => 'Il ghiaccio deve essere duro e a pezzi. In alternativa allo zucchero la scheda propone il latte di mandorla.',
    'frase_inizio' => 'Caffè bollente su ghiaccio duro: l\'idea è nata a Lecce.', 'frase_fine' => 'Subito, finché è freddo e profumato.',
    'colori' => ['#4a2f23', '#e8d9c0', '#a8c8d8'],
    'ingredienti' => [$i('Caffè'), $i('Ghiaccio in pezzi duri'), $zucchero(null), $i('Latte di mandorla (in alternativa allo zucchero)', null, '', null, true)],
    'passi' => [$p('Prepara il caffè nel modo solito.', 'focolare', 'wait'),
        $p('Zuccherarlo mentre è ancora caldo.', 'tavola', 'stir'),
        $p('Versalo ancora bollente in un bicchiere in cui hai già messo i pezzi di ghiaccio duro.', 'tavola', 'pour'),
        $p('Servi subito.', 'sala', 'plate')]],
    $fonte(84, 'Caffè in ghiaccio', 'Antonio Quarta'), 'lecce');

/* ======================================================= DOLCI (ricette di casa, non legate dalla scheda alla tradizione salentina) */
$R(['slug' => 'torta-di-mele', 'titolo' => 'Torta di mele', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_preparazione' => 10, 'tempo_cottura' => 45, 'stagioni' => ['autunno'],
    'verifica' => $verificaPorz . ' Quantità di burro e di farina per la teglia non date.',
    'descrizione' => 'Torta morbida con tanti pezzi di mela, uvetta e pinoli, cotta in forno a 180 gradi.',
    'storia' => 'La scheda la presenta come ricetta di Maria Nocera, di Sannicola (Lecce), senza legarla alla tradizione del Salento.', 'origine' => 'Sannicola (Lecce).',
    'temperature' => ['forno 180 °C'], 'utensili' => ['teglia', 'ciotola', 'forno'], 'tecniche' => ['impasto a mano'],
    'consigli' => 'L\'uvetta va ammollata in acqua prima di unirla.',
    'frase_inizio' => 'Più mela che impasto: la torta si regge sulla frutta.', 'frase_fine' => 'Tiepida.',
    'colori' => ['#d9a05b', '#b5523b', '#f1e6d0'],
    'ingredienti' => [$i('Mele', 1, 'kg'), $uova(1), $zucchero(150), $farina(250), $i('Cannella'), $i('Uvetta'), $i('Pinoli'), $i('Lievito in polvere', 1, 'bustina'), array_merge($burro(null), ['nota' => 'per la teglia, quantità non indicata'])],
    'passi' => [$p('Sbuccia le mele e tagliale in otto spicchi.', 'tavola', 'cut'),
        $p('Sbatti l\'uovo a parte e uniscilo alle mele.', 'tavola', 'stir'),
        $p('Aggiungi lo zucchero e la farina, poi il lievito setacciato, l\'uvetta ammollata nell\'acqua, i pinoli e la cannella.', 'tavola', 'stir'),
        $p('Versa in una teglia imburrata e infarinata e cuoci 45 minuti a 180 gradi.', 'forno', 'oven', 2700)]],
    $fonte(85, 'Torta di mele', 'Maria Nocera'), 'sannicola');

$R(['slug' => 'ciambella-ripiena', 'titolo' => 'Ciambella ripiena', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_cottura' => 40, 'stagioni' => [],
    'verifica' => $verifica . ' La scheda dice che la dose di lievito è quella per mezzo chilo di farina; il tempo di preparazione non è dato. I tuorli nella crema di ricotta sono crudi.',
    'descrizione' => 'Ciambella cotta in stampo a ciambella, tagliata a metà in orizzontale e riempita con crema di ricotta, miele e tuorli.',
    'storia' => 'Ricetta di Felisia Milli pubblicata da Salentonline, senza legame dichiarato con la tradizione del Salento.', 'origine' => 'Salento.',
    'temperature' => ['forno 180 °C'], 'utensili' => ['stampo a ciambella', 'setaccio', 'forno'], 'tecniche' => ['farcitura'],
    'consigli' => 'La scheda suggerisce di servirla con panna montata e fragole. La crema si fa passando la ricotta al setaccio.',
    'frase_inizio' => 'Si cuoce, si raffredda, si taglia in due e si riempie.', 'frase_fine' => 'Con panna e fragole, se vuoi.',
    'colori' => ['#e8cf8a', '#f1e6d0', '#c8402f'],
    'ingredienti' => [$farina(400), $uova(4), $i('Lievito in polvere', 1, 'bustina'), $i('Zucchero vanigliato', 1, 'bustina'), $i('Sale', 1, 'pizzico', 'sale'), $burro(20), $i('Ricotta', 250, 'g'), $i('Miele di eucalipto', 4, 'cucchiai'), $i('Tuorli', 3), $zucchero(3, 'cucchiai')],
    'passi' => [$p('Mescola farina, zucchero vanigliato, sale e lievito, poi aggiungi le uova.', 'tavola', 'stir'),
        $p('Versa l\'impasto nello stampo a ciambella imburrato e cuoci a 180 gradi per circa 40 minuti. Fai raffreddare.', 'forno', 'oven', 2400),
        $p('Passa la ricotta al setaccio e mescolala con lo zucchero, il miele e i tuorli.', 'tavola', 'stir'),
        $p('Taglia la ciambella a metà in orizzontale, riempila con la crema e richiudi.', 'tavola', 'plate')]],
    $fonte(146, 'Ciambella ripiena', 'Felisia Milli'));

$R(['slug' => 'ciambella-al-cacao', 'titolo' => 'Ciambella al cacao', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 8, 'difficolta' => 1, 'tempo_preparazione' => 10, 'tempo_cottura' => 30, 'stagioni' => [],
    'verifica' => $verificaPorz,
    'descrizione' => 'Ciambella al cacao con burro fuso e sei uova, cotta circa mezz\'ora in forno a 180 gradi.',
    'storia' => 'Ricetta di Mariangela Fanciullo pubblicata da Salentonline, senza legame dichiarato con la tradizione del Salento.', 'origine' => 'Salento.',
    'temperature' => ['forno 180 °C'], 'utensili' => ['stampo a ciambella', 'ciotola', 'forno'], 'tecniche' => ['impasto a mano'],
    'consigli' => 'Lo stampo va imburrato prima di versare l\'impasto.',
    'frase_inizio' => 'Poche cose in dispensa e una ciambella al cacao è fatta.', 'frase_fine' => 'Fredda, a fette.',
    'colori' => ['#4a2f23', '#7a4a2f', '#e8cf8a'],
    'ingredienti' => [$zucchero(250), $burro(250), $i('Cacao amaro', 40, 'g'), $farina(250), $uova(6), $i('Lievito in polvere', 1, 'bustina')],
    'passi' => [$p('Unisci lo zucchero al burro fuso.', 'tavola', 'stir'),
        $p('Aggiungi il cacao e la farina, poi le uova intere e il lievito.', 'tavola', 'stir'),
        $p('Versa in uno stampo a ciambella imburrato e cuoci mezz\'ora circa a 180 gradi.', 'forno', 'oven', 1800)]],
    $fonte(137, 'Ciambella al cacao', 'Mariangela Fanciullo', '', 'La scheda scrive l\'autrice come «Fanciullo Mariangela».'));

$R(['slug' => 'dolcetti-con-cioccolato', 'titolo' => 'Dolcetti con cioccolato', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 70, 'unita_porzioni' => 'pezzi', 'difficolta' => 2, 'tempo_cottura' => 10, 'stagioni' => [],
    'verifica' => $verifica . ' Il numero dei dolcetti (circa 70 pirottini) è quello dato dalla scheda.',
    'descrizione' => 'Piccoli dolcetti di pasta montata cotti in pirottini di carta e ricoperti di cioccolato al latte.',
    'storia' => 'Ricetta di Felisia Milli pubblicata da Salentonline, senza legame dichiarato con la tradizione del Salento.', 'origine' => 'Salento.',
    'temperature' => ['forno 160 °C'], 'utensili' => ['pirottini di carta', 'frusta', 'bagnomaria', 'forno'], 'tecniche' => ['montatura a bagnomaria'],
    'consigli' => 'Per avere lo strato di cioccolato bello duro, un\'ora in frigorifero.',
    'frase_inizio' => 'Uova e zucchero montati sul bagnomaria, e il resto viene da sé.', 'frase_fine' => 'Un\'ora al fresco e il cioccolato diventa duro.',
    'colori' => ['#7a4a2f', '#e8cf8a', '#f1e6d0'],
    'ingredienti' => [$uova(4), $zucchero(120), $farina(120), $burro(40, 'g fuso'), $i('Cioccolato al latte', 150, 'g')],
    'passi' => [$p('Monta le uova con lo zucchero a bagnomaria fino a ottenere una spuma.', 'focolare', 'stir'),
        $p('Togli dal fuoco e, continuando a frustare, aggiungi lentamente la farina e il burro fuso senza far smontare il composto.', 'tavola', 'stir'),
        $p('Riempi i pirottini a metà e cuoci 8-10 minuti a 160 gradi, in forno già caldo.', 'forno', 'oven', 600),
        $p('Sciogli il cioccolato e spalmalo sui dolcetti cotti.', 'tavola', 'pour'),
        $p('Per uno strato duro, lasciali un\'ora in frigorifero.', 'cantina', 'wait', 3600)]],
    $fonte(138, 'Dolcetti con cioccolato', 'Felisia Milli'));

$R(['slug' => 'torta-cacao-cuore-di-cocco', 'titolo' => 'Torta al cacao con cuore di cocco', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 8, 'difficolta' => 1, 'tempo_preparazione' => 30, 'tempo_cottura' => 50, 'stagioni' => [],
    'verifica' => $verificaPorz . ' Quantità di zucchero a velo e di burro per lo stampo non date.',
    'descrizione' => 'Torta al cacao in stampo da 24 cm con un ripieno di cocco, zucchero e albume al centro.',
    'storia' => 'Ricetta di Mariangela Fanciullo pubblicata da Salentonline, senza legame dichiarato con la tradizione del Salento.', 'origine' => 'Salento.',
    'temperature' => ['forno 190 °C'], 'utensili' => ['stampo da 24 cm', 'fruste', 'forno'], 'tecniche' => ['montatura degli albumi', 'farcitura'],
    'consigli' => 'Il ripieno va steso fra due strati d\'impasto.',
    'frase_inizio' => 'Dentro la torta, un cuore di cocco.', 'frase_fine' => 'Con zucchero a velo sopra.',
    'colori' => ['#4a2f23', '#f1e6d0', '#d9a05b'],
    'ingredienti' => [$farina(230), $burro(165), $zucchero(165), $i('Latte', 50, 'g', 'latte'), $uova(4), $i('Lievito in polvere', 1, 'bustina'), $i('Cacao amaro', 35, 'g'),
        $i('Cocco disidratato', 130, 'g', null, false, 'per il ripieno'), array_merge($zucchero(130), ['nota' => 'per il ripieno']), $i('Albume', 1, '', null, false, 'per il ripieno'), $i('Amido di mais', 2, 'cucchiaini', 'amido-mais'), $i('Panna da cucina', 40, 'g', 'panna'), $i('Zucchero a velo')],
    'passi' => [$p('Monta il burro morbido con lo zucchero e aggiungi i tuorli, il latte, la farina con il lievito e il cacao.', 'tavola', 'stir'),
        $p('Incorpora delicatamente gli albumi montati a neve.', 'tavola', 'stir'),
        $p('Per il ripieno monta l\'albume e unisci zucchero, cocco, panna e amido.', 'tavola', 'stir'),
        $p('Versa una parte dell\'impasto in uno stampo da 24 cm imburrato, distribuisci il ripieno e copri col resto.', 'tavola', 'pour'),
        $p('Cuoci circa 50 minuti a 190 gradi e spolvera con zucchero a velo.', 'forno', 'oven', 3000)]],
    $fonte(141, 'Torta al cacao con cuore di cocco', 'Mariangela Fanciullo'));

$R(['slug' => 'cioccolatini-gianduia', 'titolo' => 'Cioccolatini al gianduia', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 20, 'unita_porzioni' => 'pezzi', 'difficolta' => 1, 'tempo_preparazione' => 30, 'stagioni' => [],
    'verifica' => $verifica . ' La scheda non dice quanti cioccolatini si ottengono: il numero è provvisorio.',
    'descrizione' => 'Cioccolato fondente fuso e pasta di nocciole del Piemonte, versati negli stampini e fatti rapprendere.',
    'storia' => 'Ricetta di Mariangela Fanciullo pubblicata da Salentonline, senza legame dichiarato con la tradizione del Salento.', 'origine' => 'Salento.',
    'utensili' => ['bagnomaria', 'stampino per cioccolatini'], 'tecniche' => ['cioccolato a bagnomaria'],
    'consigli' => 'Mescola senza incorporare aria. Conserva in un luogo fresco, non in frigorifero.',
    'frase_inizio' => 'Tre ingredienti e un po\' di calma.', 'frase_fine' => 'Fuori dallo stampo, quando sono duri.',
    'colori' => ['#4a2f23', '#7a4a2f', '#d9a05b'],
    'ingredienti' => [$i('Cioccolato fondente 60%', 165, 'g'), $i('Pasta di nocciole del Piemonte', 60, 'g'), $i('Zucchero a velo', 20, 'g')],
    'passi' => [$p('Mescola la pasta di nocciole con lo zucchero a velo.', 'tavola', 'stir'),
        $p('Sciogli il cioccolato a bagnomaria, uniscilo alla pasta e mescola bene senza incorporare aria.', 'focolare', 'stir'),
        $p('Versa subito nello stampo, meglio appoggiato su un vassoio, e batti in modo da far uscire le bolle d\'aria.', 'tavola', 'pour'),
        $p('Lascia rapprendere a temperatura ambiente, sforma e conserva in una scatola in un luogo fresco.', 'tavola', 'wait')]],
    $fonte(140, 'Cioccolatini al gianduia', 'Mariangela Fanciullo'));

$R(['slug' => 'torta-al-cioccolato', 'titolo' => 'Torta al cioccolato farcita', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 8, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 20, 'stagioni' => [],
    'verifica' => $verificaPorz . ' La scheda scrive 25 minuti di cottura nell\'intestazione e 20 nel procedimento: qui si usa il procedimento. Quantità di Nutella, mascarpone e panna non date. La farina (6 cucchiai) è nell\'elenco ma non compare nel procedimento: non si sa quando va messa.',
    'descrizione' => 'Pan di spagna al cacao tagliato a strati e farcito con Nutella e mascarpone.',
    'storia' => 'Ricetta di Clarissa Quarta pubblicata da Salentonline, senza legame dichiarato con la tradizione del Salento.', 'origine' => 'Salento.',
    'temperature' => ['forno 180 °C'], 'utensili' => ['stampo', 'fruste', 'forno'], 'tecniche' => ['pan di spagna al cacao', 'farcitura'],
    'consigli' => 'La scheda suggerisce due strati: uno di Nutella e uno di panna montata.',
    'frase_inizio' => 'Un pan di spagna al cacao e due strati di crema.', 'frase_fine' => 'Fredda, tagliata a fette.',
    'colori' => ['#4a2f23', '#7a4a2f', '#f1e6d0'],
    'ingredienti' => [$zucchero(6, 'cucchiai'), $farina(6, 'cucchiai'), $uova(4), $burro(75), $i('Cacao amaro', null, 'q.b.'), $i('Lievito «Pane degli Angeli»', 1, 'bustina'), $i('Nutella'), $i('Mascarpone')],
    'passi' => [$p('Monta le uova fino a farle spumose, poi unisci lo zucchero.', 'tavola', 'stir'),
        $p('Aggiungi piano il burro ammorbidito, poi il cacao a piacere e il lievito.', 'tavola', 'stir'),
        $p('Versa in uno stampo imburrato e cuoci circa 20 minuti a 180 gradi. Fai raffreddare.', 'forno', 'oven', 1200),
        $p('Taglia la torta a strati e farciscila con Nutella e mascarpone.', 'tavola', 'plate')]],
    $fonte(147, 'Torta al cioccolato', 'Clarissa Quarta'));

$R(['slug' => 'salame-cioccolato-freddo', 'titolo' => 'Salame al cioccolato freddo', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 8, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_attesa' => 240, 'stagioni' => [],
    'verifica' => $verificaPorz . ' Il burro è nell\'elenco della scheda ma non compare nel procedimento. I tuorli nell\'impasto sono crudi.',
    'descrizione' => 'Rotolo di biscotti sbriciolati, cacao e uova montate, avvolto nella stagnola e fatto raffreddare, da tagliare a fette.',
    'storia' => 'Ricetta di Mariangela Fanciullo pubblicata da Salentonline, senza legame dichiarato con la tradizione del Salento.', 'origine' => 'Salento.',
    'utensili' => ['frusta', 'stagnola'], 'tecniche' => ['rotolo freddo'],
    'consigli' => 'Il riposo è di un giorno in frigorifero oppure 3-4 ore in freezer. Si serve freddo, a fette.',
    'frase_inizio' => 'Si fa senza forno: basta una stagnola e il freddo.', 'frase_fine' => 'Freddo, a fettine.',
    'colori' => ['#4a2f23', '#7a4a2f', '#d9b13b'],
    'ingredienti' => [$i('Cacao amaro', 100, 'g'), $i('Biscotti secchi', 125, 'g'), $zucchero(100), $burro(80), $i('Tuorli freschi', 2), $i('Latte intero', .25, 'litro', 'latte'), $i('Marsala o altro liquore', 1, 'bicchierino')],
    'passi' => [$p('Monta i tuorli con lo zucchero fino a farli spumosi.', 'tavola', 'stir'),
        $p('Aggiungi il cacao sciolto nel latte, poi i biscotti sbriciolati e il marsala.', 'tavola', 'stir', null, 'Il burro è nell\'elenco della scheda ma non è detto quando aggiungerlo: la redazione deve chiarirlo.'),
        $p('Forma un salame sulla stagnola e chiudilo ben stretto.', 'tavola', 'shape'),
        $p('Lascia un giorno in frigorifero, oppure 3-4 ore in freezer. Servi freddo, a fette.', 'cantina', 'wait', 14400)]],
    $fonte(143, 'Salame al cioccolato freddo', 'Mariangela Fanciullo'));

$R(['slug' => 'salame-di-nutella', 'titolo' => 'Salame di Nutella', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 8, 'difficolta' => 2, 'tempo_preparazione' => 25, 'stagioni' => [],
    'verifica' => $verificaPorz . ' La scheda mette l\'elenco degli ingredienti nel campo «Provenienza». Non dice quanto cioccolato si scioglie e quanto si taglia a pezzi. Le uova nell\'impasto sono crude.',
    'descrizione' => 'Impasto di biscotti, nocciole, uova, cioccolato fuso e Nutella, arrotolato nelle briciole di biscotto e fatto rapprendere in frigorifero.',
    'storia' => 'Ricetta di Clarissa Quarta pubblicata da Salentonline, senza legame dichiarato con la tradizione del Salento.', 'origine' => 'Salento.',
    'utensili' => ['carta forno'], 'tecniche' => ['rotolo freddo'],
    'consigli' => 'La scheda suggerisce di servirlo con crema pasticcera fredda.',
    'frase_inizio' => 'Si arrotola nelle briciole e poi tutto in frigo.', 'frase_fine' => 'Con una crema pasticcera fredda accanto.',
    'colori' => ['#4a2f23', '#7a4a2f', '#d9a05b'],
    'ingredienti' => [$i('Biscotti secchi', 500, 'g'), $uova(2), $zucchero(100), $i('Nocciole tritate', 50, 'g'), $i('Cioccolato fondente', 150, 'g'), $burro(50), $i('Nutella', 150, 'g')],
    'passi' => [$p('Sciogli una parte del cioccolato con il burro.', 'focolare', 'stir'),
        $p('Spezza i biscotti grossolanamente, tenendone da parte alcuni.', 'tavola', 'cut'),
        $p('Unisci ai biscotti lo zucchero, le nocciole, le uova, la Nutella e il cioccolato fuso, poi il cioccolato rimasto a pezzetti.', 'tavola', 'stir'),
        $p('Sbriciola finemente i biscotti tenuti da parte e spargili su un foglio di carta da forno o alluminio.', 'tavola', 'sprinkle'),
        $p('Forma un salame, rotolalo nelle briciole e mettilo a rapprendere in frigorifero.', 'cantina', 'shape')]],
    $fonte(142, 'Salame di nutella', 'Clarissa Quarta', '', 'Nella pagina il campo «Provenienza» contiene per errore l\'elenco degli ingredienti.'));

$R(['slug' => 'buche-de-noel', 'titolo' => 'Bûche de Noël', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 8, 'difficolta' => 2, 'tempo_cottura' => 15, 'tempo_attesa' => 40, 'stagioni' => ['inverno'],
    'verifica' => $verificaPorz,
    'descrizione' => 'Rotolo di pasta biscotto al limone ripieno di panna e composta di marroni al Grand Marnier.',
    'storia' => 'Ricetta di Clarissa Quarta pubblicata da Salentonline: la scheda la dice equivalente del nostro tronchetto di Natale, con ripieno di crema di marroni.', 'origine' => 'Salento.',
    'temperature' => ['forno 180 °C'], 'utensili' => ['teglia rettangolare', 'strofinaccio umido', 'fruste', 'forno'], 'tecniche' => ['pasta biscotto', 'arrotolatura'],
    'consigli' => 'Gli ingredienti vanno tolti dal frigorifero un\'ora prima. La pasta si rovescia su un panno umido e si arrotola subito.',
    'frase_inizio' => 'Gli ingredienti fuori dal frigo un\'ora prima, poi si monta.', 'frase_fine' => 'Decorato con ciuffetti di panna montata.',
    'colori' => ['#7a4a2f', '#f1e6d0', '#c9a64a'],
    'ingredienti' => [$farina(100), $zucchero(100), $uova(3), $i('Tuorli', 2), $i('Vanillina', 1, 'bustina'), $limone(1, 'scorza grattugiata'), $burro(20), $sale, $i('Composta di marroni', 70, 'g'), $i('Panna', 200, 'ml', 'panna'), $i('Grand Marnier', 1, 'bicchierino')],
    'passi' => [$p('Tira fuori gli ingredienti dal frigorifero un\'ora prima.', 'tavola', 'wait', 3600),
        $p('Monta uova intere, tuorli e zucchero fino a farli spumosi; aggiungi la farina setacciata un po\' alla volta, poi sale, vanillina e scorza di limone.', 'tavola', 'stir'),
        $p('Stendi in una teglia rettangolare imburrata e cuoci circa 15 minuti a 180 gradi.', 'forno', 'oven', 900),
        $p('Rovescia su un canovaccio umido, arrotola e mettilo in frigorifero per circa 40 minuti.', 'tavola', 'roll', 2400),
        $p('Monta la panna e unisci la composta di marroni mescolata con il Grand Marnier.', 'tavola', 'stir'),
        $p('Srotola, spalma, riarrotola; copri con la crema rimasta o taglia in 2-3 pezzi per traverso e ricopri con la crema. In tutti e due i casi decora con ciuffetti di panna montata.', 'sala', 'plate')]],
    $fonte(144, 'Buche de Noel', 'Clarissa Quarta'));

$R(['slug' => 'plum-cake', 'titolo' => 'Plum cake', 'categoria' => 'dolci', 'classificazione' => 'moderna',
    'porzioni' => 4, 'difficolta' => 2, 'tempo_cottura' => 45, 'stagioni' => [],
    'verifica' => $verifica . ' Il tempo di cottura (circa 45 minuti) è nel campo «Tempo di cottura» della scheda, non nel procedimento.',
    'descrizione' => 'Plum cake con burro fuso, mela a fettine, pinoli e noci o uvetta al cognac, cotto in stampo da plum cake.',
    'storia' => 'Ricetta di Felisia Milli pubblicata da Salentonline, senza legame dichiarato con la tradizione del Salento.', 'origine' => 'Salento.',
    'temperature' => ['forno 180 °C'], 'utensili' => ['stampo da plum cake', 'carta forno', 'frusta', 'forno'], 'tecniche' => ['impasto a frusta'],
    'consigli' => 'Lo stampo si fodera con carta forno oppure si imburra e si infarina.',
    'frase_inizio' => 'Forno a 180 gradi e frusta alla mano.', 'frase_fine' => 'Fredda, a fette spesse.',
    'colori' => ['#d9a05b', '#b5523b', '#7a4a2f'],
    'ingredienti' => [$zucchero(175), $burro(175, 'g fuso'), $farina(250, 'g di farina 00'), $uova(4, 'grandi'), $i('Noci tritate o uvetta ammollata nel cognac', 50, 'g'), $i('Mela', 1, 'a fettine'), $i('Cannella', 1, 'cucchiaio'), $i('Pinoli', 2, 'cucchiai'), $i('Lievito vanigliato', .5, 'bustina'), $sale],
    'passi' => [$p('Scalda il forno a circa 180 gradi. Monta le uova con lo zucchero fino a farle spumose.', 'tavola', 'stir'),
        $p('Aggiungi il burro fuso, la farina, il lievito e poi tutto il resto: mela, noci o uvetta, pinoli, cannella e sale.', 'tavola', 'stir'),
        $p('Versa nello stampo da plum cake foderato di carta forno, oppure imburrato e infarinato.', 'tavola', 'pour'),
        $p('Cuoci circa 45 minuti a 180 gradi.', 'forno', 'oven', 2700)]],
    $fonte(145, 'Plum Cake', 'Felisia Milli'));

$S['fonti'] = array_values($S['fonti']);
return $S;
