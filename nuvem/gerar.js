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

function resumir(lista, saida) {
  for (const a of lista || []) {
    const item = a.item && a.item.id;
    const qtd = a.quantity || 1;
    const cada = a.unit_price != null ? a.unit_price : (a.buyout != null ? Math.floor(a.buyout / qtd) : null);
    if (!item || cada == null || cada <= 0) continue;
    const x = saida[item] || (saida[item] = { min: cada, n: 0 });
    if (cada < x.min) x.min = cada;
    x.n += 1;
  }
}

async function baixarCasa(id) {
  const precos = {};
  let modificado = null;
  const base = "/data/wow/ruleset/" + RULESET + "/auctions/" + id;
  for (const caminho of [base, base + "/commodities"]) {
    const r = await pedir(caminho);
    if (!r) continue;
    resumir(r.dados.auctions, precos);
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

const textoPrecos = (p) => Object.keys(p).map(Number).sort((a, b) => a - b).map((k) => k + ":" + p[k].min + ":" + p[k].n).join(",");
const textoBase = (h) => Object.keys(h).map(Number).sort((a, b) => a - b).map((k) => k + ":" + h[k][0] + ":" + h[k][1]).join(",");

async function principal() {
  fs.mkdirSync(SAIDA, { recursive: true });
  const agora = Math.floor(Date.now() / 1000);
  const hist = fs.existsSync(HISTORICO) ? JSON.parse(fs.readFileSync(HISTORICO, "utf8")) : { inicio: agora, casas: {} };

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
      const mins = [], ns = [];
      for (const id of ids) { const x = porCasa[id][k]; if (x) { mins.push(x.min); ns.push(x.n); } }
      meio[k] = { min: mediana(mins), n: mediana(ns) };
    }
    for (const id of ids) atualizar(hist.casas[id] || (hist.casas[id] = {}), porCasa[id], agora);
    const chaveMeio = "meio-" + faccao;
    atualizar(hist.casas[chaveMeio] || (hist.casas[chaveMeio] = {}), meio, agora);

    const tempo = Math.floor((modificado || Date.now()) / 1000);
    let lua = "-- Precos do Leilao do WoW Forever, gerados pelo robo do Guia Forever. Nao edite.\n";
    lua += "MagoGuiaPrecos = {\n";
    lua += "  tempo = " + tempo + ",\n  baixado = " + agora + ",\n  inicio = " + hist.inicio + ",\n";
    lua += "  faccao = \"" + faccao + "\",\n  casas = {\n";
    for (const id of ids) lua += "    [" + id + "] = \"" + textoPrecos(porCasa[id]) + "\",\n";
    lua += "  },\n  bases = {\n";
    for (const id of ids) lua += "    [" + id + "] = \"" + textoBase(hist.casas[id]) + "\",\n";
    lua += "  },\n  base = \"" + textoBase(hist.casas[chaveMeio]) + "\",\n}\n";
    fs.writeFileSync(path.join(SAIDA, "precos-" + faccao + ".lua"), lua);
    total += itens.size;
    console.log(faccao + ": " + ids.length + " casas, " + itens.size + " itens.");
  }
  if (!total) throw new Error("Nenhuma casa de leilao respondeu.");
  hist.ultimo = maisNovo;
  fs.writeFileSync(HISTORICO, JSON.stringify(hist));
  fs.writeFileSync(path.join(SAIDA, "tempo.txt"), String(Math.floor(maisNovo / 1000)));
}

principal().catch((e) => { console.error("ERRO: " + e.message); process.exit(1); });
