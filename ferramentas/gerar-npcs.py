# Junta os NPCs de profissao e de classe em referencias/caminhos/npcs.txt (o gerar-caminhos.js le dali).
# Uso: python -I ferramentas/gerar-npcs.py <pasta com npc.jsonl, recorded.json, ClassTrainers.lua, prof.json e classic.sql.gz> <raiz do projeto>
# Fontes: Polestar (GPL-3.0): npc.jsonl, recorded.json, ClassTrainers.lua; CMaNGOS classic-db (GPL-2.0): creature_template.
import json, re, sys, gzip, collections, math
sys.stdout.reconfigure(encoding='utf8')
P, B = sys.argv[1] + '/', sys.argv[2] + '/'
jl = lambda f: [json.loads(l) for l in open(f, encoding='utf8')]
N = {n['id']: n for n in jl(P + 'npc.jsonl') if n.get('name')}
S = collections.defaultdict(list)
for s in jl(B + 'referencias/caminhos/spawn.jsonl'):
    if s['kind'] == 'npc' and s['map'] in (0, 1, 2991): S[s['id']].append(s)

# ---- servidor classico: quem ensina e de que tipo ----
def linhas(t):                                  # separa "(1,'a',...),(2,...)" respeitando aspas
    for m in re.finditer(r"\(((?:'(?:[^'\\]|\\.)*'|[^()'])*)\)", t): yield re.findall(r"'(?:[^'\\]|\\.)*'|[^,]+", m[1])
cols, on, C = [], 0, {}
for l in gzip.open(P + 'classic.sql.gz', 'rt', encoding='utf8', errors='replace'):
    if l.startswith('CREATE TABLE `creature_template` '): on = 1
    if on and l.startswith('  `'): cols.append(l.split('`')[1])
    if on and l.startswith(')'): on = 0
    if l.startswith('INSERT INTO `creature_template` '):
        for v in linhas(l[l.index('VALUES') + 6:]):
            if len(v) == len(cols): C[int(v[0])] = dict(zip(cols, v))
ensina = lambda i: i in C and int(C[i]['NpcFlags']) & 16 != 0
tipo = lambda i: int(C[i]['TrainerType'])

# ---- lado: pelas missoes que cada faccao da; sem faccao, pela vizinhanca ----
Q = {q['id']: q.get('side', 0) for q in jl(B + 'referencias/caminhos/quest.jsonl')}
voto = collections.defaultdict(collections.Counter)
for s in jl(B + 'referencias/caminhos/quest_start.jsonl'):
    if s['kind'] == 'npc' and s['id'] in N and N[s['id']].get('faction_template'): voto[N[s['id']]['faction_template']][Q.get(s['quest'], 0)] += 1
FIXO = {12: 1, 55: 1, 80: 1, 875: 1, 11: 1, 123: 1, 57: 1, 64: 1, 122: 1, 694: 1, 1078: 1, 1076: 1, 894: 1, 29: 2, 68: 2, 104: 2, 126: 2, 125: 2, 105: 2, 83: 2, 98: 2, 71: 2, 876: 2, 994: 1, 35: None, 120: 0, 69: 0, 474: 0, 855: 0}
def daFac(f):
    if FIXO.get(f) is not None: return FIXO[f]
    v = voto.get(f)
    if v and sum(v.values()) >= 4:
        a, h = v[1], v[2]
        if a > 3 * h and a >= 3: return 1
        if h > 3 * a and h >= 3: return 2
        if a and h: return 0
    return FIXO.get(f)
CT = {int(a): (b, c) for a, b, c in re.findall(r'npc = (\d+).*?faction = "(\w+)", classes = \{ "(\w+)" \}', open(P + 'ClassTrainers.lua', encoding='utf8').read())}
certo = {i: {'A': 1, 'H': 2, 'AH': 0}[v[0]] for i, v in CT.items()}
for i in S:
    if i in N and i not in certo and N[i].get('faction_template'):
        d = daFac(N[i]['faction_template'])
        if d is not None: certo[i] = d
def vizinhos(i):
    u = S[i][0]; a = h = n = 0
    for k, l in S.items():
        if k in certo and k != i:
            s = l[0]
            if s['map'] == u['map'] and math.hypot(s['x'] - u['x'], s['y'] - u['y']) < 120:
                a += certo[k] == 1; h += certo[k] == 2; n += 1
    return (1 if a > 2 * h else 2 if h > 2 * a else 0) if a + h >= 2 else 0
lado = lambda i: certo[i] if i in certo else vizinhos(i)

# ---- profissoes ----
PROF = [  # codigo, quem ensina, titulo simples, vende (titulo), vende (itens que so essa profissao usa)
 (1, r'Herbalis[mt]', 'Herbalist', r'Herbalis[mt].*Suppl', []),
 (2, r'Min(?:ing|er)', 'Miner', r'Mining.*Suppl', [2901]),
 (3, r'Skinn(?:ing|er)', 'Skinner', None, [7005]),
 (4, r'Fish(?:ing|erman)', 'Fisherman', r'Fishing Suppl|Fisherman Suppl', [6256, 6529]),
 (5, r'Alchem(?:y|ist)', 'Alchemist', r'Alchemy.*Suppl', [3371, 3372]),
 (6, r'Blacksmith(?:ing)?', 'Blacksmith', r'(?:Blacksmithing|Smithing).*Suppl', [2880, 3466, 3857]),
 (7, r'Enchant(?:ing|er)', 'Enchanter', r'Enchanting Suppl', [6217, 10940, 10938]),
 (8, r'Engineer(?:ing)?', 'Engineer', r'Engineering.*Suppl', [4364, 4382, 4399, 4400]),
 (9, r'Leatherworker|Leatherworking', 'Leatherworker', r'Leatherworking.*Suppl', [4289]),
 (10, r'Tailor(?:ing)?', 'Tailor', r'Tailoring.*Suppl', [2320, 2321, 4291, 8343, 14341]),
 (11, r'Cook(?:ing)?', 'Cook', r'Cooking Suppl', [2678, 2692, 3713]),
 (12, r'First Aid', None, None, []),
]
vende = collections.defaultdict(set)
for i, l in json.load(open(P + 'recorded.json', encoding='utf8'))['vendors'].items():
    for it, v in l.items():
        if v.get('trusted') or v.get('voters', 0) >= 2: vende[int(i)].add(int(it))
