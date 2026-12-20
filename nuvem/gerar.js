// Robo de precos do Guia Forever (roda no GitHub; a Blizzard solta uma foto nova do Leilao por hora).
// Baixa todas as casas de leilao do WoW Forever no servico da Blizzard, atualiza a linha de base
// e os recordes de cada casa e grava um arquivo de precos por faccao, pronto para o addon.
// A chave vem dos segredos do GitHub (BLIZZARD_ID e BLIZZARD_SEGREDO) e nunca e mostrada.
"use strict";
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const REGIAO = "us";
const RULESET = 1;
const SAIDA = path.resolve(process.argv[2] || "saida");
const HISTORICO = path.join(SAIDA, "historico.json");
const GIRO = path.join(SAIDA, "giro.json");   // quantidade e giro por dia (so materiais empilhaveis)
const ANUNCIOS = path.join(SAIDA, "anuncios.json.gz");  // anuncios da foto anterior de cada casa (para achar as vendas)
// Tempo restante do anuncio: S = menos de 30 min, M = 30 min a 2 h, L = 2 a 12 h, V = 12 a 48 h.
const TEMPO = { SHORT: "S", MEDIUM: "M", LONG: "L", VERY_LONG: "V" };
// Piso de cada faixa, em segundos: o anuncio com essa faixa nao expira antes de (hora da foto + piso).
const PISO = { S: 0, M: 1800, L: 7200, V: 43200 };
// Versao da regra de vendas. Dia medido com outra regra nao entra na conta de vendas (os precos continuam valendo).
//  1 = sumiu = vendeu; 2 = filtros por faixa e reanuncio; 3 = fila do Leilao (esta).
const REGRA = 3;
const HORAS_DIA_MEDIDO = Number(process.env.HORAS_DIA_MEDIDO || 6);  // dia com menos horas medidas nao entra na conta de vendas (o teste usa 1)
const PROFUNDIDADE = 0.03;   // preco "de verdade" da foto: o das unidades que ficam nos 3% mais baratos do estoque
const HORAS_MAX = 6;         // foto mais velha que isso nao serve para medir venda (buraco grande demais)
const DIAS_GUARDADOS = 14;
const DIAS_CONTA = 7;        // preco normal e giro olham a ultima semana
const FAIXA_MINIMA = 1.05;   // "no preco minimo" = ate 5% acima do menor
const SUBIDA_MINIMA = 0.10;  // recorde novo so conta se passar 10% do anterior
const COBRE_MINIMO = 20;     // e subir pelo menos 20 de cobre
const ANUNCIOS_MINIMOS = 2;  // um anuncio sozinho nao e mercado
const FACCOES = [["Alliance", "Alian"], ["Horde", "Horda"], ["Blackwater", "Aguanegra"]];

// Arma, armadura e o resto que nao empilha (ideia do Davi): registro separado, nao mexe na conta dos materiais.
const REGRA_EQUIP = 1;
const FRENTE_EQUIP = 1.25;   // quem compra leva um dos mais baratos: acima de 25% do menor, sumir e cancelamento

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
    (porItem[item] || (porItem[item] = [])).push([cada, qtd, a.id, a.time_left]);
    // Nao empilha: [id, preco, expira-nao-antes-de (minutos), variante, faixa]. Variante = os bonus ("da Aguia", "do Urso").
    if (!mercadoria) (x.eq || (x.eq = [])).push([a.id, cada, null, variante(a.item.bonus_lists), TEMPO[a.time_left] || null]);
  }
  for (const [item, l] of Object.entries(porItem)) {
    const x = saida[item];
    x.qm = 0;
    for (const [cada, qtd] of l) if (cada <= x.min * FAIXA_MINIMA) x.qm += qtd;
    // Preco robusto: um anuncio sozinho de 1 unidade nao manda no preco da foto.
    l.sort((a, b) => a[0] - b[0]);
    const alvo = Math.max(1, Math.ceil(x.q * PROFUNDIDADE));
    let soma = 0;
    x.p = l[l.length - 1][0];
    for (const [cada, qtd] of l) { soma += qtd; if (soma >= alvo) { x.p = cada; break; } }
    x.qp = 0;                                   // unidades que da para comprar ate esse preco
    for (const [cada, qtd] of l) if (cada <= x.p) x.qp += qtd;
    // Todos os anuncios entram: [id, qtd, preco, desde, faixa de tempo, expira-nao-antes-de (minutos)].
    if (mercadoria) x.lista = l.map(([cada, qtd, id, tl]) => [id, qtd, cada, null, TEMPO[tl] || null, null]);
  }
}

