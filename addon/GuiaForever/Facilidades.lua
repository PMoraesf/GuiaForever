-- Guia Forever: facilidades do dia a dia (lote 1 da 2.0).
-- Ouro dos outros personagens, conserto sozinho, saque rapido, nivel da zona no mapa, selo de missao nova do Forever,
-- missoes cinzas e bolsa cheia. Cada uma liga numa caixinha do grupo "Facilidades" (Opcoes.lua).
-- Ideias estudadas em planos/estudo/ (Forever Quest Tint, Reckless Abandon, Delete Cheapest Item, Leatrix Maps).
local ADDON, ns = ...

local F = {}
ns.Facil = F

local function V() return ns.Visual end
local function ligado(k) return not ns.Ligado or ns.Ligado(k) end
local function chama(f, ...) if type(f) ~= "function" then return nil end local r = { pcall(f, ...) } if not r[1] then return nil end return select(2, unpack(r)) end
local function secreto(v) return issecretvalue and issecretvalue(v) end
local function ouro(c, sinal)
    local v = V()
    if v and v.Ouro then return v.Ouro(c, sinal) end
    return GetCoinTextureString and GetCoinTextureString(c) or tostring(c)
end
local function hexDe(nome)
    local v = V()
    return (v and v.hex and v.cor[nome]) and v.hex(v.cor[nome]) or "|cffffffff"
end
local function dizer(t) if ns.Dizer then ns.Dizer(t) elseif print then print(t) end end

-- Botao no desenho novo: fundo claro bem leve, texto que acende no mouse.
local function botao(pai, texto, larg, cor)
    local v = V()
    local b = CreateFrame("Button", nil, pai)
    b:SetSize(larg or 86, 24)
    local f = b:CreateTexture(nil, "BACKGROUND"); f:SetAllPoints()
    if v then v.Pintar(f, v.cor.superficie) end
    b.t = v and v.Texto(b, "Apoio", cor or v.cor.apoio, "CENTER") or b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.t:SetPoint("CENTER")
    b.t:SetText(texto)
    local c = cor or (v and v.cor.apoio) or { 0.7, 0.7, 0.7 }
    b:SetScript("OnEnter", function() if v then b.t:SetTextColor(v.cor.texto[1], v.cor.texto[2], v.cor.texto[3]); v.Pintar(f, { 1, 1, 1, 0.1 }) end end)
    b:SetScript("OnLeave", function() b.t:SetTextColor(c[1], c[2], c[3]); if v then v.Pintar(f, v.cor.superficie) end end)
    return b
end
F.Botao = botao

-- Etiqueta pequena (pilula): fundo escuro, borda dourada fina, um texto.
local function etiqueta(pai, fonte)
    local v = V()
    local p = CreateFrame("Frame", nil, pai)
    p:SetSize(200, 24)
    local f = p:CreateTexture(nil, "BACKGROUND"); f:SetAllPoints()
    if v then v.Pintar(f, { 0.04, 0.045, 0.07, 0.88 }) end
    local E = ns.Janela and ns.Janela.estilo
    if E and E.moldura and v then local m = v.cor.moldura; E.moldura(p, m[1], m[2], m[3], 0.55) end
    p.t = v and v.Texto(p, fonte or "Apoio", v.cor.texto, "CENTER") or p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    p.t:SetPoint("CENTER", 0, 0)
    function p:Mostrar(texto)
        p.t:SetText(texto)
        local w = p.t:GetStringWidth()
        p:SetWidth((type(w) == "number" and w or 160) + 28)
        p:Show()
    end
    p:Hide()
    return p
end

local function quem()
    local nome = UnitName and UnitName("player") or "?"
    return nome .. "-" .. (GetRealmName and GetRealmName() or "")
end

------------------------------------------------------------------------
-- 19. Ouro dos outros personagens: passe o mouse na mochila.
------------------------------------------------------------------------
function F.GuardarOuro()
    if not GetMoney then return end
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.posse = MagoGuiaDB.posse or {}
    local eu = MagoGuiaDB.posse[quem()] or {}
    eu.ouro = GetMoney()
    eu.ouroQuando = (time and time()) or 0
    eu.nome = eu.nome or (UnitName and UnitName("player")) or nil
    local _, classe = chama(UnitClass, "player")
    eu.classe = classe or eu.classe
    MagoGuiaDB.posse[quem()] = eu
end

local function haQuanto(t)
    if not t or t == 0 or not time then return "" end
    local dias = math.floor((time() - t) / 86400)
    if dias <= 0 then return "hoje" end
    if dias == 1 then return "ontem" end
    return "há " .. dias .. " dias"
end

