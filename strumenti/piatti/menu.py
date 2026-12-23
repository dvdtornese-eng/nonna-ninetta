"""Le 85 illustrazioni: per ogni ricetta la tavola, la stoviglia, gli ingredienti e due righe di testo."""
from kit import (TAU, PI, rnd, U, mat, metti, bozzo, lastra, ovale, toro, tubo, nastro, tornio, scatola, tavola, piatto,
                 fondina, coccio, ciotola, teglia, carta, tagliere, vetro, barattolo, coppetta, BLU, nel_cerchio)
from cibi import *  # noqa: F401,F403
from dolci import *  # noqa: F401,F403
import math
from mathutils import Vector

PIATTI = {}


def ricetta(slug, didascalia, alt, tav, **scatto):
    def reg(f):
        PIATTI[slug] = (didascalia, alt, tav, f, scatto)
        return f
    return reg


# colori ricorrenti
ROSSO = dict(colore='#c2341a', c2='#94200d')
ARANCIO = '#e0852a'


def pane_accanto(x=1.75, y=0.85, ang=0.5):
    fetta_pane(x, y, 0.0, ang, 0.95)
    fetta_pane(x + 0.1, y - 0.12, 0.15, ang + 0.5, 0.85)


def odori(x=-1.75, y=0.95):
    aglio(x, y, 0.0, 0.85)
    basilico(x + 0.15, y - 0.55, 0.01, 3, 0.9)


def limoni(x=1.75, y=0.85):
    limone(x, y, 0.0, 'meta', 0.95)
    limone(x - 0.05, y - 0.65, 0.01, 'fetta', 0.85)


def peperoni_accanto(x=-1.75, y=0.8):
    peperoncino(x, y, 0.0, 0.4)
    peperoncino(x + 0.1, y - 0.3, 0.0, -0.5, 0.85)


# ------------------------------------------------------------ primi
def nido(z, colore='#eccb72', spess=0.024, piatto_=1.0, n=95, R=0.86, h=0.42):
    fili(n, R, h, z, colore, spess=spess, piatto=piatto_)


@ricetta('spaghetti-colle-acciughe', 'Spaghetti con le acciughe e un poco di pomodoro.', 'Piatto di spaghetti con filetti di acciuga', 'tovaglia-blu')
def _():
    z, R = piatto()
    nido(z, '#eac46a')
    salsa(0.42, z + 0.36, '#c4451c', '#9e2d10', h=0.06, pezzi=16)
    acciughe([(U(-0.5, 0.5), U(-0.4, 0.4), z + 0.52, U(0, 3)) for _ in range(6)])
    trito(60, 0.6, z + 0.45, h=0.05)
    pane_accanto()
    aglio(-1.75, 0.9, 0, 0.85)


@ricetta('spaghetti-sprusciani', 'Spaghetti con le verdure spontanee e pomodorini.', 'Piatto di spaghetti con foglie verdi e pomodorini', 'tovaglia-verde')
def _():
    z, R = piatto()
    nido(z)
    foglie(34, 0.68, z + 0.3, L=0.36, W=0.075, h=0.16)
    pomodorini(9, 0.7, z + 0.34, h=0.14, r=0.13)
    odori()
    pane_accanto()


@ricetta('linguine-frutti-di-mare-gallipolina', 'Linguine con vongole e noci di mare al pomodoro.', 'Piatto di linguine con vongole aperte e prezzemolo', 'tovaglia-blu')
def _():
    z, R = piatto()
    nido(z, spess=0.028, piatto_=0.45, n=90)
    salsa(0.4, z + 0.3, '#cf4a20', '#a83312', h=0.05, pezzi=14)
    vongole(11, 0.85, z + 0.27, h=0.14)
    vongole(5, 0.65, z + 0.3, h=0.14, colore='#a9764f', c2='#5f3b24', taglia=1.15)
    trito(120, 0.8, z + 0.42, h=0.1)
    limoni()


@ricetta('vermicelli-sugo-granchi', 'Vermicelli al sugo di pomodoro con i granchi.', 'Piatto di vermicelli rossi di sugo con due granchi', 'tovaglia-ocra')
def _():
    z, R = piatto()
    nido(z, '#e8a548', spess=0.017, n=150)
    salsa(0.62, z + 0.3, h=0.08, pezzi=26, **ROSSO)
    granchio(-0.3, 0.12, z + 0.42, 0.5, 0.85)
    granchio(0.38, -0.2, z + 0.36, 2.4, 0.7)
    trito(70, 0.7, z + 0.45, h=0.05)
    odori()


@ricetta('tagliatelle-verdi', 'Tagliatelle verdi agli spinaci con burro e parmigiano.', 'Piatto di tagliatelle verdi con parmigiano grattugiato', 'legno')
def _():
    z, R = piatto()
    nastri(80, 0.82, 0.42, z, '#8fae3c', '#6f9129', w=0.11, lungo=(4, 7))
    scaglie(260, 0.55, z + 0.3, '#f6e8b4', h=0.2, sottili=False)
    basilico(0.05, 0.0, z + 0.55, 3, 0.8)
    posata(1.85, -0.1, 0, 1.45)


@ricetta('tria-ragu-seppia', 'Tria lessata e fritta col ragù di seppia.', 'Piatto di tagliatelle di semola con nastri fritti e seppia', 'tovaglia-blu')
def _():
    z, R = piatto()
    nastri(52, 0.82, 0.3, z, '#eccf86', w=0.12)
    salsa(0.55, z + 0.22, '#c24a1c', '#96300f', h=0.09, pezzi=18)
    anelli_seppia(12, 0.62, z + 0.28, h=0.1)
    nastri(14, 0.55, 0.12, z + 0.36, '#dc9a30', '#a8650f', w=0.12, lungo=(3, 4), fritte=True)
    trito(80, 0.6, z + 0.45, h=0.08)
    limoni()


@ricetta('orecchiette-orzo-asparagi', "Orecchiette d'orzo con asparagi, pomodorini e marzotica.", 'Piatto di orecchiette scure con asparagi e scaglie di ricotta salata', 'tovaglia-verde')
def _():
    z, R = piatto()
    orecchiette(75, 0.85, 0.36, z, '#c79c64', '#a67c45')
    asparagi(14, z + 0.13, 0.72, 0.26)
    pomodorini(8, 0.68, z + 0.16, h=0.24, r=0.12)
    scaglie(60, 0.6, z + 0.36, '#fbf6e6', h=0.14)
    odori()


@ricetta('orecchiette-polpo-sponzali', 'Orecchiette scure col polpo, sponzali e pomodorini.', 'Piatto di orecchiette con pezzi di polpo e pomodorini', 'pietra')
def _():
    z, R = piatto()
    orecchiette(75, 0.85, 0.34, z, '#b98d5a', '#946a38')
    tentacoli(5, 0.8, z + 0.36, L=1.05, r=0.115, colore='#b8485a', ventre='#f0c0b0')
    pomodorini(9, 0.7, z + 0.22, h=0.18, r=0.12)
    rondelle(12, 0.7, z + 0.3, 0.06, '#8fae4a', buccia='#4d7a24', h=0.1, spess=0.04)
    trito(80, 0.7, z + 0.42, h=0.05)
    peperoni_accanto()


@ricetta('conchigliette-ragu-cernia', 'Conchigliette fatte in casa col ragù bianco di cernia.', 'Piatto fondo di conchigliette con pezzetti di pesce e pomodorini', 'tovaglia-blu')
def _():
    z, R = fondina()
    liquido(0.74, z + 0.04, '#e8b860', '#d99a3c', olio=10)
    conchigliette(85, 0.74, 0.28, z + 0.04)
    tocchi_pesce(9, 0.55, z + 0.24, taglia=0.15, pelle=None, h=0.08)
    pomodorini(6, 0.6, z + 0.26, h=0.1, r=0.12)
    trito(90, 0.62, z + 0.42, h=0.06)
    limoni()


@ricetta('gnocchetti-ricci-di-mare', 'Gnocchetti col sugo di pomodoro e i ricci di mare.', 'Piatto fondo di gnocchetti al pomodoro con lingue di riccio', 'tovaglia-blu')
def _():
    z, R = fondina()
    liquido(0.76, z + 0.05, '#c63a16', '#a02a0c', olio=8)
    gnocchi(48, 0.74, 0.22, z + 0.03, '#ecc070', taglia=0.62)
    ricci_lingue(16, 0.55, z + 0.3, h=0.08)
    trito(70, 0.6, z + 0.36, h=0.06)
    riccio_aperto(1.85, 0.75, 0, 0.42)
    aglio(-1.75, 0.8, 0, 0.8)


@ricetta('gnocchi-polpa-ricci', 'Gnocchi di patate con pomodorini, gamberetti e polpa di riccio.', 'Piatto di gnocchi con gamberetti e polpa di riccio di mare', 'pietra')
def _():
    z, R = piatto()
    salsa(0.82, z, '#d8501e', '#b03511', h=0.04, pezzi=0)
    gnocchi(34, 0.76, 0.26, z + 0.02)
    pomodorini(7, 0.7, z + 0.1, h=0.2, r=0.12)
    for x, y in nel_cerchio(6, 0.55, 0.3):
        gambero(x, y, z + 0.3, U(0, TAU), 0.55)
    ricci_lingue(10, 0.55, z + 0.34, h=0.1)
    trito(70, 0.65, z + 0.42, h=0.05)
    riccio_aperto(1.9, 0.8, 0, 0.4)


