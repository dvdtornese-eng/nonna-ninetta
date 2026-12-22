extends Node
## Dove trovare le parti del gioco. Ognuna si iscrive da sé quando entra in scena; chi la usa controlla che ci sia,
## perché la masseria arriva dopo l'interfaccia (e senza scheda grafica non arriva affatto).

var nonna: Nonna
var camera: CameraNonna
var fuori: Node3D  ## tutto ciò che sta all'aperto; invisibile quando la nonna è in casa
var dentro: Node3D  ## gli interni, a Quote.INTERNI_Y
var interfaccia: Control
var in_cucina := false  ## si sta seguendo una ricetta: la nonna va dove dice il passo
