<?php
/**
 * Lotto B8 (dolci, conserve, bevande): 25 ricette da Artusi, La scienza in cucina (25ª ed., 1922),
 * ricette n. 589, 599, 572, 571, 606, 619, 620, 626, 639, 640, 662, 675, 685, 692, 722, 700, 754, 616, 623, 711, 732, 731, 743, 747, 750.
 * Tutte in «revisione». Aiuti e fonte in lib/semi-artusi-aiuti.php.
 */
declare(strict_types=1);

$h = require __DIR__ . '/semi-artusi-aiuti.php';
$i = $h['i'];
$p = $h['p'];
// $V(numero, note): testo di «verifica» uguale a quello predefinito, con in più le cose da verificare.
$V = fn (int $n, string $x): string => 'Fonte: Artusi, La scienza in cucina (25ª ed., 1922), ricetta n. ' . $n . ', dal testo digitale Project Gutenberg '
    . '(ebook 59047), letto il 16/12/2026. Testo riscritto, dosi del libro. Porzioni provvisorie se il libro non le dà. '
    . 'Revisione della redazione da fare. ' . $x;
$S = [
    'categorie' => [],
    'territori' => [],
    'fonti' => [$h['fonte']],
    'ricette' => [],
];
$R = function (array $r, int $n) use (&$S, $h): void {
    $S['ricette'][] = $h['ricetta']($r, $n);
};

/* ===== Paste, biscotti e dolci da forno */
$R(['slug' => 'pasta-frolla', 'titolo' => 'Pasta frolla', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Una pasta dolce di base per crostate, torte e pasticci. Il libro ne dà tre dosi diverse, A, B e C, e consiglia la terza per le crostate.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['spianatoia', 'matterello liscio', 'matterello rigato', 'coltello'], 'tecniche' => ['impastare', 'stendere'],
    'consigli' => "Si può fare il giorno prima: cruda non sopporta l'attesa, ma cotta migliora col tempo. Se avanzano ritagli, si uniscono con un goccio di vino bianco o di marsala.",
    'verifica' => $V(589, 'Il libro non dà un tempo né una temperatura di cottura, perché la pasta serve per altre ricette [DA VERIFICARE].'),
    'frase_inizio' => 'Mani fredde e poca fretta.', 'frase_fine' => 'Una base buona per tante torte.',
    'colori' => ['#e8c987', '#f6e7bd', '#b98a4a'],
    'ingredienti' => [
        $i('Farina (ricetta A)', 500, 'g', 'farina'), $i('Zucchero bianco (ricetta A)', 220, 'g', 'zucchero'), $i('Burro (ricetta A)', 180, 'g', 'burro'),
        $i('Lardo (ricetta A)', 70, 'g', 'strutto', false, 'Il libro dice che il lardo è lo strutto e che non deve sapere di rancido.'),
        $i('Uova intere (ricetta A)', 2, 'uova', 'uova'), $i('Tuorlo (ricetta A)', 1, 'tuorlo'),
        $i('Farina (ricetta B)', 250, 'g', 'farina'), $i('Burro (ricetta B)', 125, 'g', 'burro'), $i('Zucchero bianco (ricetta B)', 110, 'g', 'zucchero'),
        $i('Uovo intero (ricetta B)', 1, 'uova', 'uova'), $i('Tuorlo (ricetta B)', 1, 'tuorlo'),
        $i('Farina (ricetta C)', 270, 'g', 'farina'), $i('Zucchero (ricetta C)', 115, 'g', 'zucchero'), $i('Burro (ricetta C)', 90, 'g', 'burro'),
        $i('Lardo (ricetta C)', 45, 'g', 'strutto'), $i('Tuorli (ricetta C)', 4, 'tuorli'), $i('Scorza di arancio (ricetta C)', null, 'per profumo'),
    ],
    'passi' => [
        $p('Scegli una delle tre dosi. Pesta lo zucchero molto fine, meglio se è a velo, e mescolalo alla farina.', 'tavola', 'stir'),
        $p('Se il burro è duro, rendilo morbido lavorandolo sulla spianatoia con una mano bagnata. Controlla che il lardo non sappia di rancido.', 'tavola', 'knead'),
        $p('Fai un impasto toccandolo il meno possibile, altrimenti si brucia. All\'inizio aiutati con la lama di un coltello.', 'tavola', 'knead'),
        $p('Stendi la pasta con il matterello liscio. Per più bellezza lavora con il matterello rigato la parte che va sopra e dorala con il tuorlo.', 'tavola', 'roll'),
        $p('Con gli avanzi forma un unico pezzo, aggiungendo un goccio di vino bianco o di marsala per renderlo più friabile.', 'tavola', 'shape'),
    ]], 589);

$R(['slug' => 'pane-di-spagna', 'titolo' => 'Pane di Spagna', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 6, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Un dolce soffice di uova, zucchero e farina, profumato al limone. Serve anche come base per altri dolci.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['ciotola', 'mestolo', 'frusta'], 'tecniche' => ['montare le uova'],
    'consigli' => "Si può anche montare le uova sul fuoco, come nel Dolce alla napoletana (ricetta n. 586 del libro).",
    'verifica' => $V(599, 'Il libro dice solo «cuocetelo al forno»: mancano temperatura e tempo [DA VERIFICARE].'),
    'frase_inizio' => 'Uova, zucchero e un po\' di pazienza.', 'frase_fine' => 'Soffice come una nuvola.',
    'colori' => ['#f2d98d', '#fbeec2', '#c9973f'],
    'ingredienti' => [
        $i('Uova', 6, 'uova', 'uova'), $i('Zucchero fine in polvere', 170, 'g', 'zucchero'),
        $i('Farina finissima (farina d\'Ungheria)', 170, 'g', 'farina', false, 'Va asciugata al fuoco o al sole.'),
        $i('Scorza di limone', null, 'a chi piace', 'limone', true),
    ],
    'passi' => [
        $p('Separa le uova. Lavora i tuorli con lo zucchero.', 'tavola', 'stir'),
        $p('Aggiungi la farina asciugata al fuoco o al sole e lavora il composto per circa mezz\'ora.', 'tavola', 'stir', 1800),
        $p('Monta le sei chiare. Versa nel composto due cucchiaiate di chiara per ammorbidirlo, poi il resto, mescolando piano.', 'tavola', 'stir'),
        $p('Cuoci il dolce al forno.', 'forno', 'oven'),
    ]], 599);

