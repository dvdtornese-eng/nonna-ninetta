"""Immagini simil-vere dei piatti con un modello libero che gira qui, senza servizi a pagamento.

Serve l'accesso a huggingface.co (ambiente con rete aperta). Prima di scegliere il modello leggere la licenza sulla sua scheda.

  uv venv /tmp/ia && uv pip install -p /tmp/ia/bin/python torch diffusers transformers accelerate safetensors pillow
  /tmp/ia/bin/python foto_ia.py --uscita /tmp/foto [--modello …] [--passi 4] [slug …]
"""
import argparse
import os
import time
import zlib

import torch
from diffusers import AutoPipelineForText2Image

STILE = ', realistic food photography, natural window light, rustic table, shallow depth of field'
QUI = os.path.dirname(os.path.abspath(__file__))

p = argparse.ArgumentParser()
p.add_argument('slug', nargs='*')
p.add_argument('--uscita', required=True)
p.add_argument('--modello', default='stabilityai/sdxl-turbo')
p.add_argument('--passi', type=int, default=4)
p.add_argument('--larghezza', type=int, default=768)
p.add_argument('--altezza', type=int, default=576)
p.add_argument('--seme', type=int, default=0, help='si cambia per rifare un piatto venuto male')
a = p.parse_args()

descrizioni = dict(r.split('\t', 1) for r in open(os.path.join(QUI, 'descrizioni.tsv'), encoding='utf-8').read().splitlines()
                   if '\t' in r and not r.endswith('\t-'))
os.makedirs(a.uscita, exist_ok=True)
torch.set_num_threads(os.cpu_count())
# bfloat16 per stare nei 15 GB di memoria; solo pesi safetensors, niente file che possano eseguire codice
pipe = AutoPipelineForText2Image.from_pretrained(a.modello, torch_dtype=torch.bfloat16, variant='fp16', use_safetensors=True)
for slug in (a.slug or list(descrizioni)):
    meta = os.path.join(a.uscita, slug + '.webp')
    if os.path.exists(meta) and not a.slug:
        continue
    t = time.time()
    seme = zlib.crc32(slug.encode()) + a.seme
    img = pipe(descrizioni[slug] + STILE, num_inference_steps=a.passi, guidance_scale=0.0, width=a.larghezza,
               height=a.altezza, generator=torch.Generator().manual_seed(seme)).images[0]
    img.save(meta, 'WEBP', quality=84, method=6)
    print('FATTO %s %.0f s' % (slug, time.time() - t), flush=True)
