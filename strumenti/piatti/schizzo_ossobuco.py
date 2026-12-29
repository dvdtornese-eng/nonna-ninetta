# schizzo di due ossibuchi, da far rendere come foto al modello (nessuna foto altrui).
# uso: schizzo_ossobuco.py uscita.png, poi i passi di ritocchi.tsv (osso-buco, nell'ordine)
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
random.seed(11)
W, H = 896, 672
im = Image.new('RGB', (W, H), (150, 105, 70))
d = ImageDraw.Draw(im)
for y in range(0, H, 42):
    d.line([(0, y), (W, y + 14)], fill=(128, 88, 58), width=3)
d.ellipse([60, 100, 836, 650], fill=(226, 224, 218))
d.ellipse([110, 135, 786, 610], fill=(244, 242, 236))
d.ellipse([140, 200, 760, 570], fill=(196, 116, 40))
def blob(cx, cy, rx, ry, col, ruv):
    p = [(cx + rx * (1 + random.uniform(-ruv, ruv)) * math.cos(a / 18 * 6.283), cy + ry * (1 + random.uniform(-ruv, ruv)) * math.sin(a / 18 * 6.283)) for a in range(18)]
    d.polygon(p, fill=col)
def fetta(cx, cy):
    for dy in range(48, 0, -6):
        random.seed(cx)
        blob(cx, cy + dy, 140, 98, (150, 92, 52), .1)
    random.seed(cx)
    blob(cx, cy, 140, 98, (232, 196, 150), .1)          # pellicina e tessuto connettivo
    for mx, my, rx, ry in ((-62, -30, 66, 46), (52, -40, 70, 40), (68, 30, 58, 50), (-40, 42, 80, 40), (-84, 14, 46, 40)):
        blob(cx + mx, cy + my, rx, ry, random.choice([(168, 100, 56), (152, 88, 48), (180, 112, 64)]), .16)  # fasci di muscolo
    ox, oy = cx + 18, cy - 4
    d.ellipse([ox - 46, oy - 26, ox + 46, oy + 38], fill=(176, 150, 112))   # spessore dell'osso
    d.ellipse([ox - 46, oy - 36, ox + 46, oy + 28], fill=(240, 232, 208))   # osso
    d.ellipse([ox - 27, oy - 24, ox + 27, oy + 16], fill=(120, 72, 44))     # foro
    blob(ox, oy + 2, 22, 13, (176, 112, 70), .25)                           # midollo
fetta(300, 325)
fetta(585, 405)
random.seed(5)
for _ in range(110):
    x, y = random.randint(200, 700), random.randint(260, 520)
    d.ellipse([x, y, x + 6, y + 4], fill=random.choice([(70, 120, 45), (90, 140, 50), (228, 196, 60)]))
im.filter(ImageFilter.GaussianBlur(1.3)).save(sys.argv[1])
