"""Immagini simil-vere dei piatti con un modello libero che gira qui, senza servizi a pagamento.

Modello: FLUX.2 [klein] 4B (black-forest-labs), licenza Apache 2.0, da huggingface.co (serve un ambiente con rete
aperta). Solo pesi safetensors: non contengono codice. In memoria ci sta una parte per volta: prima un processo
legge le descrizioni, poi un altro disegna. Su 4 processori con AMX: circa un minuto e un quarto a immagine.

  uv venv /tmp/ia && uv pip install -p /tmp/ia/bin/python torch --index-url https://download.pytorch.org/whl/cpu
  uv pip install -p /tmp/ia/bin/python diffusers transformers accelerate safetensors pillow huggingface_hub
  /tmp/ia/bin/python foto_ia.py --uscita /tmp/foto [--seme 1] [slug …]

Senza slug disegna tutti i piatti che mancano; con gli slug li rifà. Per un piatto venuto male si cambia --seme
o la sua riga in descrizioni.tsv. Quando le parole non bastano si parte da un'immagine già fatta e si chiede il cambio:
  /tmp/ia/bin/python foto_ia.py --uscita /tmp/foto --ritocca base.webp 'Add rocket and black olives on top.' frisa
(i ritocchi usati finora sono in ritocchi.tsv).
"""
import argparse
import os
import subprocess
import sys
import tempfile
import time
import zlib

import torch
from diffusers import Flux2KleinPipeline
from PIL import Image

STILE = ('. Realistic food photography of a home-cooked dish from Salento, southern Italy, %s, shallow depth of field, '
         'appetizing, natural colours. No text, no people, no hands.')
# l'ambientazione cambia da piatto a piatto (sempre la stessa per lo stesso piatto), per non avere 150 foto uguali
AMBIENTI = ['on a rustic wooden table by a window, soft daylight',
            'on a white linen tablecloth, soft daylight',
            'on an old pale stone table in a sunny courtyard',
            'on a table of hand painted southern Italian ceramic tiles, soft daylight',
            'on a dark wooden kitchen table, warm evening light']
QUI = os.path.dirname(os.path.abspath(__file__))

p = argparse.ArgumentParser()
p.add_argument('slug', nargs='*')
p.add_argument('--uscita', required=True)
p.add_argument('--modello', default='black-forest-labs/FLUX.2-klein-4B', help='nome su huggingface.co o cartella')
p.add_argument('--passi', type=int, default=4)
p.add_argument('--larghezza', type=int, default=896)
p.add_argument('--altezza', type=int, default=672)
p.add_argument('--seme', type=int, default=0)
p.add_argument('--ritocca', nargs=2, metavar=('IMMAGINE', 'RICHIESTA'), help='parte da un\'immagine e cambia solo ciò che si chiede (un solo slug)')
p.add_argument('--letture', help='uso interno: cartella delle descrizioni già lette')
a = p.parse_args()

descrizioni = dict(r.split('\t', 1) for r in open(os.path.join(QUI, 'descrizioni.tsv'), encoding='utf-8').read().splitlines()
                   if '\t' in r and not r.endswith('\t-'))
if a.ritocca and len(a.slug) != 1:
    raise SystemExit('--ritocca vuole un solo slug')
os.makedirs(a.uscita, exist_ok=True)
meta = lambda slug: os.path.join(a.uscita, slug + '.webp')
fare = a.slug or [s for s in descrizioni if not os.path.exists(meta(s))]
if not fare:
    raise SystemExit('niente da fare')
torch.set_num_threads(os.cpu_count())

if a.letture:
    # 1) le descrizioni: si carica solo il lettore di testo
    testo = Flux2KleinPipeline.from_pretrained(a.modello, transformer=None, vae=None, torch_dtype=torch.bfloat16)
    with torch.no_grad():
        for s in fare:
            frase = a.ritocca[1] if a.ritocca else descrizioni[s].rstrip('. ') + STILE % AMBIENTI[zlib.crc32(s.encode()) % len(AMBIENTI)]
            torch.save(testo.encode_prompt(prompt=frase)[0].clone(), os.path.join(a.letture, s + '.pt'))
    raise SystemExit

with tempfile.TemporaryDirectory() as letture:
    # il lettore di testo gira in un processo a parte, così la sua memoria torna libera prima di disegnare
    subprocess.run([sys.executable, __file__, *sys.argv[1:], '--letture', letture], check=True)
    # 2) il disegno: senza lettore di testo
    pipe = Flux2KleinPipeline.from_pretrained(a.modello, text_encoder=None, tokenizer=None, torch_dtype=torch.bfloat16)
    base = {'image': Image.open(a.ritocca[0]).convert('RGB')} if a.ritocca else {}
    for slug in fare:
        t = time.time()
        img = pipe(**base, prompt_embeds=torch.load(os.path.join(letture, slug + '.pt'), weights_only=True),
                   num_inference_steps=a.passi, width=a.larghezza, height=a.altezza,
                   generator=torch.Generator().manual_seed(zlib.crc32(slug.encode()) + a.seme)).images[0]
        img.save(meta(slug) + '.parte', 'WEBP', quality=84, method=6)
        os.replace(meta(slug) + '.parte', meta(slug))
        print('FATTO %s %.0f s' % (slug, time.time() - t), flush=True)
