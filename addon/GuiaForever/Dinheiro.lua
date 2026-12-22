-- Guia Forever: dinheiro. Decide onde cada item rende mais (comerciante, Leilao ou desencantar)
-- e o que fabricar para lucrar ou para subir a profissao.
-- Precos do Leilao sao do proprio Guia: o que ele ve no Leilao aberto, o que os amigos do grupo
-- viram e o arquivo do robo (de hora em hora). Nao depende de nenhum outro addon.
local ADDON, ns = ...
local D = ns.D

local Din = {}
ns.Dinheiro = Din

local CINZA_DICA = "|cff8a857c"
local CORTE = 0.95            -- o Leilao fica com 5%
local OFERTA_MINIMA = 3       -- com menos anuncios que isso, o preco do Leilao nao e confiavel
local LUCRO_MINIMO = 100      -- 1 de prata: abaixo disso nao vale o trabalho
local MARGEM_MINIMA = 0.25    -- e pelo menos 25% acima do custo dos materiais
local ENCANTAMENTO = 333

local function chamar(f, ...)
    if type(f) ~= "function" then return false end
    return pcall(f, ...)
end

-- O numero e a moeda desenhada do jogo (sem escrever "o", "p" e "c").
function Din.Moedas(cobre)
    cobre = math.floor(tonumber(cobre) or 0)
    local o = math.floor(cobre / 10000)
    local p = math.floor((cobre % 10000) / 100)
    local c = cobre % 100
    local t = {}
    if o > 0 then t[#t + 1] = o .. "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t" end
    if p > 0 then t[#t + 1] = p .. "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t" end
    if c > 0 or #t == 0 then t[#t + 1] = c .. "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t" end
    return table.concat(t, "\194\160")      -- espaco que nao quebra a linha: o valor fica inteiro
end

------------------------------------------------------------------------
-- Precos
------------------------------------------------------------------------
-- Precos proprios: arquivo PrecosBlizzard.lua, gravado pelo programa de precos (servico da Blizzard).
local proprio, proprioCasa, baseTab, baseCasa
local function casaEscolhida()
    local P = _G.MagoGuiaPrecos
    if type(P) ~= "table" then return nil end
    local c = (MagoGuiaDB and MagoGuiaDB.casa) or P.casa
    if c and P.casas and P.casas[c] then return c end
    return nil
end

local function decodificar(texto)
    local t = {}
    for id, mn, n in string.gmatch(texto or "", "(%d+):(%d+):(%d+)") do
        t[tonumber(id)] = { tonumber(mn), tonumber(n) }
    end
    return t
end

-- Tabela de precos da sua casa (ou do meio entre as casas, se ainda nao sabe qual e a sua).
function Din.PrecosProprios()
    local P = _G.MagoGuiaPrecos
    if type(P) ~= "table" or type(P.casas) ~= "table" then return nil end
    local c = casaEscolhida()
    local chave = c or "meio"
    if proprio and proprioCasa == chave then return proprio end
    if c then
        proprio = decodificar(P.casas[c])
    else
        local todas, meio = {}, {}
        for _, txt in pairs(P.casas) do todas[#todas + 1] = decodificar(txt) end
        local ids = {}
        for _, tab in ipairs(todas) do for id in pairs(tab) do ids[id] = true end end
        for id in pairs(ids) do
            local mins, ns = {}, {}
            for _, tab in ipairs(todas) do local x = tab[id]; if x then mins[#mins + 1] = x[1]; ns[#ns + 1] = x[2] end end
            table.sort(mins); table.sort(ns)
            meio[id] = { mins[math.floor(#mins / 2) + 1], ns[math.floor(#ns / 2) + 1] }
        end
        proprio = meio
    end
    proprioCasa = chave
    return proprio
end

function Din.EsquecerPrecos() proprio, proprioCasa = nil, nil end

-- Linha de base e recorde de cada item: { base, recorde }.
function Din.BaseRecorde(id)
    local P = _G.MagoGuiaPrecos
    if type(P) ~= "table" then return nil end
    -- Recordes da sua casa, se o addon ja sabe qual e; senao os do meio entre as casas.
    local c = casaEscolhida()
    local texto = (c and type(P.bases) == "table" and P.bases[c]) or P.base
    if not texto then return nil end
    local chave = c or "meio"
    if not baseTab or baseCasa ~= chave then
        baseTab, baseCasa = {}, chave
        for i, b, r in string.gmatch(texto, "(%d+):(%d+):(%d+)") do baseTab[tonumber(i)] = { tonumber(b), tonumber(r) } end
    end
    return baseTab[id]
end

------------------------------------------------------------------------
-- Giro (robo): preco normal da semana, quanto do estoque sai por dia e quantas unidades ficam no minimo.
-- So existe para materiais empilhaveis e depois de alguns dias de fotos.
-- Formato: "item:normal:giro:dias:emMinimo[:giroCerto:diasMedidos]". Os dois ultimos vieram depois:
-- com eles, giro so vale com 3 dias medidos pela regra de vendas atual; antes disso fica nil (desconhecido,
-- que e diferente de zero: zero quer dizer "ninguem compra"). giroCerto = so as vendas certas (o minimo).
------------------------------------------------------------------------
local DIAS_MEDIDOS_MINIMOS = 3
local DIAS_MINIMOS = 5      -- antes disso o Guia nao tem semana para comparar
local GIRO_MINIMO = 20      -- % do estoque que precisa sair por dia para valer guardar
local GUARDAR_ABAIXO = 0.80 -- preco de agora 20% abaixo do normal: guarde
local ALTA_ACIMA = 1.25     -- preco de agora 25% acima do normal: em alta
local giroTab, giroCasa, giroTexto

-- Todos os giros da sua casa (id -> giro), para quem precisa olhar o Leilao inteiro.
function Din.Giros()
    local P = _G.MagoGuiaPrecos
    if type(P) ~= "table" then return {} end
    Din.Giro(0)   -- monta a tabela da casa certa
    return giroTab or {}
end

function Din.Giro(id)
    local P = _G.MagoGuiaPrecos
    if type(P) ~= "table" or not id then return nil end
    local c = casaEscolhida()
    local texto = (c and type(P.giros) == "table" and P.giros[c]) or P.giro
    if type(texto) ~= "string" then return nil end
    local chave = c or "meio"
    if not giroTab or giroCasa ~= chave or giroTexto ~= texto then
        giroTab, giroCasa, giroTexto = {}, chave, texto
        for parte in string.gmatch(texto, "[^,]+") do
            local i, nm, g, d, qm, rest = string.match(parte, "^(%d+):(%d+):(%d+):(%d+):(%d+)(.*)$")
            if i then
                local e = { normal = tonumber(nm), giro = tonumber(g), dias = tonumber(d), emMinimo = tonumber(qm) }
                local gc, med = string.match(rest, "^:(%d+):(%d+)")
                if med then
                    e.diasMedidos = tonumber(med)
                    if e.diasMedidos < DIAS_MEDIDOS_MINIMOS then e.giro = nil else e.giroCerto = tonumber(gc) end
                    -- Mercado de Acoes: menor e maior dia, preco de agora e unidades a venda ate esse preco. O ultimo (pode faltar):
                    -- unidades mais baratas que o preco de anunciar (Din.ACAO_CAMINHO); elas vendem antes.
                    local me, ma, ag, un = string.match(rest, "^:%d+:%d+:(%d+):(%d+):(%d+):(%d+)")
                    if me then e.menorDia, e.maiorDia, e.agora, e.baratas = tonumber(me), tonumber(ma), tonumber(ag), tonumber(un) end
                    e.frente = tonumber((string.match(rest, "^:%d+:%d+:%d+:%d+:%d+:%d+:(%d+)")))
                end
                e.anunciados = tonumber((string.match(rest, "/(%d+)$")))   -- unidades a venda na ultima foto do robo (Davi, 17/12)
                e.anunciadosTodos = e.anunciados   -- todas, a qualquer preco: e o que a coluna A venda mostra
                giroTab[tonumber(i)] = e
            end
        end
        -- Saem por dia em UNIDADES, prontas do robo (conferencia de 20/12): "item:saemDia:certasDia[:aVenda]".
        -- aVenda = anunciadas ate 1,25x o normal. Robo antigo sem essa tabela: Din.SaemDia faz a conta velha.
        local ts = (c and type(P.saidas) == "table" and P.saidas[c]) or P.saida
        if type(ts) == "string" then
            for i, s, ce, av in string.gmatch(ts, "(%d+):(%d+):(%d+):?(%d*)") do
                local e = giroTab[tonumber(i)]
                if e then
                    e.saemDia, e.certasDia = tonumber(s), tonumber(ce)
                    -- Perto do normal (ate 1,25x): serve para a Fila. A coluna mostra todas (Pablo, 20/12: a Bola de Neve
                    -- tinha 35 mil a venda por 25 de cobre, acima do normal de 8, e a coluna dizia 0).
                    if av ~= "" then e.anunciados = tonumber(av) end
                end
            end
        end
    end
    return giroTab[id]
end

-- Quantas unidades saem por dia (estimativa) e quantas com certeza. nil enquanto o robo mede.
function Din.SaemDia(g)
    if not g or not g.giro then return nil, nil end
    if g.saemDia then return g.saemDia, g.certasDia or 0 end
    return math.floor((g.emMinimo or 0) * (g.giro or 0) / 100), math.floor((g.emMinimo or 0) * (g.giroCerto or 0) / 100)
end

-- Arma e armadura: quantas vendem por dia na sua casa, medido pelo robo (ideia do Davi). E venda provavel: anuncio que
-- sumiu sem poder expirar e sem outro igual mais barato no lugar. Formato: "item:vendasPorDia x10:anuncios:diasMedidos".
do
    local tab, texto
    function Din.SaidaEquip(id)
        local P = _G.MagoGuiaPrecos
        local c = casaEscolhida()
        local t = type(P) == "table" and type(P.equips) == "table" and c and P.equips[c]
        if type(t) ~= "string" or not id then return nil end
        if t ~= texto then
            tab, texto = {}, t
            for i, v, n, d in string.gmatch(t, "(%d+):(%d+):(%d+):(%d+)") do
                tab[tonumber(i)] = { porDia = tonumber(v) / 10, anuncios = tonumber(n), dias = tonumber(d) }
            end
        end
        return tab[id]
    end
end

-- Desconto exigido por faixa de preco (como no TSM): no item barato, 10% e so 1 ou 2 cobres e o aviso
-- vira barulho. Quanto mais barato o item, maior a diferenca que o Guia exige para dizer "compre" ou "guarde".
function Din.DescontoExigido(normal)
    normal = normal or 0
    if normal < 100 then return 0.30 end      -- menos de 1 prata
    if normal < 1000 then return 0.20 end     -- menos de 10 pratas
    if normal < 10000 then return 0.15 end    -- menos de 1 ouro
    return 0.10
end

-- Preco que o NPC paga (guardado entre as sessoes: nunca muda). Sem pedir nada ao jogo.
-- Itens que o jogo diz ter preco de NPC, mas o comerciante recusa ("O mercador nao quer isso"). Pablo, 20/12:
-- o Po Cegante aparecia como lucro na aba "Precos abaixo do NPC" e o comerciante nao comprou.
-- Os que a pessoa descobrir vendendo ficam em MagoGuiaDB.semVendaNPC (o Guia aprende sozinho, ver abaixo).
local SEM_VENDA = { [5530] = true }   -- Po Cegante
function Din.SemVendaNPC(id)
    if not id then return false end
    if SEM_VENDA[id] then return true end
    local s = type(MagoGuiaDB) == "table" and MagoGuiaDB.semVendaNPC
    return (s and s[id]) and true or false
end
function Din.MarcarSemVendaNPC(id)
    if not id then return end
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.semVendaNPC = MagoGuiaDB.semVendaNPC or {}
    MagoGuiaDB.semVendaNPC[id] = true
    if MagoGuiaDB.npc then MagoGuiaDB.npc[id] = 0 end
end

-- O que ja esta guardado, sem perguntar ao jogo. Todo lugar que le o preco guardado passa por aqui: o "Lucro
-- garantido" lia a tabela direto e voltou a mandar comprar Po Cegante para o comerciante (visto no jogo, 21/12).
function Din.NPCGuardado(id)
    if not id or Din.SemVendaNPC(id) then return nil end
    local t = type(MagoGuiaDB) == "table" and MagoGuiaDB.npc
    return t and t[id] or nil
end

function Din.PrecoNPC(id)
    if not id then return nil end
    if Din.SemVendaNPC(id) then return 0 end
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.npc = MagoGuiaDB.npc or {}
    local salvo = MagoGuiaDB.npc[id]
    if salvo then return salvo end
    -- Nesta versao do jogo o GetItemInfo solto pode faltar: o certo e C_Item.GetItemInfo (Pablo, 20/12: sem isso o
    -- Guia nunca soube o preco do NPC de nada e a aba "Precos abaixo do NPC" ficava vazia).
    local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if info then
        local ok, nome, _, _, _, _, _, _, _, _, _, venda = pcall(info, id)
        if ok and nome and type(venda) == "number" then MagoGuiaDB.npc[id] = venda; return venda end
    end
    return nil
end

-- Vale guardar no banco? Preco de agora (bruto, por unidade) bem abaixo do normal e o item vende bem.
-- Estoque parado (giro baixo) nunca manda guardar: esperar nao adianta.
function Din.Guardar(id, bruto)
    local g = Din.Giro(id)
    if not g or not bruto or not g.giro or g.dias < DIAS_MINIMOS or g.giro < GIRO_MINIMO then return nil end
    if bruto <= g.normal * math.min(GUARDAR_ABAIXO, 1 - Din.DescontoExigido(g.normal)) then return g end
    return nil
end

-- Preco absurdo: acabaram os baratos e sobrou um anuncio pedindo caro demais. Ninguem compra por isso,
-- entao nao e alta (Davi viu Costelinhas de Javali a 50 pratas, +26621%, e o Leilao cheio delas em cobre).
-- Nas fotos do robo, alta de verdade quase nunca passa de 5 vezes o normal; de 10 para cima e anuncio isolado.
local ABSURDO = 10
function Din.PrecoAbsurdo(preco, normal)
    return (normal or 0) > 0 and (preco or 0) > normal * ABSURDO
end

-- Em alta? Preco de agora bem acima do normal, num item que vende.
function Din.EmAlta(id, bruto)
    local g = Din.Giro(id)
    if not g or not bruto or not g.giro or g.dias < DIAS_MINIMOS or g.giro < GIRO_MINIMO then return nil end
    if Din.PrecoAbsurdo(bruto, g.normal) then return nil end
    if bruto >= g.normal * math.max(ALTA_ACIMA, 1 + Din.DescontoExigido(g.normal)) and bruto - g.normal >= 10 then return g end
    return nil
end

function Din.Liquido(bruto) return math.floor((bruto or 0) * CORTE) end

-- Barato ou caro na hora de comprar (Davi, 17/12): o preco de agora contra o normal dos ultimos dias do robo.
-- Devolve "barato" | "normal" | "caro", o texto e a cor; nil sem dias medidos.
function Din.BaratoOuCaro(id, agora)
    local g = Din.Giro(id)
    if not (g and g.normal and g.normal > 0 and (g.dias or 0) >= 3 and agora and agora > 0) then return nil end
    if Din.PrecoAbsurdo(agora, g.normal) then return nil end
    local desc = Din.DescontoExigido(g.normal)
    local dias = math.min(g.dias, 7)
    local faixa = (g.menorDia and g.maiorDia and g.maiorDia > g.menorDia)
        and (" Nos últimos dias ficou entre " .. Din.Moedas(g.menorDia) .. " e " .. Din.Moedas(g.maiorDia) .. ".") or ""
    local pct = math.floor(math.abs(agora / g.normal - 1) * 100 + 0.5)
    if agora <= g.normal * (1 - desc) then
        return "barato", "Barato agora: " .. pct .. "% abaixo do normal dos últimos " .. dias .. " dias (" .. Din.Moedas(g.normal) .. ")." .. faixa, { 0.4, 1, 0.45 }
    elseif agora >= g.normal * (1 + desc) then
        return "caro", "Caro agora: " .. pct .. "% acima do normal dos últimos " .. dias .. " dias (" .. Din.Moedas(g.normal) .. ")." .. faixa, { 1, 0.45, 0.4 }
    end
    return "normal", "Preço normal dos últimos " .. dias .. " dias (" .. Din.Moedas(g.normal) .. ")." .. faixa, { 0.8, 0.8, 0.8 }
end

-- Altas e iscas (Davi, 17/12), medidas pelo robo na ultima semana: "dias;item:altas:secos:secosComVenda".
-- seco = acabaram os baratos (o menor pede 50% acima do normal, ou o item sumiu); comVenda = alguem comprou assim mesmo.
do
    local tab, texto, dias
    function Din.Altas(id)
        local P = _G.MagoGuiaPrecos
        local c = casaEscolhida()
        local t = type(P) == "table" and type(P.altas) == "table" and c and P.altas[c]
        if type(t) ~= "string" or not id then return nil end
        if t ~= texto then
            tab, texto = {}, t
            dias = tonumber(t:match("^(%d+);")) or 0
            for i, a, s, v in t:gmatch("(%d+):(%d+):(%d+):(%d+)") do
                tab[tonumber(i)] = { altas = tonumber(a), secos = tonumber(s), vendeu = tonumber(v) }
            end
        end
        if dias < 3 then return nil end
        return tab[id] or { altas = 0, secos = 0, vendeu = 0 }, dias
    end
end
Din.ISCA_VEZES = 1.5
-- Frases para a dica: de quanto em quanto tempo fica em alta, e se vale deixar um anuncio caro de isca.
function Din.FrasesAltas(id)
    local a, dias = Din.Altas(id)
    local g = Din.Giro(id)
    if not (a and g and g.normal and g.normal > 0) then return nil end
    local t = {}
    if a.altas > 0 then
        local cada = dias / a.altas
        t[#t + 1] = "Fica em alta " .. (a.altas == 1 and "1 vez" or (a.altas .. " vezes")) .. " em " .. dias .. " dias"
            .. (cada >= 1.5 and (", mais ou menos a cada " .. math.floor(cada + 0.5) .. " dias.") or (cada >= 0.75 and ", quase todo dia." or ", mais de uma vez por dia."))
    end
    if a.secos > 0 then
        local isca = math.floor(g.normal * Din.ISCA_VEZES)
        local deposito = Din.Deposito(id, Din.PrecoNPC(id) or 0)
        local chance = math.min(1, a.vendeu / dias)          -- uma isca de 24 horas vende em quantos dias
        local ganho = Din.Liquido(isca) - Din.Liquido(g.normal)
        local vale = chance * ganho > (1 - chance) * deposito
        t[#t + 1] = "Ficou só com anúncio caro " .. (a.secos == 1 and "1 vez" or (a.secos .. " vezes")) .. " em " .. dias .. " dias"
            .. (a.vendeu > 0 and (", e em " .. a.vendeu .. " delas alguém comprou caro.") or ", e ninguém comprou.")
        if a.vendeu > 0 then
            t[#t + 1] = (vale and "|cff66ff66Vale|r" or "Não compensa") .. " deixar 1 de isca a " .. Din.Moedas(isca)
                .. " por 24h: rende " .. Din.Moedas(ganho) .. " a mais quando vende, e perde " .. Din.Moedas(deposito) .. " de depósito quando volta."
        end
    end
    return #t > 0 and t or nil
end

-- Lista de desejos (Davi, 17/12): Ctrl + Alt + clique num item marca; o Guia avisa quando ele fica barato.
function Din.Desejos()
    if type(MagoGuiaDB) ~= "table" then return {} end
    if type(MagoGuiaDB.desejos) ~= "table" then MagoGuiaDB.desejos = {} end
    return MagoGuiaDB.desejos
end
function Din.AlternarDesejo(id)
    if not id then return nil end
    local d = Din.Desejos()
    if d[id] then d[id] = nil return false end
    d[id] = { t = (GetServerTime and GetServerTime()) or 0 }
    return true
end
-- Como esta cada desejo agora: { id, agora, estado ("barato"/"normal"/"caro"/nil = ainda sem dias medidos), texto }.
function Din.ComoEstaoDesejos()
    local r = {}
    for id in pairs(Din.Desejos()) do
        local _, _, _, bruto = Din.Leilao(id)
        local estado, texto = Din.BaratoOuCaro(id, bruto)
        r[#r + 1] = { id = id, agora = bruto, estado = estado, texto = texto }
    end
    table.sort(r, function(a, b)
        if (a.estado == "barato") ~= (b.estado == "barato") then return a.estado == "barato" end
        return a.id < b.id
    end)
    return r
end
-- Avisa uma vez quando um desejo fica barato; volta a avisar se ele subir e cair de novo.
function Din.ConferirDesejos()
    local d = Din.Desejos()
    local avisados = 0
    for _, x in ipairs(Din.ComoEstaoDesejos()) do
        local e = d[x.id]
        if x.estado == "barato" and not e.avisado then
            e.avisado = x.agora
            avisados = avisados + 1
            local nome = Din.NomeItem and Din.NomeItem(x.id) or ("item " .. x.id)
            if ns.Janela and ns.Janela.Aviso then
                local okI, icone = pcall(C_Item.GetItemIconByID, x.id)
                pcall(ns.Janela.Aviso, { id = "desejo:" .. x.id, icone = okI and icone or nil, titulo = nome .. " ficou barato",
                    texto = x.texto .. " Está na sua lista de desejos.", alta = true })
            end
        elseif x.estado and x.estado ~= "barato" and e.avisado then
            e.avisado = nil
        end
    end
    return avisados
end

-- Leilao inteiro lido pelo Guia (Leilao.lua, L.LerTudo): { [id] = { min, anuncios, preco de verdade } }.
local varredura, varreduraTempo
function Din.EsquecerVarredura() varredura, varreduraTempo = nil, nil end
function Din.Varredura()
    local v = MagoGuiaDB and MagoGuiaDB.varredura
    if type(v) ~= "table" or type(v.txt) ~= "string" then return nil end
    if varredura and varreduraTempo == v.tempo then return varredura, v.tempo end
    local t = {}
    for id, mn, n, p in string.gmatch(v.txt, "(%d+):(%d+):(%d+):?(%d*)") do
        t[tonumber(id)] = { tonumber(mn), tonumber(n), tonumber(p) }
    end
    varredura, varreduraTempo = t, v.tempo
    return t, v.tempo
end

-- Hora dos precos guardados: o mais novo entre o arquivo do robo e o Leilao inteiro lido aqui.
-- O segundo valor ficou de quando o Guia lia outro addon; hoje e sempre nil.
function Din.TempoPrecos()
    local P = _G.MagoGuiaPrecos
    local meu = type(P) == "table" and P.tempo or nil
    local v = MagoGuiaDB and MagoGuiaDB.varredura
    if type(v) == "table" and type(v.tempo) == "number" and v.tempo > (meu or 0) then meu = v.tempo end
    return meu, nil
end

-- Preco liquido no Leilao (ja tirando os 5%), quantos anuncios existem, e se e confiavel.
-- Usa o preco mais novo: o visto agora no Leilao, o de um amigo do grupo ou o do robo.
function Din.Leilao(itemID, link)
    if not itemID then return nil end
    local preco, anuncios
    local meu = Din.TempoPrecos()
    local tab = Din.PrecosProprios()
    local x = tab and tab[itemID]
    -- Leilao inteiro lido aqui, mais novo que o arquivo do robo: vale ele (com o preco de verdade em x[3]).
    local robo = type(_G.MagoGuiaPrecos) == "table" and _G.MagoGuiaPrecos.tempo or 0
    local vt, quandoV = Din.Varredura()
    if vt and quandoV and quandoV > robo then x = vt[itemID] or x end
    -- Quantos anuncios o robo contou: vale tambem para o preco ao vivo e o do grupo
    -- (sem isso, a receita sumia da lista de lucro justo quando o preco era o mais novo).
    local contados = x and x[2] or nil
    -- Preco visto agora no Leilao (o Guia pesquisa ao abrir): vale mais que qualquer arquivo.
    -- Rende o preco do seu anuncio; o 4o valor (para decidir guardar no banco e comprar) e o preco de mercado,
    -- sem o anuncio solto barato e sem o piso de 85% do anuncio.
    local visto, mercado
    if ns.Leilao and ns.Leilao.Visto then visto, mercado = ns.Leilao.Visto(itemID) end
    if visto and ns.Leilao.AmigoMaisNovo and ns.Leilao.AmigoMaisNovo(itemID) then visto = nil end   -- o mais novo ganha
    if visto then return math.floor(visto * CORTE), contados, true, mercado or visto end
    -- Preco que um amigo do grupo viu no Leilao, se for mais novo que o arquivo.
    local doGrupo, quandoGrupo = nil, nil
    if ns.Leilao and ns.Leilao.DoGrupo then doGrupo, quandoGrupo = ns.Leilao.DoGrupo(itemID) end
    if doGrupo and quandoGrupo > (meu or 0) then return math.floor(doGrupo * CORTE), contados, true, doGrupo end
    if x then preco, anuncios = x[1], x[2] end
    if not preco or preco <= 0 then return nil end
    local confiavel = (anuncios == nil) or anuncios >= OFERTA_MINIMA
    return math.floor(preco * CORTE), anuncios, confiavel, (x and x[3]) or preco
end

function Din.TemPrecos()
    if type(_G.MagoGuiaPrecos) == "table" then return true end
    local g = MagoGuiaDB and MagoGuiaDB.precosGrupo
    return type(g) == "table" and next(g) ~= nil
end

-- Nivel de Encantamento do personagem (0 se nao tem).
function Din.NivelEncantamento()
    if type(GetProfessions) ~= "function" then return 0 end
    local r = { pcall(GetProfessions) }
    if not r[1] then return 0 end
    for i = 2, 3 do
        if r[i] then
            local ok, _, _, nivel, _, _, _, linha = chamar(GetProfessionInfo, r[i])
            if ok and linha == ENCANTAMENTO and type(nivel) == "number" then return nivel end
        end
    end
    return 0
end

-- O que sai ao desencantar, pelo nivel do item. Fatos do jogo (WoW Forever).
-- Po, Essencia menor, Fragmento (ids). Verde: {de, ate, po, essencia, fragmento, %po, %essencia,
-- po min, po max, essencia min, essencia max, essencia de arma quando muda}. Arma troca as chances de po e essencia.
local DESENC_VERDE = {
    { 5, 15, 10940, 10938, nil, 80, 20, 1, 2, 1, 2 },
    { 16, 20, 10940, 10939, 10978, 75, 20, 2, 3, 1, 2 },
    { 21, 25, 10940, 10998, 10978, 75, 15, 4, 6, 1, 2, 10939 },
    { 26, 30, 11083, 11082, 11084, 75, 20, 1, 2, 1, 2, 10939 },
    { 31, 35, 11083, 11134, 11138, 75, 20, 2, 5, 1, 2 },
    { 36, 40, 11137, 11135, 11139, 75, 20, 1, 2, 1, 2 },
    { 41, 45, 11137, 11174, 11177, 75, 20, 2, 5, 1, 2 },
    { 46, 50, 11176, 11175, 11178, 75, 20, 1, 2, 1, 2 },
    { 51, 55, 11176, 16202, 14343, 75, 22, 2, 5, 1, 2 },
    { 56, 60, 16204, 16203, 14344, 75, 22, 1, 2, 1, 2 },
    { 61, 65, 16204, 16203, 14344, 75, 22, 2, 5, 2, 3 },
}
-- Azul: um fragmento; Roxo: fragmento grande ou cristal.
local DESENC_AZUL = { { 1, 25, 10978 }, { 26, 30, 11084 }, { 31, 35, 11138 }, { 36, 40, 11139 },
    { 41, 45, 11177 }, { 46, 50, 11178 }, { 51, 55, 14343 }, { 56, 80, 14344 } }
local DESENC_ROXO = { { 40, 45, 11177, 2, 4 }, { 46, 50, 11178, 2, 4 }, { 51, 55, 14343, 2, 4 },
    { 56, 60, 20725, 1, 1 }, { 61, 88, 20725, 1, 2 } }
-- Itens que o jogo nao deixa desencantar, e o que nunca desencanta (camisa, tabardo).
local NAO_DESENCANTA = { [11287] = true, [11288] = true, [11289] = true, [20406] = true, [20407] = true, [20408] = true }
local LUGAR_NUNCA = { INVTYPE_BODY = true, INVTYPE_TABARD = true }
local ARMA, ARMADURA = 2, 4

local function faixa(tab, nivel)
    for _, f in ipairs(tab) do if nivel >= f[1] and nivel <= f[2] then return f end end
end

-- Pericia de Encantamento que o item pede.
function Din.PericiaDesencantar(nivel, qualidade)
    if not nivel or nivel < 1 or not qualidade then return nil end
    if qualidade >= 3 and nivel <= 25 then return 25 end
    if nivel <= 20 then return 1 end
    return math.max(25, (math.ceil(nivel / 5) - 4) * 25)
end

-- Lista do que sai: { {id, chance (0 a 1), media} }.
function Din.ResultadoDesencanto(classe, qualidade, nivel)
    if not (classe and qualidade and nivel) then return nil end
    if qualidade == 2 then
        local f = faixa(DESENC_VERDE, nivel)
        if not f then return nil end
        local arma = classe == ARMA
        local cPo, cEss = arma and f[7] or f[6], arma and f[6] or f[7]
        local r = { { f[3], cPo / 100, (f[8] + f[9]) / 2 }, { (arma and f[12]) or f[4], cEss / 100, (f[10] + f[11]) / 2 } }
        if f[5] then r[#r + 1] = { f[5], (100 - cPo - cEss) / 100, 1 } end
        return r
    elseif qualidade == 3 then
        local f = faixa(DESENC_AZUL, nivel)
        return f and { { f[3], 1, 1 } } or nil
    elseif qualidade == 4 then
        local f = faixa(DESENC_ROXO, nivel)
        return f and { { f[3], 1, (f[4] + f[5]) / 2 } } or nil
    end
end

-- Quanto rende desencantar (liquido), se o personagem consegue desencantar o item.
function Din.Desencanto(i, link)
    if not i or not i.id or NAO_DESENCANTA[i.id] then return nil end
    if i.classe ~= ARMA and i.classe ~= ARMADURA then return nil end
    if LUGAR_NUNCA[i.lugar or ""] then return nil end
    if type(i.qualidade) ~= "number" or i.qualidade < 2 or i.qualidade > 4 then return nil end
    local nivelEnc = Din.NivelEncantamento()
    if nivelEnc <= 0 then return nil end
    local nivelItem = i.nivelItem
    if C_Item and C_Item.GetDetailedItemLevelInfo then
        local okD, nv = pcall(C_Item.GetDetailedItemLevelInfo, link or i.id)
        if okD and type(nv) == "number" then nivelItem = nv end
    end
    local precisa = Din.PericiaDesencantar(nivelItem, i.qualidade)
    if not precisa or nivelEnc < precisa then return nil end
    local sai = Din.ResultadoDesencanto(i.classe, i.qualidade, nivelItem)
    if not sai then return nil end
    local total = 0
    for _, r in ipairs(sai) do
        local _, _, _, bruto = Din.Leilao(r[1])
        if not bruto then return nil end   -- sem preco de algum resultado: nao chuta
        total = total + r[2] * r[3] * bruto
    end
    return math.floor(total * CORTE)
end

------------------------------------------------------------------------
-- Taxa para anunciar (deposito), por unidade. O Guia aprende o valor de verdade no primeiro anuncio
-- (Din.AprenderDeposito); antes disso estima pela fracao do preco do NPC que o jogo cobrou em outros itens.
------------------------------------------------------------------------
local TAXA_PADRAO = 0.15   -- estimativa inicial: 15% do preco do NPC (ajusta sozinha depois do primeiro anuncio)
function Din.AprenderDeposito(id, deposito, qtd, loja)
    if not id or type(deposito) ~= "number" or deposito < 0 or not qtd or qtd <= 0 then return end
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.deposito = MagoGuiaDB.deposito or {}
    MagoGuiaDB.deposito[id] = deposito / qtd
    if loja and loja > 0 and deposito > 0 then MagoGuiaDB.taxaDeposito = deposito / (loja * qtd) end
end
function Din.Deposito(id, loja)
    local db = MagoGuiaDB and MagoGuiaDB.deposito
    if id and db and db[id] then return db[id] end
    local taxa = (MagoGuiaDB and MagoGuiaDB.taxaDeposito) or TAXA_PADRAO
    return math.ceil((loja or 0) * taxa)
end

------------------------------------------------------------------------
-- Decisao: onde vender. i = info do item (Itens), qtd = pilha.
-- Devolve codigo (VENDER, LEILAO, DESENCANTAR) e texto com os valores.
------------------------------------------------------------------------
-- Preco do Leilao que da para acreditar contra o NPC. Item branco ou cinza anunciado a mais de 20x o NPC
-- so vale se o robo viu girar; senao e preco pedido que ninguem paga (Veste do Aprendiz a 3o, NPC 1c).
-- Verde para cima fica de fora: equipamento bom vende muito acima do NPC e nao tem giro.
function Din.PrecoCrivel(id, leilao, npc, qualidade)
    if not leilao or not npc or npc <= 0 or leilao <= npc * 20 then return true end
    if qualidade == nil and id and C_Item and C_Item.GetItemQualityByID then
        local ok, q = pcall(C_Item.GetItemQualityByID, id)
        if ok then qualidade = q end
    end
    if type(qualidade) == "number" and qualidade >= 2 then return true end
    local g = Din.Giro(id)
    return g ~= nil and (g.giro or 0) > 0
end

-- Mandou vender ao comerciante: quanto o Leilao renderia (ja sem a taxa), para a pessoa ver que o Guia olhou.
-- Pedido do Davi. Devolve nil quando nao ha preco; preco que nao da para confiar aparece dito assim.
function Din.PorQueNaoLeilao(i, link)
    local loja = i and i.preco or 0
    if loja <= 0 or i.qualidade == 0 then return nil end
    local leilao, _, confiavel = Din.Leilao(i.id, link)
    if not leilao or leilao <= 0 then return nil end
    local sobra = leilao - Din.Deposito(i.id, loja)
    if sobra > loja then
        if not confiavel then return "No Leilão pedem " .. Din.Moedas(leilao) .. ", mas há poucos anúncios." end
        if not Din.PrecoCrivel(i.id, leilao, loja, i.qualidade) then return "No Leilão pedem " .. Din.Moedas(leilao) .. ", mas quase ninguém compra." end
        return nil
    end
    if sobra <= 0 then return "No Leilão a taxa come o lucro." end
    return "No Leilão renderia " .. Din.Moedas(sobra) .. ", já sem a taxa."
end

function Din.OndeVender(i, link, motivo)
    -- Dica de bater o olho: o que fazer e quanto rende por unidade. Nada de frase.
    local loja = i.preco or 0
    local leilao, anuncios, confiavel, bruto = Din.Leilao(i.id, link)
    local desenc = Din.Desencanto(i, link)
    local npc = CINZA_DICA .. "(comerciante " .. Din.Moedas(loja) .. ")|r"

    -- NPC so quando o Leilao paga menos (ou igual). Valores sempre por unidade.
    -- O Leilao so vale se, depois da taxa para anunciar, ainda pagar mais que o NPC.
    local melhorLeilao = leilao and confiavel and (leilao - Din.Deposito(i.id, loja)) > loja
        and Din.PrecoCrivel(i.id, leilao, loja, i.qualidade)
    if desenc and desenc > loja and (not melhorLeilao or desenc > leilao) and (desenc - loja) >= 50 then
        return "DESENCANTAR", Din.Moedas(desenc) .. "  " .. npc
    end
    -- Preco ruim agora num item que vende bem: guarde e venda quando voltar ao normal.
    local g = Din.Guardar(i.id, bruto)
    if g and Din.Liquido(g.normal) > loja then
        -- Opcao desligada: nao mostra a dica, mas tambem nao deixa o item ir para o NPC.
        if ns.Ligado and not ns.Ligado("banco") then return nil end
        return "BANCO", Din.Moedas(Din.Liquido(g.normal)) .. " normal  " .. CINZA_DICA .. "(hoje " .. Din.Moedas(leilao or 0) .. ")|r"
    end
    if melhorLeilao then
        if loja <= 0 then return "LEILAO", Din.Moedas(leilao) end
        return "LEILAO", Din.Moedas(leilao) .. "  " .. npc
    end
    if loja <= 0 then
        if leilao then return "LEILAO", Din.Moedas(leilao) end
        return nil
    end
    return "VENDER", Din.Moedas(loja)
end

------------------------------------------------------------------------
-- Profissoes: receitas que dao lucro e receitas que sobem nivel.
-- So da para listar receitas com a janela da profissao aberta; o resultado fica salvo.
------------------------------------------------------------------------
local DIFICULDADE = { [0] = "laranja", [1] = "amarela", [2] = "verde", [3] = "cinza" }

-- Item que a receita fabrica (link ou ID), pelo jogo; o da tabela do Guia fica de reserva.
local function saidaDaReceita(tsu, id, reserva)
    local ok, d = chamar(tsu.GetRecipeOutputItemData, id)
    if ok and type(d) == "table" and (d.hyperlink or d.itemID) then return d.hyperlink or d.itemID end
    local okL, link = chamar(tsu.GetRecipeItemLink, id)
    if okL and type(link) == "string" and link:find("item:") then return link end
    local okS, sch = chamar(tsu.GetRecipeSchematic, id, false)
    if okS and type(sch) == "table" and sch.outputItemID then return sch.outputItemID end
    return reserva
end

function Din.LerProfissaoAberta()
    local tsu = C_TradeSkillUI
    local d0 = ns.Leilao and ns.Leilao.Diag or function() end
    d0("profissao-aberta")
    if not tsu or type(tsu.GetAllRecipeIDs) ~= "function" then d0("profissao-sem-api") return end
    -- Profissao de outra pessoa (link no chat, guilda) ou de NPC: nao e sua, nao guarda.
    for _, f in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsTradeSkillGuildMember", "IsNPCCrafting" }) do
        if type(tsu[f]) == "function" then
            local okD, deOutro = chamar(tsu[f])
            if okD and deOutro == true then d0("profissao-de-outro", f) return end
        end
    end
    local okI, base = chamar(tsu.GetBaseProfessionInfo)
    local nomeProf = okI and type(base) == "table" and base.professionName or nil
    local linha = okI and type(base) == "table" and base.professionID or nil
    if not nomeProf then
        local okP, p = chamar(tsu.GetChildProfessionInfo)
        if okP and type(p) == "table" then nomeProf = p.professionName end
    end
    if not nomeProf then d0("profissao-sem-nome") return end
    local okL, ids = chamar(tsu.GetAllRecipeIDs)
    if not okL or type(ids) ~= "table" then d0("profissao-sem-receitas") return end

    -- Materiais e item fabricado: tabela do Guia; o que nao estiver nela, o jogo diz (GetRecipeSchematic).
    local proprias = linha and Din.AbrirReceitas(linha)
    local porSpell = {}
    for _, r in ipairs(proprias and proprias.recipes or {}) do porSpell[r.spell] = r end

    local lucro, subir, fazer, paraSubir = {}, {}, {}, {}
    Din.lucroReceita = {}      -- receita -> quanto sobra (so as que o Guia confia), para a lista da janela da profissao
    -- Mesmo com "Fabricacao" desligada: e daqui que saem o lucro e a barra de cores na janela da profissao.
    local fabricar = ns.Itens and ns.Itens.FabricarParaMim
    for _, id in ipairs(ids) do
        local okR, info = chamar(tsu.GetRecipeInfo, id)
        if okR and type(info) == "table" and info.learned then
            if ns.Itens and ns.Itens.AnotarReceitaSabida then ns.Itens.AnotarReceitaSabida(info.name) end
            local r = porSpell[id]
            local saida = r and r.item
            local mats = proprias and proprias.reag[id]
            if not saida or not mats then
                local okS, sch = chamar(tsu.GetRecipeSchematic, id, false)
                if okS and type(sch) == "table" then
                    saida = saida or sch.outputItemID
                    if not mats and type(sch.reagentSlotSchematics) == "table" then
                        mats = {}
                        for _, slot in ipairs(sch.reagentSlotSchematics) do
                            local rg = slot.required ~= false and type(slot.reagents) == "table" and slot.reagents[1]
                            if rg and rg.itemID then mats[#mats + 1] = rg.itemID; mats[#mats + 1] = slot.quantityRequired or 1 end
                        end
                        if (sch.quantityMin or 1) > 1 then mats.made = sch.quantityMin end
                    end
                end
            end
            -- Guarda os materiais desta receita que voce sabe: o Guia nao manda vender (mesmo receita fora da tabela).
            if linha and type(mats) == "table" and ns.Itens and ns.Itens.AnotarMatsReceita then
                pcall(ns.Itens.AnotarMatsReceita, linha, mats)
            end
            local entrada = { id = id, nome = info.name, saida = saida, dif = info.relativeDifficulty,
                pode = info.numAvailable or 0 }
            if saida and type(mats) == "table" and #mats > 0 then
                entrada.lucro = Din.LucroReceita(saida, mats)
            end
            if entrada.lucro and entrada.lucro >= LUCRO_MINIMO then
                local leilao, _, confiavel = Din.Leilao(saida)
                local custo = leilao and (leilao - entrada.lucro)
                if leilao and confiavel and (not custo or custo <= 0 or entrada.lucro >= custo * MARGEM_MINIMA) then
                    entrada.venda = leilao
                    lucro[#lucro + 1] = entrada
                    Din.lucroReceita[id] = entrada.lucro
                end
            end
            if entrada.dif == 0 or entrada.dif == 1 then subir[#subir + 1] = entrada end
            -- Para a faixa "Subir agora" na janela da profissao: tudo que ainda da ponto (laranja, amarela, verde).
            if entrada.dif == 0 or entrada.dif == 1 or entrada.dif == 2 then
                paraSubir[#paraSubir + 1] = { id = id, nome = info.name, icone = info.icon, dif = entrada.dif,
                    pode = entrada.pode, mats = mats }
            end
            if fabricar then
                fazer[#fazer + 1] = { receita = id, nome = info.name, saida = saidaDaReceita(tsu, id, saida), pode = info.numAvailable or 0 }
            end
        end
    end
    table.sort(lucro, function(a, b) return a.lucro > b.lucro end)
    -- Para subir: laranja primeiro, depois a que voce consegue fazer agora com o que tem.
    table.sort(subir, function(a, b)
        if a.dif ~= b.dif then return a.dif < b.dif end
        return (a.pode or 0) > (b.pode or 0)
    end)

    MagoGuiaCharDB = MagoGuiaCharDB or {}
    MagoGuiaCharDB.profs = MagoGuiaCharDB.profs or {}
    local reg = { nome = nomeProf, linha = linha, lucro = {}, subir = {}, quando = time and time() or 0 }
    for k = 1, math.min(5, #lucro) do
        local x = lucro[k]
        reg.lucro[k] = { nome = x.nome, lucro = x.lucro, venda = x.venda, pode = x.pode }
    end
    for k = 1, math.min(3, #subir) do
        local x = subir[k]
        reg.subir[k] = { nome = x.nome, cor = DIFICULDADE[x.dif] or "", pode = x.pode }
    end
    MagoGuiaCharDB.profs[nomeProf] = reg
    local diag = ns.Leilao and ns.Leilao.Diag or function() end
    diag("fabricar", nomeProf, fabricar and "ligado" or "desligado", #fazer)
    if fabricar then
        local okF, lista, faltou = pcall(fabricar, fazer)
        -- O jogo ainda nao tinha os dados de algum item: le de novo daqui a pouco (uma vez).
        if okF and faltou and not Din.releuFabricar and C_Timer then
            Din.releuFabricar = true
            C_Timer.After(1.5, function() pcall(Din.LerProfissaoAberta); Din.releuFabricar = nil end)
        end
        diag("fabricar-lista", okF and #(lista or {}) or tostring(lista))
        if okF and ns.Itens.MostrarFabricar then
            local okM, erro = pcall(ns.Itens.MostrarFabricar, lista or {})
            diag("fabricar-janela", okM and "ok" or tostring(erro))
        end
    elseif ns.Itens and ns.Itens.EsconderFabricar then
        ns.Itens.EsconderFabricar()
    end
    if ns.Itens and ns.Itens.MostrarSubir then
        local plano = Din.PlanoSubirAgora(paraSubir, nomeProf)
        plano.nivel = okI and type(base) == "table" and base.skillLevel or nil
        plano.teto = okI and type(base) == "table" and base.maxSkillLevel or nil
        local okS, erroS = pcall(ns.Itens.MostrarSubir, plano)
        if not okS then diag("subir-erro", tostring(erroS)) end
    end
    if ns.Pedir then ns.Pedir("bolsas", 0.2) end
end

-- "Subir agora": o que da para fazer ja e da ponto; se nada, as mais baratas de completar.
-- receitas: { id, nome, icone, dif (0 laranja, 1 amarela, 2 verde), pode, mats = { id, qtd, ... } }
function Din.PlanoSubirAgora(receitas, nomeProf)
    local prontas, faltam = {}, {}
    for _, r in ipairs(receitas or {}) do
        if (r.pode or 0) > 0 then
            prontas[#prontas + 1] = r
        elseif r.dif <= 1 and type(r.mats) == "table" then
            local custo, falta, onde = 0, {}, {}
            for k = 1, #r.mats, 2 do
                local id, n = r.mats[k], r.mats[k + 1] or 1
                local okT, tem = pcall(C_Item.GetItemCount, id)
                local f = n - ((okT and type(tem) == "number") and tem or 0)
                if f > 0 then
                    local preco, de = Din.CustoCompra(id)
                    falta[#falta + 1] = { id = id, n = f, preco = preco, de = de }
                    if preco and custo then custo = custo + preco * f; onde[de] = true else custo = nil end
                end
            end
            if #falta > 0 then
                r.falta, r.custo = falta, custo
                r.onde = (onde.loja and onde.leilao) and "Leilão + vendedor" or (onde.loja and "vendedor" or (onde.leilao and "Leilão" or nil))
                faltam[#faltam + 1] = r
            end
        end
    end
    table.sort(prontas, function(a, b)
        if a.dif ~= b.dif then return a.dif < b.dif end
        return (a.pode or 0) > (b.pode or 0)
    end)
    table.sort(faltam, function(a, b)
        if (a.custo ~= nil) ~= (b.custo ~= nil) then return a.custo ~= nil end
        if a.custo and b.custo and a.custo ~= b.custo then return a.custo < b.custo end
        return a.dif < b.dif
    end)
    while #prontas > 3 do table.remove(prontas) end
    while #faltam > 2 do table.remove(faltam) end
    return { prof = nomeProf, prontas = prontas, faltam = faltam }
end

-- Desenho de cada profissao na caixinha.
local ICONE_PROF = {
    [197] = "Trade_Tailoring", [333] = "Trade_Engraving", [185] = "INV_Misc_Food_15", [129] = "Spell_Holy_SealOfSacrifice",
    [171] = "Trade_Alchemy", [164] = "Trade_BlackSmithing", [165] = "INV_Misc_ArmorKit_17", [202] = "Trade_Engineering",
    [186] = "Trade_Mining", [182] = "Trade_Herbalism", [393] = "INV_Misc_Pelt_Wolf_01", [356] = "Trade_Fishing",
}

-- Recomendacoes de dinheiro para a caixinha (usa o que foi salvo ao abrir cada profissao).
function Din.Recomendacoes(e, add)
    local profs = e.char and e.char.profs
    if profs then
        for _, reg in pairs(profs) do
            local x = reg.lucro and reg.lucro[1]
            if x then
                local agora = (x.pode or 0) > 0 and (" Você já tem material para " .. x.pode .. ".") or ""
                add("fabricar", 33, "Faça " .. x.nome .. " para vender\nCada um sai por uns " .. Din.Moedas(x.venda) .. " no Leilão, e "
                    .. Din.Moedas(x.lucro) .. " é lucro seu." .. agora)
            end
        end
    end
    -- Plano calculado direto dos dados (nao precisa abrir janela nenhuma).
    local niveis = Din.NiveisProfissoes()
    for _, pf in ipairs(Din.ProfsDoPersonagem()) do
        local n = niveis[pf.linha]
        if n and (n.nivel or 0) > 0 then
            local ok, plano = pcall(Din.PlanoProfissao, pf.linha, n.nivel, n.max)
            local x = ok and plano and plano.subir[1]
            if x then
                -- Primeiro o que fazer; embaixo a profissao e um material por linha.
                add("subir_prof", 34, "Faça " .. x.nome .. "\n" .. "Sobe " .. pf.nome .. " de " .. n.nivel .. " até " .. x.ate .. "."
                    .. Din.LinhasMats(x)
                    .. (x.aprender > 0 and ("\n" .. CINZA_DICA .. "Aprenda antes no instrutor, por |r" .. Din.Moedas(x.aprender)) or ""),
                    nil, ICONE_PROF[pf.linha] and ("Interface\\Icons\\" .. ICONE_PROF[pf.linha]) or nil, "Quando der, suba " .. pf.nome)
            end
            local g = ok and plano and plano.proximoGrau
            -- So no limite (75 de 75): antes disso da para continuar subindo, e a viagem ao instrutor nao adianta nada.
            if g and n.nivel >= g.skill and n.max and n.nivel >= n.max then
                add("grau_prof", 70, "Aprenda o próximo grau de " .. pf.nome .. "\nVocê chegou ao limite deste. O instrutor ensina o próximo"
                    .. (g.cost and (" por " .. Din.Moedas(g.cost)) or "") .. ".")
            end
        end
    end
    if not Din.TemPrecos() then
        add("sem_precos", 15, "Abra o Leilão uma vez\nÉ assim que eu aprendo os preços para ajudar você a vender.")
    end
end

------------------------------------------------------------------------
-- Planejador de profissoes: funciona em qualquer lugar, sem abrir janela nenhuma.
-- Usa a lista completa de receitas e os precos que ja vem com o jogo instalado.
------------------------------------------------------------------------
Din.PROFS = {
    { linha = 197, nome = "Alfaiataria" },
    { linha = 333, nome = "Encantamento" },
    { linha = 185, nome = "Culinária" },
    { linha = 129, nome = "Primeiros Socorros" },
}

-- Profissoes que o personagem tem de verdade (qualquer classe), mais Culinaria e Primeiros Socorros.
-- So entram as que tem receita para mostrar (coleta, pesca e arqueologia ficam de fora). Maximo 4.
local NOMES_PROF = { [164] = "Ferraria", [165] = "Couraria", [171] = "Alquimia", [197] = "Alfaiataria", [202] = "Engenharia",
    [333] = "Encantamento", [755] = "Joalheria", [773] = "Escrivania", [185] = "Culinária", [129] = "Primeiros Socorros" }
function Din.ProfsDoPersonagem()
    local t, tem = {}, {}
    local function por(linha, nome, icone)
        if tem[linha] or #t >= 4 or not NOMES_PROF[linha] then return end
        tem[linha] = true
        t[#t + 1] = { linha = linha, nome = nome or NOMES_PROF[linha], icone = icone }
    end
    if type(GetProfessions) == "function" then
        local r = { pcall(GetProfessions) }
        if r[1] then
            for i = 2, 6 do
                if r[i] then
                    local ok, nome, icone, _, _, _, _, linha = chamar(GetProfessionInfo, r[i])
                    if ok and type(linha) == "number" then por(linha, nome, icone) end
                end
            end
        end
    end
    -- Sem profissao principal: o Mago ve as do caminho dele; as outras classes so as secundarias.
    if ns.ehMago and #t == 0 then por(197); por(333) end
    por(185); por(129)
    return t
end

local nomesPedidos = {}
-- Nomes ja achados ficam guardados entre as sessoes (o mesmo guardado da janela de precos): nada de "?".
local function nomesGuardados()
    if type(MagoGuiaDB) ~= "table" then return nil end
    local idioma = (GetLocale and GetLocale()) or "?"
    local g = MagoGuiaDB.nomesItens
    if type(g) ~= "table" or g.idioma ~= idioma or type(g.n) ~= "table" then
        g = { idioma = idioma, n = {} }; MagoGuiaDB.nomesItens = g
    end
    return g.n
end

local function nomeItem(id)
    if not id then return nil end
    local g = nomesGuardados()
    if g and g[id] then return g[id] end
    local nome
    if C_Item and C_Item.GetItemNameByID then
        local ok, n = pcall(C_Item.GetItemNameByID, id)
        if ok then nome = n end
    end
    if not nome and C_Item and C_Item.GetItemInfo then
        local ok, n = pcall(C_Item.GetItemInfo, id)
        if ok then nome = n end
    end
    if not nome and not nomesPedidos[id] and C_Item and C_Item.RequestLoadItemDataByID then
        nomesPedidos[id] = true
        pcall(C_Item.RequestLoadItemDataByID, id)
    end
    if g and type(nome) == "string" and nome ~= "" then g[id] = nome end
    return nome
end
Din.NomeItem = nomeItem

local function nomeReceita(r)
    local n = nomeItem(r.item)
    if n then return n end
    if C_Spell and C_Spell.GetSpellName then
        local ok, s = pcall(C_Spell.GetSpellName, r.spell)
        if ok and s then return s end
    end
    return "receita " .. tostring(r.spell)
end

local function lojaPaga(id)
    if not id or not C_Item or not C_Item.GetItemInfo or Din.SemVendaNPC(id) then return 0 end
    local ok, _, _, _, _, _, _, _, _, _, _, p = pcall(C_Item.GetItemInfo, id)
    return (ok and type(p) == "number") and p or 0
end
Din.LojaPaga = lojaPaga

-- Materiais que os comerciantes vendem sem limite, em cobre por unidade (precos do jogo).
-- Linhas, tintas, frascos, sal, temperos, carvao, fundente.
local VENDE_NPC = {
    [159] = 5, [1179] = 25, [2320] = 10, [2321] = 100, [2324] = 25, [2325] = 1000, [2604] = 50, [2678] = 2,
    [2692] = 40, [2880] = 100, [3371] = 4, [3372] = 40, [3466] = 2000, [3713] = 160, [3857] = 500, [4289] = 50,
    [4291] = 500, [4340] = 350, [4341] = 500, [4342] = 2500, [4399] = 200, [4400] = 2000, [4470] = 38,
    [6217] = 124, [6260] = 50, [6261] = 1000, [8343] = 2000, [8925] = 500, [10290] = 2500, [14341] = 5000,
    [18256] = 6000,
}

-- A lista inteira das lojas vem pronta no Dados.lua, igual para todo mundo (o Pablo e o Davi viam listas diferentes,
-- porque cada um so via as lojas que ja tinha aberto). Preco 0 = coisa de festa: so vale se a pessoa viu na loja.
local TIPO_LOJA = { "Comida e bebida", "Bar", "Venenos", "Reagentes", "Alfaiataria", "Alquimia", "Culinária", "Ferraria", "Engenharia",
    "Encantamento", "Pesca", "Flechas e balas", "Mercadorias gerais", "Couraria", "Festa de Inverno", "Fogos de artifício" }
local tipoLoja, pacoteLoja
-- Cada item: id:preco por unidade:tipo, e ":quantos" quando o comerciante vende em pacote (Temperos Suaves: 5 por vez).
local function lojas()
    if tipoLoja then return VENDE_NPC, tipoLoja, pacoteLoja end
    tipoLoja, pacoteLoja = {}, {}
    for item in ((ns.CAMINHOS and ns.CAMINHOS.lojaItens) or ""):gmatch("[^,]+") do
        local id, preco, tipo, qtd = item:match("^(%d+):([%d%.]+):(%d+):?(%d*)$")
        id, preco, qtd = tonumber(id), tonumber(preco), tonumber(qtd)
        if id then
            if preco and preco > 0 then VENDE_NPC[id] = preco end
            tipoLoja[id] = tonumber(tipo)
            if qtd and qtd > 1 then pacoteLoja[id] = qtd end
        end
    end
    return VENDE_NPC, tipoLoja, pacoteLoja
end
-- Em que tipo de loja se compra. Item que so a pessoa viu: o nome de quem vendia.
function Din.TipoLoja(id)
    local _, t = lojas()
    return TIPO_LOJA[t[id] or 0] or (MagoGuiaDB and type(MagoGuiaDB.lojaQuem) == "table" and MagoGuiaDB.lojaQuem[id]) or nil
end

-- Preco no comerciante: o que o Guia viu num comerciante de verdade vale mais que a tabela.
function Din.LojaVende(id)
    local visto = MagoGuiaDB and MagoGuiaDB.lojaVende and MagoGuiaDB.lojaVende[id]
    if type(visto) == "number" and visto > 0 then return visto end
    return (lojas())[id]
end

-- Quantos vem em cada compra no comerciante (nil = um por um). O que a pessoa viu na loja vale mais que a tabela.
function Din.LojaPacote(id)
    local visto = MagoGuiaDB and type(MagoGuiaDB.lojaPacote) == "table" and MagoGuiaDB.lojaPacote[id]
    if type(visto) == "number" then return visto > 1 and visto or nil end
    local _, _, pac = lojas()
    return pac[id]
end

-- Ao abrir um comerciante: guarda o preco por unidade do que ele vende sem limite e so por dinheiro.
function Din.AprenderLoja()
    local n = 0
    if type(GetMerchantNumItems) == "function" then
        local ok, v = pcall(GetMerchantNumItems)
        if ok and type(v) == "number" then n = v end
    end
    if n <= 0 then return end
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.lojaVende = MagoGuiaDB.lojaVende or {}
    for k = 1, n do
        local preco, qtd, disponivel, custoExtra
        if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
            local ok, t = pcall(C_MerchantFrame.GetItemInfo, k)
            if ok and type(t) == "table" then
                preco, qtd, disponivel, custoExtra = t.price, t.stackCount, t.numAvailable, t.hasExtendedCost
            end
        end
        if not preco and type(GetMerchantItemInfo) == "function" then
            local ok, _, _, p, q, d, _, _, ext = pcall(GetMerchantItemInfo, k)
            if ok then preco, qtd, disponivel, custoExtra = p, q, d, ext end
        end
        local id
        if type(GetMerchantItemID) == "function" then
            local ok, v = pcall(GetMerchantItemID, k)
            if ok then id = v end
        end
        if id and type(preco) == "number" and preco > 0 and disponivel == -1 and not custoExtra then
            MagoGuiaDB.lojaVende[id] = preco / math.max(1, qtd or 1)
            if type(MagoGuiaDB.lojaPacote) ~= "table" then MagoGuiaDB.lojaPacote = {} end
            MagoGuiaDB.lojaPacote[id] = math.max(1, qtd or 1)     -- 1 tambem fica: diz que nao e pacote, mesmo se a tabela disser
            local _, tipos = lojas()
            local okQ, nome = pcall(UnitName or function() end, "npc")
            if not tipos[id] and okQ and type(nome) == "string" and not (issecretvalue and issecretvalue(nome)) then
                if type(MagoGuiaDB.lojaQuem) ~= "table" then MagoGuiaDB.lojaQuem = {} end
                MagoGuiaDB.lojaQuem[id] = nome
            end
        end
    end
end

-- Quanto custa COMPRAR um material: comerciante se ele vende, senao o Leilao.
-- (custoCompra fica logo abaixo; Din.LucroReceita usa ele.)
local function custoCompra(id)
    local loja = Din.LojaVende(id)
    local _, _, _, bruto = Din.Leilao(id)
    if loja and (not bruto or loja <= bruto) then return loja, "loja" end
    if bruto then return bruto, "leilao" end
    return nil
end
Din.CustoCompra = custoCompra

-- Revenda (ideia do Davi): o que o comerciante vende sem limite e da lucro no Leilao, para qualquer classe.
-- A conta usa a sobra por unidade: preco menos os 5% do Leilao, menos a taxa de anunciar, menos o comerciante.
-- estado: "compre" (lucro no normal E agora), "anuncie" (so agora: preco em pico), "espere" (so no normal),
-- "medindo" (ainda sem 3 dias de vendas medidas). O que nao da lucro nem agora nem no normal fica de fora.
Din.REVENDA_SOBRA = 0.15    -- a sobra precisa ser 15% do que voce pagou
Din.REVENDA_MAX = 200       -- no maximo 200 por vez
Din.REVENDA_OURO = 0.25     -- e nunca mais que 1/4 do seu dinheiro
-- Item que alguma profissao fabrica (Pargo-da-lama e Cavala, do Davi, 17/12): a tabela antiga diz que um vendedor
-- vende, mas no jogo quem faz e o cozinheiro. So entra na Revenda se a pessoa viu a venda sem limite num vendedor.
local fabricados
function Din.Fabricado(id)
    if not fabricados then
        fabricados = {}
        for _, txt in pairs(ns.D and ns.D.receitas or {}) do
            if type(txt) == "string" then
                for parte in txt:gmatch("[^;]+") do
                    local item = parte:match("^%s*%d+,(%d+)")
                    if item then fabricados[tonumber(item)] = true end
                end
            end
        end
    end
    return fabricados[id] == true
end
function Din.RevendaConfiavel(id)
    if not Din.Fabricado(id) then return true end
    local visto = MagoGuiaDB and type(MagoGuiaDB.lojaVende) == "table" and MagoGuiaDB.lojaVende[id]
    return type(visto) == "number" and visto > 0
end
-- Itens que ja apareceram na Revenda nesta sessao (para nao sumirem quando o preco muda).
-- Guardado entre sessoes por 24 h: depois de um /reload o item que perdeu o lucro tambem continua na lista.
local revendaVistos = setmetatable({}, { __index = function(_, id)
    local v = type(MagoGuiaDB) == "table" and type(MagoGuiaDB.revendaVistos) == "table" and MagoGuiaDB.revendaVistos[id]
    local agora = GetServerTime and GetServerTime() or 0
    return type(v) == "number" and agora - v < 86400 or nil
end, __newindex = function(_, id, _)
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.revendaVistos = MagoGuiaDB.revendaVistos or {}
    MagoGuiaDB.revendaVistos[id] = GetServerTime and GetServerTime() or 0
end })
Din._revendaVistos = revendaVistos
function Din.Revendas(por, menor)
    local ids, lista = {}, {}
    for id in pairs((lojas())) do ids[id] = true end
    for id in pairs(MagoGuiaDB and MagoGuiaDB.lojaVende or {}) do ids[id] = true end
    local okO, ouro = chamar(GetMoney)
    ouro = okO and type(ouro) == "number" and ouro or 0
    for id in pairs(ids) do
        local custo, g = Din.LojaVende(id), Din.Giro(id)
        local liq, _, confiavel, bruto = Din.Leilao(id)
        if custo and g and liq and confiavel and bruto and Din.RevendaConfiavel(id) then
            local taxa = Din.Deposito(id, Din.PrecoNPC(id) or 0)
            -- Um preco so para a conta e para a tela: o menor entre o do seu anuncio e o de mercado
            -- (o Davi viu "compre por 10, venda a 15, sobra 6": a sobra usava um preco e a linha mostrava outro).
            local agora = math.min(math.ceil(liq / CORTE), bruto)
            local sobraAgora, sobraNormal = math.floor(Din.Liquido(agora) - taxa - custo), math.floor(Din.Liquido(g.normal) - taxa - custo)
            local minimo = math.max(1, custo * Din.REVENDA_SOBRA)
            local boaAgora, boaNormal = sobraAgora >= minimo, sobraNormal >= minimo
            -- Metade das vendas certas de um dia: as outras pessoas tambem anunciam.
            local saem, certas = Din.SaemDia(g)
            local porDia = math.floor((certas or 0) / 2)
            local e = { id = id, custo = math.ceil(custo), agora = agora, normal = g.normal, tem = Din.Quantos(id),
                -- Davi (17/12): Saem/dia mostra a estimativa (certas + provaveis); a dica diz quanto disso e certo.
                saida = saem, saidaCerta = certas, anunciados = g.anunciados, perto = g.anunciados }
            -- Fila (Davi, 18/12): a venda dividido por saem por dia. Abaixo de 1, sai mais do que tem anunciado (procura alta);
            -- acima de 1, o anuncio vai competir com muitos outros. Anunciado e nada saindo: 999 (parado).
            -- O que voce viu no Leilao aberto vale mais que a foto do robo: a ordem usa o mesmo numero da tela
            -- (Davi, 19/12: ordenou pela Fila e ficou fora de ordem, porque a tela mostrava o visto e a ordem usava o do robo).
            local LL = ns.Leilao
            local visto = LL and LL.AVendaAgora and LL.AVendaAgora(id)
            -- O que vale, do mais novo para o mais velho: a lista do Leilao aberto (igual a coluna Disponiveis do jogo),
            -- depois o que voce viu ao clicar no item, depois a foto do robo com todos os anuncios.
            local fila = e.perto
            local naLista = LL and LL.AVendaNaLista and LL.AVendaNaLista(id)
            if visto then fila = visto end
            e.anunciados = naLista or visto or g.anunciadosTodos or e.anunciados
            -- A Fila divide o mesmo numero que a coluna A venda mostra (Davi, 20/12: 336 a venda e Fila "nenhum a venda").
            fila = e.anunciados or fila
            -- Duas casas (Davi, 20/12: "um bocado de 0 que nao faz sentido"): com uma casa, 2 a venda para 63 por dia virava 0.
            -- Zero de verdade so quando nao tem nenhum a venda; o que e menor que 0,01 mostra 0,01.
            if e.saida and fila then
                if e.saida > 0 then
                    e.fila = math.floor(fila / e.saida * 100 + 0.5) / 100
                    if fila > 0 and e.fila < 0.01 then e.fila = 0.01 end
                else e.fila = fila > 0 and 999 or 0 end
            end
            if boaAgora or boaNormal then
                if not g.giro then
                    e.estado, e.sobra = "medindo", boaAgora and boaNormal and math.min(sobraAgora, sobraNormal) or nil
                elseif porDia >= 1 then
                    local sobra = boaAgora and boaNormal and math.min(sobraAgora, sobraNormal) or (boaAgora and sobraAgora or sobraNormal)
                    local max = math.min(porDia, Din.REVENDA_MAX)
                    if sobra * max >= LUCRO_MINIMO then
                        e.sobra, e.lucro = sobra, math.floor(sobra / custo * 100 + 0.5)     -- lucro em %, ja sem as taxas (pedido do Davi)
                        e.venda = boaAgora and boaNormal and math.min(agora, g.normal) or (boaAgora and agora or g.normal)
                        e.ate = math.min(max, math.floor(ouro * Din.REVENDA_OURO / custo))
                        -- Em pacote (Temperos Suaves: 5 por 9c): ate vira numero de pacotes. No minimo um pacote,
                        -- mesmo que venda menos que isso por dia, mas nunca mais que 1/4 do dinheiro.
                        local pac = Din.LojaPacote(id)
                        if pac then
                            e.pacote, e.precoPacote = pac, math.floor(custo * pac + 0.5)
                            e.ate = math.min(math.max(1, math.floor(max / pac)), math.floor(ouro * Din.REVENDA_OURO / e.precoPacote))
                        end
                        -- "Anuncie" so para quem tem o item na bolsa (Davi, 20/12: aparecia "Anuncie ... voce ja tem 0").
                        -- Sem o item, o pico de hoje deve cair antes de voce comprar e vender: espere.
                        e.tem = tonumber(e.tem) or 0
                        e.estado = boaAgora and boaNormal and "compre" or (boaAgora and e.tem > 0) and "anuncie" or "espere"
                        e.picoHoje = boaAgora and not boaNormal and e.tem == 0 or nil
                        e.vendeDia = max      -- quantos voce vende por dia (metade das vendas certas, ate o teto)
                    end
                end
            end
            -- Item que ja apareceu e perdeu o lucro (o preco do Leilao mudou) fica na lista em cinza, no fim, em vez de sumir
            -- (Davi, 20/12: "ao entrar nele, ele some da Revenda. Totalmente").
            if not e.estado and revendaVistos[id] then
                e.estado = "semlucro"
                e.sobra = math.min(sobraAgora, sobraNormal)      -- o mesmo preco que a linha mostra em "vende por"
                e.lucro = math.floor(e.sobra / custo * 100 + 0.5)
                e.venda = math.min(agora, g.normal)
            end
            -- O Lucro/dia saiu (Pablo, 20/12): era a sobra vezes uma quantidade escondida, e o Guia nao diz quanto comprar.
            if e.estado then
                e.loja = Din.TipoLoja(id); lista[#lista + 1] = e
                if e.estado ~= "semlucro" then revendaVistos[id] = true end
            end
        end
    end
    -- Verde sempre em cima. Dentro de cada cor: pelo lucro em % (ou pela coluna clicada), e no empate a outra.
    local ordem = { compre = 1, anuncie = 2, espere = 3, medindo = 4, semlucro = 5 }
    local col = (por == "saida" or por == "sobra" or por == "anunciados" or por == "fila" or por == "lucro") and por or "sobra"
    local outra = col == "sobra" and "lucro" or "sobra"
    table.sort(lista, function(a, b)
        local ca, cb = a.estado == "semlucro", b.estado == "semlucro"
        if ca ~= cb then return cb end      -- cinza sempre embaixo, em qualquer coluna (Davi, 21/12)
        -- Verde em cima so na ordem da Sobra (a de abrir). Clicou em outra coluna: vale so ela, em toda a lista
        -- (Davi, 19/12: "cliquei na Fila e o 0,9 nao foi pro topo").
        if col == "sobra" and a.estado ~= b.estado then return ordem[a.estado] < ordem[b.estado] end
        if por == "loja" and (a.loja or "~") ~= (b.loja or "~") then      -- junta o que se compra no mesmo lugar
            if menor then return (a.loja or "~") > (b.loja or "~") end
            return (a.loja or "~") < (b.loja or "~")
        end
        local va, vb = a[col] or -1, b[col] or -1
        if va ~= vb then if menor and por ~= "loja" then return va < vb end return va > vb end
        va, vb = a[outra] or -1, b[outra] or -1
        if va ~= vb then return va > vb end
        return a.id < b.id
    end)
    return lista
end

-- Mercado de Acoes: o que comprar barato agora para vender daqui a pouco. Regra tirada dos precos reais (16/12/2026):
-- so item que vende o estoque todo mais de uma vez por dia e de preco estavel, abaixo ate do dia mais barato; e a venda
-- e a TRES QUARTOS do caminho da volta. Item de mais de 1 ouro acerta pouco: fica de fora.
-- Com 5% de lucro minimo a lista enchia de coisa que nao paga o trabalho (Davi, 16/12). Nas fotos de hora em hora desse dia,
-- em 12 casas, com 30%: 85 de 100 chegaram no preco da venda no mesmo dia (com 5% e no meio do caminho eram 88).
Din.ACAO_GIRO, Din.ACAO_FAIXA, Din.ACAO_MIN, Din.ACAO_MAX, Din.ACAO_SOBRA = 150, 1.25, 20, 10000, 0.30
Din.ACAO_CAMINHO = 0.75    -- quanto da volta ate o dia mais barato eu espero para vender
Din.ACAO_TOTAL = 500       -- e pelo menos 5 pratas no total
Din.ACAO_OURO = 0.25       -- no maximo 1/4 do dinheiro em cada item
function Din.Acao(id, ouro)
    local g = Din.Giro(id)
    if not g or not g.menorDia or not g.giro or g.dias < DIAS_MINIMOS or g.giro < Din.ACAO_GIRO then return nil end
    if Din.LojaVende(id) then return nil end      -- o comerciante vende sempre ao mesmo preco: isso e a Revenda
    if g.normal < Din.ACAO_MIN or g.normal > Din.ACAO_MAX or g.menorDia <= 0 or g.agora <= 0 then return nil end
    if g.maiorDia > g.menorDia * Din.ACAO_FAIXA or g.agora > g.menorDia * (1 - Din.DescontoExigido(g.normal)) then return nil end
    local venda = math.floor(g.agora + (g.menorDia - g.agora) * Din.ACAO_CAMINHO)
    local sobra = math.floor(Din.Liquido(venda) - Din.Deposito(id, Din.PrecoNPC(id) or 0) - g.agora)
    if sobra < math.max(1, g.agora * Din.ACAO_SOBRA) then return nil end
    -- Metade das vendas certas de um dia (as outras pessoas tambem anunciam), o que existe a esse preco e o bolso.
    local saida, saidaCerta = Din.SaemDia(g)
    saida, saidaCerta = saida or 0, saidaCerta or 0
    local porDia = math.floor(saidaCerta / 2)   -- quanto comprar segue so as vendas certas (sem arriscar)
    local qtd = math.min(porDia, g.baratas or 0, Din.REVENDA_MAX, math.floor((ouro or 0) * Din.ACAO_OURO / g.agora))
    if qtd < 1 or sobra * qtd < Din.ACAO_TOTAL then return nil end
    -- qtd fica so por dentro (a conta de quantos estao na frente e o minimo de lucro); a tela mostra a sobra de cada um.
    return { id = id, qtd = qtd, pague = g.agora, venda = venda, gasta = qtd * g.agora, sobra = sobra * qtd, sobraCada = sobra,
        lucro = math.floor(sobra / g.agora * 100 + 0.5), saida = saida, saidaCerta = saidaCerta,
        frente = g.frente and math.max(0, g.frente - qtd) or nil }      -- os que a pessoa compra saem da frente dela
end

-- As melhores primeiro (a que mais sobra no total).
function Din.Acoes()
    local okO, ouro = chamar(GetMoney)
    ouro = okO and type(ouro) == "number" and ouro or 0
    local lista = {}
    for id in pairs(Din.Giros()) do lista[#lista + 1] = Din.Acao(id, ouro) end
    table.sort(lista, function(a, b) if a.sobra ~= b.sobra then return a.sobra > b.sobra end return a.id < b.id end)
    return lista, ouro
end

-- Lucro de fabricar uma vez, com o preco de agora: venda no Leilao (ja sem os 5%) menos o custo de comprar
-- os materiais. mats = { id, qtd, id, qtd..., made = quantos saem }. nil se faltar preco de algo.
function Din.LucroReceita(saida, mats)
    local custo = 0
    for k = 1, #mats, 2 do
        local cada = custoCompra(mats[k])
        if not cada then return nil end
        custo = custo + cada * (mats[k + 1] or 1)
    end
    local liq, _, confiavel = Din.Leilao(saida)
    if not liq or not confiavel then return nil end
    return liq * (mats.made or 1) - custo, custo
end

local function quantos(id)
    if C_Item and C_Item.GetItemCount then
        local ok, n = pcall(C_Item.GetItemCount, id, false)
        if ok and type(n) == "number" then return n end
    end
    return 0
end
Din.Quantos = quantos

-- Graus de cada profissao: ate onde sobe e a partir de que ponto o instrutor ensina o proximo.
-- Primeiros socorros, culinaria e pesca sobem para Perito por livro e para Artesao por missao (sem custo aqui).
local GRAUS_INSTRUTOR = {
    { cap = 150, skill = 50, cost = 500 },
    { cap = 225, skill = 125, cost = 5000 },
    { cap = 300, skill = 200, cost = 50000 },
}
local GRAUS_LIVRO = {
    { cap = 150, skill = 50, cost = 500 },
    { cap = 225, skill = 125 },
    { cap = 300, skill = 225 },
}
local PROF_LIVRO = { [129] = true, [185] = true, [356] = true }

-- As receitas do proprio Guia (D.receitas, em Dados.lua), abertas na primeira vez que alguem pede.
local receitasAbertas = {}
local function abrirReceitas(linha)
    local txt = ns.D and ns.D.receitas and ns.D.receitas[linha]
    if type(txt) ~= "string" then return nil end
    local ja = receitasAbertas[linha]
    if ja and ja.txt == txt then return ja end
    local lista, reag = {}, {}
    local FONTE = { t = "trainer", u = "unknown", o = "other" }
    for parte in txt:gmatch("[^;]+") do
        local c = {}
        for v in (parte .. ","):gmatch("([^,]*),") do c[#c + 1] = v end
        local spell = tonumber(c[1])
        if spell then
            local r = { spell = spell, item = tonumber(c[2]), skill = tonumber(c[4]) or 1,
                yellow = tonumber(c[5]), grey = tonumber(c[6]), source = FONTE[c[7]] or "unknown", cost = tonumber(c[8]) }
            lista[#lista + 1] = r
            local m = {}
            for k = 9, #c - 1, 2 do
                local id, n = tonumber(c[k]), tonumber(c[k + 1])
                if id then m[#m + 1] = id; m[#m + 1] = n or 1 end
            end
            if #m > 0 then
                m.made = tonumber(c[3])
                reag[spell] = m
            end
        end
    end
    local d = { recipes = lista, ranks = PROF_LIVRO[linha] and GRAUS_LIVRO or GRAUS_INSTRUTOR, reag = reag, txt = txt }
    receitasAbertas[linha] = d
    return d
end
Din.AbrirReceitas = abrirReceitas

local function dadosReceitas(linha)
    -- So a tabela do proprio Guia (Dados.lua). Nenhum outro addon.
    local d = abrirReceitas(linha)
    if d then return d, d.reag end
    return nil
end

-- Para cada material: o maior nivel em que alguma receita da profissao (sabida ou nao) ainda da ponto.
local indiceCinza = {}
local function cinzaDosMateriais(linha)
    if indiceCinza[linha] then return indiceCinza[linha] end
    local dados, reag = dadosReceitas(linha)
    if not dados or type(dados.recipes) ~= "table" then return nil end
    local idx = {}
    for _, r in ipairs(dados.recipes) do
        local mats = reag[r.spell]
        local cinza = r.grey or r.skill
        if type(mats) == "table" and cinza then
            for k = 1, #mats, 2 do
                local id = mats[k]
                if id and (not idx[id] or cinza > idx[id]) then idx[id] = cinza end
            end
        end
    end
    indiceCinza[linha] = idx
    return idx
end

-- Este material ainda ajuda a subir alguma profissao sua?
-- true = ajuda; false = nenhuma receita que usa ele da mais ponto; nil = nao sabe (sem dados ou nao e material de receita).
function Din.MaterialAindaSobe(id)
    if not id then return nil end
    local usado, ajuda = false, false
    for linha, n in pairs(Din.NiveisProfissoes()) do
        local idx = cinzaDosMateriais(linha)
        local cinza = idx and idx[id]
        if cinza then
            usado = true
            if (n.nivel or 0) < cinza then ajuda = true end
        end
    end
    if not usado then return nil end
    return ajuda
end

-- Nivel atual de cada profissao: {linha = {nivel, max}}.
function Din.NiveisProfissoes()
    local t = {}
    if type(GetProfessions) ~= "function" then return t end
    local function juntar(...) return select("#", ...), { ... } end
    local total, r = juntar(pcall(GetProfessions))
    if not r[1] then return t end
    for i = 2, total do
        if r[i] then
            local ok, _, _, nivel, max, _, _, linha = chamar(GetProfessionInfo, r[i])
            if ok and type(linha) == "number" then t[linha] = { nivel = nivel or 0, max = max or 0 } end
        end
    end
    return t
end

local function conhece(spell)
    if ns.Det and ns.Det.ConheceID then
        local ok, v = pcall(ns.Det.ConheceID, spell)
        if ok and v then return true end
    end
    if type(IsPlayerSpell) == "function" then
        local ok, v = pcall(IsPlayerSpell, spell)
        if ok and v then return true end
    end
    return false
end

-- Chance de ganhar ponto e cor da receita no nivel dado.
local function chanceECor(r, nivel)
    local amarela, cinza = r.yellow or r.skill, r.grey or r.skill
    if nivel < amarela then return 1, "laranja" end
    if nivel >= cinza then return 0, "cinza" end
    local chance = (cinza - nivel) / math.max(1, cinza - amarela)
    local cor = (nivel < (amarela + cinza) / 2) and "amarela" or "verde"
    return chance, cor
end

-- A peca pronta tem boa saida? Com uma semana de giro: precisa vender (giro minimo).
-- Sem giro (equipamento nao empilha, ou poucos dias de fotos): vale o numero de anuncios.
function Din.BoaSaida(id)
    local g = Din.Giro(id)
    if g and g.giro and g.dias >= DIAS_MINIMOS then return g.giro >= GIRO_MINIMO end
    return Din.EquipVende(id) ~= false
end
-- Equipamento vende? true, false, ou nil enquanto nao ha 5 dias medidos.
-- Precisa sair pelo menos 1 por dia e a mesma parte do estoque que o Guia exige dos materiais.
function Din.EquipVende(id)
    local e = Din.SaidaEquip(id)
    if not e or e.dias < DIAS_MINIMOS then return nil end
    return e.porDia >= 1 and e.porDia * 100 >= e.anuncios * GIRO_MINIMO
end

-- A venda esta comprovada? So quando o robo mediu o item saindo. Sem medida ainda, o Guia diz "se vender"
-- (pergunta do Davi: "eu posso confiar nisso aqui?").
function Din.VendaCerta(id)
    local g = Din.Giro(id)
    if g and g.giro and g.dias >= DIAS_MINIMOS then return g.giro >= GIRO_MINIMO end
    return Din.EquipVende(id) == true
end

-- Material seu parado: voce tem, e ele quase nao vende (estoque parado) ou no Leilao
-- vale tanto quanto no NPC. Fabricar com ele transforma material encalhado em lucro.
function Din.MaterialParado(id)
    local R = ns.Recordes
    local tem = math.max((R and R.Tenho and R.Tenho(id)) or 0, quantos(id) or 0)
    if tem <= 0 then return false end
    local g = Din.Giro(id)
    if g and g.giro and g.dias >= DIAS_MINIMOS and g.giro < GIRO_MINIMO then return true end
    local liq, _, confiavel = Din.Leilao(id)
    local npc = lojaPaga(id)
    if npc > 0 and (not liq or not confiavel or liq <= npc) then return true end
    return false
end

-- Plano de uma profissao no nivel dado. Devolve tabela com subir (lista) e lucro (lista).
local cachePlano = {}
-- Chegou preco novo (do Leilao aberto ou de um amigo): o plano e refeito na proxima vez.
function Din.LimparPlano() cachePlano = {} end
function Din.PlanoProfissao(linha, nivel, max)
    local chave = tostring(linha) .. ":" .. tostring(nivel) .. ":" .. tostring(max)
    local agora = GetTime and GetTime() or 0
    local c = cachePlano[chave]
    if c and agora - c.t < 20 then return c.plano end
    local plano = Din.CalcularPlano(linha, nivel, max)
    cachePlano[chave] = { t = agora, plano = plano }
    return plano
end

-- "Para ganhar dinheiro", na ordem do Davi: em 1o, o maior lucro entre o que a pessoa ja sabe fazer; em 2o e 3o,
-- o que sobe a profissao (laranja ou amarela) sem prejuizo. Sobrou vaga: mais lucro que ja sabe, e so entao o que falta aprender.
function Din.EscolherGanhar(plano)
    local lista, ja = {}, {}
    local function por(x, ponto)
        if #lista < 3 and not ja[x] then ja[x] = true; x.daPonto = ponto or nil; lista[#lista + 1] = x end
    end
    for _, x in ipairs(plano.lucro) do if x.sabe then por(x) break end end
    local sobem = {}
    for _, x in ipairs(plano.subir) do
        if x.sabe and x.ganho >= 0 and (x.cor == "laranja" or x.cor == "amarela") then sobem[#sobem + 1] = x end
    end
    table.sort(sobem, function(a, b)
        if a.certo ~= b.certo then return a.certo end
        if a.cor ~= b.cor then return a.cor == "laranja" end
        if a.ganho ~= b.ganho then return a.ganho > b.ganho end
        return a.r.spell < b.r.spell
    end)
    for _, x in ipairs(sobem) do por(x, true) end
    for _, x in ipairs(plano.lucro) do if x.sabe then por(x) end end
    for _, x in ipairs(plano.lucro) do por(x) end
    return lista
end

function Din.CalcularPlano(linha, nivel, max)
    local dados, reag = dadosReceitas(linha)
    if not dados or type(dados.recipes) ~= "table" then return nil end
    nivel = math.max(1, nivel or 1)
    local plano = { subir = {}, lucro = {}, proximoGrau = nil }

    for _, r in ipairs(dados.recipes) do
        local sabe = conhece(r.spell)
        local acessivel = sabe or r.source == "trainer" or r.source == "unknown"
        if r.skill and r.skill <= nivel and acessivel then
            local mats = reag[r.spell]
            local custo, faltaPreco, lista = 0, false, {}
            if type(mats) == "table" then
                for k = 1, #mats, 2 do
                    local id, n = mats[k], mats[k + 1] or 1
                    local cada, onde = custoCompra(id)
                    if not cada then faltaPreco = true else custo = custo + cada * n end
                    lista[#lista + 1] = { id = id, n = n, cada = cada, onde = onde, tem = quantos(id) }
                end
            end
            if not faltaPreco and #lista > 0 then
                local feitos = (type(mats) == "table" and mats.made) or 1
                local liq, anuncios, confiavel = Din.Leilao(r.item)
                local lojaV = lojaPaga(r.item) * feitos
                local leilaoV = (liq and confiavel) and liq * feitos or 0
                local revenda = math.max(lojaV, leilaoV)
                local podeFazer = math.huge
                for _, m in ipairs(lista) do podeFazer = math.min(podeFazer, math.floor(m.tem / m.n)) end
                local x = { r = r, nome = nomeReceita(r), custo = custo, mats = lista, sabe = sabe,
                    aprender = (not sabe and r.source == "trainer") and (r.cost or 0) or 0,
                    revenda = revenda, vendeLeilao = leilaoV > lojaV, pode = podeFazer, feitos = feitos }
                x.vendaCerta = Din.VendaCerta(r.item)
                -- Na conta de subir so entra o dinheiro garantido: venda medida ou o que o comerciante paga.
                local garantido = x.vendaCerta and revenda or lojaV
                x.seVender = garantido < custo and revenda >= custo
                -- Quanto sobra na venda. O Leilao so entra com 3 anuncios ou mais e se a peca nao esta encalhada.
                local leilaoBom = leilaoV > 0 and anuncios and anuncios >= 3 and Din.BoaSaida(r.item)
                x.ganho = math.max(lojaV, leilaoBom and leilaoV or 0) - custo
                x.certo = garantido - custo >= 0
                local chance, cor = chanceECor(r, nivel)
                x.cor = cor
                -- Ate que nivel compensa: enquanto estiver laranja ou amarela.
                x.ate = math.floor(((r.yellow or nivel) + (r.grey or nivel)) / 2)
                if max and max > 0 then x.ate = math.min(x.ate, max) end      -- 75 de 75 nao sobe sem o proximo grau
                -- Ja passou desse nivel: nao sobe mais (Davi, 17/12: "Sobe Ferraria de 74 ate 70").
                if chance >= 0.4 and nivel < x.ate then
                    x.porPonto = math.max(0, custo - garantido) / chance
                    plano.subir[#plano.subir + 1] = x
                end
                if leilaoBom then
                    x.lucro = leilaoV - custo
                    if x.lucro >= LUCRO_MINIMO and x.lucro >= custo * MARGEM_MINIMA then
                        x.margem = custo > 0 and math.floor(x.lucro / custo * 100 + 0.5) or nil
                        x.parados = {}
                        for _, m in ipairs(lista) do
                            if Din.MaterialParado(m.id) then x.parados[#x.parados + 1] = m.id end
                        end
                        plano.lucro[#plano.lucro + 1] = x
                    end
                end
            end
        end
    end
    table.sort(plano.subir, function(a, b)
        local pa, pb = a.porPonto + a.aprender / 5, b.porPonto + b.aprender / 5
        if pa ~= pb then return pa < pb end
        return (a.r.yellow or 0) > (b.r.yellow or 0)
    end)
    -- Primeiro as de venda comprovada; depois as que usam material seu parado; depois o maior lucro.
    table.sort(plano.lucro, function(a, b)
        if a.vendaCerta ~= b.vendaCerta then return a.vendaCerta end
        local pa, pb = #(a.parados or {}) > 0, #(b.parados or {}) > 0
        if pa ~= pb then return pa end
        return a.lucro > b.lucro
    end)
    plano.ganhar = Din.EscolherGanhar(plano)

    for _, g in ipairs(dados.ranks or {}) do
        if not plano.proximoGrau and g.cap and g.cap > (max or 75) and g.skill and nivel >= g.skill - 25 then
            plano.proximoGrau = g
        end
    end
    return plano
end

-- Lista de compras: simula subir de "nivel" ate "alvo" fazendo sempre a receita mais barata por ponto,
-- soma os materiais e desconta o que voce ja tem. Devolve { itens, total, receitas, alvo } ou nil.
function Din.ListaCompras(linha, nivel, alvo)
    local dados, reag = dadosReceitas(linha)
    if not dados or type(dados.recipes) ~= "table" then return nil end
    nivel = math.max(1, nivel or 1)
    if not alvo or alvo <= nivel then return nil end
    alvo = math.min(alvo, nivel + 100)
    -- Receitas com preco conhecido de todos os materiais.
    local cand = {}
    for _, r in ipairs(dados.recipes) do
        local sabe = conhece(r.spell)
        if (sabe or r.source == "trainer" or r.source == "unknown") and type(reag[r.spell]) == "table" then
            local mats, custo, ok = reag[r.spell], 0, true
            for k = 1, #mats, 2 do
                local cada = custoCompra(mats[k])
                if not cada then ok = false break end
                custo = custo + cada * (mats[k + 1] or 1)
            end
            if ok then
                cand[#cand + 1] = { r = r, custo = custo, aprender = (not sabe and r.source == "trainer") and (r.cost or 0) or 0 }
            end
        end
    end
    local precisa, vezes, ordem, aprender = {}, {}, {}, 0
    local escolhidaAntes
    for lvl = nivel, alvo - 1 do
        local melhor, melhorCusto
        for _, c in ipairs(cand) do
            if (c.r.skill or 999) <= lvl then
                local chance = chanceECor(c.r, lvl)
                if chance >= 0.4 then
                    local custo = c.custo / chance + ((c.aprendida or c.aprender == 0) and 0 or c.aprender / 10)
                    if not melhorCusto or custo < melhorCusto then melhor, melhorCusto = c, custo end
                end
            end
        end
        if not melhor then break end
        local chance = chanceECor(melhor.r, lvl)
        local feitas = 1 / chance
        if not melhor.aprendida and melhor.aprender > 0 then aprender = aprender + melhor.aprender end
        melhor.aprendida = true
        local mats = reag[melhor.r.spell]
        for k = 1, #mats, 2 do
            local id = mats[k]
            if not precisa[id] then precisa[id] = 0; ordem[#ordem + 1] = id end
            precisa[id] = precisa[id] + (mats[k + 1] or 1) * feitas
        end
        local v = vezes[melhor]
        if not v then
            v = { nome = nomeReceita(melhor.r), item = melhor.r.item, n = 0, de = lvl, ate = lvl + 1 }
            vezes[melhor] = v
            vezes[#vezes + 1] = v
        end
        v.n = v.n + feitas
        v.ate = lvl + 1
        escolhidaAntes = melhor
    end
    if #vezes == 0 then return nil end
    local itens, total = {}, 0
    for _, id in ipairs(ordem) do
        local n = math.ceil(precisa[id] - 0.01)
        local tem = quantos(id)
        local cada, onde = custoCompra(id)
        local comprar = math.max(0, n - tem)
        local custo = comprar * (cada or 0)
        total = total + custo
        itens[#itens + 1] = { id = id, precisa = n, tem = tem, comprar = comprar, onde = onde, cada = cada, custo = custo }
    end
    table.sort(itens, function(a, b)
        if (a.comprar > 0) ~= (b.comprar > 0) then return a.comprar > 0 end
        return a.custo > b.custo
    end)
    for _, v in ipairs(vezes) do v.n = math.ceil(v.n - 0.01) end
    return { itens = itens, total = total, receitas = vezes, alvo = vezes[#vezes].ate, aprender = aprender }
end

-- Texto curto de materiais: "2 Tecido de Linho (tem 5)".
-- Um material por linha: verde = ja tem o bastante para uma vez; laranja = falta.
function Din.LinhasMats(x)
    local t = {}
    for _, m in ipairs(x.mats or {}) do
        local nome = nomeItem(m.id) or "(carregando nome)"
        local cor = (m.tem or 0) >= (m.n or 1) and "|cff66ff66" or "|cffffb43d"
        -- "tem 0" nao aparece: o laranja ja diz que falta (e a linha cabe numa so).
        local partes = {}
        local falta = (m.tem or 0) < (m.n or 1)
        if falta and m.onde == "loja" then partes[#partes + 1] = "compre no vendedor" end
        if (m.tem or 0) > 0 then partes[#partes + 1] = (falta and "só tem " or "você tem ") .. m.tem end
        t[#t + 1] = "\n" .. cor .. m.n .. " " .. nome .. "|r" .. (#partes > 0 and ("  " .. CINZA_DICA .. table.concat(partes, " · ") .. "|r") or "")
    end
    return table.concat(t)
end

function Din.TextoMats(x)
    local t = {}
    for _, m in ipairs(x.mats or {}) do
        t[#t + 1] = m.n .. " " .. (nomeItem(m.id) or "?") .. ((m.onde == "loja") and " (NPC)" or "")
            .. (m.tem > 0 and (" |cff66ff66tem " .. m.tem .. "|r") or "")
    end
    return table.concat(t, ", ")
end

-- Materiais que valem dinheiro na rota do Mago: o que fazer com cada um.
Din.MATERIAIS = {
    { id = 2589, uso = 197 }, { id = 2592, uso = 197 }, { id = 4306, uso = 197 }, { id = 4338, uso = 197 }, { id = 14047, uso = 197 },
    { id = 2934 }, { id = 2318 }, { id = 2319 }, { id = 4234 }, { id = 4304 }, { id = 8170 },
    { id = 10940, uso = 333 }, { id = 11083, uso = 333 }, { id = 11137, uso = 333 }, { id = 16204, uso = 333 },
    { id = 10938, uso = 333 }, { id = 10998, uso = 333 }, { id = 11134, uso = 333 }, { id = 11174, uso = 333 },
    { id = 10978, uso = 333 }, { id = 11084, uso = 333 },
    { id = 2672, uso = 185 }, { id = 769, uso = 185 }, { id = 2673, uso = 185 }, { id = 3730, uso = 185 },
}

------------------------------------------------------------------------
-- Comerciante recusou um item: o Guia guarda e nunca mais conta lucro com o NPC nele.
-- Anota o ultimo item da bolsa usado com o comerciante aberto; se o jogo der o erro de "nao compra", e ele.
------------------------------------------------------------------------
do
    local ultimo, quando, deBolsa, deEspaco = nil, 0, nil, nil
    if hooksecurefunc and C_Container and C_Container.UseContainerItem then
        pcall(hooksecurefunc, C_Container, "UseContainerItem", function(bolsa, espaco)
            local mf = _G.MerchantFrame
            if not (mf and mf.IsShown and mf:IsShown()) then return end
            local ok, d = pcall(C_Container.GetContainerItemInfo, bolsa, espaco)
            if ok and type(d) == "table" and d.itemID then ultimo, quando, deBolsa, deEspaco = d.itemID, (GetTime and GetTime() or 0), bolsa, espaco end
        end)
    end
    if CreateFrame then
        local ev = CreateFrame("Frame")
        pcall(ev.RegisterEvent, ev, "UI_ERROR_MESSAGE")
        ev:SetScript("OnEvent", function(_, _, a1, a2)
            local msg = type(a2) == "string" and a2 or a1
            local recusa = msg and (msg == _G.ERR_VENDOR_DOESNT_BUY or msg == _G.ERR_ITEM_CANT_BE_SOLD or msg == _G.ERR_CANT_SELL_ITEM)
            -- So se o item continua no mesmo lugar da bolsa: com lag, o erro pode ser de outro item.
            local okC, dC = pcall(C_Container.GetContainerItemInfo, deBolsa, deEspaco)
            local ficou = okC and type(dC) == "table" and dC.itemID == ultimo
            if recusa and ultimo and ficou and (GetTime and GetTime() or 0) - quando < 3 then
                pcall(Din.MarcarSemVendaNPC, ultimo)
            end
        end)
    end
end
