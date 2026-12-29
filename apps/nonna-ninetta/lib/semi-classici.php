<?php
/**
 * Classici salentini riscritti da zero il 29/12/2026, caricati da nn_semina_classici().
 *
 * Regola di Davide: nel gioco solo ricette da fonti libere. Testi, passi, frasi della nonna e dosi (proporzioni correnti)
 * sono nostri. Le basi libere sono l'elenco nazionale dei prodotti agroalimentari tradizionali (atto ufficiale, fuori dal
 * diritto d'autore: L. 633/1941, art. 5) e ricettari di pubblico dominio. L'Atlante dei PAT dell'Università di Bari è
 * protetto: se n'è controllato solo il territorio e la ricorrenza, senza riprendere testo.
 * Nessuna di queste ricette è stata provata in cucina.
 */
declare(strict_types=1);

$i = fn (string $slug, string $nome, $q = null, string $u = '', bool $fac = false, string $nota = '') =>
    array_filter(['slug' => $slug, 'nome' => $nome, 'quantita' => $q, 'unita' => $u, 'facoltativo' => $fac ?: null, 'nota' => $nota ?: null], fn ($v) => $v !== null);
$p = fn (string $testo, string $luogo, string $azione, ?int $timer = null, string $nota = '') =>
    array_filter(['testo' => $testo, 'luogo' => $luogo, 'azione' => $azione, 'timer' => $timer, 'nota' => $nota ?: null], fn ($v) => $v !== null);
$olio = fn ($q = null, $u = 'cucchiai') => $i('olio-evo', 'Olio extravergine d\'oliva', $q, $q === null ? '' : $u);
$friggere = $i('olio-semi', 'Olio di semi per friggere');
$sale = fn ($q = null, $u = 'g') => $i('sale', 'Sale', $q, $q === null ? '' : $u);
$semola = fn (int $g) => $i('semola-rimacinata', 'Semola rimacinata di grano duro', $g, 'g');
$f00 = fn (int $g) => $i('farina-00', 'Farina 00', $g, 'g');
$acqua = fn ($q = null, $u = 'ml', string $nota = '') => $i('acqua', 'Acqua', $q, $q === null ? '' : $u, false, $nota);
$cozze = 'Compra le cozze vive, con l\'etichetta, e butta quelle rotte o che restano aperte. Devono cuocere bene: se restano crude, non sono pronte.';

$fonti = [
    'pat-puglia' => ['chiave' => 'pat-puglia', 'tipo' => 'ente', 'titolo' => 'Elenco nazionale dei prodotti agroalimentari tradizionali: Puglia (XXV revisione, 2025)',
        'ente' => 'Ministero dell\'agricoltura', 'url' => 'https://www.regione.puglia.it/web/agricoltura/prodotti-agroalimentari-tradizionali-pat',
        'consultata' => '2026-12-29', 'note' => 'Atto ufficiale, fuori dal diritto d\'autore (L. 633/1941, art. 5). Ne risultano nome e tradizione del piatto.'],
    'cavalcanti-1839' => ['chiave' => 'cavalcanti-1839', 'tipo' => 'libro', 'titolo' => 'Cucina teorico-pratica, 2ª edizione, Napoli 1839',
        'autore' => 'Ippolito Cavalcanti', 'url' => 'https://archive.org/details/IppolitoCavalcanti-CucinaTeorica-pratica',
        'consultata' => '2026-12-29', 'note' => 'Pubblico dominio.'],
    'corrado-pitagorico' => ['chiave' => 'corrado-pitagorico', 'tipo' => 'libro', 'titolo' => 'Del cibo pitagorico, ovvero erbaceo (prima edizione 1781)',
        'autore' => 'Vincenzo Corrado, nato a Oria', 'url' => 'http://www.mori.bz.it/gastronomia/Corrado%20-%20Cibo%20pitagorico.pdf',
        'consultata' => '2026-12-29', 'note' => 'Opera di pubblico dominio.'],
    'atlante-pat' => ['chiave' => 'atlante-pat', 'tipo' => 'sito', 'titolo' => 'Atlante dei PAT di Puglia', 'ente' => 'Università degli studi di Bari',
        'url' => 'https://www.patpuglia.it/it', 'consultata' => '2026-12-29',
        'note' => 'Testo protetto: controllati solo territorio e ricorrenza, nulla è stato ripreso.'],
];
$perche = [
    'pat-puglia' => 'Nome del piatto e suo posto fra i prodotti tradizionali pugliesi.',
    'cavalcanti-1839' => 'Base libera per la tecnica; testo, dosi e passi sono nostri.',
    'corrado-pitagorico' => 'Base libera per la tecnica di verdure e legumi; testo, dosi e passi sono nostri.',
    'artusi-1922' => 'Base libera per la preparazione di fondo; testo, dosi e passi sono nostri.',
    'atlante-pat' => 'Solo territorio e ricorrenza.',
];

$feste = ['san-giuseppe' => ['chiave' => 'san-giuseppe', 'nome' => 'San Giuseppe', 'data' => '03-19'],
    'pasqua' => ['chiave' => 'pasqua', 'nome' => 'Pasqua'], 'san-martino' => ['chiave' => 'san-martino', 'nome' => 'San Martino', 'data' => '11-11'],
    'immacolata' => ['chiave' => 'immacolata', 'nome' => 'Immacolata', 'data' => '12-08'], 'natale' => ['chiave' => 'natale', 'nome' => 'Natale', 'data' => '12-25']];

$ricette = [];
// $R(ricetta, fonti, territori, ricorrenze): completa la scheda con quello che è uguale per tutte.
$R = function (array $r, array $chiavi, array $terr = ['salento'], array $f = []) use (&$ricette, $perche, $feste): void {
    $ricette[] = $r + [
        'classificazione' => 'tradizionale', 'unita_porzioni' => 'persone', 'stagioni' => [], 'tempo_attesa' => 0,
        'festivita' => array_map(fn ($k) => $feste[$k], $f),
        'territori' => array_map(fn ($t) => ['slug' => $t, 'legame' => 'diffusione'], $terr),
        'fonti' => array_map(fn ($k) => ['chiave' => $k, 'supporta' => $perche[$k]], $chiavi),
        'verifica' => 'Scritta da zero il 29/12/2026 da fonti libere; dosi secondo le proporzioni correnti. Non provata in cucina.',
        'stato' => 'pubblicata',
    ];
};