@ricetta('gnocchi-salentina', 'Gnocchi di patate col ragù di cavallo e pecorino.', 'Piatto di gnocchi con ragù di carne e pecorino', 'legno-scuro')
def _():
    z, R = piatto()
    gnocchi(38, 0.82, 0.32, z)
    salsa(0.68, z + 0.3, h=0.13, pezzi=50, **ROSSO)
    pezzi_carne(14, 0.48, 0.06, z + 0.38, taglia=0.095, minimo=0.14)
    scaglie(140, 0.45, z + 0.52, h=0.08, sottili=False)
    basilico(0.0, 0.05, z + 0.62, 3, 0.75)
    pane_accanto()


@ricetta('pizzarieddhi-crusca', 'Pizzarieddhi di semola e crusca al sugo di carne.', 'Piatto di maccheroncini scuri al sugo con pecorino', 'legno-chiaro')
def _():
    z, R = piatto()
    maccheroncini(52, 0.84, 0.3, z, '#bd8a4c', '#7f5228')
    maccheroncini(26, 0.66, 0.2, z + 0.1, '#e2bd7c', '#c79a58')
    salsa(0.45, z + 0.3, h=0.09, pezzi=30, **ROSSO)
    scaglie(150, 0.42, z + 0.44, h=0.07, sottili=False)
    pane_accanto()


@ricetta('pizzicarieddhi-agnello', "Orecchiette e maccheroncini col sugo d'agnello.", 'Piatto di orecchiette e maccheroncini con sugo di agnello', 'tovaglia-rossa')
def _():
    z, R = piatto()
    orecchiette(36, 0.84, 0.3, z)
    maccheroncini(30, 0.78, 0.3, z + 0.02)
    salsa(0.5, z + 0.26, h=0.1, pezzi=26, **ROSSO)
    pezzi_carne(7, 0.5, 0.08, z + 0.28, taglia=0.15)
    scaglie(90, 0.45, z + 0.46, h=0.06, sottili=False)
    basilico(-0.1, 0.0, z + 0.54, 3, 0.7)
    odori()


@ricetta('sagne-ncannulate', "Sagne 'ncannulate al pomodoro con ricotta forte.", 'Piatto di lunghi nastri di pasta attorcigliati con sugo di pomodoro', 'tovaglia-blu')
def _():
    z, R = piatto()
    sagne(24, 0.85, 0.34, z)
    salsa(0.45, z + 0.34, h=0.09, pezzi=20, **ROSSO)
    scaglie(80, 0.4, z + 0.5, '#fbf6e6', h=0.08)
    basilico(0.05, 0.0, z + 0.58, 4, 0.8)
    odori()
    pane_accanto()


@ricetta('tubettini-pesce-povero', 'Tubettini con alici fresche e pomodorini.', 'Piatto fondo di tubettini con alici e pomodorini', 'tovaglia-ocra')
def _():
    z, R = fondina()
    liquido(0.76, z + 0.05, '#d65a24', '#e8a04a', olio=14)
    tubettini(130, 0.72, 0.22, z)
    pomodorini(9, 0.62, z + 0.24, h=0.08, r=0.12)
    acciughe([(U(-0.5, 0.5), U(-0.45, 0.45), z + 0.4, U(0, 3)) for _ in range(7)])
    trito(80, 0.62, z + 0.4, h=0.05)
    peperoni_accanto()


@ricetta('pastina-brodo-gallina', 'Pastina fatta in casa nel brodo di gallina.', 'Piatto fondo di brodo dorato con la pastina', 'tovaglia-rossa')
def _():
    z, R = fondina()
    grani(650, 0.72, 0.03, z + 0.14, '#eccb60', largo=0.026, forma='tondo')
    liquido(0.9, z + 0.16, '#e9b63e', '#d89a22', trasp=0.75, olio=26)
    grani(160, 0.5, 0.05, z + 0.17, '#f0d274', largo=0.028, forma='tondo')
    trito(55, 0.55, z + 0.24)
    posata(1.9, -0.1, 0, 1.5, 'cucchiaio')
    pane_accanto(-1.85, 0.8, -0.4)


@ricetta('minestra-di-pangrattato', 'Minestra di pangrattato nel brodo.', 'Piatto fondo di brodo addensato col pane grattugiato', 'legno')
def _():
    z, R = fondina()
    liquido(0.9, z + 0.18, '#e6bb5a', '#d8a53a', olio=20)
    grani(900, 0.8, 0.07, z + 0.17, '#e8c584', '#c99a52', largo=0.022, forma='briciola')
    scaglie(90, 0.45, z + 0.26, '#f6e8b4', sottili=False)
    trito(35, 0.5, z + 0.3)
    posata(1.9, -0.1, 0, 1.5, 'cucchiaio')
    pane_accanto(-1.8, 0.8, -0.4)


@ricetta('brodo-ripieno', 'Brodo con polpettine di carne e uova sbattute.', 'Piatto fondo di brodo con polpettine e fiocchi di uovo', 'tovaglia-blu')
def _():
    z, R = fondina()
    liquido(0.9, z + 0.17, '#dca23a', '#c9852a', trasp=0.5, olio=18)
    polpette(17, 0.7, z + 0.11, 0.11, '#a9713f')
    stracci = bozzo(0.14, 0.08, 0.025, mat('#f6d970', 0.3, c2='#f9ecb0', scala=6, coat=0.4, sss=0.4), amp=0.6, freq=2.6, div=4)
    for x, y in nel_cerchio(13, 0.72, 0.26):
        metti(stracci, (x, y, z + 0.2), (0, 0, U(0, TAU)), U(0.7, 1.15))
    trito(60, 0.7, z + 0.24)
    posata(1.9, -0.1, 0, 1.5, 'cucchiaio')
    pane_accanto(-1.8, 0.8, -0.4)


@ricetta('riso-fave-finocchietto', 'Riso con le fave fresche e il finocchietto selvatico.', 'Piatto fondo di riso brodoso con fave verdi e finocchietto', 'tovaglia-verde')
def _():
    z, R = fondina()
    liquido(0.9, z + 0.13, '#c9c46a', '#b5ae4e', olio=14)
    grani(1500, 0.78, 0.14, z + 0.09, '#eee8c4', '#dcd59a')
    tondi(34, 0.68, z + 0.17, 0.095, '#86ac38', '#a9c566', h=0.06, schiaccia=(1.2, 0.85, 0.5))
    ciuffetto(0.1, 0.05, z + 0.36, s=0.8)
    ciuffetto(-0.3, -0.2, z + 0.32, s=0.6)
    ciuffetto(1.85, 0.7, 0.03, s=1.2)
    pane_accanto(-1.8, 0.8, -0.4)


def risotto(z, colore, c2, grano, R=0.95, h=0.24):
    mucchio(R, h * 0.8, mat(colore, 0.2, c2=c2, scala=2, coat=0.6), z)
    grani(1900, R * 0.93, h, z, grano, c2)


@ricetta('risotto-coi-pomodori', 'Risotto al pomodoro con parmigiano.', 'Piatto di risotto rosso al pomodoro con una foglia di basilico', 'tovaglia-blu')
def _():
    z, R = piatto()
    risotto(z, '#d8581f', '#c23c10', '#ee8d3c')
    pomodorini(4, 0.45, z + 0.24, h=0.05, r=0.13)
    scaglie(110, 0.55, z + 0.22, '#f8ecc0', h=0.08, sottili=False)
    basilico(0.0, 0.05, z + 0.34, 3, 0.85)
    posata(1.85, -0.1, 0, 1.45)


@ricetta('minestra-fave-olive', 'Purea di fave con pancetta, cipolla e olive.', 'Coccio di purea di fave con olive nere e pancetta', 'legno-scuro', alzata=48)
def _():
    z, R = coccio()
    crema(1.14, 0.22, '#d8b764', z, c2='#c8a04a', mosso=0.09)
    dadi(20, 0.82, z + 0.22, 0.11, '#a8482c', '#e0a888', rough=0.25, lucido=0.6, spesso=0.45)
    for x, y in nel_cerchio(12, 0.75, 0.33):
        oliva(x, y, z + 0.2, '#3a2334', 0.8)
    liquido(0.3, z + 0.235, '#c9a21c', trasp=0.6, cx=-0.2, cy=0.2)
    pomodorini(5, 0.7, z + 0.17, h=0.05, r=0.12)
    trito(70, 0.8, z + 0.25, '#5e7a2c')
    pane_accanto(1.85, 0.9)


# ------------------------------------------------------------ zuppe, legumi, verdure
@ricetta('fave-e-cicorie', 'Fave e cicorie con olio crudo.', 'Piatto di crema di fave con cicorie lessate accanto', 'tovaglia-blu')
def _():
    z, R = piatto(R=1.5)
    crema(0.62, 0.26, '#e6c86c', z, -0.34, 0.02, c2='#d8b254', mosso=0.1)
    foglie(85, 0.42, z, '#56752a', '#31491a', L=0.55, W=0.07, cx=0.46, h=0.28, costa='#a8bd6a', lucido=0.55)
    liquido(0.26, z + 0.27, '#c9a21c', trasp=0.55, cx=-0.36, cy=0.02)
    pane_accanto()
    peperoni_accanto()


@ricetta('fave-bianche-verdure-pane', 'Fave bianche nel coccio con verdure e pane raffermo.', 'Coccio di fave con cicorie e cubi di pane', 'legno', alzata=48)
def _():
    z, R = coccio()
    crema(1.14, 0.14, '#e2c273', z, c2='#cfa950', mosso=0.09)
    dadi(14, 0.85, z + 0.12, 0.24, '#d9a452', '#a86a22', rug=0.025)
    foglie(46, 0.75, z + 0.18, '#56752a', '#31491a', L=0.45, W=0.075, costa='#a8bd6a')
    tondi(26, 0.85, z + 0.14, 0.085, '#e9d396', '#d4b56a', schiaccia=(1.25, 0.95, 0.55))
    pomodorini(5, 0.75, z + 0.24, r=0.12)
    peperoni_accanto(-1.95)


