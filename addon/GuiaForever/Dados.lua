-- Guia Forever: dados fixos do guia (Mago Gélido, Aliança, WoW Forever 1.60.1)
local ADDON, ns = ...
ns = ns or {}

local D = {}
ns.D = D

-- Versao escrita aqui (e nao lida do .toc): o jogo so le o .toc ao abrir, e depois de um /reload
-- o .toc antigo continuaria dizendo a versao velha. Os testes conferem que e igual ao .toc.
D.versao = "1.9.22"

-- Atalho para montar a lista de graus: g(id, nivel). id pode ser nil quando nao confirmado.
local function g(id, nivel) return { id = id, nivel = nivel } end

-- Magias do instrutor. "pt" e o nome mostrado se o jogo nao devolver o nome pelo ID.
-- IDs de grau 1 confirmados (links do Wowhead para o Forever). Graus conferidos com a lista do instrutor do Forever 1.60.1 (dados do Naowh Training).
-- talento = true: o grau 1 vem de talento (nao cobrar no instrutor).
-- outro = true: ensinada pela instrutora de portais, nao pelo instrutor de Mago.
D.magias = {
    { chave = "bola",      pt = "Bola de Fogo",        graus = { g(133,1), g(143,6), g(145,12), g(3140,18), g(8400,24), g(8401,30), g(8402,36), g(10148,42), g(10149,48), g(10150,54), g(10151,60) } },
    { chave = "armgelida", pt = "Armadura Gélida",     graus = { g(168,1), g(7300,10), g(7301,20) } },
    { chave = "intelecto", pt = "Inteligência Arcana", graus = { g(1459,1), g(1460,14), g(1461,28), g(10156,42), g(10157,56) } },
    { chave = "seta",      pt = "Seta de Gelo",        graus = { g(116,4), g(205,8), g(837,14), g(7322,20), g(8406,26), g(8407,32), g(8408,38), g(10179,44), g(10180,50), g(10181,56) } },
    { chave = "agua",      pt = "Conjurar Água",       graus = { g(5504,4), g(5505,10), g(5506,20), g(6127,30), g(10138,40), g(10139,50), g(10140,60) } },
    { chave = "comida",    pt = "Conjurar Comida",     graus = { g(587,6), g(597,12), g(990,22), g(6129,32), g(10144,42), g(10145,52) } },
    { chave = "impacto",   pt = "Impacto de Fogo",     graus = { g(2136,6), g(2137,14), g(2138,22), g(8412,30), g(8413,38), g(10197,46), g(10199,54) } },
    { chave = "polimorfia",pt = "Polimorfia",          graus = { g(118,8), g(12824,20), g(12825,40), g(12826,60) } },
    { chave = "misseis",   pt = "Mísseis Arcanos",     graus = { g(5143,8), g(5144,16), g(5145,24), g(8416,32), g(8417,40), g(10211,48), g(10212,56) } },
    { chave = "nova",      pt = "Nova Congelante",     graus = { g(122,10), g(865,26), g(6131,40), g(10230,54) } },
    { chave = "explosao",  pt = "Explosão Arcana",     graus = { g(1449,14), g(8437,22), g(8438,30), g(8439,38), g(10201,46), g(10202,54) } },
    { chave = "golpe",     pt = "Golpe Flamejante",    graus = { g(2120,16), g(2121,24), g(8422,32), g(8423,40), g(10215,48), g(10216,56) } },
    { chave = "nevasca",   pt = "Nevasca",             graus = { g(10,20), g(6141,28), g(8427,36), g(10185,44), g(10186,52), g(10187,60) } },
    { chave = "lampejo",   pt = "Lampejo",             graus = { g(1953,20) } },
    { chave = "evocacao",  pt = "Evocação",            graus = { g(12051,20) } },
    { chave = "escudo",    pt = "Escudo de Mana",      graus = { g(1463,20), g(8494,28), g(8495,36), g(10191,44), g(10192,52), g(10193,60) } },
    { chave = "protgelo",  pt = "Proteção contra Gelo",graus = { g(6143,22), g(8461,32), g(8462,42), g(10177,52) } },
    { chave = "contra",    pt = "Contrafeitiço",       graus = { g(2139,24) } },
    { chave = "cone",      pt = "Cone de Frio",        graus = { g(120,26), g(8492,34), g(10159,42), g(10160,50), g(10161,58) } },
    { chave = "lanca",     pt = "Lança de Gelo",       talento = true, graus = { g(1312002,20), g(400640,28), g(1240044,34), g(1240045,42), g(1240046,48), g(1240047,56) } },
    { chave = "armgelo",   pt = "Armadura de Gelo",    graus = { g(7302,30), g(7320,40), g(10219,50), g(10220,60) } },
    { chave = "armmago",   pt = "Armadura de Mago",    graus = { g(6117,34), g(22782,46), g(22783,58) } },
    { chave = "barreira",  pt = "Barreira de Gelo",    talento = true, graus = { g(11426,40), g(13031,46), g(13032,52), g(13033,58) } },
    { chave = "teleporte", pt = "Teleporte: Ventobravo", outro = true, graus = { g(3561,20) } },
    { chave = "portal",    pt = "Portal: Ventobravo",    outro = true, graus = { g(10059,40) } },
}

