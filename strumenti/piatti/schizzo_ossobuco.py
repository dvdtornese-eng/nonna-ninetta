# schizzo di due ossibuchi visti dall'alto, da far rendere come foto al modello (nessuna foto altrui).
# uso: schizzo_ossobuco.py uscita.png, poi foto_ia.py --ritocca uscita.png 'richiesta' osso-buco (vedi ritocchi.tsv)
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
random.seed(3)
W, H = 896, 672
im = Image.new('RGB', (W, H), (150, 105, 70))
d = ImageDraw.Draw(im)
for y in range(0, H, 42):
    d.line([(0, y), (W, y + 14)], fill=(128, 88, 58), width=3)
d.ellipse([70, 110, 826, 640], fill=(226, 224, 218))
d.ellipse([120, 145, 776, 600], fill=(244, 242, 236))
d.ellipse([160, 205, 740, 545], fill=(176, 92, 38))
def blob(cx, cy, rx, ry, col, ruv=0.09):
    p = [(cx + rx * (1 + random.uniform(-ruv, ruv)) * math.cos(a / 30 * 2 * math.pi), cy + ry * (1 + random.uniform(-ruv, ruv)) * math.sin(a / 30 * 2 * math.pi)) for a in range(30)]
    d.polygon(p, fill=col)
for cx, cy in ((310, 340), (590, 395)):
    blob(cx, cy + 26, 150, 112, (88, 46, 26))          # spessore della fetta
    blob(cx, cy, 150, 112, (205, 170, 135), 0.07)      # pellicina chiara attorno
    blob(cx, cy, 136, 100, (128, 68, 38), 0.07)        # carne
    for _ in range(4):                                  # poche venature storte, non a raggiera
        a = random.uniform(0, 6.28)
        p = [(cx + 46 * math.cos(a), cy + 36 * math.sin(a))]
        for k in (.45, .7, .97):
            a += random.uniform(-.35, .35)
            p.append((cx + 135 * k * math.cos(a), cy + 98 * k * math.sin(a)))
        d.line(p, fill=(182, 138, 104), width=random.randint(4, 8), joint='curve')
    blob(cx, cy, 52, 40, (236, 224, 196), 0.12)          # anello d'osso spesso e irregolare
    blob(cx, cy, 34, 25, (112, 66, 40), 0.18)            # midollo nel foro
    blob(cx - 6, cy - 4, 16, 11, (172, 118, 74), 0.25)
for _ in range(120):
    x, y = random.randint(200, 700), random.randint(260, 500)
    d.ellipse([x, y, x + 6, y + 4], fill=random.choice([(70, 120, 45), (90, 140, 50), (225, 190, 60)]))
im.filter(ImageFilter.GaussianBlur(1.2)).save(sys.argv[1])
