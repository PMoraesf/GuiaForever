// Gera o bloco CAMINHOS no fim do Dados.lua: estradas (Mapzeroth, MIT) e missoes (base do Polestar, GPL-3.0).
// So le numeros das fontes em referencias/caminhos. Uso: node ferramentas/gerar-caminhos.js
const fs = require('fs'), path = require('path');
const B = path.join(__dirname, '..'), R = path.join(B, 'referencias/caminhos/'), ler = f => fs.readFileSync(R + f, 'utf8');
const j = f => ler(f + '.jsonl').trim().split('\n').map(x => JSON.parse(x));
const quadros = j('ui_map');

// ---- Estradas e ruas, em jardas do mundo (x norte, y oeste) ----
function listas(txt, quais) {
  const r = {}; let c = null, ok = false, a;
  for (const l of txt.split(/\r?\n/)) {
    if (a = l.match(/^addon\.(\w+)/)) { ok = quais.includes(a[1]); c = null; }
    else if (a = l.match(/^    \[(\d+)\]/)) { c = ok ? a[1] : null; if (c) r[c] = r[c] || []; }
    else if (c && (a = l.match(/^\s+\{ ([-\d., ]+)/))) r[c].push(a[1].split(',').map(Number).filter(v => !Number.isNaN(v)));
  }
  return r;
}
const est = listas(ler('estradas.txt'), ['RoadData']), cid = listas(ler('cidades.txt'), ['CityPaths']);
for (const m in cid) {
  if (m === '1458') continue;                                        // Cidade Baixa fica debaixo da terra: as ruas cruzariam as ruinas
  const q = quadros.find(x => x.ui_map === +m); if (!q) { console.log('sem quadro', m); continue; }
  for (const r of cid[m]) { const n = []; for (let i = 0; i + 1 < r.length; i += 2) n.push(q.top + r[i + 1] * (q.bottom - q.top), q.left + r[i] * (q.right - q.left)); est[q.map].push(n); }
}
// Paredes (so aqui, para validar as emendas): linhas de celulas, pares (vao, bloqueado).
const DIG = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_', par = {};
{ let c = null, on = false, a; for (const l of ler('paredes.txt').split(/\r?\n/)) {
  if (/^addon\./.test(l)) { on = /RoadBlocked/.test(l); c = null; }
  if (on && (a = l.match(/^    \[(\d+)\] = \{ r0 = (\d+)/))) { c = a[1]; par[c] = { r0: +a[2], l: [] }; continue; }
  if (c) for (const s of l.matchAll(/"([^"]*)"/g)) par[c].l.push(s[1]);
} }
const dec = s => { const o = []; let v = 0, m = 1; for (const ch of s) { const d = DIG.indexOf(ch); if (d >= 32) { v += (d - 32) * m; m *= 32; } else { o.push(v + d * m); v = 0; m = 1; } } return o; };
const trilhas = {}; { let c = null, on = false, a; for (const l of ler('paredes.txt').split(/\r?\n/)) { if (/^addon\./.test(l)) { on = /RoadTrails/.test(l); c = null; } if (on && (a = l.match(/^    \[(\d+)\] = \{/))) { c = a[1]; trilhas[c] = []; } if (on && c) for (const s of l.matchAll(/"([^"]*)"/g)) trilhas[c].push(s[1]); } }
const cache = {}; const preso = (c, x, y) => {
  const p = par[c], r = Math.floor((17066.666666 - x) / 4.166667), k = Math.floor((17066.666666 - y) / 4.166667), id = c + ':' + r;
  if (!p) return false; if (!(id in cache)) { const n = dec(p.l[r - p.r0] || ''), o = []; let q = 0; for (let i = 0; i + 1 < n.length; i += 2) { q += n[i]; o.push([q, q + n[i + 1]]); q += n[i + 1]; } cache[id] = o; }
  return cache[id].some(([a, b]) => k >= a && k < b); };
const cruza = (c, a, b) => { const d = Math.hypot(a[0] - b[0], a[1] - b[1]), n = Math.ceil(d / 2.5); let s = 0; for (let i = 1; i < n; i++) { const t = i / n; if (t * d < 10 || (1 - t) * d < 10) continue; if (preso(c, a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)) s++; } return s > 0; };

const LIGA = 150, saida = { estradas: {}, emendas: {} };
for (const c in est) {
  const id = new Map(), V = [], pai = []; const no = (x, y) => { const k = x + ',' + y; if (!id.has(k)) { id.set(k, V.length); V.push([x, y]); pai.push(pai.length); } return id.get(k); };
  const f = x => { while (pai[x] !== x) x = pai[x] = pai[pai[x]]; return x; };
  const linhas = est[c].map(r => { const p = []; for (let i = 0; i + 1 < r.length; i += 2) { const q = [Math.round(r[i]), Math.round(r[i + 1])]; if (!p.length || p.at(-1)[0] !== q[0] || p.at(-1)[1] !== q[1]) p.push(q); } return p; }).filter(p => p.length > 1);
  for (const p of linhas) for (let i = 1; i < p.length; i++) pai[f(no(...p[i - 1]))] = f(no(...p[i]));
  const grupos0 = new Set(V.map((_, i) => f(i))).size, g = V.map((_, i) => f(i)), q = new Map(), cand = [];
  V.forEach((v, i) => { const k = Math.floor(v[0] / LIGA) + ',' + Math.floor(v[1] / LIGA); (q.get(k) || q.set(k, []).get(k)).push(i); });
  V.forEach((v, i) => { const a = Math.floor(v[0] / LIGA), b = Math.floor(v[1] / LIGA); for (let x = -1; x < 2; x++) for (let y = -1; y < 2; y++) for (const k of q.get((a + x) + ',' + (b + y)) || []) if (k > i && g[k] !== g[i]) { const d = Math.hypot(v[0] - V[k][0], v[1] - V[k][1]); if (d <= LIGA) cand.push([d, i, k]); } });
  cand.sort((a, b) => a[0] - b[0]); const usou = {}, em = []; let barradas = 0;
  for (const [, a, b] of cand) { const k = Math.min(g[a], g[b]) + '/' + Math.max(g[a], g[b]); if ((usou[k] || 0) >= 2) continue; if (usou[k] && em.some(e => e.k === k && Math.hypot(V[e.a][0] - V[a][0], V[e.a][1] - V[a][1]) < 200)) continue; if (cruza(c, V[a], V[b])) { barradas++; continue; } usou[k] = (usou[k] || 0) + 1; em.push({ k, a, b }); pai[f(a)] = f(b); }
  const z = p => p[0].join(',') + p.slice(1).map((v, i) => ';' + (v[0] - p[i][0]) + ',' + (v[1] - p[i][1])).join('');
  // Trilhas a pe (RoadTrails): so entram os pedacos que unem dois grupos de estrada ainda separados.
  const W = V.slice(), A = W.map(() => []), nE = V.length, idT = new Map(), liga = (a, b, w) => { A[a].push([b, w]); A[b].push([a, w]); };
  const dd = (a, b) => Math.hypot(W[a][0] - W[b][0], W[a][1] - W[b][1]);
  for (const s of trilhas[c] || []) { const n = dec(s); let r = n[0], k = n[1], u = null; for (let i = 0; i < n.length; i += 2) { if (i) { r += n[i] % 2 ? -(n[i] + 1) / 2 : n[i] / 2; k += n[i + 1] % 2 ? -(n[i + 1] + 1) / 2 : n[i + 1] / 2; } const ch = r + ',' + k; let v = idT.get(ch); if (v === undefined) { v = W.length; idT.set(ch, v); W.push([Math.round(17066.666666 - (r + 0.5) * 4.166667), Math.round(17066.666666 - (k + 0.5) * 4.166667)]); A.push([]); } if (u !== null && u !== v) liga(u, v, dd(u, v)); u = v; } }
  { const q = new Map(), T = 120; for (let i = nE; i < W.length; i++) { const k = Math.floor(W[i][0] / T) + ',' + Math.floor(W[i][1] / T); (q.get(k) || q.set(k, []).get(k)).push(i); }
    for (let i = 0; i < nE; i++) { const a = Math.floor(W[i][0] / T), b = Math.floor(W[i][1] / T), l = []; for (let x = -1; x < 2; x++) for (let y = -1; y < 2; y++) for (const k of q.get((a + x) + ',' + (b + y)) || []) { const d = dd(i, k); if (d <= T) l.push([d, k]); } l.sort((x, y) => x[0] - y[0]); let n = 0; for (const [d, k] of l) if (!cruza(c, W[i], W[k])) { liga(i, k, d); if (++n >= 2) break; } } }
  // De cada estrada sai uma onda pelas trilhas; onde duas ondas de grupos diferentes se encontram ha uma ligacao.
  const D = W.map((_, i) => i < nE ? 0 : Infinity), P = W.map(() => -1), O = W.map((_, i) => i < nE ? i : -1), H = [];
  const poe = (p, v) => { H.push([p, v]); let i = H.length - 1; while (i && H[(i - 1) >> 1][0] > H[i][0]) { const m = (i - 1) >> 1; [H[i], H[m]] = [H[m], H[i]]; i = m; } };
  const tira = () => { const t = H[0], u = H.pop(); if (H.length) { H[0] = u; let i = 0; for (;;) { let m = i; for (const k of [2 * i + 1, 2 * i + 2]) if (k < H.length && H[k][0] < H[m][0]) m = k; if (m === i) break; [H[i], H[m]] = [H[m], H[i]]; i = m; } } return t; };
  for (let i = 0; i < nE; i++) poe(0, i);
  while (H.length) { const [p, u] = tira(); if (p > D[u]) continue; for (const [v, w] of A[u]) if (D[u] + w < D[v]) { D[v] = D[u] + w; P[v] = u; O[v] = O[u]; poe(D[v], v); } }
  const pontes = []; for (let u = nE; u < W.length; u++) for (const [v, w] of A[u]) if (O[u] >= 0 && O[v] >= 0 && O[u] !== O[v] && f(O[u]) !== f(O[v]) && (v < nE || u < v)) pontes.push([D[u] + w + D[v], u, v]);
  pontes.sort((a, b) => a[0] - b[0]); const extras = []; let soma = 0;
  for (const [d, u, v] of pontes) { if (d > 2500 || f(O[u]) === f(O[v])) continue; pai[f(O[u])] = f(O[v]); const p = []; for (let x = u; x >= 0; x = P[x]) p.unshift(x); for (let x = v; x >= 0; x = P[x]) p.push(x); let q = p.map(i => W[i]).filter((v, i, l) => !i || v[0] !== l[i - 1][0] || v[1] !== l[i - 1][1]);
    const r = [q[0]]; for (let i = 1; i < q.length - 1; i++) if (Math.hypot(q[i][0] - r.at(-1)[0], q[i][1] - r.at(-1)[1]) >= 20 || cruza(c, r.at(-1), q[i + 1])) r.push(q[i]); r.push(q.at(-1)); extras.push(r); soma += d; }
  // Passagens por dentro da montanha, que o terreno nao mostra: Selva do Espinhaco, Dun Algaz e Domadeira.
  for (const [x, y, x2, y2] of ({ 0: [[-11283, -369, -11408, -283], [-4083, -2621, -4358, -2567]], 1: [[6860, -2115, 6902, -2298]] })[c] || []) { const u = id.get(x + ',' + y), v = id.get(x2 + ',' + y2); if (u === undefined && !extras.some(l => l.some(q => q[0] === x && q[1] === y)) || v === undefined) { console.log('PASSAGEM PERDIDA', x, y); continue; } extras.push([[x, y], [x2, y2]]); if (u !== undefined) pai[f(u)] = f(v); }
  console.log('   trilhas usadas', extras.length, 'jardas', Math.round(soma));
  saida.estradas[c] = linhas; saida.emendas[c] = em.map(e => z([V[e.a], V[e.b]])).concat(extras.map(z)).join('|');
  const cont = {}; V.forEach((_, i) => { const k = f(i); cont[k] = (cont[k] || 0) + 1; });
  console.log('continente', c, 'pontos', V.length, 'linhas', linhas.length, 'grupos', grupos0, '->', Object.keys(cont).length, 'emendas', em.length, 'barradas', barradas, 'maior grupo', (100 * Math.max(...Object.values(cont)) / V.length).toFixed(0) + '%');
}

// ---- Missoes ----
const pos = new Map(); for (const s of j('spawn')) if ([0, 1, 2991].includes(s.map)) { const k = s.kind[0] + s.id; (pos.get(k) || pos.set(k, []).get(k)).push(s); }
const junta = f => { const m = new Map(); for (const s of j(f)) (m.get(s.quest) || m.set(s.quest, []).get(s.quest)).push(s); return m; };
const ini = junta('quest_start'), fim = junta('quest_end'), pre = junta('quest_prereq'), obj = junta('quest_objective');
const fonte = new Map(); for (const s of j('item_source')) (fonte.get(s.item) || fonte.set(s.item, []).get(s.item)).push(s.kind[0] + s.id);
const denso = ps => { const g = {}; for (const p of ps) { const k = p.map + ',' + Math.round(p.x / 120) + ',' + Math.round(p.y / 120); (g[k] = g[k] || []).push(p); } const m = Object.values(g).sort((a, b) => b.length - a.length)[0]; const x = m.reduce((s, p) => s + p.x, 0) / m.length, y = m.reduce((s, p) => s + p.y, 0) / m.length; return m.reduce((a, p) => Math.hypot(p.x - x, p.y - y) < Math.hypot(a.x - x, a.y - y) ? p : a); };
const quem = new Map(), refs = l => (l || []).filter(s => s.kind !== 'item' && pos.has(s.kind[0] + s.id)).map(s => { const k = s.kind[0] + s.id; if (!quem.has(k)) quem.set(k, quem.size + 1); return quem.get(k); });
const escondidas = new Set(ler('escondidas.txt').split(/\r?\n/).filter(l => /^\d+$/.test(l)).map(Number));   // nao da para pegar no jogo
const linhasM = []; let nIni = 0, nObj = 0;
for (const q of j('quest')) {
  // Festas do ano, devolucao de livros, campos de batalha: existem, mas nao sao missao de subir de nivel. Ficam sem exclamacao (o caminho para entregar continua).
  const extra = (!q.zone_area && (!q.level || q.level - (q.min_level || 0) > 12)) || [2597, 3277, 3358].includes(q.zone_area) || (q.id >= 9259 && q.id <= 9265) || escondidas.has(q.id);
  const a = extra ? [] : refs(ini.get(q.id)), b = refs(fim.get(q.id)); if (!a.length && !b.length) continue;
  const p = (pre.get(q.id) || []).filter(x => !x.breadcrumb && x.pre > 0), qualquer = p.some(x => x.mode === 'any');
  let o = ''; for (const t of obj.get(q.id) || []) { const ks = t.kind === 'item' ? fonte.get(t.target) || [] : [(t.kind === 'object' ? 'o' : 'n') + t.target]; const ps = ks.flatMap(k => pos.get(k) || []); if (ps.length) { const d = denso(ps); o = [d.map, Math.round(d.x), Math.round(d.y)].join('.'); nObj++; break; } }
  if (a.length) nIni++;
  // id, nivel, nivel minimo, lado, classes, racas, marcas (1 repete + 2 masmorra + 4 raide), quem da, quem recebe, precisa antes (! = basta uma), lugar do objetivo
  linhasM.push([q.id, q.level || 0, q.min_level || 0, q.side || 0, q.classes || 0, q.races || 0, (q.repeatable ? 1 : 0) + (q.type === 81 ? 2 : q.type === 62 ? 4 : 0), [...new Set(a)].join('.'), [...new Set(b)].join('.'), (qualquer ? '!' : '') + [...new Set(p.map(x => x.pre))].join('.'), o].join(',').replace(/,+$/, ''));
}
// Treinadores e vendedores de material (npcs.txt, feito pelo gerar-npcs.py): entram na mesma lista de personagens.
// numero do personagem, lado (0 os dois, 1 Alianca, 2 Horda), o que faz (codigo, e ":ate onde ensina")
const npcsTxt = []; for (const l of ler('npcs.txt').split(/\r?\n/)) { const v = l.split(' '); if (v.length < 3 || !pos.has('n' + v[0])) continue; const k = 'n' + v[0]; if (!quem.has(k)) quem.set(k, quem.size + 1); npcsTxt.push([quem.get(k), v[1], v.slice(2).join('.')].join(',')); }
console.log('treinadores e vendedores', npcsTxt.length);
// Lojas (lojas.txt, feito pelo gerar-lojas.py): itens que o comerciante vende sem limite (item:preco:tipo), conjuntos de itens e quem vende (personagem, lado, conjunto).
const lojaI = [], lojaC = [], lojaV = []; for (const l of ler('lojas.txt').split(/\r?\n/)) { const v = l.split(' ');
  if (v[0] === 'I') lojaI.push(v.slice(1).join(':')); else if (v[0] === 'C') lojaC.push(v[1]);
  else if (v[0] === 'V' && pos.has('n' + v[1])) { const k = 'n' + v[1]; if (!quem.has(k)) quem.set(k, quem.size + 1); lojaV.push([quem.get(k), v[2], v[3]].join(',')); } }
console.log('itens de loja', lojaI.length, 'vendedores', lojaV.length);
// Por qual rua se chega a cada personagem: a mais perto NA ALTURA dele. Sem isso o caminho acaba do outro lado da muralha ou no pe do barranco.
// A altura da rua vem de quem esta parado em cima dela (ate 12 jardas) e corre pela propria rua ate 300 jardas: moveis e gente dentro de casa enganam menos.
const DEN = {}; for (const c in saida.estradas) {
  const N = [], A = [], id = new Map(), no = (x, y) => { const k = x.toFixed(1) + ',' + y.toFixed(1); if (!id.has(k)) { id.set(k, N.length); N.push([x, y]); A.push([]); } return id.get(k); }, q = {};
  for (const l of saida.estradas[c]) for (let i = 1; i < l.length; i++) { const [ax, ay] = l[i - 1], [bx, by] = l[i], d = Math.hypot(bx - ax, by - ay), n = Math.max(1, Math.ceil(d / 12)); let u = no(ax, ay); for (let k = 1; k <= n; k++) { const v = k === n ? no(bx, by) : no(ax + (bx - ax) * k / n, ay + (by - ay) * k / n); A[u].push([v, d / n]); A[v].push([u, d / n]); u = v; } }
  N.forEach((p, i) => { const k = Math.floor(p[0] / 20) + ',' + Math.floor(p[1] / 20); (q[k] = q[k] || []).push(i); });
  const perto = (x, y, max) => { let m = -1, d = max; const a = Math.floor(x / 20), b = Math.floor(y / 20); for (let i = -1; i < 2; i++) for (let k = -1; k < 2; k++) for (const n of q[(a + i) + ',' + (b + k)] || []) { const e = Math.hypot(N[n][0] - x, N[n][1] - y); if (e < d) { d = e; m = n; } } return m; };
  DEN[c] = { N, A, perto, z: new Map() }; }
for (const [k, ps] of pos) if (k[0] === 'n') for (const s of ps) if (typeof s.z === 'number' && DEN[s.map]) { const D = DEN[s.map], n = D.perto(s.x, s.y, 12); if (n >= 0) (D.z.get(n) || D.z.set(n, []).get(n)).push(s.z); }
const altura = (c, x, y) => { const D = DEN[c], s = D.perto(x, y, 20); if (s < 0) return null; const d = new Map([[s, 0]]), f = [s], ach = [];
  while (f.length && ach.length < 3) { let m = 0; for (let i = 1; i < f.length; i++) if (d.get(f[i]) < d.get(f[m])) m = i; const u = f.splice(m, 1)[0], du = d.get(u); if (du > 300) break; if (D.z.has(u)) { const l = D.z.get(u).slice().sort((a, b) => a - b); ach.push([du, l[Math.floor(l.length / 2)]]); } for (const [v, w] of D.A[u]) if (!d.has(v) || du + w < d.get(v)) { if (!d.has(v)) f.push(v); d.set(v, du + w); } }
  if (!ach.length) return null; let a = 0, b = 0; for (const [e, z] of ach) { const w = 1 / (e + 5) ** 2; a += z * w; b += w; } return a / b; };
let comRua = 0, mudou = 0, andares = 0; const acesso = new Map(), novos = [];
for (const k of quem.keys()) { const ps = pos.get(k), u = ps.length > 1 ? denso(ps) : ps[0], cands = [];
  (saida.estradas[u.map] || []).forEach(l => { for (let i = 1; i < l.length; i++) { const [ax, ay] = l[i - 1], [bx, by] = l[i], L2 = (bx - ax) ** 2 + (by - ay) ** 2, t = Math.max(0, Math.min(1, ((u.x - ax) * (bx - ax) + (u.y - ay) * (by - ay)) / L2)), x = Math.round(ax + t * (bx - ax)), y = Math.round(ay + t * (by - ay)), d = Math.hypot(x - u.x, y - u.y); if (d < 200) cands.push({ d, x, y, l, i }); } });
  let r = null; cands.sort((a, b) => a.d - b.d);
  for (const q of cands.slice(0, 60)) { const h = typeof u.z === 'number' ? altura(u.map, q.x, q.y, u.id) : null; q.dz = h === null ? null : u.z - h; q.custo = q.d + (q.dz === null ? 0 : Math.max(0, Math.abs(q.dz) - 8) * 8); if (!r || q.custo < r.custo) r = q; }
  if (r) { comRua++; if (r !== cands[0] && Math.hypot(r.x - cands[0].x, r.y - cands[0].y) > 30) mudou++; acesso.set(k, r); novos.push(r); } }
// Poe cada chegada dentro da linha da estrada (do fim para o comeco, para os indices valerem).
novos.sort((a, b) => b.i - a.i || 0); for (const r of novos) { const l = r.l; if (l.some(p => p[0] === r.x && p[1] === r.y)) continue; let m = 1, md = 1e9; for (let i = 1; i < l.length; i++) { const e = Math.hypot(l[i - 1][0] - r.x, l[i - 1][1] - r.y) + Math.hypot(l[i][0] - r.x, l[i][1] - r.y) - Math.hypot(l[i][0] - l[i - 1][0], l[i][1] - l[i - 1][1]); if (e < md) { md = e; m = i; } } l.splice(m, 0, [r.x, r.y]); }
// mapa, x, y, id do personagem (0 = objeto), rua x, rua y, quanto esta acima (+) ou abaixo (-) da rua
const quemTxt = [...quem.keys()].map(k => { const ps = pos.get(k), u = ps.length > 1 ? denso(ps) : ps[0], r = acesso.get(k); let dz = r && r.dz !== null && r.d < 120 && Math.abs(r.dz) >= 6 && Math.abs(r.dz) < 60 ? Math.round(r.dz) : 0; if (dz) andares++;
  return [u.map, Math.round(u.x), Math.round(u.y), k[0] === 'n' ? u.id : 0].concat(r ? [r.x, r.y] : dz ? [0, 0] : [], dz ? [dz] : []).join(','); }).join(';');
console.log('com rua', comRua, 'rua trocada pela altura', mudou, 'acima ou abaixo da rua', andares);
const novosPontos = new Set(saida.estradas[0].flatMap(l => l.map(p => p + '')));
const zz = p => p[0].join(',') + p.slice(1).map((v, i) => ';' + (v[0] - p[i][0]) + ',' + (v[1] - p[i][1])).join('');
for (const c in saida.estradas) saida.estradas[c] = saida.estradas[c].map(zz).join('|');
console.log('missoes', linhasM.length, 'com quem da', nIni, 'com lugar do objetivo', nObj, 'personagens', quem.size);

const L = ['', '-- CAMINHOS (gerado por ferramentas/gerar-caminhos.js)',
  '-- Estradas: Mapzeroth, (c) 2026 tr0tsky, licenca MIT, https://github.com/tr0tsky0/Mapzeroth',
  '-- Missoes: base aberta do Polestar (GPL-3.0), https://github.com/Polestar-Guides/polestar, com pfQuest (MIT), CMaNGOS, VMaNGOS, ForeverTDB, EG Link (CC BY 4.0) e QuestieDB',
  '-- Treinadores e vendedores: Polestar (GPL-3.0) e CMaNGOS classic-db (GPL-2.0)',
  'ns.CAMINHOS = { estradas = {}, emendas = {} }'];
for (const c in saida.estradas) { L.push(`ns.CAMINHOS.estradas[${c}] = "${saida.estradas[c]}"`, `ns.CAMINHOS.emendas[${c}] = "${saida.emendas[c]}"`); }
// Metro entre Ventobravo e Altaforja: da porta de um lado a porta do outro, no ponto de rua mais perto.
{ const v = DEN[0].N.filter(q => Number.isInteger(q[0]) && Number.isInteger(q[1]) && novosPontos.has(q + '')), p = (x, y) => v.reduce((m, q) => Math.hypot(q[0] - x, q[1] - y) < Math.hypot(m[0] - x, m[1] - y) ? q : m); L.push(`ns.CAMINHOS.metro = { [0] = "${zz([p(-8361, 529), p(-4838, -1318)])}" }`); }
L.push(`ns.CAMINHOS.quem = "${quemTxt}"`, `ns.CAMINHOS.missoes = "${linhasM.join(';')}"`, `ns.CAMINHOS.npcs = "${npcsTxt.join(';')}"`,
  `ns.CAMINHOS.lojaItens = "${lojaI.join(',')}"`, `ns.CAMINHOS.lojaConjuntos = "${lojaC.join(';')}"`, `ns.CAMINHOS.lojas = "${lojaV.join(';')}"`, '-- FIM CAMINHOS', '');
const arq = path.join(B, 'addon/GuiaForever/Dados.lua'); let t = fs.readFileSync(arq, 'utf8').replace(/\r?\n-- CAMINHOS \(gerado[\s\S]*?-- FIM CAMINHOS\r?\n/, '');
const nl = t.includes('\r\n') ? '\r\n' : '\n'; fs.writeFileSync(arq, t.replace(/\s*$/, nl) + L.join(nl)); console.log('bloco', Math.round(L.join('\n').length / 1024), 'KB');