/* ================================================================== fritti e dolci delle feste */
$R(['slug' => 'pittule-salentine', 'titolo' => 'Pittule', 'categoria' => 'fritti', 'porzioni' => 6, 'difficolta' => 2,
    'tempo_preparazione' => 20, 'tempo_cottura' => 20, 'tempo_attesa' => 120, 'stagioni' => ['autunno', 'inverno'],
    'descrizione' => 'Palline di pasta lievitata molto morbida, fritte e mangiate calde.',
    'storia' => 'Nel Leccese si cominciano a friggere a San Martino e accompagnano le vigilie fino a Natale.',
    'origine' => 'Puglia; in Salento si chiamano pittule.',
    'utensili' => ['ciotola larga', 'pentola alta', 'cucchiaio', 'schiumarola'], 'tecniche' => ['lievitazione', 'frittura'],
    'consigli' => 'Friggine poche alla volta e riempi la pentola d\'olio solo a metà. Nella pastella puoi mettere pezzetti di cavolfiore lessato, di baccalà già dissalato o pomodoro e capperi.',
    'frase_inizio' => 'Quando in casa si sente odore di pittule, è festa.', 'frase_fine' => 'Scottano! Ma una la assaggi subito, lo so.',
    'colori' => ['#e0a94f', '#b97a2b', '#f3e2bd'],
    'ingredienti' => [$f00(300), $semola(200), $acqua(400, 'ml', 'tiepida'), $i('lievito-birra', 'Lievito di birra', 10, 'g'), $sale(10), $friggere],
    'passi' => [
        $p('Sciogli il lievito in un dito d\'acqua tiepida.', 'pozzo', 'pour'),
        $p('Metti le due farine in una ciotola larga, aggiungi il lievito e versa il resto dell\'acqua poco alla volta.', 'tavola', 'pour'),
        $p('Sbatti la pastella con la mano, dal basso in alto, finché fa le bolle. Il sale va per ultimo.', 'tavola', 'knead', 600, 'Deve essere morbida: cade dalla mano, ma piano.'),
        $p('Copri la ciotola e lasciala lievitare al tiepido finché raddoppia.', 'cantina', 'wait', 7200),
        $p('Scalda bene l\'olio nella pentola alta. È pronto quando una goccia di pastella torna subito a galla.', 'focolare', 'wait', 300),
        $p('Friggi la pastella a cucchiaiate, poche alla volta, girandole finché sono dorate.', 'focolare', 'fry', 180),
        $p('Scolale sulla carta e portale in tavola calde.', 'tavola', 'plate'),
    ],
], ['pat-puglia', 'cavalcanti-1839', 'atlante-pat'], ['salento'], ['san-martino', 'immacolata', 'natale']);

$R(['slug' => 'purceddhruzzi-di-natale', 'titolo' => 'Purceddhruzzi', 'categoria' => 'dolci', 'porzioni' => 8, 'difficolta' => 2,
    'tempo_preparazione' => 60, 'tempo_cottura' => 30, 'tempo_attesa' => 30, 'stagioni' => ['inverno'],
    'descrizione' => 'Piccoli pezzi di pasta fritta, passati nel miele e coperti di mandorle, pinoli e confettini.',
    'storia' => 'Sono il dolce di Natale delle case leccesi.', 'origine' => 'Provincia di Lecce.',
    'utensili' => ['spianatoia', 'forchetta', 'pentola alta', 'pentolino'], 'tecniche' => ['impasto', 'frittura', 'glassatura al miele'],
    'consigli' => 'Falli piccoli: restano croccanti e prendono bene il miele. Coperti, durano parecchi giorni.',
    'frase_inizio' => 'A Natale senza purceddhruzzi la tavola è vuota.', 'frase_fine' => 'Guarda che bella montagnola. Aspettiamo gli altri?',
    'colori' => ['#c9882f', '#f0c44c', '#d9483b'],
    'ingredienti' => [$f00(500), $olio(4), $i('vino-bianco', 'Vino bianco', 50, 'ml'), $i('succo-d-arancia', 'Succo d\'arancia', 120, 'ml'),
        $i('scorza-d-arancia', 'Scorza d\'arancia', 1, ''), $i('cannella', 'Cannella', 1, 'cucchiaino'), $sale(3), $friggere,
        $i('miele', 'Miele', 300, 'g'), $i('mandorle', 'Mandorle', 50, 'g'), $i('pinoli', 'Pinoli', 30, 'g'), $i('confettini-colorati-anisini', 'Confettini colorati (anisini)')],
    'passi' => [
        $p('Metti la farina sulla spianatoia con la cannella, la scorza grattugiata e il sale.', 'tavola', 'pour'),
        $p('Aggiungi olio, vino e succo d\'arancia e impasta finché la pasta è liscia e soda.', 'tavola', 'knead', 600),
        $p('Copri la pasta e falla riposare.', 'tavola', 'wait', 1800),
        $p('Fai dei cordoncini grossi un dito e tagliali in pezzetti di due centimetri.', 'tavola', 'cut'),
        $p('Passa ogni pezzetto sui rebbi della forchetta, premendo appena.', 'tavola', 'shape', null, 'Le righe tengono il miele.'),
        $p('Friggi pochi pezzetti alla volta finché sono dorati, poi scolali sulla carta.', 'focolare', 'fry', 180),
        $p('Scalda il miele a fuoco basso, versaci i purceddhruzzi e gira con delicatezza.', 'focolare', 'stir', 180),
        $p('Ammucchiali sul piatto e coprili di mandorle, pinoli e confettini.', 'sala', 'sprinkle'),
    ],
], ['pat-puglia', 'cavalcanti-1839', 'atlante-pat'], ['salento'], ['natale']);

$R(['slug' => 'pasticciotto-leccese', 'titolo' => 'Pasticciotto leccese', 'categoria' => 'dolci', 'porzioni' => 12, 'unita_porzioni' => 'pezzi', 'difficolta' => 3,
    'tempo_preparazione' => 45, 'tempo_cottura' => 20, 'tempo_attesa' => 60,
    'descrizione' => 'Scrigno ovale di pasta frolla con dentro la crema pasticcera.',
    'storia' => 'È il dolce della colazione in provincia di Lecce, da mangiare tiepido.', 'origine' => 'Provincia di Lecce.',
    'utensili' => ['ciotola', 'pentolino', 'frusta', 'formine ovali', 'mattarello'], 'tecniche' => ['pasta frolla', 'crema pasticcera', 'cottura in forno'],
    'consigli' => 'Con lo strutto viene come si fa di solito qui; il burro va bene lo stesso. Con la crema dentro si tiene in frigo e si mangia entro il giorno dopo.',
    'frase_inizio' => 'Il pasticciotto vuole la frolla fredda e la crema pure.', 'frase_fine' => 'Lucido e gonfio: così si presenta un pasticciotto.',
    'colori' => ['#d99a3e', '#f2d57e', '#8a5a22'],
    'ingredienti' => [$f00(500), $i('zucchero', 'Zucchero', 350, 'g', false, '200 per la frolla, 150 per la crema'), $i('strutto', 'Strutto', 200, 'g'),
        $i('uova', 'Uova', 2), $i('tuorli', 'Tuorli', 5, '', false, '4 per la crema, 1 per lucidare'), $i('ammoniaca-per-dolci', 'Ammoniaca per dolci', 5, 'g'),
        $i('latte', 'Latte intero', 500, 'ml'), $i('amido-mais', 'Amido di mais', 40, 'g'), $i('limone', 'Limone', 1, '', false, 'solo la scorza')],
    'passi' => [
        $p('Impasta in fretta farina, 200 grammi di zucchero, strutto, uova, ammoniaca e un po\' di scorza di limone.', 'tavola', 'knead', 300),
        $p('Avvolgi la frolla e lasciala al fresco.', 'cantina', 'wait', 3600),
        $p('In un pentolino sbatti 4 tuorli con 150 grammi di zucchero e l\'amido, poi versa il latte caldo a filo.', 'focolare', 'pour'),
        $p('Cuoci a fuoco basso mescolando finché la crema si addensa, poi lasciala raffreddare.', 'focolare', 'stir', 420, 'Non smettere di girare, sennò fa i grumi.'),
        $p('Stendi la frolla alta mezzo centimetro e fodera le formine.', 'tavola', 'roll'),
        $p('Riempi con la crema, copri con altra frolla e chiudi bene il bordo con le dita.', 'tavola', 'shape'),
        $p('Spennella con il tuorlo rimasto e inforna a 200 gradi finché sono dorati.', 'forno', 'oven', 1200),
        $p('Lasciali intiepidire prima di sformarli.', 'sala', 'wait', 600),
    ],
], ['pat-puglia', 'cavalcanti-1839', 'artusi-1922', 'atlante-pat']);

