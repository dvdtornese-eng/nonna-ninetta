extends Node
## I segnali che attraversano le parti del gioco. Chi fa una cosa la annuncia qui; chi serve ascolta.
## I valori che cambiano a ogni fotogramma non passano da qui: si leggono da `Ambiente` e da `Gioco`.

# --- mondo
signal fase_cambiata(fase: StringName)  ## alba, giorno, tramonto, notte
signal ambiente_cambiato()  ## stagione, tempo o festa
signal pacco_pronto(nome: StringName)
signal tutto_pronto()  ## è arrivata anche l'ultima parte (casa, animali, piante)
signal mondo_pronto()  ## la masseria si vede: si può togliere la schermata d'attesa

# --- nonna
signal stato_nonna(da: StringName, a: StringName)
signal nonna_partita(luogo: StringName)
signal nonna_arrivata(luogo: StringName)
signal dentro_fuori(dentro: bool)
signal passo_nonna(posizione: Vector3, dentro: bool)  ## un piede tocca terra
signal gesto(nome: StringName, posizione: Vector3)  ## momenti di una clip: farina, secchio_acqua, taglio, versa…
signal nonna_toccata()

# --- fumetto e voce
signal battuta(testo: String, indice: int, totale: int)  ## una pagina del fumetto comincia
signal discorso(testo: String)  ## il testo intero, per la voce
signal discorso_finito()
signal pensa(testo: String)  ## la nonna sta cercando la risposta

# --- interfaccia
signal vista_cambiata(vista: StringName, slug: String)
signal pannello_cambiato(rettangolo: Rect2, stato: StringName)
signal avviso(testo: String)

# --- cucina
signal passo_ricetta(slug: String, indice: int, passo: Dictionary)
signal ricetta_finita(slug: String)
signal timer_finito(slug: String)
