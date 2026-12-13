-- Guia Forever: recordes do Leilao.
-- 1. Guarda os materiais basicos que voce tem (bolsas, banco e outros personagens) para o programa de precos.
-- 2. Ao abrir o Leilao, confere alguns precos e descobre qual casa de leilao e a sua.
-- 3. Mostra, do lado esquerdo da tela, os materiais seus que estao com preco recorde.
local ADDON, ns = ...

local R = {}
ns.Recordes = R

local CLASSE_MATERIAL = 7      -- materiais de profissao (tecido, minerio, couro, erva, po...)
local MAX_LINHAS = 8
local LARGURA = 300
local ALT_LINHA = 34

local function moedas(c) return ns.Dinheiro and ns.Dinheiro.Moedas(c) or tostring(c) end

local function quem()
    local nome = UnitName and UnitName("player") or "?"
    local reino = GetRealmName and GetRealmName() or ""
    return nome .. "-" .. reino
end

------------------------------------------------------------------------
-- Posse: o que voce tem de material basico
------------------------------------------------------------------------
-- "tudo" (opcional): conta todos os itens, de qualquer tipo, para a dica "onde esta meu item".
local function lerBolsas(primeira, ultima, saida, tudo)
    local cc = C_Container
    if not cc then return end
    for bolsa = primeira, ultima do
        local okN, n = pcall(cc.GetContainerNumSlots, bolsa)
        for espaco = 1, (okN and type(n) == "number") and n or 0 do
            local ok, info = pcall(cc.GetContainerItemInfo, bolsa, espaco)
            if ok and type(info) == "table" and info.itemID and tudo then
                tudo[info.itemID] = (tudo[info.itemID] or 0) + (info.stackCount or 1)
            end
            if ok and type(info) == "table" and info.itemID then
                local okI, _, _, _, _, _, classe = pcall(C_Item.GetItemInfoInstant, info.itemID)
                if okI and classe == CLASSE_MATERIAL then
                    local x = saida[info.itemID] or { n = 0 }
                    x.n = x.n + (info.stackCount or 1)
                    if not x.nome and info.hyperlink then x.nome = info.hyperlink:match("%[(.-)%]") end
                    saida[info.itemID] = x
                end
            end
        end
    end
end

local function guardarPosse(comBanco)
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.posse = MagoGuiaDB.posse or {}
    local okF, faccao = pcall(UnitFactionGroup, "player")
    if okF and faccao then MagoGuiaDB.faccao = faccao end
    local eu = MagoGuiaDB.posse[quem()] or {}
    local bolsa, tudoBolsa = {}, {}
    lerBolsas(0, 4, bolsa, tudoBolsa)
    if NUM_BAG_SLOTS and NUM_BAG_SLOTS > 4 then lerBolsas(5, NUM_BAG_SLOTS, bolsa, tudoBolsa) end
    eu.bolsa = bolsa
    eu.tudoBolsa = tudoBolsa
    if comBanco then
        local banco, tudoBanco = {}, {}
        lerBolsas(-1, -1, banco, tudoBanco)
        local primeira = (NUM_BAG_SLOTS or 4) + 1
        lerBolsas(primeira, primeira + (NUM_BANKBAGSLOTS or 7) - 1, banco, tudoBanco)
        eu.banco = banco
        eu.tudoBanco = tudoBanco
    end
    eu.nome = UnitName and UnitName("player") or nil
    -- Junta bolsa e banco em "itens", que e o que o programa de precos le.
    local itens = {}
    for _, origem in ipairs({ eu.bolsa or {}, eu.banco or {} }) do
        for id, x in pairs(origem) do
            local t = itens[id] or { n = 0, nome = x.nome }
            t.n = t.n + x.n
            itens[id] = t
        end
    end
    eu.itens = itens
    eu.quando = time and time() or 0
    MagoGuiaDB.posse[quem()] = eu
end
R.GuardarPosse = guardarPosse

