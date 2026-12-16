<?php
/**
 * Ricette salentine aggiunte il 6/12/2026, caricate da nn_semina_aggiunte() anche su un ricettario già pieno:
 * entra solo ciò che manca (per slug o chiave), nulla di ciò che la redazione ha già scritto viene toccato.
 *
 * Fonte: le schede di Salentonline.it (Clio, Lecce), ognuna con l'autore o il libro da cui la ricetta è tratta.
 * Claude le ha aperte e lette il 6/12/2026 e ha riscritto in forma propria ingredienti e procedimento.
 * Le dosi sono quelle della fonte; dove la fonte non le dà, la quantità resta vuota («q.b.»). Nessuna storia,
 * data o leggenda aggiunta: «storia» riporta solo ciò che la scheda dice. I libri citati dalle schede
 * (La cucina rusciara, Ricettario Salentino) non sono stati consultati direttamente: lo dice la nota della fonte.
 * Classificazione: «tradizionale» quando la scheda presenta il piatto come della tradizione o del territorio,
 * «variante» quando è la versione di un autore, «moderna» quando l'autore dice di averla inventata o rivisitata.
 */
declare(strict_types=1);

$verifica = 'Una sola fonte (scheda Salentonline.it), aperta e letta da Claude il 6/12/2026; testo riscritto. Revisione della redazione da fare.';
$so = fn (int $id) => 'http://www.salentonline.it/ricette/dettagli.php?id_elemento=' . $id;
$fonte = fn (int $id, string $titolo, string $autore, string $rif = '') => [
    'chiave' => 'salentonline-' . $id, 'tipo' => 'sito', 'titolo' => $titolo . ' (scheda ricetta)', 'autore' => $autore,
    'ente' => 'Salentonline.it, il portale del Salento (Clio, Lecce)', 'url' => 'http://www.salentonline.it/ricette/dettagli.php?id_elemento=' . $id,
    'riferimento' => $rif, 'consultata' => '2026-12-06',
    'note' => $rif !== '' ? 'La scheda dice che la ricetta è tratta da: ' . $rif . '. Il libro non è stato consultato direttamente.' : '',
];
$i = fn (string $nome, $q = null, string $u = '', ?string $slug = null, bool $fac = false) =>
    array_filter(['slug' => $slug, 'nome' => $nome, 'quantita' => $q, 'unita' => $u, 'facoltativo' => $fac ?: null], fn ($v) => $v !== null);
$p = fn (string $testo, string $luogo, string $azione, ?int $timer = null, string $nota = '') =>
    array_filter(['testo' => $testo, 'luogo' => $luogo, 'azione' => $azione, 'timer' => $timer, 'nota' => $nota ?: null], fn ($v) => $v !== null);
$rus = 'La cucina rusciara, a cura di A. E. Foscarini (Conte Editore)';
$pac = 'Ricettario Salentino di Patrizia Pacella Coluccia (Conte Editore)';
// ingredienti già nel catalogo: stesso slug, niente doppioni (dossier 4.6)
$olio = fn ($q = null, $u = '') => ['slug' => 'olio-evo', 'nome' => 'Olio extravergine d\'oliva', 'quantita' => $q, 'unita' => $u];
$sale = ['slug' => 'sale', 'nome' => 'Sale'];
$pepe = ['slug' => 'pepe', 'nome' => 'Pepe nero'];
$aglio = fn ($q = null, $u = 'spicchi') => ['slug' => 'aglio', 'nome' => 'Aglio', 'quantita' => $q, 'unita' => $q ? $u : ''];
$cipolla = fn ($q = null, $u = '') => ['slug' => 'cipolla', 'nome' => 'Cipolla', 'quantita' => $q, 'unita' => $u];
$peperoncino = ['nome' => 'Peperoncino piccante'];
$prezzemolo = ['nome' => 'Prezzemolo'];
$pomodorini = fn ($q = null, $u = '') => ['slug' => 'pomodorini', 'nome' => 'Pomodorini', 'quantita' => $q, 'unita' => $u];
$sponzali = fn ($q = null, $u = 'g') => ['nome' => 'Cipolle porraie (sponzali)', 'quantita' => $q, 'unita' => $q ? $u : ''];
$pecorino = fn ($q = null, $u = 'g') => ['nome' => 'Pecorino grattugiato', 'quantita' => $q, 'unita' => $q ? $u : ''];
$lievito = fn ($q = null, $u = '') => ['slug' => 'lievito-birra', 'nome' => 'Lievito di birra', 'quantita' => $q, 'unita' => $u];

$S = [
    'categorie' => [['antipasti', 'Antipasti e stuzzichini']],
    'territori' => [
        ['slug' => 'parabita', 'provincia' => 'Lecce', 'comune' => 'Parabita', 'lat' => 40.05, 'lon' => 18.13, 'descrizione' => 'Comune della provincia di Lecce.'],
        ['slug' => 'lecce', 'provincia' => 'Lecce', 'comune' => 'Lecce', 'lat' => 40.35, 'lon' => 18.17, 'descrizione' => 'Capoluogo della provincia di Lecce.'],
        ['slug' => 'porto-cesareo', 'provincia' => 'Lecce', 'comune' => 'Porto Cesareo', 'lat' => 40.26, 'lon' => 17.90, 'descrizione' => 'Comune della costa ionica del Salento.'],
        ['slug' => 'casarano', 'provincia' => 'Lecce', 'comune' => 'Casarano', 'lat' => 40.01, 'lon' => 18.16, 'descrizione' => 'Comune della provincia di Lecce.'],
        ['slug' => 'arnesano', 'provincia' => 'Lecce', 'comune' => 'Arnesano', 'lat' => 40.34, 'lon' => 18.09, 'descrizione' => 'Comune della provincia di Lecce.'],
    ],
    'fonti' => [],
    'ricette' => [],
];
$R = function (array $r, array $f) use (&$S, $verifica) {
    $S['fonti'][$f['chiave']] = $f;
    $S['ricette'][] = $r + ['verifica' => $verifica, 'stato' => 'pubblicata', 'unita_porzioni' => 'persone',
        'territori' => [['slug' => 'salento', 'legame' => 'diffusione']],
        // ogni ricetta è legata alla sua scheda: senza fonte una ricetta non si pubblica
        'fonti' => [['chiave' => $f['chiave'], 'supporta' => 'Ingredienti, dosi e procedimento, riscritti con parole nostre a partire da questa scheda.']]];
};

/* ======================================================= ANTIPASTI E PIATTI DI RECUPERO */
$R(['slug' => 'rivoltata', 'titolo' => 'La rivoltata', 'titolo_dialetto' => 'rreutàta', 'categoria' => 'antipasti', 'classificazione' => 'tradizionale',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_preparazione' => 15, 'tempo_cottura' => 25, 'stagioni' => ['autunno', 'inverno'],
    'descrizione' => 'Verdure cotte del giorno prima tagliuzzate e ripassate in padella con patate lesse schiacciate.',
    'storia' => 'La scheda la presenta come un piatto della cucina povera salentina, nato per non buttare le verdure avanzate. L\'autore la propone anche come antipasto o contorno.',
    'origine' => 'Salento.', 'utensili' => ['padella larga', 'tagliere', 'cucchiaio di legno'], 'tecniche' => ['recupero degli avanzi'],
    'consigli' => 'Verdure e patate in parti uguali, a peso. Va bene ogni verdura già cotta: cime di rapa, cicorie, cavolfiore, spinaci.',
    'frase_inizio' => 'Qua non si butta niente: le verdure di ieri diventano la cena di oggi.', 'frase_fine' => 'Con le polpette al sugo è una cosa seria.',
    'colori' => ['#4f7a3a', '#e8cf8a', '#c8402f'],
    'ingredienti' => [$i('Verdure cotte avanzate', 500, 'g'), $i('Patate', 500, 'g', 'patate'), $olio(.5, 'bicchiere'), $pomodorini(5), $aglio(2), $i('Rosmarino fresco', 1, 'cucchiaino'), $peperoncino, $sale],
    'passi' => [$p('Lessa le patate partendo da acqua fredda salata.', 'focolare', 'wait', 1800),
        $p('Strizza bene le verdure con le mani e tagliuzzale sul tagliere.', 'tavola', 'cut'),
        $p('In padella scalda l\'olio con i pomodorini a spicchi, sale, peperoncino, l\'aglio schiacciato e il rosmarino.', 'focolare', 'stir'),
        $p('Unisci le verdure e falle insaporire, poi aggiungi le patate schiacciate con la forchetta.', 'focolare', 'stir', null, 'Gira finché il colore è tutto uguale.'),
        $p('Aggiusta di sale e peperoncino e servi.', 'sala', 'plate')]],
    $fonte(88, 'La rivoltata', 'Antonio Piceci'));

$R(['slug' => 'caviale-dei-poveri', 'titolo' => 'Caviale dei poveri', 'categoria' => 'antipasti', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 50, 'stagioni' => ['estate'],
    'descrizione' => 'Crema di melanzane al forno, cipolla e pomodoro, montata con l\'olio e il limone, da spalmare sul pane caldo.',
    'storia' => 'È la versione di un cuoco salentino, Antonio Piceci, pubblicata da Salentonline.', 'origine' => 'Salento.',
    'temperature' => ['forno 200 °C'], 'utensili' => ['forno', 'casseruola', 'forchetta'], 'tecniche' => ['emulsione con l\'olio'],
    'consigli' => 'Si usa anche per condire la pasta, con formaggio grattugiato e basilico.',
    'frase_inizio' => 'Lo chiamano caviale, ma sono melanzane: il caviale dei poveri.', 'frase_fine' => 'Freddo di frigorifero, sul pane caldo.',
    'colori' => ['#5b3a52', '#c8402f', '#d9a05b'],
    'ingredienti' => [$i('Melanzane', 1, 'kg'), $cipolla(200, 'g'), $i('Pomodori', 150, 'g'), $olio(30, 'g'), $i('Succo di limone', 15, 'g'), $sale, $pepe, $peperoncino, $i('Pane casereccio')],
    'passi' => [$p('Bucherella le melanzane e cuocile in forno a 200 gradi per una ventina di minuti.', 'forno', 'oven', 1200),
        $p('Tagliale per il lungo e raccogli la polpa con un cucchiaio.', 'tavola', 'cut'),
        $p('Fai appassire la cipolla tritata finissima con un filo d\'olio, poi aggiungi i pomodori pelati e senza semi e cuoci finché si disfano.', 'focolare', 'stir'),
        $p('Unisci la polpa, sale, pepe e peperoncino, e fai restringere bene. Poi schiaccia tutto con la forchetta.', 'focolare', 'stir'),
        $p('In una ciotola incorpora l\'olio a filo, come per una maionese, e il limone. Tieni in fresco e servi col pane caldo.', 'tavola', 'stir')]],
    $fonte(86, 'Caviale dei poveri', 'Antonio Piceci'));

/* ======================================================= MINESTRE E LEGUMI */
$R(['slug' => 'fave-bianche-verdure-pane', 'titolo' => 'Fave bianche secche con verdure e pane', 'categoria' => 'legumi', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 90, 'tempo_attesa' => 720, 'stagioni' => ['autunno', 'inverno'],
    'descrizione' => 'Fave secche cotte piano nel coccio, versate bollenti sul pane raffermo con cicorie o bietole lessate.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['pentola di coccio'], 'tecniche' => ['ammollo', 'cottura lenta'],
    'consigli' => 'Le fave non devono diventare una purea: devono restare intere ma tenere.',
    'frase_inizio' => 'Le fave si mettono a bagno la sera, così domani sono pronte.', 'frase_fine' => 'Olio buono e un pizzico di peperoncino, e buon appetito.',
    'colori' => ['#e8cf8a', '#3f6b2f', '#c9a64a'],
    'ingredienti' => [$i('Fave secche bianche', null, '', 'fave-secche'), $cipolla(1), $pomodorini(10), $i('Sedano', 1, 'costa', 'sedano'), $i('Cicorie selvatiche o bietole', null, '', 'cicoria-selvatica'), $i('Pane casereccio raffermo'), $olio(), $peperoncino, $sale],
    'passi' => [$p('Metti le fave in acqua fredda per tutta la notte.', 'pozzo', 'water'),
        $p('Sciacquale e mettile nel coccio coperte d\'acqua, salate, a fuoco molto dolce.', 'focolare', 'pour'),
        $p('Dopo tre quarti d\'ora aggiungi mezza cipolla, i pomodorini senza buccia e semi e una costa di sedano intera. Copri e finisci la cottura.', 'focolare', 'wait', 2700),
        $p('Lessa le cicorie o le bietole in acqua salata e tienile al caldo.', 'orto', 'pick'),
        $p('Metti nel piatto una fetta di pane senza crosta, condiscila con olio, versa sopra le fave e poi le verdure. Olio e peperoncino.', 'sala', 'plate')]],
    $fonte(107, 'Fave bianche secche con verdure e pane', 'Antonio Piceci'));

