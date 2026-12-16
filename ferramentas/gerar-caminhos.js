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
  saida.estradas[c] = linhas.map(z).join('|'); saida.emendas[c] = em.map(e => z([V[e.a], V[e.b]])).concat(extras.map(z)).join('|');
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
const linhasM = []; let nIni = 0, nObj = 0;
for (const q of j('quest')) {
  // Festas do ano, devolucao de livros, campos de batalha: existem, mas nao sao missao de subir de nivel. Ficam sem exclamacao (o caminho para entregar continua).
  const extra = (!q.zone_area && (!q.level || q.level - (q.min_level || 0) > 12)) || [2597, 3277, 3358].includes(q.zone_area) || (q.id >= 9259 && q.id <= 9265);
  const a = extra ? [] : refs(ini.get(q.id)), b = refs(fim.get(q.id)); if (!a.length && !b.length) continue;
  const p = (pre.get(q.id) || []).filter(x => !x.breadcrumb && x.pre > 0), qualquer = p.some(x => x.mode === 'any');
  let o = ''; for (const t of obj.get(q.id) || []) { const ks = t.kind === 'item' ? fonte.get(t.target) || [] : [(t.kind === 'object' ? 'o' : 'n') + t.target]; const ps = ks.flatMap(k => pos.get(k) || []); if (ps.length) { const d = denso(ps); o = [d.map, Math.round(d.x), Math.round(d.y)].join('.'); nObj++; break; } }
  if (a.length) nIni++;
  // id, nivel, nivel minimo, lado, classes, racas, repete, quem da, quem recebe, precisa antes (! = basta uma), lugar do objetivo
  linhasM.push([q.id, q.level || 0, q.min_level || 0, q.side || 0, q.classes || 0, q.races || 0, q.repeatable ? 1 : 0, [...new Set(a)].join('.'), [...new Set(b)].join('.'), (qualquer ? '!' : '') + [...new Set(p.map(x => x.pre))].join('.'), o].join(',').replace(/,+$/, ''));
}
const quemTxt = [...quem.keys()].map(k => { const ps = pos.get(k), u = ps.length > 1 ? denso(ps) : ps[0]; return [u.map, Math.round(u.x), Math.round(u.y)].join(','); }).join(';');
console.log('missoes', linhasM.length, 'com quem da', nIni, 'com lugar do objetivo', nObj, 'personagens', quem.size);

const L = ['', '-- CAMINHOS (gerado por ferramentas/gerar-caminhos.js)',
  '-- Estradas: Mapzeroth, (c) 2026 tr0tsky, licenca MIT, https://github.com/tr0tsky0/Mapzeroth',
  '-- Missoes: base aberta do Polestar (GPL-3.0), https://github.com/Polestar-Guides/polestar, com pfQuest (MIT), CMaNGOS, VMaNGOS, ForeverTDB, EG Link (CC BY 4.0) e QuestieDB',
  'ns.CAMINHOS = { estradas = {}, emendas = {} }'];
for (const c in saida.estradas) { L.push(`ns.CAMINHOS.estradas[${c}] = "${saida.estradas[c]}"`, `ns.CAMINHOS.emendas[${c}] = "${saida.emendas[c]}"`); }
L.push(`ns.CAMINHOS.quem = "${quemTxt}"`, `ns.CAMINHOS.missoes = "${linhasM.join(';')}"`, '-- FIM CAMINHOS', '');
const arq = path.join(B, 'addon/GuiaForever/Dados.lua'); let t = fs.readFileSync(arq, 'utf8').replace(/\r?\n-- CAMINHOS \(gerado[\s\S]*?-- FIM CAMINHOS\r?\n/, '');
const nl = t.includes('\r\n') ? '\r\n' : '\n'; fs.writeFileSync(arq, t.replace(/\s*$/, nl) + L.join(nl)); console.log('bloco', Math.round(L.join('\n').length / 1024), 'KB');