// Vendas entre duas fotos de mercadorias, anuncio por anuncio.
// Fatos do Leilao (conferidos nos dados): mercadoria vende numa fila fixa, do menor preco para o maior e,
// no mesmo preco, do anuncio mais novo (id maior) para o mais velho. Compra parcial mantem o id e baixa a quantidade.
// A "frente" e o primeiro anuncio da fila que existe nas duas fotos: nada atras dele foi comprado.
//  certa (c): quantidade que caiu num anuncio que continua. Exata.
//  provavel: sumiu na frente da fila e nao podia ter expirado. Fora venda, so cancelamento do proximo a vender.
//  duvidosa (d): sumiu na frente mas podia ter expirado, ou apareceu anuncio novo mais barato que cobre
//    aquelas unidades (cancelou e reanunciou mais barato).
//  atras da frente: nunca e venda.
// antes: { item: [[id, qtd, preco, desde, faixa, expiraMin], ...] }; precos: resumo da foto nova;
// tNova: hora da foto nova (segundos). Devolve { item: { c, e, d } } com e = certa + provavel (a estimativa).
const naFrente = (a, F) => !F || a[2] < F[2] || (a[2] === F[2] && a[0] > F[0]);
// tAntes: hora da foto anterior (segundos). Conferencia de 20/12 (Pablo): anuncio que podia expirar so conta pela parte
// da janela em que com certeza ainda existia; reanuncio no MESMO preco tambem pode ser o mesmo vendedor (o mais novo
// vende primeiro); e o que sumiu na frente sem compra parcial desconta a taxa de cancelamento medida atras da frente.
function vendas(antes, precos, tNova, tAntes) {
  const r = {};
  for (const [item, lista] of Object.entries(antes)) {
    const x = precos[item];
    const agora = new Map();
    const idsAntes = new Set(lista.map((a) => a[0]));
    const novos = [];
    if (x && x.lista) for (const [id, qtd, preco] of x.lista) { agora.set(id, qtd); if (!idsAntes.has(id)) novos.push([preco, qtd]); }
    let F = null;
    for (const a of lista) if (agora.has(a[0]) && naFrente(a, F)) F = a;
    let c = 0, d = 0, dExp = 0, pesoExp = 0, atras = 0, cancelou = 0;
    const janela = tAntes != null && tNova > tAntes ? tNova - tAntes : null;
    const candidatos = [];
    for (const a of lista) {
      const q = agora.get(a[0]);
      const podiaExpirar = a[5] == null || a[5] * 60 <= tNova;
      const frente = naFrente(a, F);
      // Atras da frente ninguem compra: o que sumiu sem poder expirar foi cancelado.
      if (!frente && !podiaExpirar) { atras += a[1]; if (q == null) cancelou += a[1]; }
      if (q != null) { if (q < a[1]) c += a[1] - q; continue; }
      if (!frente) continue;
      if (podiaExpirar) {
        dExp += a[1];
        const certo = janela && a[5] != null ? (a[5] * 60 - tAntes) / janela : 0;
        pesoExp += a[1] * Math.min(1, Math.max(0, certo));
      } else candidatos.push(a);
    }
    const taxaCancela = atras > 0 ? cancelou / atras : 0;
    // Ideia do Davi (17/12): o que podia ter expirado e sumiu na frente, com compra certa ATRAS dele na mesma
    // janela, e venda provavel: a fila vende do mais barato, entao quem comprou atras passou por ele antes.
    // Sem compra atras continua duvida (pode so ter expirado).
    // Reanuncio mais barato: unidades novas abaixo do preco do que sumiu podem ser o mesmo vendedor.
    // Do mais caro para o mais barato, cada unidade nova so cobre um anuncio sumido.
    candidatos.sort((p, q) => q[2] - p[2]);
    let usadas = 0, p = 0;
    for (const a of candidatos) {
      let abaixo = 0;
      for (const [preco, qtd] of novos) if (preco <= a[2]) abaixo += qtd;
      const cobre = Math.max(0, Math.min(a[1], abaixo - usadas));
      usadas += cobre; d += cobre; p += a[1] - cobre;
    }
    // Sem compra parcial na frente, o que sumiu pode ser cancelamento como o de tras.
    if (c === 0 && p > 0 && taxaCancela > 0) { const fora = p * Math.min(1, taxaCancela); p -= fora; d += fora; }
    if (c > 0) { p += pesoExp; d += dExp - pesoExp; } else d += dExp;
    r[item] = { c, e: c + p, d };
  }
  return r;
}

// Guarda os anuncios em texto curto, por item: "id36.qtd.preco.desde36.faixa.expira36;..."
//  desde = hora em que apareceu; expira = minuto antes do qual o anuncio com certeza nao expirou.
//  Formatos velhos (3, 4 ou 5 campos) sao lidos: o que falta fica vazio.
const empacotar = (precos) => {
  const o = {};
  for (const [k, x] of Object.entries(precos)) if (x.lista) o[k] = x.lista.map(([id, q, c, d, tl, ex]) => id.toString(36) + "." + q + "." + c + "." + (d != null ? d.toString(36) : "") + "." + (tl || "") + "." + (ex != null ? ex.toString(36) : "")).join(";");
  return o;
};
const desempacotar = (o) => {
  const r = {};
  for (const [k, t] of Object.entries(o || {})) r[k] = t ? t.split(";").map((s) => { const [id, q, c, d, tl, ex] = s.split("."); return [parseInt(id, 36), +q, +c, d ? parseInt(d, 36) : null, tl || null, ex ? parseInt(ex, 36) : null]; }) : [];
  return r;
};
// Anuncio guardado sem o "expira" (formato velho): calcula pela faixa e pela hora da foto em que foi visto.
function completarExpira(antes, tAntes) {
  for (const lista of Object.values(antes || {})) for (const a of lista) {
    if (a[5] == null && a[4] && PISO[a[4]] != null && tAntes) a[5] = Math.floor((tAntes + PISO[a[4]]) / 60);
  }
}
// Marca em cada anuncio a hora em que apareceu e ate quando com certeza nao expira:
//  o maior entre o que ja se sabia dele e (hora desta foto + piso da faixa de agora).
//  Anuncio da foto anterior sem hora (formato velho): conta desde a foto anterior.
function marcarDesde(precos, antes, hora, horaAntes, tNova) {
  const visto = new Map();
  for (const lista of Object.values(antes || {})) for (const [id, , , d, , ex] of lista) visto.set(id, [d != null ? d : horaAntes, ex]);
  for (const x of Object.values(precos)) if (x.lista) for (const a of x.lista) {
    const v = visto.get(a[0]);
    a[3] = v ? v[0] : hora;
    const proprio = a[4] && PISO[a[4]] != null && tNova ? Math.floor((tNova + PISO[a[4]]) / 60) : null;
    const anterior = v ? v[1] : null;
    a[5] = proprio == null ? anterior : (anterior == null ? proprio : Math.max(proprio, anterior));
  }
}

function variante(bonus) {
  if (!bonus || !bonus.length) return "";
  let h = 7;
  for (const b of [...bonus].sort((p, q) => p - q)) h = (h * 31 + b) % 46656;
  return h.toString(36);
}

