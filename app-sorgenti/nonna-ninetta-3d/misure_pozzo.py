"""Le misure del pozzo (metri; le quote partono dallo zero del mondo, che è al pozzo).

Le usano pozzo.py, che lo modella, e animazioni/scene_pozzo.py, che ci fa lavorare la nonna: la corda, il secchio,
il gancio e le mani combaciano solo se i numeri sono gli stessi. Chi cambia qui rilancia tutti e due.
"""
Z0 = 0.30            # terra sotto il pozzo (il terreno qui sta fra 29 e 36 cm)
ZB = Z0 + 0.11       # piano del basamento: è dove sta in piedi la nonna
RB = 1.25            # raggio del basamento
FV = 0.8             # la vera è il profilo di prima stretto all'80 %: con 90 cm di bocca le braccia della nonna
                     # (corte, 55 cm dalla spalla al palmo) non arrivavano al secchio appeso al centro
RI = 0.36            # raggio della canna (bocca di 72 cm)
ZC = ZB + 0.84       # piano della cimasa
R_PIANO = 0.62 * FV  # fin dove la cimasa è piana (da RI + 2 cm a qui): ci si posa il secchio
R_FUORI = 0.668 * FV # sporgenza massima della cimasa
RA = 0.57            # raggio dell'arco in ferro (i montanti stanno appena fuori dalla cimasa)
ZM = ZC + 0.76       # dove i montanti diventano arco
ZA = ZM + RA         # sommità dell'arco
ZW = ZB - 0.55       # pelo dell'acqua nella canna
ZR = ZA - 0.37       # asse della carrucola
RR = 0.105           # raggio della ruota
R_GOLA = RR - 0.022  # fondo della gola
R_CORDA = 0.009      # raggio della corda
# la ruota sta nel piano dell'arco (asse verso chi tira): la corda scende a sinistra e a destra del centro,
# a R_GOLA + R_CORDA dall'asse. Il secchio pende alla destra della nonna, lei tira il capo di sinistra.

# il secchio di rame (dal profilo PROF_S di pozzo.py)
S_FONDO = 0.089      # raggio allo spigolo del fondo: è lì che fa perno quando lo si inclina sull'orlo
S_BORDO = 0.115      # raggio del bordo arrotolato
S_ALTO = 0.229       # altezza del bordo
S_MANICO = 0.212     # altezza dell'asse delle orecchie (dove gira il manico)
S_ARCO = 0.14        # quanto sale il manico sopra le orecchie: in cima è legata la corda