-- Custo de cada magia no instrutor (cobre), lista do instrutor do Forever 1.60.1.
D.custo = { [1459]=10, [5504]=100, [116]=100, [587]=100, [2136]=100, [143]=100, [5143]=200, [205]=200, [118]=200, [5505]=300, [7300]=300, [122]=300, [597]=600, [604]=600, [145]=600, [130]=600, [1449]=900, [1460]=900, [2137]=900, [837]=900, [5144]=1700, [2120]=1700, [1008]=1800, [3140]=1800, [475]=1800, [1953]=2100, [10]=2100, [5506]=2100, [12051]=2100, [543]=2100, [7301]=2100, [7322]=2100, [1463]=2100, [12824]=2100, [3562]=2000, [3561]=2000, [8437]=3300, [990]=3300, [2138]=3300, [6143]=3300, [2948]=3300, [5145]=4300, [2139]=4300, [8450]=4300, [8400]=4300, [2121]=4300, [12505]=4300, [120]=4800, [865]=4800, [8406]=4800, [1461]=5500, [6141]=5500, [759]=5500, [400640]=5500, [8494]=5500, [8444]=5500, [8455]=6200, [1239696]=6200, [8438]=6200, [6127]=6200, [8412]=6200, [8457]=6200, [8401]=6200, [7302]=6200, [12522]=6200, [3565]=8000, [8416]=8000, [6129]=8000, [8422]=8000, [8461]=8000, [8407]=8000, [8492]=9000, [1240044]=9000, [6117]=9000, [8445]=9000, [1326080]=11000, [13018]=11000, [8427]=11000, [8451]=11000, [8402]=11000, [8495]=11000, [12523]=11000, [8439]=12000, [3552]=12000, [8413]=12000, [8408]=12000, [1239697]=13000, [8417]=13000, [10138]=13000, [8458]=13000, [8423]=13000, [6131]=13000, [401502]=13000, [7320]=13000, [12825]=13000, [11416]=15000, [10059]=15000, [8446]=13000, [10169]=14000, [10156]=14000, [10159]=14000, [10144]=14000, [10148]=14000, [8462]=14000, [1240045]=14000, [12524]=14000, [13019]=15000, [10185]=15000, [10179]=15000, [10191]=15000, [10201]=20000, [10197]=20000, [13031]=20000, [22782]=21000, [10205]=20000, [10211]=21000, [1326081]=22000, [10053]=21000, [10173]=21000, [10149]=21000, [10215]=21000, [1240046]=21000, [12525]=21000, [1239699]=23000, [10160]=23000, [10139]=23000, [10223]=23000, [10180]=23000, [1237312]=23000, [10219]=23000, [11419]=32000, [1297659]=0, [13020]=24000, [10186]=24000, [10145]=24000, [10177]=24000, [13032]=24000, [10192]=24000, [10206]=24000, [10170]=26000, [10202]=26000, [10199]=26000, [10150]=26000, [10230]=26000, [12526]=26000, [10157]=28000, [10212]=28000, [10216]=28000, [10181]=28000, [1240047]=28000, [10161]=29000, [10054]=29000, [13033]=29000, [22783]=29000, [10207]=29000, [1239700]=30000, [1326082]=30000, [13021]=30000, [10187]=30000, [10140]=0, [10174]=30000, [10225]=30000, [10151]=30000, [1237313]=30000, [10220]=30000, [10193]=30000, [12826]=30000, [28272]=0, [18809]=30000 }

