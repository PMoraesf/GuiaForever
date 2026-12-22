-- Guia Forever: recordes do Leilao.
-- 1. Guarda os materiais basicos que voce tem (bolsas, banco e outros personagens) para o programa de precos.
-- 2. Ao abrir o Leilao, confere alguns precos e descobre qual casa de leilao e a sua.
-- 3. Mostra, do lado esquerdo da tela, os materiais seus que estao com preco recorde.
local ADDON, ns = ...

local R = {}
ns.Recordes = R

local CLASSE_MATERIAL = 7      -- materiais de profissao (tecido, minerio, couro, erva, po...)
local MAX_LINHAS = 8
local LARGURA = 380
local ALT_LINHA = 40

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

-- Desenho igual ao da Revenda (Pablo, 20/12: "design feio e nada parecido com os outros"): moldura do Visual,
-- linhas com icone de aro, numeros a direita e o historico em colunas.
local HIST_MAX = 10
local function criar()
    local V = ns.Visual
    if not (V and V.Janela) then return end
    janela = V.Janela("MagoGuiaRecordes", LARGURA, 200, "Em alta no Leilão", "Interface\\Icons\\INV_Misc_Coin_17")
    janela:Hide()
    janela:RegisterForDrag("LeftButton")
    janela:SetScript("OnDragStart", function(self) self:StartMoving() end)
    if janela.cab then janela.cab:EnableMouse(false) end   -- arrasta pela janela toda, guardando o lugar de dentro e de fora do Leilao
    ns.Janela.Arrastavel(janela, function()
        local ah = _G.AuctionHouseFrame
        return ah and ah:IsShown() and "alta_leilao" or "alta"
    end)
    janela:SetScript("OnHide", function() janela.pedido = nil end)
    janela.idade = V.Texto(janela.cab or janela, "Legenda", V.cor.legenda, "RIGHT")
    janela.idade:SetPoint("RIGHT", janela.cab or janela, "RIGHT", -34, 0)
    -- Aberto na tela: refaz a cada 30 s (o "ha quanto" anda e os precos novos entram sem fechar e abrir).
    if C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(30, function()
            if janela and janela:IsShown() then pcall(R.Mostrar, false) end
        end)
    end

    linhas = {}
    for k = 1, MAX_LINHAS do
        local b = CreateFrame("Button", nil, janela)
        b:SetSize(LARGURA - 24, ALT_LINHA)
        b:SetPoint("TOPLEFT", 12, -40 - (k - 1) * ALT_LINHA)
        local z = b:CreateTexture(nil, "BACKGROUND"); z:SetAllPoints(); V.Pintar(z, V.cor.zebra); z:SetShown(k % 2 == 0)
        local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); V.Pintar(hl, { 1, 1, 1, 0.06 })
        b.ic = V.Icone(b, 26)
        b.ic.aro:SetPoint("LEFT", 6, 0)
        b.nome = V.Texto(b, "Corpo")
        b.nome:SetPoint("TOPLEFT", b.ic.aro, "TOPRIGHT", 8, 0)
        b.nome:SetPoint("RIGHT", b, "RIGHT", -100, 0)
        b.sub = V.Texto(b, "Apoio", V.cor.apoio)
        b.sub:SetPoint("BOTTOMLEFT", b.ic.aro, "BOTTOMRIGHT", 8, 0)
        b.valor = V.Texto(b, "Numero", V.cor.texto, "RIGHT")
        b.valor:SetPoint("TOPRIGHT", -8, -5)
        b.valor2 = V.Texto(b, "Apoio", V.cor.fazer, "RIGHT")
        b.valor2:SetPoint("BOTTOMRIGHT", -8, 5)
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
    janela.resumo = V.Texto(janela, "Apoio", V.cor.apoio)
    if janela.resumo.SetWordWrap then janela.resumo:SetWordWrap(true) end
    janela.resumo:SetWidth(LARGURA - 32)
    janela.hTit = V.Texto(janela, "Legenda", V.cor.rotulo)
    janela.hTit:SetText("ALTAS DAS ÚLTIMAS 24 H")
    janela.hist = {}
    for k = 1, HIST_MAX do
        local h = {}
        h.nome = V.Texto(janela, "Apoio", V.cor.texto)
        h.nome:SetWidth(LARGURA - 200)
        h.preco = V.Texto(janela, "Apoio", V.cor.texto, "RIGHT")
        h.subiu = V.Texto(janela, "Apoio", V.cor.atencao, "RIGHT")
        h.ha = V.Texto(janela, "Legenda", V.cor.legenda, "RIGHT")
        janela.hist[k] = h
    end
    janela.rodape:SetText("Passe o mouse num item para ver a dica  ·  /guia recordes")
end

-- "Temperos Suaves subiram", "Couro Leve subiu": o verbo acompanha o nome do item.
function R.NoPlural(nome)
    local p = tostring(nome or ""):match("^(%S+)") or ""
    return p:sub(-1) == "s" and p ~= "Lápis"
end

