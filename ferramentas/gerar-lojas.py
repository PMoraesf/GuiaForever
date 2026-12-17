# Junta o que os comerciantes vendem sem limite (preco, tipo de loja) e quem vende, em referencias/caminhos/lojas.txt.
# O gerar-caminhos.js le dali. Uso: python -I ferramentas/gerar-lojas.py <a mesma pasta do gerar-npcs.py> <raiz> <PrecosBlizzard.lua>
# Fontes: CMaNGOS classic-db (GPL-2.0): npc_vendor, npc_vendor_template, creature_template, item_template; lugares e lados: Polestar (GPL-3.0).
import re, sys, runpy, os, collections
g = runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'gerar-npcs.py'), run_name='lojas')
P, B, S, N, C, lado, vistos, linhas, gzip = (g[k] for k in ('P', 'B', 'S', 'N', 'C', 'lado', 'vende', 'linhas', 'gzip'))
cols, rows, on = {}, collections.defaultdict(list), None
for l in gzip.open(P + 'classic.sql.gz', 'rt', encoding='utf8', errors='replace'):
    m = re.match(r'CREATE TABLE `(npc_vendor|npc_vendor_template|item_template)` ', l)
    if m: on = m[1]; cols[on] = []
    elif on and l.startswith('  `'): cols[on].append(l.split('`')[1])
    elif on and l.startswith(')'): on = None
    m = re.match(r'INSERT INTO `(npc_vendor|npc_vendor_template|item_template)` ', l)
    if m:
        for v in linhas(l[l.index('VALUES') + 6:]):
            if len(v) == len(cols[m[1]]): rows[m[1]].append(dict(zip(cols[m[1]], v)))
I = {int(i['entry']): i for i in rows['item_template']}
porT = collections.defaultdict(list)
for i, c in C.items():
    if c.get('VendorTemplateId', '0') != '0': porT[c['VendorTemplateId']].append(i)
V = collections.defaultdict(set)                # item -> quem vende sem limite e sem condicao
for v in rows['npc_vendor']:
    if v['maxcount'] == '0' and v['condition_id'] == '0': V[int(v['item'])].add(int(v['entry']))
for v in rows['npc_vendor_template']:
    if v['maxcount'] == '0' and v['condition_id'] == '0': V[int(v['item'])].update(porT[v['entry']])
tit = lambda i: ((N.get(i) or {}).get('subname') or (C[i]['SubName'].strip("'") if i in C else '') or '')
# So o que se vende na pilha do Leilao (o robo mede o giro). Dos mais especificos para os mais gerais.
P111 = open(sys.argv[3], encoding='utf8').read(); merc = {int(x) for t in re.findall(r'"(\d+:\d+:\d+:\d+:\d+[^"]*)"', P111) for x in re.findall(r'(?:^|,)(\d+):', t)}
TIPO = [(3, 'Poison|Shady'), (4, 'Reagent|Arcane Goods'), (5, 'Tailoring'), (6, 'Alchemy'), (7, 'Cooking|Cook'), (8, 'Blacksmith|Smithing'), (9, 'Engineering'), (10, 'Enchanting'),
        (11, 'Fishing'), (14, 'Leatherwork'), (12, 'Bowyer|Gunsmith|Fletcher|Bow Merchant|Gun Merchant'), (2, 'Bartender|Barmaid'), (13, 'General|Trade'), (1, 'Innkeeper|Food|Baker|Butcher|Fruit|Fish|Meat|Mushroom')]
FESTA = [(15, 'Smokywood'), (16, 'Firework')]
CERTO = {4470: 13, 7228: 1, 2880: 8, 3466: 8, 3857: 8, 18567: 8}   # madeira simples e de mercadorias gerais; sorvete e comida
def tipoDe(i, vs):
    t = [tit(v) for v in vs]; n = len(t) or 1
    for cod, r in FESTA:
        if sum(bool(re.search(r, x)) for x in t) > n / 2: return cod, True
    if sum('Innkeeper' in x for x in t) >= n * .2: return 1, False        # o taberneiro esta em toda cidade
    q = {cod: sum(bool(re.search(r, x)) for x in t) for cod, r in TIPO}
    if q[12] >= n * .1 and I[i]['class'] == '6': return 12, False
    if i in CERTO: return CERTO[i], False
    melhor = max((c for c in q if c not in (13, 1, 12)), key=lambda c: q[c])
    if q[melhor] >= n * .1: return melhor, False
    return max((13, 1), key=lambda c: q[c]), False
itens, quem = {}, collections.defaultdict(set)
for i in sorted(V):
    vs = {v for v in V[i] if v in S and v in N and not re.search(r'Darkmoon|Cool Guy|Argent Dawn|Drunk', tit(v)) and not re.search(r'^(?:Crate|Basket) of|Bot$|-Tron', N[v]['name'])}
    if i not in merc or i not in I or len(vs) < 4 or i in (858, 3385): continue        # pocao pronta tem estoque limitado no jogo
    cod, festa = tipoDe(i, vs); itens[i] = (int(I[i]['BuyPrice']) / max(1, int(I[i]['BuyCount'])), cod, festa)
    for v in vs: quem[v].add(i)
for v, l in vistos.items():
    if v in quem: quem[v] |= l & set(itens)
conj = sorted({tuple(sorted(x)) for x in quem.values()}); num = {c: k + 1 for k, c in enumerate(conj)}
with open(B + 'referencias/caminhos/lojas.txt', 'w', encoding='utf8', newline='\n') as f:
    # I item preco(0 = festa: so vale se a pessoa viu na loja) tipo | C itens | V npc lado conjunto
    for i, (p, cod, festa) in itens.items(): f.write('I %d %s %d\n' % (i, '0' if festa else ('%g' % p), cod))
    for c in conj: f.write('C ' + '.'.join(map(str, c)) + '\n')
    for v in sorted(quem): f.write('V %d %d %d\n' % (v, lado(v), num[tuple(sorted(quem[v]))]))
print('itens', len(itens), 'conjuntos', len(conj), 'vendedores', len(quem))
for cod in range(1, 17): print(cod, [I[i]['name'].strip("'") for i in itens if itens[i][1] == cod][:14])
