// Robo de precos do Guia Forever (roda no GitHub, de meia em meia hora).
// Baixa todas as casas de leilao do WoW Forever no servico da Blizzard, atualiza a linha de base
// e os recordes de cada casa e grava um arquivo de precos por faccao, pronto para o addon.
// A chave vem dos segredos do GitHub (BLIZZARD_ID e BLIZZARD_SEGREDO) e nunca e mostrada.
"use strict";
const fs = require("fs");
const path = require("path");

const REGIAO = "us";
const RULESET = 1;
const SAIDA = path.resolve(process.argv[2] || "saida");
const HISTORICO = path.join(SAIDA, "historico.json");
const GIRO = path.join(SAIDA, "giro.json");   // quantidade e giro por dia (so materiais empilhaveis)
const DIAS_GUARDADOS = 14;
const DIAS_CONTA = 7;        // preco normal e giro olham a ultima semana
const FAIXA_MINIMA = 1.05;   // "no preco minimo" = ate 5% acima do menor
const SUBIDA_MINIMA = 0.10;  // recorde novo so conta se passar 10% do anterior
const COBRE_MINIMO = 20;     // e subir pelo menos 20 de cobre
const ANUNCIOS_MINIMOS = 2;  // um anuncio sozinho nao e mercado
const FACCOES = [["Alliance", "Alian"], ["Horde", "Horda"], ["Blackwater", "Aguanegra"]];

let token = null;
async function pegarToken() {
  if (token) return token;
  const id = process.env.BLIZZARD_ID, segredo = process.env.BLIZZARD_SEGREDO;
  if (!id || !segredo) throw new Error("Segredos BLIZZARD_ID e BLIZZARD_SEGREDO ausentes.");
  const r = await fetch("https://oauth.battle.net/token", {
    method: "POST",
    headers: {
      Authorization: "Basic " + Buffer.from(id + ":" + segredo).toString("base64"),
      "Content-Type": "application/x-www-form-urlencoded",
    },
    body: "grant_type=client_credentials",
  });
  if (!r.ok) throw new Error("A Blizzard recusou a chave (codigo " + r.status + ").");
  token = (await r.json()).access_token;
  return token;
}

async function pedir(caminho) {
  const url = "https://" + REGIAO + ".api.blizzard.com" + caminho +
    "?namespace=dynamic-forever-" + REGIAO + "&locale=pt_BR";
  for (let tentativa = 1; ; tentativa++) {
    const r = await fetch(url, { headers: { Authorization: "Bearer " + (await pegarToken()) } });
    if (r.status === 404) return null;
    if (r.ok) return { dados: await r.json(), modificado: r.headers.get("last-modified") };
    if (tentativa >= 3) throw new Error("Pedido " + caminho + " falhou (codigo " + r.status + ").");
    await new Promise((ok) => setTimeout(ok, 3000 * tentativa));
  }
}

// min = menor preco por unidade; n = anuncios; q = unidades a venda; qm = unidades ate 5% acima do menor.
function resumir(lista, saida, mercadoria) {
  const porItem = {};
  for (const a of lista || []) {
    const item = a.item && a.item.id;
    const qtd = a.quantity || 1;
    const cada = a.unit_price != null ? a.unit_price : (a.buyout != null ? Math.floor(a.buyout / qtd) : null);
    if (!item || cada == null || cada <= 0) continue;
    const x = saida[item] || (saida[item] = { min: cada, n: 0, q: 0, qm: 0 });
    if (cada < x.min) x.min = cada;
    x.n += 1;
    x.q += qtd;
    if (mercadoria) x.merc = true;
    (porItem[item] || (porItem[item] = [])).push([cada, qtd]);
  }
  for (const [item, l] of Object.entries(porItem)) {
    const x = saida[item];
    x.qm = 0;
    for (const [cada, qtd] of l) if (cada <= x.min * FAIXA_MINIMA) x.qm += qtd;
  }
}

async function baixarCasa(id) {
  const precos = {};
  let modificado = null;
  const base = "/data/wow/ruleset/" + RULESET + "/auctions/" + id;
  for (const caminho of [base, base + "/commodities"]) {
    const r = await pedir(caminho);
    if (!r) continue;
    resumir(r.dados.auctions, precos, caminho.endsWith("/commodities"));
    const t = r.modificado ? Date.parse(r.modificado) : 0;
    if (t > (modificado || 0)) modificado = t;
  }
  return { precos, modificado };
}