-- Lista dos personagens com ouro guardado: { nome, ouro, quando, classe, eu }, o mais rico primeiro.
function F.OuroDeTodos()
    local t, total = {}, 0
    local eu = quem()
    for chave, p in pairs((MagoGuiaDB and MagoGuiaDB.posse) or {}) do
        local o = chave == eu and (GetMoney and GetMoney()) or p.ouro
        if type(o) == "number" then
            t[#t + 1] = { nome = p.nome or chave:match("^(.-)%-") or chave, ouro = o, quando = chave == eu and nil or p.ouroQuando, classe = p.classe, eu = chave == eu }
            total = total + o
        end
    end
    table.sort(t, function(a, b) if a.ouro ~= b.ouro then return a.ouro > b.ouro end return a.nome < b.nome end)
    return t, total
end

function F.DicaOuro(tt)
    if not ligado("ouro_outros") then return end
    local lista, total = F.OuroDeTodos()
    if #lista < 2 then return end
    tt:AddLine(" ")
    tt:AddLine("Ouro dos seus personagens", 1, 0.82, 0)
    for i, p in ipairs(lista) do
        if i > 10 then tt:AddLine("e mais " .. (#lista - 10), 0.6, 0.6, 0.6) break end
        local cor = p.classe and RAID_CLASS_COLORS and RAID_CLASS_COLORS[p.classe]
        local nome = cor and cor.colorStr and ("|c" .. cor.colorStr .. p.nome .. "|r") or p.nome
        local quando = p.eu and "  |cff8a857c(você)|r" or (p.quando and ("  |cff8a857c" .. haQuanto(p.quando) .. "|r") or "")
        tt:AddDoubleLine(nome .. quando, ouro(p.ouro), 1, 1, 1, 1, 1, 1)
    end
    tt:AddDoubleLine("Total", ouro(total), 1, 0.82, 0, 1, 1, 1)
    tt:Show()
end

local function ligarMochila()
    local b = _G.MainMenuBarBackpackButton
    if b and b.HookScript and not F.mochila then
        F.mochila = true
        b:HookScript("OnEnter", function() if GameTooltip and GameTooltip:IsOwned(b) then pcall(F.DicaOuro, GameTooltip) end end)
    end
end

------------------------------------------------------------------------
-- 18. Conserto sozinho no NPC e saque rapido.
------------------------------------------------------------------------
function F.Consertar()
    if not ligado("conserto_auto") then return end
    if not (CanMerchantRepair and chama(CanMerchantRepair)) then return end
    local custo, pode = chama(GetRepairAllCost)
    if type(custo) ~= "number" or custo <= 0 then return end
    if not pode or (GetMoney and GetMoney() < custo) then
        dizer("Faltam " .. ouro(custo - (GetMoney and GetMoney() or 0)) .. " para consertar tudo.")
        return
    end
    chama(RepairAllItems)
    dizer("Consertei tudo por " .. ouro(custo) .. ".")
end

local function sacarTudo(automatico)
    if not ligado("saque_rapido") then return end
    -- So acelera o saque automatico do proprio jogo (ligado nas opcoes do jogo, ou com a tecla de inverter).
    local auto = automatico
    if auto == nil and GetCVarBool then auto = GetCVarBool("autoLootDefault") ~= (IsModifiedClick and IsModifiedClick("AUTOLOOTTOGGLE")) end
    if not auto then return end
    local n = chama(GetNumLootItems) or 0
    for i = n, 1, -1 do chama(LootSlot, i) end
end

------------------------------------------------------------------------
-- 11. Nivel da zona no mapa: etiqueta no alto do mapa. No continente, a zona embaixo do mouse.
------------------------------------------------------------------------
-- O jogo Forever nao da a faixa (GetMapLevels volta vazio): vale a nossa, tirada das missoes de cada zona (ns.NIVEL_ZONA).
local faixas
local CAPITAIS = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
function F.NivelDe(mapa)
    if not mapa then return nil end
    local a, b = chama(C_Map and C_Map.GetMapLevels, mapa)
    a, b = tonumber(a), tonumber(b)
    if a and b and b > 0 then return a, b end
    if not faixas then
        faixas = {}
        for m, x, y in (ns.NIVEL_ZONA or ""):gmatch("(%d+):(%d+),(%d+)") do faixas[tonumber(m)] = { tonumber(x), tonumber(y) } end
    end
    if CAPITAIS[mapa] then return nil end      -- cidade grande: as missoes dela vao de 1 a 60, a faixa nao diz nada
    local f = faixas[mapa]
    if f then return f[1], f[2] end
    return nil
end

function F.FraseNivel(nome, a, b, meu)
    local faixa = a == b and ("nível " .. a) or ("níveis " .. a .. " a " .. b)
    local estado, cor
    if meu < a - 2 then estado, cor = "acima do seu", "ruim"
    elseif meu > b + 2 then estado, cor = "abaixo do seu", "cinza"
    else estado, cor = "do seu nível", "fazer" end
    return hexDe("titulo") .. nome .. "|r  " .. hexDe("apoio") .. faixa .. "  ·|r  " .. hexDe(cor) .. estado .. "|r"
end

local function ligarMapa()
    local W = _G.WorldMapFrame
    local rolo = W and W.ScrollContainer
    if not rolo or F.etiquetaMapa then return end
    local p = etiqueta(rolo, "Apoio")
    p:SetPoint("TOP", rolo, "TOP", 0, -8)
    p:SetFrameLevel((rolo:GetFrameLevel() or 0) + 2300)
    F.etiquetaMapa = p
    -- Quadro que so trabalha com o mapa aberto: le o mapa e o mouse a cada 0,15 s.
    local q = CreateFrame("Frame", nil, rolo)
    local espera, ultimo = 0, nil
    q:SetScript("OnUpdate", function(_, passou)
        espera = espera - passou
        if espera > 0 then return end
        espera = 0.15
        if not ligado("nivel_zona") then p:Hide() return end
        local m = chama(W.GetMapID, W)
        local info = m and chama(C_Map.GetMapInfo, m)
        if not info then p:Hide() return end
        local alvo = m
        -- Continente ou mundo: a zona embaixo do mouse.
        if info.mapType and info.mapType <= 2 and rolo.GetNormalizedCursorPosition and rolo:IsMouseOver() then
            local x, y = chama(rolo.GetNormalizedCursorPosition, rolo)
            local sob = x and y and chama(C_Map.GetMapInfoAtPosition, m, x, y)
            alvo = sob and sob.mapID or nil
        elseif info.mapType and info.mapType <= 2 then alvo = nil end
        if alvo == ultimo and p:IsShown() then return end
        ultimo = alvo
        local a, b = F.NivelDe(alvo)
        local ia = alvo and chama(C_Map.GetMapInfo, alvo)
        if not a or not ia or secreto(ia.name) then p:Hide() return end
        p:Mostrar(F.FraseNivel(ia.name, a, b, (UnitLevel and UnitLevel("player")) or 1))
    end)
end

------------------------------------------------------------------------
-- 7. Selo de missao nova do Forever. Regra: as missoes do Classic original vao ate o numero 9665;
-- o Forever numera as novas acima disso (na nossa base: 1721 de 1738 acima de 30000, nenhuma entre 9666 e 30000).
------------------------------------------------------------------------
local ULTIMA_CLASSIC = 9665
function F.Nova(id)
    id = tonumber(id)
    return id and id > ULTIMA_CLASSIC and ligado("missao_nova") or false
end
F.SELO = "|cff40e0d0nova do Forever|r"

local seloNPC
local function seloDaJanela()
    local Q = _G.QuestFrame
    if not Q then return end
    if not seloNPC then
        seloNPC = etiqueta(Q, "Apoio")
        seloNPC:SetPoint("BOTTOM", Q, "TOP", 0, 4)
        seloNPC:SetFrameStrata(Q:GetFrameStrata() or "MEDIUM")
        Q:HookScript("OnHide", function() seloNPC:Hide() end)
    end
    local id = chama(GetQuestID)
    if F.Nova(id) then seloNPC:Mostrar("|cff40e0d0Missão nova do Forever|r" .. hexDe("apoio") .. "  ·  não existia no Classic|r")
    else seloNPC:Hide() end
end

-- Registro de missoes: uma palavrinha depois do nome. Texto nosso, por cima; nunca troca o texto do jogo.
local selosLista = setmetatable({}, { __mode = "k" })
local function selosDoRegistro()
    local S = _G.QuestScrollFrame
    local pool = S and S.titleFramePool
    for _, fs in pairs(selosLista) do fs:Hide() end
    if not (pool and pool.EnumerateActive) then return end
    for b in pool:EnumerateActive() do
        local id = b.questID or (b.GetQuestID and chama(b.GetQuestID, b))
        local txt = b.Text or b.text
        if F.Nova(id) and txt and txt.GetStringWidth then
            local fs = selosLista[b]
            if not fs then
                local v = V()
                fs = v and v.Texto(b, "Legenda", { 0.25, 0.88, 0.82 }) or b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                fs:SetText("nova")
                selosLista[b] = fs
            end
            local w = txt:GetStringWidth()
            local larg = txt:GetWidth()
            w = math.min(type(w) == "number" and w or 0, type(larg) == "number" and larg > 0 and larg or 999)
            fs:ClearAllPoints()
            fs:SetPoint("LEFT", txt, "LEFT", w + 5, 0)
            fs:Show()
        end
    end
end

------------------------------------------------------------------------
-- 8. Missoes cinzas: as que nao dao mais nada que valha. Um clique por missao abandona.
------------------------------------------------------------------------
function F.Cinzas()
    local r = {}
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) then return r end
    local meu = (UnitLevel and UnitLevel("player")) or 1
    local faixa = tonumber((chama(UnitQuestTrivialLevelRange, "player"))) or 5
    local zona
    local n = chama(C_QuestLog.GetNumQuestLogEntries) or 0
    for i = 1, n do
        local q = chama(C_QuestLog.GetInfo, i)
        if q and q.isHeader then zona = q.title
        elseif q and q.questID and not q.isHidden then
            local nivel = tonumber(q.level) or 0
            local pronta = chama(C_QuestLog.ReadyForTurnIn, q.questID) == true or chama(C_QuestLog.IsComplete, q.questID) == true
            local pode = C_QuestLog.CanAbandonQuest == nil or chama(C_QuestLog.CanAbandonQuest, q.questID) ~= false
            if nivel > 0 and nivel + faixa < meu and not pronta and pode then
                r[#r + 1] = { id = q.questID, nome = q.title or "Missão", nivel = nivel, zona = zona }
            end
        end
    end
    table.sort(r, function(a, b) if a.nivel ~= b.nivel then return a.nivel < b.nivel end return a.nome < b.nome end)
    return r
end

function F.Abandonar(id)
    if not (C_QuestLog and id) then return false end
    if chama(C_QuestLog.IsOnQuest, id) == false then return false end
    chama(C_QuestLog.SetSelectedQuest, id)
    chama(C_QuestLog.SetAbandonQuest)
    chama(C_QuestLog.AbandonQuest)
    return true
end

local janelaCinzas
local LINHAS_CINZAS = 8
local function pintarCinzas()
    local f = janelaCinzas
    if not f then return end
    local v = V()
    local lista = F.Cinzas()
    f.titulo:SetText(#lista == 0 and "Missões cinzas" or ("Missões cinzas  " .. hexDe("legenda") .. "(" .. #lista .. ")|r"))
    f.frase:SetText(#lista == 0 and "Nenhuma missão cinza no seu registro." or "Estas não dão mais experiência que valha. Abandone as que não vai fazer.")
    for i, b in ipairs(f.linhas) do
        local m = lista[i]
        b.m = m
        if m then
            b.nome:SetText(m.nome)
            b.sub:SetText("nível " .. m.nivel .. (m.zona and ("  ·  " .. m.zona) or ""))
            b:Show()
        else b:Hide() end
    end
    local sobra = #lista - LINHAS_CINZAS
    f.rodape:SetText(sobra > 0 and ("e mais " .. sobra .. ". Abandone estas e as próximas aparecem.") or "Missão pronta para entregar não aparece: entregue e ganhe a recompensa.")
    F.ArrumarBotaoCinzas()
end

function F.AbrirCinzas()
    local v = V()
    if not v then return end
    if not janelaCinzas then
        local f = v.Janela("GuiaForeverCinzas", 440, 96 + LINHAS_CINZAS * 40 + 28, "Missões cinzas", "Interface\\Icons\\INV_Misc_Book_08")
        f.frase = v.Texto(f, "Corpo", v.cor.apoio)
        f.frase:SetPoint("TOPLEFT", 16, -46); f.frase:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if f.frase.SetWordWrap then f.frase:SetWordWrap(true) end
        f.linhas = {}
        for i = 1, LINHAS_CINZAS do
            local b = CreateFrame("Frame", nil, f)
            b:SetHeight(38); b:SetPoint("TOPLEFT", 12, -84 - (i - 1) * 40); b:SetPoint("RIGHT", f, "RIGHT", -12, 0)
            if i % 2 == 0 then local z = b:CreateTexture(nil, "BACKGROUND"); z:SetAllPoints(); v.Pintar(z, v.cor.zebra) end
            b.nome = v.Texto(b, "Corpo", v.cor.texto); b.nome:SetPoint("TOPLEFT", 8, -5); b.nome:SetPoint("RIGHT", b, "RIGHT", -110, 0)
            b.sub = v.Texto(b, "Apoio", v.cor.legenda); b.sub:SetPoint("BOTTOMLEFT", 8, 5); b.sub:SetPoint("RIGHT", b, "RIGHT", -110, 0)
            b.x = botao(b, "Abandonar", 92, v.cor.ruim)
            b.x:SetPoint("RIGHT", -6, 0)
            b.x:SetScript("OnClick", function()
                if not b.m then return end
                local nome = b.m.nome
                if F.Abandonar(b.m.id) then dizer("Missão abandonada: " .. nome .. ".") end
                b.m = nil; b:Hide()
                if C_Timer then C_Timer.After(0.6, pintarCinzas) else pintarCinzas() end
            end)
            f.linhas[i] = b
        end
        local evC = CreateFrame("Frame", nil, f)
        pcall(evC.RegisterEvent, evC, "QUEST_LOG_UPDATE")
        evC:SetScript("OnEvent", function() if f:IsShown() then pintarCinzas() end end)
        janelaCinzas = f
    end
    janelaCinzas:Show()
    pintarCinzas()
end

function F.AlternarCinzas()
    if janelaCinzas and janelaCinzas:IsShown() then janelaCinzas:Hide() else F.AbrirCinzas() end
end

-- Botao no registro de missoes do mapa: "3 missões cinzas". So aparece quando ha alguma.
function F.ArrumarBotaoCinzas()
    local M = _G.QuestMapFrame
    if not M then return end
    if not F.botaoCinzas then
        local b = botao(M, "", 150)
        b:SetPoint("BOTTOMRIGHT", M, "TOPRIGHT", -4, 4)
        b:SetFrameLevel((M:GetFrameLevel() or 0) + 20)
        b:SetScript("OnClick", F.AlternarCinzas)
        local entrar = b:GetScript("OnEnter")
        b:SetScript("OnEnter", function(self)
            if entrar then entrar(self) end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Missões cinzas")
            GameTooltip:AddLine("Não dão mais experiência que valha. Clique para ver e abandonar as que não vai fazer.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        local sair = b:GetScript("OnLeave")
        b:SetScript("OnLeave", function(self) if sair then sair(self) end GameTooltip:Hide() end)
        M:HookScript("OnShow", function() F.ArrumarBotaoCinzas() end)
        F.botaoCinzas = b
    end
    local n = ligado("missoes_cinzas") and #F.Cinzas() or 0
    F.botaoCinzas.t:SetText(n == 1 and "1 missão cinza" or (n .. " missões cinzas"))
    F.botaoCinzas:SetShown(n > 0)
end

------------------------------------------------------------------------
-- 2. Bolsa cheia: o que vale menos vem primeiro; um clique apaga aquele item.
-- Nunca lista item de missao, azul ou melhor, roupa melhor que a sua, o que vai para o banco nem o que voce marcou para guardar.
------------------------------------------------------------------------
local PODE = { VENDER = true, LIXO = true, LEILAO = true, DESENCANTAR = true }

-- Quanto vale um item da bolsa, a pilha inteira: o maior entre o NPC e o Leilao (sem a taxa).
local function valorDe(id, link, qtd)
    local Din = ns.Dinheiro
    local npc = (Din and Din.PrecoNPC and Din.PrecoNPC(id)) or 0
    local leilao = 0
    if Din and Din.Leilao then local ok, liq = pcall(Din.Leilao, id, link); if ok and type(liq) == "number" then leilao = liq end end
    local cada = math.max(npc, leilao)
    return cada * (qtd or 1), (leilao > npc) and "leilao" or "npc", cada
end
F.ValorDe = valorDe

function F.Baratos()
    local It, r = ns.Itens, {}
    local cc = C_Container
    if not (It and It.Classificar and cc and cc.GetContainerNumSlots) then return r end
    local nivel = (UnitLevel and UnitLevel("player")) or 1
    local ultima = (NUM_BAG_SLOTS and NUM_BAG_SLOTS > 4) and NUM_BAG_SLOTS or 4
    for bolsa = 0, ultima do
        local n = chama(cc.GetContainerNumSlots, bolsa) or 0
        for espaco = 1, n do
            local d = chama(cc.GetContainerItemInfo, bolsa, espaco)
            local link = type(d) == "table" and d.hyperlink
            if link and not secreto(link) then
                local q = d.quality or 0
                local okC, codigo, _, i = pcall(It.Classificar, link, nivel, d.isBound)
                local classe = i and i.classe
                if okC and PODE[codigo] and q < 3 and classe ~= 12 and not d.isLocked then
                    local id = d.itemID or (i and i.id)
                    local total, onde, cada = valorDe(id, link, d.stackCount or 1)
                    r[#r + 1] = { id = id, link = link, bolsa = bolsa, espaco = espaco, qtd = d.stackCount or 1,
                        nome = (i and i.nome) or link:match("%[(.-)%]") or "?", valor = total, cada = cada, onde = onde,
                        semValor = d.hasNoValue and onde == "npc" }
                end
            end
        end
    end
    table.sort(r, function(a, b) if a.valor ~= b.valor then return a.valor < b.valor end return a.nome < b.nome end)
    return r
end

-- O que esta no saque aberto: o item mais valioso (para comparar com o que sai da bolsa).
function F.MelhorDoSaque()
    local n = chama(GetNumLootItems) or 0
    local melhor
    for i = 1, n do
        local link = chama(GetLootSlotLink, i)
        if link and not secreto(link) then
            local id = tonumber(link:match("item:(%d+)"))
            local _, _, qtd = chama(GetLootSlotInfo, i)
            local total = id and valorDe(id, link, tonumber(qtd) or 1) or 0
            if not melhor or total > melhor.valor then melhor = { link = link, id = id, valor = total } end
        end
    end
    return melhor
end

function F.Apagar(e)
    if not (e and C_Container and C_Container.PickupContainerItem and DeleteCursorItem) then return false end
    local d = chama(C_Container.GetContainerItemInfo, e.bolsa, e.espaco)
    if type(d) ~= "table" or d.itemID ~= e.id then dizer("Esse item mudou de lugar. Abri a lista de novo.") return false end
    if ClearCursor then ClearCursor() end
    C_Container.PickupContainerItem(e.bolsa, e.espaco)
    local tipo, cid = chama(GetCursorInfo)
    if tipo ~= "item" or cid ~= e.id then if ClearCursor then ClearCursor() end return false end
    DeleteCursorItem()
    return true
end

local janelaBolsa
local LINHAS_BOLSA = 7
local function pintarBolsa()
    local f = janelaBolsa
    if not f then return end
    local v = V()
    local lista = F.Baratos()
    local saque = (_G.LootFrame and _G.LootFrame:IsShown()) and F.MelhorDoSaque() or nil
    local livres = 0
    for b = 0, 4 do local ok, n = pcall(C_Container.GetContainerNumFreeSlots, b); if ok and type(n) == "number" then livres = livres + n end end
    if saque and saque.valor > 0 then
        f.frase:SetText("No saque: " .. saque.link .. " vale " .. ouro(saque.valor) .. ". Apague um que vale menos.")
    elseif livres == 0 then
        f.frase:SetText("Sua bolsa está cheia. Estes valem menos, o mais barato primeiro:")
    else
        f.frase:SetText("Sua bolsa tem " .. livres .. (livres == 1 and " espaço livre." or " espaços livres.") .. " Estes são os que valem menos:")
    end
    for i, b in ipairs(f.linhas) do
        local e = lista[i]
        b.e = e
        if e then
            b.icone:Item(e.id)
            b.nome:SetText(e.nome .. (e.qtd > 1 and (hexDe("legenda") .. "  ×" .. e.qtd .. "|r") or ""))
            local sub
            if e.valor <= 0 then sub = "não vale nada no NPC nem no Leilão"
            elseif e.onde == "leilao" then sub = "no Leilão rende " .. ouro(e.cada) .. " cada"
            else sub = "o NPC paga " .. ouro(e.cada) .. " cada" end
            local menos = saque and saque.valor > e.valor
            b.sub:SetText(sub .. (menos and ("  ·  " .. hexDe("fazer") .. "vale menos que o saque|r") or ""))
            b.valor:SetText(e.valor > 0 and ouro(e.valor) or hexDe("legenda") .. "0|r")
            b:Show()
        else b:Hide() end
    end
    f.vazio:SetShown(#lista == 0)
    f.rodape:SetText("Apagar não tem volta. Item de missão, azul ou melhor que o seu nunca aparece aqui.")
end

function F.AbrirBolsa()
    local v = V()
    if not v then return end
    if not janelaBolsa then
        local f = v.Janela("GuiaForeverBolsa", 480, 96 + LINHAS_BOLSA * 44 + 28, "Bolsa cheia", "Interface\\Icons\\INV_Misc_Bag_08")
        f.frase = v.Texto(f, "Corpo", v.cor.apoio)
        f.frase:SetPoint("TOPLEFT", 16, -46); f.frase:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if f.frase.SetWordWrap then f.frase:SetWordWrap(true) end
        f.linhas = {}
        for i = 1, LINHAS_BOLSA do
            local b = CreateFrame("Frame", nil, f)
            b:SetHeight(42); b:SetPoint("TOPLEFT", 12, -84 - (i - 1) * 44); b:SetPoint("RIGHT", f, "RIGHT", -12, 0)
            if i % 2 == 0 then local z = b:CreateTexture(nil, "BACKGROUND"); z:SetAllPoints(); v.Pintar(z, v.cor.zebra) end
            b.icone = v.Icone(b, 30); b.icone.aro:SetPoint("LEFT", 6, 0)
            b.nome = v.Texto(b, "Corpo", v.cor.texto); b.nome:SetPoint("TOPLEFT", 46, -6); b.nome:SetPoint("RIGHT", b, "RIGHT", -190, 0)
            b.sub = v.Texto(b, "Apoio", v.cor.legenda); b.sub:SetPoint("BOTTOMLEFT", 46, 6); b.sub:SetPoint("RIGHT", b, "RIGHT", -100, 0)
            b.valor = v.Texto(b, "Corpo", v.cor.texto, "RIGHT"); b.valor:SetPoint("RIGHT", b, "RIGHT", -102, 6)
            b.x = botao(b, "Apagar", 84, v.cor.ruim)
            b.x:SetPoint("RIGHT", -6, 0)
            b.x:SetScript("OnClick", function()
                if not b.e then return end
                local link = b.e.link
                if F.Apagar(b.e) then dizer("Apaguei " .. link .. ".") end
                b.e = nil; b:Hide()
                if C_Timer then C_Timer.After(0.4, pintarBolsa) else pintarBolsa() end
            end)
            -- Passe o mouse no item: a dica do jogo (com a do Guia junto).
            local area = CreateFrame("Frame", nil, b)
            area:SetPoint("TOPLEFT"); area:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -100, 0)
            area:EnableMouse(true)
            area:SetScript("OnEnter", function() if b.e and GameTooltip then GameTooltip:SetOwner(area, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink(b.e.link); GameTooltip:Show() end end)
            area:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            f.linhas[i] = b
        end
        f.vazio = v.Texto(f, "Corpo", v.cor.apoio, "CENTER")
        f.vazio:SetPoint("CENTER", 0, -10)
        f.vazio:SetWidth(420)
        if f.vazio.SetWordWrap then f.vazio:SetWordWrap(true) end
        f.vazio:SetText("Nada para apagar: tudo o que está na bolsa\nvale bem ou serve para você.")
        local evB = CreateFrame("Frame", nil, f)
        for _, e in ipairs({ "BAG_UPDATE_DELAYED", "LOOT_OPENED", "LOOT_CLOSED" }) do pcall(evB.RegisterEvent, evB, e) end
        evB:SetScript("OnEvent", function() if f:IsShown() then pintarBolsa() end end)
        janelaBolsa = f
    end
    janelaBolsa:Show()
    pintarBolsa()
end

function F.AlternarBolsa()
    if janelaBolsa and janelaBolsa:IsShown() then janelaBolsa:Hide() else F.AbrirBolsa() end
end

local ultimaCheia, esperaLuta = 0, false
local function bolsaEncheu()
    if not ligado("bolsa_cheia") then return end
    local agora = (GetTime and GetTime()) or 0
    if janelaBolsa and janelaBolsa:IsShown() then pintarBolsa() return end
    if agora - ultimaCheia < 30 then return end       -- no maximo uma vez a cada 30 segundos
    ultimaCheia = agora
    if InCombatLockdown and InCombatLockdown() then esperaLuta = true return end      -- na luta nao atrapalha: abre depois
    F.AbrirBolsa()
end

------------------------------------------------------------------------
-- 14. Lista de compras no Leilao: os materiais que faltam para subir as suas profissoes ate o limite de agora.
-- Material (commodity): um clique pede o preco, o segundo confirma com o total na tela. Outros itens: abre a busca.
-- Cada compra e um clique seu: o jogo nao deixa addon comprar sozinho.
------------------------------------------------------------------------
local NOME_PROF = { [171] = "Alquimia", [164] = "Ferraria", [333] = "Encantamento", [202] = "Engenharia", [182] = "Herborismo",
    [165] = "Couraria", [186] = "Mineração", [393] = "Esfolamento", [197] = "Alfaiataria", [185] = "Culinária", [129] = "Primeiros Socorros",
    [356] = "Pesca" }

-- O que foi comprado no Leilao por aqui e ainda nao chegou a bolsa. Vale 1 hora (o correio chega antes disso).
local comprado = {}
local function naBolsa(id)
    local Din = ns.Dinheiro
    return Din and Din.Quantos and Din.Quantos(id) or 0
end
function F.NoCorreio(id)
    local c = comprado[id]
    if not c then return 0 end
    local n = naBolsa(id)
    if n > c.tinha then c.qtd = c.qtd - (n - c.tinha) end
    c.tinha = n
    if c.qtd <= 0 or ((GetTime and GetTime()) or 0) - c.quando > 3600 then comprado[id] = nil return 0 end
    return c.qtd
end
function F.Comprou(id, qtd)
    comprado[id] = { qtd = F.NoCorreio(id) + qtd, tinha = naBolsa(id), quando = (GetTime and GetTime()) or 0 }
end

function F.ListaCompras()
    local Din, r = ns.Dinheiro, {}
    if not (Din and Din.NiveisProfissoes and Din.ListaCompras) then return r end
    local junta = {}
    for linha, n in pairs(Din.NiveisProfissoes()) do
        if (n.nivel or 0) > 0 and (n.max or 0) > n.nivel then
            local ok, c = pcall(Din.ListaCompras, linha, n.nivel, n.max)
            for _, it in ipairs(ok and c and c.itens or {}) do
                if it.comprar > 0 and it.onde ~= "loja" then
                    local x = junta[it.id]
                    if not x then
                        x = { id = it.id, comprar = 0, tem = it.tem, cada = it.cada, profs = {}, alvo = c.alvo }
                        junta[it.id] = x; r[#r + 1] = x
                    end
                    x.comprar = x.comprar + it.comprar
                    x.profs[#x.profs + 1] = (NOME_PROF[linha] or "profissão") .. " até " .. c.alvo
                end
            end
        end
    end
    -- Comprado que ainda esta no correio nao entra de novo na lista.
    for k = #r, 1, -1 do
        r[k].comprar = r[k].comprar - F.NoCorreio(r[k].id)
        if r[k].comprar <= 0 then table.remove(r, k) end
    end
    for _, x in ipairs(r) do x.custo = (x.cada or 0) * x.comprar end
    table.sort(r, function(a, b) return a.custo > b.custo end)
    return r
end

-- Subiu Herborismo ou Mineracao: os pontos do mapa mudam de cor, entao o mapa precisa redesenhar.
function F.NiveisColeta()
    local Din = ns.Dinheiro
    local ok, n = pcall(function() return Din.NiveisProfissoes() end)
    if not ok or type(n) ~= "table" then return "" end
    return tostring(n[182] and n[182].nivel) .. "/" .. tostring(n[186] and n[186].nivel)
end

local function ehMaterial(id)
    local AH = C_AuctionHouse
    if AH and AH.GetItemCommodityStatus and Enum and Enum.ItemCommodityStatus then
        local s = chama(AH.GetItemCommodityStatus, id)
        if s == Enum.ItemCommodityStatus.Commodity then return true end
        if s == Enum.ItemCommodityStatus.Item then return false end
    end
    local _, _, _, _, _, classe = chama(C_Item and C_Item.GetItemInfoInstant, id)
    return classe == 7 or classe == 5
end

local janelaCompras, pedido
local LINHAS_COMPRAS = 7
local function nomeItem(id)
    local Din = ns.Dinheiro
    local n = Din and Din.NomeItem and Din.NomeItem(id)
    return n or "..."
end

local pintarCompras
local function limparPedido() pedido = nil if pintarCompras then pintarCompras() end end

pintarCompras = function()
    local f = janelaCompras
    if not f then return end
    local lista = F.ListaCompras()
    local total = 0
    for _, x in ipairs(lista) do total = total + x.custo end
    f.frase:SetText(#lista == 0 and "Nada falta para subir as suas profissões até o limite de agora."
        or ("Para subir as suas profissões até o limite de agora: cerca de " .. ouro(total) .. "."))
    for i, b in ipairs(f.linhas) do
        local x = lista[i]
        b.x = x
        if x then
            b.icone:Item(x.id)
            b.nome:SetText("Compre " .. x.comprar .. " " .. nomeItem(x.id))
            b.sub:SetText(table.concat(x.profs, ", ") .. (x.tem > 0 and ("  ·  você tem " .. x.tem) or ""))
            b.valor:SetText(x.cada and ("até " .. ouro(x.cada) .. " cada") or "")
            local v = V()
            if pedido and pedido.id == x.id and pedido.total then
                b.botao.t:SetText("Pagar " .. ouro(pedido.total)); b.botao.t:SetTextColor(v.cor.fazer[1], v.cor.fazer[2], v.cor.fazer[3])
            elseif pedido and pedido.id == x.id then
                b.botao.t:SetText("Vendo preço..."); b.botao.t:SetTextColor(v.cor.apoio[1], v.cor.apoio[2], v.cor.apoio[3])
            else
                b.botao.t:SetText(ehMaterial(x.id) and "Comprar" or "Procurar"); b.botao.t:SetTextColor(v.cor.texto[1], v.cor.texto[2], v.cor.texto[3])
            end
            b:Show()
        else b:Hide() end
    end
    f.rodape:SetText(pedido and pedido.total and ("Confira o total no botão verde. Caro demais? Não clique e o pedido some em 15 s.")
        or "Primeiro clique: vejo o preço de agora. Segundo clique: compra pelo total mostrado.")
end

local function cliqueComprar(b)
    local x = b.x
    if not x then return end
    local AH = C_AuctionHouse
    local L = ns.Leilao
    if not ehMaterial(x.id) then
        if L and L.PesquisarNoLeilao then L.PesquisarNoLeilao(nomeItem(x.id), x.id, x.cada) end
        return
    end
    if not (AH and AH.StartCommoditiesPurchase and AH.ConfirmCommoditiesPurchase) then return end
    if pedido and pedido.id == x.id and pedido.total then
        if GetMoney and GetMoney() < pedido.total then dizer("Falta ouro: o total é " .. ouro(pedido.total) .. ".") return end
        F.confirmando = { id = x.id, qtd = pedido.qtd, total = pedido.total }      -- so diz "comprei" quando o jogo confirmar
        AH.ConfirmCommoditiesPurchase(x.id, pedido.qtd)
        pedido = nil
        if C_Timer then C_Timer.After(1.5, function() if janelaCompras and janelaCompras:IsShown() then pintarCompras() end end) end
        pintarCompras()
        return
    end
    pedido = { id = x.id, qtd = x.comprar, quando = (GetTime and GetTime()) or 0 }
    AH.StartCommoditiesPurchase(x.id, x.comprar)
    local meu = pedido
    if C_Timer then C_Timer.After(15, function() if pedido == meu then limparPedido() end end) end
    pintarCompras()
end

function F.PrecoDaCompra(unidade, total)
    if not pedido then return end
    pedido.total = tonumber(total)
    pedido.unidade = tonumber(unidade)
    pintarCompras()
end

function F.AbrirCompras()
    local v = V()
    if not v then return end
    if not janelaCompras then
        local f = v.Janela("GuiaForeverCompras", 460, 96 + LINHAS_COMPRAS * 44 + 28, "Lista de compras", "Interface\\Icons\\INV_Misc_Note_02")
        f.frase = v.Texto(f, "Corpo", v.cor.apoio)
        f.frase:SetPoint("TOPLEFT", 16, -46); f.frase:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if f.frase.SetWordWrap then f.frase:SetWordWrap(true) end
        f.linhas = {}
        for i = 1, LINHAS_COMPRAS do
            local b = CreateFrame("Frame", nil, f)
            b:SetHeight(42); b:SetPoint("TOPLEFT", 12, -84 - (i - 1) * 44); b:SetPoint("RIGHT", f, "RIGHT", -12, 0)
            if i % 2 == 0 then local z = b:CreateTexture(nil, "BACKGROUND"); z:SetAllPoints(); v.Pintar(z, v.cor.zebra) end
            b.icone = v.Icone(b, 30); b.icone.aro:SetPoint("LEFT", 6, 0)
            b.nome = v.Texto(b, "Corpo", v.cor.texto); b.nome:SetPoint("TOPLEFT", 46, -6); b.nome:SetPoint("RIGHT", b, "RIGHT", -120, 0)
            b.sub = v.Texto(b, "Apoio", v.cor.legenda); b.sub:SetPoint("BOTTOMLEFT", 46, 6); b.sub:SetPoint("RIGHT", b, "RIGHT", -120, 0)
            b.valor = v.Texto(b, "Legenda", v.cor.apoio, "RIGHT"); b.valor:SetPoint("TOPRIGHT", b, "TOPRIGHT", -8, -4)
            b.botao = botao(b, "Comprar", 104, v.cor.texto)
            b.botao:SetPoint("BOTTOMRIGHT", -6, 3)
            b.botao:SetHeight(20)
            b.botao:SetScript("OnClick", function() cliqueComprar(b) end)
            f.linhas[i] = b
        end
        local evC = CreateFrame("Frame", nil, f)
        for _, e in ipairs({ "BAG_UPDATE_DELAYED", "COMMODITY_PRICE_UPDATED", "COMMODITY_PURCHASE_FAILED", "COMMODITY_PURCHASE_SUCCEEDED" }) do pcall(evC.RegisterEvent, evC, e) end
        evC:SetScript("OnEvent", function(_, e, a1, a2)
            if e == "COMMODITY_PRICE_UPDATED" then F.PrecoDaCompra(a1, a2)
            elseif e == "COMMODITY_PURCHASE_FAILED" then F.confirmando = nil; dizer("O Leilão recusou a compra. O preço pode ter mudado: clique de novo."); limparPedido()
            else
                local c = F.confirmando
                if e == "COMMODITY_PURCHASE_SUCCEEDED" and c then
                    F.confirmando = nil
                    F.Comprou(c.id, c.qtd)
                    dizer("Comprei " .. c.qtd .. " " .. nomeItem(c.id) .. " por " .. ouro(c.total) .. ". Pegue no correio.")
                end
                if f:IsShown() then pintarCompras() end
            end
        end)
        janelaCompras = f
    end
    local ah = _G.AuctionHouseFrame
    if ah and ah:IsShown() then
        janelaCompras:ClearAllPoints()
        janelaCompras:SetPoint("TOPRIGHT", ah, "TOPLEFT", -6, 0)
    end
    janelaCompras:Show()
    pintarCompras()
end

function F.AlternarCompras()
    if janelaCompras and janelaCompras:IsShown() then janelaCompras:Hide() else F.AbrirCompras() end
end

-- Ao abrir o Leilao, a lista NAO abre sozinha (Pablo, 20/12): so um botao em cima do Leilao, com quantos itens faltam.
local botaoCompras
local function leilaoAbriu()
    local ah = _G.AuctionHouseFrame
    if not ah then return end
    local n = ligado("lista_compras") and #F.ListaCompras() or 0
    if n == 0 then if botaoCompras then botaoCompras:Hide() end return end
    if not botaoCompras then
        local v = V()
        botaoCompras = botao(ah, "Lista de compras", 150, v and v.cor.fazer)
        botaoCompras:SetPoint("BOTTOMRIGHT", ah, "TOPRIGHT", -34, 2)
        botaoCompras:SetScript("OnClick", function() F.AlternarCompras() end)
    end
    botaoCompras.t:SetText("Lista de compras (" .. n .. ")")
    botaoCompras:Show()
end

------------------------------------------------------------------------
-- 15. Coleta: no mapa da zona, onde nascem as ervas e os minerios que voce ja pode colher (dados do QuestieDB, ns.COLETA).
-- A cor e a mesma do jogo: laranja sempre da ponto, amarela quase sempre, verde as vezes. Cinza (nao da mais ponto) nao aparece.
-- E o aviso de proximo grau: perto do limite da profissao, diz para ir ao instrutor.
------------------------------------------------------------------------
local HERB, MINA = 182, 186
local MINERIOS = { [2770] = true, [2771] = true, [2775] = true, [2772] = true, [2776] = true, [3858] = true, [7911] = true, [11370] = true, [10620] = true }
local coleta
local function lerColeta()
    if coleta then return coleta end
    coleta = {}
    for item, req, resto in (ns.COLETA or ""):gmatch("(%d+):(%d+)|([^;]+)") do
        local e = { id = tonumber(item), req = tonumber(req), mapas = {} }
        e.prof = MINERIOS[e.id] and MINA or HERB
        for bloco in resto:gmatch("[^|]+") do
            local m, pts = bloco:match("^(%d+),(.*)$")
            if m then e.mapas[tonumber(m)] = pts end
        end
        coleta[#coleta + 1] = e
    end
    return coleta
end

-- Cor da coleta para a sua pericia: "laranja", "amarela", "verde" ou nil (cinza ou ainda nao colhe).
function F.CorColeta(req, pericia)
    if not pericia or pericia < req then return nil end
    if pericia < req + 25 then return "laranja" end
    if pericia < req + 50 then return "amarela" end
    if pericia < req + 100 then return "verde" end
    return nil
end
local RGB = { laranja = { 1, 0.5, 0.25 }, amarela = { 1, 0.85, 0.25 }, verde = { 0.3, 0.85, 0.4 } }

-- O que da para colher neste mapa: { { e, cor, pts = "x,y,..." }, ... }
function F.ColetaNoMapa(mapa)
    local r = {}
    local Din = ns.Dinheiro
    local niveis = (Din and Din.NiveisProfissoes and Din.NiveisProfissoes()) or {}
    for _, e in ipairs(lerColeta()) do
        local pts = e.mapas[mapa]
        local n = niveis[e.prof]
        local cor = pts and n and F.CorColeta(e.req, n.nivel)
        if cor then r[#r + 1] = { e = e, cor = cor, pts = pts } end
    end
    return r
end

local function ligarColeta()
    local W = _G.WorldMapFrame
    local tela = W and W.ScrollContainer and W.ScrollContainer.Child
    if not tela or F.camadaColeta then return end
    local q = CreateFrame("Frame", nil, tela)
    q:SetAllPoints(tela)
    q:SetFrameLevel((tela:GetFrameLevel() or 0) + 2050)      -- embaixo das exclamacoes e das pessoas do Guia
    F.camadaColeta = q
    local pontos, legenda = {}, nil
    local rolo = W.ScrollContainer
    legenda = etiqueta(rolo, "Legenda")
    legenda:SetPoint("TOP", F.etiquetaMapa or rolo, F.etiquetaMapa and "BOTTOM" or "TOP", 0, F.etiquetaMapa and -4 or -8)
    legenda:SetFrameLevel((rolo:GetFrameLevel() or 0) + 2300)
    local espera, ultimo, ultimaEscala = 0, nil, nil
    q:SetScript("OnUpdate", function(_, passou)
        espera = espera - passou
        if espera > 0 then return end
        espera = 0.3
        local m = chama(W.GetMapID, W)
        local e = tonumber((chama(rolo.GetCanvasScale, rolo))) or 1
        if e <= 0 then e = 1 end
        local nv = F.NiveisColeta and F.NiveisColeta() or ""
        local chave = tostring(m) .. ":" .. tostring(ligado("coleta_mapa")) .. ":" .. nv
        if chave == ultimo and e == ultimaEscala then return end
        ultimo, ultimaEscala = chave, e
        local n = 0
        local nomes = {}
        if ligado("coleta_mapa") and m then
            local w, h = q:GetWidth(), q:GetHeight()
            for _, c in ipairs(F.ColetaNoMapa(m)) do
                local rgb = RGB[c.cor]
                local nome = ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(c.e.id)
                if nome then nomes[#nomes + 1] = hexDe("texto") .. nome .. "|r" end
                for x, y in c.pts:gmatch("(%d+),(%d+)") do
                    n = n + 1
                    local t = pontos[n]
                    if not t then
                        t = q:CreateTexture(nil, "OVERLAY")
                        t:SetTexture("Interface\\COMMON\\Indicator-Gray")
                        pontos[n] = t
                    end
                    t:SetSize(9 / e, 9 / e)
                    t:SetVertexColor(rgb[1], rgb[2], rgb[3], 0.95)
                    t:ClearAllPoints()
                    t:SetPoint("CENTER", q, "TOPLEFT", tonumber(x) / 1000 * w, -tonumber(y) / 1000 * h)
                    t:Show()
                end
            end
        end
        for i = n + 1, #pontos do pontos[i]:Hide() end
        if n > 0 then
            legenda:Mostrar(hexDe("rotulo") .. "COLETA|r  " .. table.concat(nomes, hexDe("legenda") .. ", |r")
                .. "  " .. hexDe("legenda") .. "·|r  |cffff8040laranja|r " .. hexDe("legenda") .. "sempre dá ponto,|r |cffffd940amarela|r " .. hexDe("legenda") .. "quase sempre,|r |cff4dd966verde|r " .. hexDe("legenda") .. "às vezes|r")
        else legenda:Hide() end
    end)
end

-- Proximo grau: com 5 pontos ou menos para o limite (e o limite abaixo de 300), avisa uma vez por grau.
local NOME_PROF_G = { [171] = "Alquimia", [164] = "Ferraria", [333] = "Encantamento", [202] = "Engenharia", [182] = "Herborismo",
    [165] = "Couraria", [186] = "Mineração", [393] = "Esfolamento", [197] = "Alfaiataria", [185] = "Culinária", [129] = "Primeiros Socorros", [356] = "Pesca" }
function F.ConferirGrau()
    if not ligado("aviso_grau") then return end
    local Din = ns.Dinheiro
    if not (Din and Din.NiveisProfissoes) then return end
    MagoGuiaCharDB = MagoGuiaCharDB or {}
    local av = type(MagoGuiaCharDB.grauAvisado) == "table" and MagoGuiaCharDB.grauAvisado or {}
    MagoGuiaCharDB.grauAvisado = av
    for linha, n in pairs(Din.NiveisProfissoes()) do
        local max = n.max or 0
        if max > 0 and max < 300 and (n.nivel or 0) >= max - 5 and av[linha] ~= max then
            av[linha] = max
            local nome = NOME_PROF_G[linha] or "Sua profissão"
            dizer(nome .. " " .. n.nivel .. "/" .. max .. ": está quase no limite. Fale com o instrutor de " .. nome
                .. " para aprender o próximo grau (no mapa, o botão Treinadores mostra onde ele fica).")
        end
    end
end

------------------------------------------------------------------------
-- 9. Subiu de nivel: o que ganhou e o que aprender agora.
------------------------------------------------------------------------
local janelaNivel
function F.FrasesNivel(nivel, vida, mana, talentos, forca, agi, vigor, intel)
    local ganhos = {}
    local function soma(n, nome) n = tonumber(n) if n and n > 0 then ganhos[#ganhos + 1] = "+" .. n .. " " .. nome end end
    soma(vida, "vida"); soma(mana, "mana"); soma(forca, "força"); soma(agi, "agilidade"); soma(vigor, "vigor"); soma(intel, "intelecto")
    local magias, custo = {}, 0
    local t = MagoGuiaCharDB and MagoGuiaCharDB.treino
    for _, x in ipairs(t and t.lista or {}) do
        if x.cat ~= "used" and x.nivel == nivel then
            magias[#magias + 1] = x.nome .. (x.grau and x.grau ~= "" and (" (" .. x.grau .. ")") or "")
            custo = custo + (x.custo or 0)
        end
    end
    return ganhos, magias, custo, t ~= nil
end

function F.MostrarNivel(nivel, vida, mana, talentos, ...)
    if not ligado("nivel_janela") then return end
    -- O jogo de hoje manda um numero a mais (vagas de JxJ) antes dos atributos; o Classic antigo, nao.
    local resto = { ... }
    if #resto >= 5 then table.remove(resto, 1) end
    local forca, agi, vigor, intel = resto[1], resto[2], resto[3], resto[4]
    local v = V()
    if not v then return end
    if not janelaNivel then
        local f = v.Janela("GuiaForeverNivel", 400, 250, "Nível novo", "Interface\\Icons\\Spell_Holy_SurgeOfLight")
        f.grande = v.Texto(f, "Destaque", v.cor.titulo); f.grande:SetPoint("TOPLEFT", 16, -46)
        f.ganhos = v.Texto(f, "Corpo", v.cor.fazer); f.ganhos:SetPoint("TOPLEFT", 16, -74); f.ganhos:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if f.ganhos.SetWordWrap then f.ganhos:SetWordWrap(true) end
        f.h1 = v.Texto(f, "Legenda", v.cor.rotulo); f.h1:SetPoint("TOPLEFT", 16, -112); f.h1:SetText("O QUE FAZER AGORA")
        f.passos = v.Texto(f, "Corpo", v.cor.texto); f.passos:SetPoint("TOPLEFT", 16, -130); f.passos:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if f.passos.SetWordWrap then f.passos:SetWordWrap(true) end
        if f.passos.SetSpacing then f.passos:SetSpacing(4) end
        janelaNivel = f
    end
    local f = janelaNivel
    local ganhos, magias, custo, sabe = F.FrasesNivel(nivel, vida, mana, talentos, forca, agi, vigor, intel)
    f.grande:SetText("Você chegou ao nível " .. tostring(nivel) .. "!")
    f.ganhos:SetText(#ganhos > 0 and table.concat(ganhos, "   ") or "")
    local passos = {}
    if (tonumber(talentos) or 0) > 0 then
        local G = ns.GuiaClasse
        local okT, nome = false, nil
        if G and G.ProximoTalento then okT, nome = pcall(G.ProximoTalento) end
        if not okT then nome = nil end
        passos[#passos + 1] = "•  Ponto de talento novo" .. (type(nome) == "string" and (": ponha em " .. hexDe("titulo") .. nome .. "|r (o anel dourado marca na árvore).") or ".")
    end
    if #magias > 0 then
        passos[#passos + 1] = "•  No instrutor: " .. hexDe("titulo") .. table.concat(magias, ", ") .. "|r" .. (custo > 0 and (hexDe("apoio") .. "  ·  " .. ouro(custo) .. "|r") or "")
    elseif not sabe then
        passos[#passos + 1] = "•  Passe no instrutor da sua classe: ele pode ter habilidade nova para este nível."
    else
        passos[#passos + 1] = "•  Nenhuma habilidade nova neste nível."
    end
    f.passos:SetText(table.concat(passos, "\n"))
    local h = f.passos:GetStringHeight()
    f:SetHeight(150 + (type(h) == "number" and h or 40))
    f.rodape:SetText("Fecha sozinha em 30 segundos.")
    f:Show()
    local meu = {}
    f.vez = meu
    if C_Timer then C_Timer.After(30, function() if f.vez == meu then f:Hide() end end) end
end

------------------------------------------------------------------------
-- 12. Anel dourado no proximo talento, na arvore do proprio jogo. So desenho por cima: nao mexe nos botoes do jogo.
------------------------------------------------------------------------
local anel
local function quadroTalentos()
    local P = _G.PlayerSpellsFrame
    local T = P and P.TalentsFrame
    if T and T.GetTalentButtonByNodeID then return T end
    local C = _G.ClassTalentFrame
    T = C and C.TalentsTab
    if T and T.GetTalentButtonByNodeID then return T end
    return nil
end
function F.ArrumarAnel()
    local T = quadroTalentos()
    if not anel then
        anel = CreateFrame("Frame", nil, UIParent)
        anel:SetFrameStrata("DIALOG")
        anel:EnableMouse(false)
        local t = anel:CreateTexture(nil, "OVERLAY")
        t:SetAllPoints()
        t:SetTexture("Interface\\Buttons\\CheckButtonHilight")
        t:SetBlendMode("ADD")
        t:SetVertexColor(1, 0.82, 0.2, 1)
        anel.t = t
        anel.dica = etiqueta(anel, "Legenda")
        anel.dica:SetPoint("BOTTOM", anel, "TOP", 0, 2)
        if anel.CreateAnimationGroup then
            local g = anel:CreateAnimationGroup()
            g:SetLooping("BOUNCE")
            local a = g:CreateAnimation("Alpha"); a:SetFromAlpha(1); a:SetToAlpha(0.35); a:SetDuration(0.7)
            g:Play()
        end
        anel:Hide()
    end
    if not (ligado("talento_anel") and T and T:IsVisible()) then anel:Hide() return end
    local G = ns.GuiaClasse
    local ok, nome, _, _, no = pcall(function() return G.ProximoTalento() end)
    if not ok or not no or ((G.PontosLivres and G.PontosLivres()) or 0) <= 0 then anel:Hide() return end
    local b = chama(T.GetTalentButtonByNodeID, T, no)
    if not (b and b.IsVisible and b:IsVisible()) then anel:Hide() return end
    anel:ClearAllPoints()
    anel:SetPoint("CENTER", b, "CENTER")
    local w = b:GetWidth() or 40
    anel:SetSize(w * 1.5, w * 1.5)
    anel:SetScale(b:GetEffectiveScale() / UIParent:GetEffectiveScale())
    anel.dica:Mostrar(hexDe("titulo") .. "próximo: |r" .. tostring(nome))
    anel:Show()
end
local function ligarTalentos()
    local T = quadroTalentos()
    if not T or F.talentosLigados then return end
    F.talentosLigados = true
    T:HookScript("OnShow", function() if C_Timer then C_Timer.After(0.2, F.ArrumarAnel) end end)
    T:HookScript("OnHide", function() if anel then anel:Hide() end end)
end

------------------------------------------------------------------------
-- 13. Grimorio com tudo: as magias da sua classe que o instrutor mostrou, por nivel, com o custo e o que falta.
------------------------------------------------------------------------
local janelaGrim, inicioGrim = nil, 0
local LINHAS_GRIM = 10
-- O que o seu livro de habilidades ja tem (vale para qualquer classe, sem ir ao instrutor).
function F.LivroDeHabilidades()
    local r, vistos = {}, {}
    local SB = C_SpellBook
    local banco = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    if SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookItemInfo and banco then
        local n = chama(SB.GetNumSpellBookSkillLines) or 0
        for i = 1, n do
            local linha = chama(SB.GetSpellBookSkillLineInfo, i)
            -- So as abas da classe: a primeira (Geral) tem montaria, profissao e coisas de todo mundo.
            if type(linha) == "table" and i > 1 and not linha.isGuild and not linha.shouldHide then
                for k = (linha.itemIndexOffset or 0) + 1, (linha.itemIndexOffset or 0) + (linha.numSpellBookItems or 0) do
                    local it = chama(SB.GetSpellBookItemInfo, k, banco)
                    if type(it) == "table" and it.name and not it.isPassive and not vistos[it.name .. (it.subName or "")] then
                        vistos[it.name .. (it.subName or "")] = true
                        r[#r + 1] = { nome = it.name, grau = it.subName, cat = "used", nivel = 0, custo = 0 }
                    end
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        for aba = 2, (chama(GetNumSpellTabs) or 0) do
            local _, _, ini, qtd = chama(GetSpellTabInfo, aba)
            for k = (ini or 0) + 1, (ini or 0) + (qtd or 0) do
                local nome, grau = chama(GetSpellBookItemName, k, "spell")
                if nome and not vistos[nome .. (grau or "")] then
                    vistos[nome .. (grau or "")] = true
                    r[#r + 1] = { nome = nome, grau = grau, cat = "used", nivel = 0, custo = 0 }
                end
            end
        end
    end
    return r
end

function F.ListaGrimorio()
    local t = MagoGuiaCharDB and MagoGuiaCharDB.treino
    local r = {}
    for _, x in ipairs(t and t.lista or {}) do r[#r + 1] = x end
    -- Ainda sem o instrutor: mostra o que o livro ja tem, para a janela nunca abrir vazia.
    if #r == 0 then r = F.LivroDeHabilidades() end
    table.sort(r, function(a, b) if a.nivel ~= b.nivel then return a.nivel < b.nivel end 
        if (a.nome or "") ~= (b.nome or "") then return (a.nome or "") < (b.nome or "") end
        return (tonumber(tostring(a.grau or ""):match("%d+")) or 0) < (tonumber(tostring(b.grau or ""):match("%d+")) or 0) end)
    return r, t
end
local function pintarGrim()
    local f = janelaGrim
    if not f then return end
    local v = V()
    local lista, t = F.ListaGrimorio()
    local meu = (UnitLevel and UnitLevel("player")) or 1
    local faltam, custo = 0, 0
    for _, x in ipairs(lista) do if x.cat ~= "used" and x.nivel <= meu then faltam = faltam + 1; custo = custo + (x.custo or 0) end end
    if not t then f.frase:SetText("Estas você já tem. Quando passar pelo instrutor da sua classe, aparecem também as próximas, com nível e custo.")
    elseif faltam > 0 then f.frase:SetText(hexDe("fazer") .. faltam .. (faltam == 1 and " habilidade para aprender agora" or " habilidades para aprender agora") .. "|r" .. hexDe("apoio") .. ", " .. ouro(custo) .. " no total.|r")
    else f.frase:SetText("Você já aprendeu tudo do seu nível. As próximas estão embaixo.") end
    inicioGrim = math.max(0, math.min(inicioGrim, #lista - LINHAS_GRIM))
    for i, b in ipairs(f.linhas) do
        local x = lista[inicioGrim + i]
        if x then
            b.nome:SetText(x.nome .. (x.grau and x.grau ~= "" and (hexDe("legenda") .. "  " .. x.grau .. "|r") or ""))
            b.nivel:SetText((x.nivel or 0) > 0 and ("nível " .. x.nivel) or "")
            b.custo:SetText((x.custo or 0) > 0 and ouro(x.custo) or "")
            if x.cat == "used" then b.estado:Mostrar("cinza", "já sabe")
            elseif x.nivel <= meu then b.estado:Mostrar("fazer", "aprenda já")
            else b.estado:Mostrar("atencao", "no " .. x.nivel) end
            b:Show()
        else b:Hide() end
    end
    f.rodape:SetText(#lista .. " habilidades  ·  role o mouse para ver todas  ·  atualiza cada vez que você abre o instrutor")
end
function F.AbrirGrimorio()
    local v = V()
    if not v then return end
    if not janelaGrim then
        local f = v.Janela("GuiaForeverGrimorio", 480, 84 + LINHAS_GRIM * 32 + 30, "Habilidades da classe", "Interface\\Icons\\INV_Misc_Book_09")
        f.frase = v.Texto(f, "Corpo", v.cor.apoio); f.frase:SetPoint("TOPLEFT", 16, -46); f.frase:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if f.frase.SetWordWrap then f.frase:SetWordWrap(true) end
        f.linhas = {}
        for i = 1, LINHAS_GRIM do
            local b = CreateFrame("Frame", nil, f)
            b:SetHeight(30); b:SetPoint("TOPLEFT", 12, -76 - (i - 1) * 32); b:SetPoint("RIGHT", f, "RIGHT", -12, 0)
            if i % 2 == 0 then local z = b:CreateTexture(nil, "BACKGROUND"); z:SetAllPoints(); v.Pintar(z, v.cor.zebra) end
            b.nome = v.Texto(b, "Corpo", v.cor.texto); b.nome:SetPoint("LEFT", 8, 0); b.nome:SetPoint("RIGHT", b, "RIGHT", -230, 0)
            b.nivel = v.Texto(b, "Apoio", v.cor.apoio, "RIGHT"); b.nivel:SetPoint("RIGHT", b, "RIGHT", -170, 0)
            b.custo = v.Texto(b, "Apoio", v.cor.texto, "RIGHT"); b.custo:SetPoint("RIGHT", b, "RIGHT", -96, 0)
            b.estado = v.Estado(b); b.estado.palavra:SetPoint("RIGHT", b, "RIGHT", -6, 0)
            f.linhas[i] = b
        end
        f:EnableMouseWheel(true)
        f:SetScript("OnMouseWheel", function(_, d) inicioGrim = inicioGrim - d * 3; pintarGrim() end)
        janelaGrim = f
    end
    inicioGrim = 0
    janelaGrim:Show()
    pintarGrim()
end
function F.AlternarGrimorio()
    if janelaGrim and janelaGrim:IsShown() then janelaGrim:Hide() else F.AbrirGrimorio() end
end

------------------------------------------------------------------------
-- 16. Pesca: com a vara na mao, clique duas vezes com o botao direito na agua para lancar.
-- Botao seguro do jogo (a magia sai do seu clique, nunca sozinha). Enquanto pesca, os sons do jogo sobem e a musica abaixa;
-- 20 segundos depois do ultimo lance tudo volta como estava. Nunca clica na boia por voce.
------------------------------------------------------------------------
local PESCAR = 7620
local botaoPesca, sons, ultimoLance, cliqueAntes = nil, nil, 0, 0
local function varaNaMao()
    local id = GetInventoryItemID and GetInventoryItemID("player", 16)
    if not id then return false end
    local _, _, _, _, _, classe, sub = chama(C_Item and C_Item.GetItemInfoInstant, id)
    return classe == 2 and sub == 20
end
local function restaurarSons()
    if not sons or not SetCVar then return end
    for k, val in pairs(sons) do pcall(SetCVar, k, val) end
    sons = nil
end
local function subirSons()
    if sons or not (GetCVar and SetCVar) or not ligado("pesca_som") then return end
    sons = {}
    for _, k in ipairs({ "Sound_SFXVolume", "Sound_MusicVolume", "Sound_AmbienceVolume" }) do sons[k] = GetCVar(k) end
    pcall(SetCVar, "Sound_SFXVolume", "1")
    pcall(SetCVar, "Sound_MusicVolume", "0")
    pcall(SetCVar, "Sound_AmbienceVolume", "0")
end
local function prepararPesca()
    if botaoPesca or (InCombatLockdown and InCombatLockdown()) then return end
    local nome = (C_Spell and C_Spell.GetSpellName and chama(C_Spell.GetSpellName, PESCAR)) or (GetSpellInfo and GetSpellInfo(PESCAR))
    if not nome then return end
    local b = CreateFrame("Button", "GuiaForeverPescar", UIParent, "SecureActionButtonTemplate")
    b:SetAttribute("type", "spell")
    b:SetAttribute("spell", nome)
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:Hide()
    b:HookScript("PostClick", function()
        if not InCombatLockdown() then ClearOverrideBindings(b) end
        ultimoLance = GetTime()
        subirSons()
        if C_Timer then C_Timer.After(21, function() if GetTime() - ultimoLance >= 20 then restaurarSons() end end) end
    end)
    botaoPesca = b
end
local function ligarPesca()
    local W = _G.WorldFrame
    if not W or F.pescaLigada then return end
    F.pescaLigada = true
    W:HookScript("OnMouseDown", function(_, botao)
        if botao ~= "RightButton" or not ligado("pesca") then return end
        if InCombatLockdown and InCombatLockdown() then return end
        local agora = GetTime()
        if agora - cliqueAntes < 0.4 and varaNaMao() then
            prepararPesca()
            if botaoPesca then SetOverrideBindingClick(botaoPesca, true, "BUTTON2", "GuiaForeverPescar") end
            cliqueAntes = 0
        else
            cliqueAntes = agora
        end
    end)
end
F.VaraNaMao = varaNaMao

------------------------------------------------------------------------
-- 1. Marca de missao no inimigo: um ponto de exclamacao dourado em cima da placa do bicho que conta para uma missao sua.
-- Le a dica do proprio jogo (a linha de objetivo que ainda falta). So pendura um quadro nosso por cima: nunca mexe na placa.
------------------------------------------------------------------------
local marcasPlaca = {}
local livresPlaca = {}
local LINHA_OBJETIVO = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestObjective
function F.ContaParaMissao(unit)
    if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then return false end
    if UnitIsPlayer and UnitIsPlayer(unit) then return false end
    local d = chama(C_TooltipInfo.GetUnit, unit)
    local linhas = type(d) == "table" and d.lines
    if type(linhas) ~= "table" then return false end
    -- Em grupo o jogo lista o progresso de cada um, com o nome antes. So conta o seu (Pablo, 21/12: o Rastreador Rocha
    -- Negra seguia marcado porque faltava para o Davi).
    local tipos = Enum and Enum.TooltipDataLineType or {}
    local eu = UnitName and UnitName("player")
    local meu = true
    for i = 2, #linhas do
        local l = linhas[i]
        local txt = type(l) == "table" and l.leftText
        if txt and not secreto(txt) and type(txt) == "string" then
            if tipos.QuestPlayer and l.type == tipos.QuestPlayer then
                local n = txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*([^%-%s]+)")
                meu = not n or n == eu
            elseif tipos.QuestTitle and l.type == tipos.QuestTitle then meu = true
            elseif not meu then -- progresso de um amigo
            elseif LINHA_OBJETIVO and l.type == LINHA_OBJETIVO then
                if l.completed == false then return true end
                local a, b = txt:match("(%d+)/(%d+)")
                if a and tonumber(a) < tonumber(b) then return true end
            else
                local a, b = txt:match("^%s*%- .-(%d+)/(%d+)")
                if a and tonumber(a) < tonumber(b) then return true end
            end
        end
    end
    return false
end
local function marcaDe(unit)
    local placa = C_NamePlate and chama(C_NamePlate.GetNamePlateForUnit, unit)
    if not placa then return end
    local m = table.remove(livresPlaca)
    if not m then
        m = CreateFrame("Frame", nil, UIParent)
        m:SetSize(18, 18)
        m:EnableMouse(false)
        local t = m:CreateTexture(nil, "OVERLAY")
        t:SetAllPoints()
        t:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        m.t = t
    end
    m:ClearAllPoints()
    m:SetPoint("BOTTOM", placa, "TOP", 0, -4)
    m:SetFrameStrata("LOW")
    m:Show()
    return m
end
local function soltarMarca(unit)
    local m = marcasPlaca[unit]
    if m then m:Hide(); m:ClearAllPoints(); livresPlaca[#livresPlaca + 1] = m; marcasPlaca[unit] = nil end
end
function F.ConferirPlaca(unit)
    soltarMarca(unit)
    if not ligado("marca_inimigo") then return end
    if F.ContaParaMissao(unit) then marcasPlaca[unit] = marcaDe(unit) end
end
function F.ConferirPlacas()
    for unit in pairs(marcasPlaca) do soltarMarca(unit) end
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
    for _, p in ipairs(chama(C_NamePlate.GetNamePlates) or {}) do
        local u = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit)
        if u then pcall(F.ConferirPlaca, u) end
    end
end

------------------------------------------------------------------------
-- 17. Bicho raro: aviso no alto da tela, com som, e marca no mapa por 15 minutos.
-- Acha pela placa, pelo alvo, pelo mouse e pelo icone de raro do minimapa (vinheta). Nao repete o mesmo por 2 minutos.
------------------------------------------------------------------------
F.raros = {}
local avisoRaro, vistosRaro = nil, {}
local function posicaoMinha()
    local m = C_Map and chama(C_Map.GetBestMapForUnit, "player")
    local p = m and chama(C_Map.GetPlayerMapPosition, m, "player")
    if not p then return m end
    local x, y = chama(p.GetXY, p)
    return m, x, y
end
-- A faixa no alto da tela. Sem `seg`, fica ate outra chamada (o bicho ainda esta a vista).
function F.FaixaRaro(texto, seg, icone)
    if not avisoRaro then
        avisoRaro = etiqueta(UIParent, "Titulo")
        avisoRaro:SetPoint("TOP", UIParent, "TOP", 0, -150)
        avisoRaro:SetFrameStrata("HIGH")
        avisoRaro:SetHeight(32)
    end
    avisoRaro:Mostrar("|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. (icone or 1) .. ":16|t  " .. texto)
    local meu = {}
    avisoRaro.vez = meu
    if seg and C_Timer then C_Timer.After(seg, function() if avisoRaro.vez == meu then avisoRaro:Hide() end end) end
end
-- Para que lado olhar (Pablo e Davi, 21/12: "devia detectar melhor isso ai", "ta atras de mim"). x = lugar da placa na
-- tela; o jogo nao conta a posicao do bicho aos addons, so a da placa dele.
function F.LadoRaro(x, larg)
    if type(x) ~= "number" or type(larg) ~= "number" or larg <= 0 or x < 0 or x > larg then return "fora da tela: gire a câmera" end
    if x < larg * 0.38 then return "olhe à esquerda" end
    if x > larg * 0.62 then return "olhe à direita" end
    return "olhe no meio da tela"
end
F.raroNaTela = {}
local function lugarDaPlaca(unit)
    local placa = C_NamePlate and chama(C_NamePlate.GetNamePlateForUnit, unit)
    if not placa or not (placa.IsVisible and chama(placa.IsVisible, placa)) then return nil end
    local x, esc, escU = chama(placa.GetCenter, placa), chama(placa.GetEffectiveScale, placa), chama(UIParent.GetEffectiveScale, UIParent)
    if secreto(x) or type(x) ~= "number" or type(esc) ~= "number" or type(escU) ~= "number" or escU == 0 then return nil, true end
    return x * esc / escU
end
function F.OlharRaros()
    for unit, r in pairs(F.raroNaTela) do
        if UnitIsDead and chama(UnitIsDead, unit) == true then F.RaroSumiu(unit, true)
        elseif not UnitExists(unit) then F.RaroSumiu(unit)
        else
            local x, semLugar = lugarDaPlaca(unit)
            F.FaixaRaro(hexDe("titulo") .. "Bicho raro: |r" .. r.nome .. (r.nivel and (hexDe("apoio") .. "  nível " .. r.nivel .. (r.elite and " elite" or "") .. "|r") or "")
                .. hexDe("legenda") .. "  ·  " .. (semLugar and "procure a estrela em cima dele" or F.LadoRaro(x, UIParent:GetWidth())) .. "|r")
            -- Enquanto esta a vista, a estrela do mapa anda com voce: fica no ultimo ponto de onde deu para ver.
            local p = F.raros[1]
            if p and p.nome == r.nome and not p.exato then
                local m, px, py = posicaoMinha()
                if m and px and py then p.mapa, p.x, p.y, p.quando = m, px, py, (time and time()) or 0 end
            end
            return
        end
    end
    if F.relogioRaro then F.relogioRaro:Cancel(); F.relogioRaro = nil end
end
function F.RaroNaPlaca(unit, nome, nivel, elite)
    if F.raroNaTela[unit] or not ligado("raro_aviso") then return end
    local placa = C_NamePlate and chama(C_NamePlate.GetNamePlateForUnit, unit)
    if not placa then return end
    F.livresRaro = F.livresRaro or {}
    local m = table.remove(F.livresRaro)
    if not m then
        m = CreateFrame("Frame", nil, UIParent)
        m:SetSize(34, 34); m:EnableMouse(false)
        m.t = m:CreateTexture(nil, "OVERLAY"); m.t:SetAllPoints()
        m.t:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
    end
    m:ClearAllPoints(); m:SetPoint("BOTTOM", placa, "TOP", 0, 12); m:SetFrameStrata("LOW"); m:Show()
    F.raroNaTela[unit] = { nome = nome, nivel = nivel, elite = elite, marca = m }
    if not F.relogioRaro and C_Timer and C_Timer.NewTicker then F.relogioRaro = C_Timer.NewTicker(0.5, function() pcall(F.OlharRaros) end) end
    F.OlharRaros()
end
-- Um viu, o grupo todo fica sabendo (Pablo, 21/12: o Davi e a Lara foram avisados e ele nao). So entre quem tem o Guia.
-- Mensagem: "A;nome;nivel;elite;mapa;x;y" (x e y de 0 a 10000) ou "M;nome" (morreu: tira a estrela do mapa).
F.PREFIXO_RARO = "GuiaRaro"
function F.ContarRaro(msg)
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage and type(IsInGroup) == "function" and IsInGroup()) then return end
    pcall(C_ChatInfo.SendAddonMessage, F.PREFIXO_RARO, msg, chama(IsInRaid) and "RAID" or "PARTY")
end
function F.EsquecerRaro(nome)
    for k = #F.raros, 1, -1 do if F.raros[k].nome == nome then table.remove(F.raros, k) end end
end
function F.OuvirRaro(prefixo, msg, canal, remetente)
    if secreto(prefixo) or secreto(msg) or secreto(remetente) or prefixo ~= F.PREFIXO_RARO or type(msg) ~= "string" then return end
    if canal ~= "PARTY" and canal ~= "RAID" then return end
    local de = type(remetente) == "string" and remetente:match("^([^%-%s]+)")
    if not de or de == UnitName("player") or not ligado("raro_aviso") then return end
    local morto = msg:match("^M;([^;|]+)$")
    if morto then F.EsquecerRaro(morto) return end
    local nome, nivel, elite, mapa, x, y = msg:match("^A;([^;|]+);(%d+);([01]);(%d+);(%d+);(%d+)$")
    if not nome or #nome > 80 then return end
    nivel, mapa, x, y = tonumber(nivel), tonumber(mapa), tonumber(x) / 10000, tonumber(y) / 10000
    if x > 1 or y > 1 then return end
    local agora = (GetTime and GetTime()) or 0
    if vistosRaro[nome] and agora - vistosRaro[nome] < 120 then return end      -- eu tambem vi, ou outro amigo ja contou
    vistosRaro[nome] = agora
    table.insert(F.raros, 1, { nome = nome, mapa = mapa, x = x, y = y, de = de, quando = (time and time()) or 0 })
    while #F.raros > 20 do table.remove(F.raros) end
    if (posicaoMinha()) ~= mapa then return end      -- em outra zona: so a estrela no mapa de la
    F.FaixaRaro(hexDe("titulo") .. de .. " viu um bicho raro: |r" .. nome .. (nivel > 0 and (hexDe("apoio") .. "  nível " .. nivel .. (elite == "1" and " elite" or "") .. "|r") or "")
        .. hexDe("legenda") .. "  ·  marcado no mapa|r", 10)
    if PlaySound and ligado("raro_som") then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959) end
    dizer(de .. " viu um bicho raro: " .. nome .. ". Marquei no mapa.")
end
do
    local ouvido = CreateFrame("Frame")
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, F.PREFIXO_RARO) end
    pcall(ouvido.RegisterEvent, ouvido, "CHAT_MSG_ADDON")
    ouvido:SetScript("OnEvent", function(_, _, ...) pcall(F.OuvirRaro, ...) end)
end
-- Ponto do grupo (Davi e Pablo na chamada, 21/12: "nao sei como pinga no mapa", "com o Guia da pra fazer"): Shift + clique
-- no mapa grande marca um lugar e o grupo todo ve, com o nome de quem marcou. Clicar na marca leva ate la.
-- Um ponto por pessoa, por 10 minutos. Mensagem: "P;mapa;x;y" (x e y de 0 a 10000) ou "X" (tirou).
F.PREFIXO_PONTO = "GuiaPonto"
F.pontos, F.pontosVez = {}, 0
local function contarPonto(msg)
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage and type(IsInGroup) == "function" and chama(IsInGroup)) then return end
    pcall(C_ChatInfo.SendAddonMessage, F.PREFIXO_PONTO, msg, chama(IsInRaid) and "RAID" or "PARTY")
end
-- "230 m ao norte" (nil quando nao da para medir). O mapa e uma vez e meia mais largo que alto.
function F.OndeFica(mapa, x, y)
    local m, px, py = posicaoMinha()
    if m ~= mapa or type(px) ~= "number" or type(py) ~= "number" or secreto(px) or secreto(py) then return nil end
    local lado
    local dx, dy = (x - px) * 1.5, y - py
    local ns_, lo = dy < 0 and "norte" or "sul", dx < 0 and "oeste" or "leste"
    if math.abs(dx) > 2.4 * math.abs(dy) then lado = "a " .. lo elseif math.abs(dy) > 2.4 * math.abs(dx) then lado = "ao " .. ns_
    else lado = "a " .. (dy < 0 and "nor" or "su") .. (dy < 0 and (dx < 0 and "oeste" or "deste") or (dx < 0 and "doeste" or "deste")) end
    local metros
    if C_Map.GetWorldPosFromMapPos and CreateVector2D then
        local _, a = chama(C_Map.GetWorldPosFromMapPos, mapa, CreateVector2D(x, y))
        local _, b = chama(C_Map.GetWorldPosFromMapPos, mapa, CreateVector2D(px, py))
        if a and b then
            local ax, ay = a:GetXY()
            local bx, by = b:GetXY()
            metros = math.floor(math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) * 0.9144 + 0.5)
        end
    end
    return (metros and (metros .. " m ") or "") .. lado, metros
end
function F.MarcarPonto(mapa, x, y)
    local eu = UnitName("player")
    local p = F.pontos[eu]
    F.pontosVez = F.pontosVez + 1
    -- Shift + clique em cima da propria marca tira.
    if p and p.mapa == mapa and math.abs(p.x - x) < 0.015 and math.abs(p.y - y) < 0.02 then
        F.pontos[eu] = nil
        contarPonto("X")
        return false
    end
    F.pontos[eu] = { mapa = mapa, x = x, y = y, meu = true, quando = (time and time()) or 0 }
    contarPonto(string.format("P;%d;%d;%d", mapa, math.floor(x * 10000), math.floor(y * 10000)))
    if PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.MAP_PING) or 3175) end
    return true
end
function F.OuvirPonto(prefixo, msg, canal, remetente)
    if secreto(prefixo) or secreto(msg) or secreto(remetente) or prefixo ~= F.PREFIXO_PONTO or type(msg) ~= "string" then return end
    if canal ~= "PARTY" and canal ~= "RAID" then return end
    local de = type(remetente) == "string" and remetente:match("^([^%-%s]+)")
    if not de or de == UnitName("player") or not ligado("mapa_ponto") then return end
    if msg == "X" then F.pontos[de] = nil; F.pontosVez = F.pontosVez + 1 return end
    local mapa, x, y = msg:match("^P;(%d+);(%d+);(%d+)$")
    mapa, x, y = tonumber(mapa), (tonumber(x) or 20000) / 10000, (tonumber(y) or 20000) / 10000
    if not mapa or x > 1 or y > 1 then return end
    F.pontos[de] = { mapa = mapa, x = x, y = y, quando = (time and time()) or 0 }
    F.pontosVez = F.pontosVez + 1
    local agora = (GetTime and GetTime()) or 0
    F._pontoAviso = F._pontoAviso or {}
    if agora - (F._pontoAviso[de] or -99) < 3 then return end      -- clicou varias vezes: a marca anda, o aviso nao repete
    F._pontoAviso[de] = agora
    local info = C_Map and chama(C_Map.GetMapInfo, mapa)
    local onde = F.OndeFica(mapa, x, y) or (info and info.name and ("em " .. info.name)) or "no mapa"
    -- O aviso de um bicho raro a vista vale mais: nao passa por cima dele.
    if not next(F.raroNaTela) then F.FaixaRaro(hexDe("titulo") .. de .. "|r marcou um ponto" .. hexDe("legenda") .. "  ·  " .. onde .. "  ·  abra o mapa (M)|r", 7, 3) end
    if PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.MAP_PING) or 3175) end
end
-- Quem saiu do grupo leva a marca junto.
function F.LimparPontos()
    local eu, tem = UnitName("player"), {}
    for k = 1, 40 do
        for _, g in ipairs({ "party", "raid" }) do
            local n = (g == "raid" or k <= 4) and chama(UnitName, g .. k)
            if type(n) == "string" and not secreto(n) then tem[n:match("^([^%-%s]+)") or n] = true end
        end
    end
    for n in pairs(F.pontos) do if n ~= eu and not tem[n] then F.pontos[n] = nil; F.pontosVez = F.pontosVez + 1 end end
end
function F.CliqueMapa(rolo, botao)
    if botao ~= "LeftButton" or not (IsShiftKeyDown and IsShiftKeyDown()) or not ligado("mapa_ponto") then return end
    local mapa = chama(_G.WorldMapFrame.GetMapID, _G.WorldMapFrame)
    local info = mapa and C_Map and chama(C_Map.GetMapInfo, mapa)
    if not info or (info.mapType or 0) < 3 then return end      -- no continente o clique do jogo entra na zona
    local x, y = chama(rolo.GetNormalizedCursorPosition, rolo)
    if type(x) ~= "number" or type(y) ~= "number" or x < 0 or y < 0 or x > 1 or y > 1 then return end
    F.MarcarPonto(mapa, x, y)
end
do
    local ouvido = CreateFrame("Frame")
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, F.PREFIXO_PONTO) end
    pcall(ouvido.RegisterEvent, ouvido, "CHAT_MSG_ADDON"); pcall(ouvido.RegisterEvent, ouvido, "GROUP_ROSTER_UPDATE")
    ouvido:SetScript("OnEvent", function(_, evento, ...)
        if evento == "CHAT_MSG_ADDON" then pcall(F.OuvirPonto, ...) else pcall(F.LimparPontos) end
    end)
end
function F.RaroSumiu(unit, morreu)
    local r = F.raroNaTela[unit]
    if not r then return end
    morreu = morreu or (UnitIsDead and chama(UnitIsDead, unit) == true)
    if morreu then F.EsquecerRaro(r.nome); F.ContarRaro("M;" .. r.nome) end
    F.raroNaTela[unit] = nil
    r.marca:Hide(); r.marca:ClearAllPoints(); F.livresRaro[#F.livresRaro + 1] = r.marca
    if morreu then if avisoRaro then avisoRaro.vez = nil; avisoRaro:Hide() end
    else F.FaixaRaro(r.nome .. hexDe("legenda") .. "  saiu de vista  ·  marquei no mapa onde você estava|r", 6) end
end
function F.AvisarRaro(nome, nivel, elite, mapa, x, y)
    if not ligado("raro_aviso") or not nome or secreto(nome) then return end
    local agora = (GetTime and GetTime()) or 0
    if vistosRaro[nome] and agora - vistosRaro[nome] < 120 then return end
    vistosRaro[nome] = agora
    local exato = mapa and x and y and true or nil      -- so o icone do minimapa diz onde o bicho esta de verdade
    if not exato then mapa, x, y = posicaoMinha() end
    if mapa and x and y then
        table.insert(F.raros, 1, { nome = nome, mapa = mapa, x = x, y = y, exato = exato, quando = (time and time()) or 0 })
        while #F.raros > 20 do table.remove(F.raros) end
        F.ContarRaro(string.format("A;%s;%d;%d;%d;%d;%d", nome, nivel or 0, elite and 1 or 0, mapa, math.floor(x * 10000), math.floor(y * 10000)))
    end
    F.FaixaRaro(hexDe("titulo") .. "Bicho raro perto: |r" .. nome
        .. (nivel and (hexDe("apoio") .. "  nível " .. nivel .. (elite and " elite" or "") .. "|r") or "")
        .. hexDe("legenda") .. "  ·  marcado no mapa|r", 8)
    if PlaySound and ligado("raro_som") then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959) end
    dizer("Bicho raro perto: " .. nome .. ". Marquei no mapa.")
end
function F.ConferirRaro(unit)
    if not UnitExists or not UnitExists(unit) or (UnitIsDead and UnitIsDead(unit)) then return end
    local c = chama(UnitClassification, unit)
    if secreto(c) or (c ~= "rare" and c ~= "rareelite") then return end
    local nome = chama(UnitName, unit)
    local nivel = chama(UnitLevel, unit)
    if not nome or secreto(nome) then return end
    nivel = not secreto(nivel) and type(nivel) == "number" and nivel > 0 and nivel or nil
    F.AvisarRaro(nome, nivel, c == "rareelite")
    -- Voltou a aparecer dentro dos 2 minutos: sem som de novo, mas a faixa e a estrela voltam.
    if type(unit) == "string" and unit:find("^nameplate") then F.RaroNaPlaca(unit, nome, nivel, c == "rareelite") end
end
function F.ConferirVinhetas()
    local VI = C_VignetteInfo
    if not (VI and VI.GetVignettes and VI.GetVignetteInfo) then return end
    local m = C_Map and chama(C_Map.GetBestMapForUnit, "player")
    for _, guid in ipairs(chama(VI.GetVignettes) or {}) do
        local info = chama(VI.GetVignetteInfo, guid)
        local atlas = type(info) == "table" and info.atlasName
        if type(atlas) == "string" and not secreto(atlas) and (atlas:find("Kill") or atlas:find("Rare")) and info.name then
            local pos = m and VI.GetVignettePosition and chama(VI.GetVignettePosition, guid, m)
            local x, y
            if pos then x, y = chama(pos.GetXY, pos) end
            F.AvisarRaro(info.name, nil, atlas:find("Elite") ~= nil, m, x, y)
        end
    end
end

------------------------------------------------------------------------
-- 10. Barcos e zepelins no mapa: onde fica cada cais e para onde vai. Fatos do jogo, conferidos a mao.
------------------------------------------------------------------------
-- { mapa, x, y, "para onde", "barco" ou "zepelim", lado (1 Alianca, 2 Horda, 0 todos) }
F.CAIS = {
    { 1437, 0.051, 0.634, "Theramore", "barco", 1 }, { 1437, 0.046, 0.570, "Auberdine", "barco", 1 },
    { 1439, 0.324, 0.438, "Menethil", "barco", 1 }, { 1439, 0.309, 0.412, "Rut'theran", "barco", 1 },
    { 1438, 0.550, 0.936, "Auberdine", "barco", 1 }, { 1445, 0.716, 0.564, "Menethil", "barco", 1 },
    { 1434, 0.258, 0.731, "Vila Catraca", "barco", 0 }, { 1413, 0.637, 0.386, "Baía do Saque", "barco", 0 },
    { 1411, 0.508, 0.136, "Cidade Baixa", "zepelim", 2 }, { 1411, 0.506, 0.126, "Grom'gol", "zepelim", 2 },
    { 1420, 0.607, 0.587, "Orgrimmar", "zepelim", 2 }, { 1420, 0.619, 0.590, "Grom'gol", "zepelim", 2 },
    { 1434, 0.316, 0.292, "Orgrimmar e Cidade Baixa", "zepelim", 2 },
}
local function ligarMapaExtras()
    local W = _G.WorldMapFrame
    local tela = W and W.ScrollContainer and W.ScrollContainer.Child
    if not tela or F.camadaExtras then return end
    local q = CreateFrame("Frame", nil, tela)
    q:SetAllPoints(tela)
    q:SetFrameLevel((tela:GetFrameLevel() or 0) + 2120)
    F.camadaExtras = q
    local pinos = {}
    local function pino(i)
        local b = pinos[i]
        if b then return b end
        b = CreateFrame("Frame", nil, q)
        b:SetSize(20, 20)
        b.t = b:CreateTexture(nil, "OVERLAY"); b.t:SetAllPoints()
        b:EnableMouse(true)
        b:SetScript("OnEnter", function(self)
            if not self.dica then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.dica[1], 1, 0.82, 0)
            if self.dica[2] then GameTooltip:AddLine(self.dica[2], 1, 1, 1, true) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnMouseUp", function(self, botao) if self.clique and botao == "LeftButton" then pcall(self.clique) end end)
        b.nome = V().Texto(b, "Apoio", V().cor.titulo, "CENTER"); b.nome:SetPoint("TOP", b, "BOTTOM", 0, 1)
        pcall(b.nome.SetShadowColor, b.nome, 0, 0, 0, 1); pcall(b.nome.SetShadowOffset, b.nome, 1, -1)
        pinos[i] = b
        return b
    end
    if W.ScrollContainer.HookScript then pcall(W.ScrollContainer.HookScript, W.ScrollContainer, "OnMouseDown", function(self, botao) pcall(F.CliqueMapa, self, botao) end) end
    local espera, ultimo = 0, nil
    q:SetScript("OnUpdate", function(_, passou)
        espera = espera - passou
        if espera > 0 then return end
        espera = 0.5
        local m = chama(W.GetMapID, W)
        local e = tonumber((chama(W.ScrollContainer.GetCanvasScale, W.ScrollContainer))) or 1
        if e <= 0 then e = 1 end
        local chave = F.pontosVez .. ":" .. (next(F.pontos) and math.floor(((time and time()) or 0) / 60) or 0) .. ":" .. tostring(m) .. ":" .. e .. ":" .. #F.raros .. ":" .. tostring(F.raros[1] and F.raros[1].quando) .. ":" .. (#F.raros > 0 and math.floor(((time and time()) or 0) / 60) or 0) .. tostring(ligado("barcos_mapa")) .. tostring(ligado("raro_aviso"))
        if chave == ultimo then return end
        ultimo = chave
        local w, h, n = q:GetWidth(), q:GetHeight(), 0
        local lado = (UnitFactionGroup and UnitFactionGroup("player") == "Horde") and 2 or 1
        if ligado("barcos_mapa") then
            for _, c in ipairs(F.CAIS) do
                if c[1] == m and (c[6] == 0 or c[6] == lado) then
                    n = n + 1
                    local b = pino(n)
                    b.t:SetTexture(c[5] == "zepelim" and "Interface\\Icons\\INV_Misc_Bomb_04" or "Interface\\Icons\\INV_Misc_Anchor")
                    if b.t.SetTexCoord then b.t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
                    b:SetScale(1 / e); b:ClearAllPoints(); b:SetPoint("CENTER", q, "TOPLEFT", c[2] * w * e, -c[3] * h * e)
                    b.dica = { (c[5] == "zepelim" and "Zepelim para " or "Barco para ") .. c[4], "Espere no cais: ele chega a cada poucos minutos e leva você de graça." }
                    b:Show()
                end
            end
        end
        if ligado("raro_aviso") then
            local agora = (time and time()) or 0
            for _, r in ipairs(F.raros) do
                if r.mapa == m and agora - r.quando < 900 then
                    n = n + 1
                    local b = pino(n)
                    b.t:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
                    if b.t.SetTexCoord then b.t:SetTexCoord(0, 1, 0, 1) end
                    b:SetScale(1 / e); b:ClearAllPoints(); b:SetPoint("CENTER", q, "TOPLEFT", r.x * w * e, -r.y * h * e)
                    local min = math.floor((agora - r.quando) / 60)
                    b.dica = { "Bicho raro: " .. r.nome, (r.exato and "Visto aqui " or r.de and (r.de .. " estava aqui quando ele apareceu, ") or "Você estava aqui quando ele apareceu, ") .. (min < 1 and "agora há pouco" or ("há " .. min .. " min")) .. "." }
                    b:Show()
                end
            end
        end
        for i = 1, n do pinos[i].clique = nil; pinos[i].nome:SetText("") end
        if ligado("mapa_ponto") then
            local agora = (time and time()) or 0
            for nome, p in pairs(F.pontos) do
                if agora - p.quando >= 600 then F.pontos[nome] = nil
                elseif p.mapa == m then
                    n = n + 1
                    local b = pino(n)
                    b.t:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_3")
                    if b.t.SetTexCoord then b.t:SetTexCoord(0, 1, 0, 1) end
                    b:SetScale(1 / e); b:ClearAllPoints(); b:SetPoint("CENTER", q, "TOPLEFT", p.x * w * e, -p.y * h * e)
                    b.nome:SetText(p.meu and "Você" or nome)
                    local onde = F.OndeFica(p.mapa, p.x, p.y)
                    b.dica = { p.meu and "Sua marca" or ("Marca de " .. nome), (onde and (onde .. ". ") or "") .. "Clique: caminho até aqui." .. (p.meu and " Shift + clique: tirar." or "") }
                    b.clique = function()
                        if p.meu and IsShiftKeyDown and IsShiftKeyDown() then F.MarcarPonto(p.mapa, p.x, p.y)
                        elseif ns.Caminho and ns.Caminho.IrPara then ns.Caminho.IrPara(p.mapa, p.x, p.y, p.meu and "sua marca" or ("marca de " .. nome)) end
                    end
                    b:Show()
                end
            end
        end
        for i = n + 1, #pinos do pinos[i]:Hide() end
    end)
end

------------------------------------------------------------------------
-- Eventos
------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, nome in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_MONEY", "MERCHANT_SHOW", "LOOT_READY", "UI_ERROR_MESSAGE",
    "PLAYER_REGEN_ENABLED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "VIGNETTE_MINIMAP_UPDATED", "VIGNETTES_UPDATED", "SKILL_LINES_CHANGED", "ADDON_LOADED", "TRAIT_CONFIG_UPDATED", "PLAYER_LOGOUT", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_GREETING", "QUEST_LOG_UPDATE", "PLAYER_LEVEL_UP" }) do
    pcall(ev.RegisterEvent, ev, nome)
end
local ganchoLista = false
local esperaRegistro = false
ev:SetScript("OnEvent", function(_, evento, a1, a2, ...)
    if evento == "PLAYER_ENTERING_WORLD" then
        pcall(F.GuardarOuro)
        pcall(ligarMochila)
        pcall(ligarMapa)
        pcall(ligarColeta)
        pcall(ligarPesca)
        pcall(ligarMapaExtras)
        if C_Timer then C_Timer.After(6, function() pcall(F.ConferirGrau) end) end
        if not ganchoLista and hooksecurefunc and type(_G.QuestLogQuests_Update) == "function" then
            ganchoLista = true
            hooksecurefunc("QuestLogQuests_Update", function() pcall(selosDoRegistro) end)
        end
    elseif evento == "PLAYER_MONEY" then
        pcall(F.GuardarOuro)
    elseif evento == "MERCHANT_SHOW" then
        pcall(F.Consertar)
    elseif evento == "LOOT_READY" then
        pcall(sacarTudo, a1)
    elseif evento == "UI_ERROR_MESSAGE" then
        local msg = a2 or a1
        if type(msg) == "string" and not secreto(msg) and (msg == _G.ERR_INV_FULL or msg == _G.ERR_BAG_FULL) then pcall(bolsaEncheu) end
    elseif evento == "AUCTION_HOUSE_SHOW" then
        if C_Timer then C_Timer.After(0.3, function() pcall(leilaoAbriu) end) else pcall(leilaoAbriu) end
    elseif evento == "AUCTION_HOUSE_CLOSED" then
        pedido = nil
        if janelaCompras then janelaCompras:Hide() end
    elseif evento == "NAME_PLATE_UNIT_ADDED" then
        pcall(F.ConferirPlaca, a1); pcall(F.ConferirRaro, a1)
    elseif evento == "NAME_PLATE_UNIT_REMOVED" then
        pcall(soltarMarca, a1); pcall(F.RaroSumiu, a1)
    elseif evento == "PLAYER_TARGET_CHANGED" then
        pcall(F.ConferirRaro, "target")
    elseif evento == "UPDATE_MOUSEOVER_UNIT" then
        pcall(F.ConferirRaro, "mouseover")
    elseif evento == "VIGNETTE_MINIMAP_UPDATED" or evento == "VIGNETTES_UPDATED" then
        pcall(F.ConferirVinhetas)
    elseif evento == "ADDON_LOADED" then
        pcall(ligarTalentos)
    elseif evento == "TRAIT_CONFIG_UPDATED" then
        if C_Timer then C_Timer.After(0.3, function() pcall(F.ArrumarAnel) end) end
    elseif evento == "PLAYER_LOGOUT" then
        pcall(restaurarSons)
    elseif evento == "SKILL_LINES_CHANGED" then
        if C_Timer then C_Timer.After(1, function() pcall(F.ConferirGrau) end) end
    elseif evento == "PLAYER_REGEN_ENABLED" then
        if esperaLuta then esperaLuta = false; pcall(F.AbrirBolsa) end
    elseif evento == "QUEST_DETAIL" or evento == "QUEST_PROGRESS" or evento == "QUEST_COMPLETE" or evento == "QUEST_GREETING" then
        if C_Timer then C_Timer.After(0, function() pcall(seloDaJanela) end) else pcall(seloDaJanela) end
    elseif evento == "QUEST_LOG_UPDATE" or evento == "PLAYER_LEVEL_UP" then
        if evento == "PLAYER_LEVEL_UP" then
            local args = { a1, a2, ... }
            if C_Timer then C_Timer.After(1, function() pcall(F.MostrarNivel, unpack(args)) end) end
        end
        -- Junta varios avisos seguidos numa conta so.
        if not esperaRegistro and C_Timer then
            esperaRegistro = true
            C_Timer.After(0.5, function() esperaRegistro = false; pcall(F.ArrumarBotaoCinzas); pcall(selosDoRegistro); pcall(F.ConferirPlacas) end)
        end
    end
end)

------------------------------------------------------------------------
-- 18. Lista de missoes do Guia (Pablo, 20/12: "essa ai era pra ser nossa tambem"). Fica no lugar da lista do jogo e da
-- do Questie, no desenho das outras janelas. Tres blocos: prontas para entregar, nesta zona (da mais perto para a mais
-- longe) e outras zonas fechadas. Cada missao: bolinha e palavra da dificuldade, nivel pequeno, objetivos com o numero
-- a direita (o que ja foi feito some). Clique leva ate o objetivo ou ate quem recebe; botao direito abre o menu (compartilhar, seguir, diario).
------------------------------------------------------------------------
do
    local LARG = 330
    local janela, pool, entradas, inicio = nil, {}, {}, 0
    local BOLA = { fazer = "Interface\\COMMON\\Indicator-Green", atencao = "Interface\\COMMON\\Indicator-Yellow",
        ruim = "Interface\\COMMON\\Indicator-Red", cinza = "Interface\\COMMON\\Indicator-Gray" }

    local function Q() return C_QuestLog end
    local function pc(f, ...) if type(f) ~= "function" then return nil end local ok, a, b = pcall(f, ...) if ok then return a, b end end

    -- Dificuldade em palavras: a cor da missao vira bolinha e palavra, nunca o nome todo pintado.
    function F.DificuldadeMissao(nivelM, nivel)
        nivel = nivel or UnitLevel("player") or 1
        local faixa = tonumber((pc(UnitQuestTrivialLevelRange, "player"))) or 5
        local d = (nivelM or nivel) - nivel
        if nivelM and nivelM > 0 and nivelM < nivel - faixa then return "cinza", "sem experiência", { 0.6, 0.6, 0.6 } end
        if d >= 5 then return "ruim", "muito difícil", { 1, 0.38, 0.38 } end
        if d >= 3 then return "atencao", "difícil", { 1, 0.6, 0.25 } end
        if d >= -2 then return "atencao", "normal", { 1, 0.82, 0.25 } end
        return "fazer", "fácil", { 0.35, 0.88, 0.48 }
    end

    -- "Pata de Mordente: 0/1" ou "0/1 Pata de Mordente" -> "Pata de Mordente", "0/1".
    function F.PartesObjetivo(o)
        local t = tostring(o.text or "")
        local nome = t:gsub("^%s*%d+%s*/%s*%d+%s*", ""):gsub("%s*:%s*%d+%s*/%s*%d+%s*$", "")
        local conta
        if (o.numRequired or 0) > 1 or o.type == "monster" or o.type == "item" then
            conta = (o.numFulfilled or 0) .. "/" .. (o.numRequired or 0)
        end
        if nome == "" then nome = t end
        return nome, conta
    end

    local function curto(t, n)
        t = tostring(t or ""):gsub("%s+", " "):gsub("^%s+", "")
        if #t <= n then return t end
        local c = t:sub(1, n):gsub("%s+%S*$", "")
        return c .. "…"
    end

    -- So as missoes marcadas para acompanhar no diario/mapa (a caixinha do jogo), como a lista do proprio jogo faz
    -- (Pablo, 20/12: "tiro a selecao no mapa e ela nao some"). Se o jogo nao disser, mostra todas.
    function F.MissaoSeguidaNoJogo(id, indice)
        -- A missao ativa (a selecionada no mapa, ou a que voce seguiu na nossa lista) aparece mesmo sem a caixinha.
        if F.seguindo == id then return true end
        if C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
            local ok, ativa = pcall(C_SuperTrack.GetSuperTrackedQuestID)
            if ok and ativa == id then return true end
        end
        local QL = Q()
        if QL and QL.GetQuestWatchType then
            local ok, tipo = pcall(QL.GetQuestWatchType, id)
            if ok then return tipo ~= nil end
        end
        if QL and QL.IsQuestWatched then
            local ok, sim = pcall(QL.IsQuestWatched, id)
            if ok and sim ~= nil then return sim and true or false end
        end
        if IsQuestWatched and indice then
            local ok, sim = pcall(IsQuestWatched, indice)
            if ok and sim ~= nil then return sim and true or false end
        end
        return true
    end

    -- As missoes do diario, ja com tudo o que a lista mostra.
    function F.MissoesAgora()
        local QL = Q()
        if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo) then return {} end
        local nivel = UnitLevel("player") or 1
        local C = ns.Caminho
        local mapa = C_Map and pc(C_Map.GetBestMapForUnit, "player")
        local aqui = {}
        for _, q in ipairs((mapa and pc(QL.GetQuestsOnMap, mapa)) or {}) do if q.questID then aqui[q.questID] = true end end
        local zonaAqui = pc(GetZoneText) or ""
        F._zonaAqui = zonaAqui
        local r, zona = {}, nil
        local n = pc(QL.GetNumQuestLogEntries) or 0
        for i = 1, n do
            local info = pc(QL.GetInfo, i)
            if type(info) == "table" then
                if info.isHeader then zona = info.title
                elseif not info.isHidden and info.questID and info.questID > 0 and F.MissaoSeguidaNoJogo(info.questID, i) then
                    local id = info.questID
                    local m = { id = id, nome = info.title or ("missão " .. id), nivel = info.level or 0, zona = zona or "Outras", indice = i }
                    m.pronta = pc(QL.ReadyForTurnIn, id) == true or pc(QL.IsComplete, id) == true
                    m.estado, m.palavra, m.cor = F.DificuldadeMissao(m.nivel, nivel)
                    local d2 = pc(QL.GetDistanceSqToQuest, id)
                    m.dist = type(d2) == "number" and d2 >= 0 and math.sqrt(d2) or nil
                    m.aqui = aqui[id] or m.zona == zonaAqui
                    local dados = C and C.Missao and C.Missao(id)
                    m.tag = (dados and dados.grupo == "masmorra" and "Masmorra") or (dados and dados.grupo == "raide" and "Raide")
                        or ((info.suggestedGroup or 0) > 1 and ("Grupo de " .. info.suggestedGroup)) or nil
                    m.objs = {}
                    local link, tex = pc(GetQuestLogSpecialItemInfo, i)
                    if link then m.item, m.itemIc = link, tex end
                    for _, o in ipairs(pc(QL.GetQuestObjectives, id) or {}) do
                        if not o.finished then
                            local nome, conta = F.PartesObjetivo(o)
                            m.objs[#m.objs + 1] = { nome = nome, conta = conta, feito = o.numFulfilled, total = o.numRequired }
                        end
                    end
                    if not m.pronta and #m.objs == 0 then
                        local _, texto = pc(GetQuestLogQuestText, i)
                        m.texto = texto
                    end
                    if m.pronta and C and C.QuemRecebe then
                        local okQ, o, metros = pcall(C.QuemRecebe, id)
                        if okQ then
                            m.recebe = o
                            m.quem = o and C.NomeNPC and C.NomeNPC(o)
                            m.metros = metros
                        end
                        -- Dentro de masmorra o jogo nao da a posicao e o Guia nao acha o NPC: vale o ultimo nome visto.
                        F._quem = F._quem or {}
                        if m.quem then F._quem[id] = { m.quem, o } elseif F._quem[id] then m.quem, m.recebe = F._quem[id][1], F._quem[id][2] end
                    end
                    r[#r + 1] = m
                end
            end
        end
        return r
    end

    -- Monta as linhas na ordem: prontas, nesta zona, outras zonas (fechadas).
    local function km(metros)
        if not metros then return nil end
        if metros >= 1000 then return (string.format("%.1f", metros / 1000):gsub("%.", ",")) .. " km" end
        return metros .. " m"
    end
    -- O que fazer, numa linha: a primeira coisa que falta (ou a quem entregar) e o numero.
    local function oQueFazer(m)
        if m.pronta then
            return m.quem and ("Entregar a " .. m.quem) or ("Entregar em " .. (m.zona or "?")), km(m.metros), true
        end
        local o = m.objs[1]
        if o then return o.nome, o.conta end
        if m.texto then return curto(m.texto, 40) end
        return "Abra no diário para ver o que fazer"
    end
    F.OQueFazerMissao = oQueFazer

    -- Zonas fechadas pelo jogador (todas comecam abertas; a de "sem experiencia" comeca fechada).
    local CINZA = "Sem experiência (já ficaram fáceis)"
    local function fechada(z)
        local f = MagoGuiaDB and MagoGuiaDB.missoesFechadas
        if f and f[z] ~= nil then return f[z] end
        return z == CINZA
    end
    function F.AlternarZonaMissoes(z)
        MagoGuiaDB = MagoGuiaDB or {}
        MagoGuiaDB.missoesFechadas = MagoGuiaDB.missoesFechadas or {}
        MagoGuiaDB.missoesFechadas[z] = not fechada(z)
    end

    -- Quanto cada amigo do grupo ja fez de cada missao (Pablo, 21/12: "antes mostrava, no Questie"). Os Guias contam uns
    -- aos outros: "P;id=3/10,0/8;id=ok;id=x" (ok = pronta, x = largou ou entregou); "Z" no lugar do P = comeca do zero;
    -- "?" = cheguei agora, me contem. So em grupo de ate 5.
    F.PREFIXO_MISSAO = "GuiaMissao"
    F.amigosMissao = {}
    local mandado = {}
    local function noGrupo() return type(IsInGroup) == "function" and chama(IsInGroup) and not chama(IsInRaid) and true or false end
    function F.NomesDoGrupo()
        local t = {}
        for k = 1, 4 do
            local n = UnitName and chama(UnitName, "party" .. k)
            -- Aqui o personagem tem sobrenome: a mensagem chega como "Maglaive Larry", o UnitName da so "Maglaive".
            n = type(n) == "string" and not secreto(n) and n:match("^([^%-%s]+)") or nil
            if n then t[#t + 1] = n; t[n] = "party" .. k end
        end
        return t
    end
    function F.MeuProgresso()
        local QL, r = Q(), {}
        if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo) then return r end
        for i = 1, pc(QL.GetNumQuestLogEntries) or 0 do
            local info = pc(QL.GetInfo, i)
            local id = type(info) == "table" and not info.isHeader and not info.isHidden and info.questID
            if id and id > 0 then
                if pc(QL.ReadyForTurnIn, id) == true or pc(QL.IsComplete, id) == true then r[id] = "ok"
                else
                    local p = {}
                    for _, o in ipairs(pc(QL.GetQuestObjectives, id) or {}) do
                        local f, t = tonumber(o.numFulfilled) or 0, tonumber(o.numRequired) or 0
                        if t < 1 then t = 1 end
                        if o.finished then f = t end
                        p[#p + 1] = f .. "/" .. t
                    end
                    r[id] = #p > 0 and table.concat(p, ",") or "0/1"
                end
            end
        end
        return r
    end
    -- So o que mudou desde a ultima vez; com `tudo`, a lista inteira. Pedacos de ate 230 letras, um a cada meio segundo.
    function F.ContarMissoes(tudo)
        if not noGrupo() or not ligado("missoes_amigos") or not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return 0 end
        local agora, partes = F.MeuProgresso(), {}
        if tudo then mandado = {} end
        for id, s in pairs(agora) do if mandado[id] ~= s then partes[#partes + 1] = id .. "=" .. s end end
        for id in pairs(mandado) do if not agora[id] then partes[#partes + 1] = id .. "=x" end end
        mandado = agora
        local msgs, m = {}, nil
        for _, p in ipairs(partes) do
            if not m then m = ((tudo and #msgs == 0) and "Z;" or "P;") .. p
            elseif #m + #p > 229 then msgs[#msgs + 1] = m; m = "P;" .. p
            else m = m .. ";" .. p end
        end
        if m then msgs[#msgs + 1] = m elseif tudo then msgs[1] = "Z;" end
        for k, texto in ipairs(msgs) do
            local function ir() if noGrupo() then pcall(C_ChatInfo.SendAddonMessage, F.PREFIXO_MISSAO, texto, "PARTY") end end
            if k == 1 or not C_Timer then ir() else C_Timer.After((k - 1) * 0.5, ir) end
        end
        return #msgs
    end
    function F.OuvirMissoes(prefixo, msg, canal, remetente)
        if secreto(prefixo) or secreto(msg) or secreto(remetente) or prefixo ~= F.PREFIXO_MISSAO or type(msg) ~= "string" or canal ~= "PARTY" then return end
        local de = type(remetente) == "string" and remetente:match("^([^%-%s]+)")
        if not de or de == UnitName("player") then return end
        if msg == "?" then return "contar" end
        local tipo, resto = msg:match("^([ZP]);(.*)$")
        if not tipo then return end
        if tipo == "Z" or not F.amigosMissao[de] then F.amigosMissao[de] = {} end
        for id, s in resto:gmatch("(%d+)=([%d/,okx]+)") do
            id = tonumber(id)
            if s == "x" then F.amigosMissao[de][id] = nil
            elseif s == "ok" then F.amigosMissao[de][id] = { pronta = true }
            else
                local l = {}
                for f, t in s:gmatch("(%d+)/(%d+)") do l[#l + 1] = { tonumber(f), tonumber(t) } end
                if #l > 0 then F.amigosMissao[de][id] = l end
            end
        end
        return "pintar"
    end
    -- O proprio jogo conta o progresso do grupo (e a dica que aparece no bicho), sem o amigo precisar do Guia. Vale
    -- primeiro; as mensagens entre os Guias ficam para quando ele nao disser (Pablo, 21/12: "nao ta mostrando").
    function F.ProgressoJogo(id)
        local tipos = Enum and Enum.TooltipDataLineType
        local d = tipos and C_TooltipInfo and pc(C_TooltipInfo.GetQuestPartyProgress, id, true)
        if secreto(d) or type(d) ~= "table" then return {} end
        local arg = TooltipUtil and TooltipUtil.SurfaceArgs
        if arg then pcall(arg, d) end
        if secreto(d.lines) or type(d.lines) ~= "table" then return {} end
        local r, p = {}, nil
        for _, l in ipairs(d.lines) do
            if secreto(l) or type(l) ~= "table" then return {} end
            if arg then pcall(arg, l) end
            local tipo, texto, f, t, fim = l.type, l.leftText, l.numFulfilled, l.numRequired, l.completed
            if secreto(tipo) or secreto(texto) or secreto(f) or secreto(t) or secreto(fim) then return {} end
            if tipo == tipos.QuestPlayer then
                local nome = type(texto) == "string" and texto:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*([^%-%s]+)")
                p = {}
                if nome then r[nome] = p end
            elseif tipo == tipos.QuestObjective and p and type(texto) == "string" and texto ~= QUEST_PROGRESS_TOOLTIP_QUEST_ON_QUEST then
                if not (type(f) == "number" and type(t) == "number" and t > 0) then f, t = fim and 1 or 0, 1 end
                p[#p + 1] = { f, t, (F.PartesObjetivo({ text = (texto:gsub("^[%s%-]+", "")) })) }
            end
        end
        for _, q in pairs(r) do
            local feitos = 0
            for _, o in ipairs(q) do if o[1] >= o[2] then feitos = feitos + 1 end end
            if #q > 0 and feitos == #q then q.pronta = true end
        end
        return r
    end
    local function progressoDe(nome, id, jogo)
        local p = jogo[nome]
        if p and #p > 0 then return p end
        return F.amigosMissao[nome] and F.amigosMissao[nome][id]
    end
    -- Desenho (Pablo, 21/12): so na dica do mouse, uma barrinha por pessoa em cada objetivo. Na lista ele nao quis
    -- nem os icones nem uma linha a mais: ela fica limpa.
    local function classeDe(unit)
        local c = UnitClass and select(2, chama(UnitClass, unit))
        if type(c) ~= "string" or secreto(c) then c = nil end
        local cor = c and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
        local atlas = c and "classicon-" .. c:lower()
        local tem = atlas and C_Texture and chama(C_Texture.GetAtlasInfo, atlas)
        return cor and { cor.r, cor.g, cor.b } or V().cor.texto, tem and ("|A:" .. atlas .. ":13:13|a ") or ""
    end
    local function doObjetivo(p, k, nome)
        for _, o in ipairs(p) do if o[3] and o[3] == nome then return o end end
        return not (p[k] and p[k][3]) and p[k] or nil
    end
    function F.BarraTexto(feito, total)
        local v = V()
        local larg, alt = 60, 7
        local cheio = math.floor(larg * math.max(0, math.min(1, total > 0 and feito / total or 0)) + 0.5)
        local function pedaco(l, c)
            if l < 1 then return "" end
            return string.format("|TInterface\\Buttons\\WHITE8X8:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t", alt, l, math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255))
        end
        return pedaco(cheio, feito >= total and v.cor.fazer or v.cor.titulo) .. pedaco(larg - cheio, { 0.24, 0.23, 0.21 })
    end
    function F.DicaAmigos(tt, id)
        local v = V()
        local nomes = (noGrupo() and ligado("missoes_amigos")) and F.NomesDoGrupo() or {}
        local jogo = #nomes > 0 and F.ProgressoJogo(id) or {}
        local r, tx, lg, fz = v.cor.rotulo, v.cor.texto, v.cor.legenda, v.cor.fazer
        local function pessoa(nome, unit, f, t)
            local cor, ic = classeDe(unit)
            local c = f >= t and fz or tx
            tt:AddDoubleLine("  " .. ic .. nome, F.BarraTexto(f, t) .. "  " .. f .. "/" .. t, cor[1], cor[2], cor[3], c[1], c[2], c[3])
        end
        local objs = pc(Q().GetQuestObjectives, id) or {}
        for k, o in ipairs(objs) do
            local nome = F.PartesObjetivo(o)
            local f, t = tonumber(o.numFulfilled) or 0, tonumber(o.numRequired) or 0
            if t < 1 then t = 1 end
            if o.finished then f = t end
            tt:AddLine(" "); tt:AddLine(nome, r[1], r[2], r[3], true)
            pessoa("Você", "player", f, t)
            for _, n in ipairs(nomes) do
                local p = progressoDe(n, id, jogo)
                local a = p and doObjetivo(p, k, nome)
                if a then pessoa(n, nomes[n], a[1], a[2]) end
            end
        end
        -- Quem nao entrou nas barras: ja terminou, tem mas o jogo nao disse quanto, ou nao tem.
        local primeiro = true
        for _, n in ipairs(nomes) do
            local p, diz, c = progressoDe(n, id, jogo), nil, lg
            local entrou = false
            for k, o in ipairs(objs) do if p and doObjetivo(p, k, (F.PartesObjetivo(o))) then entrou = true end end
            if not entrou then
                if p and p.pronta then diz, c = "pronta para entregar", fz
                else
                    local tem = Q().IsUnitOnQuest and pc(Q().IsUnitOnQuest, nomes[n], id)
                    if tem ~= nil and not secreto(tem) then diz = tem and "tem a missão" or "não tem a missão" end
                end
            end
            if diz then
                if primeiro then tt:AddLine(" "); primeiro = false end
                local cor, ic = classeDe(nomes[n])
                tt:AddDoubleLine("  " .. ic .. n, diz, cor[1], cor[2], cor[3], c[1], c[2], c[3])
            end
        end
    end
    do
        local ouvido, esperaM, esperaT, grupoAntes = CreateFrame("Frame"), false, false, ""
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, F.PREFIXO_MISSAO) end
        for _, nome in ipairs({ "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE" }) do pcall(ouvido.RegisterEvent, ouvido, nome) end
        local function contarTudo(seg)
            if esperaT or not C_Timer then return end
            esperaT = true
            C_Timer.After(seg + math.random() * 2, function() esperaT = false; pcall(F.ContarMissoes, true) end)
        end
        ouvido:SetScript("OnEvent", function(_, evento, ...)
            if evento == "CHAT_MSG_ADDON" then
                local ok, faz = pcall(F.OuvirMissoes, ...)
                if ok and faz == "contar" then contarTudo(0.5)
                elseif ok and faz == "pintar" and C_Timer and not F._pintarAmigos then
                    F._pintarAmigos = true
                    C_Timer.After(0.5, function() F._pintarAmigos = nil; if ligado("missoes_lista") then pcall(F.PintarMissoes) end end)
                end
            elseif evento == "QUEST_LOG_UPDATE" then
                if esperaM or not C_Timer or not noGrupo() then return end
                esperaM = true
                C_Timer.After(1.5, function() esperaM = false; if not esperaT then pcall(F.ContarMissoes) end end)
            elseif evento == "PLAYER_ENTERING_WORLD" then
                if C_Timer then C_Timer.After(6, function()
                    if noGrupo() and ligado("missoes_amigos") and C_ChatInfo then pcall(C_ChatInfo.SendAddonMessage, F.PREFIXO_MISSAO, "?", "PARTY"); contarTudo(0) end
                end) end
            else
                local nomes = F.NomesDoGrupo()
                for nome in pairs(F.amigosMissao) do if not nomes[nome] then F.amigosMissao[nome] = nil end end
                local lista = {}
                for k, n in ipairs(nomes) do lista[k] = n end
                table.sort(lista)
                local s = table.concat(lista, ",")
                if s ~= grupoAntes then grupoAntes = s; if s ~= "" then contarTudo(2) end end
            end
        end)
    end

    -- Monta a lista: prontas para entregar; depois uma secao por zona (a zona onde voce esta primeiro, as outras da
    -- mais perto para a mais longe), todas abertas; no fim, fechadas, as que ja nao dao experiencia.
    function F.EntradasMissoes(lista)
        local e, prontas, grupos, zonas, cinzas = {}, {}, {}, {}, {}
        for _, m in ipairs(lista) do
            -- Missao marcada aparece sempre no seu lugar, mesmo cinza (Pablo, 20/12: "Em busca de materiais" sumia
            -- dentro da secao fechada de sem experiencia). A cinza so ganha a palavra "sem experiência" a direita.
            if m.pronta then prontas[#prontas + 1] = m
            else
                local z = m.zona or "Outras"
                if not grupos[z] then grupos[z] = { nome = z, l = {} }; zonas[#zonas + 1] = grupos[z] end
                local g = grupos[z]
                g.l[#g.l + 1] = m
                if F._zonaAqui and z == F._zonaAqui then g.aqui = true end
                if m.dist and (not g.dist or m.dist < g.dist) then g.dist = m.dist end
            end
        end
        local function porPerto(a, b)
            if (a.dist or 1e9) ~= (b.dist or 1e9) then return (a.dist or 1e9) < (b.dist or 1e9) end
            return (a.nivel or 0) < (b.nivel or 0)
        end
        table.sort(prontas, porPerto); table.sort(cinzas, porPerto)
        table.sort(zonas, function(a, b)
            if (a.aqui and 1 or 0) ~= (b.aqui and 1 or 0) then return a.aqui == true end
            if (a.dist or 1e9) ~= (b.dist or 1e9) then return (a.dist or 1e9) < (b.dist or 1e9) end
            return a.nome < b.nome
        end)
        local function missao(m)
            e[#e + 1] = { tipo = "missao", m = m }
            if not m.pronta then
                for k = 2, #m.objs do local o = m.objs[k]; e[#e + 1] = { tipo = "obj", nome = o.nome, conta = o.conta, feito = o.feito, total = o.total, m = m } end
            end
        end
        local function grupo(nome, l, aqui, cinza)
            local f = fechada(nome)
            e[#e + 1] = { tipo = "zona", nome = nome, n = #l, aberta = not f, aqui = aqui, cinza = cinza }
            if not f then for _, m in ipairs(l) do missao(m) end end
        end
        if #prontas > 0 then grupo("Prontas para entregar", prontas, false) end
        for _, g in ipairs(zonas) do table.sort(g.l, porPerto); grupo(g.nome, g.l, g.aqui) end
        return e
    end

    local ALT = { secao = 24, zona = 26, missao = 36, obj = 16 }
    -- Numero do objetivo: branco no comeco, dourado andando, verde quase pronto.
    local function corConta(feito, total)
        local v = V()
        if not (feito and total and total > 0) then return v.cor.texto end
        local p = feito / total
        if p >= 0.75 then return v.cor.fazer elseif p > 0 then return v.cor.rotulo end
        return v.cor.texto
    end
    -- Botao de usar o item da missao (como o Kaliel's Tracker faz): fica solto no UIParent, posto ao lado da missao
    -- fora de combate, porque botao seguro nao pode ser mexido em combate.
    local botoesItem = {}
    local function botaoItem(k)
        if botoesItem[k] then return botoesItem[k] end
        local bt = CreateFrame("Button", "GuiaForeverItemMissao" .. k, UIParent, "SecureActionButtonTemplate")
        bt:SetSize(26, 26); bt:SetFrameStrata("HIGH")
        bt:RegisterForClicks("AnyUp", "AnyDown")
        bt.ic = bt:CreateTexture(nil, "ARTWORK"); bt.ic:SetAllPoints(); bt.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local aro = bt:CreateTexture(nil, "OVERLAY"); aro:SetPoint("TOPLEFT", -1, 1); aro:SetPoint("BOTTOMRIGHT", 1, -1)
        V().Pintar(aro, { 0.82, 0.66, 0.33, 0.9 }); aro:SetDrawLayer("BACKGROUND")
        local hl = bt:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); V().Pintar(hl, { 1, 1, 1, 0.15 })
        bt:SetScript("OnEnter", function(self)
            if not self.indice then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            if GameTooltip.SetQuestLogSpecialItem then pcall(GameTooltip.SetQuestLogSpecialItem, GameTooltip, self.indice)
            elseif self.link then GameTooltip:SetHyperlink(self.link) end
            GameTooltip:AddLine("Clique para usar", 0.35, 0.88, 0.48)
            GameTooltip:Show()
        end)
        bt:SetScript("OnLeave", function() GameTooltip:Hide() end)
        bt:Hide()
        botoesItem[k] = bt
        return bt
    end

    local function irPara(m)
        -- Clicar de novo na missao seguida tira a selecao (Pablo, 20/12).
        if F.seguindo == m.id then
            F.seguindo = nil
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then pcall(C_SuperTrack.SetSuperTrackedQuestID, 0) end
            if ns.Caminho and ns.Caminho.Soltar then pcall(ns.Caminho.Soltar) end
            pcall(F.PintarMissoes, true)
            return
        end
        F.seguindo = m.id
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then pcall(C_SuperTrack.SetSuperTrackedQuestID, m.id) end
        pcall(F.PintarMissoes, true)
        local C = ns.Caminho
        if not C then return end
        if m.pronta and m.recebe and C.IrAte then C.IrAte(m.recebe) return end
        local d = C.Missao and C.Missao(m.id)
        if d and d.alvo and C.IrAte then
            C.IrAte({ n = "missao:" .. m.id, cont = d.alvo.cont, x = d.alvo.x, y = d.alvo.y, nome = m.nome })
            return
        end
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID then pcall(C_SuperTrack.SetSuperTrackedQuestID, m.id) end
    end
    local function abrirNoDiario(m)
        if QuestMapFrame_OpenToQuestDetails then pcall(QuestMapFrame_OpenToQuestDetails, m.id)
        elseif ToggleQuestLog then pcall(ToggleQuestLog) end
    end

    -- Compartilhar pela lista, como na lista do jogo (Pablo, 21/12: "antes tinha essa opcao"). Devolve se da e o motivo.
    function F.PodeCompartilhar(id)
        if not (type(IsInGroup) == "function" and IsInGroup()) then return false, "entre num grupo" end
        if type(QuestLogPushQuest) ~= "function" or not (Q() and Q().GetLogIndexForQuestID) then return false, "o jogo não deixa" end
        if Q().IsPushableQuest and not pc(Q().IsPushableQuest, id) then return false, "esta missão não dá" end
        if not pc(Q().GetLogIndexForQuestID, id) then return false, "não está no seu diário" end
        return true
    end
    function F.CompartilharMissao(id)
        if not F.PodeCompartilhar(id) then return false end
        return pcall(QuestLogPushQuest, (pc(Q().GetLogIndexForQuestID, id)))      -- o proprio jogo diz no chat quem recebeu
    end
    function F.MenuMissao(raiz, m)
        raiz:CreateTitle(m.nome)
        local pode, motivo = F.PodeCompartilhar(m.id)
        local b = raiz:CreateButton("Compartilhar com o grupo" .. (pode and "" or " (" .. motivo .. ")"), function() F.CompartilharMissao(m.id) end)
        if not pode and b and b.SetEnabled then b:SetEnabled(false) end
        raiz:CreateButton(F.seguindo == m.id and "Parar de seguir" or "Seguir esta missão", function() irPara(m) end)
        raiz:CreateButton("Abrir no diário", function() abrirNoDiario(m) end)
    end

    local function dica(b)
        local m = b.e and b.e.m
        if not m then return end
        local v = V()
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:SetText(m.nome, 1, 0.82, 0)
        GameTooltip:AddLine("Nível " .. m.nivel .. "  ·  " .. v.hex(m.cor) .. m.palavra .. "|r" .. (m.tag and ("  ·  " .. m.tag) or ""), v.cor.apoio[1], v.cor.apoio[2], v.cor.apoio[3])
        if m.estado == "cinza" then GameTooltip:AddLine("Esta missão já não dá experiência. Vale entregar só se a recompensa servir.", 0.7, 0.7, 0.7, true) end
        if m.texto then GameTooltip:AddLine(" "); GameTooltip:AddLine(m.texto, 0.85, 0.83, 0.78, true) end
        pcall(F.DicaAmigos, GameTooltip, m.id)
        GameTooltip:AddLine(" ")
        if F.seguindo == m.id then GameTooltip:AddLine("Você está seguindo esta missão. Clique de novo para parar.", 0.82, 0.66, 0.33)
        else GameTooltip:AddLine("Clique: caminho até " .. (m.pronta and "quem recebe" or "o objetivo"), v.cor.legenda[1], v.cor.legenda[2], v.cor.legenda[3]) end
        GameTooltip:AddLine("Botão direito: compartilhar e outras opções", v.cor.legenda[1], v.cor.legenda[2], v.cor.legenda[3])
        GameTooltip:Show()
    end

    local function linha(k)
        if pool[k] then return pool[k] end
        local v = V()
        local b = CreateFrame("Button", nil, janela)
        b:SetWidth(LARG - 20)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); v.Pintar(hl, { 1, 1, 1, 0.05 })
        b.bola = b:CreateTexture(nil, "ARTWORK"); b.bola:SetSize(16, 16)   -- "?" pronta, "..." em andamento (como na lista antiga)
        -- Missao ativa: destaque leve e parado (Pablo, 20/12: o pulso ficou feio).
        b.marca = b:CreateTexture(nil, "BACKGROUND"); b.marca:SetAllPoints(); b.marca:SetColorTexture(1, 1, 1, 1)
        if b.marca.SetGradient and CreateColor then
            pcall(b.marca.SetGradient, b.marca, "HORIZONTAL", CreateColor(1, 0.78, 0.3, 0.34), CreateColor(1, 0.78, 0.3, 0.06))
        else b.marca:SetColorTexture(1, 0.8, 0.35, 0.08) end
        b.pulso = { Play = function() end, Stop = function() end, IsPlaying = function() return true end }
        b.traco = b:CreateTexture(nil, "ARTWORK"); b.traco:SetPoint("TOPLEFT"); b.traco:SetPoint("BOTTOMLEFT"); b.traco:SetWidth(3)
        v.Pintar(b.traco, { 1, 0.78, 0.3, 1 })
        b.linha = b:CreateTexture(nil, "ARTWORK"); b.linha:SetPoint("BOTTOMLEFT", 0, 0); b.linha:SetPoint("BOTTOMRIGHT", 0, 0); b.linha:SetHeight(1)
        v.Pintar(b.linha, { 0.82, 0.66, 0.33, 0.25 })
        b.esq = v.Texto(b, "Corpo")
        b.dir = v.Texto(b, "Apoio", v.cor.apoio, "RIGHT")
        b.sub = v.Texto(b, "Apoio", v.cor.apoio)
        b.dir2 = v.Texto(b, "Apoio", v.cor.texto, "RIGHT")
        for _, fs in ipairs({ b.esq, b.dir, b.sub, b.dir2 }) do fs:SetShadowColor(0, 0, 0, 1); fs:SetShadowOffset(1, -1) end
        b:SetScript("OnClick", function(self, botaoM)
            local e = self.e
            if not e then return end
            if e.tipo == "zona" then F.AlternarZonaMissoes(e.nome); F.PintarMissoes() return end
            if not e.m then return end
            if botaoM == "RightButton" then
                if MenuUtil and MenuUtil.CreateContextMenu then
                    GameTooltip:Hide()
                    MenuUtil.CreateContextMenu(self, function(_, raiz) F.MenuMissao(raiz, e.m) end)
                    return
                end
                abrirNoDiario(e.m)
            else irPara(e.m) end
            if GameTooltip.IsOwned and GameTooltip:IsOwned(self) and self.e and self.e.m then dica(self) end   -- a dica muda junto
        end)
        b:SetScript("OnEnter", function(self) if self.e and self.e.m then dica(self) end end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        pool[k] = b
        return b
    end

    local function pintarLinha(b, e)
        local v = V()
        b.e = e
        b:SetHeight(ALT[e.tipo])
        b.bola:Hide(); b.marca:Hide(); b.traco:Hide(); b.linha:Hide(); b.pulso:Stop(); b.sub:Hide(); b.dir2:Hide()
        b.esq:ClearAllPoints(); b.dir:ClearAllPoints()
        -- Sem caixa atras, o texto precisa se virar sozinho em qualquer chao: contorno fino, sombra e cinzas mais claros.
        local function fonte(fs, nome, c)
            -- O tamanho vem sempre do modelo da fonte, nunca do texto ja pintado (senao cresce a cada repintura).
            local modelo = v.Fonte(nome)
            fs:SetFontObject(modelo)
            local arq, tam = modelo:GetFont()
            if arq then fs:SetFont(arq, tam or 12, "OUTLINE") end
            fs:SetShadowColor(0, 0, 0, 0.9); fs:SetShadowOffset(1, -1)
            local r, g, b = c[1], c[2], c[3]
            if c == v.cor.apoio or c == v.cor.legenda then r, g, b = 0.86, 0.84, 0.80 end
            fs:SetTextColor(r, g, b)
        end
        if e.tipo == "secao" then
            fonte(b.esq, "Legenda", v.cor.rotulo); b.esq:SetPoint("BOTTOMLEFT", 2, 4); b.esq:SetText(e.nome)
            fonte(b.dir, "Legenda", v.cor.legenda); b.dir:SetPoint("BOTTOMRIGHT", -4, 4); b.dir:SetText(e.n and tostring(e.n) or "")
        elseif e.tipo == "zona" then
            -- Cabecalho da zona: nome em dourado, "voce esta aqui" quando for a zona atual, contagem a direita.
            fonte(b.dir, "Legenda", v.cor.legenda); b.dir:SetPoint("BOTTOMRIGHT", -4, 4)
            b.dir:SetText((e.aberta and "" or "mostrar  ") .. e.n)
            fonte(b.esq, "Legenda", e.cinza and v.cor.apoio or v.cor.rotulo)
            b.esq:SetPoint("BOTTOMLEFT", 2, 4); b.esq:SetPoint("RIGHT", b.dir, "LEFT", -8, 0)
            b.esq:SetText((e.aberta and "–  " or "+  ") .. string.upper(e.nome) .. (e.aqui and (v.hex(v.cor.fazer) .. "   VOCÊ ESTÁ AQUI|r") or ""))
            b.linha:Show()
        elseif e.tipo == "missao" then
            local m = e.m
            local ativa = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and select(2, pcall(C_SuperTrack.GetSuperTrackedQuestID))
            local seg = F.seguindo == m.id or ativa == m.id
            b.marca:SetShown(seg); b.traco:SetShown(seg)
            if seg then if not b.pulso:IsPlaying() then b.pulso:Play() end else b.pulso:Stop() end
            b.bola:SetTexture(m.pronta and "Interface\\GossipFrame\\ActiveQuestIcon" or "Interface\\GossipFrame\\IncompleteQuestIcon")
            b.bola:SetDesaturated(m.estado == "cinza" and not m.pronta)
            b.bola:ClearAllPoints(); b.bola:SetPoint("TOPLEFT", 2, -3); b.bola:Show()
            -- Linha de cima: nome e, a direita, o nivel na cor da dificuldade (a palavra so quando pede cuidado).
            -- A direita so aparece aviso quando a missao pede cuidado (o nivel fica na dica do mouse).
            local aviso = (m.palavra == "difícil" or m.palavra == "muito difícil" or m.estado == "cinza") and m.palavra or ""
            local folga = m.item and -34 or -4
            fonte(b.dir, "Legenda", m.cor); b.dir:SetPoint("TOPRIGHT", folga, -5); b.dir:SetText(aviso)
            fonte(b.esq, "Corpo", seg and v.cor.titulo or (m.estado == "cinza" and v.cor.apoio or v.cor.texto))
            b.esq:SetPoint("TOPLEFT", 22, -4); b.esq:SetPoint("RIGHT", b.dir, "LEFT", -8, 0)
            b.esq:SetText(m.nome .. (m.tag and (v.hex(v.cor.legenda) .. "  " .. m.tag .. "|r") or ""))
            -- Linha de baixo: o que fazer e o numero.
            local fazer, num, entrega = oQueFazer(m)
            local o1 = m.objs[1]
            fonte(b.dir2, "Apoio", entrega and v.cor.fazer or corConta(o1 and o1.feito, o1 and o1.total))
            b.dir2:ClearAllPoints(); b.dir2:SetPoint("BOTTOMRIGHT", folga, 4); b.dir2:SetText(num or ""); b.dir2:Show()
            fonte(b.sub, "Apoio", entrega and v.cor.fazer or v.cor.apoio)
            b.sub:ClearAllPoints(); b.sub:SetPoint("BOTTOMLEFT", 22, 4); b.sub:SetPoint("RIGHT", b.dir2, "LEFT", -8, 0)
            b.sub:SetText(fazer); b.sub:Show()
        else
            fonte(b.dir, "Apoio", corConta(e.feito, e.total)); b.dir:SetPoint("RIGHT", (e.m and e.m.item) and -34 or -4, 0); b.dir:SetText(e.conta or "")
            fonte(b.esq, "Apoio", v.cor.apoio)
            b.esq:SetPoint("LEFT", 22, 0); b.esq:SetPoint("RIGHT", b.dir, "LEFT", -8, 0)
            b.esq:SetText(e.nome)
            -- Os objetivos de baixo da missao ativa ficam na mesma faixa dourada.
            local ativaO = C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and select(2, pcall(C_SuperTrack.GetSuperTrackedQuestID))
            local segO = e.m and (F.seguindo == e.m.id or ativaO == e.m.id)
            b.marca:SetShown(segO); b.traco:SetShown(segO)
            if segO then b.pulso:Play() end
        end
        b:Show()
    end

    local function criar()
        local v = V()
        if not (v and v.Janela) then return end
        janela = v.Janela("GuiaForeverMissoes", LARG, 120, "Missões", "Interface\\Icons\\INV_Misc_Book_08", true)
        if not (ns.Janela and ns.Janela.LugarGuardado and ns.Janela.LugarGuardado(janela, "GuiaForeverMissoes")) then
            janela:ClearAllPoints()
            janela:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -12, -230)
        end
        janela:SetFrameStrata("MEDIUM")
        -- Transparente como a lista do proprio jogo (Pablo, 20/12: "sem aquela caixa com fundo preto"). A caixa so
        -- aparece, de leve, com o mouse em cima, para arrastar e achar os botoes; o texto ganha sombra para ler no mapa.
        local caixa = {}
        for _, r in ipairs({ janela:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "Texture" then caixa[#caixa + 1] = r end
        end
        -- A lista fica sempre na tela, como a do jogo: sem X e sem fechar no Esc (Pablo, 20/12). Para recolher, o "-".
        -- (o "true" acima: nem entra na lista do ESC do jogo; tirar um nome de la suja a lista, ver Janela.lua.)
        for _, c in ipairs({ janela.cab:GetChildren() }) do if c.GetObjectType and c:GetObjectType() == "Button" then c:Hide() end end
        local botoesCab = {}
        local alvo, agora = 0, 0
        local function pintarCaixa(a)
            a = math.max(0, math.min(1, a))
            for _, r in ipairs(caixa) do r:SetAlpha(a); r:SetShown(a > 0.02) end
            for _, c in ipairs(botoesCab) do c:SetAlpha(math.min(1, a * 1.4)) end
            if janela.rodape then janela.rodape:SetAlpha(a) end
        end
        pintarCaixa(0)
        local passo = 0
        janela:HookScript("OnUpdate", function(_, dt)
            passo = passo + dt
            if passo < 0.05 then return end
            passo = 0
            -- Sem caixa nem com o mouse em cima (Pablo, 20/12); ela so aparece enquanto voce arrasta a lista.
            alvo = janela.arrastando and 0.6 or 0
            if math.abs(agora - alvo) < 0.01 then return end
            agora = agora + (alvo - agora) * 0.35
            if math.abs(agora - alvo) < 0.02 then agora = alvo end
            pintarCaixa(agora)
        end)
        janela.cab:HookScript("OnDragStart", function() janela.arrastando = true end)
        janela.cab:HookScript("OnDragStop", function() janela.arrastando = nil end)
        janela.titulo:SetShadowColor(0, 0, 0, 1); janela.titulo:SetShadowOffset(1, -1)
        do local arq, tam = janela.titulo:GetFont(); if arq then janela.titulo:SetFont(arq, tam or 14, "OUTLINE") end end
        janela.vazio = v.Texto(janela, "Apoio", v.cor.apoio)
        janela.vazio:SetPoint("TOPLEFT", 14, -44)
        janela.vazio:SetText("Nenhuma missão marcada. No diário ou no mapa, marque a caixinha da missão para ela aparecer aqui.")
        janela.vazio:SetWidth(LARG - 28); janela.vazio:SetJustifyH("LEFT")
        janela:EnableMouseWheel(true)
        janela:SetScript("OnMouseWheel", function(_, d)
            inicio = math.max(0, inicio - d * 3)
            F.PintarMissoes(true)
        end)
        janela.rodape:SetText("Clique numa missão para seguir  ·  botão direito: diário")
        -- Recolher: fica so o cabecalho, com a contagem.
        local rc = CreateFrame("Button", nil, janela.cab)
        rc:SetSize(20, 20); rc:SetPoint("RIGHT", -30, 0)
        rc.t = v.Texto(rc, "Destaque", v.cor.rotulo, "CENTER"); rc.t:SetPoint("CENTER", 0, 1)
        rc:SetScript("OnClick", function()
            MagoGuiaDB = MagoGuiaDB or {}
            MagoGuiaDB.missoesRecolhida = not MagoGuiaDB.missoesRecolhida or nil
            F.PintarMissoes()
        end)
        rc:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:SetText(MagoGuiaDB and MagoGuiaDB.missoesRecolhida and "Abrir a lista" or "Recolher a lista")
            GameTooltip:Show()
        end)
        rc:SetScript("OnLeave", function() GameTooltip:Hide() end)
        janela.recolher = rc
        janela:HookScript("OnHide", function() if F._EsconderItensMissao then F._EsconderItensMissao() end end)
        janela.cab:HookScript("OnDragStop", function() if not InCombatLockdown() then F.PintarMissoes(true) end end)
    end

    function F.PintarMissoes(soRolar)
        if not ligado("missoes_lista") then if janela then janela:Hide() end return end
        -- A do jogo sai ANTES de a nossa aparecer (Pablo, 21/12: as duas ficavam juntas nos 3 primeiros segundos do /reload).
        if not soRolar and F.ArrumarListasDoJogo then pcall(F.ArrumarListasDoJogo) end
        if not janela then criar() end
        if not janela then return end
        if not soRolar then entradas = F.EntradasMissoes(F.MissoesAgora()) end
        local recolhida = MagoGuiaDB and MagoGuiaDB.missoesRecolhida
        janela.recolher.t:SetText(recolhida and "+" or "–")
        local nMissoes = 0
        for _, e in ipairs(entradas) do if e.tipo == "missao" or e.tipo == "zona" then nMissoes = nMissoes + (e.tipo == "zona" and (e.aberta and 0 or e.n) or 1) end end
        janela.titulo:SetText(recolhida and ("Missões  " .. V().hex(V().cor.legenda) .. nMissoes .. "|r") or "Missões")
        -- Altura: vai ate perto das barras de acao, conforme o lugar da janela na tela.
        -- Se a janela estiver baixa e a lista nao couber, ela sobe (o lado e o canto continuam onde voce deixou).
        local topo = janela:GetTop() or (UIParent:GetHeight() - 230)
        local telaH = UIParent:GetHeight()
        local precisa = 70
        for _, e in ipairs(entradas) do precisa = precisa + ALT[e.tipo] end
        -- Teto: logo abaixo do minimapa quando a janela fica do lado dele (o minimapa medido na hora, nao chutado).
        local teto = telaH - 30
        local mm = MinimapCluster or Minimap
        local esqJ, dirJ = janela:GetLeft(), janela:GetRight()
        if mm and mm.GetBottom and mm:GetBottom() and esqJ and dirJ and mm:GetLeft() and dirJ > mm:GetLeft() and esqJ < mm:GetRight() then
            teto = mm:GetBottom() - 8
        end
        if topo > teto and esqJ then
            janela:ClearAllPoints(); janela:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", esqJ, teto)
            topo = teto
        end
        if not recolhida and topo - precisa < 150 and topo < teto and esqJ then
            local novoTopo = math.min(teto, 150 + precisa)
            if novoTopo > topo then
                local esq = janela:GetLeft()
                janela:ClearAllPoints(); janela:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", esq, novoTopo)
                topo = novoTopo
            end
        end
        local MAX_ALT = math.max(320, math.floor(topo - 150))
        if recolhida then
            for j = 1, #pool do pool[j]:Hide(); pool[j].e = nil end
            janela.vazio:Hide(); janela.rodape:SetText("")
            if not InCombatLockdown() then for _, bt in pairs(botoesItem) do bt:Hide() end end
            janela:SetHeight(40); janela:Show()
            return
        end
        -- Rolagem: a janela para de crescer em MAX_ALT; a roda do mouse anda pela lista.
        local total = 0
        for _, e in ipairs(entradas) do total = total + ALT[e.tipo] end
        local cabe = MAX_ALT - 40 - 26
        local maxInicio = 0
        if total > cabe then
            local soma = 0
            for k = #entradas, 1, -1 do
                soma = soma + ALT[entradas[k].tipo]
                if soma > cabe then maxInicio = k break end
            end
        end
        inicio = math.min(inicio, maxInicio)
        local y, k, usados = -38, inicio + 1, 0
        while entradas[k] do
            local e = entradas[k]
            if -y + ALT[e.tipo] > MAX_ALT - 26 then break end
            usados = usados + 1
            local b = linha(usados)
            b:ClearAllPoints(); b:SetPoint("TOPLEFT", 10, y)
            pintarLinha(b, e)
            y = y - ALT[e.tipo]
            k = k + 1
        end
        for j = usados + 1, #pool do pool[j]:Hide(); pool[j].e = nil end
        -- Botoes de item: so fora de combate (em combate ficam onde estavam).
        if not InCombatLockdown() then
            local nb, esc = 0, janela:GetEffectiveScale() / UIParent:GetEffectiveScale()
            for j = 1, usados do
                local b = pool[j]
                local m = b.e and b.e.tipo == "missao" and b.e.m
                if m and m.item and b:GetRight() then
                    nb = nb + 1
                    local bt = botaoItem(nb)
                    bt:SetAttribute("type", "item"); bt:SetAttribute("item", m.item)
                    bt.indice, bt.link = m.indice, m.item
                    bt.ic:SetTexture(m.itemIc or "Interface\\Icons\\INV_Misc_QuestionMark")
                    bt:ClearAllPoints()
                    bt:SetPoint("RIGHT", UIParent, "BOTTOMLEFT", (b:GetRight() - 4) * esc, (b:GetTop() - ALT.missao / 2) * esc)
                    bt:Show()
                end
            end
            for j = nb + 1, #botoesItem do botoesItem[j]:Hide() end
        end
        janela.vazio:SetShown(#entradas == 0)
        if #entradas == 0 then y = y - 40 end
        local mais = (#entradas - (k - 1))
        janela.rodape:SetText((inicio > 0 or mais > 0) and ("Role com o mouse para ver mais" .. (mais > 0 and (" (" .. mais .. " abaixo)") or ""))
            or "Clique numa missão para seguir  ·  botão direito: diário")
        janela:SetHeight(-y + 30)
        janela:Show()
    end
    -- Janela fechada no X: os botoes de item somem junto.
    local function esconderItens() if not InCombatLockdown() then for _, bt in pairs(botoesItem) do bt:Hide() end end end
    F._EsconderItensMissao = esconderItens

    -- A lista do jogo e a do Questie somem enquanto a nossa estiver ligada; desligada, voltam.
    local engatado, apagada = {}, {}
    local function sumir(f)
        if not f or engatado[f] then return end
        engatado[f] = true
        -- Em combate o jogo nao deixa esconder a janela, e a outra lista ficava por baixo da nossa (Pablo, 21/12). Deixar
        -- transparente ele deixa sempre; e se ela tentar voltar a aparecer, continua transparente.
        f:HookScript("OnShow", function(self)
            if not ligado("missoes_lista") then return end
            self:SetAlpha(0)
            if not (InCombatLockdown and InCombatLockdown()) then self:Hide() end
        end)
        if hooksecurefunc and f.SetAlpha then
            pcall(hooksecurefunc, f, "SetAlpha", function(self, a)
                if not secreto(a) and a ~= 0 and ligado("missoes_lista") then self:SetAlpha(0) end
            end)
        end
    end
    function F.ArrumarListasDoJogo()
        local liga = ligado("missoes_lista")
        for _, nome in ipairs({ "ObjectiveTrackerFrame", "Questie_BaseFrame" }) do
            local f = _G[nome]
            if f and f.Hide then
                sumir(f)
                if f.SetAlpha then
                    if liga then pcall(f.SetAlpha, f, 0) elseif apagada[f] then pcall(f.SetAlpha, f, 1) end
                    apagada[f] = liga or nil
                end
                if not (InCombatLockdown and InCombatLockdown()) then
                    if liga then pcall(f.Hide, f) elseif nome == "ObjectiveTrackerFrame" then pcall(f.Show, f) end
                end
            end
        end
        if not liga and janela then janela:Hide() end
    end

    function F.AlternarMissoes()
        if janela and janela:IsShown() then janela:Hide() else F.PintarMissoes() end
    end

    local ev = CreateFrame("Frame")
    for _, nome in ipairs({ "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN",
        "UNIT_QUEST_LOG_CHANGED", "QUEST_WATCH_LIST_CHANGED", "QUEST_WATCH_UPDATE", "SUPER_TRACKING_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED" }) do
        pcall(ev.RegisterEvent, ev, nome)
    end
    local pendente = false
    ev:SetScript("OnEvent", function(_, evento)
        if evento == "PLAYER_ENTERING_WORLD" or evento == "PLAYER_REGEN_ENABLED" then
            pcall(F.ArrumarListasDoJogo)
            C_Timer.After(evento == "PLAYER_ENTERING_WORLD" and 3 or 0.5, function() pcall(F.ArrumarListasDoJogo) end)
        end
        -- Escolheu outra missao no mapa: a que voce seguia pela nossa lista larga o lugar.
        if evento == "SUPER_TRACKING_CHANGED" and F.seguindo and C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
            local ok, ativa = pcall(C_SuperTrack.GetSuperTrackedQuestID)
            if ok and type(ativa) == "number" and ativa > 0 and ativa ~= F.seguindo then F.seguindo = nil end
        end
        if pendente then return end
        pendente = true
        C_Timer.After(0.4, function()
            pendente = false
            if ligado("missoes_lista") then pcall(F.PintarMissoes) end
        end)
    end)
    -- A distancia muda andando: refaz a ordem a cada 5 s com a lista na tela.
    if C_Timer and C_Timer.NewTicker then
        -- A lista nao fecha: se algo a escondeu (o Esc da versao antiga, outro addon), ela volta sozinha.
        C_Timer.NewTicker(5, function()
            if ligado("missoes_lista") then pcall(F.PintarMissoes) end
        end)
    end
end

------------------------------------------------------------------------
-- Grau novo na barra (pedido do Pablo na chamada, 21/12): comprou o grau maior, ele entra no mesmo lugar do antigo.
-- Vale para qualquer classe. Nunca em combate (o jogo proibe mexer na barra) nem com algo preso no mouse.
-- Quem usa um grau menor de proposito fica com ele: se o maior tambem ja esta na barra, ou se a pessoa pos o antigo de volta.
-- Macros ficam de fora: elas ja soltam o maior grau.
------------------------------------------------------------------------
do
    local falhou, pendente, tentativas = false, false, 0
    function F.BarraSozinha() return ligado("barra_grau") and not falhou end

    local function guardado()
        MagoGuiaCharDB = MagoGuiaCharDB or {}
        local t = MagoGuiaCharDB.barraGrau
        if type(t) ~= "table" then t = {}; MagoGuiaCharDB.barraGrau = t end
        t.visto, t.trocado = t.visto or {}, t.trocado or {}
        return t
    end
    local function grupo()      -- cada conjunto de talentos tem a sua barra
        local g = chama(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup) or chama(GetActiveTalentGroup)
        return type(g) == "number" and g or 1
    end
    local function limpar() if ClearCursor then pcall(ClearCursor) end end
    local function por(espaco, id)
        local pegar = (C_Spell and C_Spell.PickupSpell) or PickupSpell
        if not pegar or not PlaceAction or not pcall(pegar, id) then return false end
        if chama(GetCursorInfo) ~= "spell" then limpar(); return false end
        local ok = pcall(PlaceAction, espaco)
        limpar()                -- o antigo sai preso no mouse: solta (nao se perde, continua no grimorio)
        local tipo, agora = chama(GetActionInfo, espaco)
        return ok and tipo == "spell" and agora == id
    end

    -- Devolve quantas trocou e se precisa tentar de novo depois.
    function F.AtualizarBarra()
        if not F.BarraSozinha() or type(GetActionInfo) ~= "function" or not ns.Det then return 0, false end
        if (InCombatLockdown and InCombatLockdown()) or chama(GetCursorInfo) then return 0, true end
        local melhor = ns.Det.MelhoresGraus()
        if not next(melhor) then return 0, true end
        local g, gr = guardado(), grupo()
        local achados, temMaior, faltaNome = {}, {}, false
        for k = 1, 156 do
            local espaco = k <= 120 and k or k + 24     -- 121 a 144 sao de veiculo e bonus
            local tipo, id = chama(GetActionInfo, espaco)
            if tipo == "spell" and type(id) == "number" and not secreto(id) then
                local nome = ns.Det.NomeMagia(id)
                local chave = nome and ns.Det.ChaveNome(nome)
                local m = chave and melhor[chave]
                if m and m.id == id then temMaior[chave] = true
                elseif m then
                    local grau = ns.Det.GrauSubtexto(id)
                    if grau then
                        if grau < m.grau then achados[#achados + 1] = { espaco = espaco, id = id, grau = grau, chave = chave, m = m } end
                    else
                        faltaNome = true
                        if C_Spell and C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, id) end
                    end
                end
            end
        end
        local n, frases, ditas = 0, {}, {}
        for _, a in ipairs(achados) do
            local marca = gr .. ":" .. a.espaco .. ":" .. a.id
            local eraOMaior = g.visto[a.chave] == a.grau
            if not g.trocado[marca] and (eraOMaior or not temMaior[a.chave]) then
                if not por(a.espaco, a.m.id) then falhou = true; break end
                g.trocado[marca] = true
                n = n + 1
                if not ditas[a.chave] then
                    ditas[a.chave] = true
                    frases[#frases + 1] = a.m.nome .. " (grau " .. a.grau .. " para " .. a.m.grau .. ")"
                end
            end
        end
        if not falhou and not faltaNome then for chave, m in pairs(melhor) do g.visto[chave] = m.grau end end
        if n > 0 then dizer("Atualizei sua barra: " .. table.concat(frases, ", ") .. ".") end
        return n, faltaNome
    end

    local function pedir(espera)
        if pendente or not C_Timer then return end
        pendente = true
        C_Timer.After(espera, function()
            pendente = false
            local ok, _, denovo = pcall(F.AtualizarBarra)
            if ok and denovo and tentativas < 5 and not (InCombatLockdown and InCombatLockdown()) then
                tentativas = tentativas + 1
                pedir(2)
            end
        end)
    end
    local ev = CreateFrame("Frame")
    for _, nome in ipairs({ "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE",
        "PLAYER_REGEN_ENABLED", "ACTIVE_TALENT_GROUP_CHANGED" }) do pcall(ev.RegisterEvent, ev, nome) end
    ev:SetScript("OnEvent", function(_, evento)
        tentativas = 0
        pedir(evento == "PLAYER_ENTERING_WORLD" and 4 or 1)
    end)
end