@ricetta('pignata-piselli-secchi', 'Purea di piselli secchi con pane fritto e verdurine.', 'Coccio di purea di piselli con dadini di pane fritto e verdure', 'legno-scuro', alzata=48)
def _():
    z, R = coccio()
    crema(1.14, 0.2, '#c2b03c', z, c2='#a99a2a', mosso=0.09)
    foglie(30, 0.4, z + 0.2, '#56752a', '#31491a', L=0.4, W=0.07, cx=-0.42, cy=0.2, h=0.12)
    dadi(30, 0.5, z + 0.21, 0.14, '#e2a63e', '#a9661a', cx=0.34, cy=-0.12, h=0.1, rug=0.016)
    trito(40, 0.85, z + 0.24)
    pane_accanto(1.85, 0.9)


@ricetta('grano-ceci-peperoni', 'Grano saltato con ceci, peperoni e prezzemolo.', 'Ciotola di grano con ceci e dadini di peperone rosso', 'tovaglia-ocra', zoom=1.05)
def _():
    z, R = ciotola(R=1.3, alto=0.5)
    mucchio(1.05, 0.2, mat('#b8853c', 0.4, coat=0.3), z)
    grani(1300, 1.02, 0.24, z + 0.02, '#d2a055', '#a9752e', lungo=0.065, largo=0.038)
    tondi(30, 0.92, z + 0.1, 0.09, '#e6c478', '#cda14e', h=0.2)
    dadi(30, 0.9, z + 0.14, 0.13, '#cc2c1c', '#961408', h=0.2, rough=0.22, lucido=0.6, rug=0.0, spesso=0.5)
    trito(150, 0.95, z + 0.24, h=0.16, s=1.2)
    odori()


@ricetta('piselli-alla-francese', 'Piselli stufati con cipolline e lattuga.', 'Ciotola di piselli con cipolline e foglie di lattuga', 'tovaglia-verde', zoom=1.05)
def _():
    z, R = ciotola('#e8e0cc', R=1.3, alto=0.5, dentro='#f6f2e8')
    liquido(1.04, z + 0.07, '#b7b348', '#9e9a36', olio=12)
    foglie(9, 0.85, z + 0.1, '#b7d06a', '#8caf42', L=0.7, W=0.24, onda=0.07)
    tondi(280, 0.95, z + 0.06, 0.08, '#6f9e24', '#8ab83a', h=0.28, sparso=True, lucido=0.55)
    foglie(6, 0.7, z + 0.36, '#b7d86a', '#7fa63c', L=0.62, W=0.19, onda=0.08)
    for x, y in nel_cerchio(9, 0.72, 0.4):
        metti(bozzo(0.15, 0.15, 0.13, mat('#f0e6c4', 0.2, c2='#d9c07a', scala=6, coat=0.6, sss=0.4), amp=0.02, div=4), (x, y, z + 0.34))
    pane_accanto()


@ricetta('fagiolini-in-salsa-d-uovo', "Fagiolini al burro con la salsa d'uovo.", 'Piatto di fagiolini verdi con una crema gialla', 'tovaglia-blu')
def _():
    z, R = piatto()
    fagiolini(75, 0.8, z, h=0.3)
    for x, y, r in ((0.0, 0.05, 0.42), (-0.28, -0.12, 0.22), (0.3, 0.18, 0.24)):
        crema(r, 0.06, '#f1c73c', z + 0.33, x, y, lucido=0.5, mosso=0.015)
    polvere(50, 0.4, z + 0.42, '#2e2820')
    limoni()


@ricetta('cavolo-nero-per-contorno', 'Cavolo nero tritato con prosciutto e cipolla.', 'Piatto di cavolo nero tritato con pezzetti di prosciutto', 'legno-chiaro')
def _():
    z, R = piatto()
    mucchio(0.8, 0.2, mat('#213a1c', 0.35, c2='#14270f', scala=6, coat=0.4, bump=0.04, bscala=11), z, mosso=0.1, onde=5)
    foglie(120, 0.74, z + 0.03, '#2b4a26', '#182e14', L=0.24, W=0.07, h=0.24, onda=0.06, lucido=0.5)
    dadi(32, 0.66, z + 0.1, 0.085, '#d97a6e', '#f0c4b4', h=0.2, spesso=0.45)
    cipolla_anelli(12, 0.6, z + 0.12, h=0.18, r=0.09)
    pane_accanto()
    aglio(-1.75, 0.9, 0, 0.85)


@ricetta('rape-affogate', 'Cime di rapa stufate con aglio e peperoncino.', 'Piatto di cime di rapa stufate con peperoncino', 'tovaglia-rossa')
def _():
    z, R = piatto()
    foglie(95, 0.78, z, '#3d6322', '#223c12', L=0.5, W=0.11, h=0.26, onda=0.06, costa='#8fae52', lucido=0.6)
    cimette(14, 0.62, z + 0.05, h=0.26)
    for x, y in ((-0.3, -0.1), (0.35, 0.15)):
        peperoncino(x, y, z + 0.34, U(0, TAU), 0.75)
    liquido(0.9, z, '#9a9a2a', trasp=0.6)
    pane_accanto()


@ricetta('cicureddre-a-pignatu', 'Cicorie di campo nella pignata con la ventresca.', 'Coccio di cicorie con pancetta e formaggio', 'legno', alzata=48)
def _():
    z, R = coccio()
    liquido(1.1, z + 0.06, '#a8902e', '#8a7420', olio=16)
    foglie(120, 0.92, z + 0.04, '#4a6b24', '#2b4314', L=0.55, W=0.075, h=0.24, costa='#a8bd6a', lucido=0.55)
    dadi(17, 0.75, z + 0.2, 0.15, '#c97a5a', '#f1d9c4', h=0.14, spesso=0.55, lucido=0.6, rug=0.006)
    cipolla_anelli(9, 0.65, z + 0.24, h=0.1)
    alloro(0.25, 0.2, z + 0.34, 0.6)
    scaglie(130, 0.7, z + 0.26, h=0.12, sottili=False)
    pane_accanto(1.85, 0.9)


@ricetta('zanguni-a-pignata', 'Zanguni nel coccio con pancetta, pomodori e pecorino.', 'Coccio di erbe selvatiche con pancetta, pomodorini e formaggio', 'pietra', alzata=48)
def _():
    z, R = coccio()
    liquido(1.1, z + 0.07, '#b8661e', '#9a7a1e', olio=14)
    foglie(100, 0.92, z + 0.05, '#5c7a2a', '#3a5418', L=0.48, W=0.09, h=0.2, onda=0.07, costa='#b9c87a')
    pomodorini(11, 0.8, z + 0.18, h=0.1, r=0.14)
    dadi(13, 0.7, z + 0.22, 0.15, '#c97a5a', '#f1d9c4', h=0.1, spesso=0.55, lucido=0.6)
    scaglie(190, 0.75, z + 0.26, h=0.12, sottili=False)
    pane_accanto(1.85, 0.9)


@ricetta('rivoltata', 'Verdure e patate del giorno prima ripassate in padella.', 'Padella di ferro con verdure e patate schiacciate e rosolate', 'legno', alzata=48)
def _():
    z, R = coccio(manici=False, dentro='#22211f', fuori='#2d2b29', alto=0.32)
    mucchio(1.08, 0.14, mat('#b9a645', 0.5, c2='#7f5a1a', scala=2.2, bump=0.05, bscala=9, soglia=(0.44, 0.62)), z, mosso=0.09, onde=4)
    foglie(85, 0.95, z + 0.09, '#46651f', '#2a3f10', L=0.34, W=0.09, h=0.08, onda=0.06)
    dadi(20, 0.9, z + 0.12, 0.19, '#e8c060', '#a9701c', h=0.07, rug=0.02)
    pomodorini(5, 0.75, z + 0.17, r=0.12)
    ciuffetto(0.0, 0.1, z + 0.28, '#4f6b34', 0.9)
    metti(tubo([(1.25, 0, 0.27), (1.9, -0.1, 0.3), (2.5, -0.2, 0.3)], 0.1, mat('#22211f', 0.35, metal=0.7)))


@ricetta('rivoltata-cime-rape-uova-patate', 'Tegame di cime di rapa, patate e uova.', 'Tegame di patate e cime di rapa con uova e formaggio', 'legno-scuro', alzata=50)
def _():
    z, R = coccio(dentro='#7a3416')
    rondelle(26, 0.92, z, 0.21, '#efd070', dorato='#b9771e', h=0.1)
    foglie(60, 0.9, z + 0.11, '#46651f', '#2a3f10', L=0.42, W=0.1, onda=0.06, costa='#8fae52')
    cimette(9, 0.75, z + 0.1)
    for x, y in ((-0.45, 0.15), (0.35, 0.4), (0.3, -0.35)):
        uovo(x, y, z + 0.24, 0.95)
    scaglie(110, 0.85, z + 0.33, h=0.04, sottili=False)
    peperoni_accanto(-1.95)


@ricetta('cardoni-in-teglia', 'Cardi rosolati in teglia con le uova.', 'Teglia di coste di cardo dorate legate con uovo', 'legno', alzata=50)
def _():
    z, R = teglia(3.0, 2.15, 0.34, '#b8663a', 0, fodera=False)
    for x, y, r in ((-0.5, 0.1, 0.7), (0.45, -0.1, 0.75), (0.1, 0.35, 0.5), (-0.8, -0.35, 0.4)):
        crema(r, 0.06, '#eeb52c', z, x, y, c2='#c9801a', lucido=0.4, mosso=0.03)
    cardi(42, 1.05, z + 0.02)
    polvere(150, 0.95, z + 0.22, '#2e2820')
    trito(40, 0.9, z + 0.22)
    pane_accanto(1.95, 0.85)