$R(['slug' => 'mustazzoli', 'titolo' => 'Mustazzoli', 'titolo_dialetto' => 'mustazzueli', 'categoria' => 'dolci', 'porzioni' => 30, 'unita_porzioni' => 'pezzi', 'difficolta' => 2,
    'tempo_preparazione' => 40, 'tempo_cottura' => 20, 'tempo_attesa' => 60,
    'descrizione' => 'Biscotti scuri alle mandorle e spezie, coperti di glassa al cacao.',
    'storia' => 'Si vendono da sempre nelle fiere e nelle sagre di paese.', 'origine' => 'Provincia di Lecce.',
    'utensili' => ['ciotola', 'coltello', 'teglia', 'pentolino'], 'tecniche' => ['impasto', 'cottura in forno', 'glassatura'],
    'consigli' => 'Con il passare dei giorni si induriscono un poco: tienili in una scatola di latta chiusa.',
    'frase_inizio' => 'I mustazzoli profumano di fiera di paese.', 'frase_fine' => 'Neri e lucidi, come li vendono sulle bancarelle.',
    'colori' => ['#4a2a18', '#8a5530', '#e8d3b0'],
    'ingredienti' => [$f00(500), $i('zucchero', 'Zucchero', 500, 'g', false, '200 per l\'impasto, 300 per la glassa'), $i('mandorle-tostate', 'Mandorle tostate', 150, 'g'),
        $i('cacao-amaro', 'Cacao amaro', 60, 'g', false, 'metà per l\'impasto, metà per la glassa'), $olio(4), $acqua(250, 'ml', '150 per l\'impasto, 100 per la glassa'),
        $i('ammoniaca-per-dolci', 'Ammoniaca per dolci', 5, 'g'), $i('cannella', 'Cannella', 1, 'cucchiaino'), $i('chiodi-di-garofano', 'Chiodi di garofano', 3),
        $i('scorza-d-arancia', 'Scorza d\'arancia', 1)],
    'passi' => [
        $p('Trita fini le mandorle tostate e pesta i chiodi di garofano.', 'tavola', 'cut'),
        $p('Unisci farina, 200 grammi di zucchero, metà cacao, mandorle, spezie, scorza grattugiata e ammoniaca.', 'tavola', 'pour'),
        $p('Aggiungi l\'olio e 150 millilitri d\'acqua tiepida e impasta fino a una pasta soda.', 'tavola', 'knead', 420),
        $p('Fai dei filoni schiacciati e tagliali a losanghe.', 'tavola', 'cut'),
        $p('Mettile distanziate sulla teglia e inforna a 190 gradi.', 'forno', 'oven', 1200),
        $p('Cuoci 300 grammi di zucchero con 100 millilitri d\'acqua e il resto del cacao finché lo sciroppo fila.', 'focolare', 'stir', 480, 'Lo zucchero caldo scotta: non toccarlo con le dita.'),
        $p('Passa i biscotti nella glassa e falli asciugare su una griglia.', 'tavola', 'wait', 3600),
    ],
], ['pat-puglia', 'cavalcanti-1839', 'atlante-pat']);

$R(['slug' => 'cuddhura-con-l-uovo', 'titolo' => 'Cuddhura con l\'uovo', 'titolo_dialetto' => 'cuddhura cu l\'oe', 'categoria' => 'feste', 'porzioni' => 4, 'unita_porzioni' => 'pezzi', 'difficolta' => 2,
    'tempo_preparazione' => 30, 'tempo_cottura' => 35, 'tempo_attesa' => 30, 'stagioni' => ['primavera'],
    'descrizione' => 'Dolce di Pasqua modellato a ciambella, cestino o colomba, con un uovo sodo al centro.',
    'storia' => 'È il dolce pasquale del Salento: un tempo si regalava ai bambini e ai cari.', 'origine' => 'Provincia di Lecce.',
    'utensili' => ['ciotola', 'spianatoia', 'teglia', 'pennello'], 'tecniche' => ['impasto', 'cottura in forno'],
    'consigli' => 'Le uova al centro siano sode, intere e ben lavate. Con l\'uovo dentro conserva la cuddhura in frigo e mangiala entro due giorni.',
    'frase_inizio' => 'A Pasqua ognuno vuole la sua cuddhura, con l\'uovo sopra.', 'frase_fine' => 'Una per te e una la porti a chi vuoi bene.',
    'colori' => ['#d8a04a', '#f4e4c1', '#8fae4f'],
    'ingredienti' => [$f00(500), $i('zucchero', 'Zucchero', 150, 'g'), $olio(100, 'ml'), $i('uova', 'Uova', 7, '', false, '4 sode, 2 per l\'impasto, 1 per lucidare'),
        $i('latte', 'Latte intero', 80, 'ml', false, 'tiepido'), $i('ammoniaca-per-dolci', 'Ammoniaca per dolci', 8, 'g'), $i('limone', 'Limone', 1, '', false, 'solo la scorza')],
    'passi' => [
        $p('Lessa quattro uova finché sono sode, poi raffreddale nell\'acqua.', 'focolare', 'pour', 600),
        $p('Sciogli l\'ammoniaca nel latte tiepido.', 'tavola', 'stir'),
        $p('Impasta farina, zucchero, olio, due uova, scorza di limone e il latte, finché la pasta è liscia.', 'tavola', 'knead', 480),
        $p('Copri la pasta e falla riposare.', 'tavola', 'wait', 1800),
        $p('Dai alla pasta la forma che vuoi, appoggia un uovo sodo al centro e fermalo con due striscioline a croce.', 'tavola', 'shape'),
        $p('Spennella con l\'uovo sbattuto e inforna a 180 gradi finché è dorata.', 'forno', 'oven', 2100),
        $p('Falla raffreddare sulla teglia.', 'sala', 'wait', 900),
    ],
], ['pat-puglia', 'atlante-pat'], ['salento'], ['pasqua']);

