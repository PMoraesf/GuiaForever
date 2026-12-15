-- Guia Forever: guia para QUALQUER classe (o Mago tem o guia completo dele).
-- Equipamento, comida/bebida, protecoes e profissoes seguem a classe e as profissoes detectadas.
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

local function arquivoClasse()
    local ok, _, arquivo = chamar(UnitClass, "player")
    return ok and arquivo or nil
end

-- Classes que usam mana (Druida, Xama, Paladino e Cacador tambem).
local USA_MANA = { PRIEST = true, MAGE = true, WARLOCK = true, DRUID = true, SHAMAN = true, PALADIN = true, HUNTER = true, EVOKER = true }
G.UsaMana = function() return USA_MANA[arquivoClasse() or ""] == true end

-- Protecoes de cada classe (ID do grau 1; o nome vale para todos os graus).
-- ids: o que recomendar, do melhor para o mais simples; aceita: qualquer um destes ativo ja conta.
local PROTECOES = {
    PRIEST = { { ids = { 1243 }, extra = " em você e nos amigos" }, { ids = { 588 } } },
    DRUID = { { ids = { 1126 }, extra = " em você e nos amigos" }, { ids = { 467 } } },
    WARLOCK = { { ids = { 706, 687 } } },
    SHAMAN = { { ids = { 324 } } },
    PALADIN = { { ids = { 465, 7294, 19746 }, aceita = { 465, 7294, 19746, 20218, 19876, 19888, 19891 } } },
    HUNTER = { { ids = { 13165, 13163 }, aceita = { 13165, 13163, 5118, 13159, 13161, 20043 } } },
}

local function conhece(id)
    for _, f in ipairs({ IsPlayerSpell, IsSpellKnown }) do
        if type(f) == "function" then
            local ok, v = pcall(f, id)
            if ok then return v and true or false end
        end
    end
    return false
end