@ricetta('carciofi-fritti', 'Carciofi a fette, infarinati, passati nell\'uovo e fritti.', 'Piatto di spicchi di carciofo fritti e dorati con limone', 'tovaglia-blu')
def _():
    z, R = piatto()
    carta(1.9, 1.7, (0, 0, z + 0.012), rot=0.3)
    carciofi_spicchi(9, 0.72, z + 0.02, fritti=True)
    carciofi_spicchi(5, 0.42, z + 0.18, fritti=True)
    limone(0.75, -0.62, z + 0.06, 'spicchio', 0.9, 0.4)
    polvere(110, 0.75, z + 0.18, '#fbfaf5', h=0.2, r=0.008)
    limoni()


@ricetta('carciofi-agrodolce-casarano', 'Carciofi in padella con limone, aglio e un poco di zucchero.', 'Piatto di spicchi di carciofo lucidi con limone', 'tovaglia-verde')
def _():
    z, R = piatto()
    liquido(0.82, z, '#d9b23c', trasp=0.6)
    carciofi_spicchi(10, 0.74, z)
    carciofi_spicchi(4, 0.35, z + 0.17)
    rondelle(5, 0.6, z + 0.3, 0.06, '#f4ead2', h=0.06, spess=0.025)
    trito(45, 0.65, z + 0.34)
    limone(0.62, -0.55, z + 0.05, 'fetta', 0.8)
    limoni()
    aglio(-1.75, 0.9, 0, 0.85)


@ricetta('carciofi-in-umido-con-la-nepitella', 'Carciofi in umido con la nepitella e un poco di sugo.', 'Coccio di spicchi di carciofo con sugo e rametti di nepitella', 'legno-chiaro', alzata=48)
def _():
    z, R = coccio()
    liquido(1.1, z + 0.08, '#c9581e', '#a84012', olio=12)
    carciofi_spicchi(16, 0.92, z + 0.03)
    carciofi_spicchi(5, 0.5, z + 0.22)
    ciuffetto(0.2, 0.15, z + 0.46, '#4f7a2c', 0.85)
    ciuffetto(-0.4, -0.25, z + 0.42, '#4f7a2c', 0.7)
    pane_accanto(1.85, 0.9)


@ricetta('funghi-in-umido', 'Funghi a fette in umido con aglio e nepitella.', 'Coccio di funghi a fette con prezzemolo e nepitella', 'legno-scuro', alzata=48)
def _():
    z, R = coccio()
    liquido(1.1, z + 0.08, '#8a4a18', '#6a3410', olio=14)
    funghi(75, 0.94, z + 0.05, h=0.22)
    ciuffetto(0.1, 0.0, z + 0.44, '#4f7a2c', 0.75)
    trito(80, 0.8, z + 0.34, h=0.08)
    odori(-1.9)


@ricetta('petonciani-in-umido', 'Melanzane a tocchetti con la salsa di pomodoro.', 'Coccio di melanzane a cubetti nel pomodoro', 'tovaglia-ocra', alzata=48)
def _():
    z, R = coccio()
    salsa(1.1, z, h=0.1, pezzi=20, **ROSSO)
    dadi(44, 0.92, z + 0.08, 0.23, '#d8bd80', '#a5782e', h=0.18, lucido=0.6, rough=0.22)
    dadi(14, 0.85, z + 0.18, 0.15, '#4a2145', '#2c0f2a', h=0.14, lucido=0.7, rough=0.2, spesso=0.35)
    salsa(0.45, z + 0.32, h=0.03, pezzi=14, **ROSSO)
    basilico(0.05, 0.05, z + 0.42, 4, 0.85)
    pane_accanto(1.85, 0.9)


@ricetta('zuppa-cipolle-salentina', 'Zuppa di cipolle gratinata nel coccio con pane e pecorino.', 'Ciotola di coccio di zuppa di cipolle con pane gratinato', 'legno', zoom=1.1)
def _():
    z, R = coccio(R=1.15, alto=0.62, manici=True)
    liquido(1.0, z + 0.26, '#a8621c', '#8a4a10', olio=10)
    cipolla_anelli(30, 0.82, z + 0.26, r=0.15, colore='#d9a860')
    for x, y, a in ((-0.3, 0.12, 0.4), (0.38, -0.12, -0.6)):
        fetta_pane(x, y, z + 0.24, a, 0.82)
        crema(0.34, 0.07, '#f2c24a', z + 0.4, x, y, c2='#b9701a', lucido=0.5, mosso=0.02)
    cipolla_anelli(7, 0.55, z + 0.5, r=0.12, colore='#d9a860')
    trito(30, 0.7, z + 0.42)
    odori()


# ------------------------------------------------------------ zuppe e secondi di mare
def crostini_bordo(z, n=3):
    for i in range(n):
        a = 0.55 + i * 0.62
        fetta_pane(1.02 * math.cos(a), 1.02 * math.sin(a), z + 0.38, a - PI / 2, 0.66)


@ricetta('zuppa-di-pesce-gallipoli', 'Zuppa di pesce alla gallipolina nella pentola di creta.', 'Coccio di zuppa rossa con pesci, gamberi, cozze e seppie', 'tovaglia-blu', alzata=50)
def _():
    z, R = coccio(R=1.45)
    liquido(1.25, z + 0.2, '#c4451a', '#e08a2a', olio=24)
    tocchi_pesce(6, 0.9, z + 0.14, pelle='#c46a52', taglia=0.3)
    cozze(8, 1.0, z + 0.16, minimo=0.45)
    anelli_seppia(10, 0.9, z + 0.24)
    for x, y in ((-0.4, -0.3), (0.45, 0.2), (0.05, 0.55), (0.5, -0.45)):
        gambero(x, y, z + 0.4, U(0, TAU), 1.0, rosso=True)
    trito(120, 1.0, z + 0.46)
    crostini_bordo(z, 3)


@ricetta('zuppa-frutti-di-mare-gallipolina', 'Zuppa di gamberoni, granchi, cozze e vongole.', 'Coccio di frutti di mare e crostacei in sugo', 'pietra', alzata=50)
def _():
    z, R = coccio(R=1.45)
    liquido(1.25, z + 0.2, '#d25a1c', '#e8942e', olio=24)
    cozze(14, 1.05, z + 0.13, h=0.08)
    vongole(14, 1.0, z + 0.22, h=0.1)
    for x, y in ((-0.45, 0.3), (0.45, 0.35), (0.0, -0.45)):
        gambero(x, y, z + 0.44, U(0, TAU), 1.15)
    granchio(-0.55, -0.35, z + 0.3, 0.7, 0.75)
    granchio(0.55, -0.25, z + 0.32, 2.5, 0.7)
    trito(120, 1.0, z + 0.46)
    limoni(2.0, 0.9)


@ricetta('zuppa-frutti-di-mare-diavola', 'Zuppa piccante di cozze, noci di mare, vongole e fasolari.', 'Coccio di frutti di mare in brodo rosso con peperoncini', 'legno-scuro', alzata=50)
def _():
    z, R = coccio(R=1.45)
    liquido(1.25, z + 0.2, '#b8321a', '#d8622a', olio=26)
    cozze(17, 1.08, z + 0.13, h=0.1)
    vongole(14, 1.0, z + 0.2, h=0.12)
    vongole(6, 0.85, z + 0.3, h=0.08, colore='#b4643a', c2='#6b3018', taglia=1.3)
    for x, y in ((-0.35, 0.1), (0.4, -0.2), (0.1, 0.45)):
        peperoncino(x, y, z + 0.48, U(0, TAU), 0.85)
    ciuffetto(0.0, -0.3, z + 0.52, '#5d8a2c', 0.9)
    crostini_bordo(z, 3)
    peperoni_accanto(-2.0)


@ricetta('zuppa-gamberoni-minestrina', 'Brodo di gamberoni per la minestrina.', 'Piatto fondo di brodo arancione con gamberoni e pastina', 'tovaglia-blu')
def _():
    z, R = fondina()
    grani(420, 0.72, 0.03, z + 0.14, '#eccb80', largo=0.028, forma='tondo')
    liquido(0.9, z + 0.17, '#dc6a1c', '#e8902e', trasp=0.45, olio=22)
    grani(130, 0.6, 0.02, z + 0.175, '#f0d88c', largo=0.026, forma='tondo')
    for x, y, a in ((-0.3, 0.2, 0.5), (0.36, 0.05, 2.6), (-0.05, -0.34, 4.3)):
        gambero(x, y, z + 0.2, a, 1.05)
    basilico(0.1, 0.1, z + 0.36, 3, 0.7)
    pomodorini(4, 0.66, z + 0.14, r=0.11)
    posata(1.9, -0.1, 0, 1.5, 'cucchiaio')


@ricetta('polpo-a-pignata', 'Polpo cotto nel coccio con pomodoro, cipolle e patate.', 'Coccio di tentacoli di polpo con patate nel pomodoro', 'legno', alzata=48)
def _():
    z, R = coccio()
    salsa(1.1, z + 0.02, '#b8401a', '#8e2a0e', h=0.08, pezzi=26)
    dadi(17, 0.9, z + 0.09, 0.27, '#eac268', '#c8862a', lucido=0.45, spesso=0.75)
    tentacoli(6, 0.95, z + 0.2, L=1.15, r=0.135)
    cipolla_anelli(8, 0.8, z + 0.3)
    trito(80, 0.9, z + 0.42)
    pane_accanto(1.85, 0.9)