-- Onde esta um item: { total, partes = { "15 na bolsa", "20 no banco", "5 com Fulano" } }.
-- O personagem de agora usa a contagem ao vivo do jogo; os outros, o que foi guardado da ultima vez.
function R.Onde(id)
    if not id then return nil end
    local naBolsa, comBanco = 0, 0
    if C_Item and C_Item.GetItemCount then
        local ok1, a = pcall(C_Item.GetItemCount, id, false)
        local ok2, b = pcall(C_Item.GetItemCount, id, true)
        naBolsa = (ok1 and type(a) == "number") and a or 0
        comBanco = (ok2 and type(b) == "number") and b or naBolsa
    end
    local noBanco = math.max(0, comBanco - naBolsa)
    local eu = quem()
    -- O jogo pode nao saber do banco antes de abri-lo nesta sessao: usa o que foi guardado.
    local meu = MagoGuiaDB and MagoGuiaDB.posse and MagoGuiaDB.posse[eu]
    if noBanco == 0 and meu and meu.tudoBanco then noBanco = meu.tudoBanco[id] or 0 end
    local outros = {}
    for chave, p in pairs((MagoGuiaDB and MagoGuiaDB.posse) or {}) do
        if chave ~= eu then
            local n = ((p.tudoBolsa or {})[id] or 0) + ((p.tudoBanco or {})[id] or 0)
            if n > 0 then outros[#outros + 1] = { nome = p.nome or chave:match("^(.-)%-") or chave, n = n } end
        end
    end
    table.sort(outros, function(a, b) return a.n > b.n end)
    local total = naBolsa + noBanco
    for _, o in ipairs(outros) do total = total + o.n end
    local partes = {}
    if naBolsa > 0 then partes[#partes + 1] = naBolsa .. " na bolsa" end
    if noBanco > 0 then partes[#partes + 1] = noBanco .. " no banco" end
    for k, o in ipairs(outros) do
        if k > 3 then partes[#partes + 1] = "e mais " .. (#outros - 3) .. (#outros - 3 == 1 and " personagem" or " personagens") break end
        partes[#partes + 1] = o.n .. " com " .. o.nome
    end
    return { total = total, partes = partes, fora = noBanco > 0 or #outros > 0 }
end

-- Quantos de um item voce tem em todos os personagens (bolsa + banco).
function R.Tenho(id)
    local total = 0
    for _, p in pairs((MagoGuiaDB and MagoGuiaDB.posse) or {}) do
        local x = p.itens and p.itens[id]
        if x then total = total + (x.n or 0) end
    end
    return total
end

------------------------------------------------------------------------
-- Descobrir a casa de leilao: compara o menor preco do jogo com o de cada casa baixada.
------------------------------------------------------------------------
local AMOSTRA = { 2589, 2592, 2318, 2770, 2840, 4306 }
local vistos, conferindo = {}, false

local function concluirCasa()
    local P = _G.MagoGuiaPrecos
    if type(P) ~= "table" or type(P.casas) ~= "table" then return end
    local melhor, pontos = nil, -1
    for casa, texto in pairs(P.casas) do
        local p = 0
        for id, preco in pairs(vistos) do
            local mn = texto:match("[,]?" .. id .. ":(%d+):")
            mn = tonumber(mn)
            if mn and mn == preco then p = p + 2 elseif mn and math.abs(mn - preco) <= math.max(1, preco * 0.05) then p = p + 1 end
        end
        if p > pontos then melhor, pontos = casa, p end
    end
    if melhor and pontos >= 3 then
        MagoGuiaDB = MagoGuiaDB or {}
        if MagoGuiaDB.casa ~= melhor then
            MagoGuiaDB.casa = melhor
            if ns.Dinheiro then ns.Dinheiro.EsquecerPrecos() end
        end
    end
end

local function conferirCasa()
    if conferindo or (MagoGuiaDB and MagoGuiaDB.casaConferida) then return end
    local ah = C_AuctionHouse
    if not ah or type(ah.SendSearchQuery) ~= "function" or type(ah.MakeItemKey) ~= "function" then return end
    conferindo = true
    local k = 0
    local function proximo()
        k = k + 1
        local id = AMOSTRA[k]
        if not id or not (_G.AuctionHouseFrame and _G.AuctionHouseFrame:IsShown()) then
            conferindo = false
            concluirCasa()
            if MagoGuiaDB and MagoGuiaDB.casa then MagoGuiaDB.casaConferida = true end
            return
        end
        local okR, pronto = pcall(ah.IsThrottledMessageSystemReady)
        if okR and pronto == false then k = k - 1; C_Timer.After(1, proximo) return end
        local okK, chave = pcall(ah.MakeItemKey, id)
        if okK and chave then pcall(ah.SendSearchQuery, chave, {}, true) end
        C_Timer.After(1.5, proximo)
    end
    C_Timer.After(1, proximo)
end

local function lerResultado(itemID)
    local ah = C_AuctionHouse
    if not itemID or not ah or type(ah.GetCommoditySearchResultInfo) ~= "function" then return end
    local ok, info = pcall(ah.GetCommoditySearchResultInfo, itemID, 1)
    if ok and type(info) == "table" and info.unitPrice then vistos[itemID] = info.unitPrice end
end

------------------------------------------------------------------------
-- Janela de recordes (lado esquerdo da tela)
------------------------------------------------------------------------
local janela, linhas

local function criar()
    local E = ns.Janela and ns.Janela.estilo
    if not E then return end
    janela = CreateFrame("Frame", "MagoGuiaRecordes", UIParent)
    janela:SetWidth(LARGURA)
    janela:SetPoint("LEFT", UIParent, "LEFT", 24, 60)
    janela:SetFrameStrata("HIGH")
    janela:SetClampedToScreen(true)
    janela:SetMovable(true)
    janela:EnableMouse(true)
    janela:RegisterForDrag("LeftButton")
    janela:SetScript("OnDragStart", function(self) self:StartMoving() end)
    janela:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    janela:Hide()
    local fundo = janela:CreateTexture(nil, "BACKGROUND", nil, 1)
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    E.moldura(janela, 1, 0.78, 0.25, 1)
    local brilho = janela:CreateTexture(nil, "BACKGROUND", nil, 2)
    brilho:SetPoint("TOPLEFT", 1, -1)
    brilho:SetPoint("TOPRIGHT", -1, -1)
    brilho:SetHeight(34)
    E.cor(brilho, 1, 0.78, 0.25, 0.10)

    local titulo = E.texto(janela, "GameFontNormal", nil, 1, 0.78, 0.25)
    titulo:SetPoint("TOPLEFT", 12, -10)
    titulo:SetText("EM ALTA NO LEILÃO")
    janela.idade = E.texto(janela, "GameFontDisableSmall", nil)
    janela.idade:SetPoint("TOPRIGHT", -30, -12)
    local fechar = CreateFrame("Button", nil, janela, "UIPanelCloseButton")
    fechar:SetSize(22, 22)
    fechar:SetPoint("TOPRIGHT", -3, -3)
    fechar:SetScript("OnClick", function() janela:Hide() end)

    linhas = {}
    for k = 1, MAX_LINHAS do
        local b = CreateFrame("Button", nil, janela)
        b:SetSize(LARGURA - 20, ALT_LINHA)
        b:SetPoint("TOPLEFT", 10, -36 - (k - 1) * ALT_LINHA)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        E.cor(hl, 1, 0.85, 0.4, 0.08)
        b.icone = b:CreateTexture(nil, "ARTWORK")
        b.icone:SetSize(26, 26)
        b.icone:SetPoint("LEFT", 2, 0)
        b.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.nome = E.texto(b, "GameFontHighlightSmall", 170)
        b.nome:SetPoint("TOPLEFT", b.icone, "TOPRIGHT", 8, -1)
        if b.nome.SetWordWrap then b.nome:SetWordWrap(false) end
        b.sub = E.texto(b, "GameFontDisableSmall", 180)
        b.sub:SetPoint("BOTTOMLEFT", b.icone, "BOTTOMRIGHT", 8, 1)
        b.valor = E.texto(b, "GameFontHighlightSmall", 90)
        b.valor:SetPoint("TOPRIGHT", -4, -4)
        b.valor:SetJustifyH("RIGHT")
        b.valor2 = E.texto(b, "GameFontDisableSmall", 90)
        b.valor2:SetPoint("BOTTOMRIGHT", -4, 4)
        b.valor2:SetJustifyH("RIGHT")
        b:SetScript("OnEnter", function(self)
            if not self.id then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            pcall(GameTooltip.SetItemByID, GameTooltip, self.id)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        linhas[k] = b
    end
    janela.rodape = E.texto(janela, "GameFontDisableSmall", LARGURA - 24)
end

-- Lista dos seus materiais em recorde agora.
function R.Lista()
    local Din = ns.Dinheiro
    local tab = Din and Din.PrecosProprios()
    if not tab then return {} end
    local t = {}
    local vistosIds = {}
    for _, p in pairs((MagoGuiaDB and MagoGuiaDB.posse) or {}) do
        for id in pairs(p.itens or {}) do vistosIds[id] = true end
    end
    for id in pairs(vistosIds) do
        local x, br = tab[id], Din.BaseRecorde(id)
        local tem = R.Tenho(id)
        if x and tem > 0 and x[2] >= 2 then
            -- O preco mais novo: o que voce viu agora no Leilao, depois o de um amigo (se mais novo que o arquivo), depois o arquivo.
            local preco = x[1]
            local L = ns.Leilao
            local agora = L and L.Agora and L.Agora(id)
            if agora then
                preco = agora
            elseif L and L.DoGrupo then
                local gp, gt = L.DoGrupo(id)
                local meu = Din.TempoPrecos and Din.TempoPrecos()
                if gp and gt and gt > (meu or 0) then preco = gp end
            end
            -- Com uma semana de giro: em alta = bem acima do preco normal, num item que vende.
            -- Sem giro ainda: o criterio antigo (perto do maior preco ja visto).
            local g = Din.Giro and Din.Giro(id)
            if g and g.dias >= 5 then
                if Din.EmAlta(id, preco) then
                    t[#t + 1] = { id = id, preco = preco, base = g.normal, n = x[2], tem = tem }
                end
            elseif br then
                local base, recorde = br[1], br[2]
                if preco >= recorde * 0.97 and preco >= base * 1.15 and preco - base >= 20 then
                    t[#t + 1] = { id = id, preco = preco, base = base, n = x[2], tem = tem }
                end
            end
        end
    end
    table.sort(t, function(a, b) return (a.preco - a.base) * a.tem > (b.preco - b.base) * b.tem end)
    return t
end

function R.Esconder()
    if janela then janela:Hide() end
end

local aviso   -- o quadro do aviso de alta (criado mais abaixo)

function R.EsconderAviso()
    if aviso then aviso:Hide() end
end

function R.Mostrar(forcar)
    if not janela then criar() end
    if not janela then return end
    local lista = R.Lista()
    if not ns.Ligado or ns.Ligado("alta_aviso") then pcall(R.AvisarAltas, lista) end
    if not forcar and ns.Ligado and not ns.Ligado("alta_painel") then janela:Hide() return end
    if #lista == 0 and not forcar then janela:Hide() return end
    local Din = ns.Dinheiro
    local total = 0
    for k = 1, MAX_LINHAS do
        local b, x = linhas[k], lista[k]
        b.id = x and x.id
        if x then
            local okI, icone = pcall(C_Item.GetItemIconByID, x.id)
            b.icone:SetTexture(okI and icone or 134400)
            b.nome:SetText((Din.NomeItem(x.id) or ("item " .. x.id)) .. "|cff9a9aa2  x" .. x.tem .. "|r")
            local subiu = math.floor((x.preco / x.base - 1) * 100 + 0.5)
            b.sub:SetText("|cffffc740+" .. subiu .. "%|r  ·  normal " .. moedas(x.base))
            b.valor:SetText(moedas(x.preco))
            local recebe = math.floor(x.preco * x.tem * 0.95)
            total = total + recebe
            b.valor2:SetText("|cff66ff66~" .. moedas(recebe) .. "|r")
            b:Show()
        else
            b:Hide()
        end
    end
    local n = math.min(MAX_LINHAS, #lista)
    local y = -36 - n * ALT_LINHA - 6
    if #lista == 0 then
        janela.rodape:SetText("Nenhum material seu em alta agora.")
    else
        janela.rodape:SetText("Vendendo tudo: |cff66ff66" .. moedas(total) .. "|r. Anuncie pelo Mercado, no Leilão.")
    end
    janela.rodape:ClearAllPoints()
    janela.rodape:SetPoint("TOPLEFT", 12, y)
    local okH, h = pcall(janela.rodape.GetStringHeight, janela.rodape)
    janela:SetHeight(-y + ((okH and h) or 24) + 12)
    -- Idade do preco mais novo: o arquivo do robo ou o que um amigo viu no Leilao (o que for mais novo).
    local P = _G.MagoGuiaPrecos
    local quando, quem = P and P.tempo, nil
    local L = ns.Leilao
    local gt, gde
    if L and L.GrupoMaisNovo then gt, gde = L.GrupoMaisNovo() end
    if gt and gt > (quando or 0) then quando, quem = gt, gde end
    if quando and GetServerTime then
        local min = math.max(0, math.floor((GetServerTime() - quando) / 60))
        janela.idade:SetText((min < 60 and (min .. " min atrás") or (math.floor(min / 60) .. " h atrás"))
            .. (quem and (" (" .. quem .. ")") or ""))
    end
    janela:Show()
end

------------------------------------------------------------------------
-- Aviso no meio da tela: so quando um material seu ENTRA em alta (uma vez por alta).
-- O jogo so le precos novos ao entrar, no /reload ou ao abrir o Leilao: e nessas horas que avisa.
------------------------------------------------------------------------
local function criarAviso()
    local E = ns.Janela and ns.Janela.estilo
    if not E then return nil end
    local f = CreateFrame("Button", "GuiaForeverAvisoAlta", UIParent)
    f:SetSize(380, 54)
    f:SetPoint("TOP", UIParent, "TOP", 0, -150)
    f:SetFrameStrata("HIGH")
    local fundo = f:CreateTexture(nil, "BACKGROUND")
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    E.moldura(f, 1, 0.78, 0.25, 1)
    f.icone = f:CreateTexture(nil, "ARTWORK")
    f.icone:SetSize(34, 34)
    f.icone:SetPoint("LEFT", 10, 0)
    f.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.titulo = E.texto(f, "GameFontNormal", 310, 1, 0.78, 0.25)
    f.titulo:SetPoint("TOPLEFT", f.icone, "TOPRIGHT", 10, 0)
    f.texto = E.texto(f, "GameFontHighlightSmall", 310)
    f.texto:SetPoint("BOTTOMLEFT", f.icone, "BOTTOMRIGHT", 10, 0)
    f:SetScript("OnClick", function(self) self:Hide() end)
    f:Hide()
    return f
end

-- Material que a sua profissao usa: o aviso recomenda vender do mesmo jeito, mas marca em vermelho.
function R.MarcaProfissao(id)
    local It = ns.Itens
    local prof = It and It.ProfissaoDoItem and It.ProfissaoDoItem(id)
    if prof then return "  |cffff4040(Item da profissão: " .. prof .. ")|r" end
    return ""
end

function R.AvisarAltas(lista)
    MagoGuiaDB = MagoGuiaDB or {}
    local avisados = MagoGuiaDB.altaAvisada or {}
    MagoGuiaDB.altaAvisada = avisados
    local emAlta = {}
    for _, x in ipairs(lista) do emAlta[x.id] = x end
    -- Queda: estava em alta e caiu 10% desde o aviso, ou saiu da alta (e voce ainda tem o material).
    -- Saiu da alta: esquece, para avisar de novo quando voltar a subir.
    local quedas = {}
    local podeQueda = not ns.Ligado or ns.Ligado("alta_queda")
    local Din0 = ns.Dinheiro
    local tab = Din0 and Din0.PrecosProprios and Din0.PrecosProprios()
    for id, antes in pairs(avisados) do
        local x = emAlta[id]
        if x then
            if x.preco <= antes * 0.90 then
                if podeQueda then quedas[#quedas + 1] = { id = id, preco = x.preco, antes = antes, base = x.base } end
                avisados[id] = x.preco
            end
        else
            avisados[id] = nil
            local atual = tab and tab[id] and tab[id][1]
            if podeQueda and atual and atual < antes and R.Tenho(id) > 0 then
                quedas[#quedas + 1] = { id = id, preco = atual, antes = antes, saiu = true }
            end
        end
    end
    R.ultimasQuedas = quedas
    local novos = {}
    for _, x in ipairs(lista) do
        local antes = avisados[x.id]
        if not antes or x.preco >= antes * 1.10 then
            novos[#novos + 1] = x
            avisados[x.id] = x.preco
        end
    end
    if #novos == 0 and #quedas == 0 then return false end
    aviso = aviso or criarAviso()
    if not aviso then return false end
    local Din = ns.Dinheiro
    if #novos == 0 then
        local q = quedas[1]
        local okQ, iconeQ = pcall(C_Item.GetItemIconByID, q.id)
        aviso.icone:SetTexture(okQ and iconeQ or 134400)
        local nomeQ = (Din and Din.NomeItem(q.id)) or ("item " .. q.id)
        aviso.titulo:SetText(#quedas == 1 and "CAINDO NO LEILÃO" or (#quedas .. " MATERIAIS SEUS CAINDO"))
        local detalhe = q.saiu and ("saiu da alta, agora " .. moedas(q.preco) .. " (estava " .. moedas(q.antes) .. ")")
            or ("caiu para " .. moedas(q.preco) .. " (estava " .. moedas(q.antes) .. "), ainda |cffffc740+"
                .. math.floor((q.preco / q.base - 1) * 100 + 0.5) .. "%|r: venda agora")
        aviso.texto:SetText(nomeQ .. "  ·  " .. detalhe .. R.MarcaProfissao(q.id) .. (#quedas > 1 and ("  |cff9a9aa2e mais " .. (#quedas - 1) .. "|r") or ""))
        aviso:Show()
        if PlaySound and (not ns.Ligado or ns.Ligado("alta_som")) then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12867) end
        if C_Timer then C_Timer.After(12, function() if aviso then aviso:Hide() end end) end
        return true
    end
    local x = novos[1]
    local okI, icone = pcall(C_Item.GetItemIconByID, x.id)
    aviso.icone:SetTexture(okI and icone or 134400)
    local subiu = math.floor((x.preco / x.base - 1) * 100 + 0.5)
    local nome = (Din and Din.NomeItem(x.id)) or ("item " .. x.id)
    aviso.titulo:SetText(#novos == 1 and "EM ALTA NO LEILÃO" or (#novos .. " MATERIAIS SEUS EM ALTA"))
    aviso.texto:SetText(nome .. " |cffffc740+" .. subiu .. "%|r  ·  " .. moedas(x.preco) .. R.MarcaProfissao(x.id) .. (#novos > 1 and ("  |cff9a9aa2e mais " .. (#novos - 1) .. "|r") or ""))
    aviso:Show()
    if PlaySound and (not ns.Ligado or ns.Ligado("alta_som")) then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12867) end
    if C_Timer then C_Timer.After(12, function() if aviso then aviso:Hide() end end) end
    return true
end

------------------------------------------------------------------------
-- Eventos
------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, nome in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED",
    "AUCTION_HOUSE_SHOW", "COMMODITY_SEARCH_RESULTS_UPDATED", "PLAYER_LOGOUT" }) do
    pcall(ev.RegisterEvent, ev, nome)
end
local bancoAberto = false
local esperaBolsa = false
ev:SetScript("OnEvent", function(_, evento, a1)
    if evento == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(4, function()
            pcall(guardarPosse, false)
            -- Primeira vez: espera a pessoa escolher na boas-vindas.
            if MagoGuiaDB and MagoGuiaDB.boasVindas then pcall(R.Mostrar, false) end
        end)
    elseif evento == "BANKFRAME_OPENED" then
        bancoAberto = true
        C_Timer.After(0.5, function() pcall(guardarPosse, true) end)
    elseif evento == "PLAYERBANKSLOTS_CHANGED" then
        if bancoAberto then pcall(guardarPosse, true) end
    elseif evento == "BAG_UPDATE_DELAYED" then
        if not esperaBolsa then
            esperaBolsa = true
            C_Timer.After(2, function() esperaBolsa = false; pcall(guardarPosse, bancoAberto and _G.BankFrame and _G.BankFrame:IsShown()) end)
        end
    elseif evento == "AUCTION_HOUSE_SHOW" then
        bancoAberto = false
        conferirCasa()
        pcall(R.Mostrar, false)
    elseif evento == "COMMODITY_SEARCH_RESULTS_UPDATED" then
        if conferindo then lerResultado(a1) end
    elseif evento == "PLAYER_LOGOUT" then
        pcall(guardarPosse, false)
    end
end)