$R(['slug' => 'minestra-fave-olive', 'titolo' => 'Minestra di fave bianche e olive salentine', 'categoria' => 'legumi', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 90, 'tempo_attesa' => 720, 'stagioni' => ['inverno'],
    'descrizione' => 'Purea di fave secche cotta nella pignata con pancetta e cipolla, insaporita da olivette nere passate in padella.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['pentola di terracotta (pignata)', 'tegamino', 'cucchiaio di legno'], 'tecniche' => ['ammollo', 'purea'],
    'consigli' => 'Le fave restano a bagno tutta la notte e al mattino si cambia l\'acqua.',
    'frase_inizio' => 'Fave e olive nostre: più salentino di così.', 'frase_fine' => 'Mescola bene e porta in tavola.',
    'colori' => ['#e8cf8a', '#2f2a26', '#b5523b'],
    'ingredienti' => [$i('Fave secche bianche', 300, 'g', 'fave-secche'), $i('Olivette nere salentine', 1, 'mestolo', 'olive'), $aglio(2), $i('Pancetta fresca di maiale', 150, 'g'), $cipolla(1, 'piccola'), $pomodorini(), $i('Origano', null, '', 'origano'), $olio(.5, 'bicchiere'), $peperoncino, $sale],
    'passi' => [$p('Lascia le fave a bagno tutta la notte; al mattino sciacquale e rimettile in acqua fresca.', 'pozzo', 'water'),
        $p('Nella pignata rosola la pancetta a fettine sottili con la cipolla a velo.', 'focolare', 'stir'),
        $p('Aggiungi le fave, sale, un pizzico d\'origano e coprile d\'acqua fredda. Cuoci piano, poi lavorale col cucchiaio fino a farne una purea.', 'focolare', 'stir', 3600),
        $p('In un tegamino cuoci per pochi minuti le olive snocciolate con olio, aglio tritato e pomodorini; sale e peperoncino.', 'cantina', 'pour'),
        $p('Versa le olive nella pignata, mescola e servi.', 'sala', 'plate')]],
    $fonte(109, 'Minestra di fave bianche e olive salentine', 'Antonio Piceci'));

$R(['slug' => 'pignata-piselli-secchi', 'titolo' => 'Pignata di piselli secchi con pane fritto e cicorielle', 'categoria' => 'legumi', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 120, 'tempo_attesa' => 720, 'stagioni' => ['inverno', 'primavera'],
    'descrizione' => 'Piselli secchi cotti a lungo nella pignata, serviti con verdurine selvatiche e dadini di pane fritto, i «muèrsi».',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline. I dadini di pane fritto si chiamano muèrsi.', 'origine' => 'Salento.',
    'utensili' => ['pignata di terracotta', 'padella'], 'tecniche' => ['ammollo con bicarbonato', 'cottura lenta'],
    'consigli' => 'Gli odori si legano col filo da cucina, così a fine cottura si tolgono in un colpo.',
    'frase_inizio' => 'La pignata vuole tempo: un paio d\'ore buone.', 'frase_fine' => 'I muèrsi caldi sopra, che scrocchiano.',
    'colori' => ['#a8b26a', '#d9a05b', '#3f6b2f'],
    'ingredienti' => [$i('Piselli secchi'), $i('Bicarbonato', 1, 'cucchiaino'), $sale, $cipolla(1), $pomodorini(5), $prezzemolo, $i('Finocchietto selvatico', null, '', null, true), $i('Verdurine selvatiche'), $i('Pane casereccio'), $olio(), $peperoncino],
    'passi' => [$p('Metti i piselli a bagno per almeno dodici ore con un cucchiaino di bicarbonato e uno di sale.', 'pozzo', 'water'),
        $p('Sciacquali e mettili nella pignata coperti d\'acqua fredda con la cipolla in quattro, i pomodorini e gli odori legati.', 'focolare', 'pour'),
        $p('Porta a bollore, copri, abbassa e cuoci per un paio d\'ore, aggiungendo acqua bollente se serve.', 'focolare', 'wait', 7200),
        $p('Lessa le verdurine e scolale bene. Friggi il pane a dadini nell\'olio col peperoncino.', 'focolare', 'fry'),
        $p('Nel piatto fondo piselli, verdurine, olio e sopra i muèrsi ancora caldi.', 'sala', 'plate')]],
    $fonte(110, 'Pignata di piselli secchi con pane fritto e cicorielle spontanee', 'Antonio Piceci'));

$R(['slug' => 'zuppa-ceci-salentina', 'titolo' => 'Zuppa di ceci alla salentina', 'categoria' => 'legumi', 'classificazione' => 'variante',
    'porzioni' => 8, 'difficolta' => 1, 'tempo_preparazione' => 15, 'tempo_cottura' => 120, 'tempo_attesa' => 720, 'stagioni' => ['autunno', 'inverno'],
    'descrizione' => 'Ceci cotti piano nel coccio con aglio, sedano, pomodoro, prezzemolo e finocchietto, lasciati molto brodosi.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline. Il brodo si tiene per altre preparazioni.', 'origine' => 'Salento.',
    'utensili' => ['pentola di coccio', 'garza', 'filo da cucina'], 'tecniche' => ['ammollo', 'cottura lenta'],
    'consigli' => 'Deve restare brodosa: il brodo dei ceci serve anche per altro.',
    'frase_inizio' => 'I ceci migliori, e la pazienza della pentola di coccio.', 'frase_fine' => 'Un giro d\'olio buono sopra.',
    'colori' => ['#d8b36a', '#3f6b2f', '#c8402f'],
    'ingredienti' => [$i('Ceci secchi', 1, 'kg', 'ceci-secchi'), $aglio(3), $i('Sedano', 1, 'costa', 'sedano'), $i('Pomodori San Marzano', 2), $prezzemolo, $i('Finocchietto selvatico'), $i('Bicarbonato', 1, 'cucchiaino'), $olio(), $sale, $peperoncino],
    'passi' => [$p('La sera prima metti i ceci a bagno con un pizzico di sale e un cucchiaino di bicarbonato.', 'pozzo', 'water'),
        $p('Al mattino sciacquali e mettili nel coccio con aglio schiacciato, pomodori, sedano, prezzemolo legato e finocchietto nella garza.', 'focolare', 'pour'),
        $p('Coprili d\'acqua fredda e cuoci a fuoco dolce per almeno due ore, aggiungendo acqua bollente se serve. Sala a metà.', 'focolare', 'wait', 7200),
        $p('A fine cottura condisci con olio buono.', 'sala', 'plate')]],
    $fonte(111, 'Zuppa di ceci alla salentina', 'Antonio Piceci'));

$R(['slug' => 'zuppa-cipolle-salentina', 'titolo' => 'Zuppa di cipolle alla salentina', 'categoria' => 'legumi', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 20, 'tempo_cottura' => 90, 'stagioni' => ['primavera'],
    'descrizione' => 'Cipolle porraie stufate a lungo nel brodo di carne, gratinate in ciotole di coccio con pane all\'aglio e pecorino.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline. Le cipolle porraie in Salento si chiamano sponzali o «a canderola».', 'origine' => 'Salento.',
    'utensili' => ['pentola larga', 'ciotole di terracotta', 'forno con grill'], 'tecniche' => ['stufatura', 'gratinatura'],
    'consigli' => 'Le cipolle devono stracuocere a fuoco basso, con un goccio d\'acqua calda ogni tanto.',
    'frase_inizio' => 'Due chili di sponzali sembrano tanti, ma si riducono.', 'frase_fine' => 'Si mangia bollente, appena esce dal grill.',
    'colori' => ['#e7d6a3', '#b07a3a', '#f1e7c9'],
    'ingredienti' => [$sponzali(2, 'kg'), $olio(.5, 'bicchiere'), $i('Brodo di carne', 1.5, 'l'), $aglio(3), $pecorino(80), $sale, $pepe, $i('Pane raffermo', 12, 'fette')],
    'passi' => [$p('Tosta le fette di pane in forno, strofinale con l\'aglio e tienile da parte.', 'forno', 'oven'),
        $p('Fai imbiondire uno spicchio d\'aglio nell\'olio e toglilo prima che scurisca. Aggiungi le cipolle tagliate per il lungo, sale e pepe.', 'focolare', 'stir'),
        $p('Cuoci piano mezz\'ora, poi aggiungi il brodo bollente, copri e lascia andare finché le cipolle sono stracotte.', 'focolare', 'wait', 3600),
        $p('Versa nelle ciotole, metti sopra il pane all\'aglio, pecorino e pepe, e passa sotto il grill finché gratina.', 'forno', 'oven', 300)]],
    $fonte(112, 'Zuppa di cipolle alla salentina', 'Antonio Piceci'));

$R(['slug' => 'grano-ceci-peperoni', 'titolo' => 'Grano decorticato con ceci e peperoni', 'categoria' => 'legumi', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 60, 'tempo_attesa' => 720, 'stagioni' => ['estate', 'autunno'],
    'descrizione' => 'Grano (o farro) lessato e saltato con peperoni, ceci, cipolla e tanto prezzemolo.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['pentola larga', 'padella'], 'tecniche' => ['ammollo'],
    'consigli' => 'Lascia insaporire un quarto d\'ora a fuoco spento prima di riscaldare.',
    'frase_inizio' => 'Il grano si mette a bagno dodici ore.', 'frase_fine' => 'Si serve subito, bello caldo.',
    'colori' => ['#c9a64a', '#c8402f', '#3f6b2f'],
    'ingredienti' => [$i('Grano decorticato o farro', 400, 'g'), $i('Peperoni rossi', 2), $i('Peperoncini a cornetto rossi dolci', 3), $i('Ceci lessati', 150, 'g', 'ceci-secchi'), $cipolla(1), $aglio(2), $prezzemolo, $sale, $pepe, $olio(.5, 'bicchiere')],
    'passi' => [$p('Lascia il grano a bagno dodici ore, sciacquale e lessalo in abbondante acqua salata.', 'focolare', 'wait'),
        $p('Pulisci i peperoni e tagliali a pezzi.', 'orto', 'pick'),
        $p('Fai appassire cipolla tritata e aglio nell\'olio, aggiungi i peperoni e cuoci a fuoco forte dieci minuti. Sale e pepe, poi spegni e unisci i ceci.', 'focolare', 'stir', 600),
        $p('Scola il grano nella padella, aggiungi molto prezzemolo e lascia insaporire un quarto d\'ora a fuoco spento. Riscalda e servi.', 'sala', 'plate', 900)]],
    $fonte(108, 'Grano decorticato con ceci e peperoni', 'Antonio Piceci'));