D.magiaPorChave = {}
D.magiaPorID = {}
for _, m in ipairs(D.magias) do
    D.magiaPorChave[m.chave] = m
    for i, grau in ipairs(m.graus) do
        if grau.id then D.magiaPorID[grau.id] = { magia = m, grau = i } end
    end
end

-- Auras extras que contam como protecao ativa.
D.auraBrilhoArcano = 23028

-- Talentos da rota Gelida. Nomes conferidos no cliente ptBR do Forever 1.60.1 (12/12/2026).
D.talentos = {
    seta_apr     = { pt = "Seta de Gelo Aprimorada",  nomes = { "Seta de Gelo Aprimorada", "Improved Frostbolt" }, ids = { 11070 } },
    precisao     = { pt = "Precisão",                 nomes = { "Precisão", "Precisão Elemental", "Elemental Precision", "Precision" }, ids = { 29438 } },
    ulceracao    = { pt = "Queimadura de Frio",       nomes = { "Queimadura de Frio", "Ulceração pelo Frio", "Enregelamento", "Frostbite" }, ids = { 11071 } },
    lanca        = { pt = "Lança de Gelo",            nomes = { "Lança de Gelo", "Ice Lance" }, ids = { 1312002 } },
    estilhacos   = { pt = "Estilhaços de Gelo",       nomes = { "Estilhaços de Gelo", "Ice Shards" }, ids = { 11207 } },
    bloco        = { pt = "Bloco de Gelo",            nomes = { "Bloco de Gelo", "Ice Block" }, ids = { 11958 } },
    estilhacar   = { pt = "Estilhaçar",               nomes = { "Estilhaçar", "Shatter" }, ids = { 11170 } },
    dedos        = { pt = "Dedos Glaciais",           nomes = { "Dedos Glaciais", "Dedos de Gelo", "Fingers of Frost" }, ids = {} },
    rajada       = { pt = "Ruptura do Gelo",          nomes = { "Ruptura do Gelo", "Rajada Fria", "Frio Repentino", "Frio Súbito", "Cold Snap" }, ids = { 12472 } },
    cone_apr     = { pt = "Cone de Frio Aprimorado",  nomes = { "Cone de Frio Aprimorado", "Improved Cone of Cold" }, ids = { 11190 } },
    calafrio     = { pt = "Calafrio do Inverno",      nomes = { "Calafrio do Inverno", "Calafrio Invernal", "Winter's Chill" }, ids = { 11180 } },
    barreira     = { pt = "Barreira de Gelo",         nomes = { "Barreira de Gelo", "Ice Barrier" }, ids = { 11426 } },
    canal_gelida = { pt = "Canalização Glacial",      nomes = { "Canalização Glacial", "Canalização Gélida", "Frost Channeling" }, ids = { 11160 } },
    nevasca_apr  = { pt = "Nevasca Aprimorada",       nomes = { "Nevasca Aprimorada", "Improved Blizzard" }, ids = { 11185 } },
    canal_apr    = { pt = "Canalização Aprimorada",   nomes = { "Canalização Aprimorada", "Improved Arcane Missiles" }, ids = { 11237 } },
    concentracao = { pt = "Concentração Arcana",      nomes = { "Concentração Arcana", "Arcane Concentration" }, ids = { 11213 } },
    barragem     = { pt = "Salva de Mísseis",         nomes = { "Salva de Mísseis", "Barragem de Mísseis", "Missile Barrage" }, ids = { 400588 } },
    sutileza     = { pt = "Subterfúgio Arcano",       nomes = { "Subterfúgio Arcano", "Sutileza Arcana", "Arcane Subtlety" }, ids = { 11210 } },
}