$R(['slug' => 'zeppole-di-san-giuseppe', 'titolo' => 'Zeppole di San Giuseppe', 'titolo_dialetto' => 'zèppule', 'categoria' => 'feste', 'porzioni' => 10, 'unita_porzioni' => 'pezzi', 'difficolta' => 3,
    'tempo_preparazione' => 45, 'tempo_cottura' => 25, 'tempo_attesa' => 30, 'stagioni' => ['primavera'],
    'descrizione' => 'Ciambelle di pasta choux fritte, con sopra crema e un\'amarena.',
    'storia' => 'Nel Salento si fanno per San Giuseppe, il 19 marzo.', 'origine' => 'Province di Lecce e Brindisi.',
    'utensili' => ['pentolino', 'cucchiaio di legno', 'tasca da pasticciere', 'carta da forno', 'pentola alta'], 'tecniche' => ['pasta choux', 'frittura', 'crema pasticcera'],
    'consigli' => 'Friggile con il loro quadratino di carta, che si stacca da solo. Con la crema sopra si tengono in frigo e si mangiano in giornata.',
    'frase_inizio' => 'Il 19 marzo si fanno le zeppole, e guai a chi dimentica.', 'frase_fine' => 'Auguri a tutti i Giuseppe e le Giuseppine!',
    'colori' => ['#e2a748', '#f6dd8a', '#8e1f2f'],
    'ingredienti' => [$acqua(250), $i('strutto', 'Strutto', 60, 'g'), $f00(150), $i('uova', 'Uova', 4), $sale(2), $friggere,
        $i('latte', 'Latte intero', 500, 'ml', false, 'per la crema'), $i('tuorli', 'Tuorli', 4), $i('zucchero', 'Zucchero', 150, 'g'), $i('amido-mais', 'Amido di mais', 40, 'g'),
        $i('amarene-sciroppate', 'Amarene sciroppate', 10), $i('zucchero-a-velo', 'Zucchero a velo')],
    'passi' => [
        $p('Porta a bollore acqua, strutto e sale in un pentolino.', 'focolare', 'pour', 300),
        $p('Butta la farina tutta insieme e gira forte sul fuoco finché la pasta si stacca dalle pareti.', 'focolare', 'stir', 180),
        $p('Lascia intiepidire la pasta.', 'tavola', 'wait', 600),
        $p('Unisci le uova una alla volta, mescolando bene ogni volta.', 'tavola', 'stir', 300),
        $p('Con la tasca fai dei cerchi doppi su quadratini di carta.', 'tavola', 'shape'),
        $p('Friggi le zeppole poche alla volta, a olio non troppo forte, finché sono gonfie e dorate.', 'focolare', 'fry', 360),
        $p('Prepara la crema: sbatti tuorli, zucchero e amido, versa il latte caldo e cuoci mescolando.', 'focolare', 'stir', 420),
        $p('Fai un ciuffo di crema su ogni zeppola, metti l\'amarena e spolvera di zucchero a velo.', 'sala', 'plate'),
    ],
], ['pat-puglia', 'cavalcanti-1839', 'artusi-1922', 'atlante-pat'], ['salento'], ['san-giuseppe']);

/* ================================================================== primi e legumi */
$R(['slug' => 'ciceri-e-tria-salentini', 'titolo' => 'Ciceri e tria', 'titolo_dialetto' => 'cìciri e trya', 'categoria' => 'legumi', 'porzioni' => 6, 'difficolta' => 3,
    'tempo_preparazione' => 45, 'tempo_cottura' => 130, 'tempo_attesa' => 720, 'stagioni' => ['autunno', 'inverno', 'primavera'],
    'descrizione' => 'Ceci cotti piano e tagliatelle di semola, una parte lessata e una parte fritta.',
    'storia' => 'È il piatto di San Giuseppe. Un detto dice: «San Giuseppe nu nci passa senza ciciri cu la massa».', 'origine' => 'Provincia di Lecce.',
    'utensili' => ['pignata o pentola', 'spianatoia', 'mattarello', 'padella'], 'tecniche' => ['ammollo', 'pasta fatta in casa', 'frittura'],
    'consigli' => 'Schiaccia un mestolo di ceci: fanno la crema che lega la pasta.',
    'frase_inizio' => 'Ciciri e tria: i ceci si mettono a bagno la sera prima.', 'frase_fine' => 'Senti come scrocchia la tria fritta. È il bello del piatto.',
    'colori' => ['#d7a84a', '#f1d999', '#a5611f'],
    'ingredienti' => [$i('ceci-secchi', 'Ceci secchi', 300, 'g'), $semola(300), $acqua(160, 'ml', 'tiepida, per la pasta'), $i('cipolla', 'Cipolla', 1),
        $i('sedano', 'Sedano', 1, 'costa'), $i('carota', 'Carota', 1), $i('alloro', 'Alloro', 2, 'foglie'), $olio(120, 'ml'), $sale(), $i('pepe', 'Pepe nero')],
    'passi' => [
        $p('Metti i ceci in ammollo in acqua fredda per dodici ore.', 'pozzo', 'water'),
        $p('Scolali e mettili nella pignata con acqua nuova, cipolla, sedano, carota e alloro. Cuoci piano.', 'focolare', 'pour', 7200, 'Sala solo alla fine.'),
        $p('Impasta semola, acqua tiepida e un pizzico di sale finché la pasta è liscia.', 'tavola', 'knead', 600),
        $p('Stendi la sfoglia sottile e tagliala a strisce larghe un dito e lunghe quanto la mano.', 'tavola', 'roll'),
        $p('Friggi un terzo della pasta nell\'olio finché è dorata e croccante. Tieni da parte anche l\'olio.', 'focolare', 'fry', 180),
        $p('Lessa il resto della pasta in acqua salata per pochi minuti.', 'focolare', 'pour', 300),
        $p('Unisci la pasta ai ceci con un poco del loro brodo, sala e gira, schiacciandone qualcuno.', 'focolare', 'stir', 180),
        $p('Fai le porzioni con sopra la tria fritta, un filo di quell\'olio e il pepe.', 'sala', 'plate'),
    ],
], ['pat-puglia', 'cavalcanti-1839', 'corrado-pitagorico', 'atlante-pat'], ['salento'], ['san-giuseppe']);