const mediana = (v) => { const s = [...v].sort((a, b) => a - b); return s.length ? s[s.length >> 1] : null; };

// Atualiza base e recorde de um conjunto de precos. hist: { item: [base, recorde, quando] }
function atualizar(hist, precos, agora) {
  for (const [k, x] of Object.entries(precos)) {
    const h = hist[k];
    if (!h) { hist[k] = [x.min, x.min, agora]; continue; }
    if (x.min < h[0]) h[0] = x.min;
    if (x.n >= ANUNCIOS_MINIMOS && x.min >= h[1] * (1 + SUBIDA_MINIMA) && x.min - h[1] >= COBRE_MINIMO) {
      h[1] = x.min; h[2] = agora;
    } else if (x.min > h[1]) {
      h[1] = x.min;
    }
  }
}

// Giro: guarda, por dia, a soma dos menores precos, quantas fotos, a soma das unidades a venda e
// quanto sumiu do Leilao (vendido, expirado ou cancelado). Item que some todo da foto conta como saida total.
// g: { item: { u: unidades na foto anterior, d: [[dia, somaMin, fotos, somaQ, saida, somaQm]] } }
function atualizarGiro(g, precos, agora) {
  const dia = Math.floor(agora / 86400);
  const balde = (e) => {
    let b = e.d[e.d.length - 1];
    if (!b || b[0] !== dia) { b = [dia, 0, 0, 0, 0, 0]; e.d.push(b); while (e.d.length > DIAS_GUARDADOS) e.d.shift(); }
    return b;
  };
  for (const [k, x] of Object.entries(precos)) {
    if (!x.merc) continue;
    const e = g[k] || (g[k] = { u: null, d: [] });
    const b = balde(e);
    if (e.u != null && e.u > x.q) b[4] += e.u - x.q;
    b[1] += x.min; b[2] += 1; b[3] += x.q; b[5] += x.qm || 0;
    e.u = x.q;
  }
  for (const [k, e] of Object.entries(g)) {
    if (precos[k] && precos[k].merc) continue;
    if (e.u) { balde(e)[4] += e.u; e.u = 0; }
    // Item que nao aparece ha mais de 14 dias sai do arquivo.
    if (e.d.length && e.d[e.d.length - 1][0] < dia - DIAS_GUARDADOS) delete g[k];
  }
}

// Resumo para o addon: "item:normal:giro%:dias:emMinimo"
//  normal = preco do meio dos ultimos 7 dias; giro = quanto do estoque sai por dia (em %);
//  emMinimo = unidades no preco minimo (media da semana).
function textoGiro(g) {
  const partes = [];
  for (const k of Object.keys(g).map(Number).sort((a, b) => a - b)) {
    const d = g[k].d.filter((b) => b[2] > 0).slice(-DIAS_CONTA);
    if (!d.length) continue;
    const normal = mediana(d.map((b) => b[1] / b[2]));
    const qMedia = d.reduce((s, b) => s + b[3] / b[2], 0) / d.length;
    const saidaDia = d.reduce((s, b) => s + b[4], 0) / d.length;
    const qmMedia = d.reduce((s, b) => s + b[5] / b[2], 0) / d.length;
    const giro = qMedia > 0 ? Math.min(999, Math.round((saidaDia / qMedia) * 100)) : 0;
    partes.push(k + ":" + Math.round(normal) + ":" + giro + ":" + d.length + ":" + Math.round(qmMedia));
  }
  return partes.join(",");
}

const textoPrecos = (p) => Object.keys(p).map(Number).sort((a, b) => a - b).map((k) => k + ":" + p[k].min + ":" + p[k].n).join(",");
const textoBase = (h) => Object.keys(h).map(Number).sort((a, b) => a - b).map((k) => k + ":" + h[k][0] + ":" + h[k][1]).join(",");