-- Ordem dos pontos: { nivel inicial, nivel final, talento }. Um ponto por nivel a partir do 10.
D.ordemTalentos = {
    { 10, 14, "seta_apr" }, { 15, 17, "precisao" }, { 18, 19, "ulceracao" }, { 20, 20, "lanca" },
    { 21, 24, "estilhacos" }, { 25, 25, "bloco" }, { 26, 26, "estilhacos" }, { 27, 29, "estilhacar" },
    { 30, 31, "dedos" }, { 32, 32, "rajada" }, { 33, 34, "cone_apr" }, { 35, 39, "calafrio" },
    { 40, 40, "barreira" }, { 41, 41, "cone_apr" }, { 42, 42, "ulceracao" }, { 43, 45, "canal_gelida" },
    { 46, 48, "nevasca_apr" }, { 49, 53, "canal_apr" }, { 54, 57, "concentracao" }, { 58, 58, "barragem" },
    { 59, 60, "sutileza" },
}
D.primeiroNivelTalento = 10

-- Sequencia plana: sequencia[1] e o ponto do nivel 10, sequencia[2] o do nivel 11 etc.
D.sequencia = {}
for _, faixa in ipairs(D.ordemTalentos) do
    for _ = faixa[1], faixa[2] do
        D.sequencia[#D.sequencia + 1] = faixa[3]
    end
end

-- Itens conjurados (IDs do Classic). Itens com "Conjurad" no nome tambem contam.
D.aguas   = { [5350] = true, [2288] = true, [2136] = true, [3772] = true, [8077] = true, [8078] = true, [8079] = true }
D.comidas = { [5349] = true, [1113] = true, [1114] = true, [1487] = true, [8075] = true, [8076] = true, [22895] = true }
D.minimoConjurado = 4

-- Pericias (linhas de pericia) e nomes aceitos.
D.pericias = {
    alfaiataria = { pt = "Alfaiataria",        id = 197, nomes = { "Alfaiataria", "Tailoring" }, primaria = true },
    encantamento= { pt = "Encantamento",       id = 333, nomes = { "Encantamento", "Enchanting" }, primaria = true },
    culinaria   = { pt = "Culinária",          id = 185, nomes = { "Culinária", "Cooking" } },
    socorros    = { pt = "Primeiros Socorros", id = 129, nomes = { "Primeiros Socorros", "First Aid" } },
}
D.periciasMontaria = { 762, 148, 149, 150, 152, 533, 553, 554, 713 }
D.nomesMontaria = { "Montaria", "Equitação", "Riding", "Hipismo" }
D.magiaMontaria = 33388

D.ouroMontaria = 100          -- meta em ouro no nivel 40
D.nivelMontaria = 40
D.nivelAvisoMontaria = 30
D.manaBaixa = 0.40
D.nivelVarinha = 10
D.nivelVarinhaForte = 13
D.nivelProfissoes = 10

-- Dicas quando nao ha nada pendente: { nivel minimo, texto }. Vale a ultima que o nivel alcanca.
D.dicasLuta = {
    { 1,  "Ataque com Bola de Fogo. No nível 4 você troca por Seta de Gelo." },
    { 4,  "Luta: Seta de Gelo (tecla 1) até o inimigo cair." },
    { 10, "Luta: Seta de Gelo (1). Inimigo encostou: Nova Congelante (3), afaste e continue." },
    { 20, "Luta: Seta de Gelo (1). Alvo congelado: Lança de Gelo (2). Aperto: Nova Congelante (3) e Lampejo (Q)." },
    { 26, "Luta: Seta de Gelo (1), Lança de Gelo (2) no congelado. Vários inimigos: Nova (3), Cone de Frio (4), Nevasca (5)." },
    { 40, "Luta: Barreira de Gelo (G) antes de puxar. Seta (1), Lança (2) no congelado. Perigo: Bloco de Gelo (F)." },
}
D.dicasGerais = {
    "Leilão é só para vender. Não compre armas nem armaduras lá enquanto sobe de nível.",
    "Sem mana no meio da luta? Use a varinha (tecla R).",
    "Inimigo lançando magia? Contrafeitiço (tecla E) interrompe, a partir do nível 24.",
    "A magia na barra não troca de grau sozinha. Depois do instrutor, arraste o grau novo do grimório.",
    "Em trio: dê Inteligência Arcana nos amigos e faça água para todos.",
}