@ricetta('tajeddha-parabita', 'Tajeddha di patate, cozze nere e pomodoro.', 'Teglia di patate a fette con cozze, pomodoro e pangrattato', 'legno-chiaro', alzata=50)
def _():
    z, R = teglia(3.0, 2.15, 0.36, '#b8663a', 0, fodera=False)
    for x in (-0.8, 0, 0.8):
        rondelle(8, 0.52, z, 0.26, '#eed28a', cx=x, cy=0.3, dorato='#c48a30')
        rondelle(8, 0.52, z + 0.05, 0.26, '#eed28a', cx=x, cy=-0.35, dorato='#c48a30')
    strisce(14, 0.85, z + 0.1, '#c2301a', L=0.35, w=0.16)
    cozze(14, 0.95, z + 0.08, minimo=0.38)
    polvere(1100, 1.1, z + 0.17, '#d9a352', r=0.017)
    trito(110, 1.0, z + 0.24)
    limoni(2.05, 0.8)


@ricetta('tiella-patate-zucchine-cozze', 'Tiella di patate, zucchine e cozze gratinata.', 'Teglia a strati di patate, zucchine e cozze con mollica dorata', 'tovaglia-blu', alzata=50)
def _():
    z, R = teglia(3.0, 2.15, 0.36, '#b8663a', 0, fodera=False)
    for x in (-0.8, 0, 0.8):
        for y in (0.33, -0.36):
            rondelle(5, 0.5, z, 0.25, '#eed28a', cx=x, cy=y, dorato='#c48a30')
    rondelle(20, 1.0, z + 0.08, 0.19, '#dce3a0', buccia='#2f5a1e', dorato='#c9a23a')
    cozze(13, 0.95, z + 0.11, minimo=0.38)
    polvere(850, 1.1, z + 0.2, '#e0ab58', r=0.017)
    scaglie(100, 1.0, z + 0.24, sottili=False)
    trito(60, 1.0, z + 0.25)
    pane_accanto(2.05, 0.85)


@ricetta('pesce-lesso', 'Pesce lesso con le verdure degli odori e limone.', 'Pesce intero lessato su un piatto con carote, sedano e limone', 'tovaglia-blu')
def _():
    z, R = piatto(R=1.62, punti=False)
    pesce(0.05, 0.12, z, 0.08, 2.15, '#8f9fae', '#e9e2d2', '#8d99a4', 1.4)
    rondelle(7, 0.3, z, 0.12, '#f08a20', cx=-0.55, cy=-0.55, spess=0.07, ondulate=0.02, centro='#f7ab45')
    sedano(7, 0.28, z, cx=0.48, cy=-0.6)
    rondelle(3, 0.2, z, 0.13, '#f08a20', cx=0.65, cy=0.65, ondulate=0.02, centro='#f7ab45')
    limone(-0.05, -0.62, z + 0.01, 'fetta', 0.8)
    limone(0.2, 0.14, z + 0.4, 'fetta', 0.6)
    foglie(9, 0.3, z, '#4e8a24', L=0.25, W=0.09, cx=-0.5, cy=0.58, onda=0.06)
    trito(60, 0.7, z + 0.4)
    limoni(1.95, 0.9)


@ricetta('triglie-al-cartoccio', 'Triglie ripiene di prezzemolo e aglio, cotte nel cartoccio.', 'Triglie rosse intere su carta da forno con prezzemolo e limone', 'legno')
def _():
    z, R = piatto(R=1.6, punti=False)
    carta(2.55, 2.05, (0, 0, z + 0.015), rot=0.12)
    for i, y in enumerate((0.55, 0.0, -0.55)):
        pesce(0.05 * (-1) ** i, y, z + 0.03, 0.1 + PI * (i % 2), 1.6, s=0.9)
    trito(130, 0.9, z + 0.28, s=1.3)
    limone(-0.75, -0.28, z + 0.27, 'fetta', 0.6)
    limone(0.7, 0.3, z + 0.27, 'fetta', 0.6)
    limoni(1.95, 0.9)


@ricetta('triglie-alla-livornese', 'Triglie nel sugo di pomodoro con sedano e prezzemolo.', 'Tegame di triglie rosse nel pomodoro', 'tovaglia-blu', alzata=50)
def _():
    z, R = coccio(R=1.45, alto=0.4)
    salsa(1.2, z, h=0.09, pezzi=40, R2=1.1, **ROSSO)
    for i, y in enumerate((0.52, 0.0, -0.52)):
        pesce(0.05 * (-1) ** i, y, z + 0.07, 0.08 + PI * (i % 2), 1.6, s=0.88)
    trito(120, 1.0, z + 0.36, s=1.2)
    pane_accanto(2.0, 0.9)


@ricetta('baccala-alla-fiorentina', 'Baccalà infarinato e rosolato, con un poco di sugo.', 'Piatto di tocchi di baccalà dorati sul sugo di pomodoro', 'legno-scuro')
def _():
    z, R = piatto()
    salsa(0.85, z, h=0.05, pezzi=26, **ROSSO)
    tocchi_pesce(7, 0.6, z + 0.03, infarinato=True, pelle=None, taglia=0.3)
    trito(80, 0.65, z + 0.36, s=1.2)
    aglio(-1.75, 0.9, 0, 0.85)
    pane_accanto()


@ricetta('carpaccio-baccala-morsello', 'Baccalà a fettine sottili, marinato con olio e peperoncino.', 'Piatto di fettine sottili di baccalà con peperoncino e prezzemolo', 'pietra')
def _():
    z, R = piatto('#2c4f6e', None, R=1.5)
    carpaccio(34, 1.0, z)
    liquido(0.9, z - 0.004, '#c9a82a', trasp=0.8)
    rondelle(9, 0.75, z + 0.04, 0.055, '#d9301a', buccia='#a81a0c', spess=0.03)
    trito(110, 0.85, z + 0.05)
    limoni(1.9, 0.85)


# ------------------------------------------------------------ carne e uova
@ricetta('coniglio-alla-genovese', 'Coniglio con tanta cipolla, vino rosso e patate fritte.', 'Coccio di coniglio rosolato con cipolle e patate fritte', 'legno', alzata=48)
def _():
    z, R = coccio()
    salsa(1.1, z, '#8a3c14', '#5e2408', h=0.07, pezzi=18)
    strisce(46, 0.92, z + 0.05, '#c9924a', '#8e5a1c', w=0.07, L=0.5)
    for x, y, a in ((-0.45, 0.2, 0.3), (0.42, 0.3, 2.4), (-0.05, -0.38, -0.6)):
        coscia(x, y, z + 0.1, a, '#a85a22', '#6a300c', 1.05)
    dadi(17, 0.95, z + 0.16, 0.19, '#eeb440', '#b4700e', rug=0.014)
    peperoncino(0.5, -0.4, z + 0.3, 0.5, 0.7)
    trito(50, 0.8, z + 0.45)
    pane_accanto(1.85, 0.9)


@ricetta('pollo-alla-cacciatora', 'Pollo a pezzi con cipolla, vino rosso e pomodoro.', 'Coccio di cosce di pollo al sugo con cipolla', 'tovaglia-rossa', alzata=48)
def _():
    z, R = coccio()
    salsa(1.1, z + 0.02, h=0.09, pezzi=30, **ROSSO)
    for i, (x, y) in enumerate(((-0.48, 0.3), (0.48, 0.28), (-0.35, -0.38), (0.42, -0.34))):
        coscia(x, y, z + 0.08, (0.5, 2.6, -0.3, 3.5)[i], '#c2702a', '#863c12', 1.0)
    cipolla_anelli(18, 0.85, z + 0.2, colore='#b8782c')
    trito(90, 0.9, z + 0.42, s=1.2)
    pane_accanto(1.85, 0.9)


@ricetta('pollo-alla-marengo', 'Pollo a pezzi rosolato nel burro e cotto con vino bianco.', 'Piatto di pezzi di pollo dorati con la loro salsa e limone', 'tovaglia-ocra')
def _():
    z, R = piatto(R=1.55)
    liquido(0.9, z, '#d79a32', '#b9781a', olio=16)
    for x, y, a in ((-0.42, 0.25, 0.4), (0.45, 0.22, 2.5), (-0.1, -0.35, -0.3)):
        coscia(x, y, z, a, '#dc9a34', '#a4600e', 1.12)
    trito(90, 0.75, z + 0.32, s=1.2)
    limone(0.7, -0.5, z + 0.05, 'spicchio', 0.85, 0.8)
    pane_accanto()


@ricetta('costolette-d-agnello-vestite', "Costolette d'agnello con besciamella e prosciutto, impanate.", "Piatto di costolette d'agnello impanate e dorate con l'osso", 'legno-chiaro')
def _():
    z, R = piatto(R=1.55)
    foglie(16, 0.8, z, '#5d8a2c', L=0.42, W=0.13, onda=0.06)
    for x, y, a in ((-0.55, 0.15, 2.5), (0.02, -0.12, 2.0), (0.55, 0.12, 1.4)):
        fette([(x, y, z + 0.05, a)], '#dca042', '#a9661a', 0.43, 0.34, 0.2)
        d = Vector((math.cos(a), math.sin(a), 0))
        p = Vector((x, y, z + 0.14))
        osso([p + d * 0.3, p + d * 0.62, p + d * 0.86 + Vector((0, 0, 0.08))], 0.055)
    polvere(260, 0.8, z + 0.2, '#e8c070', h=0.1, r=0.014)
    limoni(1.9, 0.9)


@ricetta('scaloppine-alla-livornese', 'Scaloppine al marsala con prezzemolo.', 'Piatto di fettine di carne nella salsa al marsala', 'tovaglia-blu')
def _():
    z, R = piatto()
    liquido(0.9, z, '#9a4e14', '#b9701c', olio=14)
    fette([(-0.32, 0.25, z + 0.02, 0.3), (0.38, 0.18, z + 0.06, -0.6), (-0.15, -0.3, z + 0.09, 0.1), (0.3, -0.25, z + 0.13, 1.2)],
          '#b5702e', '#7d4214', 0.45, 0.33, 0.08)
    trito(100, 0.65, z + 0.24, s=1.2)
    limoni()
    pane_accanto(-1.8, 0.85, -0.4)