$R(['slug' => 'fave-bianche-e-cicorie', 'titolo' => 'Fave bianche e cicorie', 'titolo_dialetto' => 'fae e fogghie', 'categoria' => 'legumi', 'porzioni' => 6, 'difficolta' => 1,
    'tempo_preparazione' => 30, 'tempo_cottura' => 90, 'tempo_attesa' => 360, 'stagioni' => ['autunno', 'inverno', 'primavera'],
    'descrizione' => 'Fave secche sbucciate ridotte in crema, con cicorie lessate e olio crudo.',
    'storia' => 'È il piatto di ogni giorno delle campagne pugliesi.', 'origine' => 'Puglia, molto amato in Salento.',
    'utensili' => ['pignata o pentola dal fondo spesso', 'cucchiaio di legno', 'schiumarola'], 'tecniche' => ['ammollo', 'cottura lenta'],
    'consigli' => 'Chi ha il favismo non deve mangiare le fave, in nessun modo: lo dice anche l\'Istituto Superiore di Sanità. Le cicorie di campo si raccolgono solo con chi le conosce bene; quelle del mercato vanno benissimo.',
    'frase_inizio' => 'Fave e cicorie: poca spesa e tanta pazienza.', 'frase_fine' => 'Un filo d\'olio buono sopra, e il pane accanto.',
    'colori' => ['#e8cf8a', '#3f6b2f', '#c9a64a'],
    'ingredienti' => [$i('fave-secche', 'Fave secche decorticate', 400, 'g'), $i('patata', 'Patata', 1, '', true), $i('alloro', 'Alloro', 1, 'foglia'),
        $i('cicoria', 'Cicoria', 1, 'kg'), $olio(6), $sale(), $i('pane-casereccio', 'Pane casereccio', null, '', true)],
    'passi' => [
        $p('Metti le fave a bagno in acqua fredda.', 'pozzo', 'water'),
        $p('Scolale, mettile in pentola con la patata a fette e l\'alloro e coprile d\'acqua appena sopra.', 'focolare', 'pour'),
        $p('Cuoci a fuoco bassissimo, togliendo la schiuma, senza mescolare: scuoti solo la pentola.', 'focolare', 'wait', 5400),
        $p('Togli l\'alloro, sala e batti le fave col cucchiaio di legno finché sono una crema, con l\'olio.', 'focolare', 'stir', 300),
        $p('Pulisci le cicorie e lavale bene, cambiando l\'acqua più volte.', 'orto', 'water'),
        $p('Lessale in acqua salata finché sono tenere, poi scolale.', 'focolare', 'pour', 720),
        $p('Servi la crema di fave con le cicorie accanto e olio crudo.', 'sala', 'plate'),
    ],
], ['pat-puglia', 'corrado-pitagorico', 'cavalcanti-1839', 'atlante-pat']);

$R(['slug' => 'orecchiette-con-cime-di-rapa', 'titolo' => 'Orecchiette con le cime di rapa', 'categoria' => 'pasta', 'porzioni' => 4, 'difficolta' => 1,
    'tempo_preparazione' => 30, 'tempo_cottura' => 20, 'stagioni' => ['autunno', 'inverno'],
    'descrizione' => 'Orecchiette e cime di rapa cotte nella stessa pentola, saltate con aglio, acciughe e peperoncino.',
    'storia' => 'Il primo più conosciuto della cucina pugliese.', 'origine' => 'Puglia.',
    'utensili' => ['pentola grande', 'padella larga', 'schiumarola'], 'tecniche' => ['lessatura', 'soffritto'],
    'consigli' => 'Delle cime tieni fiori e foglie tenere: i gambi duri si scartano.',
    'frase_inizio' => 'Le cime di rapa oggi sono belle: facciamo le orecchiette.', 'frase_fine' => 'Mangiale calde, che aspettando si asciugano.',
    'colori' => ['#4f7a2f', '#efe0b0', '#c0392b'],
    'ingredienti' => [$i('orecchiette', 'Orecchiette', 400, 'g', false, 'fresche'), $i('cime-di-rapa', 'Cime di rapa', 1, 'kg'), $i('aglio', 'Aglio', 2, 'spicchi'),
        $i('acciughe-sott-olio', 'Acciughe sott\'olio', 4, 'filetti'), $i('peperoncino-piccante', 'Peperoncino piccante'), $olio(5), $sale()],
    'passi' => [
        $p('Pulisci le cime di rapa e lavale bene.', 'orto', 'water'),
        $p('Lessale in abbondante acqua salata.', 'focolare', 'pour', 300),
        $p('Nella stessa pentola butta le orecchiette e cuoci insieme.', 'focolare', 'pour', 300),
        $p('In padella scalda l\'olio con aglio, acciughe e peperoncino, a fuoco dolce, finché le acciughe si sciolgono.', 'focolare', 'stir', 180),
        $p('Scola pasta e verdura e saltale in padella con un goccio della loro acqua.', 'focolare', 'stir', 120),
        $p('Porta in tavola subito.', 'sala', 'plate'),
    ],
], ['pat-puglia', 'corrado-pitagorico', 'atlante-pat']);

$R(['slug' => 'sagne-ncannulate-al-pomodoro', 'titolo' => 'Sagne \'ncannulate al pomodoro', 'categoria' => 'pasta', 'porzioni' => 4, 'difficolta' => 3,
    'tempo_preparazione' => 60, 'tempo_cottura' => 40, 'tempo_attesa' => 90,
    'descrizione' => 'Strisce di pasta di semola attorcigliate a mano, con sugo di pomodoro e cacioricotta.',
    'storia' => 'Si fanno per San Giuseppe: il ricciolo ricorda il truciolo del falegname.', 'origine' => 'Provincia di Lecce.',
    'utensili' => ['spianatoia', 'mattarello', 'coltello', 'pentola', 'tegame'], 'tecniche' => ['pasta fatta in casa', 'sugo di pomodoro'],
    'consigli' => 'Chi ama i sapori forti aggiunge al sugo un cucchiaino di ricotta forte.',
    'frase_inizio' => 'Le sagne si attorcigliano una a una: fai con calma.', 'frase_fine' => 'Guarda i riccioli come tengono il sugo.',
    'colori' => ['#b23a23', '#f1dca0', '#4f7a3a'],
    'ingredienti' => [$semola(400), $acqua(210, 'ml', 'tiepida'), $i('passata', 'Passata di pomodoro', 700, 'g'), $i('cipolla', 'Cipolla', 1),
        $i('basilico', 'Basilico', 6, 'foglie'), $olio(4), $i('cacioricotta', 'Cacioricotta', 60, 'g'), $i('ricotta-forte', 'Ricotta forte', 1, 'cucchiaino', true), $sale()],
    'passi' => [
        $p('Impasta semola, acqua tiepida e un pizzico di sale finché la pasta è liscia ed elastica.', 'tavola', 'knead', 600),
        $p('Coprila e lasciala riposare.', 'tavola', 'wait', 1800),
        $p('Stendi la sfoglia alta due millimetri e tagliala a strisce larghe due dita scarse, lunghe un palmo e mezzo.', 'tavola', 'roll'),
        $p('Arrotola ogni striscia su se stessa tenendo ferme le punte, e lasciale asciugare.', 'tavola', 'shape', 3600),
        $p('Appassisci la cipolla nell\'olio, versa la passata, sala e fai sobbollire col basilico.', 'focolare', 'stir', 1800),
        $p('Lessa le sagne in acqua salata finché sono al dente.', 'focolare', 'pour', 420),
        $p('Condisci con il sugo e spolvera di cacioricotta.', 'sala', 'plate'),
    ],
], ['pat-puglia', 'atlante-pat'], ['salento'], ['san-giuseppe']);