-- O preco mais novo de um item: o que voce viu agora no Leilao, depois o de um amigo
-- (se mais novo que o arquivo), depois o arquivo.
function R.PrecoNovo(id, doArquivo)
    local Din = ns.Dinheiro
    local L = ns.Leilao
    local agora = L and L.Agora and L.Agora(id)
    if agora and L.AmigoMaisNovo and L.AmigoMaisNovo(id) then agora = nil end   -- o mais novo ganha
    if agora then return agora, "agora" end
    if L and L.DoGrupo then
        local gp, gt, gde = L.DoGrupo(id)
        local meu = Din and Din.TempoPrecos and Din.TempoPrecos()
        if gp and gt and gt > (meu or 0) then return gp, gde end
    end
    return doArquivo, nil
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
    -- Leilao inteiro lido pelo Guia, se for mais novo que o arquivo do robo: vale ele (a cada 15 min no Leilao).
    local robo = type(_G.MagoGuiaPrecos) == "table" and _G.MagoGuiaPrecos.tempo or 0
    local vt, quandoV = nil, nil
    if Din.Varredura then vt, quandoV = Din.Varredura() end
    if not (vt and quandoV and quandoV > robo) then vt = nil end
    for id in pairs(vistosIds) do
        local x, br = (vt and vt[id]) or tab[id], Din.BaseRecorde(id)
        local tem = R.Tenho(id)
        if x and tem > 0 and x[2] >= 2 then
            local preco = R.PrecoNovo(id, x[1])
            -- Com uma semana de giro: em alta = bem acima do preco normal, num item que vende.
            -- Sem giro ainda: o criterio antigo (perto do maior preco ja visto).
            local g = Din.Giro and Din.Giro(id)
            if g and g.giro and g.dias >= 5 then
                if Din.EmAlta(id, preco) then
                    t[#t + 1] = { id = id, preco = preco, base = g.normal, n = x[2], tem = tem }
                end
            elseif br then
                -- A base do robo e puxada para baixo; com o normal ja medido em 2 dias ou mais, vale o maior dos dois.
                local base, recorde = br[1], br[2]
                if g and (g.dias or 0) >= 2 and (g.normal or 0) > base then base = g.normal end
                if not Din.PrecoAbsurdo(preco, base) and preco >= recorde * 0.97 and preco >= base * 1.15 and preco - base >= 20 then
                    t[#t + 1] = { id = id, preco = preco, base = base, n = x[2], tem = tem }
                end
            end
        end
    end
    table.sort(t, function(a, b) return (a.preco - a.base) * a.tem > (b.preco - b.base) * b.tem end)
    return t
end

function R._rodape() return R._ultimoRodape end

function R.Esconder()
    if janela then janela.pedido = nil; janela:Hide() end
end

-- Historico: as altas das ultimas 24 horas ficam anotadas, mesmo depois de vender o material.
local HIST_HORAS, HIST_MAX = 24, 8
function R.AnotarHistorico(lista)
    MagoGuiaDB = MagoGuiaDB or {}
    local h = MagoGuiaDB.altaHist or {}
    MagoGuiaDB.altaHist = h
    local agora = (GetServerTime and GetServerTime()) or 0
    for _, x in ipairs(lista or {}) do
        local e = h[x.id]
        if not e or x.preco > e.preco or agora - e.t > HIST_HORAS * 3600 then
            h[x.id] = { preco = x.preco, base = x.base, t = agora }
        end
    end
end

function R.Historico(fora)
    local h = MagoGuiaDB and MagoGuiaDB.altaHist
    if type(h) ~= "table" then return {} end
    local agora = (GetServerTime and GetServerTime()) or 0
    local t = {}
    for id, e in pairs(h) do
        -- Preco absurdo anotado por uma versao antiga tambem sai.
        local absurdo = ns.Dinheiro and ns.Dinheiro.PrecoAbsurdo and ns.Dinheiro.PrecoAbsurdo(e.preco, e.base)
        if agora - (e.t or 0) > HIST_HORAS * 3600 or absurdo then
            h[id] = nil
        elseif not (fora and fora[id]) then
            t[#t + 1] = { id = id, preco = e.preco, base = e.base, t = e.t }
        end
    end
    table.sort(t, function(a, b) if a.t ~= b.t then return a.t > b.t end return a.id < b.id end)
    while #t > HIST_MAX do table.remove(t) end
    return t
end

-- As altas que passaram (ate 24 h), para a aba Em alta: continuam na lista, em cinza, dizendo o que aconteceu
-- (Davi, 21/12: anunciou a Carne de Javali e ela sumiu; ele quer saber que ja colocou no Leilao).
function R.AltasPassadas(lista)
    pcall(R.AnotarHistorico, lista)
    local fora, t = {}, {}
    for _, x in ipairs(lista or {}) do fora[x.id] = true end
    local Din, L = ns.Dinheiro, ns.Leilao
    local tab = Din and Din.PrecosProprios and Din.PrecosProprios() or {}
    for _, h in ipairs(R.Historico(fora)) do
        local x = tab[h.id]
        local ok, a = pcall(function() return L and L.AnuncioDe and L.AnuncioDe(h.id) end)
        t[#t + 1] = { id = h.id, estado = "passou", preco = R.PrecoNovo(h.id, x and x[1]), base = h.base, n = x and x[2], tem = R.Tenho(h.id),
            pico = h.preco, visto = h.t, anuncio = ok and type(a) == "table" and a or nil }
    end
    return t
end

local function haQuanto(t)
    local min = math.max(0, math.floor((((GetServerTime and GetServerTime()) or 0) - (t or 0)) / 60))
    if min < 60 then return "há " .. min .. " min" end
    return "há " .. math.floor(min / 60) .. " h"
end

-- Historico dos avisos de preco (alta, queda e Mercado de Acoes), das ultimas 24 horas. Aparece na janela do
-- Mercado de Acoes: o aviso some da tela em 15 segundos e da para ler depois (pedido do Davi).
local AVISOS_MAX, AVISOS_LINHAS, AVISO_TEMPO = 20, 6, 15
function R.AnotarAviso(texto, alta)
    MagoGuiaDB = MagoGuiaDB or {}
    local h = type(MagoGuiaDB.avisosPreco) == "table" and MagoGuiaDB.avisosPreco or {}
    MagoGuiaDB.avisosPreco = h
    table.insert(h, 1, { t = (GetServerTime and GetServerTime()) or 0, texto = texto, alta = alta and true or nil })
    while #h > AVISOS_MAX do table.remove(h) end
end
function R.TextoAvisos()
    local h = MagoGuiaDB and MagoGuiaDB.avisosPreco
    local agora = (GetServerTime and GetServerTime()) or 0
    local t = {}
    for _, e in ipairs(type(h) == "table" and h or {}) do
        if #t < AVISOS_LINHAS and type(e.texto) == "string" and agora - (e.t or 0) <= HIST_HORAS * 3600 then
            t[#t + 1] = "|cff9a9aa2" .. haQuanto(e.t) .. "|r  " .. (e.alta and "|cff66e680" or "|cffff7a5e") .. e.texto .. "|r"
        end
    end
    if #t == 0 then return "|cffffc740Últimos avisos de preço|r\nNenhum nas últimas 24 horas." end
    return "|cffffc740Últimos avisos de preço|r\n" .. table.concat(t, "\n")
end

function R.EsconderAviso()
    if ns.Janela and ns.Janela.FecharAviso then ns.Janela.FecharAviso("alta") end
end

function R.Mostrar(forcar)
    if not janela then criar() end
    if not janela then return end
    -- Aberto pela pessoa (/guia recordes): continua aberto nas atualizacoes, mesmo sem nada em alta.
    if forcar then janela.pedido = true elseif janela.pedido and janela:IsShown() then forcar = true end
    local lista = R.Lista()
    pcall(R.AnotarHistorico, lista)
    if ns.Ligado and ns.Ligado("acoes") then pcall(R.MostrarAcao, false) end
    if not ns.Ligado or ns.Ligado("alta_aviso") then pcall(R.AvisarAltas, lista) end
    if not forcar and ns.Ligado and not ns.Ligado("alta_painel") then janela:Hide() return end
    -- Nao abre sozinha (Pablo, 20/12: "ta abrindo toda hora"). O aviso de alta continua; a janela so atualiza se ja estiver aberta.
    if not forcar and not janela:IsShown() then return end
    if #lista == 0 and not forcar then janela:Hide() return end
    if janela.fechadaCom and not forcar then
        local novo = false
        for _, x in ipairs(lista) do if not janela.fechadaCom[x.id] then novo = true end end
        if not novo then janela:Hide() return end
        janela.fechadaCom = nil
    end
    if forcar then janela.fechadaCom = nil end
    local Din, V = ns.Dinheiro, ns.Visual
    local total = 0
    for k = 1, MAX_LINHAS do
        local b, x = linhas[k], lista[k]
        b.id = x and x.id
        if x then
            pcall(b.ic.Item, b.ic, x.id)
            b.nome:SetText((Din.NomeItem(x.id) or ("item " .. x.id)) .. (x.tem > 1 and (V.hex(V.cor.apoio) .. "  ×" .. x.tem .. "|r") or ""))
            local subiu = math.floor((x.preco / x.base - 1) * 100 + 0.5)
            b.sub:SetText(V.hex(V.cor.atencao) .. "subiu " .. subiu .. "%|r  ·  normal " .. moedas(x.base))
            b.valor:SetText(moedas(x.preco))
            local recebe = math.floor(x.preco * x.tem * 0.95)
            total = total + recebe
            b.valor2:SetText("recebe " .. moedas(recebe))
            b:Show()
        else
            b:Hide()
        end
    end
    local n = math.min(MAX_LINHAS, #lista)
    local y = -40 - n * ALT_LINHA - 10
    local rod
    if #lista == 0 then
        rod = "Nada em alta agora. Eu aviso quando algum material seu subir."
    else
        rod = "É uma boa hora para vender." .. (#lista > 1 and (" Com tudo, você recebe " .. V.hex(V.cor.fazer) .. moedas(total) .. "|r.") or "")
    end
    janela.resumo:ClearAllPoints()
    janela.resumo:SetPoint("TOPLEFT", 16, y)
    janela.resumo:SetText(rod)
    local okR, hr = pcall(janela.resumo.GetStringHeight, janela.resumo)
    y = y - ((okR and type(hr) == "number" and hr > 0) and hr or 14) - 14
    local agoraEm = {}
    for _, x in ipairs(lista) do agoraEm[x.id] = true end
    local hist = R.Historico(agoraEm)
    janela.hTit:SetShown(#hist > 0)
    if #hist > 0 then
        janela.hTit:ClearAllPoints(); janela.hTit:SetPoint("TOPLEFT", 16, y)
        y = y - 18
        rod = rod .. "\n\nAltas das últimas 24 h:"
    end
    for k = 1, HIST_MAX do
        local h, e = janela.hist[k], hist[k]
        local vis = e ~= nil
        for _, fs in pairs(h) do fs:SetShown(vis) end
        if e then
            local subiu = (e.base and e.base > 0) and math.floor((e.preco / e.base - 1) * 100 + 0.5) or nil
            local nome = Din.NomeItem(e.id) or ("item " .. e.id)
            h.nome:ClearAllPoints(); h.nome:SetPoint("TOPLEFT", 16, y); h.nome:SetText(nome)
            h.ha:ClearAllPoints(); h.ha:SetPoint("TOPRIGHT", -16, y); h.ha:SetText(haQuanto(e.t))
            h.subiu:ClearAllPoints(); h.subiu:SetPoint("TOPRIGHT", -76, y); h.subiu:SetText(subiu and ("+" .. subiu .. "%") or "")
            h.preco:ClearAllPoints(); h.preco:SetPoint("TOPRIGHT", -126, y); h.preco:SetText(moedas(e.preco))
            rod = rod .. "\n" .. nome .. "  " .. moedas(e.preco) .. (subiu and ("  +" .. subiu .. "%") or "") .. "  " .. haQuanto(e.t)
            y = y - 18
        end
    end
    -- Vazia (nada em alta e nada nas ultimas 24 h): mostra o recado e some sozinha, sem ficar parada na tela.
    if #lista == 0 and #hist == 0 and C_Timer then
        janela.vaziaDesde = janela.vaziaDesde or GetTime()
        local desde = janela.vaziaDesde
        C_Timer.After(8, function()
            if janela and janela:IsShown() and janela.vaziaDesde == desde then
                janela.pedido, janela.vaziaDesde = nil, nil
                janela:Hide()
            end
        end)
    else
        janela.vaziaDesde = nil
    end
    R._ultimoRodape = rod
    janela:SetHeight(-y + 30)
    -- Idade do preco mais novo: o arquivo do robo ou o que um amigo viu no Leilao (o que for mais novo).
    local P = _G.MagoGuiaPrecos
    local quando, quem = P and P.tempo, nil
    local L = ns.Leilao
    local gt, gde
    if L and L.GrupoMaisNovo then gt, gde = L.GrupoMaisNovo() end
    if gt and gt > (quando or 0) then quando, quem = gt, gde end
    if quando and GetServerTime then
        local min = math.max(0, math.floor((GetServerTime() - quando) / 60))
        janela.idade:SetText((min < 1 and "agora há pouco" or (min < 60 and ("há " .. min .. " min") or ("há " .. math.floor(min / 60) .. " h")))
            .. (quem and (", por " .. quem) or ""))
    end
    R.Posicionar()
    janela:Show()
end

-- Com o leilao aberto, a caixa vai embaixo do Mercado do Guia (antes ficava por cima da lista do leilao).
-- Fora do leilao, volta para a esquerda da tela.
function R.AoFecharLeilao()
    if not janela then return end
    if janela.pedido then
        R.Posicionar()
        if C_Timer then C_Timer.After(0.3, function() pcall(R.Posicionar) end) end
    else
        janela:Hide()
    end
end

function R.Posicionar()
    if not janela then return end
    local ah, merc = _G.AuctionHouseFrame, _G.MagoGuiaLeilao
    if ns.Janela and ns.Janela.LugarGuardado and ns.Janela.LugarGuardado(janela, ah and ah:IsShown() and "alta_leilao" or "alta") then return end
    janela:ClearAllPoints()
    if ah and ah:IsShown() and merc and merc:IsShown() then
        janela:SetPoint("TOPLEFT", merc, "BOTTOMLEFT", 0, -6)
    elseif ah and ah:IsShown() then
        janela:SetPoint("TOPLEFT", ah, "TOPRIGHT", 8, 0)
    else
        -- Fora do Leilao: no canto, logo acima da janela do Guia (nunca no meio da tela).
        local guia = _G.MagoGuiaJanela
        if guia and guia:IsShown() then
            janela:SetPoint("BOTTOMLEFT", guia, "TOPLEFT", 0, 6)
        else
            janela:SetPoint("LEFT", UIParent, "LEFT", 24, 60)
        end
    end
end

------------------------------------------------------------------------
-- Aviso no meio da tela: so quando um material seu ENTRA em alta (uma vez por alta).
-- O jogo so le precos novos ao entrar, no /reload ou ao abrir o Leilao: e nessas horas que avisa.
------------------------------------------------------------------------
-- Mostra na janela de avisos do Guia (a mesma do item melhor, com fila).
local function mostrarAviso(id, alta, titulo, texto, resumo)
    R.AnotarAviso(titulo .. ", " .. resumo, alta)
    local J = ns.Janela
    if not (J and J.Aviso) then return false end
    local ok, icone = pcall(C_Item.GetItemIconByID, id)
    return J.Aviso({ id = "alta", icone = ok and icone or 134400, titulo = titulo, texto = texto, alta = alta, tempo = AVISO_TEMPO,
        som = (not ns.Ligado or ns.Ligado("alta_som")) and ((SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12867) or nil }) and true or false
end

-- Material que a sua profissao usa: o aviso recomenda vender do mesmo jeito, mas marca em vermelho.
function R.MarcaProfissao(id)
    local It = ns.Itens
    local prof = It and It.ProfissaoDoItem and It.ProfissaoDoItem(id)
    if prof then return " |cffff7a5eÉ material de " .. prof .. ".|r" end
    return ""
end

function R.AvisarAltas(lista)
    MagoGuiaDB = MagoGuiaDB or {}
    local avisados = MagoGuiaDB.altaAvisada or {}
    MagoGuiaDB.altaAvisada = avisados
    -- Cada item avisa no maximo 1 vez a cada 30 min (alta ou queda): o preco que oscila nao vira pisca-pisca.
    local quando = MagoGuiaDB.altaQuando or {}
    MagoGuiaDB.altaQuando = quando
    local pico = MagoGuiaDB.altaPico or {}
    MagoGuiaDB.altaPico = pico
    local agoraS = (GetServerTime and GetServerTime()) or 0
    local function descansando(id) return quando[id] and agoraS - quando[id] < 30 * 60 end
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
            if x.preco <= antes * 0.90 and not descansando(id) then
                if podeQueda then quedas[#quedas + 1] = { id = id, preco = x.preco, antes = antes, base = x.base } end
                avisados[id] = x.preco
                quando[id] = agoraS
            end
        elseif not descansando(id) then
            avisados[id] = nil
            pico[id] = nil
            quando[id] = agoraS
            local atual = tab and tab[id] and tab[id][1]
            if podeQueda and atual and atual < antes and R.Tenho(id) > 0 then
                local g = Din0.Giro and Din0.Giro(id)
                quedas[#quedas + 1] = { id = id, preco = atual, antes = antes, saiu = true, base = g and g.normal }
            end
        end
    end
    R.ultimasQuedas = quedas
    local novos = {}
    for _, x in ipairs(lista) do
        local antes = avisados[x.id]
        -- Depois de uma queda, so avisa alta de novo se passar do pico anterior.
        local alvo = antes and math.max(antes, pico[x.id] or 0) * 1.10
        if (not antes or x.preco >= alvo) and not descansando(x.id) then
            novos[#novos + 1] = x
            avisados[x.id] = x.preco
            pico[x.id] = math.max(pico[x.id] or 0, x.preco)
            quando[x.id] = agoraS
        end
    end
    if #novos == 0 and #quedas == 0 then return false end
    local Din = ns.Dinheiro
    if #novos == 0 then
        local q = quedas[1]
        local nomeQ = (Din and Din.NomeItem(q.id)) or ("item " .. q.id)
        -- Saiu da alta mas ainda acima do normal: diz isso com todas as letras (ainda vale vender).
        local acima = q.base and q.base > 0 and math.floor((q.preco / q.base - 1) * 100 + 0.5) or 0
        local detalhe = "Foi de " .. moedas(q.antes) .. " para " .. moedas(q.preco)
            .. (acima >= 3 and ", mas ainda está acima do normal. Se quiser vender, é melhor não esperar." or ". Voltou ao preço de sempre.")
        return mostrarAviso(q.id, false, nomeQ .. (R.NoPlural(nomeQ) and " caíram de preço" or " caiu de preço"),
            detalhe .. R.MarcaProfissao(q.id) .. (#quedas > 1 and (" Mais " .. (#quedas - 1) .. (#quedas == 2 and " material seu também caiu." or " materiais seus também caíram.")) or ""),
            "de " .. moedas(q.antes) .. " para " .. moedas(q.preco))
    end
    local x = novos[1]
    -- Caiu um e subiu outro na mesma leitura: a janela mostra a alta, mas a queda fica anotada nos Avisos.
    for _, q in ipairs(quedas) do
        local nq = (Din and Din.NomeItem(q.id)) or ("item " .. q.id)
        R.AnotarAviso(nq .. (R.NoPlural(nq) and " caíram de preço, de " or " caiu de preço, de ") .. moedas(q.antes) .. " para " .. moedas(q.preco), false)
    end
    local nome = (Din and Din.NomeItem(x.id)) or ("item " .. x.id)
    return mostrarAviso(x.id, true, nome .. (R.NoPlural(nome) and " subiram de preço" or " subiu de preço"),
        "É uma boa hora para vender. Agora custa " .. moedas(x.preco) .. ", e o normal é " .. moedas(x.base) .. "."
            .. R.MarcaProfissao(x.id) .. (#novos > 1 and (" Mais " .. (#novos - 1) .. (#novos == 2 and " material seu também subiu." or " materiais seus também subiram.")) or ""),
        "para " .. moedas(x.preco) .. " (normal " .. moedas(x.base) .. ")")
end

------------------------------------------------------------------------
-- Mercado de Acoes: o que comprar barato agora, quanto, e por quanto anunciar depois (a conta e de Din.Acao).
-- Mostrou a sugestao, guarda o combinado: comprou, o Guia passa a dizer "anuncie por X" e a aba Vender usa esse preco.
-- MagoGuiaDB.acoes = { alvo = { [id] = { pague, venda, t, tinha } }, avisado = { [id] = hora } }
------------------------------------------------------------------------
local ACAO_VALE = 3 * 86400       -- depois de 3 dias sem vender, larga o combinado: vende pelo preco do dia
local ACAO_REPETE = 12 * 3600     -- o mesmo item nao avisa de novo antes disso
local ACAO_COMPRAS, ACAO_LINHAS = 10, 12      -- as dez melhores, em ordem (pedido do Davi)
R.ACAO_LARGO = 600
local janelaAcao

local function acoesDB()
    MagoGuiaDB = MagoGuiaDB or {}
    local a = MagoGuiaDB.acoes
    if type(a) ~= "table" or type(a.alvo) ~= "table" then a = { alvo = {}, avisado = {} }; MagoGuiaDB.acoes = a end
    return a
end
local function horaS() return (GetServerTime and GetServerTime()) or 0 end

-- Preco de venda combinado de um item que a pessoa comprou (nil se nao comprou).
function R.AlvoAcao(id)
    if ns.Ligado and not ns.Ligado("acoes") then return nil end
    local x = id and acoesDB().alvo[id]
    if x and horaS() - x.t < ACAO_VALE and R.Tenho(id) > x.tinha then return x.venda end
end

-- O que fazer agora: primeiro anunciar o que ja comprou, depois as compras que cabem no bolso.
function R.ListaAcoes()
    local Din = ns.Dinheiro
    local a, lista, agora = acoesDB(), {}, horaS()
    for id, x in pairs(a.alvo) do
        local tem = R.Tenho(id) - x.tinha
        if agora - x.t >= ACAO_VALE then a.alvo[id] = nil
        elseif tem > 0 then
            lista[#lista + 1] = { id = id, vender = true, qtd = tem, venda = x.venda, recebe = math.floor(x.venda * tem * 0.95) }
        end
    end
    table.sort(lista, function(x, y) if x.recebe ~= y.recebe then return x.recebe > y.recebe end return x.id < y.id end)
    local compras, ouro = {}, 0
    if Din and Din.Acoes then compras, ouro = Din.Acoes() end
    local n = 0
    for _, e in ipairs(compras) do
        if n >= ACAO_COMPRAS or #lista >= ACAO_LINHAS then break end
        -- Ja subiu (visto agora no Leilao ou por um amigo): passou a hora. E quem ja comprou nao compra mais.
        local atual = R.PrecoNovo(e.id, e.pague)
        if atual and atual <= e.pague and not R.AlvoAcao(e.id) then n = n + 1; lista[#lista + 1] = e end
    end
    return lista, ouro
end

-- As melhores da Revenda que da para comprar agora (verdes e que cabem no bolso), no formato das linhas desta janela.
function R.MelhoresRevendas(n)
    local Din = ns.Dinheiro
    local ok, todas = pcall(function() return Din.Revendas() end)
    local lista = {}
    for _, e in ipairs(ok and type(todas) == "table" and todas or {}) do
        if #lista >= n then break end
        if e.estado == "compre" and (e.ate or 0) >= 1 and e.sobra and e.lucro then
            lista[#lista + 1] = { id = e.id, revenda = true, pague = e.custo, venda = e.venda, sobra = e.sobra, sobraCada = e.sobra, lucro = e.lucro, saida = e.saida, saidaCerta = e.saidaCerta }
        end
    end
    return lista
end

-- A pessoa viu a sugestao: vale o combinado.
local function combinar(lista)
    local a = acoesDB()
    for _, e in ipairs(lista) do
        if not e.vender and not e.revenda then a.alvo[e.id] = { pague = e.pague, venda = e.venda, t = horaS(), tinha = R.Tenho(e.id) } end
    end
end
R.Combinar = combinar

-- As duas frases da linha.
function R.FraseAcao(e)
    local Din = ns.Dinheiro
    local nome = (Din and Din.NomeItem and Din.NomeItem(e.id)) or ("item " .. tostring(e.id))
    if e.vender then
        return "Anuncie " .. e.qtd .. "x " .. nome,
            "Por " .. moedas(e.venda) .. (e.qtd > 1 and " cada" or "") .. ". Você recebe |cff9fd67f" .. moedas(e.recebe) .. "|r, já sem a taxa."
    end
    if e.revenda then
        return "Compre " .. nome .. " no comerciante",
            "Custa " .. moedas(e.pague) .. " cada. Anuncie por " .. moedas(e.venda) .. ". Sobram |cff9fd67f" .. moedas(e.sobraCada or e.sobra) .. "|r em cada um."
    end
    -- O Guia diz o que comprar, nao quanto (Pablo, 20/12).
    return "Compre " .. nome,
        "Pague até " .. moedas(e.pague) .. " cada e anuncie por " .. moedas(e.venda) .. ". Sobram |cff9fd67f" .. moedas(e.sobraCada or e.sobra) .. "|r em cada um."
end

-- "Saem 40 por dia, 12 na frente": verde se a fila acaba em um dia, laranja se demora mais.
function R.TextoSaida(e)
    if e.vender or not e.saida then return "" end
    local s = "Saem " .. e.saida .. " por dia"
    if e.frente then s = s .. ", " .. (e.frente <= e.saida and "|cff9fd67f" or "|cffffa54f") .. e.frente .. " na frente|r" end
    return s
end
function R.ExplicaSaida(e)
    if e.vender or not e.saida then return nil end
    local t = { "Saem uns " .. e.saida .. " por dia no seu Leilão"
        .. ((e.saidaCerta and e.saidaCerta < e.saida) and (" (" .. e.saidaCerta .. " com certeza, o resto é venda provável).") or ".") }
    if e.frente == 0 then t[2] = "Ninguém anuncia mais barato que o seu preço: o seu é o primeiro da fila."
    elseif e.frente then
        t[2] = e.frente .. " estão mais baratos que o seu preço e vendem antes."
        t[3] = e.frente <= e.saida and "Essa fila costuma acabar em um dia." or "Essa fila deve passar de um dia: compre menos ou espere."
    end
    return t
end

local function criarJanelaAcao()
    local E = ns.Janela and ns.Janela.estilo
    if not E then return nil end
    local f = CreateFrame("Button", "GuiaForeverAcoes", UIParent)
    if ns.Janela and ns.Janela.FecharNoEsc then ns.Janela.FecharNoEsc("GuiaForeverAcoes") end
    f:SetSize(R.ACAO_LARGO, 66)
    f:SetPoint("TOP", UIParent, "TOP", 0, -212)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self.arrastou = GetTime and GetTime() or 0
        if ns.Janela.GuardarLugar then ns.Janela.GuardarLugar(self, "acoes") end
    end)
    if ns.Janela.LugarGuardado then ns.Janela.LugarGuardado(f, "acoes") end
    local fundo = f:CreateTexture(nil, "BACKGROUND")
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    E.moldura(f, 0.4, 0.8, 1, 1)
    f.icone = f:CreateTexture(nil, "ARTWORK")
    f.icone:SetSize(34, 34)
    f.icone:SetPoint("TOPLEFT", 10, -10)
    f.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.titulo = E.texto(f, "GameFontNormal", 470, 0.4, 0.8, 1)
    f.titulo:SetPoint("TOPLEFT", f, "TOPLEFT", 54, -8)
    f.texto = E.texto(f, "GameFontHighlightSmall", 470)
    f.texto:SetPoint("TOPLEFT", f.titulo, "BOTTOMLEFT", 0, -3)
    f.conselho = E.texto(f, "GameFontHighlightSmall", 470)
    f.conselho:SetPoint("TOPLEFT", f.texto, "BOTTOMLEFT", 0, -3)
    -- Uma linha por item: icone, o que fazer e quanto sobra. Com o Leilao aberto, clicar abre o item la.
    f.linhas = {}
    for k = 1, ACAO_LINHAS do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(R.ACAO_LARGO - 20, 34)
        b.icone = b:CreateTexture(nil, "ARTWORK")
        b.icone:SetSize(28, 28)
        b.icone:SetPoint("LEFT", 3, 0)
        b.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.oque = E.texto(b, "GameFontHighlight", 400)
        b.oque:SetPoint("TOPLEFT", 38, -3)
        b.oque:SetWordWrap(false)
        b.conta = E.texto(b, "GameFontHighlightSmall", 340)
        b.conta:SetPoint("TOPLEFT", b.oque, "BOTTOMLEFT", 0, -2)
        b.conta:SetWordWrap(false)
        b.lucro = E.texto(b, "GameFontNormal", 56, 0.62, 0.84, 0.5)      -- lucro em %, para comparar com a Revenda (pedido do Davi)
        b.lucro:SetPoint("TOPRIGHT", -2, -3)
        b.lucro:SetJustifyH("RIGHT")
        b.saida = E.texto(b, "GameFontHighlightSmall", 190)      -- quantos saem e quantos vendem antes (pedido do Davi)
        b.saida:SetPoint("BOTTOMRIGHT", -2, 4)
        b.saida:SetJustifyH("RIGHT"); b.saida:SetWordWrap(false)
        b:SetScript("OnEnter", function(self)
            local e = self.acao
            local s = e and R.ExplicaSaida(e)
            if not (s and GameTooltip) then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Vende rápido?", 1, 0.82, 0.35)
            for _, t in ipairs(s) do GameTooltip:AddLine(t, 1, 1, 1, true) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        b:SetScript("OnClick", function(self)
            local L, Din = ns.Leilao, ns.Dinheiro
            local e = self.acao
            local abrir = e and L and L.CliqueNoLeilao and L.CliqueNoLeilao(Din and Din.NomeItem(e.id), e.id, e.pague or e.venda)
            if abrir then abrir() elseif ns.Dizer then ns.Dizer("Abra o Leilão e clique de novo: eu mostro o item lá.") end
        end)
        b:Hide()
        f.linhas[k] = b
    end
    f.hist = E.texto(f, "GameFontHighlightSmall", 530)
    f.hist:SetSpacing(3)
    f.fechar = E.texto(f, "GameFontDisableSmall", 530)
    f.fechar:SetText("Clique aqui para fechar.")
    -- lista: as linhas de agora. Depois posiciona tudo de cima para baixo, pela altura de cada texto.
    f.Linhas = function(lista)
        for k, b in ipairs(f.linhas) do
            local e = lista and lista[k]
            b.acao = e
            b:SetShown(e and true or false)
            if e then
                local okI, icone = pcall(C_Item.GetItemIconByID, e.id)
                b.icone:SetTexture(okI and icone or 134400)
                local oque, conta = R.FraseAcao(e)
                b.oque:SetText(oque); b.conta:SetText(conta); b.lucro:SetText(e.lucro and ("+" .. e.lucro .. "%") or "")
                b.saida:SetText(R.TextoSaida(e))
            end
        end
    end
    f.Ajustar = function()
        local function alt(fs) local a = fs:GetStringHeight(); return type(a) == "number" and a or 12 end
        local y = math.max(50, 8 + alt(f.titulo) + 3 + alt(f.texto) + 3 + alt(f.conselho) + 6)
        for _, b in ipairs(f.linhas) do
            if b.acao then b:ClearAllPoints(); b:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -y); y = y + 36 end
        end
        if f.pedido then f.hist:ClearAllPoints(); f.hist:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -(y + 8)); y = y + 8 + alt(f.hist) end
        f.fechar:ClearAllPoints()
        f.fechar:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -(y + 6))
        f:SetHeight(y + 6 + alt(f.fechar) + 9)
    end
    -- pedido = a pessoa abriu: mostra tambem os ultimos avisos e fica ate clicar. Sozinha: so a sugestao, por 15 s.
    f.pedido, f.vez, f.arrastou = false, 0, false
    f.Abrir = function(pedido, lista)
        f.pedido = pedido or (f:IsShown() and f.pedido) or false
        f.vez = f.vez + 1
        f.Linhas(lista)
        if f.pedido then f.hist:SetText(R.TextoAvisos()); f.hist:Show() else f.hist:Hide() end
        pcall(f.Ajustar)
        f:Show()
        if not f.pedido and C_Timer then
            local vez = f.vez
            C_Timer.After(AVISO_TEMPO, function() if f.vez == vez then f:Hide() end end)
        end
    end
    f:SetScript("OnClick", function(self)
        if self.arrastou and GetTime and GetTime() - self.arrastou < 0.3 then return end   -- soltar depois de arrastar nao fecha
        self:Hide()
    end)
    f:Hide()
    return f
end

-- Mostra a janela do Mercado de Acoes. forcar = pedido da pessoa: mostra sempre e fica ate clicar.
-- Sozinha: so quando aparece algo novo para comprar ou para anunciar (cada item, uma vez a cada 12 horas).
function R.MostrarAcao(forcar)
    local Din = ns.Dinheiro
    local lista, ouro = R.ListaAcoes()
    local a, agora, novo = acoesDB(), horaS(), nil
    for _, e in ipairs(lista) do
        local k = (e.vender and "v" or "c") .. e.id
        if not novo and agora - (a.avisado[k] or -ACAO_REPETE) >= ACAO_REPETE then novo = e end
    end
    if not forcar and not novo then
        -- Janela aberta pela pessoa: acompanha os precos novos. Monta tudo de novo, igual ao abrir: so trocar as
        -- linhas apagava as tres melhores da Revenda quando nao ha compra boa no Leilao (prints do Davi, 17/12).
        if janelaAcao and janelaAcao:IsShown() and janelaAcao.pedido then R.MostrarAcao(true) end
        return false
    end
    janelaAcao = janelaAcao or criarJanelaAcao()
    if not janelaAcao then return false end
    local f = janelaAcao
    f.icone:SetTexture("Interface\\Icons\\INV_Ingot_03")
    f.titulo:SetText("Mercado de Ações")
    local pedida = forcar or (f:IsShown() and f.pedido)
    if not pedida then lista = { novo } end
    -- Se a Revenda rende mais, ela entra na conversa; sem compra boa, as tres melhores dela viram as linhas (ideia do Davi).
    local revendas, melhor = pedida and R.MelhoresRevendas(3) or {}, nil
    for _, e in ipairs(lista) do if not e.vender and (not melhor or e.lucro > melhor) then melhor = e.lucro end end
    if #lista > 0 then
        local rev = revendas[1]
        f.texto:SetText("Você tem " .. moedas(ouro or 0) .. ". A melhor vem primeiro.")
        f.conselho:SetText("O preço costuma voltar no mesmo dia, mas nem sempre. Se no Leilão estiver mais caro do que eu digo, não compre."
            .. ((rev and (not melhor or rev.lucro > melhor)) and ("\n|cffffd870A Revenda rende mais agora: " .. (Din.NomeItem(rev.id) or "um item") .. ", +" .. rev.lucro .. "%.|r") or ""))
    else
        local dias, pronto = 0, false
        for _, g in pairs((Din and Din.Giros and Din.Giros()) or {}) do
            if (g.dias or 0) > dias then dias = g.dias end
            if g.menorDia then pronto = true end
        end
        if dias < 5 then
            f.texto:SetText("Ainda estou juntando preços: já tenho " .. dias .. " de 5 dias de Leilão.")
            f.conselho:SetText("Depois eu digo o que comprar, quanto e por quanto vender.")
        elseif not pronto then
            f.texto:SetText("Faltam os preços novos.")
            f.conselho:SetText("Eles chegam de hora em hora. Dê /reload daqui a pouco.")
        elseif #revendas > 0 then
            f.texto:SetText("Nenhuma compra boa no Leilão agora: eu só mostro lucro de 30% ou mais.")
            f.conselho:SetText("Enquanto isso, a Revenda rende. As melhores dela:")
            lista = revendas
        else
            f.texto:SetText("Nada vale a pena comprar agora com o dinheiro que você tem.")
            f.conselho:SetText("Os preços mudam de hora em hora. Eu aviso quando aparecer algo bom.")
        end
    end
    combinar(lista)
    for _, e in ipairs(lista) do
        local k = (e.vender and "v" or "c") .. e.id
        if not forcar and e == novo then R.AnotarAviso((R.FraseAcao(e)), e.vender) end
        if not e.revenda then a.avisado[k] = agora end
    end
    for k, q in pairs(a.avisado) do if agora - q > 2 * 86400 then a.avisado[k] = nil end end
    f.Abrir(forcar, lista)
    if not forcar and PlaySound and (not ns.Ligado or ns.Ligado("alta_som")) then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12867) end
    return true
end

function R.EsconderAcao() if janelaAcao then janelaAcao:Hide() end end
-- /guia acoes: abre; de novo, fecha.
-- Desligado nas opcoes: abre do mesmo jeito, dizendo como ligar, com os ultimos avisos de preco.
function R.AlternarAcao()
    if janelaAcao and janelaAcao:IsShown() then janelaAcao:Hide(); return end
    if ns.Ligado and not ns.Ligado("acoes") then
        janelaAcao = janelaAcao or criarJanelaAcao()
        if not janelaAcao then return false end
        janelaAcao.icone:SetTexture("Interface\\Icons\\INV_Ingot_03")
        janelaAcao.titulo:SetText("Mercado de Ações desligado")
        janelaAcao.texto:SetText("Clique na engrenagem da caixinha e ligue no grupo Avisos.")
        janelaAcao.conselho:SetText("Eu digo o que comprar barato, quanto, e por quanto vender.")
        janelaAcao.Abrir(true)
        return true
    end
    return R.MostrarAcao(true)
end

------------------------------------------------------------------------
-- Precos do Leilao (moeda na janela do Guia) e a lista Revenda (pergaminho).
-- Preco de cada item: o que voce viu agora no Leilao, o de um amigo com o Guia (mais novo que o robo)
-- ou o do robo (foto da Blizzard). Mostra de onde veio e ha quanto tempo.
------------------------------------------------------------------------
local JP_LARG, JP_ALT, JP_LINHAS, JP_ALT_LINHA = 520, 470, 15, 22
local CLASSE_RECEITA = 9
local jp, jpAba, jpLinhas, jpBusca, jpTitulo, jpInfo, jpAbas = nil, "pesquisa", {}, nil, nil, nil, {}
local jpRolagem, jpLista = 0, {}
local jpCategoria, jpSub = nil, nil
-- Ordem da lista (clique no topo da coluna, igual ao Leilao): col = "nome", "preco" ou "nivel".
local jpOrdem = { col = nil, desc = false, profVez = 0 }
local jpCab = {}
local nomesPedidos = {}
local nomesGuardados = {}  -- id -> nome (uma vez achado, nao some mais: a lista nao fica pulando)
local cacheItens = nil   -- { {id, tipo, subtipo, icone, classe, sub}, ... }
local lendoReceitas = false   -- ainda falta o jogo mostrar o nivel de alguma receita
local cacheReceita = {}  -- id -> { conhecida, nivel } (limpo a cada vez que a janela abre)

local function infoInstant(id)
    if not (C_Item and C_Item.GetItemInfoInstant) then return nil end
    local ok, _, tipo, subtipo, _, icone, classe, sub = pcall(C_Item.GetItemInfoInstant, id)
    if ok and tipo then return tipo, subtipo, icone, classe, sub end
end

-- Nomes ja achados ficam guardados entre as sessoes (so pede ao jogo uma vez).
local function guardados()
    MagoGuiaDB = MagoGuiaDB or {}
    local idioma = (GetLocale and GetLocale()) or "?"
    local g = MagoGuiaDB.nomesItens
    if type(g) ~= "table" or g.idioma ~= idioma then g = { idioma = idioma, n = {} }; MagoGuiaDB.nomesItens = g end
    return g.n
end

local function nomeDe(id, semPedir)
    if nomesGuardados[id] then return nomesGuardados[id] end
    local salvo = guardados()[id]
    if salvo then nomesGuardados[id] = salvo; return salvo end
    local function guardar(n) nomesGuardados[id] = n; guardados()[id] = n; return n end
    if C_Item and C_Item.GetItemNameByID then
        local ok, n = pcall(C_Item.GetItemNameByID, id)
        if ok and type(n) == "string" and n ~= "" then return guardar(n) end
    end
    local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if info then
        local ok, n = pcall(info, id)
        if ok and type(n) == "string" and n ~= "" then return guardar(n) end
    end
    if not semPedir and not nomesPedidos[id] and C_Item and C_Item.RequestLoadItemDataByID then
        nomesPedidos[id] = true
        pcall(C_Item.RequestLoadItemDataByID, id)
    end
    return nil
end

R.NomeDe = nomeDe   -- a janela nova (Visual.lua) usa os mesmos nomes guardados

local function haQuantoTexto(seg)
    seg = math.max(0, seg or 0)
    if seg < 90 then return "agora" end
    if seg < 3600 then return "há " .. math.floor(seg / 60) .. " min" end
    local h, m = math.floor(seg / 3600), math.floor(seg % 3600 / 60)      -- 1 h 35 min nao vira "2 h"
    return "há " .. h .. " h" .. (h < 6 and m > 0 and (" " .. m .. " min") or "")
end

-- Preco (bruto, por unidade) e de onde veio: (preco, texto da fonte).
function R.PrecoComFonte(id)
    local Din, L = ns.Dinheiro, ns.Leilao
    local agoraS = GetServerTime and GetServerTime() or 0
    local agora = L and L.Agora and L.Agora(id)
    if agora and L.AmigoMaisNovo and L.AmigoMaisNovo(id) then agora = nil end   -- o mais novo ganha
    if agora then
        local _, t, de = nil, nil, nil
        if L.DoGrupo then _, t, de = L.DoGrupo(id) end
        local idade = t and de == "você" and agoraS - t or 0
        return agora, idade < 90 and "você, agora" or (haQuantoTexto(idade) .. " (você)"), "voce"
    end
    local tab = Din and Din.PrecosProprios and Din.PrecosProprios()
    local x = tab and tab[id]
    local P = _G.MagoGuiaPrecos
    local tRobo = type(P) == "table" and P.tempo or 0
    if L and L.DoGrupo then
        local gp, gt, gde = L.DoGrupo(id)
        if gp and gt and (not x or gt > tRobo) then return gp, haQuantoTexto(agoraS - gt) .. " (" .. (gde or "amigo") .. ")" end
    end
    if x then return x[1], "robô, " .. haQuantoTexto(agoraS - tRobo), "robo", x[2] end
end

-- Linha da janela de precos: (preco, texto da direita, apagado).
-- Preco do robo nao repete a idade em cada linha (fica no rodape). Visto agora por voce: bolinha verde.
-- Poucos anuncios (menos de 3) e mais de 20 vezes o que o NPC paga: preco fora do normal, linha apagada.
local VERDE_BOLA = "|TInterface\\COMMON\\Indicator-Green:12:12|t"   -- bolinha verde (o texto do jogo nao tem o caractere)
function R.LinhaPreco(id)
    local preco, fonte, tipo, anuncios = R.PrecoComFonte(id)
    if not preco then return nil, "" end
    if tipo == "voce" then return preco, VERDE_BOLA .. " " .. (fonte == "você, agora" and "agora" or fonte:gsub(" %(você%)$", "")) end
    if tipo ~= "robo" then return preco, fonte or "" end
    if anuncios and anuncios < 3 then
        local npc = ns.Dinheiro and ns.Dinheiro.PrecoNPC and ns.Dinheiro.PrecoNPC(id)
        if npc and npc > 0 and preco > npc * 20 then
            return preco, (anuncios == 1 and "só 1 anúncio" or ("só " .. anuncios .. " anúncios")) .. ", fora do normal", true
        end
    end
    return preco, ""
end

-- Rodape da janela de precos: "atualizado ha X min" conta do ultimo de nos que viu o Leilao, nao do robo (pedido do Davi).
function R.IdadePrecos()
    local L, P = ns.Leilao, _G.MagoGuiaPrecos
    local agoraS = GetServerTime and GetServerTime() or 0
    local tRobo = type(P) == "table" and tonumber(P.tempo) or nil
    local t, de
    if L and L.GrupoMaisNovo then t, de = L.GrupoMaisNovo() end
    if t and (not tRobo or t > tRobo) then
        return "Atualizado " .. haQuantoTexto(agoraS - t) .. ", " .. (de == "você" and "por você" or "por " .. (de or "um amigo")) .. "."
            .. (tRobo and (" O que ninguém viu vem do robô, " .. haQuantoTexto(agoraS - tRobo) .. ".") or "")
    end
    return tRobo and ("Preços do robô, " .. haQuantoTexto(agoraS - tRobo) .. ".") or "Sem preços do robô ainda."
end

-- Todos os itens com preco (do robo e dos amigos), com tipo e subtipo do jogo.
local function itensComPreco()
    if cacheItens then return cacheItens end
    local Din, L = ns.Dinheiro, ns.Leilao
    local ids = {}
    local tab = Din and Din.PrecosProprios and Din.PrecosProprios()
    for id in pairs(tab or {}) do ids[id] = true end
    if L and L.IdsDoGrupo then for _, id in ipairs(L.IdsDoGrupo()) do ids[id] = true end end
    local t = {}
    for id in pairs(ids) do
        local tipo, subtipo, icone, classe, sub = infoInstant(id)
        if tipo then t[#t + 1] = { id = id, tipo = tipo, subtipo = subtipo or "", icone = icone, classe = classe, sub = sub } end
    end
    cacheItens = t
    return t
end
function R.EsquecerItensPreco() cacheItens, cacheReceita = nil, {} end

-- Pede o nome de todos os itens aos poucos (para a pesquisa achar tudo).
local carregando = false
local function carregarNomes()
    if carregando then return end
    carregando = true
    local lista, i = itensComPreco(), 1
    local function lote()
        if not (jp and jp:IsShown()) then carregando = false; return end
        -- Devagar (15 por meio segundo) para nao entupir o jogo: o resto do Guia tambem precisa de nomes.
        local pedidos = 0
        while i <= #lista and pedidos < 15 do
            local id = lista[i].id
            if not nomeDe(id, true) then nomeDe(id); pedidos = pedidos + 1 end
            i = i + 1
        end
        if i <= #lista then C_Timer.After(0.5, lote) else carregando = false end
    end
    lote()
end

-- Nivel de pericia que a dica da receita pede, ou nil enquanto o jogo nao mostrou essa linha.
local VEZES_RECEITA, passoReceita = 20, 0
local function nivelDaReceita(id, nomeProf)
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return 0 end
    local ok, d = pcall(C_TooltipInfo.GetItemByID, id)
    if not ok or type(d) ~= "table" or type(d.lines) ~= "table" or not nomeProf then return nil end
    for k, l in ipairs(d.lines) do
        local tx = l and l.leftText
        if type(tx) == "string" and tx:find(nomeProf, 1, true) then
            local n = tx:match("%((%d+)%)")
            if n then
                -- Logo abaixo, em vermelho, o que mais ela exige (ex.: "Requer Forja de Armas", uma reputacao).
                local p = d.lines[k + 1]
                local c, outro = p and p.leftColor, p and p.leftText
                local falta
                if type(c) == "table" and type(c.r) == "number" and type(outro) == "string" and outro ~= ""
                    and c.r > 0.9 and (c.g or 1) < 0.4 and (c.b or 1) < 0.4
                    and not (type(ITEM_SPELL_KNOWN) == "string" and outro:find(ITEM_SPELL_KNOWN, 1, true)) then falta = outro end
                return tonumber(n), falta
            end
        end
    end
end
R.NivelDaReceita = nivelDaReceita

-- Receitas das suas profissoes que voce ainda nao aprendeu: { item, nivel (pericia), pode (ja da para aprender) }.
-- Segundo valor: quantas o jogo ainda nao carregou (sem o nivel, o Guia nao diz que da para aprender).
local function receitasQueFaltam()
    local It = ns.Itens
    if not It or not It.MinhasProfs then return {} end
    local profs = It.MinhasProfs()
    local niveis = {}
    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local r = { pcall(GetProfessions) }
        if r[1] then
            for k = 2, 8 do
                if r[k] then
                    local ok, _, _, rank, _, _, _, linha = pcall(GetProfessionInfo, r[k])
                    if ok and linha then niveis[linha] = rank or 0 end
                end
            end
        end
    end
    local t, lendo, perguntas = {}, 0, 0
    passoReceita = passoReceita + 1
    for _, x in ipairs(itensComPreco()) do
        local linha = x.classe == CLASSE_RECEITA and It.ProfDaReceita and It.ProfDaReceita[x.sub]
        if linha and profs[linha] then
            local link = "item:" .. x.id
            local cr = cacheReceita[x.id]
            if not cr then cr = { vezes = 0, passo = -9 }; cacheReceita[x.id] = cr end
            -- A dica do jogo chega aos pedacos: so vale quando traz "Requer <profissao> (nivel)". Antes disso,
            -- pergunta de novo mais tarde (poucas por vez, para nao travar o jogo). Nunca guarda resposta vazia.
            if not cr.lida and cr.vezes < VEZES_RECEITA then
                if perguntas < 40 and passoReceita - cr.passo >= 2 then
                    perguntas = perguntas + 1
                    cr.vezes, cr.passo = cr.vezes + 1, passoReceita
                    local nivel, falta = nivelDaReceita(x.id, It.NomeProf and It.NomeProf[linha])
                    if nivel then
                        cr.lida, cr.nivel, cr.falta = true, nivel, falta
                        cr.conhecida = It.ReceitaConhecida and It.ReceitaConhecida(link) or false
                    end
                end
            end
            if cr.lida then
                if not cr.conhecida then
                    t[#t + 1] = { x = x, nivel = cr.nivel, pode = cr.nivel <= (niveis[linha] or 0) and not cr.falta, falta = cr.falta, prof = It.NomeProf and It.NomeProf[linha] }
                end
            elseif cr.vezes < VEZES_RECEITA then
                lendo = lendo + 1
            end
        end
    end
    table.sort(t, function(a, b) if a.nivel ~= b.nivel then return a.nivel < b.nivel end return a.x.id < b.x.id end)
    return t, lendo
end
R.ReceitasQueFaltam = receitasQueFaltam

R.REV_LARGO = 380      -- quanto a janela cresce na Revenda com todas as colunas (botao Ver colunas)
R.REV_CURTA = 60       -- quanto cresce na Revenda enxuta (Pablo, 19/12: "o design ta horrivel": item, o que fazer, Lucro/dia)
R.revColunas = false   -- as colunas do Davi (Sobra, A venda, Saem/dia, Fila, Lucro) ficam no botao e na dica do item
R.revPor = "sobra"     -- a Revenda abre pela Sobra de cada um, verdes em cima (Pablo, 20/12: o Lucro/dia saiu)
-- Lista Revenda: cada linha diz o que fazer. Sem aviso na tela: so aparece quando a pessoa abre.
function R.ListaRevenda()
    local Din, lista = ns.Dinheiro, {}
    for _, e in ipairs(Din and Din.Revendas and Din.Revendas(R.revPor, R.revMenor) or {}) do
        local _, _, icone = infoInstant(e.id)
        local l = { id = e.id, icone = icone, nome = nomeDe(e.id) or ("item " .. e.id), revenda = e.estado }
        if e.saida then l.saida, l.saidaCerta = e.saida, e.saidaCerta end
        l.anunciados = e.anunciados      -- quantos estao a venda agora (Davi, 17/12)
        l.fila = e.fila                  -- a venda dividido por saem por dia (Davi, 18/12)
        -- O que voce viu no Leilao aberto (ultimos 30 min) vale mais que a foto do robo (Davi, 18/12: "dizia 36, tinha muito mais").
        local LL = ns.Leilao
        local aVenda, pelomenos; if LL and LL.AVendaAgora then aVenda, pelomenos = LL.AVendaAgora(e.id) end
        if aVenda then
            l.anunciados, l.anuncVisto, l.anuncMais = aVenda, true, pelomenos
            if e.saida then l.fila = e.saida > 0 and math.floor(aVenda / e.saida * 10 + 0.5) / 10 or (aVenda > 0 and 999 or 0) end
        end
        l.loja = e.loja or "Comerciante"
        if e.estado == "compre" then
            l.cor = { 0.35, 0.9, 0.4 }
            if e.ate >= 1 then
                if e.pacote then
                    -- O comerciante mostra o preco do pacote (9c por 5): a linha fala do jeito que a pessoa ve na loja (Pablo, 17/12).
                    -- Curta para caber na coluna (Pablo, 17/12): o verde ja diz "compre" e a dica diz que a venda e por unidade.
                    -- O Guia diz o que comprar, nao quanto (Pablo, 20/12): quanto comprar e escolha da pessoa.
                    l.fonte = "Compre: pacote de " .. e.pacote .. " por " .. moedas(e.precoPacote) .. ", vende por " .. moedas(e.venda)
                else
                    l.fonte = "Compre por " .. moedas(e.custo) .. ", vende por " .. moedas(e.venda)
                end
                -- Os dois precos na linha: so com o normal, o Davi achou que o Guia estava atrasado (55 na linha, 99 no Leilao).
                if e.agora > e.venda then l.fonte = l.fonte .. " a " .. moedas(e.agora) end
                l.dica = "Compre no comerciante e anuncie no Leilão."
                if e.pacote then
                    l.dica = l.dica .. " O comerciante vende " .. e.pacote .. " por " .. moedas(e.precoPacote) .. ", então cada um sai a "
                        .. (e.precoPacote == e.custo * e.pacote and "" or "quase ") .. moedas(e.custo) .. ". A venda, a sobra e o lucro são por unidade."
                end
                if e.agora > e.venda then l.dica = l.dica .. " Agora está a " .. moedas(e.agora) .. ", mas o normal é " .. moedas(e.venda) .. ". A sobra conta com o normal, porque o preço pode cair." end
            else
                l.fonte = "Junte mais dinheiro antes"
                l.dica = "Dá lucro, mas custa " .. moedas(e.custo) .. " cada, muito para o que você tem agora."
            end
            l.preco, l.lucro = e.sobra, e.lucro
        elseif e.estado == "anuncie" then
            l.cor = { 1, 0.82, 0.25 }
            l.fonte = e.tem > 0 and ("Você tem " .. e.tem .. ": anuncie agora") or "Preço em alta. Não compre agora"
            l.dica = e.tem > 0 and "O preço subiu e deve cair. Venda o que você já tem, sem comprar mais."
                or "O preço subiu e deve cair antes de você vender."
            if e.tem > 0 then l.preco, l.lucro = e.sobra, e.lucro end
        elseif e.estado == "espere" and e.picoHoje then
            l.cor, l.apagado = { 0.6, 0.6, 0.6 }, true
            l.fonte = "Preço em alta. Não compre agora"
            l.dica = "O preço subiu e deve cair antes de você vender."
        elseif e.estado == "espere" then
            l.cor, l.apagado = { 0.6, 0.6, 0.6 }, true
            l.fonte = "Espere. Costuma vender a " .. moedas(e.normal)
            l.dica = "Hoje está a " .. moedas(e.agora) .. " no Leilão e não dá lucro."
        elseif e.estado == "semlucro" then
            l.cor, l.apagado = { 0.6, 0.6, 0.6 }, true
            l.fonte = "Não vale a pena agora"
            l.dica = "O preço do Leilão caiu. Volta a ficar verde quando der lucro de novo."
        else
            l.cor, l.apagado = { 0.6, 0.6, 0.6 }, true
            l.fonte = "Ainda medindo as vendas"
            l.dica = "O Guia precisa de 3 dias de vendas medidas para dizer se vale comprar."
        end
        l.sobra = l.preco
        -- Lista enxuta: a mesma ordem da linha, mais curta (cabe sem as colunas).
        if e.estado == "compre" and e.ate >= 1 then
            l.curta = (e.pacote and ("Pacote de " .. e.pacote .. " a " .. moedas(e.precoPacote))
                or ("Compre a " .. moedas(e.custo))) .. " · venda a " .. moedas(e.venda)
            l.acao = (e.pacote and ("Compre o pacote de " .. e.pacote .. " por " .. moedas(e.precoPacote))
                or ("Compre por " .. moedas(e.custo))) .. " no comerciante e anuncie no Leilão a " .. moedas(e.venda) .. " cada."
        end
        -- De quando e o preco: bolinha verde = visto por voce; na dica, quem viu e ha quanto tempo.
        local _, deQuando, tipo = R.PrecoComFonte(e.id)
        if tipo == "voce" then l.fonte = VERDE_BOLA .. " " .. l.fonte; if l.curta then l.curta = VERDE_BOLA .. " " .. l.curta end end
        if deQuando then l.dica = l.dica .. " Preço do Leilão: " .. deQuando .. "." end
        -- Quantos dias a fila leva para andar (Davi, 17/12): anunciados divididos pelos que saem por dia.
        if l.anunciados and l.saida and l.saida > 0 then
            local dias = l.anunciados / l.saida
            l.dica = (l.dica or "") .. " " .. l.anunciados .. " à venda agora, saem uns " .. l.saida .. " por dia"
                .. ((l.saidaCerta and l.saidaCerta < l.saida) and (" (" .. l.saidaCerta .. " com certeza)") or "") .. ": "
                .. (dias < 1 and "a fila anda em menos de um dia." or ("a fila leva uns " .. math.floor(dias + 0.5) .. (math.floor(dias + 0.5) == 1 and " dia" or " dias") .. " para andar."))
        end
        lista[#lista + 1] = l
    end
    if #lista == 0 then lista[1] = { titulo = "Nada do comerciante dá lucro agora.", fonte = "" } end
    return lista
end

-- Clique no topo da Revenda: ordena por sobra, saida ou lucro, do maior para o menor; de novo, inverte.
function R.ClicarRevenda(col)
    if (R.revPor or "sobra") == col then R.revMenor = not R.revMenor else R.revPor, R.revMenor = col, col == "fila" end
    jpRolagem = 0
    if R.PintarPrecos then R.PintarPrecos() end
end

-- Monta a lista da aba atual: cada linha { id, icone, nome, preco, fonte, cor, voltar/abrir }.
local function montarLista()
    local lista, rodape = {}, {}
    local function linhaItem(x, extra, corNome, nivel, prof)
        local preco, fonte, apagado = R.LinhaPreco(x.id)
        lista[#lista + 1] = { id = x.id, icone = x.icone, nome = nomeDe(x.id) or ("item " .. x.id), preco = preco,
            fonte = (extra and (extra .. "  ") or "") .. (fonte or ""), cor = apagado and { 0.5, 0.5, 0.5 } or corNome,
            apagado = apagado, nivel = nivel, prof = prof }
    end
    if jpAba == "pesquisa" then
        local busca = jpBusca and jpBusca:GetText()
        busca = (type(busca) == "string" and busca or ""):lower()
        if #busca < 2 then
            lista[1] = { titulo = "Digite pelo menos 2 letras do nome do item." }
            return lista
        end
        for _, x in ipairs(itensComPreco()) do
            local n = nomeDe(x.id, true)
            if n and n:lower():find(busca, 1, true) then linhaItem(x) end
        end
        table.sort(lista, function(a, b) return a.nome:lower() < b.nome:lower() end)
        if #lista == 0 then lista[1] = { titulo = carregando and "Procurando... (carregando os nomes)" or "Nenhum item com esse nome no Leilão." } end
    elseif jpAba == "revenda" then
        return R.ListaRevenda()
    elseif jpAba == "categoria" then
        local todos = itensComPreco()
        if not jpCategoria then
            local cont = {}
            for _, x in ipairs(todos) do cont[x.tipo] = (cont[x.tipo] or 0) + 1 end
            for tipo, n in pairs(cont) do lista[#lista + 1] = { abrir = tipo, nome = tipo, fonte = n .. " itens" } end
            table.sort(lista, function(a, b) return a.nome < b.nome end)
        elseif not jpSub then
            lista[1] = { voltar = true, nome = "‹ Voltar (" .. jpCategoria .. ")" }
            local cont = {}
            for _, x in ipairs(todos) do if x.tipo == jpCategoria then cont[x.subtipo] = (cont[x.subtipo] or 0) + 1 end end
            local subs = {}
            for sub, n in pairs(cont) do subs[#subs + 1] = { abrirSub = sub, nome = (sub ~= "" and sub or jpCategoria), fonte = n .. " itens" } end
            table.sort(subs, function(a, b) return a.nome < b.nome end)
            for _, l in ipairs(subs) do lista[#lista + 1] = l end
        else
            lista[1] = { voltar = true, nome = "‹ Voltar (" .. jpCategoria .. (jpSub ~= "" and (" > " .. jpSub) or "") .. ")" }
            local itens = {}
            for _, x in ipairs(todos) do if x.tipo == jpCategoria and x.subtipo == jpSub then itens[#itens + 1] = x end end
            local ini = #lista
            for _, x in ipairs(itens) do linhaItem(x) end
            local resto = {}
            for k = ini + 1, #lista do resto[#resto + 1] = lista[k] end
            table.sort(resto, function(a, b) return a.nome:lower() < b.nome:lower() end)
            for k, l in ipairs(resto) do lista[ini + k] = l end
        end
    else
        -- So o que ja da para aprender. O resto vira uma linha por profissao, no fim (pedido do Davi).
        local rs, lendo = receitasQueFaltam()
        lendoReceitas = lendo > 0
        local depois, profs = {}, {}
        for _, r in ipairs(rs) do
            if r.pode then
                linhaItem(r.x, (r.prof and (r.prof .. " ") or "") .. (r.nivel > 0 and ("nível " .. r.nivel) or ""), nil, r.nivel, r.prof)
            else
                local p = r.prof or "Profissão"
                if not depois[p] then depois[p] = { n = 0 }; profs[#profs + 1] = p end   -- rs ja vem do menor nivel
                depois[p].n = depois[p].n + 1
                if not r.falta then depois[p].nivel = depois[p].nivel or r.nivel end
            end
        end
        if #lista == 0 and lendo == 0 then
            lista[1] = { titulo = "Nenhuma para aprender agora.", fonte = "Veja também o instrutor." }
        end
        table.sort(profs)
        if lendo > 0 then rodape[1] = { titulo = "Lendo mais receitas..." } end
        for _, p in ipairs(profs) do
            rodape[#rodape + 1] = { titulo = p .. ": mais " .. depois[p].n .. " para depois", fonte = depois[p].nivel and ("a próxima no nível " .. depois[p].nivel) or "pedem algo além do nível" }
        end
    end
    -- Dois itens com o mesmo nome (versoes diferentes): mostra o nivel do item para diferenciar.
    local vezes = {}
    for _, l in ipairs(lista) do if l.id then vezes[l.nome] = (vezes[l.nome] or 0) + 1 end end
    for _, l in ipairs(lista) do
        if l.id and vezes[l.nome] > 1 then
            local nv = R.NivelDoItem(l.id)
            if nv then l.nome = l.nome .. "  |cff8a857c(nível " .. nv .. ")|r" end
        end
    end
    lista = R.Ordenar(lista, jpAba == "receitas")
    for _, l in ipairs(rodape) do lista[#lista + 1] = l end
    return lista
end
R.MontarLista = montarLista

function R.NivelDoItem(id)
    if C_Item and C_Item.GetDetailedItemLevelInfo then
        local ok, nv = pcall(C_Item.GetDetailedItemLevelInfo, id)
        if ok and type(nv) == "number" and nv > 0 then return nv end
    end
    local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if info then
        local ok, _, _, _, nv = pcall(info, id)
        if ok and type(nv) == "number" and nv > 0 then return nv end
    end
end

-- Ordena so as linhas de item (o "Voltar" e as pastas ficam como estao, no topo).
function R.Ordenar(lista, receitas)
    local fixas, itens = {}, {}
    for _, l in ipairs(lista) do if l.id then itens[#itens + 1] = l else fixas[#fixas + 1] = l end end
    if #itens < 2 then return lista end
    local col = jpOrdem.col or (receitas and "nivel" or "nome")
    local desc = jpOrdem.desc
    local function nome(l) return (l.nome or ""):lower() end
    local rank = {}
    if col == "nome" and receitas then
        -- Nome nas receitas: uma profissao de cada vez vem primeiro (a cada clique, a proxima).
        local profs, ja = {}, {}
        for _, l in ipairs(itens) do local p = l.prof or ""; if not ja[p] then ja[p] = true; profs[#profs + 1] = p end end
        table.sort(profs)
        local n = #profs
        for k, p in ipairs(profs) do rank[p] = (k - 1 - (jpOrdem.profVez % n)) % n end
    end
    table.sort(itens, function(a, b)
        if col == "preco" then
            local pa, pb = a.preco, b.preco
            if pa and not pb then return true end
            if pb and not pa then return false end
            if pa and pb and pa ~= pb then if desc then return pa > pb end return pa < pb end
        elseif col == "nivel" then
            local na, nb = a.nivel or 0, b.nivel or 0
            if na ~= nb then if desc then return na > nb end return na < nb end
        elseif col == "nome" and receitas then
            local ra, rb = rank[a.prof or ""] or 0, rank[b.prof or ""] or 0
            if ra ~= rb then return ra < rb end
        elseif col == "nome" and desc then
            if nome(a) ~= nome(b) then return nome(a) > nome(b) end
        end
        if nome(a) ~= nome(b) then return nome(a) < nome(b) end
        return a.id < b.id
    end)
    for _, l in ipairs(itens) do fixas[#fixas + 1] = l end
    return fixas
end

-- Clique no topo de uma coluna: mesma coluna inverte (no Nome das receitas, passa para a proxima profissao).
function R.ClicarColuna(col)
    local receitas = jpAba == "receitas"
    local atual = jpOrdem.col or (receitas and "nivel" or "nome")
    if col == atual then
        if col == "nome" and receitas then jpOrdem.profVez = jpOrdem.profVez + 1 else jpOrdem.desc = not jpOrdem.desc end
    else
        jpOrdem.col, jpOrdem.desc, jpOrdem.profVez = col, false, 0
    end
    jpRolagem = 0
    if R.PintarPrecos then R.PintarPrecos() end
end

local function pintar()
    if not jp then return end
    local C = ns.Caminho
    R.marcaPintada = C and C.LojaMarcada and C.LojaMarcada() or false
    jpLista = montarLista()
    local maxRol = math.max(0, #jpLista - JP_LINHAS)
    if jpRolagem > maxRol then jpRolagem = maxRol end
    for k = 1, JP_LINHAS do
        local b, l = jpLinhas[k], jpLista[k + jpRolagem]
        b.dado = l
        if not l then b:Hide() else
            b:Show()
            b.ic:SetShown(l.icone ~= nil)
            if l.icone then b.ic:SetTexture(l.icone) end
            b.nome:SetText(l.titulo or l.nome or "")
            local c = l.cor or ((l.abrir or l.abrirSub or l.voltar) and { 1, 0.82, 0.25 } or (l.titulo and { 0.7, 0.7, 0.7 }) or { 0.95, 0.95, 0.92 })
            b.nome:SetTextColor(c[1], c[2], c[3])
            b.preco:SetText(l.preco and moedas(l.preco) or "")
            if b.preco.SetAlpha then b.preco:SetAlpha(l.apagado and 0.45 or 1) end
            b.fonte:SetText((l.revenda and not R.revColunas and l.curta) or l.fonte or "")
            b.saida:SetText(l.revenda and l.saida and tostring(l.saida) or "")
            b.anunc:SetText(l.revenda and l.anunciados and ((l.anuncVisto and (VERDE_BOLA .. " ") or "") .. l.anunciados .. (l.anuncMais and "+" or "")) or "")
            b.fila:SetText(l.revenda and l.fila and (l.fila >= 999 and "parado" or (string.gsub(tostring(l.fila), "%.", ","))) or "")
            -- Davi (18/12): abaixo de 1 verde (procura alta); de 1 para cima laranja (vai competir com muitos).
            if l.fila and l.fila < 1 then b.fila:SetTextColor(0.35, 0.9, 0.4) elseif l.fila then b.fila:SetTextColor(1, 0.55, 0.2) end
            b.mapa:SetShown(l.revenda and true or false)
            if l.revenda then b.mapa:SetChecked(R.Marcado(l.id)) end
            b.lucro:SetText(l.revenda and l.lucro and (l.lucro .. "%") or "")
            local claro = l.apagado and 0.6 or 1
            b.saida:SetTextColor(claro, claro, claro); b.dia:SetTextColor(claro, claro, claro)
            -- Fila de mais de 3 dias para andar fica laranja (anunciados / saem por dia).
            local dias = l.anunciados and l.saida and l.saida > 0 and l.anunciados / l.saida
            b.anunc:SetTextColor(claro, claro, claro)      -- a cor agora fica na coluna Fila
        end
    end
    local L = ns.Leilao
    local aberto = L and L.LeilaoAberto and L.LeilaoAberto()
    if aberto and L.PesquisarIds then
        local ids = {}
        for k = 1, JP_LINHAS do local l = jpLista[k + jpRolagem]; if l and l.id then ids[#ids + 1] = l.id end end
        pcall(L.PesquisarIds, ids)
    end
    local P = _G.MagoGuiaPrecos
    local tRobo = type(P) == "table" and P.tempo
    jpInfo:SetText((carregando and "Carregando nomes...  " or "")
        .. R.IdadePrecos() .. "  " .. (aberto and (VERDE_BOLA .. " = visto por você.") or "Abra o Leilão para ver o de agora."))
    -- Revenda: sem as abas; no lugar delas, uma frase. O texto do meio ganha espaco.
    local revenda = jpAba == "revenda"
    jpTitulo:SetText(revenda and "REVENDA" or "PREÇOS DO LEILÃO")
    jp.frase:SetShown(revenda)
    -- Revenda enxuta (padrao): item, o que fazer e Lucro/dia. Com "Ver colunas": a tabela do Davi.
    local cheia = revenda and R.revColunas
    local larg = JP_LARG + (cheia and R.REV_LARGO or revenda and R.REV_CURTA or 0)
    jp:SetWidth(larg)
    for k = 1, JP_LINHAS do
        local b = jpLinhas[k]
        b.nome:SetWidth(cheia and 170 or revenda and 150 or 250)
        b.fonte:ClearAllPoints()
        b.fonte:SetPoint("LEFT", cheia and 202 or revenda and 180 or 282, 0)
        b:SetWidth(larg - 24)
        b.fonte:SetWidth(larg - 24 - (cheia and (202 + 378) or revenda and (180 + 104) or (282 + 96)))
        b.preco:ClearAllPoints()
        -- Enxuta: a Sobra no lugar do antigo Lucro/dia, antes do mapa.
        b.preco:SetPoint("RIGHT", cheia and -250 or (revenda and -26 or -2), 0)
        b.preco:SetWidth(cheia and 60 or (revenda and 76 or 90))
        b.dia:Hide()
        b.saida:SetShown(cheia); b.lucro:SetShown(cheia); b.anunc:SetShown(cheia); b.fila:SetShown(cheia)
        if not revenda then b.mapa:Hide() end
        local letra = _G[revenda and "GameFontHighlightSmall" or "GameFontDisableSmall"]
        if letra and b.fonte.SetFontObject then b.fonte:SetFontObject(letra) end
    end
    if jp.cartao then R.PintarCartao(revenda, larg) end
    if jp.botaoColunas then
        jp.botaoColunas:SetShown(revenda)
        jp.botaoColunas:SetText(R.revColunas and "Menos colunas" or "Ver colunas")
    end
    for nome, b in pairs(jpAbas) do
        b:SetShown(not revenda)
        if nome == jpAba then b:LockHighlight() else b:UnlockHighlight() end
    end
    local temRevenda = false
    if revenda then for _, l in ipairs(jpLista) do if l.lucro or l.saida then temRevenda = true; break end end end
    for col, h in pairs(R.revCab or {}) do
        h:SetShown(temRevenda and (R.revColunas or col == "sobra" or col == "mapa"))
        h.txt:SetText(h.rotulo)
        if col == (R.revPor or "sobra") then h.txt:SetTextColor(1, 1, 1) else h.txt:SetTextColor(1, 0.82, 0.25) end
    end
    jpBusca:SetShown(jpAba == "pesquisa")
    local receitas = jpAba == "receitas"
    local atual = jpOrdem.col or (receitas and "nivel" or "nome")
    local temItem = false
    for _, l in ipairs(jpLista) do if l.id then temItem = true; break end end
    for col, h in pairs(jpCab) do
        h:SetShown(temItem and not revenda and (col ~= "nivel" or receitas))
        local seta = ""
        if col == atual then
            if col == "nome" and receitas then seta = " (outra profissão)" else seta = jpOrdem.desc and " (maior)" or " (menor)" end
            if col == "nome" and not receitas then seta = jpOrdem.desc and " (Z-A)" or " (A-Z)" end
        end
        h.txt:SetText(h.rotulo .. seta)
        if col == atual then h.txt:SetTextColor(1, 1, 1) else h.txt:SetTextColor(1, 0.82, 0.25) end
    end
end
R.PintarPrecos = pintar

-- O melhor da Revenda agora: o verde que mais rende por dia, numa frase (Pablo, 19/12: "eu faco o que?").
function R.MelhorRevenda(lista)
    local melhor
    for _, l in ipairs(lista or {}) do
        -- O primeiro verde que cabe no bolso, na ordem da lista (Pablo, 20/12: o Lucro/dia saiu).
        if l.revenda == "compre" and l.acao and not melhor then melhor = l end
    end
    return melhor
end

function R.TextoCartao(l)
    if not l then return "Faça isto agora", "Nada do comerciante dá lucro agora. Volte mais tarde ou veja os amarelos abaixo." end
    return "Faça isto agora: " .. l.nome, l.acao .. " Sobram " .. moedas(l.preco or 0) .. " em cada um."
end

function R.PintarCartao(revenda, larg)
    local c = jp and jp.cartao
    if not c then return end
    c:SetShown(revenda)
    jp.frase:Hide()
    if not revenda then return end
    local l = R.MelhorRevenda(jpLista)
    c.dado = l
    local t, x = R.TextoCartao(l)
    c.titulo:SetText(t); c.texto:SetText(x)
    c.ic:SetShown(l and l.icone ~= nil or false)
    if l and l.icone then c.ic:SetTexture(l.icone) end
    c:SetWidth((larg or JP_LARG) - 24 - 104)
end

-- Clicar num item abre a tela de compra dele. So com o Leilao aberto; arrematar continua sendo o clique da pessoa la.
function R.CompraNoClique(l)
    local L = ns.Leilao
    return l and l.id and l.nome and L and L.PesquisarNoLeilao and L.LeilaoAberto and L.LeilaoAberto() or false
end

-- Caixinha do mapa na Revenda: marcado = o vendedor deste item e o escolhido agora.
function R.Marcado(id)
    local C = ns.Caminho
    return (id and C and C.LojaMarcada and C.LojaMarcada() == id) and true or false
end
-- Marcar: vale como o clique no item (marca o vendedor e tira a marca de outro). Desmarcar: apaga a marca.
function R.MarcarNoMapa(l, marcar)
    if marcar == R.Marcado(l.id) then return end
    return R.IrALoja(l)
end

-- Clique num item da Revenda: a linha do Guia leva ate o vendedor mais perto.
function R.IrALoja(l)
    local C = ns.Caminho
    local o, metros, apagou
    if C and C.IrALoja then o, metros, apagou = C.IrALoja(l.id) end
    if not ns.Dizer then return o end
    if apagou then ns.Dizer("Caminho apagado.")
    elseif not o then ns.Dizer("Não achei quem venda " .. (l.nome or "isso") .. " aqui por perto. Procure: " .. (l.loja or "Comerciante") .. ".")
    else
        local quem = C.NomeDe and C.NomeDe(o.npc)
        ns.Dizer((l.nome or "Item") .. ": " .. (quem and (quem .. " vende") or "o vendedor fica") .. ", a " .. (ns.EmMetros and ns.EmMetros(metros) or metros) .. " metros. "
            .. (ns.Ligado("estrada") and "Siga a linha." or "Para ver a linha, ligue o caminho nas opções."))
    end
    return o
end

local function criarJanelaPrecos()
    if jp then return jp end
    local f = CreateFrame("Frame", "GuiaForeverPrecos", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    jp = f
    f:SetSize(JP_LARG, JP_ALT)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    f:SetFrameStrata("HIGH")
    f:SetMovable(true); f:EnableMouse(true); f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    if ns.Janela and ns.Janela.Arrastavel then
        ns.Janela.Arrastavel(f, "precos")
        ns.Janela.LugarGuardado(f, "precos")
    end
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        f:SetBackdropColor(0.06, 0.06, 0.08, 0.95)
        f:SetBackdropBorderColor(0.85, 0.68, 0.3, 0.8)
    end
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "GuiaForeverPrecos") end
    if ns.Janela and ns.Janela.PorCima then ns.Janela.PorCima(f) end
    jpTitulo = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    jpTitulo:SetPoint("TOPLEFT", 12, -10)
    jpTitulo:SetText("PREÇOS DO LEILÃO")
    local fechar = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    fechar:SetSize(22, 22); fechar:SetPoint("TOPRIGHT", -3, -3)

    local abas = { { "pesquisa", "Pesquisa de Preço" }, { "categoria", "Preço por Item" }, { "receitas", "Receitas" } }
    local ant
    for _, a in ipairs(abas) do
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(140, 22)
        if ant then b:SetPoint("LEFT", ant, "RIGHT", 6, 0) else b:SetPoint("TOPLEFT", 12, -32) end
        b:SetText(a[2])
        b:SetScript("OnClick", function() R.AbrirPrecos(a[1]) end)
        jpAbas[a[1]] = b
        ant = b
    end

    f.frase = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.frase:SetPoint("TOPLEFT", 12, -34)
    f.frase:SetWidth(JP_LARG + R.REV_LARGO - 24); f.frase:SetJustifyH("LEFT")
    f.frase:SetText("Compre no comerciante e venda no Leilão. |cff59e666Verde|r: pode comprar. |cffffd140Amarelo|r: venda o que já tem.\nClique no item: eu mostro o caminho até o vendedor. Clique no topo da coluna para ordenar.")
    f.frase:Hide()

    -- Cartao "Faca isto agora" no topo da Revenda: o melhor do momento numa frase; clique leva ao vendedor.
    local c = CreateFrame("Button", nil, f)
    c:SetPoint("TOPLEFT", 12, -30); c:SetHeight(52); c:SetWidth(JP_LARG - 24 - 104)
    c.fundo = c:CreateTexture(nil, "BACKGROUND"); c.fundo:SetAllPoints(c); c.fundo:SetColorTexture(0.12, 0.35, 0.15, 0.45)
    c.borda = c:CreateTexture(nil, "BORDER"); c.borda:SetPoint("TOPLEFT"); c.borda:SetPoint("BOTTOMLEFT"); c.borda:SetWidth(3)
    c.borda:SetColorTexture(0.35, 0.9, 0.4, 0.9)
    local hlc = c:CreateTexture(nil, "HIGHLIGHT"); hlc:SetAllPoints(c); hlc:SetColorTexture(1, 0.82, 0.3, 0.08)
    c.ic = c:CreateTexture(nil, "ARTWORK"); c.ic:SetSize(34, 34); c.ic:SetPoint("LEFT", 10, 0)
    c.titulo = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c.titulo:SetPoint("TOPLEFT", 52, -6); c.titulo:SetPoint("RIGHT", -8, 0); c.titulo:SetJustifyH("LEFT")
    c.texto = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.texto:SetPoint("TOPLEFT", c.titulo, "BOTTOMLEFT", 0, -3); c.texto:SetPoint("RIGHT", -8, 0); c.texto:SetJustifyH("LEFT")
    c:SetScript("OnClick", function(self) if self.dado then R.IrALoja(self.dado) pintar() end end)
    c:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("O que mais rende por dia agora")
        GameTooltip:AddLine(self.dado and "Clique para ver o caminho até o vendedor." or "Quando algo der lucro, aparece aqui.", 0.3, 1, 0.3, true)
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    c:Hide()
    f.cartao = c

    -- Botao das colunas do Davi: a tabela inteira para quem quer comparar.
    local bc = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    bc:SetSize(98, 22); bc:SetPoint("TOPRIGHT", -12, -45)
    bc:SetText("Ver colunas")
    bc:SetScript("OnClick", function() R.revColunas = not R.revColunas; pintar() end)
    bc:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(R.revColunas and "Menos colunas" or "Ver colunas")
        GameTooltip:AddLine("Sobra, À venda, Saem/dia, Fila e Lucro em %. Os mesmos números aparecem ao passar o mouse no item.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    bc:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    bc:Hide()
    f.botaoColunas = bc

    jpBusca = CreateFrame("EditBox", "GuiaForeverPrecosBusca", f, "InputBoxTemplate")
    jpBusca:SetSize(JP_LARG - 40, 20)
    jpBusca:SetPoint("TOPLEFT", 20, -62)
    jpBusca:SetAutoFocus(false)
    jpBusca:SetScript("OnTextChanged", function() jpRolagem = 0; pintar() end)
    jpBusca:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    jpBusca:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

    -- Topo das colunas: clique para ordenar (igual ao Leilao).
    -- Item a esquerda, informacao no meio, preco encostado na borda direita.
    local colunas = { { "nome", "Item", 26, 250 }, { "nivel", "Nível", 282, 120 }, { "preco", "Preço", JP_LARG - 24 - 92, 90 } }
    for _, c in ipairs(colunas) do
        local h = CreateFrame("Button", nil, f)
        h:SetSize(c[4], 18)
        h:SetPoint("TOPLEFT", 12 + c[3], -88)
        h.txt = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        h.txt:SetAllPoints(h)
        h.txt:SetJustifyH(c[1] == "preco" and "RIGHT" or "LEFT")
        h.rotulo = c[2]
        local hl = h:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(h); hl:SetColorTexture(1, 0.82, 0.3, 0.1)
        h:SetScript("OnClick", function() R.ClicarColuna(c[1]) end)
        h:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("Clique para ordenar por " .. c[2]:lower())
            GameTooltip:AddLine(c[1] == "nome" and "Nas receitas: cada clique põe outra profissão primeiro." or "Clique de novo para inverter.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        h:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        jpCab[c[1]] = h
    end

    -- Topo das colunas da Revenda (ideia do Davi).
    R.revCab = {}
    -- A coluna Loja saiu (Davi, 17/12): a linha do Guia ja leva ate o vendedor. No lugar, a caixinha do mapa.
    for _, c in ipairs({ { "sobra", "Sobra", -250, 60, "Quanto sobra em cada um, já sem as taxas." },
        { "anunciados", "À venda", -192, 54, "Quantos estão anunciados no Leilão. Com a bolinha verde, é o que você viu no Leilão aberto nos últimos 30 minutos; sem ela, a última olhada do robô (até 1 hora). Com +, tem mais que isso." },
        { "fila", "Fila", -86, 50, "À venda dividido por Saem/dia. Verde, abaixo de 1: sai mais do que tem anunciado, a procura está alta. Laranja, de 1 para cima: seu anúncio vai competir com muitos outros. Parado: tem anunciado e nada saindo." },
        { "saida", "Saem/dia", -138, 54, "Quantos vendem por dia no Leilão: as vendas certas mais as prováveis. Anúncio que sumiu e pode só ter expirado não conta. A dica de cada item diz quanto é certo." },
        { "lucro", "Lucro", -36, 46, "Quanto sobra para cada 100 que você gasta, já sem as taxas." },
        { "mapa", "Mapa", -6, 32, "O item marcado tem o vendedor marcado no mapa e o caminho até ele. Só um por vez: marque outro e a marca muda; desmarque para apagar." } }) do
        local h = CreateFrame("Button", nil, f)
        h:SetSize(c[4], 18)
        h:SetPoint("TOPRIGHT", c[3], -88)
        h.txt = h:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        h.txt:SetAllPoints(h); h.txt:SetJustifyH(c[1] == "mapa" and "CENTER" or "RIGHT")
        h.rotulo = c[2]
        local hl = h:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(h); hl:SetColorTexture(1, 0.82, 0.3, 0.1)
        if c[1] ~= "mapa" then h:SetScript("OnClick", function() R.ClicarRevenda(c[1]) end) end
        h:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(c[2])
            GameTooltip:AddLine(c[5], 1, 1, 1, true)
            if c[1] ~= "mapa" then GameTooltip:AddLine("Clique para ordenar.", 0.3, 1, 0.3) end
            GameTooltip:Show()
        end)
        h:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        h:Hide()
        R.revCab[c[1]] = h
    end

    for k = 1, JP_LINHAS do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(JP_LARG - 24, JP_ALT_LINHA)
        b:SetPoint("TOPLEFT", 12, -108 - (k - 1) * JP_ALT_LINHA)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(b); hl:SetColorTexture(1, 0.82, 0.3, 0.08)
        b.ic = b:CreateTexture(nil, "ARTWORK")
        b.ic:SetSize(18, 18); b.ic:SetPoint("LEFT", 2, 0)
        b.nome = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.nome:SetPoint("LEFT", 26, 0); b.nome:SetWidth(250); b.nome:SetJustifyH("LEFT")
        if b.nome.SetWordWrap then b.nome:SetWordWrap(false) end
        b.preco = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.preco:SetPoint("RIGHT", -2, 0); b.preco:SetWidth(90); b.preco:SetJustifyH("RIGHT")
        b.saida = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.saida:SetPoint("RIGHT", -194, 0); b.saida:SetWidth(54); b.saida:SetJustifyH("RIGHT")
        -- Lucro/dia (Davi, 19/12): entre Saem/dia e Fila.
        b.dia = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.dia:SetPoint("RIGHT", -128, 0); b.dia:SetWidth(64); b.dia:SetJustifyH("RIGHT")
        b.anunc = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.anunc:SetPoint("RIGHT", -250, 0); b.anunc:SetWidth(54); b.anunc:SetJustifyH("RIGHT")
        b.fila = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.fila:SetPoint("RIGHT", -74, 0); b.fila:SetWidth(50); b.fila:SetJustifyH("RIGHT")      -- Davi (18/12): Sobra, A venda, Saem/dia, Fila, Lucro, Mapa
        b.lucro = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.lucro:SetPoint("RIGHT", -24, 0); b.lucro:SetWidth(46); b.lucro:SetJustifyH("RIGHT")
        b.lucro:SetTextColor(0.35, 0.9, 0.4)
        -- Caixinha do mapa (Davi): marcada = o vendedor deste item esta marcado no mapa. So uma por vez.
        b.mapa = CreateFrame("CheckButton", nil, b, "UICheckButtonTemplate")
        b.mapa:SetSize(20, 20); b.mapa:SetPoint("RIGHT", 0, 0)
        b.mapa:SetScript("OnClick", function(self)
            local l = b.dado
            if l and l.revenda then R.MarcarNoMapa(l, self:GetChecked() and true or false) end
            pintar()
        end)
        b.mapa:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(self:GetChecked() and "Marcado no mapa" or "Marcar no mapa", 1, 0.82, 0.35)
            GameTooltip:AddLine("Marca o vendedor mais perto no mapa e mostra o caminho. Só um item por vez.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b.mapa:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        b.fonte = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        b.fonte:SetPoint("LEFT", 282, 0); b.fonte:SetWidth(JP_LARG - 24 - 282 - 96); b.fonte:SetJustifyH("LEFT")
        if b.fonte.SetWordWrap then b.fonte:SetWordWrap(false) end
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetScript("OnClick", function(self, botao)
            local l = self.dado
            if not l then return end
            if l.revenda and botao ~= "RightButton" then R.IrALoja(l) pintar() return end      -- caminho ate quem vende (Davi e Pablo); a caixinha acompanha
            if l.abrir then jpCategoria, jpSub, jpRolagem = l.abrir, nil, 0; pintar()
            elseif l.abrirSub then jpSub, jpRolagem = l.abrirSub, 0; pintar()
            elseif l.voltar then
                if jpSub then jpSub = nil else jpCategoria = nil end
                jpRolagem = 0; pintar()
            elseif R.CompraNoClique(l) then ns.Leilao.PesquisarNoLeilao(l.nome, l.id, l.preco)     -- ideia do Davi: abre a compra no Leilao
            end
        end)
        b:SetScript("OnEnter", function(self)
            local l = self.dado
            if l and l.id and GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                pcall(GameTooltip.SetItemByID, GameTooltip, l.id)
                if l.revenda then
                    GameTooltip:AddLine("|cffd4aa55Guia Forever:|r " .. l.fonte, 1, 1, 1, true)
                    GameTooltip:AddLine(l.dica, 0.7, 0.7, 0.7, true)
                    -- Os numeros das colunas do Davi, para quem esta na Revenda enxuta.
                    local d = {}
                    if l.sobra then d[#d + 1] = "Sobra " .. moedas(l.sobra) end
                    if l.lucro then d[#d + 1] = "Lucro " .. l.lucro .. "%" end
                    if l.anunciados then d[#d + 1] = "À venda " .. l.anunciados end
                    if l.saida then d[#d + 1] = "Saem/dia " .. l.saida end
                    if l.fila then d[#d + 1] = "Fila " .. (l.fila >= 999 and "parado" or (string.gsub(tostring(l.fila), "%.", ","))) end
                    if #d > 0 then GameTooltip:AddLine(table.concat(d, "  ·  "), 1, 0.82, 0.25, true) end
                else
                    GameTooltip:AddLine("Preço: " .. (l.preco and moedas(l.preco) or "?") .. "  (" .. (l.fonte or "") .. ")", 1, 1, 1)
                end
                if l.revenda then GameTooltip:AddLine("Clique para ver o caminho até o vendedor mais perto.", 0.3, 1, 0.3, true) end
                if R.CompraNoClique(l) then GameTooltip:AddLine((l.revenda and "Botão direito" or "Clique") .. " para abrir a compra no Leilão.", 0.3, 1, 0.3, true) end
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        jpLinhas[k] = b
    end
    -- Pablo (18/12, print): os titulos da Revenda ficavam fora dos numeros ("LucroMapa" grudados, Fila deslocada).
    -- Cada titulo fica preso na coluna de numeros da primeira linha: a mesma borda direita, 22 acima (do meio da linha ao meio do titulo).
    local alvo = { sobra = "preco", anunciados = "anunc", saida = "saida", fila = "fila", lucro = "lucro", mapa = "mapa" }
    for col, h in pairs(R.revCab or {}) do
        local fs = jpLinhas[1] and jpLinhas[1][alvo[col]]
        if fs then
            h:ClearAllPoints()
            if col == "mapa" then h:SetPoint("CENTER", fs, "CENTER", 0, 22) else h:SetPoint("RIGHT", fs, "RIGHT", 0, 22) end
        end
    end
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, d)
        jpRolagem = math.max(0, jpRolagem - d * 3)
        pintar()
    end)
    jpInfo = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    jpInfo:SetPoint("BOTTOMLEFT", 12, 8)
    jpInfo:SetPoint("BOTTOMRIGHT", -12, 8)
    jpInfo:SetJustifyH("LEFT")

    -- Nomes chegando do servidor: repinta (no maximo 2 vezes por segundo).
    local pendente = false
    f:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    f:RegisterEvent("ITEM_DATA_LOAD_RESULT")
    -- Aprendeu uma receita ou subiu a pericia: a lista muda na hora.
    pcall(f.RegisterEvent, f, "NEW_RECIPE_LEARNED")
    pcall(f.RegisterEvent, f, "SKILL_LINES_CHANGED")
    -- Davi (18/12): pesquisou no Leilao e a Revenda seguia com o "A venda" velho. A resposta da pesquisa repinta.
    pcall(f.RegisterEvent, f, "COMMODITY_SEARCH_RESULTS_UPDATED")
    pcall(f.RegisterEvent, f, "COMMODITY_SEARCH_RESULTS_ADDED")
    f:SetScript("OnEvent", function(_, evento)
        if evento == "NEW_RECIPE_LEARNED" or evento == "SKILL_LINES_CHANGED" then cacheReceita = {} end
        if pendente or not f:IsShown() then return end
        pendente = true
        C_Timer.After(0.5, function() pendente = false; if f:IsShown() then pintar() end end)
    end)
    local passou, passouR = 0, 0
    f:SetScript("OnUpdate", function(_, dt)
        passou, passouR = passou + dt, passouR + dt
        if passouR >= 0.4 then
            passouR = 0
            if jpAba == "receitas" and lendoReceitas then pintar() end
        end
        if passou < 1.5 then return end
        passou = 0
        local L = ns.Leilao
        if L and L.LeilaoAberto and L.LeilaoAberto() then pintar()
        elseif jpAba == "revenda" then
            -- A marca do mapa mudou por fora (chegou no vendedor, escolheu outra coisa): a caixinha acompanha.
            local C = ns.Caminho
            local m = C and C.LojaMarcada and C.LojaMarcada() or false
            if m ~= R.marcaPintada then pintar() end
        end
    end)
    f:Hide()
    return f
end

-- qual: "pesquisa", "categoria", "receitas" ou "revenda".
function R.AbrirPrecos(qual)
    criarJanelaPrecos()
    if qual and qual ~= jpAba then jpRolagem = 0; jpOrdem.col, jpOrdem.desc, jpOrdem.profVez = nil, false, 0 end
    jpAba = qual or jpAba
    cacheItens, cacheReceita = nil, {}
    jp:Show()
    carregarNomes()
    pintar()
    if jpAba == "pesquisa" and jpBusca then jpBusca:SetFocus() end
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

------------------------------------------------------------------------
-- Barato ou caro? Na tela de compra do Leilao, ao lado do botao Voltar (ideia do Davi).
-- Material: compara com o preco do meio dos ultimos dias, que o robo mede. Receita e equipamento nao tem esse
-- preco: ai mostro so o menor e o maior ja vistos. So leio a tela do jogo: nao engancho nem mudo nada nela.
------------------------------------------------------------------------
do
    local VERDE, AMARELO, VERMELHO, NEUTRO = { 0.35, 1, 0.45 }, { 1, 0.82, 0.25 }, { 1, 0.4, 0.35 }, { 0.95, 0.95, 0.92 }
    local DIAS, PASSO = 3, 0.15

    -- Devolve (titulo, detalhe, cor) ou nil quando o Guia nao tem com o que comparar.
    function R.BaratoOuCaro(id, preco)
        local Din = ns.Dinheiro
        if not Din or not id or not preco or preco <= 0 then return nil end
        local g = Din.Giro and Din.Giro(id)
        if g and g.normal and g.normal > 0 and (g.dias or 0) >= DIAS then
            local detalhe = "Normal: " .. moedas(g.normal) .. ", nos últimos " .. g.dias .. " dias"
            local passo = math.max(PASSO, Din.DescontoExigido and Din.DescontoExigido(g.normal) or 0)
            local var = preco / g.normal - 1
            if var <= -passo then return "Barato: " .. math.floor(-var * 100 + 0.5) .. "% abaixo do normal", detalhe, VERDE end
            if var >= 1 then return string.format("Muito caro: %s vezes o normal", (string.format("%.1f", preco / g.normal):gsub("%.0$", ""):gsub("%.", ","))), detalhe, VERMELHO end
            if var >= passo then return "Caro: " .. math.floor(var * 100 + 0.5) .. "% acima do normal", detalhe, VERMELHO end
            return "Preço normal", detalhe, NEUTRO
        end
        local b = Din.BaseRecorde and Din.BaseRecorde(id)
        local menor, maior = b and b[1], b and b[2]
        if not menor or menor <= 0 or not maior or maior < menor * 1.1 then return nil end      -- quase nao mudou: nada a dizer
        local detalhe = "Já visto de " .. moedas(menor) .. " a " .. moedas(maior)
        if preco <= menor * 1.1 then return "Perto do menor preço já visto", detalhe, VERDE end
        if preco >= menor * 2 then return "Já esteve bem mais barato", detalhe, AMARELO end
        return "Dentro do que já foi visto", detalhe, NEUTRO
    end

    -- O item e o preco que estao na tela agora. Material: o preco por unidade da quantidade escolhida.
    -- Outros itens: o anuncio que a pessoa marcou, ou o mais barato da lista.
    local function naTela(tela, material)
        if material then
            local d = tela.BuyDisplay
            return d:GetItemID(), d.UnitPrice:GetAmount()
        end
        local k = tela.itemKey
        if type(k) ~= "table" or (k.itemSuffix or 0) ~= 0 then return nil end                    -- "do Macaco", "da Aguia": cada um tem seu preco
        local s = tela.ItemList and tela.ItemList.GetSelectedEntry and tela.ItemList:GetSelectedEntry()
        if s and s.buyoutAmount then return k.itemID, s.buyoutAmount end
        local menor
        for i = 1, math.min(C_AuctionHouse.GetNumItemSearchResults(k) or 0, 50) do
            local x = C_AuctionHouse.GetItemSearchResultInfo(k, i)
            local v = x and x.buyoutAmount
            if v and v > 0 and (not menor or v < menor) then menor = v end
        end
        return k.itemID, menor
    end

    local selos = {}
    local function pintarSelo(f)
        local ok, id, preco = pcall(naTela, f.tela, f.material)
        local titulo, detalhe, cor
        if ok and ns.Ligado("compra_aviso") and not (ns.Leilao and ns.Leilao.Neutro and ns.Leilao.Neutro()) then titulo, detalhe, cor = R.BaratoOuCaro(id, preco) end
        f.titulo:SetText(titulo or "")
        f.detalhe:SetText(detalhe or "")
        if cor then f.titulo:SetTextColor(cor[1], cor[2], cor[3]) end
    end

    function R.PorSelos()
        local ah = _G.AuctionHouseFrame
        local E = ns.Janela and ns.Janela.estilo
        if not ah or not E then return end
        for _, d in ipairs({ { "CommoditiesBuyFrame", true }, { "ItemBuyFrame", false } }) do
            local tela = ah[d[1]]
            if tela and tela.BackButton and not selos[d[1]] then
                local f = CreateFrame("Frame", nil, tela)
                f:SetSize(300, 26)
                f:SetPoint("LEFT", tela.BackButton, "RIGHT", 12, 0)
                f.tela, f.material = tela, d[2]
                f.titulo = E.texto(f, "GameFontNormal", 300)
                f.titulo:SetPoint("TOPLEFT", 0, 0)
                f.detalhe = E.texto(f, "GameFontDisableSmall", 300)
                f.detalhe:SetPoint("TOPLEFT", 0, -14)
                local passou = 1
                f:SetScript("OnUpdate", function(_, dt)
                    passou = passou + dt
                    if passou >= 0.3 then passou = 0; pintarSelo(f) end
                end)
                selos[d[1]] = f
            end
        end
        return selos
    end
    R.PintarSelo = pintarSelo
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "AUCTION_HOUSE_SHOW")
    ev:SetScript("OnEvent", function() pcall(R.PorSelos) end)
end