@ricetta('stracotto-di-vitella', 'Stracotto di vitella col suo sugo, carote e sedano.', 'Piatto di fette spesse di vitella con sugo scuro e carote', 'legno-scuro')
def _():
    z, R = piatto()
    salsa(0.88, z, '#7a2a0c', '#4e1804', h=0.05, pezzi=20)
    for i in range(4):
        fette([(-0.45 + i * 0.3, 0.1 + 0.03 * i, z + 0.08 + i * 0.055, 1.45)], '#8a4420', '#5a260e', 0.52, 0.27, 0.12)
    salsa(0.3, z + 0.34, '#7a2a0c', '#4e1804', h=0.04, pezzi=8, cy=0.05)
    rondelle(9, 0.3, z + 0.03, 0.12, '#ee8a1c', cx=-0.45, cy=-0.55, spess=0.09, ondulate=0.02, centro='#f7a53a')
    sedano(8, 0.28, z + 0.03, cx=0.55, cy=-0.5)
    trito(50, 0.6, z + 0.45)
    pane_accanto()


@ricetta('sugo-di-carne', 'Il sugo di carne scuro, cotto per ore.', 'Coccio di sugo di carne scuro con un cucchiaio di legno', 'tovaglia-ocra', alzata=48)
def _():
    z, R = coccio(R=1.2, alto=0.62)
    salsa(1.04, z + 0.22, '#7c2408', '#531402', h=0.07, pezzi=60)
    pezzi_carne(9, 0.7, 0.03, z + 0.2, '#6a2c12', '#451808', taglia=0.17)
    liquido(0.35, z + 0.285, '#c8641a', trasp=0.6, cx=0.3, cy=0.25)
    alloro(-0.35, -0.2, z + 0.4, 0.4)
    alloro(-0.1, -0.34, z + 0.4, 1.5)
    cucchiaio_legno(0.45, -0.1, z + 0.36, -0.35)
    odori()
    pane_accanto(1.95, 0.95)


@ricetta('frittata-di-cipolle', 'Frittata di cipolle bianche.', 'Frittata tonda e dorata con anelli di cipolla su un piatto', 'tovaglia-rossa')
def _():
    z, R = piatto()
    m = mat('#f2c23c', 0.35, c2='#b86e14', scala=2.6, coat=0.25, bump=0.03, bscala=13, sss=0.25, soglia=(0.47, 0.66))
    torta(0, 0, z, 0.93, [(0.19, m)], taglio=0.75)
    cipolla_anelli(30, 0.7, z + 0.18, r=0.13, colore='#d9a04a')
    fetta_torta(0.28, -0.82, z + 0.04, 0.82, [(0.19, m)], 0.6, ang=PI / 2 - 0.15)
    trito(40, 0.7, z + 0.22)
    pane_accanto()


# ------------------------------------------------------------ conserve e bevande
@ricetta('conserva-di-pomodoro-senza-sale', 'La conserva di pomodoro imbottigliata.', 'Bottiglie di passata di pomodoro con pomodorini e basilico', 'legno', alzata=30, centro=(0, 0, 0.65), zoom=1.05)
def _():
    bottiglia(-0.55, 0.35, 0, '#b5260f', 1.75, 0.4, '#8a5a2c')
    bottiglia(0.35, 0.5, 0, '#a82009', 1.55, 0.36, '#8a5a2c')
    barattolo(1.05, -0.05, ('#b5260f', '#8c1a06'), 0.45, 0.85)
    for x, y in ((-1.3, -0.25), (-0.95, -0.55), (-0.5, -0.45), (-0.05, -0.7), (-1.35, 0.3), (0.45, -0.55)):
        pomodorini(1, 0.01, 0.0, x, y, r=0.2, meta=False)
    pomodorini(3, 0.3, 0.0, -0.45, -0.85, r=0.19, meta=True)
    basilico(0.25, -0.35, 0.02, 4, 1.1)


@ricetta('conserva-peperoncini', 'Conserva di peperoncini e pomodori sott\'olio.', 'Vasetti di conserva rossa con peperoncini freschi', 'legno-scuro', alzata=32, centro=(0, 0, 0.45), zoom=1.15)
def _():
    barattolo(-0.45, 0.25, ('#c02010', '#8a0e04'), 0.55, 1.15)
    barattolo(0.7, 0.35, ('#b81c0c', '#800c02'), 0.45, 0.85)
    for x, y, a in ((-1.2, -0.45, 0.4), (-0.75, -0.65, -0.3), (-0.2, -0.5, 0.9), (0.35, -0.7, 0.1), (0.95, -0.4, -0.6), (1.3, -0.1, 1.2)):
        peperoncino(x, y, 0.0, a, 1.1)
    aglio(1.35, 0.55, 0, 0.9)
    pomodorini(2, 0.2, 0.0, 0.1, -0.8, r=0.17, meta=False)


@ricetta('olive-in-salamoia', 'Olive verdi in salamoia con finocchio e alloro.', 'Vaso di olive verdi in salamoia e ciotolina di olive', 'pietra', alzata=34, centro=(0, 0, 0.45), zoom=1.1)
def _():
    m = mat('#8a9a2c', 0.18, c2='#6d7e1e', scala=4, coat=0.7, sss=0.2)
    barattolo(-0.55, 0.3, None, 0.68, 1.3, pezzi=(bozzo(0.15, 0.115, 0.11, m, amp=0.02, div=3), 190))
    zc, rc = coppetta(0.7, -0.15, 0.68, 0.42)
    for px, py in nel_cerchio(22, 0.5, 0.2):
        oliva(0.7 + px, -0.15 + py, 0.16 + 0.12 * U(0, 1), '#8a9a2c')
    for x, y in ((-0.5, -0.75), (-0.15, -0.65), (0.1, -0.85)):
        oliva(x, y, 0.0, '#8a9a2c')
    alloro(-1.2, -0.45, 0.02, 0.7, 1.2)
    ciuffetto(1.5, 0.45, 0.03, s=1.1)
    aglio(0.45, 0.85, 0, 0.8)


@ricetta('rosolio-di-cedro', 'Il rosolio di cedro, liquore dolce di casa.', 'Bottiglia e bicchierini di liquore giallo con un cedro', 'tovaglia-verde', alzata=28, centro=(0, 0, 0.7), zoom=1.0)
def _():
    bottiglia(-0.55, 0.35, 0, '#f2d63c', 1.85, 0.42)
    vetro(0.35, -0.05, 0.3, 0.68, '#f4da48', gambo=True)
    vetro(0.95, 0.3, 0.3, 0.68, '#f4da48', gambo=True)
    buccia = mat('#d9d22c', 0.4, c2='#b9bc1e', scala=5, bump=0.035, bscala=14, coat=0.3)
    metti(bozzo(0.52, 0.36, 0.35, buccia, amp=0.09, freq=2.4, div=4), (-1.2, -0.3, 0.34), (0, 0, 0.5))
    limone(0.5, -0.8, 0.01, 'fetta', 1.0)
    limone(1.3, -0.45, 0.0, 'meta', 0.9)
    foglie(3, 0.2, 0.0, '#3f7a24', L=0.55, W=0.15, cx=-0.35, cy=-0.75)


@ricetta('composta-di-cotogne', 'Spicchi di mela cotogna nello sciroppo.', 'Coppa di spicchi di cotogna nello sciroppo ambrato', 'tovaglia-blu', zoom=1.2)
def _():
    z, R = ciotola('#e8e0cc', R=1.1, alto=0.62, dentro='#f6f2e8')
    liquido(0.9, z + 0.2, '#e8901c', '#d8700c', trasp=0.75)
    m = mat('#f0b83c', 0.15, c2='#d98a1e', scala=3, coat=0.8, sss=0.5, bump=0.006, bscala=25)

    def mezzaluna(p, v):
        p.y += 0.55 * p.x * p.x
        return p
    me = bozzo(0.36, 0.13, 0.12, m, amp=0.04, div=4, forma=mezzaluna)
    for x, y in nel_cerchio(15, 0.66, 0.25):
        metti(me, (x, y, z + 0.24 + U(0, 0.1)), (U(-0.3, 0.3), U(-0.3, 0.3), U(0, TAU)))
    buccia = mat('#e8c32c', 0.45, c2='#c9a41e', scala=5, bump=0.02, bscala=10)
    for x, y, s in ((-1.65, 0.6, 1.0), (1.75, 0.3, 0.85)):
        metti(bozzo(0.44 * s, 0.4 * s, 0.38 * s, buccia, amp=0.1, div=4), (x, y, 0.36 * s))
        metti(tubo([(x, y, 0.7 * s), (x + 0.04, y, 0.86 * s)], 0.025, mat('#6a4a1e', 0.7)))


# ------------------------------------------------------------ dolci e pane
def tazza_latte(x, y):
    m = mat('#2f5f8f', 0.2, coat=0.5)
    metti(tornio([(0, 0), (0.34, 0), (0.44, 0.12), (0.46, 0.6), (0.43, 0.61), (0.41, 0.14), (0, 0.1)], m, 56), (x, y, 0))
    metti(toro(0.17, 0.045, m, seg=32, lati=10, arco=PI), (x + 0.46, y, 0.33), (PI / 2, -PI / 2, 0))
    liquido(0.415, 0.5, '#f4ecdc', cx=x, cy=y)


