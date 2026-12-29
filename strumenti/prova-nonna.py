#!/usr/bin/env python3
"""
Prova del ricettario di Nonna Ninetta (apps/nonna-ninetta/ricettario.php): letture, filtri, dati personali, redazione.
Aggiunge una ricetta di prova e la lascia archiviata. Solo in locale: l'utente deve essere amministratore.

    TORNIL_UTENTE=prova TORNIL_PASSWORD=... python3 strumenti/prova-nonna.py [--base http://127.0.0.1:8000]
"""
import argparse, http.cookiejar, json, os, re, sys, time, urllib.error, urllib.parse, urllib.request

ap = argparse.ArgumentParser(); ap.add_argument('--base', default='http://127.0.0.1:8000'); OPZ = ap.parse_args()
if not any(x in OPZ.base for x in ('127.0.0.1', 'localhost')): sys.exit('Solo in locale.')
UTENTE, PASSWORD = os.environ.get('TORNIL_UTENTE'), os.environ.get('TORNIL_PASSWORD')
if not UTENTE or not PASSWORD: sys.exit('Imposta TORNIL_UTENTE e TORNIL_PASSWORD.')
API = '/apps/nonna-ninetta/ricettario.php'

esiti = {'ok': 0, 'ko': 0}
def verifica(nome, condizione, dettaglio=''):
    esiti['ok' if condizione else 'ko'] += 1
    print(('  ok  ' if condizione else '  KO  ') + nome + (f'   [{str(dettaglio)[:300]}]' if not condizione else ''))

class NonSeguire(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a, **k): return None   # un rimando resta un 302, non diventa la pagina d'ingresso

def apri():
    """Un «browser» con i suoi cookie: uno per chi ha fatto l'accesso, uno per chi non l'ha fatto."""
    return urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()), NonSeguire())

def chiama(op, percorso, dati=None, csrf=None):
    intestazioni = {'Accept': 'application/json', 'Origin': OPZ.base}
    corpo = None
    if dati is not None: corpo = json.dumps(dati).encode(); intestazioni['Content-Type'] = 'application/json'
    if csrf: intestazioni['X-CSRF-Token'] = csrf
    r = urllib.request.Request(OPZ.base + percorso, data=corpo, headers=intestazioni, method='POST' if corpo is not None else 'GET')
    try:
        with op.open(r) as x:
            try: return x.status, json.loads(x.read() or b'{}')
            except ValueError: return x.status, {}   # pagina HTML: gate.php ha rimandato all'ingresso
    except urllib.error.HTTPError as e:
        try: return e.code, json.loads(e.read() or b'{}')
        except ValueError: return e.code, {}

io, ospite = apri(), apri()
_, s = chiama(io, '/api/sessione.php')
stato, a = chiama(io, '/api/accesso.php', {'utente': UTENTE, 'password': PASSWORD, 'csrf': s['csrf']})
verifica('accesso', stato == 200, a)
csrf = chiama(io, '/api/sessione.php')[1].get('csrf')
G = lambda azione, **p: chiama(io, API + '?' + urllib.parse.urlencode({'azione': azione, **p}))
P = lambda azione, dati: chiama(io, API + '?azione=' + azione, dati, csrf)

print('Letture')
stato, t = G('tutte')
ricette = t.get('ricette', [])
verifica('il ricettario ha almeno sei ricette pubblicate', stato == 200 and len(ricette) >= 6, (stato, len(ricette)))
# chi gioca non riceve fonti, note di lavoro né firme (nn_per_chi_gioca); gli avvisi sulle uova crude invece sì
interni = re.compile(r'DA VERIFICARE|redazione|Wikipedia|Gutenberg|FLUX|(la|nella) scheda|(la|le) font[ei]\b|il libro\b', re.I)
sporche = [r['slug'] for r in ricette if r.get('fonti') or 'autore_id' in r or interni.search(json.dumps(r, ensure_ascii=False))]
verifica('nessun testo interno arriva al gioco', not sporche, sporche)
crude = {r['slug'] for r in ricette if 'crud' in (r.get('verifica') or '')}
verifica('gli avvisi sulle uova crude ci sono', {'salsa-maionese', 'insalata-russa', 'pesce-lesso'} <= crude, crude)
verifica('ogni ricetta ha ingredienti e passi', all(r.get('ingredienti') and r.get('passi') for r in ricette))
verifica('la redazione è riconosciuta', t.get('redazione') is True, t.get('redazione'))
inverno = {r['slug'] for r in G('elenco', stagione='inverno')[1].get('ricette', [])}
verifica('filtro inverno: cavolo nero e cappelletti', {'cavolo-nero-per-contorno', 'cappelletti-all-uso-di-romagna'} <= inverno, inverno)
verifica('filtro estate: le melanzane sì, il cavolo nero no', (lambda e: 'petonciani-in-umido' in e and 'cavolo-nero-per-contorno' not in e)({r['slug'] for r in G('elenco', stagione='estate')[1].get('ricette', [])}))
verifica('filtro difficoltà 1: niente ricette difficili', all(r['difficolta'] <= 1 for r in G('elenco', difficolta=1)[1].get('ricette', [])))
verifica('ricerca per nome: «marmellata di arance»', [r['slug'] for r in G('elenco', q='marmellata di arance')[1].get('ricette', [])] == ['conserva-di-aranci'])
stato, sc = G('scheda', slug='zabaione')
verifica('scheda dello zabaione', stato == 200 and sc['ricetta'].get('passi'), stato)
semi = os.path.join(os.path.dirname(__file__), '../apps/nonna-ninetta/lib/semi-%s.php')
attesi = set()
for n in ('artusi-primi', 'artusi-secondi', 'artusi-dolci', 'classici'):
    attesi |= set(re.findall(r"'slug' => '([a-z0-9-]+)', 'titolo'", open(semi % n, encoding='utf-8').read()))