-- Lista de { texto, icone } das protecoes que a classe conhece e estao desligadas.
function G.ProtecoesFaltando()
    local lista = {}
    local Det = ns.Det
    if not (Det and Det.TemAura and Det.NomeMagia) then return lista end
    -- Morto, fantasma ou montado: nao da para lancar agora.
    local okM, morto = chamar(UnitIsDeadOrGhost, "player")
    if okM and morto then return lista end
    local okMo, montado = chamar(IsMounted)
    if okMo and montado then return lista end
    -- Druida em forma de animal tambem nao lanca.
    local okF, forma = chamar(GetShapeshiftForm)
    if okF and type(forma) == "number" and forma > 0 and arquivoClasse() == "DRUID" then return lista end
    for _, p in ipairs(PROTECOES[arquivoClasse() or ""] or {}) do
        local usar
        for _, id in ipairs(p.ids) do if conhece(id) then usar = id break end end
        if usar then
            local ids, nomes = {}, {}
            for _, id in ipairs(p.aceita or p.ids) do
                ids[#ids + 1] = id
                local n = Det.NomeMagia(id)
                if n then nomes[#nomes + 1] = n end
            end
            local tem = Det.TemAura(ids, nomes)
            if tem == false then
                local icone
                if C_Spell and C_Spell.GetSpellTexture then
                    local ok, t = pcall(C_Spell.GetSpellTexture, usar)
                    if ok then icone = t end
                end
                lista[#lista + 1] = { texto = "Use " .. (Det.NomeMagia(usar) or "sua proteção") .. (p.extra or ""), icone = icone }
            end
        end
    end
    return lista
end

-- Comida e bebida na bolsa (qualquer item que, ao usar, faz comer ou beber).
function G.ComidaBebida()
    local comida, bebida, lido = 0, 0, false
    local cc = C_Container
    if not (cc and C_Item and C_Item.GetItemSpell) then return nil end
    for bolsa = 0, (NUM_BAG_SLOTS or 4) do
        local okN, n = pcall(cc.GetContainerNumSlots, bolsa)
        if okN then lido = true end
        for espaco = 1, (okN and type(n) == "number") and n or 0 do
            local ok, d = pcall(cc.GetContainerItemInfo, bolsa, espaco)
            if ok and type(d) == "table" and d.itemID then
                local okI, _, _, _, _, _, _, _, _, _, _, _, classe, sub = pcall(C_Item.GetItemInfo, d.itemID)
                -- Consumivel que faz comer ou beber (atadura e pocao ficam de fora).
                if okI and classe == 0 and sub ~= 1 and sub ~= 7 then
                    local okS, magia = pcall(C_Item.GetItemSpell, d.itemID)
                    local m = okS and type(magia) == "string" and magia:lower() or ""
                    local qtd = d.stackCount or 1
                    if m:find("beb", 1, true) or m:find("drink", 1, true) then bebida = bebida + qtd
                    elseif m:find("comi", 1, true) or m:find("food", 1, true) or m:find("refei", 1, true) then comida = comida + qtd
                    elseif m == "" and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, d.itemID) end
                end
            end
        end
    end
    if not lido then return nil end
    return comida, bebida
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
    local rota = (ns.RotaAtual and ns.RotaAtual(classe)) or (ns.ROTAS and ns.ROTAS[classe])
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
    -- Conferencia: talentos do caminho que nao existem na sua arvore (o servidor mudou os talentos).
    local faltam = {}
    for _, magia in ipairs(rota) do
        if not porMagia[magia] and not faltam[magia] then faltam[magia] = true; faltam[#faltam + 1] = magia end
    end
    G.faltandoNaArvore = #faltam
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
    local function add(chave, prio, texto, fixa, icone, curto)
        if ns.Opcoes and not ns.Opcoes.RecPermitida(chave) then return end
        -- Escondida com o botao direito: volta no proximo nivel.
        local escondida = type(MagoGuiaCharDB) == "table" and MagoGuiaCharDB.dispensadas and MagoGuiaCharDB.dispensadas[chave]
        if escondida and not fixa and chave ~= "tudo_ok" and escondida == nivel() then return end
        recs[#recs + 1] = { chave = chave, prio = prio, texto = texto, fixa = fixa, icone = icone, curto = curto }
        return recs[#recs]
    end
    local classe = nomeClasseInstrutor()
    local n = nivel()

    -- Talentos
    local livres = G.PontosLivres()
    if livres > 0 then
        local nome, rank, max = G.ProximoTalento()
        if nome then
            add("talento", 85, "Coloque um ponto em " .. nome .. "\n" .. (livres > 1 and ("Você tem " .. livres .. " pontos livres. ") or "Você ganhou um ponto. ")
                .. "Aperte N para abrir os talentos." .. (max and max > 1 and (" Este talento vai ficar " .. rank .. " de " .. max .. ".") or ""))
        else
            add("talento", 85, (livres == 1 and "Use seu ponto de talento" or ("Use seus " .. livres .. " pontos de talento")) .. "\nAperte N para abrir os talentos.")
        end
    end

    -- Instrutor
    local pend, custo = G.Pendentes()
    if not pend then
        if n >= 2 then add("instrutor_novas", 60, "Converse com o instrutor de " .. classe .. "\nDepois da primeira visita, eu aviso sempre que houver habilidade nova para você.") end
    elseif #pend > 0 then
        local texto = "Passe no instrutor de " .. classe .. "\nVocê já pode aprender " .. juntar(pend, 3) .. "."
        if custo > 0 then
            texto = texto .. " Vai custar " .. moedas(custo) .. "."
            local okM, tenho = chamar(GetMoney)
            if okM and type(tenho) == "number" and tenho < custo then
                texto = texto .. " Você tem " .. moedas(tenho) .. ", então venda alguma coisa antes."
            end
        end
        add("instrutor_novas", 80, texto)
    else
        local prox = G.ProximoNivel()
        if prox then add("prox_instrutor", 10, "Continue subindo de nível\nNo nível " .. prox .. " você aprende uma habilidade nova.", nil) end
    end

    -- Montaria
    if n >= NIVEL_MONTARIA - 10 then
        local okM, cobre = chamar(GetMoney)
        local ouro = okM and math.floor((cobre or 0) / 10000) or 0
        local okMont, montado = chamar(IsMounted)
        if n >= NIVEL_MONTARIA and ouro >= OURO_MONTARIA then
            add("montaria", 46, "Compre sua montaria\nVocê já tem nível e ouro para isso. Procure o instrutor de montaria da sua raça.")
        elseif ouro < OURO_MONTARIA then
            add("meta_montaria", 20, "Vá juntando ouro para a montaria\nFaltam " .. (OURO_MONTARIA - ouro) .. " de ouro. Ela " .. (n >= NIVEL_MONTARIA and "já está liberada para você." or ("chega no nível " .. NIVEL_MONTARIA .. ".")))
        end
    end

    -- Protecoes da classe (so fora de combate; a atualizacao nem roda em combate).
    local okP, falta = pcall(G.ProtecoesFaltando)
    if okP then
        for k, p in ipairs(falta) do
            if k > 2 then break end
            add(k == 1 and "protecao" or "protecao2", 92 - k, p.texto, true, p.icone)
        end
    end

    -- Comida e bebida (a partir do nivel 5, quando a luta comeca a cansar).
    if n >= 5 then
        local okC, comida, bebida = pcall(G.ComidaBebida)
        if okC and comida then
            if G.UsaMana() and bebida < 5 then
                add("agua", 55, "Compre água\n" .. (bebida == 0 and "A sua acabou. " or ("Você só tem " .. bebida .. ". ")) .. "O taverneiro vende, e ela recupera sua mana.")
            end
            if comida < 5 then
                add("comida", 50, "Arrume comida\n" .. (comida == 0 and "A sua acabou. " or ("Você só tem " .. comida .. ". ")) .. "O taverneiro vende, e ela recupera sua vida.")
            end
        end
    end

    -- Dinheiro: vender, leiloar, desencantar
    if ns.Itens then
        local roupa = ns.Itens.DicaRoupa and ns.Itens.DicaRoupa(n)
        local ok, it = pcall(ns.Itens.Analisar, n)
        if roupa then add("roupa", 40, roupa, false, "Interface\\Icons\\INV_Chest_Cloth_17") end
        if ok and type(it) == "table" then
            ns.Itens.RecEquipar(it, add)
            if #it.bolsas > 0 then
                add("bolsa", 87, "Equipe " .. it.bolsas[1].nome .. "\nVocê ganha mais espaço. Clique com o botão direito nela.", true, it.bolsas[1].textura)
            end
            local qtos, valorNPC = #it.vender, it.valorVenda
            if ns.Itens.ResumoVenda then qtos, valorNPC = ns.Itens.ResumoVenda(it) end
            if qtos > 0 then
                local qtosItens = qtos .. (qtos == 1 and " item" or " itens")
                local comerciante = MerchantFrame and MerchantFrame:IsShown()
                if comerciante then
                    add("vender", 99, "Venda " .. qtosItens .. " aqui\nClique nas moedas douradas, embaixo na janela do comerciante. Você recebe " .. ns.Itens.Moedas(valorNPC) .. ".", true)
                elseif it.livres <= 3 then
                    add("vender", 76, "Esvazie a bolsa\n" .. (it.livres == 0 and "Não sobrou nenhum espaço. " or (it.livres == 1 and "Só resta 1 espaço. " or ("Só restam " .. it.livres .. " espaços. "))) .. "Passe num comerciante e venda " .. qtosItens .. ".")
                else
                    add("vender", 25, "Venda " .. qtosItens .. " quando puder\nQualquer comerciante compra. Você recebe " .. ns.Itens.Moedas(valorNPC) .. ".")
                end
            end
            if #it.leilao > 0 then
                add("leilao", ns.leilaoAberto and 98 or 28, ns.leilaoAberto and "Anuncie seus itens\nÉ só clicar neles no Mercado, aqui ao lado." or
                    ("Leve " .. (#it.leilao == 1 and it.leilao[1].nome or (#it.leilao .. " itens")) .. " ao Leilão\nLá você ganha mais do que no comerciante."))
            end
            if #it.desencantar > 0 then add("desencantar", 32, "Desencante " .. (#it.desencantar == 1 and it.desencantar[1].nome or (#it.desencantar .. " itens")) .. "\nVocê ganha mais do que vendendo.") end
        end
    end
    if ns.Dinheiro then pcall(ns.Dinheiro.Recomendacoes, { char = MagoGuiaCharDB }, add) end

    table.sort(recs, function(a, b) return a.prio > b.prio end)
    if #recs == 0 then
        add("tudo_ok", 1, "Está tudo em dia\nBoas missões!")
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
        "MERCHANT_CLOSED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED",
        "PLAYER_EQUIPMENT_CHANGED" }) do
        pcall(ev.RegisterEvent, ev, nome)
    end
    -- Aviso de mana baixa na caixinha (so para quem usa mana; em combate fica escondido).
    if G.UsaMana() then
        pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
        pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_UPDATE", "player")
    end
    pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player")
    ev:SetScript("OnEvent", function(_, evento, unidade)
        local J = ns.Janela
        if evento == "UNIT_POWER_UPDATE" then
            if J and J.AtualizarMana and not (InCombatLockdown and InCombatLockdown()) then pcall(J.AtualizarMana, false) end
            return
        elseif evento == "PLAYER_REGEN_DISABLED" then
            pcall(ev.UnregisterEvent, ev, "UNIT_POWER_UPDATE")
            if J and J.AtualizarMana then pcall(J.AtualizarMana, true) end
            return
        elseif evento == "PLAYER_REGEN_ENABLED" and G.UsaMana() then
            pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_UPDATE", "player")
            if J and J.AtualizarMana then pcall(J.AtualizarMana, false) end
        elseif evento == "UNIT_AURA" then
            if unidade ~= "player" or (InCombatLockdown and InCombatLockdown()) then return end
            G.Pedir(1)
            return
        end
        if evento == "TRAINER_SHOW" or evento == "TRAINER_UPDATE" then
            pcall(G.LerInstrutor)
        end
        if evento == "BAG_UPDATE_DELAYED" or evento == "PLAYER_EQUIPMENT_CHANGED" then
            -- Trocar equipamento mexe na bolsa e no corpo em momentos diferentes: rele logo e de novo 2 s depois,
            -- para o aviso "Equipe ..." sumir assim que o item for vestido ou sair da bolsa.
            G.Pedir(0.5)
            C_Timer.After(2, function() G.Pedir(0.1) end)
            return
        end
        G.Pedir(0.3)
    end)
    G.Pedir(1)
    C_Timer.After(5, function() G.Pedir(0.1) end)
end