@ricetta('biscotti-da-famiglia', 'Biscotti semplici da inzuppare.', 'Biscotti dorati su un piatto con una tazza di latte', 'tovaglia-blu')
def _():
    z, R = piatto(R=1.35)
    for i, (x, y, a) in enumerate(((-0.45, 0.35, 0.3), (0.4, 0.38, -0.2), (-0.35, -0.12, -0.5), (0.45, -0.1, 0.6),
                                   (0.0, -0.48, 0.05), (0.05, 0.12, 1.2), (-0.1, 0.05, 2.3))):
        biscotto(x, y, z + (0.14 if i > 4 else 0), a, tono=i % 2 * 2)
    tazza_latte(1.6, 0.85)
    biscotto(-1.65, -0.2, 0.0, 1.1)
    briciole(50, (0.9, -1.1, 0))


@ricetta('biscotti-teneri', 'Biscotti morbidi con mandorle, canditi e marmellata.', 'Biscotti a fette con mandorle e canditi', 'legno-chiaro')
def _():
    zt, R = tagliere(3.2, 2.2)
    pasta = frolla(2)
    cand = bozzo(0.055, 0.05, 0.02, mat('#e8761a', 0.2, coat=0.8, sss=0.4), amp=0.3, div=2)
    conf = bozzo(0.09, 0.06, 0.015, mat('#a81830', 0.1, coat=0.9, trans=0.3), amp=0.4, div=3)
    for i, (x, y) in enumerate(((-0.95, 0.42), (-0.2, 0.45), (0.55, 0.42), (-0.6, -0.28), (0.18, -0.25), (0.95, -0.22), (-0.2, 0.08))):
        zz = zt + (0.2 if i == 6 else 0)
        a = U(-0.25, 0.25)
        cont = [(0.34 * math.cos(t) , (0.22 * math.sin(t) if math.sin(t) > 0 else 0.13 * math.sin(t))) for t in [TAU * k / 36 for k in range(36)]]
        metti(lastra(cont, 0.19, pasta, smusso=0.04, amp=0.04), (x, y, zz), (0, 0, a))
        for _k in range(3):
            mandorla(x + U(-0.2, 0.2), y + U(-0.06, 0.11), zz + 0.165)
        for _k in range(3):
            metti(cand, (x + U(-0.22, 0.22), y + U(-0.07, 0.13), zz + 0.197), (0, 0, U(0, 3)))
        metti(conf, (x + U(-0.15, 0.15), y + U(-0.04, 0.08), zz + 0.195), (0, 0, U(0, 3)))
    briciole(60, (0.3, -0.75, zt))
    for x in (-1.75, -1.65):
        mandorla(x, U(-0.9, -0.6), 0, s=1.2)


@ricetta('ciambelle-ossia-buccellati', 'Ciambelle lievitate al limone e marsala.', 'Ciambelline dorate con lo zucchero su un tagliere', 'tovaglia-rossa')
def _():
    zt, R = tagliere(3.3, 2.3)
    for x, y in ((-0.82, 0.42), (0.14, 0.5), (1.05, 0.38), (-0.45, -0.34), (0.55, -0.36)):
        ciambella(x, y, zt, 0.31, 0.15, 0, zucchero=90)
    ciambella(0.05, 0.08, zt + 0.19, 0.31, 0.15, 1, zucchero=90)
    limone(-1.75, -0.2, 0, 'meta', 0.9)


@ricetta('ciambella-ripiena', 'Ciambella farcita con ricotta e miele.', 'Ciambella tagliata a metà con crema bianca in mezzo e zucchero a velo', 'tovaglia-blu', alzata=36)
def _():
    z, R = piatto(R=1.55, punti=False)
    f = frolla(1)
    metti(toro(0.74, 0.37, f, seg=90, lati=24, mosso=0.05, schiaccia=0.5), (0, 0, z + 0.17))
    ripieno = mat('#fbf3dc', 0.35, c2='#f0dfae', scala=4, bump=0.025, bscala=14, sss=0.4, coat=0.2)
    metti(toro(0.75, 0.36, ripieno, seg=90, lati=20, mosso=0.14, schiaccia=0.36), (0, 0, z + 0.4))
    ciambella(0, 0, z + 0.45, 0.74, 0.37, 0, schiaccia=0.55, zucchero=1500)
    basilico(1.7, 0.7, 0.0, 3, 0.8)
    briciole(30, (0.6, -1.25, 0))


@ricetta('ciarlotta', 'Ciarlotta di pan di Spagna, conserva di frutta e crema.', 'Dolce a cupola rivestito di fette di pan di Spagna con la crema', 'tovaglia-ocra', alzata=34, centro=(0, 0, 0.4))
def _():
    z, R = piatto(R=1.5)
    crema(1.0, 0.03, '#f4cc52', z, lucido=0.5, mosso=0.008)
    pan = mat('#f0c872', 0.7, c2='#dca850', scala=8, bump=0.03, bscala=22, sss=0.3)
    conf = mat('#b81c34', 0.1, c2='#84101e', scala=5, coat=0.9, trans=0.2)
    n = 18
    for i in range(n):
        a = TAU * i / n
        metti(scatola(0.1, 0.235, 0.78, pan, 0.04), (0.73 * math.cos(a), 0.73 * math.sin(a), z + 0.02), (0, -0.09, a))
        metti(scatola(0.03, 0.03, 0.76, conf, 0.01), (0.76 * math.cos(a + TAU / n / 2), 0.76 * math.sin(a + TAU / n / 2), z + 0.03), (0, -0.09, a + TAU / n / 2))
    mucchio(0.71, 0.24, pan, z + 0.76, mosso=0.02)
    crema(0.36, 0.1, '#f6d262', z + 0.93, lucido=0.5, mosso=0.015)
    for x, y in ((0, 0), (0.17, 0.12), (-0.18, 0.08)):
        metti(bozzo(0.09, 0.09, 0.09, conf, amp=0.05, div=4), (x, y, z + 1.08))
    posata(1.9, -0.1, 0, 1.5)


@ricetta('budino-di-riso', 'Budino di riso con uvetta e canditi.', 'Budino di riso dorato a cupola con uvetta e canditi', 'tovaglia-rossa', alzata=34, centro=(0, 0, 0.35), zoom=1.05)
def _():
    z, R = piatto(R=1.5)
    budino_cupola(0, 0, z, 0.86, 0.7)
    grani(260, 0.66, 0.06, z + 0.69, '#f4dc98', lucido=0.6)
    polvere(160, 0.66, z + 0.76, '#fdfbf4', h=0.05, r=0.009)
    posata(1.9, -0.1, 0, 1.5, 'cucchiaio')


@ricetta('latte-brule', 'Latte brûlé col caramello.', 'Budino di latte color crema coperto di caramello scuro', 'tovaglia-blu', alzata=34, centro=(0, 0, 0.3), zoom=1.2)
def _():
    z, R = piatto(R=1.4)
    flan(0, 0, z, 0.74, 0.62)
    posata(1.75, -0.1, 0, 1.5, 'cucchiaio')


@ricetta('crema', 'La crema di latte, zucchero e tuorli.', 'Coppetta di crema gialla con due biscotti accanto', 'tovaglia-verde', zoom=1.25, alzata=46)
def _():
    zc, rc = coppetta(0, 0.05, 0.95, 0.62)
    crema(0.89, 0.07, '#f6c938', zc - 0.04, 0, 0.05, c2='#f2bd28', lucido=0.45, mosso=0.02)
    basilico(0.0, 0.1, zc + 0.08, 2, 0.6)
    biscotto(1.45, -0.25, 0.0, 1.2, tono=2)
    biscotto(1.4, -0.1, 0.14, 0.6, tono=0)
    metti(bozzo(0.05, 0.3, 0.05, mat('#3a2010', 0.5), amp=0.3, freq=4, div=3), (-1.4, -0.2, 0.05), (0, 0, 0.7))
    uovo(-1.5, 0.75, 0, 0.8, guscio=True)


@ricetta('dolcetti-con-cioccolato', 'Dolcetti nei pirottini coperti di cioccolato al latte.', 'Dolcetti in pirottini di carta con la copertura di cioccolato', 'legno-chiaro', zoom=1.05)
def _():
    zt, R = tagliere(3.0, 2.3)
    for x, y in ((-0.78, 0.45), (0.04, 0.55), (0.86, 0.45), (-0.45, -0.22), (0.45, -0.24), (-1.1, -0.35), (1.12, -0.3)):
        pirottino(x, y, zt, 0.37)
    for x, y, _a in ((0.0, -0.85, 0), (0.3, -0.95, 0), (-0.25, -0.95, 0)):
        metti(scatola(0.2, 0.2, 0.09, mat('#4a2412', 0.2, coat=0.6), 0.025), (x, y, zt), (0, 0, U(0, 3)))


@ricetta('fichi-mandorlati', 'Fichi secchi ripieni di mandorla, con scorze di agrumi e alloro.', 'Fichi secchi con una mandorla sopra e foglie di alloro', 'legno', zoom=1.05)
def _():
    zt, R = tagliere(3.0, 3.0, tondo=True)
    scorza = mat('#f09418', 0.35, c2='#e8c21e', scala=3, coat=0.4, bump=0.01, bscala=40)
    for i, (x, y) in enumerate(((-0.7, 0.5), (0.05, 0.68), (0.75, 0.45), (-0.85, -0.2), (-0.1, 0.05), (0.7, -0.12), (-0.4, -0.7), (0.38, -0.68))):
        fico(x, y, zt, U(0, TAU), 0.92)
    fico(0.3, 0.3, zt + 0.21, 0.8, 0.9)
    for x, y in ((-0.45, 0.15), (0.42, -0.3), (0.0, 0.4), (-0.6, -0.55), (1.0, 0.15)):
        a = U(0, TAU)
        metti(nastro([(x, y, zt + 0.04), (x + 0.12 * math.cos(a), y + 0.12 * math.sin(a), zt + 0.1), (x + 0.25 * math.cos(a + 0.8), y + 0.25 * math.sin(a + 0.8), zt + 0.05)], 0.05, 0.015, scorza, torsione=3))
    for x, y, a in ((-1.1, 0.55, 2.4), (1.1, 0.6, 0.7), (1.05, -0.65, -0.6), (-1.1, -0.6, 3.8)):
        alloro(x, y, zt, a, 1.0)


