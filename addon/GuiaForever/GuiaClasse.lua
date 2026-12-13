-- Guia Forever: guia para QUALQUER classe (o Mago tem o guia completo dele).
-- Identifica a classe sozinho e aprende as magias dela lendo a janela do instrutor uma vez:
-- nome, nivel e preco de cada magia, inclusive as dos proximos niveis.
local ADDON, ns = ...

local G = {}
ns.GuiaClasse = G

local NIVEL_MONTARIA = 40
local OURO_MONTARIA = 100

local function chamar(f, ...)
    if type(f) ~= "function" then return false end
    return pcall(f, ...)
end

local function moedas(c) return ns.Dinheiro and ns.Dinheiro.Moedas(c) or tostring(c) end

local function nomeClasse()
    local ok, nome = chamar(UnitClass, "player")
    return ok and nome or "sua classe"
end

-- Nome da classe no masculino (para "instrutor de Caçador", que nao muda com o genero do personagem).
local function nomeClasseInstrutor()
    local ok, _, arquivo = chamar(UnitClass, "player")
    local t = _G.LOCALIZED_CLASS_NAMES_MALE
    if ok and arquivo and type(t) == "table" and t[arquivo] then return t[arquivo] end
    return nomeClasse()
end

local function nivel()
    local ok, n = chamar(UnitLevel, "player")
    return (ok and type(n) == "number") and n or 1
end