$R(['slug' => 'biscotti-da-famiglia', 'titolo' => 'Biscotti da famiglia', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 1,
    'stagioni' => [],
    'descrizione' => "Biscotti di poca spesa e facili da fare, buoni da inzuppare nel tè o in altri liquidi.",
    'storia' => 'Artusi li presenta come biscotti economici e facili, non privi di qualche merito perché si inzuppano a meraviglia.', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['teglia di rame', 'mattarello rigato', 'coltello'], 'tecniche' => ['impastare', 'stendere'],
    'consigli' => '',
    'verifica' => $V(572, 'Il libro dice di cuocere «al forno» senza temperatura né tempo [DA VERIFICARE]. L\'ammoniaca in polvere (5 g) è un lievito di una volta: va verificato con cosa sostituirla oggi [DA VERIFICARE].'),
    'frase_inizio' => 'Biscotti semplici per la merenda.', 'frase_fine' => 'Adesso si inzuppano!',
    'colori' => ['#e9c88e', '#f7e8c7', '#b8864b'],
    'ingredienti' => [
        $i('Farina', 250, 'g', 'farina'), $i('Burro', 50, 'g', 'burro'), $i('Zucchero a velo', 50, 'g', 'zucchero'),
        $i('Ammoniaca in polvere', 5, 'g'), $i('Sale', null, 'una presa', 'sale'),
        $i('Zucchero vanigliato', null, 'per profumo', 'vaniglia'), $i('Latte tiepido', 1, 'decilitro circa', 'latte'),
    ],
    'passi' => [
        $p('Fai un mucchio di farina con una buca al centro. Metti dentro tutti gli ingredienti, tranne il latte.', 'tavola', 'knead'),
        $p('Impasta con il latte tiepido. La pasta deve essere morbida e va lavorata a lungo, perché si affini.', 'tavola', 'knead'),
        $p('Stendi una sfoglia spessa come uno scudo, spolverandola di farina se serve. Passaci sopra il mattarello rigato, oppure usa una grattugia o una forchetta per decorarla.', 'tavola', 'roll'),
        $p('Taglia i biscotti nella forma che preferisci, per esempio strisce lunghe un po\' più di un dito e larghe due centimetri.', 'tavola', 'cut'),
        $p('Metti i biscotti in una teglia di rame e cuocili al forno.', 'forno', 'oven'),
    ]], 572);

$R(['slug' => 'biscotti-teneri', 'titolo' => 'Biscotti teneri', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 3,
    'stagioni' => [],
    'descrizione' => "Biscotti con mandorle, canditi e conserva di frutta, cotti in una cassettina di latta e tagliati a fette il giorno dopo.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['cassettina di latta larga 10 cm', 'vagliettino', 'coltello'], 'tecniche' => ['montare a neve', 'tostare'],
    'consigli' => "Le mandorle vanno sbucciate perché, dice il libro, la buccia si attacca al palato.",
    'verifica' => $V(571, 'Il libro non dà temperatura né tempo di cottura [DA VERIFICARE].'),
    'frase_inizio' => 'Mandorle, canditi e una cassettina di latta.', 'frase_fine' => 'Fette tenere e profumate.',
    'colori' => ['#e2b878', '#f4e0b3', '#9c6b34'],
    'ingredienti' => [
        $i('Farina di grano', 40, 'g', 'farina'), $i('Farina di patate', 30, 'g'), $i('Zucchero', 90, 'g', 'zucchero'),
        $i('Mandorle dolci', 40, 'g'), $i('Candito (cedro o arancio)', 20, 'g'),
        $i('Conserva di frutta', 20, 'g', null, false, 'Di cotogne o di altra frutta, ma soda.'), $i('Uova', 3, 'uova', 'uova'),
        $i('Burro e farina', null, 'per la cassettina', 'burro'),
    ],
    'passi' => [
        $p('Sbuccia le mandorle, tagliale a metà per traverso e asciugale al sole o al fuoco. Taglia il candito e la conserva a dadini piccoli.', 'tavola', 'cut'),
        $p('Lavora a lungo, più di mezz\'ora, i tuorli con lo zucchero e un po\' della farina.', 'tavola', 'stir'),
        $p('Aggiungi le chiare montate ben sode, poi la farina fatta cadere da un vagliettino. Mescola piano.', 'tavola', 'stir'),
        $p('Spargi nel composto le mandorle, il candito e la conserva. Versalo nella cassettina di latta unta con burro e infarinata e cuocilo al forno.', 'forno', 'oven'),
        $p('Il giorno dopo taglia i biscotti larghi un centimetro e mezzo. Se vuoi, tostali da tutte e due le parti.', 'tavola', 'cut'),
    ]], 571);

$R(['slug' => 'ciambelle-ossia-buccellati', 'titolo' => 'Ciambelle ossia buccellati', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 6, 'difficolta' => 3,
    'stagioni' => [],
    'descrizione' => "Ciambelle lievitate con latte, burro, marsala e scorza di limone. Con metà dose si ottengono quattro belle ciambelle.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => ['forno moderato'], 'utensili' => ['catinella', 'spianatoia', 'teglie di ferro o di rame stagnato', 'coltello'], 'tecniche' => ['lievitazione', 'impastare'],
    'consigli' => "Il lievito è la pasta di pane già preparata. Il limone da grattare deve essere di giardino. D'inverno impasta il lievito con latte tiepido e fai lievitare le ciambelle in un luogo caldo. Con metà dose si ottengono quattro ciambelle da circa 350 g.",
    'frase_inizio' => 'Una pasta che vuole tempo.', 'frase_fine' => 'Ciambelle dorate e zuccherate.',
    'colori' => ['#d9a95b', '#f3dba4', '#8f5c2a'],
    'ingredienti' => [
        $i('Farina finissima', 1700, 'g', 'farina'), $i('Zucchero', 300, 'g', 'zucchero'), $i('Lievito (pasta di pane)', 200, 'g'),
        $i('Burro', 150, 'g', 'burro'), $i('Lardo', 50, 'g', 'strutto'), $i('Latte', 4, 'decilitri', 'latte'), $i('Marsala', 2, 'decilitri'),
        $i('Rum', 2, 'cucchiaiate'), $i('Uova', 6, 'uova', 'uova'), $i('Bicarbonato di soda', 1, 'cucchiaino'),
        $i('Sale', null, 'un pizzico', 'sale'), $i('Scorza di limone', null, 'per profumo', 'limone'),
        $i('Uovo per dorare', null, ''), $i('Zucchero cristallino', null, 'pestato grosso', 'zucchero'),
    ],
    'passi' => [
        $p('Sciogli il lievito in una catinella con metà del latte. Aggiungi tanta farina da fare un pane di giusta consistenza e lascialo in mezzo alla farina, coperto da uno strato alto un dito.', 'tavola', 'knead'),
        $p('Metti la catinella in un luogo non freddo e riparato. Quando il pane è ben lievitato, in otto o dieci ore secondo la stagione, rifallo più grande con il resto del latte e della farina necessaria.', 'cantina', 'wait'),
        $p('Aspetta che lieviti di nuovo e si gonfi bene, ancora otto o dieci ore. Poi mettilo sulla spianatoia e impastalo con la farina rimasta e tutti gli altri ingredienti, lavorandolo con forza finché è tutto omogeneo.', 'tavola', 'knead'),
        $p('Ungi con il lardo e infarina teglioni o teglie. Metti le ciambelle, grandi a piacere ma ben distanziate, e lasciale lievitare in un posto tiepido finché sono gonfie, ma non troppo.', 'tavola', 'shape'),
        $p('Incidile in superficie con la punta di un coltello, dorale con l\'uovo e spargi lo zucchero cristallino pestato grosso.', 'tavola', 'sprinkle'),
        $p('Cuocile al forno a calore moderato.', 'forno', 'oven'),
    ]], 606);