async function principal() {
  fs.mkdirSync(SAIDA, { recursive: true });
  const agora = Math.floor(Date.now() / 1000);
  const hist = fs.existsSync(HISTORICO) ? JSON.parse(fs.readFileSync(HISTORICO, "utf8")) : { inicio: agora, casas: {} };
  const giro = fs.existsSync(GIRO) ? JSON.parse(fs.readFileSync(GIRO, "utf8")) : {};

  const indice = await pedir("/data/wow/ruleset/" + RULESET + "/auctions/");
  const todas = (indice.dados.auctions || []).map((c) => ({ id: c.id, nome: c.name || "" }));
  // Baixa tudo primeiro. Se a Blizzard ainda nao soltou foto nova, nao publica nada.
  const baixado = {};
  let maisNovo = 0;
  for (const [faccao, palavra] of FACCOES) {
    const porCasa = {};
    let modificado = 0;
    for (const c of todas.filter((c) => c.nome.includes(palavra))) {
      const d = await baixarCasa(c.id);
      if (!Object.keys(d.precos).length) continue;
      porCasa[c.id] = d.precos;
      if (d.modificado > modificado) modificado = d.modificado;
    }
    baixado[faccao] = { porCasa, modificado };
    if (modificado > maisNovo) maisNovo = modificado;
  }
  if (maisNovo && hist.ultimo && maisNovo <= hist.ultimo) { console.log("Sem foto nova da Blizzard ainda."); return; }

  let total = 0;
  for (const [faccao] of FACCOES) {
    const { porCasa, modificado } = baixado[faccao];
    const ids = Object.keys(porCasa);
    if (!ids.length) { console.log(faccao + ": nenhuma casa com anuncios."); continue; }

    // Preco do meio entre as casas da faccao, para quem ainda nao descobriu a propria casa.
    const meio = {};
    const itens = new Set();
    for (const id of ids) for (const k of Object.keys(porCasa[id])) itens.add(k);
    for (const k of itens) {
      const mins = [], ns = [], qs = [], qms = [];
      let merc = false;
      for (const id of ids) { const x = porCasa[id][k]; if (x) { mins.push(x.min); ns.push(x.n); qs.push(x.q); qms.push(x.qm); merc = merc || !!x.merc; } }
      meio[k] = { min: mediana(mins), n: mediana(ns), q: mediana(qs), qm: mediana(qms), merc };
    }
    for (const id of ids) atualizar(hist.casas[id] || (hist.casas[id] = {}), porCasa[id], agora);
    const chaveMeio = "meio-" + faccao;
    atualizar(hist.casas[chaveMeio] || (hist.casas[chaveMeio] = {}), meio, agora);
    for (const id of ids) atualizarGiro(giro[id] || (giro[id] = {}), porCasa[id], agora);
    atualizarGiro(giro[chaveMeio] || (giro[chaveMeio] = {}), meio, agora);

    const tempo = Math.floor((modificado || Date.now()) / 1000);
    let lua = "-- Precos do Leilao do WoW Forever, gerados pelo robo do Guia Forever. Nao edite.\n";
    lua += "MagoGuiaPrecos = {\n";
    lua += "  tempo = " + tempo + ",\n  baixado = " + agora + ",\n  inicio = " + hist.inicio + ",\n";
    lua += "  faccao = \"" + faccao + "\",\n  casas = {\n";
    for (const id of ids) lua += "    [" + id + "] = \"" + textoPrecos(porCasa[id]) + "\",\n";
    lua += "  },\n  bases = {\n";
    for (const id of ids) lua += "    [" + id + "] = \"" + textoBase(hist.casas[id]) + "\",\n";
    lua += "  },\n  base = \"" + textoBase(hist.casas[chaveMeio]) + "\",\n";
    // Giro com 6 espacos de recuo: o atualizador antigo dos PCs so le linhas com 4 e nao se confunde.
    lua += "  giros = {\n";
    for (const id of ids) lua += "      [" + id + "] = \"" + textoGiro(giro[id] || {}) + "\",\n";
    lua += "  },\n  giro = \"" + textoGiro(giro[chaveMeio] || {}) + "\",\n}\n";
    fs.writeFileSync(path.join(SAIDA, "precos-" + faccao + ".lua"), lua);
    total += itens.size;
    console.log(faccao + ": " + ids.length + " casas, " + itens.size + " itens.");
  }
  if (!total) throw new Error("Nenhuma casa de leilao respondeu.");
  hist.ultimo = maisNovo;
  fs.writeFileSync(HISTORICO, JSON.stringify(hist));
  fs.writeFileSync(GIRO, JSON.stringify(giro));
  fs.writeFileSync(path.join(SAIDA, "tempo.txt"), String(Math.floor(maisNovo / 1000)));
}

principal().catch((e) => { console.error("ERRO: " + e.message); process.exit(1); });