local function juntar(lista, max)
    local t = {}
    for i = 1, math.min(#lista, max) do t[i] = lista[i] end
    local s = table.concat(t, ", ")
    if #lista > max then s = s .. " e mais " .. (#lista - max) end
    return s
end

------------------------------------------------------------------------
-- Instrutor: aprende a lista inteira de magias da classe
------------------------------------------------------------------------
function G.LerInstrutor()
    if type(GetNumTrainerServices) ~= "function" then return end
    local okP, profissao = chamar(IsTradeskillTrainer)
    if okP and profissao then return end
    local okN, n = pcall(GetNumTrainerServices)
    if not okN or type(n) ~= "number" or n == 0 then return end
    local lista = {}
    for i = 1, n do
        local ok, nome, grau, categoria = pcall(GetTrainerServiceInfo, i)
        if ok and nome and categoria ~= "header" then
            local okL, req = chamar(GetTrainerServiceLevelReq, i)
            local okC, custo = chamar(GetTrainerServiceCost, i)
            lista[#lista + 1] = {
                nome = nome, grau = grau, cat = categoria,
                nivel = (okL and type(req) == "number") and req or 0,
                custo = (okC and type(custo) == "number") and custo or 0,
            }
        end
    end
    if #lista == 0 then return end
    MagoGuiaCharDB = MagoGuiaCharDB or {}
    MagoGuiaCharDB.treino = { lista = lista, nivel = nivel(), quando = time and time() or 0 }
end

-- O que falta aprender ate o nivel atual.
function G.Pendentes()
    local t = MagoGuiaCharDB and MagoGuiaCharDB.treino
    if not t then return nil end
    local n = nivel()
    local nomes, custo, vistos = {}, 0, {}
    for _, x in ipairs(t.lista) do
        if x.cat ~= "used" and x.nivel <= n then
            custo = custo + (x.custo or 0)
            if not vistos[x.nome] then
                vistos[x.nome] = true
                nomes[#nomes + 1] = x.nome
            end
        end
    end
    return nomes, custo
end

-- Proximo nivel que traz magia nova.
function G.ProximoNivel()
    local t = MagoGuiaCharDB and MagoGuiaCharDB.treino
    if not t then return nil end
    local n, prox = nivel(), nil
    for _, x in ipairs(t.lista) do
        if x.cat ~= "used" and x.nivel > n and (not prox or x.nivel < prox) then prox = x.nivel end
    end
    return prox
end

------------------------------------------------------------------------
-- Talentos: pontos livres e, se houver rota da classe, o proximo talento
------------------------------------------------------------------------
local function arvore()
    if not (C_ClassTalents and C_Traits) then return nil end
    local okC, config = chamar(C_ClassTalents.GetActiveConfigID)
    if not okC or not config then return nil end
    local okI, info = chamar(C_Traits.GetConfigInfo, config)
    local tree = okI and info and info.treeIDs and info.treeIDs[1]
    return config, tree
end

function G.PontosLivres()
    local config, tree = arvore()
    if config and tree and C_Traits.GetTreeCurrencyInfo then
        local ok, moedasArv = pcall(C_Traits.GetTreeCurrencyInfo, config, tree, false)
        if ok and type(moedasArv) == "table" and moedasArv[1] then
            return moedasArv[1].quantity or 0
        end
    end
    local ok, n = chamar(GetNumUnspentTalents)
    if ok and type(n) == "number" then return n end
    return 0
end

-- Rota: lista de IDs de magia na ordem (ns.ROTAS[classe]). Devolve o nome e a posicao do proximo.
function G.ProximoTalento()
    local _, classe = UnitClass("player")
    local rota = ns.ROTAS and ns.ROTAS[classe]
    if not rota then return nil end
    local config, tree = arvore()
    if not config or not tree then return nil end
    local okN, nos = pcall(C_Traits.GetTreeNodes, tree)
    if not okN or type(nos) ~= "table" then return nil end
    local porMagia = {}
    for _, no in ipairs(nos) do
        local okI, info = pcall(C_Traits.GetNodeInfo, config, no)
        if okI and info and info.entryIDs then
            for _, entrada in ipairs(info.entryIDs) do
                local okE, e = pcall(C_Traits.GetEntryInfo, config, entrada)
                local okD, d = okE and e and e.definitionID and pcall(C_Traits.GetDefinitionInfo, e.definitionID)
                if okD and d and d.spellID then porMagia[d.spellID] = info end
            end
        end
    end
    local contagem = {}
    for _, magia in ipairs(rota) do
        contagem[magia] = (contagem[magia] or 0) + 1
        local info = porMagia[magia]
        if info and (info.activeRank or 0) < contagem[magia] then
            local okS, nome = chamar(C_Spell.GetSpellName, magia)
            return (okS and nome) or ("talento " .. magia), contagem[magia], info.maxRanks
        end
    end
    return nil
end

------------------------------------------------------------------------
-- Recomendacoes para a caixinha
------------------------------------------------------------------------
function G.Gerar()
    local recs = {}
    local function add(chave, prio, texto, fixa, icone)
        if ns.Opcoes and not ns.Opcoes.RecPermitida(chave) then return end
        recs[#recs + 1] = { chave = chave, prio = prio, texto = texto, fixa = fixa, icone = icone }
    end
    local classe = nomeClasseInstrutor()
    local n = nivel()

    -- Talentos
    local livres = G.PontosLivres()
    if livres > 0 then
        local nome, rank, max = G.ProximoTalento()
        if nome then
            add("talento", 85, "Coloque o ponto de talento em " .. nome .. (max and max > 1 and (" (fica " .. rank .. "/" .. max .. ")") or "")
                .. ". Aperte N para abrir os talentos.")
        else
            add("talento", 85, "Você tem " .. livres .. (livres == 1 and " ponto" or " pontos") .. " de talento livre. Aperte N para colocar.")
        end
    end

    -- Instrutor
    local pend, custo = G.Pendentes()
    if not pend then
        if n >= 2 then add("instrutor_novas", 60, "Visite o instrutor de " .. classe .. " uma vez: o Guia lê a janela dele e passa a avisar cada habilidade nova.") end
    elseif #pend > 0 then
        local texto = "Vá ao instrutor de " .. classe .. ". " .. (#pend == 1 and "Habilidade nova: " or "Habilidades novas: ") .. juntar(pend, 3) .. "."
        if custo > 0 then
            texto = texto .. " Custa " .. moedas(custo) .. "."
            local okM, tenho = chamar(GetMoney)
            if okM and type(tenho) == "number" and tenho < custo then
                texto = texto .. " Você tem " .. moedas(tenho) .. ": venda seus itens antes."
            end
        end
        add("instrutor_novas", 80, texto)
    else
        local prox = G.ProximoNivel()
        if prox then add("prox_instrutor", 10, "Próxima habilidade nova no nível " .. prox .. ".", nil) end
    end

    -- Montaria
    if n >= NIVEL_MONTARIA - 10 then
        local okM, cobre = chamar(GetMoney)
        local ouro = okM and math.floor((cobre or 0) / 10000) or 0
        local okMont, montado = chamar(IsMounted)
        if n >= NIVEL_MONTARIA and ouro >= OURO_MONTARIA then
            add("montaria", 46, "Você já pode ter montaria. Vá ao instrutor de montaria da sua raça e compre a sua.")
        elseif ouro < OURO_MONTARIA then
            add("meta_montaria", 20, "Meta da montaria no nível " .. NIVEL_MONTARIA .. ": faltam " .. (OURO_MONTARIA - ouro) .. " de ouro (você tem " .. ouro .. ").")
        end
    end

    -- Dinheiro: vender, leiloar, desencantar
    if ns.Itens then
        local ok, it = pcall(ns.Itens.Analisar, n)
        if ok and type(it) == "table" then
            local qtos = #it.vender
            if qtos > 0 then
                local comerciante = MerchantFrame and MerchantFrame:IsShown()
                if comerciante then
                    add("vender", 99, "NPC aberto: clique em \"Vender o que não serve\" ao lado da janela dele (" .. qtos .. ", " .. ns.Itens.Moedas(it.valorVenda) .. ").", true)
                elseif it.livres <= 3 then
                    add("vender", 76, "Bolsas quase cheias (" .. it.livres .. " espaços). Vá a um NPC e venda " .. qtos .. " itens.")
                else
                    add("vender", 25, "No próximo NPC, venda " .. qtos .. " itens (" .. ns.Itens.Moedas(it.valorVenda) .. ").")
                end
            end
            if #it.leilao > 0 then
                add("leilao", ns.leilaoAberto and 98 or 28, ns.leilaoAberto and "Leilão aberto: anuncie pelo Mercado, ao lado." or
                    ("Rende mais no Leilão: " .. #it.leilao .. " itens. Detalhes: /guia mercado."))
            end
            if #it.desencantar > 0 then add("desencantar", 32, "Desencante " .. #it.desencantar .. " itens: rende mais que vender.") end
        end
    end
    if ns.Dinheiro then pcall(ns.Dinheiro.Recomendacoes, { char = MagoGuiaCharDB }, add) end

    table.sort(recs, function(a, b) return a.prio > b.prio end)
    if #recs == 0 then
        add("tudo_ok", 1, "Tudo em dia. Continue upando!")
    end
    return recs
end

------------------------------------------------------------------------
-- Ligar o guia (chamado pelo Nucleo para classes que nao sao Mago)
------------------------------------------------------------------------
local ev, agendado
local function atualizar()
    agendado = false
    if InCombatLockdown and InCombatLockdown() then return end
    local ok, recs = pcall(G.Gerar)
    if ok and ns.Janela then pcall(ns.Janela.Mostrar, recs)
    elseif not ok then ns.ultimoErro = tostring(recs) end
end

function G.Pedir(atraso)
    if agendado then return end
    agendado = true
    C_Timer.After(atraso or 0.5, atualizar)
end

function G.Ligar()
    if ev then return end
    if ns.Janela then
        ns.Janela.Criar()
        if ns.Janela.Titulo then ns.Janela.Titulo(ns.Janela.TituloPadrao and ns.Janela.TituloPadrao() or ("GUIA DO " .. string.upper(nomeClasse()))) end
    end
    ev = CreateFrame("Frame")
    for _, nome in ipairs({ "PLAYER_LEVEL_UP", "TRAINER_SHOW", "TRAINER_UPDATE", "TRAINER_CLOSED", "BAG_UPDATE_DELAYED",
        "PLAYER_MONEY", "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "MERCHANT_SHOW",
        "MERCHANT_CLOSED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED" }) do
        pcall(ev.RegisterEvent, ev, nome)
    end
    ev:SetScript("OnEvent", function(_, evento)
        if evento == "TRAINER_SHOW" or evento == "TRAINER_UPDATE" then
            pcall(G.LerInstrutor)
        end
        G.Pedir(evento == "BAG_UPDATE_DELAYED" and 1 or 0.3)
    end)
    G.Pedir(1)
    C_Timer.After(5, function() G.Pedir(0.1) end)
end