/* ======================================================= PESCE E ZUPPE DI MARE */
$R(['slug' => 'zuppa-di-pesce-gallipoli', 'titolo' => 'Zuppa di pesce alla gallipolina', 'categoria' => 'secondi', 'classificazione' => 'tradizionale',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 40, 'tempo_cottura' => 40, 'stagioni' => [],
    'descrizione' => 'Scorfano, cernia, sarago, gamberi rossi, seppie e cozze cotti nella pentola di creta su un sugo di pomodoro, serviti sul pane fritto.',
    'storia' => 'La scheda indica Gallipoli come provenienza. Suggerisce di usare il sugo avanzato per gli spaghetti.', 'origine' => 'Gallipoli.',
    'utensili' => ['pentola di creta', 'scodelle di creta'], 'tecniche' => ['cottura a tempi diversi per ogni pesce'],
    'consigli' => 'Prima cozze, gamberi e seppie; il pesce intero entra a mezza cottura. Se puoi, metà acqua di mare.',
    'frase_inizio' => 'Questa è la zuppa di Gallipoli: pesce di scoglio e la pentola di creta.', 'frase_fine' => 'Col sugo che resta ci condisci gli spaghetti.',
    'colori' => ['#b5523b', '#e9a24f', '#2f2a26'],
    'ingredienti' => [$i('Scorfano', 700, 'g'), $i('Cernia', 700, 'g'), $i('Sarago', 700, 'g'), $i('Gamberi rossi', 500, 'g'), $i('Seppie', 500, 'g', 'seppie'), $i('Cozze nere', 500, 'g', 'cozze'), $olio(50, 'g'), $cipolla(1), $aglio(1), $i('Pomodori pelati', 300, 'g'), $prezzemolo, $pepe, $i('Aceto di vino'), $i('Pane raffermo'), $i('Acqua di mare', null, '', null, true)],
    'passi' => [$p('Apri le cozze lasciandole sul mezzo guscio. Pulisci i pesci e taglia le seppie a listelle.', 'pozzo', 'water'),
        $p('Rosola cipolla e aglio a fettine nell\'olio, poi aggiungi pelati, prezzemolo, pepe e una spruzzata d\'aceto. Dieci, quindici minuti.', 'focolare', 'stir', 900),
        $p('Versa nella pentola di creta con un po\' d\'acqua e altrettanta acqua di mare. Al bollore metti cozze, gamberi e seppie.', 'focolare', 'pour'),
        $p('A mezza cottura aggiungi il resto del pesce e finisci di cuocere.', 'focolare', 'wait', 900),
        $p('Servi nelle scodelle su fettine di pane raffermo fritto nell\'olio.', 'sala', 'plate')]],
    $fonte(120, 'Zuppa di pesce', '', $rus));

$R(['slug' => 'zuppa-frutti-di-mare-gallipolina', 'titolo' => 'Zuppa di frutti di mare e crostacei alla gallipolina', 'categoria' => 'secondi', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 30, 'tempo_cottura' => 25, 'stagioni' => [],
    'descrizione' => 'Gamberoni e granchi gallipolini rosolati, poi cozze, noci, vongole e fasolari aperti nel vino.',
    'storia' => 'Versione di Antonio Piceci, con Gallipoli come provenienza. In dialetto i gamberoni sono «cambiri russi» e i granchi «caùrri».', 'origine' => 'Gallipoli.',
    'utensili' => ['casseruola larga col coperchio'], 'tecniche' => ['apertura dei molluschi a coperchio chiuso'],
    'consigli' => 'Sciacqua i frutti di mare più volte, se puoi in acqua di mare, per togliere la sabbia.',
    'frase_inizio' => 'Quando arrivano i frutti di mare freschi da Gallipoli si fa festa.', 'frase_fine' => 'Con i crostini di pane fritto.',
    'colori' => ['#2f2a26', '#e9a24f', '#c8402f'],
    'ingredienti' => [$i('Cozze nere', 1, 'kg', 'cozze'), $i('Noci di mare (riccioline)', 1, 'kg'), $i('Vongole veraci', 1, 'kg'), $i('Fasolari', 500, 'g'), $i('Gamberoni', 12), $i('Granchi', 6), $olio(.5, 'bicchiere'), $aglio(2), $i('Vino bianco secco'), $pepe, $peperoncino, $sale, $i('Pane per crostini')],
    'passi' => [$p('Sciacqua più volte i frutti di mare.', 'pozzo', 'water'),
        $p('Rosola i gamberoni nell\'olio con l\'aglio schiacciato e sfuma col vino.', 'focolare', 'stir'),
        $p('Aggiungi i granchi tagliati in quattro; quando cambiano colore versa metà acqua calda e metà vino e alza il fuoco.', 'focolare', 'pour'),
        $p('Unisci i frutti di mare, copri e falli aprire. Sale, pepe e un pizzico di peperoncino.', 'focolare', 'wait', 480),
        $p('Servi con crostini di pane fritto.', 'sala', 'plate')]],
    $fonte(113, 'Zuppa di frutti di mare e crostacei alla gallipolina', 'Antonio Piceci'));

$R(['slug' => 'polpo-a-pignata', 'titolo' => 'Polpo alla pignata', 'titolo_dialetto' => 'pruppu a pignata', 'categoria' => 'secondi', 'classificazione' => 'tradizionale',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 20, 'tempo_cottura' => 60, 'stagioni' => [],
    'descrizione' => 'Polpo cotto senz\'acqua nel coccio con pomodoro, olio e cipolle; le patate si aggiungono verso la fine.',
    'storia' => 'Dalla raccolta «La cucina rusciara», pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['teglia o pignata di creta'], 'tecniche' => ['cottura nella propria acqua'],
    'consigli' => 'Niente acqua: il polpo cuoce nella sua. Le patate alla fine, se no si disfano.',
    'frase_inizio' => 'Il polpo va battuto e arricciato, poi ci pensa la pignata.', 'frase_fine' => 'Lu pùrpu se coce cu ll\'àcqua sòa.',
    'colori' => ['#8a3b3b', '#c8402f', '#e8cf8a'],
    'ingredienti' => [$i('Polpo', null, '', 'polpo'), $i('Succo di pomodoro'), $olio(), $cipolla(), $i('Patate', null, '', 'patate')],
    'passi' => [$p('Pulisci il polpo, battilo e fallo arricciare.', 'pozzo', 'water'),
        $p('Mettilo nel coccio con il succo di pomodoro, l\'olio e le cipolle, senza acqua. Copri e cuoci piano.', 'focolare', 'pour', 2700),
        $p('Verso la fine aggiungi le patate e finisci la cottura.', 'focolare', 'wait', 1200),
        $p('Portalo in tavola nel suo coccio.', 'sala', 'plate')]],
    $fonte(130, 'Polpo a pignata', '', $rus));

$R(['slug' => 'triglie-al-cartoccio', 'titolo' => 'Triglie al cartoccio', 'categoria' => 'secondi', 'classificazione' => 'tradizionale',
    'porzioni' => 5, 'difficolta' => 2, 'tempo_preparazione' => 75, 'tempo_cottura' => 30, 'stagioni' => ['estate'],
    'descrizione' => 'Triglie con le squame, asciugate al sole, farcite con prezzemolo e aglio e cotte nel cartoccio.',
    'storia' => 'Dalla raccolta «La cucina rusciara»; la scheda indica Porto Cesareo come provenienza.', 'origine' => 'Porto Cesareo.',
    'utensili' => ['carta da forno o stagnola', 'forno'], 'tecniche' => ['cottura al cartoccio'],
    'consigli' => 'Le squame non si tolgono. Si servono chiuse: il sugo resta nel cartoccio.',
    'frase_inizio' => 'Le triglie di Porto Cesareo: un\'ora al sole e poi nel forno.', 'frase_fine' => 'Aprilo a tavola, senti che profumo.',
    'colori' => ['#d9614a', '#3f6b2f', '#d8d1c0'],
    'ingredienti' => [$i('Triglie', 1, 'kg'), $olio(), $prezzemolo, $aglio(), $sale],
    'passi' => [$p('Pulisci le triglie senza togliere le squame e lavale bene.', 'pozzo', 'water'),
        $p('Lasciale al sole un\'ora circa, perché la pelle si asciughi.', 'belvedere', 'wait', 3600),
        $p('Trita prezzemolo e aglio, metti il trito dentro e un po\' fuori, ungile d\'olio e salale.', 'tavola', 'cut'),
        $p('Chiudile nel cartoccio e cuoci in forno caldo da venti a quaranta minuti, secondo la grandezza.', 'forno', 'oven', 1800),
        $p('Servile calde dentro il cartoccio.', 'sala', 'plate')]],
    $fonte(129, 'Triglie al cartoccio', '', $rus));

$R(['slug' => 'tiella-patate-zucchine-cozze', 'titolo' => 'Tiella di patate, zucchine e cozze', 'titolo_dialetto' => 'tajèddha', 'categoria' => 'secondi', 'classificazione' => 'variante',
    'porzioni' => 8, 'difficolta' => 2, 'tempo_preparazione' => 45, 'tempo_cottura' => 80, 'stagioni' => ['estate'],
    'descrizione' => 'Strati di patate, zucchine e cozze sul mezzo guscio con pecorino e mollica, cotti nell\'acqua delle cozze.',
    'storia' => 'Versione di Antonio Piceci. L\'autore la distingue dalla tiella barese e tarantina con il riso; l\'origine araba che cita è una sua opinione, non documentata nella scheda.', 'origine' => 'Salento.',
    'temperature' => ['forno 220 °C'], 'utensili' => ['tajèddha di terracotta', 'casseruola larga'], 'tecniche' => ['apertura delle cozze', 'cottura a strati'],
    'consigli' => 'Il liquido delle cozze, filtrato, è il condimento: deve coprire le patate.',
    'frase_inizio' => 'La tajèddha si fa a strati, con calma.', 'frase_fine' => 'Un\'ora e venti in forno, e tutta la casa profuma di mare.',
    'colori' => ['#e8cf8a', '#2f2a26', '#7aa05a'],
    'ingredienti' => [$i('Patate', 1, 'kg', 'patate'), $i('Cozze', 1.5, 'kg', 'cozze'), $i('Zucchine', 600, 'g'), $sponzali(3, ''), $pomodorini(6), $sale, $peperoncino, $prezzemolo, $aglio(2), $olio(2, 'cucchiai'), $i('Pecorino dolce'), $i('Mollica di pane raffermo')],
    'passi' => [$p('Affetta sottili patate e zucchine e mettile in una ciotola con sponzali, aglio, pomodorini, sale e peperoncino.', 'tavola', 'cut'),
        $p('Apri le cozze in casseruola con prezzemolo, aglio, due cucchiai d\'olio e un litro d\'acqua fredda. Filtra il liquido sulle verdure.', 'focolare', 'stir'),
        $p('Nella tajèddha fai uno strato di verdure, uno di cozze sul mezzo guscio e una spolverata di pecorino, mollica e prezzemolo. Ripeti.', 'tavola', 'shape'),
        $p('Versa il liquido fino a coprire le patate e cuoci in forno a 220 gradi per un\'ora e venti.', 'forno', 'oven', 4800)]],
    $fonte(96, 'Tiella di patate, zucchine e cozze', 'Antonio Piceci'));

$R(['slug' => 'tajeddha-parabita', 'titolo' => 'Tajeddha di Parabita', 'titolo_dialetto' => 'tajeddha', 'categoria' => 'secondi', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 60, 'tempo_cottura' => 60, 'stagioni' => [],
    'descrizione' => 'Teglia di patate sottili, cozze nere tarantine e un battuto di cipolla, pomodoro e prezzemolo, finita col pangrattato.',
    'storia' => 'Versione di Luciana Pisanello; la scheda indica Parabita come provenienza.', 'origine' => 'Parabita.',
    'temperature' => ['forno 180 °C'], 'utensili' => ['teglia media', 'padellino'], 'tecniche' => ['cottura a strati'],
    'consigli' => 'L\'acqua delle cozze è importantissima: se è poca aggiungi acqua appena salata.',
    'frase_inizio' => 'A Parabita la tajeddha si fa così.', 'frase_fine' => 'È pronta quando l\'acqua si è consumata.',
    'colori' => ['#e8cf8a', '#2f2a26', '#c8402f'],
    'ingredienti' => [$cipolla(), $i('Pomodori pelati'), $prezzemolo, $i('Patate', null, '', 'patate'), $i('Cozze nere', 1, 'kg', 'cozze'), $i('Pangrattato'), $olio()],
    'passi' => [$p('Ungi e impana la teglia. Prepara un battuto di cipolla, pelati e prezzemolo.', 'tavola', 'cut'),
        $p('Apri le cozze poche alla volta in un padellino e tieni da parte la loro acqua.', 'focolare', 'stir'),
        $p('Fai uno strato di patate sottili, uno di cozze sul mezzo guscio e uno di battuto, con un filo d\'olio. Ripeti tre volte e chiudi col pangrattato.', 'tavola', 'shape'),
        $p('Versa l\'acqua filtrata delle cozze e cuoci a 180 gradi finché si consuma.', 'forno', 'oven', 3600)]],
    $fonte(75, 'Tajeddha', 'Luciana Pisanello'));

