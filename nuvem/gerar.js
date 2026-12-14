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
const ESTUDO = path.join(SAIDA, "estudo.json");  // estudo "vender mais caro": quanto acima do menor vende, e em quantas horas
// Faixas do estudo: quanto o anuncio estava acima do menor preco da foto (ate 2%, 10%, 20%, 35%, 50% e acima).
const FAIXAS_ESTUDO = [0.02, 0.10, 0.20, 0.35, 0.50, Infinity];
const HORAS_RAPIDO = 8;      // "vendeu rapido" = em ate 8 horas desde que apareceu
// Tempo restante do anuncio: S = menos de 30 min, M = ate 2 h, L = 2 a 12 h, V = mais de 12 h.
const TEMPO = { SHORT: "S", MEDIUM: "M", LONG: "L", VERY_LONG: "V" };
const REANUNCIO = [0.90, 1.10]; // anuncio novo da mesma quantidade e preco parecido: e o mesmo vendedor reanunciando
const PROFUNDIDADE = 0.03;   // preco "de verdade" da foto: o das unidades que ficam nos 3% mais baratos do estoque
const VENDA_FOLGA = 1.02;    // anuncio que sumiu custando ate 2% acima do menor de agora: foi comprado
const HORAS_MAX = 6;         // foto mais velha que isso nao serve para medir venda (buraco grande demais)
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
    (porItem[item] || (porItem[item] = [])).push([cada, qtd, a.id, a.time_left]);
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
    // Todos os anuncios entram (com o tempo restante): o que vai expirar e marcado e, se sumir, nao conta como venda.
    if (mercadoria) x.lista = l.map(([cada, qtd, id, tl]) => [id, qtd, cada, null, TEMPO[tl] || null]);
  }
}

// Vendas entre duas fotos, anuncio por anuncio (so materiais empilhaveis).
//  - o anuncio continua e a quantidade caiu: alguem comprou parte;
//  - o anuncio sumiu e custava ate 2% acima do menor de agora: foi comprado
//    (quem cancela ou deixa expirar costuma estar mais caro que o mercado; cancelar para baixar o preco
//    tambem fica de fora, porque o anuncio velho estava acima do novo menor);
//  - o item sumiu todo: so conta o que estava ate 15% acima do menor da foto anterior.
// Cuidados (cada um ja visto nos dados ou na revisao):
//  - anuncio que sumiu so conta como vendido se nao podia ter expirado: estava com mais de 12 h
//    (ou com 2 a 12 h e a foto nova veio em ate 2 h). Sem o tempo restante (formato velho), nao conta;
//  - anuncio novo da mesma quantidade e preco parecido no lugar do que sumiu: e reanuncio, nao venda.
// antes: { item: [[id, qtd, preco, desde, tempo], ...] }; precos: resumo da foto nova; horas: tempo entre as fotos.
// Devolve { item: unidades vendidas }.
function vendas(antes, precos, horas, estudo, hora) {
  const r = {};
  for (const [item, lista] of Object.entries(antes)) {
    const x = precos[item];
    const agora = new Map();
    const idsAntes = new Set(lista.map((a) => a[0]));
    const novos = [];
    if (x && x.lista) for (const [id, qtd, preco] of x.lista) { agora.set(id, qtd); if (!idsAntes.has(id)) novos.push({ qtd, preco, usado: false }); }
    let menorAntes = Infinity;
    for (const a of lista) if (a[2] < menorAntes) menorAntes = a[2];
    const teto = x ? x.min * VENDA_FOLGA : menorAntes * 1.15;
    let v = 0;
    for (const [id, qtd, preco, desde, tempo] of lista) {
      const q = agora.get(id);
      let vendeu = 0, sumiu = 0;
      if (q != null) { if (q < qtd) vendeu = qtd - q; }
      else {
        const naoExpirava = tempo === "V" || (tempo === "L" && horas <= 2);
        const re = novos.find((n) => !n.usado && n.qtd === qtd && n.preco >= preco * REANUNCIO[0] && n.preco <= preco * REANUNCIO[1]);
        if (re) re.usado = true;
        if (naoExpirava && !re && preco <= teto) vendeu = qtd;
        else sumiu = qtd;
      }
      v += vendeu;
      if (estudo && (vendeu || sumiu) && menorAntes > 0 && menorAntes < Infinity) {
        const acima = preco / menorAntes - 1 + 1e-9;   // 1e-9: 60/50 da 0,1999... e cairia na faixa errada
        const f = FAIXAS_ESTUDO.findIndex((lim) => acima < lim);
        const e = estudo[item] || (estudo[item] = new Array(FAIXAS_ESTUDO.length * 3).fill(0));
        e[f * 3] += vendeu;
        if (vendeu && desde != null && hora - desde <= HORAS_RAPIDO) e[f * 3 + 1] += vendeu;
        e[f * 3 + 2] += sumiu;
      }
    }
    r[item] = v;
  }
  return r;
}