$R(['slug' => 'cavallucci-di-siena', 'titolo' => 'Cavallucci di Siena', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 6, 'difficolta' => 3,
    'stagioni' => [],
    'descrizione' => "Dolcetti senesi con noci, arancio candito, anaci e spezie, fatti con uno sciroppo di zucchero. Con questa dose se ne fanno più di quaranta.",
    'storia' => 'Artusi scrive che i cavallucci non c\'entrano con il cavallo e che non si sa nemmeno perché si chiamino così. Dice anche che la ricetta li imita, ma non li fa del tutto uguali.', 'origine' => 'Siena',
    'temperature' => ['forno moderato'], 'utensili' => ['casseruola', 'spianatoia', 'teglia'], 'tecniche' => ['cottura dello zucchero a filo'],
    'consigli' => "Attenzione alla cottura dello zucchero: se cuoce troppo diventa scuro. È pronto quando, prendendone una goccia tra pollice e indice, comincia a filare.",
    'frase_inizio' => 'Dolci di Siena, di torri e di campane.', 'frase_fine' => 'Che bei cavallucci!',
    'colori' => ['#d6a15c', '#f1d9a8', '#7d4f26'],
    'ingredienti' => [
        $i('Farina', 300, 'g', 'farina'), $i('Zucchero biondo', 300, 'g', 'zucchero'), $i('Noci sgusciate', 100, 'g'),
        $i('Arancio candito', 50, 'g'), $i('Anaci', 15, 'g'), $i('Spezie e cannella in polvere', 5, 'g'),
        $i('Acqua', null, 'un terzo del peso dello zucchero', 'acqua'), $i('Farina in più', null, 'per la spianatoia', 'farina'),
    ],
    'passi' => [
        $p('Trita le noci grossolane, grosse più o meno come una veccia. Taglia l\'arancio candito a dadini piccoli.', 'tavola', 'cut'),
        $p('Metti lo zucchero al fuoco con un terzo del suo peso di acqua. Quando è cotto a filo, getta dentro tutti gli ingredienti e mescola.', 'focolare', 'stir'),
        $p('Versa il composto caldo sulla spianatoia, sopra la farina, e impastalo. Ti serve altra farina per rendere la pasta consistente.', 'tavola', 'knead'),
        $p('Forma i cavallucci, spolverizzandoli di farina perché la pasta appiccica. Mettili in una teglia e cuocili in bianco a calore moderato.', 'forno', 'oven'),
    ]], 619);

$R(['slug' => 'ricciarelli-di-siena', 'titolo' => 'Ricciarelli di Siena', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 6, 'difficolta' => 3,
    'stagioni' => [],
    'descrizione' => "Pasticcini morbidi di mandorle, zucchero e chiare d'uovo, profumati all'arancio. Con questa dose ne escono da 16 a 18.",
    'storia' => '', 'origine' => 'Siena',
    'temperature' => ['forno moderato'], 'utensili' => ['mortaio', 'mestolo', 'matterello', 'teglia'], 'tecniche' => ['pestare', 'cuocere sulle cialde'],
    'consigli' => "Si cuociono su uno strato di crusca coperto di cialde, in forno a calore moderato, perché restino teneri. Se non hai il forno, il libro dice di usare il forno da campagna.",
    'frase_inizio' => 'Mandorle pestate finissime.', 'frase_fine' => 'Morbidi come a Siena.',
    'colori' => ['#f3e3c3', '#fbf4e4', '#c79a5a'],
    'ingredienti' => [
        $i('Zucchero bianco fine', 220, 'g', 'zucchero'), $i('Mandorle dolci', 200, 'g'), $i('Mandorle amare', 20, 'g'),
        $i('Chiare d\'uovo', 2, 'chiare'), $i('Buccia di arancio', null, 'per profumo'),
        $i('Farina', null, 'un leggero strato', 'farina'), $i('Crusca e cialde', null, 'per la teglia'),
    ],
    'passi' => [
        $p('Sbuccia le mandorle e asciugale bene al sole o al fuoco. Pestale finissime nel mortaio con due cucchiaiate di zucchero, aggiunto a più riprese. Poi unisci il resto dello zucchero.', 'tavola', 'cut'),
        $p('Monta le chiare. Versaci le mandorle preparate e la buccia d\'arancio grattata, e mescola con un mestolo.', 'tavola', 'stir'),
        $p('Versa il composto sulla spianatoia, sopra un leggero strato di farina, e stendi con il matterello una stiacciata morbida, spessa mezzo dito. Tagliala nella forma dei ricciarelli.', 'tavola', 'roll'),
        $p('Fai nella teglia uno strato di crusca alto come uno scudo e coprilo di cialde. Posaci i ricciarelli e cuocili al forno a calore moderato.', 'forno', 'oven'),
        $p('Dopo la cottura taglia via la cialda che sporge dai bordi.', 'tavola', 'cut'),
    ]], 620);

$R(['slug' => 'amaretti', 'titolo' => 'Amaretti', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Pallottoline di mandorle dolci e amare, zucchero e chiare d'uovo, che in forno si allargano e si gonfiano.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => ['forno moderato'], 'utensili' => ['lunetta', 'mestolo', 'teglia'], 'tecniche' => ['tritare', 'lavorare a mano'],
    'consigli' => "Se la pasta è troppo morbida aggiungi altro zucchero, se è troppo dura aggiungi un po' di chiara montata. Per un colore più scuro mescola un po' di zucchero bruciato. Lascia spazio tra un amaretto e l'altro perché si allargano molto.",
    'frase_inizio' => 'Un po\' dolci e un po\' amari.', 'frase_fine' => 'Croccanti fuori, vuoti dentro.',
    'colori' => ['#d9b17a', '#f2dfb9', '#8a5a2b'],
    'ingredienti' => [
        $i('Zucchero bianco in polvere', 250, 'g', 'zucchero'), $i('Mandorle dolci', 100, 'g'), $i('Mandorle amare', 50, 'g'),
        $i('Chiare d\'uovo', 2, 'chiare'), $i('Zucchero bruciato', null, 'facoltativo, per il colore', null, true),
    ],
    'passi' => [
        $p('Spella le mandorle, asciugale al sole o al fuoco e tritale finissime con la lunetta.', 'tavola', 'cut'),
        $p('Lavora con il mestolo lo zucchero e le chiare per almeno mezz\'ora. Poi aggiungi le mandorle, fino ad avere una pasta soda.', 'tavola', 'stir', 1800),
        $p('Forma pallottole grosse come una piccola noce e schiacciale fino a un centimetro di spessore. Mettile su ostie, su pezzetti di carta o su una teglia unta con burro e spolverata di metà farina e metà zucchero a velo, ben distanziate.', 'tavola', 'shape'),
        $p('Cuocile al forno a calore moderato.', 'forno', 'oven'),
    ]], 626);

$R(['slug' => 'torta-di-ricotta', 'titolo' => 'Torta di ricotta', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 12, 'difficolta' => 3,
    'stagioni' => [],
    'descrizione' => "Una torta delicata di ricotta, mandorle e uova, cotta in bianco su una base di pasta matta. In Romagna si serve di preferenza alle nozze dei contadini.",
    'storia' => 'Artusi scrive che è il dolce che si serve di preferenza alle nozze dei contadini in Romagna.', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['teglia', 'setaccio', 'foglio unto di burro'], 'tecniche' => ['cottura a calore bassissimo'],
    'consigli' => "Il calore deve essere moderatissimo e va messo un foglio unto di burro sopra, perché la torta resti bianca.",
    'verifica' => $V(639, 'Il procedimento del composto viene dal Budino di ricotta (ricetta 663 del libro) ed è ora riportato nella scheda. Il libro dà la pasta matta (ricetta 153) solo come «farina, acqua e sale in proporzione»: dosi non date [DA VERIFICARE].'),
    'frase_inizio' => 'Una torta da festa di nozze.', 'frase_fine' => 'Bianca, delicata e buonissima.',
    'colori' => ['#f6f0dd', '#ffffff', '#d6b97a'],
    'ingredienti' => [
        $i('Ricotta', 500, 'g'), $i('Zucchero', 150, 'g', 'zucchero'), $i('Mandorle dolci', 150, 'g'), $i('Mandorle amare', 4, 'pezzi', null, false, 'Il libro dice 4 o 5.'),
        $i('Uova intere', 4, 'uova', 'uova'), $i('Tuorli', 4, 'tuorli'), $i('Vaniglia', null, 'per profumo', 'vaniglia'),
        $i('Pasta matta', null, 'una sfoglia (ricetta 153 del libro)', null, false, '[DA VERIFICARE] dosi non date in questa ricetta.'),
        $i('Lardo', null, 'per ungere la teglia', 'strutto'),
    ],
    'passi' => [
        $p('Pesta le mandorle con una chiara d\'uovo e passale al setaccio. Passa la ricotta allo staccio se è dura o a grumi e mescolala con le mandorle. Aggiungi lo zucchero e le uova frullate a parte.', 'tavola', 'stir'),
        $p('Ungi abbondantemente una teglia con il lardo e rivestila con una sfoglia di pasta matta.', 'tavola', 'plate'),
        $p('Versa il composto sulla sfoglia, alto circa un dito e mezzo. Cuocilo a calore moderatissimo, fra due fuochi o in forno, con sopra un foglio unto di burro, perché la torta resti bianca.', 'forno', 'oven'),
        $p('Quando è ben fredda, tagliala a mandorla, in modo che ogni pezzo abbia la sua pasta matta sotto. La pasta si mangia o no, come si preferisce: serve solo per ornamento e pulizia.', 'sala', 'cut'),
    ]], 639);