nel_ricettario = {r['slug'] for r in ricette if not r['slug'].startswith('prova-automatica')}
verifica('nel gioco ci sono le ricette dei semi e solo quelle', len(attesi) == 93 and nel_ricettario == attesi, (len(attesi), sorted(nel_ricettario ^ attesi)[:8]))
verifica('ricetta inventata → 404', G('scheda', slug='non-esiste')[0] == 404)
verifica('proponi: tre ricette dal ricettario', 1 <= len(G('proponi')[1].get('ricette', [])) <= 3)
# «Nonna, cosa preparo?» rispetta quello che si chiede
per_slug = {r['slug']: r for r in ricette}
def proponi(q):
    d = G('proponi', q=q)[1]
    return bool(d.get('trovate')), [per_slug[x['slug']] for x in d.get('ricette', []) if x['slug'] in per_slug]
def cibi(r): return ' ; '.join([r['titolo']] + [i['nome'] for i in r['ingredienti']])
CARNE = r'carne|manzo|vitell|maiale|agnell|pollo|cappon|coniglio|lardo|strutto|prosciutt|pancett|brodo|acciug|tonno|cozz|polpo|seppi|pesce|baccal|trigli'
ANIMALI = CARNE + r'|uov|tuorl|album|latte|burro|formagg|cacio|parmigian|pecorin|ricott|mozzarell|panna|miele|maionese'
def nel_forno(r): return re.search(r'\bforno\b|\binforn|\bsforn', ' '.join([r['titolo'], *[p['testo'] for p in r['passi']], *r.get('utensili', [])]), re.I)
def minuti(r): return (r['tempo_preparazione'] or 0) + (r['tempo_cottura'] or 0)
for q, sbagliata in [('vegetariano', lambda r: re.search(CARNE, cibi(r), re.I)),
                     ('vegano', lambda r: re.search(ANIMALI, cibi(r), re.I)),
                     ('un primo vegetariano', lambda r: r['categoria'] not in ('pasta', 'minestre', 'risotti') or re.search(CARNE, cibi(r), re.I)),
                     ('senza forno', nel_forno),
                     ('un dolce senza forno', lambda r: r['categoria'] != 'dolci' or nel_forno(r)),
                     ('senza uova e burro', lambda r: re.search(r'uov|tuorl|album|burro|sfoglia|frolla', cibi(r), re.I)),
                     ('sono celiaco', lambda r: re.search(r'farina(?! di patate)|semol|\bpane\b|pangrattat|maccheron|spaghett|orecchiett|savoiard|frolla|sfoglia', cibi(r), re.I)),
                     ('Con i ceci', lambda r: not re.search(r'\bceci\b', cibi(r), re.I)),
                     ('Qualcosa di veloce', lambda r: not (minuti(r) > 0 and minuti(r) + (r['tempo_attesa'] or 0) <= 30))]:
    trovate, scelte = proponi(q)
    verifica(f'proponi «{q}»: trova e rispetta la richiesta', trovate and scelte and not any(sbagliata(r) for r in scelte), (trovate, [r['slug'] for r in scelte]))
for q in ('con i gamberi vegano', 'un dolce veloce', 'xyz'):
    trovate, scelte = proponi(q)
    verifica(f'proponi «{q}»: dice che non trova, ma mostra qualcosa', not trovate and scelte, (trovate, [r['slug'] for r in scelte]))
attese = {'nocino': 57600, 'rosolio-di-cedro': 34560, 'conserva-di-aranci': 4320, 'vitello-tonnato': 1440,
          'ciambelle-ossia-buccellati': 960, 'biscotti-teneri': 1440, 'sapa': 1440, 'pollo-alla-cacciatora': 30}