CLASSE = {'WARRIOR': 21, 'PALADIN': 22, 'HUNTER': 23, 'ROGUE': 24, 'PRIEST': 25, 'SHAMAN': 26, 'MAGE': 27, 'WARLOCK': 28, 'DRUID': 29}
TETO = {int(a): int(b) for a, b in re.findall(r'\[(\d+)\] = (\d+),', open(P + 'ClassTrainers.lua', encoding='utf8').read().split('RegisterClassTrainerTops')[1])}   # os das vilas do comeco: so ate o nivel 6
R = {}
def poe(i, cod, ate=0): R.setdefault(i, {}).setdefault(cod, ate)
for i in S:
    if i not in N or re.search(r'^(?:Crate|Basket) of|Bot$|-Tron', N[i]['name']) or 'Darkmoon' in (N[i].get('subname') or ''): continue
    t = N[i].get('subname') or ''
    # treinador de classe, ajudante, demonio, portal, armas
    if i in CT: poe(i, CLASSE[CT[i][1]], TETO.get(i, 0))
    if i == 3191: poe(i, 11, 75)      # Cozinheiro Torka: sem titulo na base
    m = re.fullmatch(r'(\w+) Trainer', t)
    if m and m[1].upper() in CLASSE and (i not in C or ensina(i)): poe(i, CLASSE[m[1].upper()])
    if t == 'Pet Trainer': poe(i, 23)
    if t == 'Demon Trainer': poe(i, 28)
    if t == 'Portal Trainer': poe(i, 27)
    if t == 'Weapon Master': poe(i, 30)
    for cod, quem, simples, loja, itens in PROF:
        grau = re.search(r'(Journeyman|Expert|Artisan|Master)\b.*\b(?:%s)\b' % quem, t)
        claro = grau or re.fullmatch(r'(?:Junior )?(?:%s) Trainer(?: & Supplies)?' % quem, t)
        if cod == 12: claro = claro or (t in ('Physician', 'Trauma Surgeon') and ensina(i))
        dizNao = i in C and not ensina(i)
        if (claro and not dizNao) or (t in (simples, 'Superior ' + str(simples), 'Specialty ' + str(simples)) and ensina(i) and tipo(i) == 2):
            poe(i, cod, {'Journeyman': 75, 'Expert': 150, 'Artisan': 225, 'Master': 300}[grau[1]] if grau else 0)
        if (loja and re.search(loja, t)) or vende[i] & set(itens): poe(i, cod + 50)
if __name__ == '__main__':
    out = []
    for i in sorted(R): out.append('%d %d %s' % (i, lado(i), ' '.join('%d:%d' % x if x[1] else str(x[0]) for x in sorted(R[i].items()))))
    open(B + 'referencias/caminhos/npcs.txt', 'w', encoding='utf8', newline='\n').write('\n'.join(out) + '\n')
    c = collections.Counter(k for r in R.values() for k in r); print('npcs', len(R)); print(sorted(c.items()))
    print('lados', collections.Counter(lado(i) for i in R), 'sem certeza do lado', sum(i not in certo for i in R))
    # conferencias
    pr = json.load(open(P + 'prof.json', encoding='utf8')); root = pr if '164' in pr else next(v for v in pr.values() if isinstance(v, dict) and '164' in v)
    cod = {'129': 12, '164': 6, '165': 9, '171': 5, '182': 1, '185': 11, '186': 2, '197': 10, '202': 8, '333': 7, '356': 4, '393': 3}
    for k, x in root.items():
        topo = {}
        for r in x['ranks']:
            for l, ids in r.get('trainers', {}).items():
                for i in ids: topo[i] = max(topo.get(i, 0), r['max']); (i in R and cod[k] in R[i]) or print('   FALTA', x['name'], i, N.get(i))
                for i in ids:
                    L = lado(i) if i in S else None
                    if L and L != (1 if l == 'Alliance' else 2): print('   LADO', i, N[i], l, L)
        print(x['name'], collections.Counter((N[i].get('subname'), m) for i, m in topo.items()).most_common())
    for i, (f, cl) in CT.items():
        f0 = N.get(i, {}).get('faction_template'); d = daFac(f0) if f0 else None
        if d is not None and {'A': 1, 'H': 2, 'AH': 0}[f] != d: print('   LADO classe', i, N[i]['name'], f, d, f0)
    for L in (0,): print('neutros', [(N[i]['name'], N[i].get('subname')) for i in R if lado(i) == 0][:90])
    ci = [i for i in R if S[i][0]['map'] == 0 and -9180 < S[i][0]['x'] < -8270 and 30 < S[i][0]['y'] < 1385]
    print('Ventobravo', len(ci)); [print('  ', N[i]['name'], '|', N[i].get('subname'), '|', R[i], lado(i)) for i in ci]