$R(['slug' => 'torta-di-zucca-gialla', 'titolo' => 'Torta di zucca gialla', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 6, 'difficolta' => 3,
    'stagioni' => ['autunno', 'inverno'],
    'descrizione' => "Una torta di zucca cotta nel latte, con mandorle, zucchero e cannella, preparata come la torta di ricotta.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['canovaccio', 'mortaio', 'pentola', 'teglia'], 'tecniche' => ['strizzare la zucca'],
    'consigli' => "La zucca cuoce nel latte da 25 a 40 minuti, secondo la qualità.",
    'verifica' => $V(640, 'Per il resto il libro dice di fare come per la Torta di ricotta (ricetta 639): teglia unta e rivestita di pasta matta, cottura a calore moderato [DA VERIFICARE].'),
    'frase_inizio' => 'La zucca arriva con il freddo.', 'frase_fine' => 'Una torta dal colore del sole.',
    'colori' => ['#e8a33d', '#f6d58a', '#8d5a1e'],
    'ingredienti' => [
        $i('Zucca', 1, 'chilogrammo'), $i('Mandorle dolci', 100, 'g'), $i('Zucchero', 100, 'g', 'zucchero'), $i('Burro', 30, 'g', 'burro'),
        $i('Pangrattato', 30, 'g'), $i('Latte', 0.5, 'litro', 'latte'), $i('Uova', 3, 'uova', 'uova'),
        $i('Sale', null, 'una presa', 'sale'), $i('Cannella in polvere', null, 'per profumo'),
    ],
    'passi' => [
        $p('Sbuccia la zucca, puliscila dai filamenti e grattugiala su un canovaccio. Raccogli le quattro punte del canovaccio e strizza per togliere buona parte dell\'acqua: il chilo si riduce a circa 300 grammi.', 'tavola', 'cut'),
        $p('Fai bollire la zucca nel latte fino a cottura, da 25 a 40 minuti secondo la qualità.', 'focolare', 'fry'),
        $p('Pesta finissime in un mortaio le mandorle sbucciate con lo zucchero.', 'tavola', 'cut'),
        $p('Quando la zucca è cotta, aggiungi tutti gli ingredienti, tranne le uova. Aggiungi le uova quando il composto è freddo.', 'tavola', 'stir'),
        $p('Per il resto fai come per la Torta di ricotta: teglia unta e rivestita di pasta matta, cottura al forno.', 'forno', 'oven'),
    ]], 640);

/* ===== Dolci al cucchiaio e gelati */
$R(['slug' => 'budino-di-riso', 'titolo' => 'Budino di riso', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 8, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Un budino di riso cotto nel latte, con uvetta, canditi, uova e rum, servito caldo.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['pentola', 'stampo da budino'], 'tecniche' => ['cuocere il riso nel latte'],
    'consigli' => "Tieni da parte un terzo del latte da aggiungere, se serve, man mano che il riso si asciuga.",
    'verifica' => $V(662, 'Il libro dice «al forno o in casa» senza dare temperatura né tempo [DA VERIFICARE].'),
    'frase_inizio' => 'Riso e latte, piano piano.', 'frase_fine' => 'Servilo ancora caldo.',
    'colori' => ['#f5ecd2', '#ffffff', '#c9a45c'],
    'ingredienti' => [
        $i('Latte', 1, 'litro', 'latte'), $i('Riso', 160, 'g'), $i('Zucchero', 100, 'g', 'zucchero'), $i('Uva di Corinto (sultanina)', 80, 'g'),
        $i('Candito', 30, 'g'), $i('Uova intere', 2, 'uova', 'uova'), $i('Tuorli', 2, 'tuorli'), $i('Rum o cognac', 1, 'bicchierino'),
        $i('Vaniglia', null, 'per profumo', 'vaniglia'), $i('Sale', null, 'una presa', 'sale'),
        $i('Burro', null, 'quanto un uovo scarso, più un po\' per lo stampo', 'burro'), $i('Pangrattato', null, 'per lo stampo'),
    ],
    'passi' => [
        $p('Cuoci bene il riso nel latte. A metà cottura aggiungi lo zucchero, l\'uvetta, il candito a pezzetti piccolissimi, una presa di sale e il burro.', 'focolare', 'stir'),
        $p('Quando il riso è cotto, toglilo dal fuoco. Ancora caldo, ma non bollente, aggiungi le uova, il rum e la vaniglia e mescola bene.', 'tavola', 'stir'),
        $p('Versa il composto in uno stampo da budino unto bene con il burro e spolverato di pangrattato. Cuocilo al forno.', 'forno', 'oven'),
        $p('Servilo caldo.', 'sala', 'plate'),
    ]], 662);