// Vendas provaveis do que nao empilha, entre duas fotos. Conta quando o anuncio sumiu e:
//  nao podia ter expirado; era um dos mais baratos da mesma variante; e nao entrou outro igual mais barato
//  (cancelou e anunciou de novo). Quem cancela e nao volta ainda conta: por isso "provavel", nunca "certa".
// antes: { item: [[id, preco, expiraMin, variante], ...] }. Devolve { item: quantas }.
function vendasEquip(antes, precos, tNova) {
  const r = {};
  for (const [item, lista] of Object.entries(antes)) {
    const agora = (precos[item] && precos[item].eq) || [];
    const vivos = new Set(agora.map((a) => a[0]));
    const idsAntes = new Set(lista.map((a) => a[0]));
    const menor = {}, sumidos = [], novos = [];
    for (const a of lista) {
      if (menor[a[3]] == null || a[1] < menor[a[3]]) menor[a[3]] = a[1];
      if (!vivos.has(a[0]) && a[2] != null && a[2] * 60 > tNova) sumidos.push(a);
    }
    if (!sumidos.length) continue;
    for (const a of agora) if (!idsAntes.has(a[0])) novos.push(a);
    // Do mais caro para o mais barato: cada anuncio novo mais barato desconta um que sumiu.
    sumidos.sort((p, q) => q[1] - p[1]);
    const usado = new Set();
    let n = 0;
    for (const a of sumidos) {
      const troca = novos.find((b) => !usado.has(b[0]) && b[3] === a[3] && b[1] < a[1]);
      if (troca) { usado.add(troca[0]); continue; }
      if (a[1] <= menor[a[3]] * FRENTE_EQUIP) n++;
    }
    if (n) r[item] = n;
  }
  return r;
}
// Guardado em texto curto: "id36.preco36.expira36.variante;..."
const empacotarEquip = (precos) => {
  const o = {};
  for (const [k, x] of Object.entries(precos)) if (x.eq) o[k] = x.eq.map(([id, c, ex, v]) => id.toString(36) + "." + c.toString(36) + "." + (ex != null ? ex.toString(36) : "") + "." + v).join(";");
  return o;
};
const desempacotarEquip = (o) => {
  const r = {};
  for (const [k, t] of Object.entries(o || {})) r[k] = t.split(";").map((s) => { const [id, c, ex, v] = s.split("."); return [parseInt(id, 36), parseInt(c, 36), ex ? parseInt(ex, 36) : null, v || ""]; });
  return r;
};
// Mede uma casa. g = { h: { dia: [horas, fotos] }, i: { item: { dia: [vendas, somaAnuncios] } } }
// guardado = { t, v, i } da foto anterior. Devolve o que guardar para a proxima, ou null (sem foto nova).
function medirEquip(g, precos, guardado, tM, agora) {
  if (!tM || (guardado && guardado.t && tM <= guardado.t)) return null;
  const antes = guardado && guardado.v === REGRA_EQUIP ? desempacotarEquip(guardado.i) : null;
  const visto = new Map();
  if (antes) for (const l of Object.values(antes)) for (const a of l) visto.set(a[0], a[2]);
  let nAgora = 0;
  for (const x of Object.values(precos)) if (x.eq) for (const a of x.eq) {
    nAgora++;
    const proprio = a[4] ? Math.floor((tM / 1000 + PISO[a[4]]) / 60) : null, velho = visto.get(a[0]);
    a[2] = proprio == null ? (velho != null ? velho : null) : Math.max(proprio, velho || 0);
  }
  const horas = antes ? (tM - guardado.t) / 3600e3 : 0;
  // Buraco grande, ou mais da metade dos anuncios sumiu de uma vez (foto ruim): so recomeca a base.
  if (antes && horas <= HORAS_MAX && nAgora >= visto.size * 0.5) {
    const dia = Math.floor(agora / 86400), vend = vendasEquip(antes, precos, tM / 1000);
    g.h = g.h || {}; g.i = g.i || {};
    const h = g.h[dia] || (g.h[dia] = [0, 0]);
    h[0] += horas; h[1] += 1;
    for (const k of new Set([...Object.keys(precos).filter((k) => precos[k].eq), ...Object.keys(vend)])) {
      const e = g.i[k] || (g.i[k] = {}), b = e[dia] || (e[dia] = [0, 0]);
      b[0] += vend[k] || 0; b[1] += precos[k] && precos[k].eq ? precos[k].eq.length : 0;
    }
    for (const d of Object.keys(g.h)) if (d < dia - DIAS_CONTA) delete g.h[d];
    for (const [k, e] of Object.entries(g.i)) {
      for (const d of Object.keys(e)) if (d < dia - DIAS_CONTA) delete e[d];
      if (!Object.keys(e).length) delete g.i[k];
    }
  }
  return { t: tM, v: REGRA_EQUIP, i: empacotarEquip(precos) };
}
// Resumo para o addon: "item:vendasPorDia x10:anuncios em media:diasMedidos"
function textoEquip(g) {
  const dias = Object.keys((g && g.h) || {}).filter((d) => g.h[d][0] >= HORAS_DIA_MEDIDO);
  if (!dias.length) return "";
  const horas = dias.reduce((s, d) => s + g.h[d][0], 0), fotos = dias.reduce((s, d) => s + g.h[d][1], 0);
  const partes = [];
  for (const k of Object.keys(g.i).map(Number).sort((a, b) => a - b)) {
    let v = 0, n = 0;
    for (const d of dias) { const b = g.i[k][d]; if (b) { v += b[0]; n += b[1]; } }
    partes.push(k + ":" + Math.round((v / horas) * 240) + ":" + Math.round(n / fotos) + ":" + dias.length);
  }
  return partes.join(",");
}

