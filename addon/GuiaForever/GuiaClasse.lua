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

-- As funcoes soltas (IsPlayerSpell, IsSpellKnown) podem nao existir neste jogo: Det.ConheceID tenta todas.
local function conhece(id)
    local ok, v = pcall(function() return ns.Det.ConheceID(id) end)
    return ok and v or false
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
    local lista, minhas, niveis, quantos = {}, 0, {}, 0
    for i = 1, n do
        local nome, grau, categoria = ns.Det.ServicoInstrutor(i)
        if nome and categoria ~= "header" then
            local okL, req = chamar(GetTrainerServiceLevelReq, i)
            local okC, custo = chamar(GetTrainerServiceCost, i)
            lista[#lista + 1] = {
                nome = nome, grau = grau, cat = categoria,
                nivel = (okL and type(req) == "number") and req or 0,
                custo = (okC and type(custo) == "number") and custo or 0,
            }
            local x = lista[#lista]
            if not niveis[x.nivel] then niveis[x.nivel] = true; quantos = quantos + 1 end
            -- Pelo nome, o jogo so acha a magia que esta no seu livro.
            local okS, sua = chamar(C_Spell and C_Spell.GetSpellInfo, nome)
            if categoria == "used" or (okS and sua) then minhas = minhas + 1 end
        end
    end
    if #lista == 0 then return end
    -- Mestre de armas, de montaria e de ajudantes tambem abrem esta janela: so vale a lista da classe
    -- (tem magia sua e vai por varios niveis) ou uma que continua a ja guardada.
    local antes, iguais = MagoGuiaCharDB and MagoGuiaCharDB.treino, 0
    if antes then
        local nomes = {}
        for _, x in ipairs(antes.lista or {}) do nomes[x.nome] = true end
        for _, x in ipairs(lista) do if nomes[x.nome] then iguais = iguais + 1 end end
    end
    if not ((minhas > 0 and quantos >= 3) or iguais > 0) then return end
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
                local okD, d = pcall(C_Traits.GetDefinitionInfo, okE and e and e.definitionID or 0)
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
            return (okS and nome) or ("talento " .. magia), contagem[magia], info.maxRanks, info.ID, magia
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
        local okMont, mont = chamar(ns.Det and ns.Det.LerMontaria)
        local jaTem = okMont and type(mont) == "table" and mont.tem == true
        if jaTem then      -- ja tem: nao manda comprar de novo
        elseif n >= NIVEL_MONTARIA and ouro >= OURO_MONTARIA then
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

------------------------------------------------------------------------
-- Medidor de dano (ideia do Davi). O jogo fechou o registro de combate para os addons, mas ele mesmo soma o dano
-- (C_DamageMeter) e deixa mostrar. Durante a luta os numeros sao "secretos": dao para desenhar, mas nao para somar,
-- comparar nem guardar.
-- Desenho fino e sempre na tela, como o da referencia do Davi: posicao, icone da classe, total e (dano por segundo).
------------------------------------------------------------------------
do
    local D = { linhas = {}, vez = 0 }
    ns.Dano = D
    local LINHAS, LARGURA, ALT, TOPO, SOME = 5, 220, 14, 16, 15
    local AGORA, DANO = 1, 0   -- Enum.DamageMeterSessionType.Current e Enum.DamageMeterType.DamageDone

    local function secreto(v) return issecretvalue ~= nil and issecretvalue(v) and true or false end
    local function ligado() return not ns.Ligado or ns.Ligado("medidor") end
    local function milhar(n)
        local s = string.format("%.0f", n)
        while true do
            local t, k = s:gsub("^(%d+)(%d%d%d)", "%1.%2")
            s = t
            if k == 0 then return s end
        end
    end
    D.Milhar = milhar

    local function sessao()
        local A = C_DamageMeter
        if type(A) ~= "table" or type(A.GetCombatSessionFromType) ~= "function" then return nil end
        local ok, s = pcall(A.GetCombatSessionFromType, AGORA, DANO)
        if not ok or type(s) ~= "table" or secreto(s.combatSources) or type(s.combatSources) ~= "table" then return nil end
        return s
    end

    -- Os primeiros da lista (o jogo ja manda em ordem). Se eu fiquei de fora, entro na ultima linha.
    function D.Escolher(lista)
        local r, eu = {}, false
        for i = 1, math.min(#lista, LINHAS) do r[i] = lista[i]; eu = eu or lista[i].isLocalPlayer end
        if not eu then
            for i = LINHAS + 1, #lista do if lista[i].isLocalPlayer then r[LINHAS] = lista[i]; break end end
        end
        return r
    end

    local function icone(tex, classe)
        local atlas = "classicon-" .. tostring(classe or ""):lower()
        if tex.SetAtlas and C_Texture and C_Texture.GetAtlasInfo then
            local ok, info = pcall(C_Texture.GetAtlasInfo, atlas)
            if ok and info then tex:SetAtlas(atlas) tex:Show() return end
        end
        local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classe]
        if not c then tex:Hide() return end
        tex:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
        tex:SetTexCoord(c[1], c[2], c[3], c[4])
        tex:Show()
    end

    local function relogio(s) return string.format("%d:%02d", math.floor(s / 60), math.floor(s % 60)) end

    local function criar()
        local E = ns.Janela and ns.Janela.estilo
        if not E then return nil end
        local f = CreateFrame("Frame", "GuiaForeverDano", UIParent)
        f:SetSize(LARGURA, 60)
        f:SetPoint("BOTTOM", UIParent, "BOTTOM", 380, 170)
        f:SetFrameStrata("MEDIUM")
        f:SetClampedToScreen(true)
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function(self) self:StartMoving() end)
        if ns.Janela.Arrastavel then ns.Janela.Arrastavel(f, "dano") end
        if ns.Janela.LugarGuardado then ns.Janela.LugarGuardado(f, "dano") end
        local fundo = f:CreateTexture(nil, "BACKGROUND")
        fundo:SetAllPoints()
        E.cor(fundo, 0.03, 0.03, 0.04, 0.6)
        f.titulo = E.texto(f, "GameFontNormalSmall", 120)
        f.titulo:SetPoint("TOPLEFT", 4, -3)
        f.titulo:SetText("Dano")
        f.tempo = E.texto(f, "GameFontNormalSmall", 60)
        f.tempo:SetPoint("TOPRIGHT", -4, -3)
        f.tempo:SetJustifyH("RIGHT")
        for i = 1, LINHAS do
            local b = CreateFrame("StatusBar", nil, f)
            b:SetSize(LARGURA - ALT - 5, ALT)
            b:SetPoint("TOPLEFT", ALT + 3, -TOPO - (i - 1) * (ALT + 1))
            b:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
            b.icone = b:CreateTexture(nil, "ARTWORK")
            b.icone:SetSize(ALT, ALT)
            b.icone:SetPoint("RIGHT", b, "LEFT", -1, 0)
            b.valor = E.texto(b, "GameFontHighlightSmall")
            b.valor:SetPoint("RIGHT", -3, 0)
            b.valor:SetJustifyH("RIGHT")
            b.valor:SetJustifyV("MIDDLE")
            b.nome = E.texto(b, "GameFontHighlightSmall", 118)
            b.nome:SetPoint("LEFT", 3, 0)
            b.nome:SetHeight(ALT)
            b.nome:SetJustifyV("MIDDLE")
            if b.nome.SetWordWrap then b.nome:SetWordWrap(false) end
            D.linhas[i] = b
        end
        f:Hide()
        return f
    end

    -- Barra do chefe repartida (ideia do Davi): cada um ocupa a parte do dano que fez, e todas somadas dao uma barra
    -- inteira. Enche da direita para a esquerda, com o numero no meio. Desligada: quem bateu mais fica com a barra cheia.
    local function jeito(b, repartida)
        if b.repartida == repartida then return end
        b.repartida = repartida
        if b.SetReverseFill then b:SetReverseFill(repartida) end
        b.valor:ClearAllPoints()
        if repartida then b.valor:SetPoint("CENTER", 38, 0) else b.valor:SetPoint("RIGHT", -3, 0) end
        b.nome:SetWidth(repartida and 100 or 118)
    end

    -- Logo depois de entrar no jogo ele acha que a luta ja dura 49 dias, e o dano por segundo sai zero. Ai mostro so o total.
    local function tempoCerto(durou)
        local A = C_DamageMeter
        if type(A.GetSessionDurationSeconds) ~= "function" then return false end
        local ok, s = pcall(A.GetSessionDurationSeconds, AGORA)
        return ok and not secreto(s) and type(s) == "number" and s > 0 and s <= durou + 30
    end

    -- fim = a luta acabou e os numeros ja podem ser lidos. durou = segundos no meu relogio.
    local function desenhar(s, fim, durou)
        D.janela = D.janela or criar()
        local f = D.janela
        if not f then return end
        local mostra = D.Escolher(s.combatSources)
        if #mostra == 0 then return end
        local porSegundo
        local repartida = not ns.Ligado or ns.Ligado("medidor_parte")
        if fim then porSegundo = durou >= 1 and D.certo else D.certo = tempoCerto(durou); porSegundo = D.certo end
        for i, b in ipairs(D.linhas) do
            local c = mostra[i]
            if c then
                local k = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.classFilename]
                b:SetStatusBarColor(k and k.r or 0.6, k and k.g or 0.6, k and k.b or 0.6, 0.7)
                jeito(b, repartida)
                b:SetMinMaxValues(0, repartida and s.totalAmount or s.maxAmount)
                b:SetValue(c.totalAmount)
                icone(b.icone, c.classFilename)
                local lugar = i
                if i == LINHAS and c ~= s.combatSources[i] then for n, o in ipairs(s.combatSources) do if o == c then lugar = n end end end
                b.nome:SetFormattedText("%d. %s", lugar, c.name)
                if c.isLocalPlayer then b.nome:SetTextColor(1, 0.82, 0) else b.nome:SetTextColor(1, 1, 1) end
                if fim then
                    b.valor:SetText(milhar(c.totalAmount) .. (porSegundo and (" (" .. milhar(c.totalAmount / durou) .. ")") or ""))
                elseif porSegundo then
                    b.valor:SetFormattedText("%.0f (%.0f)", c.totalAmount, c.amountPerSecond)
                else
                    b.valor:SetFormattedText("%.0f", c.totalAmount)
                end
                b:Show()
            else
                b:Hide()
            end
        end
        f.tempo:SetText(relogio(durou))
        f:SetHeight(TOPO + #mostra * (ALT + 1) + 2)
        f:Show()
    end

    local function sumir(vez)
        local f = D.janela
        if vez ~= D.vez or not f then return end
        if f.IsMouseOver and f:IsMouseOver() then C_Timer.After(3, function() sumir(vez) end) else f:Hide() end
    end

    local function acompanhar(vez)
        if vez ~= D.vez or not D.lutando then return end
        if not ligado() then D.Aplicar() return end
        if D.novo then
            local s = sessao()
            if s then pcall(desenhar, s, false, GetTime() - D.comeco) end
        end
        C_Timer.After(0.5, function() acompanhar(vez) end)
    end

    local function terminar(vez, durou, tentativa)
        if vez ~= D.vez or not ligado() then return end
        local s = sessao()
        if not s then return end
        if secreto(s.totalAmount) or (s.combatSources[1] and secreto(s.combatSources[1].totalAmount)) then
            if tentativa < 8 then C_Timer.After(0.5, function() terminar(vez, durou, tentativa + 1) end) else sumir(vez) end
            return
        end
        if not D.novo then return end      -- lutou sem ninguem causar dano: a lista ainda e a da luta anterior
        pcall(desenhar, s, true, durou)
        if not ns.Ligado or ns.Ligado("medidor_some") then C_Timer.After(SOME, function() sumir(vez) end) end
    end

    function D.Aplicar()
        if not ligado() and D.janela then D.vez = D.vez + 1; D.lutando = false; D.janela:Hide()
        elseif D.janela and not D.lutando and ns.Ligado and ns.Ligado("medidor_some") then D.janela:Hide() end
    end

    function D.Evento(ev)
        if ev == "PLAYER_REGEN_DISABLED" then
            if not ligado() or type(C_DamageMeter) ~= "table" then return end
            D.vez, D.lutando, D.comeco, D.certo = D.vez + 1, true, GetTime(), false
            D.novo = D.avisou ~= nil and GetTime() - D.avisou < 1      -- o primeiro golpe pode chegar antes do aviso de combate
            acompanhar(D.vez)
        elseif ev == "PLAYER_REGEN_ENABLED" then
            if not D.lutando then return end
            D.lutando = false
            local vez, durou = D.vez, GetTime() - D.comeco
            C_Timer.After(0.2, function() terminar(vez, durou, 1) end)
        else
            D.avisou = GetTime()
            if D.lutando then D.novo = true end
        end
    end

    if CreateFrame then
        local q = CreateFrame("Frame")
        if q and q.RegisterEvent and q.SetScript then
            for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_CURRENT_SESSION_UPDATED" }) do
                pcall(q.RegisterEvent, q, e)
            end
            q:SetScript("OnEvent", function(_, ev) pcall(D.Evento, ev) end)
        end
    end
end