/* ======================================================= PRIMI */
$R(['slug' => 'orecchiette-polpo-sponzali', 'titolo' => 'Orecchiette con il polpo e la cipolla lunga', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 60, 'stagioni' => ['primavera'],
    'descrizione' => 'Orecchiette scure condite con polpo cotto nella sua acqua, sponzali, pomodorini, acciuga e timo.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['casseruola col coperchio', 'padella larga'], 'tecniche' => ['cottura del polpo senz\'acqua'],
    'consigli' => 'Il polpo cuoce senz\'acqua e senza sale, a pentola coperta.',
    'frase_inizio' => 'Orecchiette scure e polpo: domenica di mare.', 'frase_fine' => 'Porta la padella in tavola, bollente.',
    'colori' => ['#7a5a3a', '#8a3b3b', '#7aa05a'],
    'ingredienti' => [$i('Orecchiette', 500, 'g'), $i('Polpo', 500, 'g', 'polpo'), $i('Acciuga', 1), $olio(), $prezzemolo, $sponzali(250), $pomodorini(100, 'g'), $peperoncino, $i('Timo fresco')],
    'passi' => [$p('Taglia il polpo pulito a rondelle sottili e mettilo in casseruola con mezzo bicchiere d\'olio, un po\' di sponzali e prezzemolo. Coperto, senz\'acqua.', 'focolare', 'pour', 2400),
        $p('In padella scalda l\'olio coi pomodorini a fettine, sciogli l\'acciuga con il resto degli sponzali, poi timo e peperoncino.', 'focolare', 'stir'),
        $p('Unisci il polpo e lascia insaporire dieci minuti.', 'focolare', 'wait', 600),
        $p('Cuoci le orecchiette, scolale al dente nella padella e saltale. Prezzemolo sopra.', 'sala', 'plate')]],
    $fonte(94, 'Orecchiette con il polipo e la cipolla lunga', 'Antonio Piceci'));

$R(['slug' => 'orecchiette-orzo-asparagi', 'titolo' => 'Orecchiette d\'orzo con gli asparagi', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 60, 'tempo_cottura' => 25, 'stagioni' => ['primavera'],
    'descrizione' => 'Orecchiette di farina d\'orzo e di grano con asparagi, sponzali, pomodorini e marzotica.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline. La marzotica è una ricotta salata.', 'origine' => 'Salento.',
    'utensili' => ['spianatoia', 'vaporiera', 'tegame'], 'tecniche' => ['pasta fatta a mano', 'cottura a vapore'],
    'consigli' => 'Gli asparagi a vapore dieci minuti; le punte restano intere.',
    'frase_inizio' => 'Primavera: asparagi e orecchiette d\'orzo.', 'frase_fine' => 'Una spolverata di cacioricotta e via.',
    'colori' => ['#8a6a3a', '#6f9a3a', '#f1e7c9'],
    'ingredienti' => [$i('Farina d\'orzo', 250, 'g'), $i('Semola di grano duro', 250, 'g', 'semola-rimacinata'), $i('Asparagi', 500, 'g'), $sponzali(2, ''), $olio(5, 'cucchiai'), $pomodorini(5), $i('Vino bianco secco', .5, 'bicchiere'), $sale, $peperoncino, $i('Marzotica (ricotta salata)', 200, 'g'), $i('Cacioricotta', null, '', 'cacioricotta')],
    'passi' => [$p('Impasta metà farina d\'orzo e metà di grano e forma le orecchiette; lasciale asciugare.', 'tavola', 'shape'),
        $p('Cuoci gli asparagi a vapore dieci minuti e tagliali a pezzetti, punte intere.', 'focolare', 'wait', 600),
        $p('Appassisci gli sponzali nell\'olio, aggiungi asparagi e pomodorini, sfuma col vino; sale e peperoncino, sei o sette minuti.', 'focolare', 'stir', 420),
        $p('Lessa le orecchiette, unisci la marzotica a scaglie al sugo e salta la pasta. Cacioricotta sopra.', 'sala', 'plate')]],
    $fonte(101, 'Orecchiette di orzo con gli asparagi', 'Antonio Piceci'));

$R(['slug' => 'pasta-e-fagioli-leccese', 'titolo' => 'Pasta e fagioli alla leccese', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_preparazione' => 15, 'tempo_cottura' => 30, 'stagioni' => ['autunno', 'inverno'],
    'descrizione' => 'Fagioli della pignata, in parte passati, con pasta mista spezzata e un cucchiaino di ricotta forte.',
    'storia' => 'Versione di Antonio Piceci. Prima di servirla la minestra deve «assettarsi», cioè addensarsi.', 'origine' => 'Lecce.',
    'utensili' => ['casseruola', 'frullatore', 'canovaccio'], 'tecniche' => ['pasta mista spezzata'],
    'consigli' => 'Spezza la pasta mista nel canovaccio con il batticarne.',
    'frase_inizio' => 'Le spezzature di pasta non si buttano mai.', 'frase_fine' => 'Lasciala riposare, che si assetti.',
    'colori' => ['#b07a4a', '#e8cf8a', '#3f6b2f'],
    'ingredienti' => [$i('Fagioli cotti nella pignata, con il loro brodo', 9, 'mestoli'), $i('Pasta mista spezzata', 300, 'g'), $sale, $peperoncino, $i('Ricotta forte', 1, 'cucchiaino', 'ricotta-forte'), $olio()],
    'passi' => [$p('Metti sei mestoli di fagioli col brodo in casseruola e frulla altri tre mestoli. Unisci tutto.', 'focolare', 'stir'),
        $p('Porta a bollore con due mestoli di liquido, butta la pasta spezzata, sale, peperoncino e la ricotta forte.', 'focolare', 'pour', 600),
        $p('Spegni e lasciala addensare un poco. Olio crudo e in tavola.', 'sala', 'plate', 300)]],
    $fonte(102, 'Pasta e fagioli alla leccese', 'Antonio Piceci'));

$R(['slug' => 'riso-fave-finocchietto', 'titolo' => 'Riso con le fave fresche e il finocchietto selvatico', 'categoria' => 'legumi', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 30, 'tempo_cottura' => 40, 'stagioni' => ['primavera'],
    'descrizione' => 'Minestra di riso con fave fresche sbucciate, finocchietto selvatico, sponzali e un poco di ricotta forte.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['due tegami'], 'tecniche' => ['sbucciatura delle fave'],
    'consigli' => 'Non deve venire asciutto: è una minestra.', 'frase_inizio' => 'Le fave fresche di primavera, sbucciate una per una.', 'frase_fine' => 'Pepe nero e pecorino dolce, generosi.',
    'colori' => ['#a8c46a', '#f1e7c9', '#3f6b2f'],
    'ingredienti' => [$i('Fave fresche', 800, 'g'), $olio(6, 'cucchiai'), $sale, $i('Finocchietto selvatico', 100, 'g'), $sponzali(150), $pomodorini(10), $i('Riso'), $i('Vino bianco', .5, 'bicchiere'), $i('Ricotta forte', .5, 'cucchiaino', 'ricotta-forte'), $pepe, $i('Pecorino dolce')],
    'passi' => [$p('Sguscia le fave e togli la pellicina; rosolale dieci minuti nell\'olio, coprile d\'acqua calda e cuocile coperte.', 'orto', 'pick'),
        $p('Lessa il finocchietto dieci minuti in acqua salata.', 'focolare', 'wait', 600),
        $p('In un altro tegame stufa gli sponzali finché sono tenerissimi, poi aggiungi i pomodorini.', 'focolare', 'stir'),
        $p('Tosta il riso nel tegame, sfuma col vino, aggiungi fave, finocchietto e tre mestoli d\'acqua.', 'focolare', 'pour'),
        $p('A metà cottura metti la ricotta forte; alla fine pepe nero e pecorino dolce.', 'sala', 'plate')]],
    $fonte(104, 'Riso con le fave verdi fresche e il finocchietto selvatico', 'Antonio Piceci'));

$R(['slug' => 'spaghetti-mollica-acciughe', 'titolo' => 'Spaghetti con mollica di pane e acciughe', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_preparazione' => 10, 'tempo_cottura' => 15, 'stagioni' => [],
    'descrizione' => 'Spaghetti con acciughe sciolte nell\'olio e pomodorini, coperti di mollica tostata col prezzemolo e l\'aglio.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['tegamino', 'padella larga'], 'tecniche' => ['mollica tostata'],
    'consigli' => 'La mollica si colora senza bruciare.', 'frase_inizio' => 'Il formaggio dei poveri è la mollica tostata.', 'frase_fine' => 'Tanta mollica sopra, croccante.',
    'colori' => ['#d9a05b', '#c8402f', '#4f7a3a'],
    'ingredienti' => [$i('Spaghetti', 500, 'g'), $i('Pomodori piccoli maturi', 5), $i('Acciughe sott\'olio', 10), $aglio(1), $olio(.5, 'bicchiere'), $peperoncino, $i('Mollica di pane', 2, 'pugni'), $prezzemolo],
    'passi' => [$p('Tosta la mollica in due cucchiai d\'olio, poi condiscila con prezzemolo, sale e aglio spremuto.', 'focolare', 'stir'),
        $p('In padella sciogli le acciughe nell\'olio col cucchiaio di legno, aggiungi i pomodorini in quattro; sale e peperoncino.', 'focolare', 'stir'),
        $p('Scola gli spaghetti al dente nella padella, falli insaporire e spegni. Coprili di mollica.', 'sala', 'plate')]],
    $fonte(95, 'Spaghetti con mollica di pane e acciughe', 'Antonio Piceci'));

$R(['slug' => 'tubettini-pesce-povero', 'titolo' => 'Tubettini col sugo di pesce povero', 'titolo_dialetto' => 'paternosci', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_preparazione' => 15, 'tempo_cottura' => 25, 'stagioni' => ['estate'],
    'descrizione' => 'Tubettini rigati («paternosci») con alici fresche e pomodorini estivi, aglio e peperoncino.',
    'storia' => 'Versione di Antonio Piceci. L\'autore lo dice semplice, economico e saporito.', 'origine' => 'Salento.',
    'utensili' => ['padella'], 'tecniche' => [], 'consigli' => 'Fuoco forte per un quarto d\'ora.',
    'frase_inizio' => 'Le alici costano poco e sono buonissime.', 'frase_fine' => 'Tanto prezzemolo e si mangia.',
    'colori' => ['#c8402f', '#9aa6ad', '#4f7a3a'],
    'ingredienti' => [$i('Tubettini rigati'), $i('Pomodorini freschi', 400, 'g', 'pomodorini'), $i('Alici fresche', 200, 'g'), $olio(.5, 'bicchiere'), $peperoncino, $aglio(2), $prezzemolo, $sale],
    'passi' => [$p('Versa i pomodorini a rondelle nell\'olio caldo e aggiungi le alici diliscate e lavate.', 'focolare', 'stir'),
        $p('Cuoci a fuoco forte un quarto d\'ora; sale, aglio a lamelle sottili e peperoncino.', 'focolare', 'wait', 900),
        $p('Lessa i tubettini, scolali nella padella con tre cucchiai di prezzemolo e mescola.', 'sala', 'plate')]],
    $fonte(97, 'Tubettini col sugo di pesce povero', 'Antonio Piceci'));