$R(['slug' => 'tiella-riso-patate-e-cozze', 'titolo' => 'Tiella di riso, patate e cozze', 'titolo_dialetto' => 'taieddha', 'categoria' => 'risotti', 'porzioni' => 6, 'difficolta' => 3,
    'tempo_preparazione' => 45, 'tempo_cottura' => 55, 'tempo_attesa' => 15, 'stagioni' => ['estate', 'autunno'],
    'descrizione' => 'Strati di patate, cozze e riso cotti insieme in forno.',
    'storia' => 'La teglia di riso, patate e cozze è fra i piatti tradizionali di Puglia.', 'origine' => 'Puglia.',
    'utensili' => ['teglia tonda alta', 'coltello', 'colino', 'ciotola'], 'tecniche' => ['apertura delle cozze', 'cottura a strati'],
    'consigli' => $cozze . ' L\'acqua delle cozze è già salata: sala poco.',
    'frase_inizio' => 'La tiella si fa a strati, e poi non si tocca più.', 'frase_fine' => 'La crosta sopra è la parte che tutti vogliono.',
    'colori' => ['#e3b54e', '#2f3a40', '#c0453a'],
    'ingredienti' => [$i('cozze', 'Cozze nere', 1, 'kg'), $i('patate', 'Patate', 600, 'g'), $i('riso', 'Riso', 250, 'g'), $i('pomodorini', 'Pomodorini', 300, 'g'),
        $i('cipolla', 'Cipolla', 1), $i('aglio', 'Aglio', 1, 'spicchi'), $i('prezzemolo', 'Prezzemolo', 1, 'mazzetto'), $i('pecorino-grattugiato', 'Pecorino grattugiato', 60, 'g'),
        $olio(6), $acqua(), $sale(), $i('pepe', 'Pepe nero')],
    'passi' => [
        $p('Raschia le cozze, togli la barbetta e lavale bene.', 'pozzo', 'water'),
        $p('Aprile col coltello sopra una ciotola, lascia il frutto in mezzo guscio e filtra l\'acqua raccolta.', 'tavola', 'cut'),
        $p('Affetta sottili patate e cipolla, taglia i pomodorini e trita aglio e prezzemolo.', 'tavola', 'cut'),
        $p('Nella teglia unta fai uno strato di cipolla e pomodorini, poi uno di patate.', 'tavola', 'pour'),
        $p('Sistema le cozze, coprile di riso e finisci con patate, pomodorini e pecorino.', 'tavola', 'sprinkle'),
        $p('Versa dal bordo l\'acqua delle cozze e altra acqua fino a coprire il riso. Un giro d\'olio sopra.', 'tavola', 'pour'),
        $p('Inforna a 200 gradi finché le patate sono tenere e sopra c\'è la crosta.', 'forno', 'oven', 3300),
        $p('Lasciala riposare prima di fare le porzioni.', 'sala', 'wait', 900),
    ],
], ['pat-puglia']);

/* ================================================================== mare e carne */
$R(['slug' => 'polpo-alla-pignatta', 'titolo' => 'Polpo alla pignata', 'titolo_dialetto' => 'purpu a pignata', 'categoria' => 'secondi', 'porzioni' => 4, 'difficolta' => 2,
    'tempo_preparazione' => 20, 'tempo_cottura' => 70,
    'descrizione' => 'Polpo cotto piano nella terracotta con pomodori, cipolla e alloro.',
    'storia' => 'La pignata è la pentola di coccio che stava accanto al fuoco.', 'origine' => 'Provincia di Lecce, molto a Gallipoli.',
    'utensili' => ['pignata o pentola di coccio con coperchio', 'coltello'], 'tecniche' => ['cottura lenta coperta'],
    'consigli' => 'Il polpo surgelato va bene e resta più tenero. Il sale si assaggia alla fine, perché il polpo è già saporito. Il coccio non va su fiamma viva: usa uno spargifiamma.',
    'frase_inizio' => 'Il polpo si cuoce nell\'acqua sua: poco fuoco e coperchio.', 'frase_fine' => 'Col sughetto ci inzuppi il pane, eh.',
    'colori' => ['#8e3b4a', '#c0453a', '#c9a06a'],
    'ingredienti' => [$i('polpo', 'Polpo', 1200, 'g', false, 'già pulito'), $i('pomodorini', 'Pomodorini', 300, 'g'), $i('cipolla', 'Cipolla', 2), $i('alloro', 'Alloro', 2, 'foglie'),
        $i('prezzemolo', 'Prezzemolo', 1, 'ciuffo'), $i('peperoncino-piccante', 'Peperoncino piccante'), $olio(5), $i('vino-bianco', 'Vino bianco', 100, 'ml', true), $i('patate', 'Patate', 400, 'g', true), $sale()],
    'passi' => [
        $p('Lava il polpo e taglialo a tocchetti.', 'tavola', 'cut'),
        $p('Affetta sottili le cipolle e taglia i pomodorini.', 'tavola', 'cut'),
        $p('Metti tutto nella pignata con olio, alloro, prezzemolo, peperoncino e un dito d\'acqua o il vino. Se le vuoi, aggiungi le patate a tocchi.', 'focolare', 'pour'),
        $p('Copri e cuoci a fuoco basso senza alzare il coperchio: ogni tanto scuoti la pignata.', 'focolare', 'wait', 3600),
        $p('Assaggia: se è tenero, aggiusta di sale. Se no, ancora un poco.', 'focolare', 'taste', 600),
        $p('Servi nel coccio, col suo sugo e il pane.', 'sala', 'plate'),
    ],
], ['pat-puglia', 'cavalcanti-1839', 'atlante-pat'], ['gallipoli', 'salento']);

