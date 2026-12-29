# sopra le fette già rese come foto, al posto dell'anellino: un osso col midollo (poi si ritocca ancora).
# uso: osso_midollo.py immagine uscita.png (i due centri sono scritti qui sotto)
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
random.seed(4)
im = Image.open(sys.argv[1]).convert('RGB')
def giro(cx, cy, rx, ry, ruv):
    return [(cx + rx * (1 + random.uniform(-ruv, ruv)) * math.cos(a / 22 * 6.283), cy + ry * (1 + random.uniform(-ruv, ruv)) * math.sin(a / 22 * 6.283)) for a in range(22)]
s = Image.new('RGBA', im.size, (0, 0, 0, 0))
d = ImageDraw.Draw(s)
for cx, cy in ((315, 318), (603, 397)):
    d.polygon(giro(cx, cy + 10, 68, 49, .08), fill=(120, 70, 36, 255))
    d.polygon(giro(cx, cy, 66, 47, .09), fill=(214, 190, 150, 255))
    d.polygon(giro(cx - 2, cy - 3, 57, 39, .09), fill=(238, 224, 192, 255))
    d.polygon(giro(cx, cy + 1, 38, 25, .14), fill=(96, 52, 26, 255))
    d.polygon(giro(cx + 2, cy + 6, 30, 18, .2), fill=(196, 138, 78, 255))
    d.ellipse([cx - 10, cy - 2, cx + 6, cy + 7], fill=(232, 186, 122, 255))
    for _ in range(40):
        x, y = cx + random.randint(-58, 58), cy + random.randint(-36, 36)
        d.ellipse([x, y, x + 4, y + 3], fill=(178, 140, 96, 150))
s = s.filter(ImageFilter.GaussianBlur(1.6))
im.paste(s, (0, 0), s)
im.save(sys.argv[2])
