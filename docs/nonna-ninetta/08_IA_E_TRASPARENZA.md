# 08 · IA e trasparenza

## Come risponde la nonna (`chiedi.php`)

1. Il server costruisce il contesto con `nn_contesto_ia(slug, domanda)`: la ricetta aperta (se c'è) e le schede
   pubblicate che c'entrano con la domanda. Il contesto che arriva dal browser è limitato a 300 caratteri e
   non può aggiungere ricette.
2. Le istruzioni dicono di usare **solo** il ricettario verificato, di non inventare ricette, origini o date,
   di dire chiaramente quando una cosa manca e, se qualcuno lo chiede, di dire onestamente che le risposte
   sono scritte da un'IA.
3. Nel gioco ogni risposta dell'IA porta l'etichetta "risposta scritta dall'IA" (D-05).

Tolte dalle vecchie istruzioni: "Tifi per il Lecce" e "Non dire mai di essere un'intelligenza artificiale".

## Quando l'IA non c'è

Senza chiave, dal link pubblico, senza rete o con la quota finita, il gioco risponde da solo cercando nel
ricettario (nome, ingredienti, festa, stagione). Se non trova nulla, lo dice.

## Limiti e consumi

6 domande al minuto e 80 al giorno per persona (`eventi_limite`, chiave `nonna:<utente>`), consumo
registrato come per l'assistente del portale.

## Da verificare fuori dal codice ⚖️

- Testo dell'avviso secondo l'AI Act, art. 50 (chi parla con un sistema di IA deve saperlo). [DA VERIFICARE legale]
- Piano gratuito di Gemini: Google può usare le domande per migliorare i modelli. Per un sito pubblico serve
  il piano a pagamento o un avviso chiaro. [DA VERIFICARE]