$R(['slug' => 'zuppa-inglese', 'titolo' => 'Zuppa inglese', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 8, 'difficolta' => 3,
    'stagioni' => [],
    'descrizione' => "Un dolce a strati in uno stampo: crema pasticcera, savoiardi bagnati nel liquore e conserva di frutta. Il libro dice che basta per sette o otto persone.",
    'storia' => 'Artusi spiega che in Toscana la crema si fa molto sciolta e si serve nelle tazzine, ma così non va bene per la zuppa inglese nello stampo.', 'origine' => 'Inghilterra',
    'temperature' => [], 'utensili' => ['pentola', 'mestolo', 'forma scannellata'], 'tecniche' => ['crema pasticcera', 'stratificare'],
    'consigli' => "Non inzuppare troppo i savoiardi, perché poi rigetterebbero il liquore. Se il rosolio è troppo dolce, correggilo con rum o cognac. Se la conserva è indurita, ammorbidiscila al fuoco con qualche cucchiaiata d'acqua, ma versala fredda. D'estate si può tenere nel ghiaccio e per sformarla si immerge un momento lo stampo in acqua calda. Il libro dice che bastano 120-130 g di savoiardi.",
    'frase_inizio' => 'Strato dopo strato, con calma.', 'frase_fine' => 'Un dolce da festa.',
    'colori' => ['#f2d27a', '#d9475a', '#fff4d6'],
    'ingredienti' => [
        $i('Latte', 5, 'decilitri', 'latte'), $i('Zucchero', 85, 'g', 'zucchero'), $i('Amido in polvere (o farina)', 40, 'g', 'farina'),
        $i('Tuorli', 4, 'tuorli'), $i('Vaniglia', null, 'per profumo', 'vaniglia'),
        $i('Savoiardi', null, 'da 120 a 130 grammi circa'),
        $i('Conserva di frutta (albicocche, pesche o cotogne)', null, 'per il fondo', null, true), $i('Alkermes', null, 'per bagnare i savoiardi'),
        $i('Rosolio bianco', null, 'per bagnare i savoiardi'), $i('Burro freddo', null, 'per ungere la forma', 'burro'),
    ],
    'passi' => [
        $p('Fai la crema pasticcera: lavora lo zucchero con i tuorli, aggiungi l\'amido e per ultimo il latte a poco per volta.', 'tavola', 'stir'),
        $p('Cuoci la crema a fuoco vivo, girando sempre. Quando fuma, copri la brace con un po\' di cenere o sposta la pentola sull\'angolo del fornello, perché non si formino grumi. Quando si è ristretta, tienila sul fuoco otto o dieci minuti, poi lasciala raffreddare.', 'focolare', 'stir', 600),
        $p('Ungi bene con burro freddo una forma scannellata. Metti sul fondo la conserva di frutta, poi uno strato di crema.', 'tavola', 'plate'),
        $p('Aggiungi uno strato di savoiardi intinti, metà nell\'alkermes e metà nel rosolio bianco, alternandoli. Non inzupparli troppo.', 'tavola', 'plate'),
        $p('Ripeti: altra crema, altri savoiardi intinti, fino a riempire lo stampo.', 'tavola', 'plate'),
        $p('D\'estate tieni lo stampo nel ghiaccio. Per sformarlo, immergilo un momento in acqua calda perché il burro si sciolga.', 'cantina', 'wait'),
    ]], 675);

$R(['slug' => 'crema', 'titolo' => 'Crema', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Una crema di latte, zucchero e tuorli, senza farina né amido. Va bene da sola, per i gelati di crema o per una zuppa inglese liquida.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['pentola', 'mestolo', 'setaccio'], 'tecniche' => ['cottura della crema'],
    'consigli' => "Se la crema impazzisce, passala dallo staccio. Dai il profumo poco prima di toglierla dal fuoco. Per una zuppa inglese liquida aggiungi, a crema fredda, fette di pan di Spagna o savoiardi appena bagnati nel rosolio. Per renderla più grata aggiungi canditi tagliati sottilissimi.",
    'frase_inizio' => 'Girare sempre, mai bollire.', 'frase_fine' => 'Liscia e profumata.',
    'colori' => ['#f7dd8a', '#fff1bd', '#d1a53e'],
    'ingredienti' => [
        $i('Latte', 1, 'litro', 'latte'), $i('Zucchero', 200, 'g', 'zucchero'), $i('Tuorli', 8, 'tuorli'), $i('Vaniglia', null, 'per profumo', 'vaniglia'),
    ],
    'passi' => [
        $p('Lavora i tuorli con lo zucchero. Versa il latte a poco per volta.', 'tavola', 'stir'),
        $p('Cuoci il composto, mescolando sempre in giro. Per fare prima puoi usare fuoco vivo, ma appena fuma abbassa il calore, perché non impazzisca. Se impazzisce, passala dallo staccio.', 'focolare', 'stir'),
        $p('La crema è cotta quando si attacca al mestolo. Dai il profumo di vaniglia poco prima di toglierla dal fuoco.', 'focolare', 'taste'),
    ]], 685);

$R(['slug' => 'latte-brule', 'titolo' => 'Latte brûlé', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 10, 'difficolta' => 3,
    'stagioni' => [],
    'descrizione' => "Un dolce di latte, uova e zucchero bruciato, cotto a bagnomaria in uno stampo e servito freddo. Il libro dice che basta per dieci persone.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['stampo ovale liscio', 'pentola', 'colino di latta', 'coltello sottile', 'steccolino'], 'tecniche' => ['bagnomaria', 'caramello'],
    'consigli' => "Lo stampo migliore è ovale, con un orlo largo un dito, perché l'acqua che bolle non schizzi dentro. In estate si può gelare con il ghiaccio prima di sformarlo.",
    'verifica' => $V(692, 'Il libro non dà il tempo di cottura a bagnomaria: si controlla con lo steccolino [DA VERIFICARE].'),
    'frase_inizio' => 'Latte, uova e zucchero scuro.', 'frase_fine' => 'Freddo e lucido sul vassoio.',
    'colori' => ['#d9a441', '#f4e2b0', '#6e3d17'],
    'ingredienti' => [
        $i('Latte', 1, 'litro', 'latte'), $i('Zucchero', 180, 'g', 'zucchero'), $i('Tuorli', 8, 'tuorli'), $i('Chiare d\'uovo', 2, 'chiare'),
        $i('Burro', null, 'per un foglio da mettere sopra', 'burro'),
    ],
    'passi' => [
        $p('Metti il latte al fuoco con 100 grammi di zucchero e fallo bollire per un\'ora intera. Poi toglilo dal fuoco e lascialo raffreddare.', 'focolare', 'stir', 3600),
        $p('In una pentola a parte sciogli gli 80 grammi di zucchero rimasti. Quando è ben liquido, versane nello stampo liscio quanto basta a coprire il fondo come un velo.', 'focolare', 'pour'),
        $p('Lo zucchero che resta in pentola tienilo al fuoco finché diventa nero. Fermalo con un ramaiolino d\'acqua: stride e si aggruma. Continua a girare per avere un liquido denso e scuro, poi mettilo da parte.', 'focolare', 'stir'),
        $p('Frulla le uova e mescola insieme il latte, le uova e lo zucchero bruciato. Assaggia se è dolce abbastanza, passa tutto da un colatoio di latta non troppo fitto e versalo nello stampo.', 'tavola', 'taste'),
        $p('Cuoci a bagnomaria con fuoco sopra. Quando la superficie comincia a colorarsi, metti sotto il coperchio un foglio unto di burro. Per la cottura infila uno steccolino: se esce pulito e asciutto, togli dal fuoco.', 'focolare', 'oven'),
        $p('Lascia raffreddare bene. Prima di versarlo sul vassoio, staccalo tutto intorno con un coltello sottile.', 'sala', 'plate'),
    ]], 692);

$R(['slug' => 'zabaione', 'titolo' => 'Zabaione', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 1,
    'stagioni' => [],
    'descrizione' => "Una crema calda di tuorli, zucchero e vino liquoroso, montata sul fuoco. Con il doppio della dose bastano otto persone.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['mestolo', 'frusta', 'cioccolatiera'], 'tecniche' => ['montare sul fuoco'],
    'consigli' => "Per uno zabaione più spiritoso aggiungi una cucchiaiata di rum. Una punta di cannella in polvere ci sta bene. Secondo il libro è meglio usare la cioccolatiera.",
    'frase_inizio' => 'Tre tuorli e un buon vino.', 'frase_fine' => 'Da mangiare subito, caldo.',
    'colori' => ['#f6cf54', '#fde9a1', '#c28a1c'],
    'ingredienti' => [
        $i('Tuorli', 3, 'tuorli'), $i('Zucchero in polvere', 30, 'g', 'zucchero'),
        $i('Vino di Cipro, Marsala o Madera', 1.5, 'decilitri', null, false, 'Pari a circa nove cucchiaiate.'),
        $i('Rum', 1, 'cucchiaiata', null, true), $i('Cannella in polvere', 1, 'cucchiaino', null, true),
    ],
    'passi' => [
        $p('Lavora con un mestolo i tuorli con lo zucchero, finché diventano quasi bianchi.', 'tavola', 'stir'),
        $p('Aggiungi il vino e mescola. Metti sul fuoco vivo, frullando sempre. Non farlo bollire, perché impazzirebbe: toglilo appena comincia ad alzarsi.', 'focolare', 'stir'),
    ]], 722);

