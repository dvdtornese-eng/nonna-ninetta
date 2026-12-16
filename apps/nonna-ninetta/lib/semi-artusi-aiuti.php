<?php
/**
 * Aiuti comuni ai tre lotti di ricette tratte da Artusi (lib/semi-artusi-primi.php, -secondi.php, -dolci.php).
 *
 * Fonte unica: «La scienza in cucina e l'arte di mangiar bene», 25ª edizione (Firenze, 1922), 790 ricette, testo digitale
 * di Project Gutenberg (ebook 59047). L'autore è morto nel 1911: il libro è di pubblico dominio. Ogni scheda ha il suo
 * numero di ricetta nel libro. Ingredienti e procedimento sono riscritti con parole nostre; le dosi sono quelle del libro.
 * Dove il libro non dà una quantità, il campo resta vuoto. Nessuna storia o leggenda aggiunta.
 *
 * STATO: tutte le ricette entrano in «revisione», quindi restano nascoste finché la redazione non le approva.
 * Classificazione: «tradizionale» per tutte, perché il libro le presenta come piatti della tradizione italiana.
 * Nessun territorio: il gioco mappa solo la Puglia e queste ricette non sono pugliesi (si legge solo il nome della città
 * quando il titolo la nomina, nel campo «origine»).
 */
declare(strict_types=1);

return [
    'fonte' => [
        'chiave' => 'artusi-1922', 'tipo' => 'libro',
        'titolo' => 'La scienza in cucina e l\'arte di mangiar bene (25ª edizione, 1922)',
        'autore' => 'Pellegrino Artusi',
        'ente' => 'Testo digitale: Project Gutenberg, ebook n. 59047',
        'url' => 'https://www.gutenberg.org/ebooks/59047', 'riferimento' => '', 'consultata' => '2026-12-16',
        'note' => 'Prima edizione del 1891; questa è la 25ª, con 790 ricette. Autore morto nel 1911, libro di pubblico dominio. '
            . 'La nota sui diritti del frontespizio della 25ª edizione va confermata [DA VERIFICARE].',
    ],
    // $i(nome, quantità, unità, slug, facoltativo, nota): un ingrediente. Lo slug è facoltativo: senza, vale il nome.
    'i' => fn (string $nome, $q = null, string $u = '', ?string $slug = null, bool $fac = false, string $nota = '') =>
        array_filter(['slug' => $slug, 'nome' => $nome, 'quantita' => $q, 'unita' => $u, 'facoltativo' => $fac ?: null, 'nota' => $nota ?: null], fn ($v) => $v !== null),
    // $p(testo, luogo, azione, timer in secondi, nota): un passo del procedimento.
    'p' => fn (string $testo, string $luogo, string $azione, ?int $timer = null, string $nota = '') =>
        array_filter(['testo' => $testo, 'luogo' => $luogo, 'azione' => $azione, 'timer' => $timer, 'nota' => $nota ?: null], fn ($v) => $v !== null),
    // $ricetta(scheda, numero nel libro): completa la scheda con i campi comuni a tutto il lotto.
    // Ciò che la scheda scrive da sé vince sui valori predefiniti.
    'ricetta' => function (array $r, int $n): array {
        return $r + [
            'verifica' => 'Fonte: Artusi, La scienza in cucina (25ª ed., 1922), ricetta n. ' . $n . ', dal testo digitale Project Gutenberg '
                . '(ebook 59047), letto il 16/12/2026. Testo riscritto, dosi del libro. Porzioni provvisorie se il libro non le dà. '
                . 'Revisione della redazione da fare.',
            'stato' => 'revisione', 'unita_porzioni' => 'persone', 'territori' => [],
            'fonti' => [['chiave' => 'artusi-1922', 'supporta' => 'Ricetta n. ' . $n . ' del libro: ingredienti, dosi e procedimento, riscritti con parole nostre.']],
        ];
    },
];