$R(['slug' => 'zuppa-gallipolina', 'titolo' => 'Zuppa di pesce alla gallipolina', 'categoria' => 'secondi', 'porzioni' => 6, 'difficolta' => 3,
    'tempo_preparazione' => 45, 'tempo_cottura' => 45,
    'descrizione' => 'Pesci, seppie, cozze e gamberi in un guazzetto di pomodoro, con uno spruzzo d\'aceto alla fine.',
    'storia' => 'È la zuppa di Gallipoli: la riconosci dall\'aceto messo in ultimo.', 'origine' => 'Gallipoli.',
    'utensili' => ['tegame largo', 'coltello', 'forbici da pesce'], 'tecniche' => ['pulizia del pesce', 'cottura per tempi'],
    'consigli' => $cozze . ' Attento alle spine quando la mangi e quando la servi ai bambini.',
    'frase_inizio' => 'Il pesce entra in pentola in ordine: prima il duro, poi il tenero.', 'frase_fine' => 'Ora lo spruzzo d\'aceto. Senti che profumo?',
    'colori' => ['#c4442e', '#e58b5a', '#e9d8a6'],
    'ingredienti' => [$i('pesce-misto', 'Pesce misto', 1200, 'g', false, 'da zuppa: scorfano, gallinella, sarago'), $i('seppie', 'Seppie', 300, 'g'),
        $i('cozze', 'Cozze nere', 500, 'g'), $i('gamberoni', 'Gamberoni', 6), $i('pomodori-pelati', 'Pomodori pelati', 500, 'g'), $i('cipolla', 'Cipolla', 1),
        $i('aglio', 'Aglio', 2, 'spicchi'), $i('vino-bianco', 'Vino bianco', 100, 'ml'), $i('aceto-di-vino', 'Aceto di vino', 2, 'cucchiai'),
        $i('prezzemolo', 'Prezzemolo', 1, 'mazzetto'), $olio(6), $i('pane-casereccio', 'Pane casereccio', 6, 'fette'), $sale(), $i('pepe', 'Pepe nero')],
    'passi' => [
        $p('Pulisci pesci, seppie e cozze e lavali bene. Taglia le seppie e i pesci grandi.', 'pozzo', 'water'),
        $p('Trita la cipolla e falla appassire nell\'olio con l\'aglio, senza farla colorire. Sfuma col vino.', 'focolare', 'stir', 300),
        $p('Versa i pelati spezzettati, prezzemolo, un bicchiere d\'acqua e sale, e fai ridurre.', 'focolare', 'pour', 900),
        $p('Metti le seppie, poi le cozze e i gamberi.', 'focolare', 'pour', 420),
        $p('Aggiungi i pesci, prima quelli sodi e poi i teneri. Non mescolare: muovi solo il tegame.', 'focolare', 'wait', 900),
        $p('Spruzza l\'aceto, lascia un attimo sul fuoco e assaggia di sale.', 'focolare', 'taste', 60),
        $p('Abbrustolisci il pane e versaci sopra la zuppa.', 'sala', 'plate'),
    ],
], ['pat-puglia', 'cavalcanti-1839', 'atlante-pat'], ['gallipoli']);

$R(['slug' => 'agnello-al-forno-alla-leccese', 'titolo' => 'Agnello al forno con patate', 'titolo_dialetto' => 'auniceddhru allu furnu', 'categoria' => 'secondi', 'porzioni' => 6, 'difficolta' => 2,
    'tempo_preparazione' => 25, 'tempo_cottura' => 90, 'stagioni' => ['primavera'],
    'descrizione' => 'Agnello a pezzi e patate in teglia, con pecorino, pangrattato e prezzemolo.',
    'storia' => 'È fra i piatti tradizionali pugliesi come agnello con patate alla leccese.', 'origine' => 'Leccese.',
    'utensili' => ['teglia grande', 'coltello', 'ciotola'], 'tecniche' => ['cottura in forno'],
    'consigli' => 'L\'agnello è pronto quando si stacca bene dall\'osso e dentro non è più rosa.',
    'frase_inizio' => 'Agnello e patate: la teglia delle feste.', 'frase_fine' => 'Le patate hanno preso tutto il sapore.',
    'colori' => ['#8a4a2c', '#e0b85e', '#4f7a3a'],
    'ingredienti' => [$i('agnello-con-l-osso', 'Agnello con l\'osso', 1200, 'g'), $i('patate', 'Patate', 1, 'kg'), $i('pomodorini', 'Pomodorini', 300, 'g'),
        $i('pecorino-grattugiato', 'Pecorino grattugiato', 80, 'g'), $i('pangrattato', 'Pangrattato', 40, 'g'), $i('aglio', 'Aglio', 2, 'spicchi'),
        $i('prezzemolo', 'Prezzemolo', 1, 'ciuffo'), $olio(6), $i('vino-bianco', 'Vino bianco', 100, 'ml'), $i('rosmarino-fresco', 'Rosmarino fresco', 2, 'rametti', true), $sale(), $i('pepe', 'Pepe nero')],
    'passi' => [
        $p('Taglia le patate a spicchi e i pomodorini a metà. Trita aglio e prezzemolo.', 'tavola', 'cut'),
        $p('Mescola pecorino, pangrattato, aglio e prezzemolo.', 'tavola', 'stir'),
        $p('Ungi la teglia, sistema agnello, patate e pomodorini, sala e pepa.', 'tavola', 'pour'),
        $p('Spargi sopra il misto di pecorino, un giro d\'olio e il vino dal bordo.', 'tavola', 'sprinkle'),
        $p('Inforna a 180 gradi e a metà cottura gira le patate.', 'forno', 'oven', 5400),
        $p('Porta la teglia in tavola.', 'sala', 'plate'),
    ],
], ['pat-puglia', 'cavalcanti-1839']);

/* ================================================================== pane, stuzzichi e verdure */
$R(['slug' => 'friselle-di-casa', 'titolo' => 'Friselle fatte in casa', 'titolo_dialetto' => 'friseddhe', 'categoria' => 'pane', 'porzioni' => 8, 'unita_porzioni' => 'pezzi', 'difficolta' => 2,
    'tempo_preparazione' => 30, 'tempo_cottura' => 60, 'tempo_attesa' => 140, 'stagioni' => ['estate'],
    'descrizione' => 'Ciambelle di pane di grano duro cotte due volte, da bagnare e condire.',
    'storia' => 'Il pane cotto due volte durava a lungo e si portava in campagna e in mare.', 'origine' => 'Puglia; in Salento si chiamano friseddhe.',
    'utensili' => ['ciotola', 'spianatoia', 'teglia', 'coltello seghettato o filo'], 'tecniche' => ['lievitazione', 'doppia cottura'],
    'consigli' => 'Secche e ben chiuse si conservano per settimane. Puoi fare metà semola e metà farina d\'orzo.',
    'frase_inizio' => 'Le friselle si fanno una volta e si mangiano per settimane.', 'frase_fine' => 'Bagnala poco: dentro deve restare croccante.',
    'colori' => ['#d9a05b', '#c8402f', '#4f7a3a'],
    'ingredienti' => [$semola(500), $acqua(310, 'ml', 'tiepida'), $i('lievito-birra', 'Lievito di birra', 10, 'g'), $sale(10),
        $i('pomodorini', 'Pomodorini', 400, 'g', false, 'per condire'), $olio(4), $i('origano', 'Origano')],
    'passi' => [
        $p('Impasta semola, acqua, lievito e sale finché la pasta è liscia.', 'tavola', 'knead', 600),
        $p('Coprila e falla lievitare.', 'cantina', 'wait', 3600),
        $p('Dividi in quattro, fai dei cordoni e chiudili ad anello sulla teglia.', 'tavola', 'shape'),
        $p('Lascia lievitare ancora, coperte.', 'tavola', 'wait', 3600),
        $p('Inforna a 220 gradi.', 'forno', 'oven', 1200),
        $p('Lasciale intiepidire e tagliale a metà per largo.', 'tavola', 'cut', 600),
        $p('Rimettile in forno a 160 gradi, col taglio in su, finché sono secche e dure.', 'forno', 'oven', 2400),
        $p('Per mangiarle, passale pochi secondi nell\'acqua e condiscile con pomodorini schiacciati, olio, sale e origano.', 'tavola', 'water'),
    ],
], ['pat-puglia', 'atlante-pat']);