$R(['slug' => 'gnocchi-salentina', 'titolo' => 'Gnocchi di patate alla maniera salentina', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 60, 'tempo_cottura' => 40, 'stagioni' => ['autunno', 'inverno'],
    'descrizione' => 'Gnocchi di patate con un po\' di pecorino nell\'impasto, conditi con ragù di cavallo e pecorino.',
    'storia' => 'Versione di Antonio Piceci pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['schiacciapatate', 'spianatoia', 'forchetta', 'scolagnocchi'], 'tecniche' => ['rigatura sulla forchetta'],
    'consigli' => 'Poca farina sulle mani, se no sanno di farina.', 'frase_inizio' => 'Gli gnocchi si fanno con le patate ancora calde.', 'frase_fine' => 'Col ragù di cavallo, come si deve.',
    'colori' => ['#f1d27a', '#8a3b3b', '#f7f1e3'],
    'ingredienti' => [$i('Patate', 1.5, 'kg', 'patate'), $i('Farina 00', 400, 'g', 'farina-00'), $i('Uova', 1, '', 'uova'), $sale, $pepe, $pecorino(1, 'cucchiaio'), $i('Ragù di carne di cavallo')],
    'passi' => [$p('Lessa le patate con la buccia, pelale e passale calde.', 'focolare', 'wait', 1800),
        $p('Impasta con pecorino, uovo, sale, pepe e la farina che assorbono.', 'tavola', 'knead'),
        $p('Fai bastoncini, taglia pezzi di due centimetri e rigali sulla forchetta.', 'tavola', 'shape'),
        $p('Lessali pochi alla volta e tirali su appena salgono a galla. Ragù e pecorino.', 'sala', 'plate')]],
    $fonte(98, 'Gnocchi di patate alla maniera salentina', 'Antonio Piceci'));

$R(['slug' => 'pizzarieddhi-crusca', 'titolo' => 'Pizzarieddhi di semola e di crusca', 'titolo_dialetto' => 'pizzarieddhi', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 2, 'tempo_preparazione' => 60, 'tempo_cottura' => 20, 'stagioni' => [],
    'descrizione' => 'Maccheroncini al ferretto, metà di semola e metà di crusca, cotti a parte e conditi col sugo di cavallo.',
    'storia' => 'Versione di Antonio Piceci: la semola era la farina di chi poteva permettersela, la crusca quella di chi aveva poco.', 'origine' => 'Salento.',
    'utensili' => ['ferretto', 'due casseruole'], 'tecniche' => ['pasta al ferretto'],
    'consigli' => 'Le due paste cuociono in tempi diversi: due pentole.', 'frase_inizio' => 'Una volta la crusca era dei poveri, oggi la cercano tutti.', 'frase_fine' => 'Pecorino piccante sopra.',
    'colori' => ['#c9a64a', '#7a5a3a', '#8a3b3b'],
    'ingredienti' => [$i('Semola di grano duro', 250, 'g', 'semola-rimacinata'), $i('Farina di crusca', 250, 'g'), $i('Sugo di carne di cavallo'), $i('Pecorino piccante')],
    'passi' => [$p('Fai i maccheroncini col ferretto: metà con la semola, metà con la crusca.', 'tavola', 'roll'),
        $p('Lessali in due pentole diverse e scolali quando hanno la stessa consistenza.', 'focolare', 'wait'),
        $p('Condisci col sugo di cavallo e qualche pezzetto di carne. Pecorino piccante.', 'sala', 'plate')]],
    $fonte(99, 'Maccheroncini (pizzarieddhi) al ferretto', 'Antonio Piceci'));

$R(['slug' => 'pizzicarieddhi-agnello', 'titolo' => 'Orecchiette e maccheroncini devozionali col sugo d\'agnello', 'titolo_dialetto' => 'pizzicarieddhi', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 8, 'difficolta' => 2, 'tempo_preparazione' => 60, 'tempo_cottura' => 120, 'stagioni' => [],
    'descrizione' => 'Orecchiette e maccheroncini fatti in casa con un ragù d\'agnellone cotto un\'ora e mezza nella salsa.',
    'storia' => 'Versione di Antonio Piceci, che li chiama «devozionali». La scheda non dice a quale festa siano legati.', 'origine' => 'Salento.',
    'utensili' => ['casseruola larga', 'spianatoia'], 'tecniche' => ['ragù a cottura lunga'],
    'consigli' => 'Il ragù va a fuoco basso, coperto, almeno novanta minuti.', 'frase_inizio' => 'Questo è un piatto da giorno di festa.', 'frase_fine' => 'I pezzetti d\'agnello tutto intorno.',
    'colori' => ['#8a3b3b', '#f1d27a', '#c8402f'],
    'ingredienti' => [$i('Orecchiette e maccheroncini fatti in casa'), $olio(.5, 'bicchiere'), $cipolla(1, 'grossa'), $i('Polpa di agnellone', 1.5, 'kg'), $i('Vino rosso', .5, 'bicchiere'), $i('Salsa di pomodoro', 2, 'l', 'passata'), $i('Concentrato di pomodoro', 1, 'cucchiaio'), $peperoncino, $sale, $pecorino()],
    'passi' => [$p('Fai le orecchiette e i maccheroncini e lasciali asciugare.', 'tavola', 'shape'),
        $p('Soffriggi la cipolla a fette, rosola l\'agnello, sfuma col vino e aggiungi la salsa, un mestolo d\'acqua e il concentrato.', 'focolare', 'stir'),
        $p('Copri e cuoci a fuoco basso almeno un\'ora e mezza; poi taglia la carne a pezzetti e rimettila nel sugo.', 'focolare', 'wait', 5400),
        $p('Lessa le due paste a parte, condiscile col sugo e pecorino, con la carne intorno.', 'sala', 'plate')]],
    $fonte(100, 'Orecchette e maccheroncini devozionali (pizzicarieddhi)', 'Antonio Piceci'));

$R(['slug' => 'tria-ragu-seppia', 'titolo' => 'Lasagnette leccesi col ragù di seppia', 'categoria' => 'pasta', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 30, 'tempo_cottura' => 75, 'stagioni' => [],
    'descrizione' => 'Tria in parte lessata e in parte fritta, condita con un ragù di seppioline.',
    'storia' => 'Versione di Antonio Piceci. La tria è una tagliatella casereccia di semola di grano duro; anche nei ciceri e tria una parte si frigge.', 'origine' => 'Lecce.',
    'utensili' => ['casseruola col coperchio', 'padella'], 'tecniche' => ['pasta fritta'],
    'consigli' => 'La tria si frigge partendo da olio freddo, fino al color ambra scuro.', 'frase_inizio' => 'Un po\' di tria si frigge: è il segreto leccese.', 'frase_fine' => 'Prezzemolo e pecorino sopra.',
    'colori' => ['#2f2a26', '#c8402f', '#d9a05b'],
    'ingredienti' => [$i('Tria (tagliatelle di semola)', 500, 'g'), $i('Seppie piccole', 1, 'kg', 'seppie'), $prezzemolo, $olio(1, 'bicchiere'), $i('Vino bianco secco', .5, 'bicchiere'), $aglio(1), $peperoncino, $sale, $pecorino(40), $i('Salsa di pomodoro al basilico', 1.5, 'kg', 'passata')],
    'passi' => [$p('Pulisci le seppie e tagliale a listarelle.', 'pozzo', 'water'),
        $p('Rosolale con olio e aglio, sfuma col vino, aggiungi la salsa cruda, sale e peperoncino. Copri e cuoci un\'ora.', 'focolare', 'stir', 3600),
        $p('Friggi 200 grammi di tria cruda partendo da olio freddo finché è ambrata.', 'focolare', 'fry'),
        $p('Lessa il resto della tria al dente, uniscila a quella fritta e condisci col ragù. Prezzemolo e pecorino.', 'sala', 'plate')]],
    $fonte(92, 'Lasagnette leccesi col ragù di seppia', 'Antonio Piceci'));

$R(['slug' => 'spaghetti-sprusciani', 'titolo' => 'Spaghetti con gli sprusciani', 'categoria' => 'pasta', 'classificazione' => 'moderna',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 20, 'stagioni' => ['primavera'],
    'descrizione' => 'Spaghetti cotti insieme agli sprusciani, verdurine spontanee della campagna, con sugo di pomodorini e pecorino piccante.',
    'storia' => 'Ricetta di Antonio Piceci, che dice di averla creata dopo aver conosciuto gli sprusciani ad Arnesano.', 'origine' => 'Arnesano (ricetta d\'autore).',
    'utensili' => ['pentola ampia', 'padella'], 'tecniche' => ['verdure cotte con la pasta'],
    'consigli' => 'Le verdurine vanno lavate più volte: sono piene di terra.', 'frase_inizio' => 'Questa è nuova, l\'ha inventata un cuoco di qua.', 'frase_fine' => 'Peperoncino fresco a rondelle, per chi lo vuole.',
    'colori' => ['#4f7a3a', '#c8402f', '#f1e7c9'],
    'ingredienti' => [$i('Spaghetti', 500, 'g'), $i('Sprusciani (verdurine spontanee)', 1, 'kg'), $aglio(2), $olio(.5, 'bicchiere'), $i('Pomodori freschi', 200, 'g'), $i('Vino bianco secco'), $i('Pecorino piccante'), $peperoncino, $sale],
    'passi' => [$p('Pulisci gli sprusciani e sciacquali più volte.', 'orto', 'pick'),
        $p('Rosola uno spicchio d\'aglio e toglilo; aggiungi i pomodorini, sale e peperoncino, sfuma col vino e unisci l\'altro aglio a lamelle.', 'focolare', 'stir'),
        $p('Butta le verdurine nell\'acqua bollente salata, dopo otto o nove minuti aggiungi gli spaghetti.', 'focolare', 'pour', 540),
        $p('Scola tutto al dente nella padella, insaporisci e copri di pecorino piccante.', 'sala', 'plate')]],
    $fonte(105, 'Spaghetti con verdurine selvatiche', 'Antonio Piceci'));

/* ======================================================= CARNE */
$R(['slug' => 'polpette-di-carne', 'titolo' => 'Polpette di carne al sugo', 'categoria' => 'secondi', 'classificazione' => 'tradizionale',
    'porzioni' => 6, 'difficolta' => 1, 'tempo_preparazione' => 30, 'tempo_cottura' => 60, 'stagioni' => [],
    'descrizione' => 'Polpette di carne, pecorino e pangrattato, fritte e poi passate in forno nella salsa di pomodoro.',
    'storia' => 'Dalla raccolta «La cucina rusciara», pubblicata da Salentonline.', 'origine' => 'Salento.',
    'temperature' => ['forno moderato'], 'utensili' => ['teglia', 'padella'], 'tecniche' => ['frittura', 'cottura in forno'],
    'consigli' => 'Bagna l\'impasto col latte se la carne è di vitello o cavallo, col vino se è di maiale.', 'frase_inizio' => 'Le polpette si fanno grandi come una noce.', 'frase_fine' => 'Molto calde, mi raccomando.',
    'colori' => ['#8a3b3b', '#c8402f', '#d9a05b'],
    'ingredienti' => [$i('Carne trita', 1, 'kg'), $i('Uova', 2, '', 'uova'), $i('Pecorino', 100, 'g'), $i('Pangrattato', 300, 'g'), $aglio(), $prezzemolo, $sale, $pepe, $i('Salsa di pomodoro', null, '', 'passata'), $i('Latte o vino', null, '', null, true), $i('Olio per friggere', null, '', 'olio-semi')],
    'passi' => [$p('Impasta energicamente carne, uova, pecorino, pangrattato, aglio, prezzemolo, sale e pepe.', 'tavola', 'knead'),
        $p('Con le mani bagnate fai palline grandi come una noce.', 'tavola', 'shape'),
        $p('Friggile in olio bollente.', 'focolare', 'fry'),
        $p('Mettile in teglia, coprile di salsa e cuoci in forno moderato una quarantina di minuti.', 'forno', 'oven', 2400)]],
    $fonte(131, 'Polpette di carne', '', $rus));