$R(['slug' => 'ciarlotta', 'titolo' => 'Ciarlotta', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 8, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Un dolce in stampo fatto di pan di Spagna a fette, conserve di frutta e crema, inzuppato con uno sciroppo al limone. Basta per otto persone.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['stampo da budino', 'pentola'], 'tecniche' => ['crema', 'sciroppo'],
    'consigli' => "Si possono usare anche i savoiardi al posto del pan di Spagna. Dopo aver versato lo sciroppo, lascia riposare per diverse ore prima di sformare.",
    'frase_inizio' => 'Un dolce a strati con il limone.', 'frase_fine' => 'Sformato dopo qualche ora.',
    'colori' => ['#f0d38a', '#e9b4a0', '#fff3d1'],
    'ingredienti' => [
        $i('Latte (per la crema)', 2, 'decilitri', 'latte'), $i('Zucchero (per la crema)', 30, 'g', 'zucchero'), $i('Farina (per la crema)', 0.5, 'cucchiaiata', 'farina'),
        $i('Uovo (per la crema)', 1, 'uova', 'uova'), $i('Scorza di limone (per la crema)', null, 'per profumo', 'limone'),
        $i('Acqua (per lo sciroppo)', 2, 'decilitri', 'acqua'), $i('Zucchero (per lo sciroppo)', 50, 'g', 'zucchero'), $i('Limone', 1, 'limone', 'limone'),
        $i('Pan di Spagna', 300, 'g'), $i('Conserve di frutta', null, 'q.b.'),
    ],
    'passi' => [
        $p('Prepara la crema con latte, zucchero, farina, uovo e scorza di limone.', 'focolare', 'stir', null, '[DA VERIFICARE] il libro non spiega come si cuoce questa crema: probabilmente come la crema pasticcera.'),
        $p('Fai lo sciroppo: fai bollire lo zucchero nell\'acqua per dieci minuti. Quando è freddo, strizzaci dentro un limone.', 'focolare', 'stir', 600),
        $p('Taglia a fette 300 grammi di pan di Spagna. Con le fette, le conserve di frutta e la crema riempi uno stampo da budino ben lavorato.', 'tavola', 'plate'),
        $p('Per ultimo versa lo sciroppo sopra, per inzuppare il pan di Spagna. Dopo diverse ore sforma e servi.', 'sala', 'pour'),
    ]], 700);

$R(['slug' => 'gelato-di-limone', 'titolo' => 'Gelato di limone', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 6, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Un gelato semplice fatto con uno sciroppo di acqua e zucchero e il succo di tre limoni. Basta per sei persone.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['pentola', 'sorbettiera', 'colino'], 'tecniche' => ['sciroppo', 'gelatiera'],
    'consigli' => "Se puoi, usa limoni di giardino: hanno un gusto più grato e più profumo di quelli forestieri, che spesso sanno di ribollito.",
    'frase_inizio' => 'Dolce e fresco, con il limone.', 'frase_fine' => 'Un sorbetto per l\'estate.',
    'colori' => ['#f6e66b', '#fffbd1', '#a8bf4a'],
    'ingredienti' => [
        $i('Zucchero bianco fine', 300, 'g', 'zucchero'), $i('Acqua', 0.5, 'litro', 'acqua'), $i('Limoni', 3, 'limoni', 'limone'),
        $i('Scorza di limone', null, 'qualche pezzetto', 'limone'),
    ],
    'passi' => [
        $p('Fai bollire lo zucchero nell\'acqua con qualche pezzetto di scorza di limone, a pentola scoperta, per 10 minuti.', 'focolare', 'stir', 600),
        $p('Quando lo sciroppo è freddo, spremici dentro i limoni uno alla volta, assaggiando per regolarti con l\'agro.', 'tavola', 'taste'),
        $p('Passa il composto e versalo nella sorbettiera.', 'tavola', 'pour'),
    ]], 754);

/* ===== Crostate e conserve */
$R(['slug' => 'crostate', 'titolo' => 'Crostate', 'categoria' => 'dolci',
    'classificazione' => 'tradizionale', 'porzioni' => 6, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Torte con la base di pasta frolla e il ripieno di conserva di frutta o di crema, coperte da strisce di pasta incrociate.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['matterello liscio', 'matterello rigato', 'teglia'], 'tecniche' => ['stendere la pasta', 'intrecciare'],
    'consigli' => "La crostata migliora dopo un giorno o due. Dai alla pasta frolla un profumo di scorza di limone o di acqua di fior d'arancio.",
    'verifica' => $V(616, 'Il libro non dà temperatura né tempo di cottura [DA VERIFICARE].'),
    'frase_inizio' => 'Pasta frolla e marmellata.', 'frase_fine' => 'Meglio ancora dopo un giorno.',
    'colori' => ['#d9a05b', '#c0392b', '#f4dcae'],
    'ingredienti' => [
        $i('Pasta frolla', null, 'dose intera della ricetta B, o metà della ricetta A (vedi Pasta frolla)', null, false, 'Con un uovo intero e un tuorlo. Il libro consiglia la ricetta C.'),
        $i('Conserva di frutta oppure crema', null, 'q.b.'), $i('Uovo', null, 'un po\' per dorare', 'uova'),
        $i('Burro', null, 'per la teglia', 'burro'), $i('Scorza di limone o acqua di fior d\'arancio', null, 'per profumare la pasta', 'limone'),
    ],
    'passi' => [
        $p('Prepara la pasta frolla. Frulla a parte l\'uovo intero e il tuorlo prima di metterli nella pasta, tenendo da parte un po\' di uovo per dorare.', 'tavola', 'knead'),
        $p('Stendi con il matterello liscio metà della pasta in una sfoglia rotonda, spessa circa come uno scudo, e mettila in una teglia unta con burro.', 'tavola', 'roll'),
        $p('Distendi sopra la conserva, o la crema, o tutte e due ma separate. Se la conserva è troppo soda, ammorbidiscila al fuoco con qualche cucchiaiata d\'acqua.', 'tavola', 'plate'),
        $p('Con la pasta rimasta e il matterello rigato fai strisce larghe un dito scarso. Mettile sopra a uguale distanza e incrociale, come un mandorlato. Copri le estremità con un cerchio di pasta all\'ingiro, inumidito con acqua per attaccarlo.', 'tavola', 'shape'),
        $p('Dora la superficie con l\'uovo tenuto da parte e cuoci la crostata al forno.', 'forno', 'oven'),
    ]], 616);