corte = {s: per_slug.get(s, {}).get('tempo_attesa') for s, m in attese.items() if per_slug.get(s, {}).get('tempo_attesa') != m}
verifica('le attese scritte nei passi sono nella scheda', not corte, corte)
vino = [i['quantita'] for i in per_slug['purceddhruzzi-di-natale']['ingredienti'] if i['nome'] == 'Vino bianco']
verifica('dosi e avvisi nelle salentine', vino == [100] and 'raffreddare' in per_slug['zeppole-di-san-giuseppe']['consigli']
         and 'rimaste chiuse' in per_slug['zuppa-gallipolina']['consigli'], vino)

print('Dati personali')
verifica('preferita', P('stato', {'slug': 'zabaione', 'stato': 'preferita', 'attivo': True})[0] == 200)
verifica('preparazione registrata', P('preparata', {'slug': 'zabaione', 'porzioni': 2})[0] == 200)
verifica('scoperta di un territorio', P('scoperta', {'tipo': 'territorio', 'chiave': 'salento'})[0] == 200)
verifica('scoperta di tipo inventato → 422', P('scoperta', {'tipo': 'ricetta', 'chiave': 'x'})[0] == 422)
m = G('mio')[1]
verifica('il quaderno ha lo zabaione tra le preferite', 'zabaione' in json.dumps(m.get('preferite', [])), m.get('preferite'))
verifica('vecchi progressi importati', P('importa_locale', {'fatte': ['zabaione', 'sconosciuta']})[1].get('importate') == 1)
verifica('vecchi nomi corti portati alle ricette di oggi', P('importa_locale', {'fatte': ['frisa', 'sagne']})[1].get('importate') == 2)
verifica('senza gettone anti-CSRF → 403', chiama(io, API + '?azione=preparata', {'slug': 'zabaione'})[0] == 403)

print('Redazione')
cat = P('red.catalogo', {})[1]
fonte = (cat.get('fonti') or [{}])[0].get('chiave')
verifica('catalogo con fonti', bool(fonte), cat.get('fonti'))
verifica('la redazione vede ancora le fonti di una ricetta', bool(P('red.ricetta', {'slug': 'pasticciotto-leccese'})[1].get('ricetta', {}).get('fonti')))
nome = f'Prova automatica {int(time.time())}'
bozza = {'titolo': nome, 'categoria': 'legumi', 'difficolta': 1, 'stagioni': ['inverno'], 'festivita': [{'nome': 'Immacolata', 'data': '12-08'}],
         'ingredienti': [{'nome': "Olio extravergine d'oliva", 'quantita': 1, 'unita': 'cucchiaio'}],
         'passi': [{'testo': 'Prova: mescola.', 'luogo': 'focolare', 'azione': 'stir'}]}
stato, r = P('red.salva_ricetta', {'ricetta': bozza, 'nota': 'prova automatica'})
verifica('bozza salvata', stato == 200 and r.get('id'), r)
rid, slug = r.get('id'), r.get('slug')
n_olio = sum(1 for i in P('red.catalogo', {})[1].get('ingredienti', []) if i['nome'].lower() == "olio extravergine d'oliva")
verifica("l'olio scritto per nome non crea un doppione", n_olio == 1, n_olio)
nel_gioco = lambda: slug in {r['slug'] for r in G('tutte')[1].get('ricette', [])}
verifica('la bozza non è nel gioco', not nel_gioco())
stato, r = P('red.stato', {'id': rid, 'stato': 'pubblicata'})
verifica('pubblicare senza fonti → rifiutato', stato == 422 and 'fonti' in r.get('errore', ''), (stato, r))
bozza.update({'id': rid, 'fonti': [{'chiave': fonte, 'supporta': 'prova automatica'}], 'verifica': 'Prova automatica, non è una ricetta vera.'})
verifica('fonte aggiunta', P('red.salva_ricetta', {'ricetta': bozza, 'nota': 'aggiungo la fonte'})[0] == 200)
verifica('pubblicata con una fonte', P('red.stato', {'id': rid, 'stato': 'pubblicata'})[0] == 200)
verifica('ora è nel gioco', nel_gioco())
verifica('filtro festa: Immacolata', slug in {r['slug'] for r in G('elenco', festivita='immacolata')[1].get('ricette', [])})
verifica('archiviata', P('red.stato', {'id': rid, 'stato': 'archiviata'})[0] == 200)
verifica('archiviata non è più nel gioco', not nel_gioco())
verifica('le revisioni restano', len(P('red.revisioni', {'entita': 'ricetta', 'id': rid})[1].get('revisioni', [])) >= 4)

print('Senza accesso')
csrf_ospite = chiama(ospite, '/api/sessione.php')[1].get('csrf')
verifica('redazione senza accesso: rifiutata', not chiama(ospite, API + '?azione=red.elenco', {}, csrf_ospite)[1].get('ok'))
verifica('dati personali senza accesso: rifiutati', not chiama(ospite, API + '?azione=mio')[1].get('ok'))

print(f"\n{esiti['ok']} ok, {esiti['ko']} non riuscite")
sys.exit(1 if esiti['ko'] else 0)