$R(['slug' => 'agnello-patate-forno', 'titolo' => 'Agnello con patate al forno', 'categoria' => 'secondi', 'classificazione' => 'variante',
    'porzioni' => 8, 'difficolta' => 2, 'tempo_preparazione' => 30, 'tempo_cottura' => 90, 'stagioni' => ['primavera'],
    'descrizione' => 'Agnello a pezzi nello «stanàtu» con pomodorini, aglio e cipolla, poi patate e rosmarino, gratinato col pangrattato.',
    'storia' => 'Versione di Antonio Piceci. Lu stanàtu è la grande teglia d\'alluminio.', 'origine' => 'Salento.',
    'temperature' => ['forno 220 °C'], 'utensili' => ['teglia grande (stanàtu)'], 'tecniche' => ['cottura in due tempi'],
    'consigli' => 'Agnello e patate devono finire di cuocere insieme.', 'frase_inizio' => 'Lu stanàtu grande, quello delle feste.', 'frase_fine' => 'Fallo intiepidire un po\' prima di servire.',
    'colori' => ['#8a5a3a', '#e8cf8a', '#4f7a3a'],
    'ingredienti' => [$i('Agnello con l\'osso', 3, 'kg'), $i('Patate', 1.5, 'kg', 'patate'), $olio(.5, 'bicchiere'), $aglio(2), $cipolla(.5), $i('Pangrattato'), $pomodorini(20), $i('Rosmarino fresco', 1, 'rametto'), $i('Vino bianco secco'), $sale, $pepe, $peperoncino],
    'passi' => [$p('Metti nella teglia l\'agnello con aglio a lamelle, cipolla a fette, pomodorini, peperoncino, sale e olio. Rigira con le mani.', 'tavola', 'knead'),
        $p('Aggiungi un mestolo di acqua e vino e inforna a 220 gradi per mezz\'ora.', 'forno', 'oven', 1800),
        $p('Unisci le patate a spicchi, sale, una spruzzata di vino e il rosmarino; torna in forno finché è tutto cotto.', 'forno', 'oven', 3000),
        $p('Spolvera di pangrattato e passa qualche minuto sotto il grill.', 'forno', 'oven', 300)]],
    $fonte(117, 'Agnello con patate al forno', 'Antonio Piceci'));

$R(['slug' => 'coniglio-alla-genovese', 'titolo' => 'Coniglio alla genovese', 'categoria' => 'secondi', 'classificazione' => 'variante',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 30, 'tempo_cottura' => 70, 'stagioni' => [],
    'descrizione' => 'Coniglio cotto in tanta cipolla e vino rosso, con patate fritte unite alla fine.',
    'storia' => 'Versione di Antonio Piceci. Secondo l\'autore «genovese» indica solo un condimento con molta cipolla.', 'origine' => 'Salento.',
    'utensili' => ['casseruola ampia e bassa', 'padella'], 'tecniche' => ['stufatura nella cipolla'],
    'consigli' => 'Un mezzo mestolo d\'acqua bollente fa imbiondire la cipolla senza bruciarla.', 'frase_inizio' => 'Genovese, ma di Genova non ha niente: è tutta cipolla.', 'frase_fine' => 'Le patate prendono il sugo del coniglio.',
    'colori' => ['#8a5a3a', '#e7d6a3', '#d9a05b'],
    'ingredienti' => [$olio(1, 'bicchiere'), $aglio(2), $cipolla(3, 'grosse'), $i('Coniglio a pezzi'), $i('Vino rosso', 1, 'bicchiere'), $i('Peperoncino fresco'), $i('Patate', 2, 'kg', 'patate'), $sale],
    'passi' => [$p('Rosola l\'aglio e toglilo; aggiungi le cipolle sottili e un mezzo mestolo d\'acqua bollente.', 'focolare', 'stir'),
        $p('Unisci il coniglio, soffriggi cinque minuti, poi vino, sale e peperoncino.', 'focolare', 'stir'),
        $p('Fai evaporare, aggiungi un po\' d\'acqua bollente, copri e cuoci.', 'focolare', 'wait', 3000),
        $p('Friggi le patate a tocchetti e uniscile al coniglio, girandole piano.', 'focolare', 'fry')]],
    $fonte(118, 'Coniglio alla genovese', 'Antonio Piceci'));

/* ======================================================= VERDURE */
$R(['slug' => 'cicureddre-a-pignatu', 'titolo' => 'Cicorie alla pignata con la ventresca', 'titolo_dialetto' => 'cicureddre a pignatu', 'categoria' => 'verdure', 'classificazione' => 'tradizionale',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 40, 'stagioni' => ['autunno', 'inverno', 'primavera'],
    'descrizione' => 'Cicorie selvatiche lessate al dente e finite nel tegame con ventresca di maiale, cipolla, vino e formaggio.',
    'storia' => 'Scheda di Salentonline, senza autore indicato.', 'origine' => 'Salento.',
    'utensili' => ['pentola', 'tegame'], 'tecniche' => ['lessatura al dente'],
    'consigli' => 'Le cicorie selvatiche si lavano tante volte.', 'frase_inizio' => 'Cicorie di campo e un po\' di ventresca.', 'frase_fine' => 'Pepe o peperoncino, come preferisci.',
    'colori' => ['#3f6b2f', '#d8b38a', '#f1e7c9'],
    'ingredienti' => [$i('Cicorie selvatiche', null, '', 'cicoria-selvatica'), $sale, $i('Alloro', null, '', 'alloro'), $i('Ventresca di maiale'), $cipolla(), $i('Vino'), $i('Formaggio grattugiato'), $i('Pepe o peperoncino')],
    'passi' => [$p('Pulisci e lava più volte le cicorie, lessale in acqua salata e scolale al dente.', 'orto', 'pick'),
        $p('Soffriggi la ventresca a pezzetti con l\'alloro, poi cipolla tritata e vino; aggiungi acqua calda se serve.', 'focolare', 'stir', 1200),
        $p('Prima che la carne sia cotta unisci le cicorie strizzate, formaggio e pepe, e fai insaporire.', 'focolare', 'stir'),
        $p('In tavola, calde.', 'sala', 'plate')]],
    $fonte(83, 'Cicureddre a pignatu', ''));

$R(['slug' => 'zanguni-a-pignata', 'titolo' => 'Zanguni alla pignata', 'titolo_dialetto' => 'zanguni a pignata', 'categoria' => 'verdure', 'classificazione' => 'tradizionale',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 40, 'stagioni' => ['primavera'],
    'descrizione' => 'Erbe selvatiche (zanguni) cotte nel coccio con pancetta e pomodori, servite con tanto pecorino.',
    'storia' => 'Dalla raccolta «La cucina rusciara». La scheda chiama gli zanguni tarassaco e cardo selvatico: la redazione dovrà verificare a quale pianta si riferiscano.', 'origine' => 'Salento.',
    'utensili' => ['pentola di terracotta'], 'tecniche' => ['scottatura'],
    'consigli' => 'Lavali più volte nell\'acqua bollente prima di cuocerli.', 'frase_inizio' => 'Gli zanguni si raccolgono in campagna.', 'frase_fine' => 'Pecorino abbondante sopra.',
    'colori' => ['#4f7a3a', '#c8402f', '#f1e7c9'],
    'ingredienti' => [$i('Zanguni', 2, 'kg'), $i('Pancetta di maiale'), $i('Pomodori pelati', 7), $olio(), $pecorino()],
    'passi' => [$p('Pulisci gli zanguni dalle foglie secche e lavali più volte in acqua bollente.', 'orto', 'pick'),
        $p('Nel coccio soffriggi la pancetta a dadini con i pelati e poco olio, una decina di minuti.', 'focolare', 'stir', 600),
        $p('Aggiungi gli zanguni e cuoci finché sono teneri.', 'focolare', 'wait', 1500),
        $p('Servili caldi con molto pecorino.', 'sala', 'plate')]],
    $fonte(128, 'Zanguni a pignata', '', $rus));

$R(['slug' => 'rape-affogate', 'titolo' => 'Rape affogate', 'categoria' => 'verdure', 'classificazione' => 'tradizionale',
    'porzioni' => 5, 'difficolta' => 1, 'tempo_preparazione' => 15, 'tempo_cottura' => 30, 'stagioni' => ['autunno', 'inverno'],
    'descrizione' => 'Cuori di rapa stufati senz\'acqua con olio, aceto e peperoncino finché sono quasi sfatti.',
    'storia' => 'Dalla raccolta «La cucina rusciara», pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['pentola col coperchio'], 'tecniche' => ['stufatura senz\'acqua'],
    'consigli' => 'Usa anche le foglioline più tenere.', 'frase_inizio' => 'Le rape si affogano nell\'olio, non nell\'acqua.', 'frase_fine' => 'Quasi sfatte, così sono buone.',
    'colori' => ['#3f6b2f', '#c9a64a', '#c8402f'],
    'ingredienti' => [$i('Cuori di rapa'), $sale, $olio(), $i('Aceto di vino', .5, 'bicchiere'), $peperoncino],
    'passi' => [$p('Pulisci i cuori di rapa con le foglioline tenere e lavali bene.', 'orto', 'pick'),
        $p('Mettili in pentola senz\'acqua con sale, tanto olio, l\'aceto e il peperoncino.', 'focolare', 'pour'),
        $p('Copri e cuoci, girando ogni tanto, finché sono quasi sfatti.', 'focolare', 'stir', 1800)]],
    $fonte(127, 'Rape affogate', '', $rus));

$R(['slug' => 'peperoni-gialli-arrostiti', 'titolo' => 'Peperoni gialli arrostiti', 'categoria' => 'verdure', 'classificazione' => 'tradizionale',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_preparazione' => 15, 'tempo_cottura' => 25, 'tempo_attesa' => 60, 'stagioni' => ['estate'],
    'descrizione' => 'Peperoni gialli cotti sulla brace, spellati e conditi con prezzemolo, aglio, sale e olio.',
    'storia' => 'Dalla raccolta «La cucina rusciara». La scheda li consiglia con carne e pesce.', 'origine' => 'Salento.',
    'utensili' => ['brace o griglia'], 'tecniche' => ['arrostitura'],
    'consigli' => 'Lasciali riposare almeno un\'ora nel condimento.', 'frase_inizio' => 'I peperoni gialli sulla brace.', 'frase_fine' => 'Dopo un\'ora hanno preso sapore.',
    'colori' => ['#e9c24f', '#4f7a3a', '#d9a05b'],
    'ingredienti' => [$i('Peperoni gialli'), $prezzemolo, $olio(), $aglio(), $sale],
    'passi' => [$p('Lava e asciuga i peperoni e arrostiscili sulla brace, girandoli.', 'forno', 'oven', 1500),
        $p('Spellali e tagliali a listelle in un piatto ovale.', 'tavola', 'cut'),
        $p('Condiscili con prezzemolo e aglio tritati, sale e olio e lasciali un\'ora.', 'tavola', 'sprinkle', 3600)]],
    $fonte(126, 'Peperoni gialli arrostiti', '', $rus));