@ricetta('purceddhruzzi', 'Purceddhruzzi col miele, mandorle e pinoli.', 'Montagnetta di gnocchetti fritti lucidi di miele con confettini colorati', 'tovaglia-rossa', alzata=38, centro=(0, 0, 0.35), zoom=1.05)
def _():
    z, R = piatto(R=1.5)
    liquido(0.92, z - 0.006, '#c8780a', trasp=0.7)
    fritti_miele(0, 0, z, 0.9, 0.66, 175)
    tondi(16, 0.55, z + 0.62, 0.035, '#ecd08a', schiaccia=(1.6, 0.8, 0.8), sparso=True, h=0.2)
    for x, y in ((-1.8, 0.7), (1.85, 0.4)):
        foglie(3, 0.15, 0.0, '#3f7a24', L=0.55, W=0.16, cx=x, cy=y)
        metti(bozzo(0.28, 0.28, 0.25, mat('#f08a12', 0.35, c2='#e47608', scala=8, bump=0.008, bscala=50, coat=0.4), amp=0.02, div=4), (x, y + 0.1, 0.26))


@ricetta('plum-cake', 'Plum cake con mela, noci e uvetta.', 'Plum cake con due fette tagliate che mostrano mela e noci', 'tovaglia-blu', alzata=38, centro=(0.1, 0, 0.3), zoom=1.02)
def _():
    zt, R = tagliere(3.4, 2.1)
    plumcake(-0.75, 0.3, zt)
    briciole(60, (0.5, -0.8, zt))


@ricetta('puddhiche-cu-loe', 'Puddhiche di Pasqua con l\'uovo dentro.', "Pani a cestino e a stella con un uovo intero nel mezzo", 'legno', zoom=1.02)
def _():
    zt, R = tagliere(3.5, 2.4)
    puddhica(-0.8, 0.25, zt, s=1.0)
    puddhica(0.75, 0.35, zt, stella=True, s=1.05)
    puddhica(0.05, -0.55, zt, s=0.78)
    polvere(200, 1.4, zt, '#fbf6e8', r=0.01)


@ricetta('salame-di-nutella', 'Salame dolce di biscotti, nocciole e Nutella.', 'Salame di cioccolato affettato con pezzetti di biscotto', 'tovaglia-verde')
def _():
    zt, R = tagliere(3.3, 2.3)
    salame(0, 0, zt)
    briciole(90, (0.2, -0.8, zt), '#a8702c')
    for x, y in ((1.35, -0.55), (1.5, -0.3), (1.25, -0.8)):
        metti(bozzo(0.11, 0.11, 0.1, mat('#b97a34', 0.4, c2='#8a521c', scala=10, coat=0.3), amp=0.03, div=4), (x, y, zt + 0.1))


def fetta_in_piatto(x, y, strati, R=0.95, apertura=0.72):
    metti(tornio([(0, 0.01), (0.62, 0.01), (0.86, 0.09), (0.84, 0.11), (0.6, 0.05), (0, 0.045)], mat('#f4f0e6', 0.18, coat=0.5), 72), (x, y, 0))
    return fetta_torta(x - 0.45, y, 0.05, R, strati, apertura, ang=0.0)


@ricetta('torta-al-cioccolato', 'Torta al cacao farcita con Nutella e mascarpone.', 'Torta al cioccolato a strati con una fetta tagliata', 'tovaglia-blu', alzata=34, centro=(0.15, 0, 0.35), zoom=0.9)
def _():
    pan = mat('#5a2e16', 0.75, c2='#3f1c0a', scala=10, bump=0.035, bscala=24)
    farcia = mat('#c98f55', 0.3, c2='#a86a34', scala=4, coat=0.4, bump=0.01, bscala=12)
    ciocco = mat('#3a1a0a', 0.12, c2='#4a240e', scala=2, coat=0.9, bump=0.012, bscala=6)
    strati = [(0.2, pan), (0.08, farcia), (0.2, pan), (0.08, farcia), (0.2, pan), (0.07, ciocco)]
    metti(tornio([(0, 0), (1.2, 0), (1.28, 0.06), (0, 0.06)], mat('#f4f0e6', 0.18, coat=0.5), 96), (-0.45, 0.2, 0))
    zz = torta(-0.45, 0.2, 0.06, 1.02, strati, taglio=0.85, a_taglio=-0.75)
    for k in range(11):
        a = -0.75 + 0.6 + k * (TAU - 1.2) / 10
        metti(bozzo(0.1, 0.1, 0.085, farcia, amp=0.12, freq=3, div=3), (-0.45 + 0.8 * math.cos(a), 0.2 + 0.8 * math.sin(a), zz + 0.06))
    fetta_in_piatto(1.42, -0.55, strati, 0.95, 0.72)
    briciole(30, (0.6, -1.1, 0), '#4a2412')


@ricetta('torta-cacao-cuore-di-cocco', 'Torta al cacao con il ripieno di cocco.', 'Torta al cacao con una fetta che mostra il cuore bianco di cocco', 'legno-chiaro', alzata=34, centro=(0.15, 0, 0.3), zoom=0.9)
def _():
    pan = mat('#5a2e16', 0.75, c2='#3f1c0a', scala=10, bump=0.035, bscala=24)
    cocco = mat('#f8f3e4', 0.8, c2='#e8ddc0', scala=16, bump=0.04, bscala=34, sss=0.3)
    strati = [(0.2, pan), (0.24, cocco), (0.22, pan)]
    metti(tornio([(0, 0), (1.2, 0), (1.28, 0.06), (0, 0.06)], mat('#f4f0e6', 0.18, coat=0.5), 96), (-0.45, 0.2, 0))
    zz = torta(-0.45, 0.2, 0.06, 1.02, strati, taglio=0.9, a_taglio=-0.75)
    polvere(700, 0.95, zz, '#fbf8ee', cx=-0.45, cy=0.2, r=0.009)
    fetta_in_piatto(1.42, -0.55, strati, 0.95, 0.72)
    briciole(30, (0.6, -1.1, 0), '#4a2412')


@ricetta('torta-di-ricotta', 'Torta di ricotta e mandorle su base di pasta.', 'Crostata di ricotta chiara con mandorle e zucchero a velo', 'tovaglia-rossa', zoom=1.08)
def _():
    ripieno = mat('#f8e4a4', 0.45, c2='#e8b95a', scala=2.2, sss=0.4, coat=0.2, soglia=(0.5, 0.72), bump=0.012, bscala=20)
    z = crostata(0, 0, 0, 1.2, ripieno, 0.36)
    for i in range(12):
        a = TAU * i / 12
        mandorla(0.62 * math.cos(a), 0.62 * math.sin(a), z - 0.01, pelata=True, rot=(0, 0, a), s=1.15)
    mandorla(0, 0, z, pelata=True, s=1.3)
    polvere(650, 1.0, z + 0.005, '#fdfbf4', r=0.009)
    basilico(1.7, 0.75, 0.0, 3, 0.8)


@ricetta('torta-di-zucca-gialla', 'Torta di zucca gialla con mandorle e cannella.', 'Crostata di zucca arancione spolverata di cannella', 'legno-scuro', zoom=1.02)
def _():
    ripieno = mat('#e8881c', 0.35, c2='#b9560c', scala=2.4, coat=0.3, sss=0.3, soglia=(0.46, 0.7), bump=0.02, bscala=14)
    z = crostata(-0.2, 0.05, 0, 1.15, ripieno, 0.34)
    polvere(420, 0.9, z + 0.004, '#6e3208', cx=-0.2, cy=0.05, r=0.008)
    zucca = mat('#e8741a', 0.45, c2='#c9560c', scala=4, coat=0.3)

    def coste(p, v):
        k = 1 - 0.11 * abs(math.sin(math.atan2(v.y, v.x) * 5)) ** 0.5 + 0.09
        p.x *= k
        p.y *= k
        return p
    metti(bozzo(0.52, 0.52, 0.34, zucca, amp=0.02, div=5, forma=coste), (1.75, 0.5, 0.33))
    metti(tubo([(1.75, 0.5, 0.62), (1.72, 0.5, 0.8), (1.64, 0.48, 0.88)], 0.055, mat('#6e7a2c', 0.7)))
    for x, y in ((1.4, -0.6), (1.62, -0.75)):
        mandorla(x, y, 0, s=1.3)


@ricetta('torta-rustica-mandorle', 'Torta di mandorle con confettura di pere nel mezzo.', 'Torta di mandorle a due strati con confettura, con una fetta tagliata', 'tovaglia-ocra', alzata=34, centro=(0.15, 0, 0.3), zoom=0.9)
def _():
    pasta = mat('#c8914a', 0.7, c2='#8a5422', scala=13, bump=0.045, bscala=18, soglia=(0.44, 0.6))
    conf = mat('#dc9416', 0.12, c2='#a8620a', scala=5, coat=0.9, trans=0.25)
    strati = [(0.2, pasta), (0.12, conf), (0.2, pasta)]
    metti(tornio([(0, 0), (1.2, 0), (1.28, 0.06), (0, 0.06)], mat('#f4f0e6', 0.18, coat=0.5), 96), (-0.45, 0.2, 0))
    zz = torta(-0.45, 0.2, 0.06, 1.02, strati, taglio=0.8, a_taglio=-0.75)
    polvere(900, 0.95, zz, '#fdfbf4', cx=-0.45, cy=0.2, r=0.009)
    fetta_in_piatto(1.42, -0.55, strati, 0.95, 0.68)
    for x, y in ((0.75, 0.95), (1.05, 1.05)):
        mandorla(x, y, 0, s=1.4)