$R(['slug' => 'cotognata', 'titolo' => 'Cotognata', 'categoria' => 'conserve',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Una marmellata densa di mele cotogne e zucchero, asciugata al sole e tagliata in tavolette. In vasi può servire anche come conserva.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['pentola', 'setaccio', 'asse', 'stampini di latta', 'pennello'], 'tecniche' => ['bollitura', 'essiccare al sole'],
    'consigli' => "Messa in vasi, resta più bianca della conserva del libro al numero 741, ma con meno profumo. Tieni la cotognata al sole coperta con un velo, perché mosche e vespe ne sono ghiotte. Crostarla va fatto in una giornata non umida.",
    'frase_inizio' => 'Un dolce dorato per l\'autunno.', 'frase_fine' => 'Tavolette da conservare.',
    'colori' => ['#e7b64a', '#f7e0a0', '#a8741e'],
    'ingredienti' => [
        $i('Mele cotogne', 3000, 'g'), $i('Zucchero bianco fine', 2000, 'g', 'zucchero'),
        $i('Zucchero bianco (per crostare)', 100, 'g', 'zucchero', true), $i('Acqua (per crostare)', 2, 'cucchiaiate', 'acqua', true),
    ],
    'passi' => [
        $p('Metti le mele al fuoco coperte d\'acqua. Quando cominciano a screpolarsi, levale, sbucciale e grattale per togliere tutta la polpa, che poi passi dallo staccio.', 'focolare', 'stir'),
        $p('Rimetti la polpa al fuoco con lo zucchero e rimestala sempre, perché non si attacchi. Bastano sette od otto minuti di bollitura: se presa con il mestolo comincia a cadere a stracci, levala.', 'focolare', 'stir'),
        $p('Distendila su un\'asse, alta poco più di uno scudo, e asciugala al sole coperta con un velo.', 'orto', 'wait'),
        $p('Quando è asciutta di sopra, tagliala in tavolette, come quelle di cioccolato. Passa un coltello sotto per staccarla dall\'asse e rivoltala. Puoi anche usare stampini di latta e asciugarla allo stesso modo.', 'tavola', 'cut'),
        $p('Se vuoi crostarla, fai sciogliere 100 grammi di zucchero con due cucchiaiate d\'acqua e falli bollire fino al filo. Spalma ogni pezzo con un pennello, prima da una parte e sugli orli, poi dall\'altra, quando lo zucchero è asciutto. Se durante il lavoro lo zucchero si rapprende, rimettilo al fuoco con un altro goccio d\'acqua e fallo bollire di nuovo.', 'focolare', 'sprinkle'),
    ]], 623);

$R(['slug' => 'composta-di-cotogne', 'titolo' => 'Composta di cotogne', 'categoria' => 'conserve',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 1,
    'stagioni' => [],
    'descrizione' => "Spicchi di mela cotogna cotti con zucchero e acqua, in uno sciroppo da servire freddo.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['pentola con coperchio', 'vaso'], 'tecniche' => ['bollitura'],
    'consigli' => '',
    'frase_inizio' => 'Cotogne a spicchi, cotte piano.', 'frase_fine' => 'Da servire ben fredda.',
    'colori' => ['#efc766', '#f9e6a8', '#b07d22'],
    'ingredienti' => [
        $i('Mele cotogne', 500, 'g'), $i('Acqua', 1.5, 'bicchieri', 'acqua'), $i('Zucchero fine', 180, 'g', 'zucchero'),
    ],
    'passi' => [
        $p('Sbuccia le mele cotogne e tagliale a spicchi non troppo grossi. Togli la parte di mezzo che faceva parte del torsolo.', 'tavola', 'cut'),
        $p('Metti 500 grammi di spicchi al fuoco con un bicchiere e mezzo d\'acqua. Dopo un quarto d\'ora di bollitura a pentola coperta aggiungi 180 grammi di zucchero.', 'focolare', 'stir', 900),
        $p('Appena sono cotte, levale asciutte e mettile nel vaso da portare in tavola. Fai restringere il succo rimasto fino a farne uno sciroppo e versalo sulle cotogne.', 'focolare', 'pour'),
        $p('Servile fredde.', 'sala', 'plate'),
    ]], 711);

$R(['slug' => 'conserva-di-pomodoro-senza-sale', 'titolo' => 'Conserva di pomodoro senza sale', 'categoria' => 'conserve',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 3,
    'stagioni' => [],
    'descrizione' => "La conserva di pomodoro come la fa Artusi: pomodori cotti, passati, ristretti e imbottigliati, poi scaldati nelle bottiglie.",
    'storia' => 'Artusi dice che il pomodoro, se fosse più raro, costerebbe quanto i tartufi, e che questo è il metodo che segue da molti anni.', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['caldaia di rame non stagnata', 'sacco a spina', 'setaccio', 'bottiglie con tappi di sughero', 'spago', 'fieno o stracci'], 'tecniche' => ['conservare in bottiglia', 'bollitura delle bottiglie'],
    'consigli' => "Le bottiglie piccole sono meglio, da consumare presto: aperte durano anche 12 o 13 giorni. Se la conserva fermenta e le bottiglie scoppiano, vuol dire che è rimasta troppa acqua per poca cottura.",
    'verifica' => $V(732, 'Il libro cita un conservante, l\'acido salicilico, che oggi non va usato, e usa una caldaia di rame: la sicurezza di questo metodo di conservazione casalinga va controllata prima di pubblicare la scheda [DA VERIFICARE].'),
    'frase_inizio' => 'Pomodori piccoli e di campo.', 'frase_fine' => 'Bottiglie in cantina.',
    'colori' => ['#c0392b', '#e8735a', '#6e1f14'],
    'ingredienti' => [
        $i('Pomodori di campo, piccoli', null, 'q.b.', null, false, 'Meglio quelli di campo: quelli d\'orto sono più acquosi.'),
    ],
    'passi' => [
        $p('Stiaccia i pomodori all\'ingrosso e mettili al fuoco di legna in una caldaia di rame non stagnata.', 'focolare', 'stir'),
        $p('Quando sono cotti e disfatti, versali in un sacco a spina ben fitto, tenuto sospeso, perché perdano l\'acqua. Poi passali per staccio per toglierne semi e bucce, strizzandoli bene.', 'tavola', 'stir'),
        $p('Lava con cura la caldaia e rimetti la polpa al fuoco per restringerla. Per capire il punto giusto, versa qualche goccia in un piatto: se non scorre e non lascia acqua intorno, è pronta.', 'focolare', 'taste'),
        $p('Imbottiglia la conserva. Un\'altra prova: deve scendere con difficoltà dall\'imbuto.', 'tavola', 'pour'),
        $p('Tura le bottiglie con tappi di sughero messi a mano e legali con lo spago, lasciando un po\' d\'aria fra il tappo e il liquido.', 'tavola', 'shape'),
        $p('Metti le bottiglie in una caldaia, strette fra loro con fieno o stracci, e versa acqua fino al collo. Fai fuoco sotto: quando i tappi danno cenno di alzarsi, spegni.', 'focolare', 'water'),
        $p('Levale quando l\'acqua è fredda, o anche prima, e premi con un dito i tappi smossi. Conserva le bottiglie in cantina.', 'cantina', 'wait'),
    ]], 732);

$R(['slug' => 'sapa', 'titolo' => 'Sapa', 'categoria' => 'conserve',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Uno sciroppo d'uva, fatto bollendo a lungo il mosto. In cucina serve per diversi piatti.",
    'storia' => 'Artusi scrive che i bambini la gradiscono sempre: d\'inverno, con la neve fresca, ne fanno dei sorbetti.', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['canovaccio', 'pentola', 'bottiglie'], 'tecniche' => ['bollitura lunga'],
    'consigli' => '',
    'verifica' => $V(731, 'Il libro non dà le quantità di uva né la durata precisa della bollitura, che dice «molte ore» [DA VERIFICARE].'),
    'frase_inizio' => 'Uva matura, tanta pazienza.', 'frase_fine' => 'Sciroppo d\'uva per i bambini.',
    'colori' => ['#6b3a5b', '#a8648f', '#2e1a2a'],
    'ingredienti' => [
        $i('Uva bianca, di vigna, ben matura', null, 'q.b.'),
    ],
    'passi' => [
        $p('Ammosta l\'uva bianca, di vigna e ben matura. Lasciala fermentare per circa ventiquattr\'ore.', 'cantina', 'wait'),
        $p('Estrai il mosto e passalo da un canovaccio.', 'tavola', 'pour'),
        $p('Metti il mosto al fuoco e fallo bollire per molte ore, fino alla consistenza di uno sciroppo.', 'focolare', 'stir'),
        $p('Conserva lo sciroppo in bottiglie.', 'cantina', 'pour'),
    ]], 731);