$R(['slug' => 'taralli-al-vino-bianco', 'titolo' => 'Taralli al vino bianco', 'categoria' => 'pane', 'porzioni' => 40, 'unita_porzioni' => 'pezzi', 'difficolta' => 2,
    'tempo_preparazione' => 45, 'tempo_cottura' => 40, 'tempo_attesa' => 60,
    'descrizione' => 'Anellini di pasta all\'olio e vino, prima sbollentati e poi cotti in forno.',
    'storia' => 'Lo stuzzichino che in Puglia non manca mai in tavola.', 'origine' => 'Puglia.',
    'utensili' => ['ciotola', 'pentola larga', 'schiumarola', 'telo pulito', 'teglia'], 'tecniche' => ['impasto senza lievito', 'sbollentatura', 'cottura in forno'],
    'consigli' => 'Fatti raffreddare del tutto prima di chiuderli in un sacchetto o in una latta.',
    'frase_inizio' => 'Un tarallo tira l\'altro, per questo ne facciamo tanti.', 'frase_fine' => 'Senti il rumore quando lo spezzi? È fatto bene.',
    'colori' => ['#d9a441', '#f0d79a', '#7a8c3a'],
    'ingredienti' => [$f00(500), $olio(125, 'ml'), $i('vino-bianco-secco', 'Vino bianco secco', 200, 'ml'), $sale(10), $i('semi-di-finocchio', 'Semi di finocchio', 1, 'cucchiaio')],
    'passi' => [
        $p('Impasta farina, olio, vino, sale e semi di finocchio finché la pasta è liscia.', 'tavola', 'knead', 600),
        $p('Coprila e falla riposare.', 'tavola', 'wait', 1800),
        $p('Fai dei cordoncini lunghi un dito e mezzo, sottili, e chiudili ad anello premendo le punte.', 'tavola', 'shape'),
        $p('Tuffane pochi alla volta in acqua salata che bolle e tirali su appena vengono a galla.', 'focolare', 'pour', 120),
        $p('Stendili su un telo ad asciugare.', 'tavola', 'wait', 1800),
        $p('Inforna a 200 gradi finché sono dorati e croccanti.', 'forno', 'oven', 1800),
    ],
], ['pat-puglia', 'atlante-pat']);

$R(['slug' => 'rustico-leccese', 'titolo' => 'Rustico leccese', 'categoria' => 'antipasti', 'porzioni' => 6, 'unita_porzioni' => 'pezzi', 'difficolta' => 2,
    'tempo_preparazione' => 30, 'tempo_cottura' => 25, 'tempo_attesa' => 30,
    'descrizione' => 'Disco di pasta sfoglia ripieno di besciamella, mozzarella e pomodoro.',
    'storia' => 'Si mangia caldo al bar, a qualunque ora.', 'origine' => 'Provincia di Lecce.',
    'utensili' => ['pentolino', 'frusta', 'due coppapasta o bicchieri', 'teglia', 'pennello'], 'tecniche' => ['besciamella', 'pasta sfoglia ripiena'],
    'consigli' => 'Mozzarella e pomodoro devono essere ben scolati, sennò la sfoglia si bagna. Aspetta un momento prima di morderlo: dentro scotta.',
    'frase_inizio' => 'Il rustico si mangia caldo, con le mani.', 'frase_fine' => 'Attento che dentro fila ed è bollente.',
    'colori' => ['#dfa63c', '#f7ecd0', '#c0392b'],
    'ingredienti' => [$i('pasta-sfoglia', 'Pasta sfoglia', 2, 'rotoli'), $i('latte', 'Latte intero', 250, 'ml'), $i('burro', 'Burro', 25, 'g'), $i('farina', 'Farina', 25, 'g'),
        $i('noce-moscata', 'Noce moscata'), $i('mozzarella', 'Mozzarella', 200, 'g'), $i('pomodori-pelati', 'Pomodori pelati', 150, 'g'),
        $i('uova', 'Uova', 1, '', false, 'per lucidare'), $sale(), $i('pepe', 'Pepe nero')],
    'passi' => [
        $p('Sciogli il burro, unisci la farina e versa il latte mescolando finché hai una besciamella densa.', 'focolare', 'stir', 480),
        $p('Falla raffreddare con sale, pepe e noce moscata.', 'tavola', 'wait', 1800),
        $p('Taglia a pezzetti mozzarella e pomodori e scolali bene.', 'tavola', 'cut'),
        $p('Ritaglia dalla sfoglia sei dischi piccoli e sei un poco più grandi.', 'tavola', 'cut'),
        $p('Sui piccoli metti besciamella, mozzarella e pomodoro, copri coi grandi e chiudi il bordo.', 'tavola', 'shape'),
        $p('Spennella con l\'uovo sbattuto e inforna a 200 gradi finché sono gonfi e dorati.', 'forno', 'oven', 1500),
        $p('Portali in tavola caldi.', 'sala', 'plate'),
    ],
], ['pat-puglia', 'artusi-1922', 'atlante-pat']);

$R(['slug' => 'pomodori-scattarisciati', 'titolo' => 'Pomodori scattarisciati', 'categoria' => 'verdure', 'porzioni' => 4, 'difficolta' => 1,
    'tempo_preparazione' => 10, 'tempo_cottura' => 20, 'stagioni' => ['estate'],
    'descrizione' => 'Pomodorini saltati interi nell\'olio finché scoppiano, con cipolla, capperi e peperoncino.',
    'storia' => 'Il nome viene dal dialetto: i pomodorini «scattano», cioè scoppiano in padella.', 'origine' => 'Salento.',
    'utensili' => ['padella larga con coperchio', 'forchetta'], 'tecniche' => ['cottura coperta'],
    'consigli' => 'Asciuga bene i pomodorini e tieni il coperchio: l\'olio schizza.',
    'frase_inizio' => 'Sentili come scattano: per questo si chiamano così.', 'frase_fine' => 'Con una frisella sotto, è la cena d\'estate.',
    'colori' => ['#d1402f', '#e8a13a', '#4f7a3a'],
    'ingredienti' => [$i('pomodorini', 'Pomodorini', 600, 'g'), $olio(5), $i('cipolla', 'Cipolla', 1), $i('capperi', 'Capperi', 1, 'cucchiaio'),
        $i('peperoncino-piccante', 'Peperoncino piccante'), $i('origano', 'Origano'), $sale(), $i('pane-casereccio', 'Pane casereccio', null, '', true)],
    'passi' => [
        $p('Lava i pomodorini, asciugali e bucali con la forchetta.', 'pozzo', 'water'),
        $p('Affetta la cipolla e falla appassire nell\'olio col peperoncino.', 'focolare', 'stir', 300),
        $p('Versa i pomodorini, copri e scuoti la padella finché scoppiano.', 'focolare', 'pour', 480),
        $p('Schiacciane qualcuno, unisci capperi, origano e sale e fai restringere.', 'focolare', 'stir', 300),
        $p('Servi col pane.', 'sala', 'plate'),
    ],
], ['pat-puglia']);

return ['categorie' => [], 'territori' => [], 'fonti' => array_values($fonti), 'ricette' => $ricette];