// Guarda os anuncios em texto curto: "id36.qtd.preco.desde36;..." por item (desde = hora em que o anuncio apareceu).
//  Formato: "id36.qtd.preco.desde36.tempo" (desde e tempo podem faltar nos anuncios guardados no formato velho).
const empacotar = (precos) => {
  const o = {};
  for (const [k, x] of Object.entries(precos)) if (x.lista) o[k] = x.lista.map(([id, q, c, d, tl]) => id.toString(36) + "." + q + "." + c + "." + (d != null ? d.toString(36) : "") + "." + (tl || "")).join(";");
  return o;
};
const desempacotar = (o) => {
  const r = {};
  for (const [k, t] of Object.entries(o || {})) r[k] = t ? t.split(";").map((s) => { const [id, q, c, d, tl] = s.split("."); return [parseInt(id, 36), +q, +c, d ? parseInt(d, 36) : null, tl || null]; }) : [];
  return r;
};
// Marca em cada anuncio novo a hora em que apareceu (o que ja existia guarda a hora antiga).
//  Anuncio da foto anterior sem hora (formato velho): conta desde a foto anterior.
function marcarDesde(precos, antes, hora, horaAntes) {
  const visto = new Map();
  for (const lista of Object.values(antes || {})) for (const [id, , , d] of lista) visto.set(id, d != null ? d : horaAntes);
  for (const x of Object.values(precos)) if (x.lista) for (const a of x.lista) a[3] = visto.has(a[0]) ? visto.get(a[0]) : hora;
}

async function baixarCasa(id) {
  const precos = {};
  let modificado = null;
  const base = "/data/wow/ruleset/" + RULESET + "/auctions/" + id;
  let faltou = false;
  for (const caminho of [base, base + "/commodities"]) {
    const r = await pedir(caminho);
    if (!r) { faltou = true; continue; }
    resumir(r.dados.auctions, precos, caminho.endsWith("/commodities"));
    const t = r.modificado ? Date.parse(r.modificado) : 0;
    if (t > (modificado || 0)) modificado = t;
  }
  return { precos, modificado, faltou };
}