$R(['slug' => 'conserva-di-aranci', 'titolo' => 'Conserva di aranci', 'categoria' => 'conserve',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 3,
    'stagioni' => [],
    'descrizione' => "Una conserva di aranci a filetti, cotta con zucchero e un po' di limone e profumata al rum.",
    'storia' => 'Artusi aggiunge che questa conserva fa bene allo stomaco.', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['forchetta', 'casseruola', 'piatto', 'vasi'], 'tecniche' => ['bollitura', 'prova della goccia'],
    'consigli' => "Dopo aver messo lo zucchero, rimesta finché il liquido riprende il forte bollore, altrimenti lo zucchero cade sul fondo e può attaccarsi. Del limone si può fare anche a meno. Il limone deve essere di giardino.",
    'frase_inizio' => 'Aranci tre giorni a bagno.', 'frase_fine' => 'Nei vasi, per tutto l\'anno.',
    'colori' => ['#e8892b', '#f6c06b', '#9c4a0f'],
    'ingredienti' => [
        $i('Aranci', 12, 'aranci'), $i('Limone di giardino', 1, 'limone', 'limone', true),
        $i('Zucchero bianco fine', null, 'quanto il peso degli aranci', 'zucchero'), $i('Acqua', null, 'metà del peso degli aranci', 'acqua'),
        $i('Rum genuino', 4, 'cucchiaiate'),
    ],
    'passi' => [
        $p('Con le punte di una forchetta bucherella tutta la scorza degli aranci. Tienili a bagno per tre giorni, cambiando l\'acqua sera e mattina.', 'tavola', 'water'),
        $p('Il quarto giorno taglia gli aranci a metà e ogni metà a filetti grossi circa mezzo centimetro, buttando i semi. Pesali e solo allora calcola zucchero e acqua.', 'tavola', 'cut'),
        $p('Metti gli aranci al fuoco con la sola acqua. Dopo dieci minuti di bollitura aggiungi il limone tagliato come gli aranci.', 'focolare', 'stir', 600),
        $p('Subito dopo versa lo zucchero e rimesta di continuo, finché il liquido riprende il forte bollore.', 'focolare', 'stir'),
        $p('Per il punto di cottura versa qualche goccia su un piatto e soffiaci sopra: se stenta a scorrere, levala subito dal fuoco.', 'focolare', 'taste'),
        $p('Aspetta che sia tiepida, aggiungi il rum e versala nei vasi.', 'tavola', 'pour'),
    ]], 743);

/* ===== Liquori */
$R(['slug' => 'rosolio-di-cedro', 'titolo' => 'Rosolio di cedro', 'categoria' => 'bevande',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Un liquore dolce fatto con zucchero sciolto in acqua, spirito e la scorza grattata di limoni di giardino.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['fiasco', 'pannolino bagnato', 'imbuto', 'carta o cotone'], 'tecniche' => ['infusione', 'filtrare'],
    'consigli' => "Il libro dice di usare acqua piovana o di fonte e limoni di giardino un po' verdognoli. D'inverno tieni l'infuso in un luogo riparato dal freddo.",
    'verifica' => $V(747, 'Lo spirito è detto solo «forte»: la gradazione non è data [DA VERIFICARE].'),
    'frase_inizio' => 'Un liquore che chiede pazienza.', 'frase_fine' => 'Limpido e profumato.',
    'colori' => ['#e6e08a', '#f6f2c0', '#9aa63a'],
    'ingredienti' => [
        $i('Zucchero bianco fine in polvere', 800, 'g', 'zucchero'), $i('Acqua piovana o di fonte', 1, 'litro', 'acqua'),
        $i('Spirito forte', 8, 'decilitri'), $i('Limoni di giardino, un po\' verdognoli', 3, 'limoni', 'limone'),
    ],
    'passi' => [
        $p('Versa lo zucchero nell\'acqua e agitalo ogni giorno finché è sciolto.', 'cantina', 'stir'),
        $p('Intanto gratta la scorza dei limoni e tienila in infusione in due decilitri di spirito per otto giorni, rimescolandola spesso per tre o quattro giorni.', 'cantina', 'wait'),
        $p('Dopo otto giorni passa l\'infuso da un pannolino bagnato e strizzalo bene. Mescola l\'estratto con gli altri sei decilitri di spirito e lascialo riposare per ventiquattr\'ore.', 'tavola', 'stir'),
        $p('Il giorno dopo mescola tutto insieme e versa il liquido in un fiasco, che scuoti ogni tanto.', 'cantina', 'pour'),
        $p('Dopo quindici giorni passalo per carta oppure più volte per cotone, messo in fondo all\'imbuto. Infila nel cotone uno stecco di scopa a più rami, perché il liquido passi.', 'tavola', 'pour'),
    ]], 747);

$R(['slug' => 'nocino', 'titolo' => 'Nocino', 'categoria' => 'bevande',
    'classificazione' => 'tradizionale', 'porzioni' => 4, 'difficolta' => 2,
    'stagioni' => [],
    'descrizione' => "Un liquore di noci ancora verdi, da fare verso la metà di giugno. Ha un sapore gradevole e, dice il libro, fa bene allo stomaco e rinvigorisce.",
    'storia' => '', 'origine' => 'Italia',
    'temperature' => [], 'utensili' => ['damigiana o fiasco da 4 o 5 litri', 'pannolino', 'cotone o carta'], 'tecniche' => ['infusione', 'filtrare'],
    'consigli' => "Assaggia il nocino qualche giorno prima di colarlo: se ti sembra troppo spiritoso puoi aggiungere un bicchiere d'acqua.",
    'frase_inizio' => 'Noci verdi a metà giugno.', 'frase_fine' => 'Un liquore scuro e profumato.',
    'colori' => ['#3f2a1a', '#6b4a2b', '#a68a5a'],
    'ingredienti' => [
        $i('Noci con il mallo', 30, 'noci'), $i('Spirito', 1.5, 'litri'), $i('Zucchero in polvere', 750, 'g', 'zucchero'),
        $i('Cannella regina tritata', 2, 'g'), $i('Chiodi di garofano interi', 10, 'chiodi'), $i('Acqua', 4, 'decilitri', 'acqua'),
        $i('Corteccia di limone di giardino', 1, 'limone', 'limone', false, 'A pezzetti.'),
    ],
    'passi' => [
        $p('Taglia le noci in quattro spicchi e mettile in infusione, con tutti gli altri ingredienti, in una damigiana o in un fiasco da quattro o cinque litri.', 'tavola', 'cut'),
        $p('Chiudi bene e tieni il vaso per quaranta giorni in un luogo caldo, scuotendolo ogni tanto.', 'cantina', 'wait'),
        $p('Cola il liquore da un pannolino. Per averlo ben chiaro, passalo per cotone o per carta. Qualche giorno prima assaggialo: se è troppo spiritoso, aggiungi un bicchiere d\'acqua.', 'tavola', 'taste'),
    ]], 750);

return $S;