$R(['slug' => 'carciofi-agrodolce-casarano', 'titolo' => 'Carciofi in agrodolce', 'categoria' => 'verdure', 'classificazione' => 'variante',
    'porzioni' => 4, 'difficolta' => 1, 'tempo_preparazione' => 20, 'tempo_cottura' => 15, 'stagioni' => ['inverno', 'primavera'],
    'descrizione' => 'Spicchi di carciofo in padella con un\'idea d\'aglio, succo di limone e una punta di zucchero.',
    'storia' => 'Versione di Ugo Primiceri; la scheda indica Casarano come provenienza.', 'origine' => 'Casarano.',
    'utensili' => ['padella'], 'tecniche' => ['agrodolce'],
    'consigli' => 'Le dosi si regolano a occhio: nessun sapore deve prevalere.', 'frase_inizio' => 'Limone e un pizzico di zucchero: l\'equilibrio è tutto.', 'frase_fine' => 'Tiepidi o a temperatura ambiente.',
    'colori' => ['#6f8a4a', '#e9e07a', '#f1e7c9'],
    'ingredienti' => [$i('Carciofi', 4), $i('Limoni', 3, '', 'limone'), $aglio(.5), $sale, $i('Zucchero', null, '', 'zucchero'), $pepe, $olio()],
    'passi' => [$p('Monda i carciofi, tagliali a spicchi e tienili in acqua e limone.', 'orto', 'pick'),
        $p('Scalda l\'olio con pochissimo aglio e aggiungi i carciofi; sala.', 'focolare', 'stir'),
        $p('Bagna col succo di limone e cuoci al punto che preferisci.', 'focolare', 'wait', 900),
        $p('Spegni, aggiungi una punta di zucchero e, se piace, pepe.', 'sala', 'plate')]],
    $fonte(148, 'Carciofi in agrodolce', 'Ugo Primiceri'));

/* ======================================================= PANE E FORNO */
$R(['slug' => 'taralli-finocchio', 'titolo' => 'Taralli al seme di finocchio', 'categoria' => 'pane', 'classificazione' => 'tradizionale',
    'porzioni' => 40, 'unita_porzioni' => 'pezzi', 'difficolta' => 3, 'tempo_preparazione' => 90, 'tempo_cottura' => 20, 'stagioni' => [],
    'descrizione' => 'Taralli con olio aromatizzato al limone e semi di finocchio, scottati in acqua e poi cotti in forno caldo.',
    'storia' => 'Dal Ricettario Salentino di Patrizia Pacella Coluccia, pubblicato da Salentonline. Il bollore serve a lucidarli, non a cuocerli.', 'origine' => 'Salento.',
    'utensili' => ['spianatoia', 'pentola', 'forno'], 'tecniche' => ['scottatura', 'doppia cottura'],
    'consigli' => 'Tirali fuori dall\'acqua appena vengono a galla.', 'frase_inizio' => 'I taralli si bollono e poi si infornano.', 'frase_fine' => 'Venti minuti in forno molto caldo.',
    'colori' => ['#d9b06a', '#8a6a3a', '#f1e7c9'],
    'ingredienti' => [$i('Farina', 1, 'kg', 'farina'), $olio(125, 'g'), $i('Semi di finocchio', 50, 'g'), $i('Alcol per alimenti', 50, 'g'), $lievito(.5, 'cubetto'), $i('Sale fino', 1, 'cucchiaio', 'sale'), $pepe, $i('Scorza di limone', 1, '', 'limone')],
    'passi' => [$p('Scalda l\'olio con la scorza di limone e lascialo raffreddare.', 'focolare', 'wait'),
        $p('Farina a fontana: l\'olio, poi semi, sale, pepe, alcol e il lievito sciolto in poca acqua tiepida. Impasta.', 'tavola', 'knead'),
        $p('Forma i taralli.', 'tavola', 'shape'),
        $p('Tuffali nell\'acqua bollente e tirali su appena vengono a galla; falli asciugare.', 'focolare', 'water'),
        $p('Cuoci in forno molto caldo per venti minuti.', 'forno', 'oven', 1200)]],
    $fonte(81, 'Taralli al seme di finocchio', 'Patrizia Pacella Coluccia', $pac));

$R(['slug' => 'panzarotti-lecce', 'titolo' => 'Panzarotti di Lecce', 'categoria' => 'fritti', 'classificazione' => 'tradizionale',
    'porzioni' => 6, 'difficolta' => 2, 'tempo_preparazione' => 90, 'tempo_cottura' => 20, 'stagioni' => [],
    'descrizione' => 'Pasta di farina, patate e uova, ripiena di pomodoro, alici, mozzarella, capperi e pecorino, fritta.',
    'storia' => 'Dal Ricettario Salentino di Patrizia Pacella Coluccia; la scheda indica Lecce come provenienza.', 'origine' => 'Lecce.',
    'utensili' => ['matterello', 'bicchiere', 'padella'], 'tecniche' => ['lievitazione', 'frittura'],
    'consigli' => 'Si servono caldissimi.', 'frase_inizio' => 'Nella pasta dei panzarotti leccesi ci vanno le patate.', 'frase_fine' => 'Caldissimi, appena fritti!',
    'colori' => ['#d9a05b', '#c8402f', '#f7f1e3'],
    'ingredienti' => [$i('Farina', 400, 'g', 'farina'), $lievito(1 / 3, 'cubetto'), $i('Uova', 2, '', 'uova'), $i('Patate lesse schiacciate', 2, '', 'patate'), $i('Pomodori pelati a filetti'), $i('Alici sott\'olio'), $i('Mozzarella'), $i('Capperi'), $prezzemolo, $i('Pecorino'), $i('Origano', null, '', 'origano'), $sale, $pepe, $i('Olio per friggere', null, '', 'olio-semi')],
    'passi' => [$p('Impasta farina, lievito sciolto in acqua calda, uova e patate. Lascia lievitare almeno un\'ora.', 'tavola', 'knead', 3600),
        $p('Stendi la pasta e ritaglia dischi col bicchiere.', 'tavola', 'roll'),
        $p('Farcisci con pomodoro, alici, mozzarella a dadini, capperi, prezzemolo, pecorino, origano, sale e pepe; chiudi con un altro disco.', 'tavola', 'shape'),
        $p('Friggili e servili subito.', 'focolare', 'fry')]],
    $fonte(77, 'Panzarotti di Lecce', 'Patrizia Pacella Coluccia', $pac));

$R(['slug' => 'puddhiche-cu-loe', 'titolo' => 'Puddhiche con le uova', 'titolo_dialetto' => 'puddhiche cu l\'oe', 'categoria' => 'feste', 'classificazione' => 'tradizionale',
    'porzioni' => 10, 'unita_porzioni' => 'pezzi', 'difficolta' => 2, 'tempo_preparazione' => 60, 'tempo_cottura' => 30, 'tempo_attesa' => 180, 'stagioni' => ['primavera'],
    'festivita' => [['chiave' => 'pasqua', 'nome' => 'Pasqua']],
    'descrizione' => 'Pani a forma di cestino o di stella con un uovo intero incastonato, cotti in forno.',
    'storia' => 'Dalla raccolta «La cucina rusciara»: la scheda lo dice il pane tradizionale del Sabato Santo.', 'origine' => 'Salento.',
    'utensili' => ['spianatoia', 'tovaglia e coperta', 'forno'], 'tecniche' => ['lievitazione lunga'],
    'consigli' => 'Tieni le uova qualche minuto in acqua fredda: così non si rompono in forno.', 'frase_inizio' => 'Il Sabato Santo si fanno le puddhiche.', 'frase_fine' => 'Una per ogni bambino di casa.',
    'colori' => ['#e0b56a', '#f7f1e3', '#c99a3a'],
    'ingredienti' => [$i('Farina 00', 1, 'kg', 'farina-00'), $olio(100, 'g'), $lievito(1, 'cubetto'), $sale, $i('Uova', 10, '', 'uova')],
    'passi' => [$p('Fai la fontana, amalgama l\'olio e poi il lievito con acqua calda salata. Lavora a lungo.', 'tavola', 'knead'),
        $p('Tieni le uova qualche minuto in acqua fredda.', 'pozzo', 'water'),
        $p('Forma cestini o stelle e incastona un uovo in ognuno.', 'tavola', 'shape'),
        $p('Coprile con una tovaglia e una coperta e lasciale lievitare due o tre ore.', 'tavola', 'wait', 9000),
        $p('Cuoci in forno molto caldo.', 'forno', 'oven', 1800)]],
    $fonte(133, 'Puddhiche cu l\'oe', '', $rus));

/* ======================================================= DOLCI */
$R(['slug' => 'purceddhruzzi', 'titolo' => 'Purceddhruzzi', 'titolo_dialetto' => 'purceddhruzzi', 'categoria' => 'feste', 'classificazione' => 'tradizionale',
    'porzioni' => 10, 'difficolta' => 2, 'tempo_preparazione' => 60, 'tempo_cottura' => 30, 'stagioni' => ['inverno'],
    'festivita' => [['chiave' => 'natale', 'nome' => 'Natale']],
    'descrizione' => 'Gnocchetti di pasta all\'olio, vino e agrumi, fritti e passati nel miele, con mandorle, pinoli e confettini.',
    'storia' => 'Dalla raccolta «La cucina rusciara»: la scheda lo dice un dolce tradizionale di Natale.', 'origine' => 'Salento.',
    'utensili' => ['grattugia', 'padella', 'piatto da portata'], 'tecniche' => ['frittura', 'glassatura al miele'],
    'consigli' => 'Friggili subito dopo averli formati.', 'frase_inizio' => 'A Natale non possono mancare i purceddhruzzi.', 'frase_fine' => 'A piramide, con i confettini colorati.',
    'colori' => ['#c98a3a', '#7a4a2a', '#e74c8c'],
    'ingredienti' => [$i('Farina', 1, 'kg', 'farina'), $olio(200, 'g'), $i('Vino bianco', 200, 'g'), $i('Succo d\'arancia', 2, 'arance'), $i('Scorza di arancia, limone e mandarino'), $i('Miele'), $i('Mandorle tostate'), $i('Pinoli tostati'), $i('Cioccolato fondente'), $i('Confettini colorati (anisini)')],
    'passi' => [$p('Scalda l\'olio con le scorze di limone e mandarino.', 'focolare', 'wait'),
        $p('Impasta la farina con l\'olio, il vino, le scorze grattugiate e il succo d\'arancia, a lungo.', 'tavola', 'knead'),
        $p('Taglia gnocchetti di un centimetro e mezzo e incavali sulla grattugia.', 'tavola', 'shape'),
        $p('Friggili subito in olio molto caldo.', 'focolare', 'fry'),
        $p('Passali nel miele bollente e componi una piramide con mandorle, pinoli, cioccolato e confettini.', 'sala', 'plate')]],
    $fonte(135, 'Purceddhruzzi', '', $rus));

$R(['slug' => 'mustaccioli', 'titolo' => 'Mustaccioli', 'categoria' => 'dolci', 'classificazione' => 'tradizionale',
    'porzioni' => 40, 'unita_porzioni' => 'pezzi', 'difficolta' => 2, 'tempo_preparazione' => 40, 'tempo_cottura' => 40, 'stagioni' => ['inverno'],
    'descrizione' => 'Biscotti a rombo di mandorle tostate, farina e zucchero, coperti di glassa al cioccolato.',
    'storia' => 'Dalla raccolta «La cucina rusciara», pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['teglia', 'forno'], 'tecniche' => ['glassatura'],
    'consigli' => 'La glassa (naspro) al cioccolato si mette quando sono freddi.', 'frase_inizio' => 'Mustaccioli a rombo, come li faceva mia madre.', 'frase_fine' => 'Freddi, e poi la glassa.',
    'colori' => ['#5a3a2a', '#c99a6a', '#f1e7c9'],
    'ingredienti' => [$i('Mandorle', 1, 'kg'), $i('Fior di farina', 1, 'kg', 'farina'), $i('Zucchero', 1, 'kg', 'zucchero'), $i('Bicarbonato', 20, 'g'), $i('Chiodi di garofano', 2), $i('Glassa al cioccolato (naspro)')],
    'passi' => [$p('Tosta leggermente le mandorle e tritale fini.', 'forno', 'oven'),
        $p('Impasta con farina, zucchero, bicarbonato e l\'acqua che serve per un impasto sodo.', 'tavola', 'knead'),
        $p('Dai la forma a rombo e cuoci su teglia infarinata da mezz\'ora a tre quarti d\'ora.', 'forno', 'oven', 2400),
        $p('Lasciali raffreddare e coprili di glassa al cioccolato.', 'tavola', 'sprinkle')]],
    $fonte(124, 'Mustaccioli', '', $rus));