// Estudo do dia (todas as casas juntas); guarda os ultimos 7 dias.
function estudoDoDia(tudo, agora) {
  const dia = Math.floor(agora / 86400);
  let b = tudo.d[tudo.d.length - 1];
  if (!b || b.dia !== dia) { b = { dia, i: {} }; tudo.d.push(b); while (tudo.d.length > DIAS_CONTA) tudo.d.shift(); }
  return b.i;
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
// as unidades vendidas, a soma das unidades no minimo, as horas medidas e os precos robustos de cada foto.
// g: { item: { d: [[dia, somaMin, fotos, somaQ, vendidas, somaQm, horas, precos]] } }
//  precos: lista do dia de hoje; nos dias que ja passaram vira um numero so (o preco do meio do dia).
//  Dias antigos (antes da conta anuncio por anuncio) nao tem horas: valem como estavam.
// vend: { item: unidades vendidas desde a foto anterior } ou null (sem foto anterior boa); horas: tempo entre as fotos.
function atualizarGiro(g, precos, agora, vend, horas) {
  const dia = Math.floor(agora / 86400);
  const balde = (e) => {
    let b = e.d[e.d.length - 1];
    if (!b || b[0] !== dia) {
      for (const velho of e.d) if (Array.isArray(velho[7])) velho[7] = mediana(velho[7]);
      b = [dia, 0, 0, 0, 0, 0, 0, []]; e.d.push(b); while (e.d.length > DIAS_GUARDADOS) e.d.shift();
    }
    // Dia que comecou com a conta antiga: a saida antiga (estoque que sumiu) nao se mistura com as vendas novas.
    if (b.length < 8) { b[4] = 0; b[6] = 0; b[7] = []; }
    return b;
  };
  for (const [k, x] of Object.entries(precos)) {
    if (!x.merc) continue;
    const e = g[k] || (g[k] = { d: [] });
    delete e.u;
    const b = balde(e);
    b[1] += x.min; b[2] += 1; b[3] += x.q; b[5] += x.qm || 0;
    if (Array.isArray(b[7])) b[7].push(x.p || x.min);
    if (vend) { b[4] += vend[k] || 0; b[6] += horas; }
  }
  // Item que sumiu do Leilao: as vendas dele ainda contam.
  if (vend) for (const [k, v] of Object.entries(vend)) {
    if (precos[k] && precos[k].merc) continue;
    const e = g[k];
    if (!e) continue;
    const b = balde(e);
    b[4] += v; b[6] += horas;
  }
  for (const [k, e] of Object.entries(g)) {
    // Item que nao aparece ha mais de 14 dias sai do arquivo.
    if (e.d.length && e.d[e.d.length - 1][0] < dia - DIAS_GUARDADOS) delete g[k];
  }
}

// Resumo para o addon: "item:normal:giro%:dias:emMinimo"
//  normal = preco do meio dos ultimos 7 dias (cada dia vale o preco do meio das suas fotos);
//  giro = quanto do estoque e vendido por dia (em %); emMinimo = unidades no preco minimo (media da semana).
const precoDoDia = (b) => (Array.isArray(b[7]) ? (b[7].length ? mediana(b[7]) : null) : (typeof b[7] === "number" ? b[7] : null)) ?? b[1] / b[2];
// Vendas por dia: com horas medidas, conta proporcional (24 h); dia antigo vale como estava.
const vendaDoDia = (b) => (b.length >= 8 ? (b[6] >= 1 ? (b[4] / b[6]) * 24 : null) : b[4]);
function textoGiro(g) {
  const partes = [];
  for (const k of Object.keys(g).map(Number).sort((a, b) => a - b)) {
    const d = g[k].d.filter((b) => b[2] > 0).slice(-DIAS_CONTA);
    if (!d.length) continue;
    const normal = mediana(d.map(precoDoDia));
    const qMedia = d.reduce((s, b) => s + b[3] / b[2], 0) / d.length;
    const vendasDias = d.map(vendaDoDia).filter((v) => v != null);
    const saidaDia = vendasDias.length ? mediana(vendasDias) : 0;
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
  hist.mod = hist.mod || {};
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
    const porCasa = {}, nova = {};
    let modificado = 0;
    for (const c of todas.filter((c) => c.nome.includes(palavra))) {
      const d = await baixarCasa(c.id);
      if (!Object.keys(d.precos).length) continue;
      // Foto incompleta (uma parte nao veio, ou veio com menos da metade das mercadorias da foto anterior):
      // pula a casa nesta rodada sem mexer em nada. Senao, todo o estoque que "sumiu" viraria venda.
      const mercNova = Object.values(d.precos).filter((x) => x.merc).length;
      const mercAntes = anuncios[c.id] && anuncios[c.id].i ? Object.keys(anuncios[c.id].i).length : 0;
      if (d.faltou || mercNova < mercAntes * 0.5) {
        console.log("Foto incompleta da casa " + c.id + " (" + mercNova + " de ~" + mercAntes + " mercadorias): pulada nesta rodada.");
        continue;
      }
      porCasa[c.id] = d.precos;
      nova[c.id] = d.modificado || 0;
      if (hist.mod[c.id] && d.modificado && d.modificado <= hist.mod[c.id]) delete nova[c.id];
      else novas++;
      if (d.modificado > modificado) modificado = d.modificado;
    }
    baixado[faccao] = { porCasa, nova, modificado };
    if (modificado > maisNovo) maisNovo = modificado;
  }
  if (!novas) { console.log("Sem foto nova da Blizzard ainda."); return; }

  let total = 0;
  for (const [faccao] of FACCOES) {
    const { porCasa, nova, modificado } = baixado[faccao];
    const ids = Object.keys(porCasa);
    if (!ids.length) { console.log(faccao + ": nenhuma casa com anuncios."); continue; }

    // Vendas de cada casa com foto nova (comparando com a foto anterior da mesma casa).
    const vendasPorCasa = {};
    for (const id of Object.keys(nova)) {
      const precos = porCasa[id];
      const ant = anuncios[id];
      let vend = null, horas = 0;
      const hora = Math.floor((nova[id] || Date.now()) / 3600e3);
      const antesLista = ant && ant.i ? desempacotar(ant.i) : null;
      if (ant && ant.t && nova[id] > ant.t && nova[id] - ant.t <= HORAS_MAX * 3600e3) {
        horas = (nova[id] - ant.t) / 3600e3;
        // Estudo "vender mais caro" desligado ate ser refeito (a faixa precisa ser a da criacao do anuncio).
        vend = vendas(antesLista, precos, horas, null, hora);
        vendasPorCasa[id] = { vend, horas };
      }
      marcarDesde(precos, antesLista, hora, ant && ant.t ? Math.floor(ant.t / 3600e3) : hora);
      atualizar(hist.casas[id] || (hist.casas[id] = {}), precos, agora);
      atualizarGiro(giro[id] || (giro[id] = {}), precos, agora, vend, horas);
      anuncios[id] = { t: nova[id], i: empacotar(precos) };
      if (nova[id]) hist.mod[id] = nova[id];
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
          const v = medidas.filter((m) => k in m.vend).map((m) => m.vend[k] / m.horas);
          vendMeio[k] = mediana(v);
        }
      }
      atualizar(hist.casas[chaveMeio] || (hist.casas[chaveMeio] = {}), meio, agora);
      atualizarGiro(giro[chaveMeio] || (giro[chaveMeio] = {}), meio, agora, vendMeio, 1);
    }

    const tempo = Math.floor((modificado || Date.now()) / 1000);
    let lua = "-- Precos do Leilao do WoW Forever, gerados pelo robo do Guia Forever. Nao edite.\n";
    lua += "MagoGuiaPrecos = {\n";
    lua += "  tempo = " + tempo + ",\n  baixado = " + agora + ",\n  inicio = " + hist.inicio + ",\n";
    lua += "  faccao = \"" + faccao + "\",\n  casas = {\n";
    for (const id of ids) lua += "    [" + id + "] = \"" + textoPrecos(porCasa[id]) + "\",\n";
    lua += "  },\n  bases = {\n";
    for (const id of ids) lua += "    [" + id + "] = \"" + textoBase(hist.casas[id] || {}) + "\",\n";
    lua += "  },\n  base = \"" + textoBase(hist.casas[chaveMeio] || {}) + "\",\n";
    // Giro com 6 espacos de recuo: o atualizador antigo dos PCs so le linhas com 4 e nao se confunde.
    lua += "  giros = {\n";
    for (const id of ids) lua += "      [" + id + "] = \"" + textoGiro(giro[id] || {}) + "\",\n";
    lua += "  },\n  giro = \"" + textoGiro(giro[chaveMeio] || {}) + "\",\n}\n";
    fs.writeFileSync(path.join(SAIDA, "precos-" + faccao + ".lua"), lua);
    total += itens.size;
    console.log(faccao + ": " + ids.length + " casas (" + Object.keys(nova).length + " com foto nova, " +
      Object.keys(vendasPorCasa).length + " com vendas medidas), " + itens.size + " itens.");
  }
  if (!total) throw new Error("Nenhuma casa de leilao respondeu.");
  hist.ultimo = maisNovo;
  fs.writeFileSync(HISTORICO, JSON.stringify(hist));
  fs.writeFileSync(GIRO, JSON.stringify(giro));
  fs.writeFileSync(ANUNCIOS, zlib.gzipSync(JSON.stringify(anuncios)));
  fs.writeFileSync(path.join(SAIDA, "tempo.txt"), String(Math.floor(maisNovo / 1000)));
}

principal().catch((e) => { console.error("ERRO: " + e.message); process.exit(1); });
