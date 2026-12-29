# schizzo di due zeppole (anelli rigati, crema e amarena), da far rendere come foto al modello.
# uso: schizzo_zeppole.py uscita.png, poi il ritocco di ritocchi.tsv (zeppole-di-san-giuseppe)
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
random.seed(3)
W, H = 896, 672
im = Image.new('RGB', (W, H), (168, 124, 88))
d = ImageDraw.Draw(im)
d.ellipse([70, 130, 826, 640], fill=(224, 222, 216))
d.ellipse([120, 165, 776, 605], fill=(246, 244, 238))
def anello(cx, cy, R, k):
    n = 26
    for i in sorted(range(n), key=lambda i: math.sin(i / n * 6.283)):
        a = i / n * 6.283
        x, y = cx + R * math.cos(a) + random.uniform(-7, 7), cy + R * .6 * math.sin(a) + random.uniform(-6, 6)
        r = k * random.uniform(.85, 1.15)
        d.ellipse([x - r, y - r * .72 + 14, x + r, y + r * .72 + 14], fill=(150, 90, 34))
        d.ellipse([x - r, y - r * .72, x + r, y + r * .72], fill=(random.randint(196, 226), random.randint(132, 156), 52))
        d.line([(x - r * .7, y + r * .25), (x + r * .5, y - r * .5)], fill=(236, 184, 92), width=9)
        d.line([(x - r * .45, y + r * .5), (x + r * .75, y - r * .25)], fill=(160, 96, 36), width=6)
def zeppola(cx, cy, s):
    anello(cx, cy, 120 * s, 52 * s)
    for j in range(5):
        r = (86 - j * 16) * s
        y = cy - 10 - j * 15 * s
        d.ellipse([cx - r, y - r * .5, cx + r, y + r * .5], fill=(246, 214, 110) if j % 2 == 0 else (232, 190, 80))
    d.ellipse([cx - 30 * s, cy - 130 * s, cx + 30 * s, cy - 74 * s], fill=(70, 8, 22))
    d.ellipse([cx - 14 * s, cy - 122 * s, cx - 4 * s, cy - 112 * s], fill=(210, 150, 160))
zeppola(330, 380, 1.15)
zeppola(635, 420, .9)
for _ in range(260):
    x, y = random.randint(170, 740), random.randint(300, 540)
    d.ellipse([x, y, x + 3, y + 3], fill=(252, 250, 244))
im.filter(ImageFilter.GaussianBlur(1.2)).save(sys.argv[1])