$R(['slug' => 'fichi-mandorlati', 'titolo' => 'Fichi secchi con le mandorle', 'categoria' => 'dolci', 'classificazione' => 'tradizionale',
    'porzioni' => 20, 'unita_porzioni' => 'pezzi', 'difficolta' => 1, 'tempo_preparazione' => 30, 'tempo_cottura' => 20, 'stagioni' => ['estate', 'autunno'],
    'descrizione' => 'Fichi seccati al sole, farciti con mandorla tostata e scorze d\'agrumi, dorati in forno e conservati con l\'alloro.',
    'storia' => 'Dalla raccolta «La cucina rusciara». Si conservano a strati con foglie d\'alloro nelle capase, i recipienti di creta.', 'origine' => 'Salento.',
    'utensili' => ['teglia di ferro', 'capasa di creta'], 'tecniche' => ['essiccazione al sole'],
    'consigli' => 'Al posto della mandorla vanno bene noce o cioccolato fondente; col cioccolato niente alloro.', 'frase_inizio' => 'I fichi si seccano al sole d\'agosto.', 'frase_fine' => 'Nella capasa, uno strato di fichi e uno d\'alloro.',
    'colori' => ['#6a4a3a', '#c99a6a', '#4f7a3a'],
    'ingredienti' => [$i('Fichi'), $i('Mandorle tostate'), $i('Scorza di arancia, limone e mandarino'), $i('Foglie di alloro', null, '', 'alloro')],
    'passi' => [$p('Apri i fichi in due e seccali al sole.', 'belvedere', 'wait'),
        $p('Spianali, metti al centro una mandorla tostata e un poco di scorze tritate, e richiudili bene.', 'tavola', 'shape'),
        $p('Dorali in forno caldo su una teglia di ferro.', 'forno', 'oven', 1200),
        $p('Ancora caldi sistemali a strati nella capasa con le foglie d\'alloro.', 'cantina', 'pour')]],
    $fonte(123, 'Fichi con le mandorle', '', $rus));

$R(['slug' => 'torta-rustica-mandorle', 'titolo' => 'Torta rustica di mandorle', 'categoria' => 'dolci', 'classificazione' => 'tradizionale',
    'porzioni' => 10, 'difficolta' => 1, 'tempo_preparazione' => 30, 'tempo_cottura' => 30, 'stagioni' => [],
    'descrizione' => 'Due sfoglie di mandorle tritate con la buccia, zucchero e uova, con in mezzo confettura di pere.',
    'storia' => 'Dalla raccolta «La cucina rusciara», pubblicata da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['teglia da 30 cm', 'forno'], 'tecniche' => [], 'consigli' => 'Le mandorle si tritano con la pellicina.',
    'frase_inizio' => 'Mandorle, zucchero e uova: niente farina.', 'frase_fine' => 'Zucchero a velo sopra.',
    'colori' => ['#c99a6a', '#e9c24f', '#f7f1e3'],
    'temperature' => ['forno moderato'],
    'ingredienti' => [$i('Mandorle', 1, 'kg'), $i('Zucchero', 1, 'kg', 'zucchero'), $i('Uova', 6, '', 'uova'), $i('Confettura di pere', 400, 'g'), $i('Zucchero a velo')],
    'passi' => [$p('Trita le mandorle con la pellicina e impastale con zucchero e uova. Dividi in due.', 'tavola', 'knead'),
        $p('Stendi una sfoglia nella teglia, spalma la confettura e copri con l\'altra.', 'tavola', 'roll'),
        $p('Cuoci in forno moderato da venti a trenta minuti. Zucchero a velo prima di servire.', 'forno', 'oven', 1500)]],
    $fonte(134, 'Torta rustica di Mandorle', '', $rus));

/* ======================================================= CONSERVE E BEVANDE */
$R(['slug' => 'conserva-peperoncini', 'titolo' => 'Conserva di peperoncini', 'categoria' => 'conserve', 'classificazione' => 'tradizionale',
    'porzioni' => 10, 'unita_porzioni' => 'pezzi', 'difficolta' => 2, 'tempo_preparazione' => 60, 'tempo_cottura' => 60, 'stagioni' => ['estate'],
    'descrizione' => 'Peperoncini e pomodori cotti, passati e asciugati al sole nei piatti di creta, poi messi sott\'olio.',
    'storia' => 'Scheda di Salentonline, senza autore indicato. Si spalma sul pane o si usa per dare piccante.', 'origine' => 'Salento.',
    'utensili' => ['passapomodoro', 'piatti di creta', 'vasetti'], 'tecniche' => ['essiccazione al sole', 'bagnomaria'],
    'consigli' => 'Mescola una volta al giorno finché diventa una pasta densa.', 'frase_inizio' => 'D\'estate la conserva si asciuga al sole.', 'frase_fine' => 'Poca, che è forte!',
    'colori' => ['#b5231a', '#c8402f', '#4f7a3a'],
    'ingredienti' => [$i('Peperoncini rossi piccanti', 3, 'kg'), $i('Pomodori maturi', 2, 'kg'), $aglio(5), $i('Sedano', 5, 'coste', 'sedano'), $sale, $olio()],
    'passi' => [$p('Togli i gambi ai peperoncini e cuoci tutto insieme mezz\'ora.', 'focolare', 'stir', 1800),
        $p('Passa al passapomodoro e stendi la salsa nei piatti di creta al sole.', 'belvedere', 'pour'),
        $p('Mescola ogni giorno finché è una pasta densa, poi stempera con olio e invasa coprendo d\'olio.', 'cantina', 'pour')]],
    $fonte(132, 'Conserva di peperoncini', ''));

$R(['slug' => 'olive-in-salamoia', 'titolo' => 'Olive bianche in salamoia', 'categoria' => 'conserve', 'classificazione' => 'tradizionale',
    'porzioni' => 1, 'unita_porzioni' => 'pezzi', 'difficolta' => 2, 'tempo_preparazione' => 60, 'tempo_cottura' => 30, 'tempo_attesa' => 900, 'stagioni' => ['autunno'],
    'descrizione' => 'Olive deamarizzate con la soda, sciacquate per giorni e conservate in una salamoia aromatica.',
    'storia' => 'Dal Ricettario Salentino di Patrizia Pacella Coluccia, pubblicato da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['vasi a chiusura ermetica', 'colino'], 'tecniche' => ['deamarizzazione', 'salamoia'],
    'consigli' => 'Sono pronte per la salamoia quando, con l\'unghia, la polpa si stacca dal nocciolo. La soda è caustica: guanti.', 'frase_inizio' => 'Le olive non si mangiano dall\'albero: sono amare.', 'frase_fine' => 'In un posto asciutto e buio.',
    'colori' => ['#8a9a4a', '#f1e7c9', '#4f7a3a'],
    'ingredienti' => [$i('Olive', 1, 'kg', 'olive'), $i('Acqua', 1, 'l', 'acqua'), $i('Soda caustica per alimenti', 20, 'g'), $i('Sale', 60, 'g', 'sale'), $i('Aromi: finocchio, alloro, aglio, pepe, menta')],
    'passi' => [$p('Sciogli la soda nell\'acqua e mettici le olive da sette a quindici ore, secondo la grandezza.', 'cantina', 'pour', 25200),
        $p('Sciacquale bene e lasciale qualche giorno in acqua fresca, cambiandola.', 'pozzo', 'water'),
        $p('Fai bollire mezz\'ora un litro d\'acqua con il sale e gli aromi, filtra e lascia raffreddare.', 'focolare', 'wait', 1800),
        $p('Copri le olive asciutte con la salamoia nei vasi e chiudi.', 'cantina', 'pour')]],
    $fonte(78, 'Olive bianche in salamoia', 'Patrizia Pacella Coluccia', $pac));

$R(['slug' => 'marmellata-di-fichi', 'titolo' => 'Marmellata di fichi', 'categoria' => 'conserve', 'classificazione' => 'tradizionale',
    'porzioni' => 1, 'unita_porzioni' => 'pezzi', 'difficolta' => 2, 'tempo_preparazione' => 30, 'tempo_cottura' => 60, 'stagioni' => ['estate'],
    'descrizione' => 'Fichi sbucciati cotti con 400 grammi di zucchero per chilo e scorza di limone, a piacere un\'idea di cannella.',
    'storia' => 'Dal Ricettario Salentino di Patrizia Pacella Coluccia, pubblicato da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['tegame a bordi alti', 'vasetti'], 'tecniche' => [], 'consigli' => 'Mescola sempre finché si addensa.',
    'frase_inizio' => 'Coi fichi di fine estate si fa la marmellata.', 'frase_fine' => 'Lasciala raffreddare prima di invasare.',
    'colori' => ['#6a3a4a', '#c99a6a', '#e9e07a'],
    'ingredienti' => [$i('Fichi', 1, 'kg'), $i('Zucchero', 400, 'g', 'zucchero'), $i('Scorza di limone', 1, '', 'limone'), $i('Cannella', null, '', null, true)],
    'passi' => [$p('Sbuccia i fichi e pesali: 400 grammi di zucchero per ogni chilo.', 'tavola', 'cut'),
        $p('Sciogli lo zucchero con poca acqua e la scorza di limone; al bollore metti i fichi.', 'focolare', 'pour'),
        $p('Cuoci mescolando finché si addensa, con un po\' di cannella se vuoi.', 'focolare', 'stir', 3000),
        $p('Lasciala raffreddare e chiudila nei vasetti.', 'cantina', 'pour')]],
    $fonte(79, 'Marmellata di fichi', 'Patrizia Pacella Coluccia', $pac));

$R(['slug' => 'latte-di-mandorle', 'titolo' => 'Latte di mandorle casalingo', 'categoria' => 'conserve', 'classificazione' => 'tradizionale',
    'porzioni' => 1, 'unita_porzioni' => 'pezzi', 'difficolta' => 2, 'tempo_preparazione' => 40, 'tempo_cottura' => 15, 'stagioni' => ['estate'],
    'descrizione' => 'Sciroppo di mandorle dolci e qualche amara, pestate, spremute nel panno e bollite con lo zucchero.',
    'storia' => 'Dal Ricettario Salentino di Patrizia Pacella Coluccia, pubblicato da Salentonline.', 'origine' => 'Salento.',
    'utensili' => ['mortaio', 'panno sottile', 'tegame a bordi alti'], 'tecniche' => ['spremitura'],
    'consigli' => 'Le mandorle amare vanno usate in poche unità, come dice la ricetta.', 'frase_inizio' => 'D\'estate, un bicchiere di latte di mandorle freddo.', 'frase_fine' => 'Si tiene in frigorifero.',
    'colori' => ['#f7f1e3', '#c99a6a', '#e8dcc4'],
    'ingredienti' => [$i('Mandorle dolci', 200, 'g'), $i('Mandorle amare', 12), $i('Zucchero', 800, 'g', 'zucchero'), $i('Acqua', 600, 'g', 'acqua')],
    'passi' => [$p('Tieni le mandorle pochi minuti in acqua bollente e spellale.', 'focolare', 'wait'),
        $p('Pestale nel mortaio con metà dell\'acqua, frulla e spremi nel panno. Ripeti con l\'altra acqua.', 'tavola', 'knead'),
        $p('Aggiungi lo zucchero al liquido e fai bollire piano un quarto d\'ora.', 'focolare', 'stir', 900),
        $p('Lascia raffreddare, filtra e imbottiglia.', 'cantina', 'pour')]],
    $fonte(80, 'Orzata o latte di mandorle casalingo', 'Patrizia Pacella Coluccia', $pac));

$S['fonti'] = array_values($S['fonti']);
return $S;