// modificado = foto mais nova das duas partes; modMerc = so a das mercadorias (a que mede as vendas); modEquip = a outra.
async function baixarCasa(id) {
  const precos = {};
  let modificado = null, modMerc = null, modEquip = null;
  const base = "/data/wow/ruleset/" + RULESET + "/auctions/" + id;
  let faltou = false;
  for (const caminho of [base, base + "/commodities"]) {
    const r = await pedir(caminho);
    if (!r) { faltou = true; continue; }
    const merc = caminho.endsWith("/commodities");
    resumir(r.dados.auctions, precos, merc);
    const t = r.modificado ? Date.parse(r.modificado) : 0;
    if (t > (modificado || 0)) modificado = t;
    if (merc) modMerc = t || null; else modEquip = t || null;
  }
  return { precos, modificado, modMerc, modEquip, faltou };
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

// Giro: guarda, por dia, a soma dos menores precos, quantas fotos, a soma das unidades a venda,
// as vendas estimadas (certa + provavel), a soma das unidades no minimo, as horas medidas, os precos robustos
// de cada foto, as vendas certas e a versao da regra de vendas.
// g: { item: { d: [[dia, somaMin, fotos, somaQ, vendidas, somaQm, horas, precos, certas, regra]] } }
//  precos: lista do dia de hoje; nos dias que ja passaram vira um numero so (o preco do meio do dia).
//  Dia de outra regra: os precos e o estoque valem; as vendas nao entram na conta.
// vend: { item: { c, e } } desde a foto anterior, ou null (sem foto anterior boa); horas: tempo entre as fotos.
function atualizarGiro(g, precos, agora, vend, horas) {
  const dia = Math.floor(agora / 86400);
  const balde = (e) => {
    let b = e.d[e.d.length - 1];
    if (!b || b[0] !== dia) {
      for (const velho of e.d) if (Array.isArray(velho[7])) velho[7] = mediana(velho[7]);
      b = [dia, 0, 0, 0, 0, 0, 0, [], 0, REGRA]; e.d.push(b); while (e.d.length > DIAS_GUARDADOS) e.d.shift();
    }
    // Dia que comecou com outra regra: as vendas de antes nao se misturam com as de agora.
    if (b.length < 8) b[7] = [];
    if (b[9] !== REGRA) { b[4] = 0; b[6] = 0; b[8] = 0; b[9] = REGRA; }
    return b;
  };
  for (const [k, x] of Object.entries(precos)) {
    if (!x.merc) continue;
    const e = g[k] || (g[k] = { d: [] });
    delete e.u;
    e.a = [x.p || x.min, x.qp || x.qm || 0];
    const b = balde(e);
    b[1] += x.min; b[2] += 1; b[3] += x.q; b[5] += x.qm || 0;
    if (Array.isArray(b[7])) b[7].push(x.p || x.min);
    if (vend) { const v = vend[k]; b[4] += v ? v.e : 0; b[8] += v ? v.c : 0; b[6] += horas; }
  }
  // Item que sumiu do Leilao: as vendas dele ainda contam.
  if (vend) for (const [k, v] of Object.entries(vend)) {
    if (precos[k] && precos[k].merc) continue;
    const e = g[k];
    if (!e) continue;
    delete e.a;
    const b = balde(e);
    b[4] += v.e; b[8] += v.c; b[6] += horas;
  }
  for (const [k, e] of Object.entries(g)) {
    // Item que nao aparece ha mais de 14 dias sai do arquivo.
    if (e.d.length && e.d[e.d.length - 1][0] < dia - DIAS_GUARDADOS) delete g[k];
  }
}

// Resumo para o addon: "item:normal:giro%:dias:emMinimo:giroCerto%:diasMedidos"
//  normal = preco do meio dos ultimos 7 dias (cada dia vale o preco do meio das suas fotos);
//  giro = quanto do estoque e vendido por dia (em %), pela estimativa (certa + provavel);
//  giroCerto = o mesmo so com as vendas certas (o minimo garantido);
//  diasMedidos = dias com vendas medidas pela regra atual (o addon antigo le so os 5 primeiros campos).
//  emMinimo = unidades no preco minimo (media da semana).
const precoDoDia = (b) => (Array.isArray(b[7]) ? (b[7].length ? mediana(b[7]) : null) : (typeof b[7] === "number" ? b[7] : null)) ?? b[1] / b[2];
const diaMedido = (b) => b[9] === REGRA && b[6] >= HORAS_DIA_MEDIDO;
// Mercado de Acoes: ":menorDia:maiorDia:agora:unidadesAteEssePreco[:unidadesNaFrente]". Na frente = mais baratas que o
// preco de anunciar do addon (tres quartos da volta ate o dia mais barato; CAMINHO = Din.ACAO_CAMINHO). Menor e maior = entre os dias ja fechados
// (o preco do meio de cada um). Vazio se faltam 2 dias fechados ou se o item nao esta no Leilao agora.
const FOTOS_DIA_FECHADO = Number(process.env.FOTOS_DIA_FECHADO || 15);
const CAMINHO = 0.75;
function faixaDosDias(d, a, lista) {
  const p = d.slice(0, -1).filter((b) => b[2] >= FOTOS_DIA_FECHADO).map(precoDoDia);
  if (p.length < 2 || !a) return "";
  const menor = Math.round(Math.min(...p)), venda = Math.floor(a[0] + (menor - a[0]) * CAMINHO);
  const frente = lista && venda > a[0] ? lista.reduce((s, x) => s + (x[2] < venda ? x[1] : 0), 0) : null;
  return ":" + menor + ":" + Math.round(Math.max(...p)) + ":" + a[0] + ":" + a[1] + (frente === null ? "" : ":" + frente);
}
function textoGiro(g, precos) {
  const partes = [];
  for (const k of Object.keys(g).map(Number).sort((a, b) => a - b)) {
    const d = g[k].d.filter((b) => b[2] > 0).slice(-DIAS_CONTA);
    if (!d.length) continue;
    const normal = mediana(d.map(precoDoDia));
    const qMedia = d.reduce((s, b) => s + b[3] / b[2], 0) / d.length;
    const medidos = d.filter(diaMedido);
    const saidaDia = medidos.length ? mediana(medidos.map((b) => (b[4] / b[6]) * 24)) : 0;
    const saidaCerta = medidos.length ? mediana(medidos.map((b) => (b[8] / b[6]) * 24)) : 0;
    const qmMedia = d.reduce((s, b) => s + b[5] / b[2], 0) / d.length;
    const pct = (v) => (qMedia > 0 ? Math.min(999, Math.round((v / qMedia) * 100)) : 0);
    partes.push(k + ":" + Math.round(normal) + ":" + pct(saidaDia) + ":" + d.length + ":" + Math.round(qmMedia)
      + ":" + pct(saidaCerta) + ":" + medidos.length + faixaDosDias(d, g[k].a, precos && precos[k] && precos[k].lista)
      // Revenda (Davi, 17/12): "/unidades anunciadas agora" no fim. O addon antigo le so do comeco e ignora.
      + (precos && precos[k] && precos[k].q > 0 ? "/" + precos[k].q : ""));
  }
  return partes.join(",");
}

// Saem por dia em UNIDADES (conferencia de 20/12): o addon multiplicava o giro% (sobre todo o estoque) pelas unidades
// no minimo, que e outra base. Aqui vai o numero pronto: "item:saemDia:certasDia[:aVenda]".
//  aVenda = unidades anunciadas ate 1,25x o preco normal (anuncio absurdo de 100 mil ouro nao entra).
const ATE_NORMAL = 1.25;
function aVendaAte(g, precos) {
  const r = {};
  if (!precos) return r;
  for (const [k, e] of Object.entries(g)) {
    const x = precos[k];
    if (!x || !x.lista) continue;
    const d = e.d.filter((b) => b[2] > 0).slice(-DIAS_CONTA);
    if (!d.length) continue;
    const teto = mediana(d.map(precoDoDia)) * ATE_NORMAL;
    r[k] = x.lista.reduce((s, a) => s + (a[2] <= teto ? a[1] : 0), 0);
  }
  return r;
}
function textoSaidas(g, aVenda) {
  const partes = [];
  for (const k of Object.keys(g).map(Number).sort((a, b) => a - b)) {
    const medidos = g[k].d.filter((b) => b[2] > 0).slice(-DIAS_CONTA).filter(diaMedido);
    if (!medidos.length) continue;
    const dia = (i) => Math.round(mediana(medidos.map((b) => (b[i] / b[6]) * 24)));
    partes.push(k + ":" + dia(4) + ":" + dia(8) + (aVenda && aVenda[k] != null ? ":" + aVenda[k] : ""));
  }
  return partes.join(",");
}

// Hora em que vende (pedido do Pablo, 17/12/2026): as vendas de cada foto vao para a hora do dia (UTC) em que
// aconteceram, repartidas pelas horas entre as duas fotos. Peso que cai pela metade a cada 7 dias.
// Dias pares e impares ficam separados: o horario so vale se ganhar nas duas metades (nao e sorte de um dia).
// giro.horas[casa] = { t: ultima conta (s), m: [48 horas medidas], v: { item: [48 vendas] }, d: { dia: horas } }
//  posicao = hora UTC + 24 se o dia (UTC) for impar.
const MEIA_VIDA = 7 * 86400;
const HORAS_DIA_HORA = Number(process.env.HORAS_DIA_HORA || 18);   // dia que conta para a regra: 18 horas medidas
const DIAS_HORA = Number(process.env.DIAS_HORA || 7);              // dias assim antes de afirmar algo
const VENDAS_HORA = Number(process.env.VENDAS_HORA || 60);          // vendas (com peso) de um item antes de afirmar
const MEDIDA_HORA = Number(process.env.MEDIDA_HORA || 2);           // cada hora do dia vista pelo menos isso (com peso)
const JANELA = 3, VEZES_MIN = 1.5, VEZES_METADE = 1.3;
const arred = (x) => Math.round(x * 100) / 100;
// Reparte o intervalo [t0, t1] (segundos) pelas horas: [[posicao, fracao do intervalo], ...].
function pedacos(t0, t1) {
  const r = [], total = t1 - t0;
  if (!(total > 0)) return r;
  for (let a = t0; a < t1;) {
    const fim = Math.min(t1, (Math.floor(a / 3600) + 1) * 3600);
    const dia = Math.floor(a / 86400);
    r.push([Math.floor((a % 86400) / 3600) + (dia % 2 ? 24 : 0), (fim - a) / total, dia]);
    a = fim;
  }
  return r;
}
function atualizarHoras(H, vend, t0, t1) {
  const fator = H.t && t1 > H.t ? Math.pow(0.5, (t1 - H.t) / MEIA_VIDA) : 1;
  if (fator < 1) {
    H.m = H.m.map((x) => arred(x * fator));
    for (const [k, l] of Object.entries(H.v)) {
      for (let i = 0; i < 48; i++) l[i] = arred(l[i] * fator);
      if (l.every((x) => x < 0.05)) delete H.v[k];
    }
  }
  H.t = Math.max(H.t || 0, t1);
  const p = pedacos(t0, t1), horas = (t1 - t0) / 3600;
  for (const [i, f, dia] of p) {
    H.m[i] = arred(H.m[i] + f * horas);
    H.d[dia] = arred((H.d[dia] || 0) + f * horas);
  }
  for (const [k, x] of Object.entries(vend)) {
    if (!(x.e > 0)) continue;
    const l = H.v[k] || (H.v[k] = new Array(48).fill(0));
    for (const [i, f] of p) l[i] = arred(l[i] + f * x.e);
  }
  const velho = Math.floor(t1 / 86400) - 14;
  for (const dia of Object.keys(H.d)) if (Number(dia) < velho) delete H.d[dia];
}
// Taxa (vendas por hora medida) de cada hora do dia, juntando ou nao as duas metades.
const taxa = (v, m, i, lado) => {
  const a = lado == null ? [i, i + 24] : [i + lado * 24];
  const mm = a.reduce((s, j) => s + m[j], 0);
  return mm > 0 ? a.reduce((s, j) => s + v[j], 0) / mm : 0;
};
// Melhor janela de 3 horas: { ini, vezes } (vezes = taxa da janela / taxa media do dia).
function melhorJanela(v, m, lado) {
  const t = [];
  for (let i = 0; i < 24; i++) t.push(taxa(v, m, i, lado));
  const media = t.reduce((s, x) => s + x, 0) / 24;
  if (!(media > 0)) return null;
  let melhor = null;
  for (let i = 0; i < 24; i++) {
    let s = 0;
    for (let j = 0; j < JANELA; j++) s += t[(i + j) % 24];
    const vezes = s / JANELA / media;
    if (!melhor || vezes > melhor.vezes) melhor = { ini: i, vezes };
  }
  return melhor;
}
// Resumo para o addon: "dias:c0.c1...c23;item:ini:vezes10,..."
//  dias = dias com 18 horas medidas (o addon diz "ainda medindo" abaixo de 7);
//  c = movimento de cada hora UTC do Leilao todo (100 = media); vazio se ainda falta medida;
//  itens: so os que passaram na regra (60 vendas, janela de 3 horas vendendo 1,5x a media e ganhando nas duas metades).
function textoHoras(H) {
  if (!H) return "";
  const dias = Object.values(H.d).filter((h) => h >= HORAS_DIA_HORA).length;
  const pronto = dias >= DIAS_HORA && H.m.every((x) => x >= MEDIDA_HORA);
  let curva = "";
  const itens = [];
  if (pronto) {
    const soma = new Array(48).fill(0);
    for (const l of Object.values(H.v)) for (let i = 0; i < 48; i++) soma[i] += l[i];
    const t = [];
    for (let i = 0; i < 24; i++) t.push(taxa(soma, H.m, i));
    const media = t.reduce((s, x) => s + x, 0) / 24;
    if (media > 0) curva = t.map((x) => Math.round((x / media) * 100)).join(".");
    for (const k of Object.keys(H.v).map(Number).sort((a, b) => a - b)) {
      const l = H.v[k];
      if (l.reduce((s, x) => s + x, 0) < VENDAS_HORA) continue;
      const j = melhorJanela(l, H.m);
      if (!j || j.vezes < VEZES_MIN) continue;
      let ok = true;
      for (const lado of [0, 1]) {
        const mj = melhorJanela(l, H.m, lado);
        if (!mj) { ok = false; break; }
        // A janela de cada metade tem que cair perto (ate 1 hora de diferenca) e vender bem tambem.
        const dif = Math.min((mj.ini - j.ini + 24) % 24, (j.ini - mj.ini + 24) % 24);
        if (dif > 1 || mj.vezes < VEZES_METADE) { ok = false; break; }
      }
      if (ok) itens.push(k + ":" + j.ini + ":" + Math.round(j.vezes * 10));
    }
  }
  return dias + ":" + curva + ";" + itens.join(",");
}

// Altas e iscas (pedidos do Davi, 17/12/2026). A cada foto nova, contra o preco normal dos dias ja fechados:
//  alta = o preco de verdade (3% mais baratos) 25% acima do normal (e 10 cobres), sem ser preco absurdo (10x);
//  seco = acabaram os baratos: o menor anuncio pede 50% acima do normal, ou o item sumiu do Leilao.
//  No seco, se alguem comprou (venda certa), uma isca cara teria vendido.
// giro.altas[casa] = { desde: s, i: { item: { a: 0|1, s: 0|1, A: [inicio de cada alta], S: [[inicio, vendeu], ...] } } }
const ALTA_VEZES = 1.25, SECO_VEZES = 1.5, ABSURDO_VEZES = 10, DIAS_ALTA = 7;
function normalAntes(e, agora) {
  const hoje = Math.floor(agora / 86400);
  const d = (e.d || []).filter((b) => b[2] > 0 && b[0] < hoje).slice(-DIAS_CONTA);
  return d.length >= 2 ? mediana(d.map(precoDoDia)) : null;
}
function atualizarAltas(A, g, precos, vend, agora) {
  if (!A.desde) A.desde = agora;
  const corte = agora - 2 * DIAS_ALTA * 86400;
  for (const [k, e] of Object.entries(g)) {
    if (!e || !e.d) continue;
    const normal = normalAntes(e, agora);
    const x = precos[k];
    const z = A.i[k];
    if (!normal || (x && !x.merc)) { if (z) delete A.i[k]; continue; }
    const p = x ? x.p || x.min : null;
    const alta = !!(x && p >= normal * ALTA_VEZES && p - normal >= 10 && p < normal * ABSURDO_VEZES);
    const seco = !x || x.min >= normal * SECO_VEZES;
    if (!z && !alta && !seco) continue;
    const y = z || (A.i[k] = { a: 0, s: 0, A: [], S: [] });
    // Venda so conta com o seco ja de antes: na foto em que ele comeca, quem vendeu foram os ultimos baratos.
    if (seco && y.s && vend && vend[k] && vend[k].c > 0 && y.S.length) y.S[y.S.length - 1][1] = 1;
    if (alta && !y.a) y.A.push(agora);
    if (seco && !y.s) y.S.push([agora, 0]);
    y.a = alta ? 1 : 0; y.s = seco ? 1 : 0;
    y.A = y.A.filter((t) => t >= corte); y.S = y.S.filter((t) => t[0] >= corte);
    if (!y.a && !y.s && !y.A.length && !y.S.length) delete A.i[k];
  }
}
// Resumo: "dias;item:altas:secos:secosComVenda,..." (so a ultima semana; dias = quantos dias o robo ja olha).
function textoAltas(A, agora) {
  if (!A || !A.desde) return "";
  const dias = Math.min(DIAS_ALTA, Math.floor((agora - A.desde) / 86400));
  const corte = agora - DIAS_ALTA * 86400, itens = [];
  for (const k of Object.keys(A.i).map(Number).sort((a, b) => a - b)) {
    const y = A.i[k];
    const na = y.A.filter((t) => t >= corte).length, ss = y.S.filter((t) => t[0] >= corte);
    if (na || ss.length) itens.push(k + ":" + na + ":" + ss.length + ":" + ss.filter((t) => t[1]).length);
  }
  return dias + ";" + itens.join(",");
}

const textoPrecos = (p) => Object.keys(p).map(Number).sort((a, b) => a - b).map((k) => k + ":" + p[k].min + ":" + p[k].n).join(",");
const textoBase = (h) => Object.keys(h).map(Number).sort((a, b) => a - b).map((k) => k + ":" + h[k][0] + ":" + h[k][1]).join(",");

async function principal() {
  fs.mkdirSync(SAIDA, { recursive: true });
  const agora = Math.floor(Date.now() / 1000);
  const hist = fs.existsSync(HISTORICO) ? JSON.parse(fs.readFileSync(HISTORICO, "utf8")) : { inicio: agora, casas: {} };
  hist.mod = hist.mod || {};
  hist.foto = hist.foto || {};   // ultima linha de precos boa de cada casa (usada quando a foto vem incompleta)
  const giro = fs.existsSync(GIRO) ? JSON.parse(fs.readFileSync(GIRO, "utf8")) : {};
  let anuncios = {};
  if (fs.existsSync(ANUNCIOS)) {
    try { anuncios = JSON.parse(zlib.gunzipSync(fs.readFileSync(ANUNCIOS)).toString("utf8")); } catch (e) { console.log("Anuncios anteriores ilegiveis: recomeca a conta de vendas."); }
  }

  const indice = await pedir("/data/wow/ruleset/" + RULESET + "/auctions/");
  const todas = (indice.dados.auctions || []).map((c) => ({ id: c.id, nome: c.name || "" }));
  // Baixa tudo primeiro. Cada casa so entra na conta quando a Blizzard soltou foto nova dela.
  const baixado = {};
  let maisNovo = 0, novas = 0;
  for (const [faccao, palavra] of FACCOES) {
    const porCasa = {}, nova = {}, modMerc = {}, modEquip = {}, guardadas = {};
    let modificado = 0;
    for (const c of todas.filter((c) => c.nome.includes(palavra))) {
      const d = await baixarCasa(c.id);
      // Foto incompleta (uma parte nao veio, ou veio com menos da metade das mercadorias da foto anterior):
      // a casa continua no arquivo com os precos da ultima foto boa, e nada e medido nesta rodada.
      // Senao, todo o estoque que "sumiu" viraria venda (e a casa sumiria do Guia por uma rodada).
      const mercNova = Object.values(d.precos).filter((x) => x.merc).length;
      const mercAntes = anuncios[c.id] && anuncios[c.id].i ? Object.keys(anuncios[c.id].i).length : 0;
      if (d.faltou || !Object.keys(d.precos).length || mercNova < mercAntes * 0.5) {
        if (hist.foto[c.id]) guardadas[c.id] = hist.foto[c.id];
        if (d.faltou || mercAntes) console.log("Foto incompleta da casa " + c.id + " (" + mercNova + " de ~" + mercAntes + " mercadorias): mantidos os precos anteriores.");
        continue;
      }
      porCasa[c.id] = d.precos;
      modMerc[c.id] = d.modMerc || d.modificado || 0;
      modEquip[c.id] = d.modEquip || 0;
      nova[c.id] = d.modificado || 0;
      if (hist.mod[c.id] && d.modificado && d.modificado <= hist.mod[c.id]) delete nova[c.id];
      else novas++;
      if (d.modificado > modificado) modificado = d.modificado;
    }
    baixado[faccao] = { porCasa, nova, modMerc, modEquip, guardadas, modificado };
    if (modificado > maisNovo) maisNovo = modificado;
  }
  if (!novas) { console.log("Sem foto nova da Blizzard ainda."); return; }

  let total = 0;
  for (const [faccao] of FACCOES) {
    const { porCasa, nova, modMerc, modEquip, guardadas, modificado } = baixado[faccao];
    const ids = Object.keys(porCasa);
    const todasIds = [...ids, ...Object.keys(guardadas)].sort((a, b) => a - b);
    if (!todasIds.length) { console.log(faccao + ": nenhuma casa com anuncios."); continue; }

    // Vendas de cada casa com foto nova (comparando com a foto anterior da mesma casa).
    const vendasPorCasa = {};
    for (const id of Object.keys(nova)) {
      const precos = porCasa[id];
      hist.foto[id] = textoPrecos(precos);
      atualizar(hist.casas[id] || (hist.casas[id] = {}), precos, agora);
      if (nova[id]) hist.mod[id] = nova[id];
      // O que nao empilha: se a medida falhar, os precos e os materiais seguem normais.
      try {
        const ge = giro.equip || (giro.equip = {}), ae = anuncios.equip || (anuncios.equip = {});
        const novo = medirEquip(ge[id] || (ge[id] = {}), precos, ae[id], modEquip[id], agora);
        if (novo) ae[id] = novo;
      } catch (e) { console.log("Casa " + id + ": sem medida de equipamento (" + e.message + ")."); }
      // Vendas e giro so com foto nova das mercadorias (a outra parte pode ter mudado sozinha).
      const tM = modMerc[id];
      const ant = anuncios[id];
      if (ant && ant.t && tM && tM <= ant.t) continue;
      let vend = null, horas = 0;
      const hora = Math.floor((tM || Date.now()) / 3600e3);
      const antesLista = ant && ant.i ? desempacotar(ant.i) : null;
      if (antesLista) completarExpira(antesLista, ant.t ? ant.t / 1000 : null);
      // Anuncios guardados por outra regra (hora misturada das duas partes): so recomeca a base.
      if (ant && ant.v === REGRA && ant.t && tM > ant.t && tM - ant.t <= HORAS_MAX * 3600e3) {
        horas = (tM - ant.t) / 3600e3;
        vend = vendas(antesLista, precos, tM / 1000, ant.t / 1000);
        vendasPorCasa[id] = { vend, horas };
        // Hora em que vende: se falhar, o resto da conta segue normal.
        try {
          const gh = giro.horas || (giro.horas = {});
          atualizarHoras(gh[id] || (gh[id] = { t: 0, m: new Array(48).fill(0), v: {}, d: {} }), vend, ant.t / 1000, tM / 1000);
        } catch (e) { console.log("Casa " + id + ": sem medida de hora (" + e.message + ")."); }
      }
      marcarDesde(precos, antesLista, hora, ant && ant.t ? Math.floor(ant.t / 3600e3) : hora, tM ? tM / 1000 : null);
      atualizarGiro(giro[id] || (giro[id] = {}), precos, agora, vend, horas);
      // Altas e iscas: se falhar, o resto segue normal.
      try {
        const ga = giro.altas || (giro.altas = {});
        atualizarAltas(ga[id] || (ga[id] = { desde: 0, i: {} }), giro[id], precos, vend, agora);
      } catch (e) { console.log("Casa " + id + ": sem medida de altas (" + e.message + ")."); }
      anuncios[id] = { t: tM, v: REGRA, i: empacotar(precos) };
    }

    // Preco do meio entre as casas da faccao, para quem ainda nao descobriu a propria casa.
    const meio = {};
    const itens = new Set();
    for (const id of ids) for (const k of Object.keys(porCasa[id])) itens.add(k);
    for (const k of itens) {
      const mins = [], ns = [], qs = [], qms = [], ps = [];
      let merc = false;
      for (const id of ids) { const x = porCasa[id][k]; if (x) { mins.push(x.min); ns.push(x.n); qs.push(x.q); qms.push(x.qm); ps.push(x.p || x.min); merc = merc || !!x.merc; } }
      meio[k] = { min: mediana(mins), n: mediana(ns), q: mediana(qs), qm: mediana(qms), p: mediana(ps), merc };
    }
    const chaveMeio = "meio-" + faccao;
    if (Object.keys(nova).length) {
      // Vendas do "meio": por hora, o do meio entre as casas que mediram.
      let vendMeio = null;
      const medidas = Object.values(vendasPorCasa);
      if (medidas.length) {
        vendMeio = {};
        const chaves = new Set();
        for (const m of medidas) for (const k of Object.keys(m.vend)) chaves.add(k);
        for (const k of chaves) {
          const ms = medidas.filter((m) => k in m.vend);
          vendMeio[k] = { e: mediana(ms.map((m) => m.vend[k].e / m.horas)), c: mediana(ms.map((m) => m.vend[k].c / m.horas)) };
        }
      }
      atualizar(hist.casas[chaveMeio] || (hist.casas[chaveMeio] = {}), meio, agora);
      atualizarGiro(giro[chaveMeio] || (giro[chaveMeio] = {}), meio, agora, vendMeio, 1);
    }

    // Unidades a venda ate o normal, por casa, e o do meio entre elas.
    const aVenda = {}, aVendaMeio = {};
    for (const id of todasIds) aVenda[id] = aVendaAte(giro[id] || {}, porCasa[id]);
    for (const k of itens) {
      const v = todasIds.map((id) => aVenda[id][k]).filter((n) => n != null);
      if (v.length) aVendaMeio[k] = mediana(v);
    }
    const tempo = Math.floor((modificado || Date.now()) / 1000);
    let lua = "-- Precos do Leilao do WoW Forever, gerados pelo robo do Guia Forever. Nao edite.\n";
    lua += "MagoGuiaPrecos = {\n";
    lua += "  tempo = " + tempo + ",\n  baixado = " + agora + ",\n  inicio = " + hist.inicio + ",\n";
    lua += "  faccao = \"" + faccao + "\",\n  casas = {\n";
    for (const id of todasIds) lua += "    [" + id + "] = \"" + (porCasa[id] ? textoPrecos(porCasa[id]) : guardadas[id]) + "\",\n";
    lua += "  },\n  bases = {\n";
    for (const id of todasIds) lua += "    [" + id + "] = \"" + textoBase(hist.casas[id] || {}) + "\",\n";
    lua += "  },\n  base = \"" + textoBase(hist.casas[chaveMeio] || {}) + "\",\n";
    // Giro com 6 espacos de recuo: o atualizador antigo dos PCs so le linhas com 4 e nao se confunde.
    lua += "  giros = {\n";
    for (const id of todasIds) lua += "      [" + id + "] = \"" + textoGiro(giro[id] || {}, porCasa[id]) + "\",\n";
    lua += "  },\n  equips = {\n";
    for (const id of todasIds) lua += "      [" + id + "] = \"" + textoEquip((giro.equip || {})[id]) + "\",\n";
    // Hora em que vende, com 6 espacos (o atualizador antigo ignora).
    lua += "  },\n  horas = {\n";
    for (const id of todasIds) lua += "      [" + id + "] = \"" + textoHoras((giro.horas || {})[id]) + "\",\n";
    // Altas e iscas, com 6 espacos (o atualizador antigo ignora).
    lua += "  },\n  altas = {\n";
    for (const id of todasIds) lua += "      [" + id + "] = \"" + textoAltas((giro.altas || {})[id], agora) + "\",\n";
    // Saem por dia em unidades, com 6 espacos (o atualizador antigo ignora).
    lua += "  },\n  saidas = {\n";
    for (const id of todasIds) lua += "      [" + id + "] = \"" + textoSaidas(giro[id] || {}, aVenda[id]) + "\",\n";
    lua += "  },\n  saida = \"" + textoSaidas(giro[chaveMeio] || {}, aVendaMeio) + "\",\n";
    lua += "  giro = \"" + textoGiro(giro[chaveMeio] || {}) + "\",\n}\n";
    fs.writeFileSync(path.join(SAIDA, "precos-" + faccao + ".lua"), lua);
    total += itens.size;
    console.log(faccao + ": " + todasIds.length + " casas (" + Object.keys(nova).length + " com foto nova, " +
      Object.keys(vendasPorCasa).length + " com vendas medidas), " + itens.size + " itens.");
  }
  if (!total) throw new Error("Nenhuma casa de leilao respondeu.");
  hist.ultimo = maisNovo;
  fs.writeFileSync(HISTORICO, JSON.stringify(hist));
  fs.writeFileSync(GIRO, JSON.stringify(giro));
  fs.writeFileSync(ANUNCIOS, zlib.gzipSync(JSON.stringify(anuncios)));
  fs.writeFileSync(path.join(SAIDA, "tempo.txt"), String(Math.floor(maisNovo / 1000)));
}

// Rodado direto: faz a conta. Carregado pelos testes: so entrega as funcoes da hora em que vende.
if (require.main === module) principal().catch((e) => { console.error("ERRO: " + e.message); process.exit(1); });
else module.exports = { pedacos, atualizarHoras, textoHoras, melhorJanela, atualizarAltas, textoAltas, normalAntes, vendas };
