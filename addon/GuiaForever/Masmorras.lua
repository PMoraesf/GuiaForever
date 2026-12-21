-- Guia Forever 2.0, lote 5: proximo item melhor (por espaco do corpo) e diario de masmorras.
-- Dados: DadosEquip.lua, gerado do QuestieDB (GPL-3.0) por ferramentas/gerar-masmorras.py.
local _, ns = ...
local M = {}
ns.Masmorras = M

local function V() return ns.Visual end
local function ligado(k) return not ns.Ligado or ns.Ligado(k) end
local function chama(f, ...) if type(f) ~= "function" then return nil end local r = { pcall(f, ...) } if not r[1] then return nil end return select(2, unpack(r)) end
local function hexDe(nome) local v = V() return (v and v.hex and v.hex(v.cor[nome])) or "|cffffffff" end
local function botao(pai, texto, larg, cor) return ns.Facil.Botao(pai, texto, larg, cor) end
local function nivelMeu() return (UnitLevel and UnitLevel("player")) or 1 end
local function C() return ns.Caminho end

------------------------------------------------------------------------
-- Leitura dos dados (uma vez, so quando abre)
------------------------------------------------------------------------
local nomesMissao
function M.NomeMissao(id)
    local t = C_QuestLog and chama(C_QuestLog.GetTitleForQuestID, id)
    if type(t) == "string" and t ~= "" then return t end
    if C_QuestLog then chama(C_QuestLog.RequestLoadQuestByID, id) end   -- pede o nome em portugues; a segunda passada troca
    if not nomesMissao then
        nomesMissao = {}
        for q, n in (ns.MISSAO_NOME or ""):gmatch("(%d+)=([^;]+)") do nomesMissao[tonumber(q)] = n end
    end
    return nomesMissao[id] or "uma missão"
end

local nomesChefe = {}
function M.NomeChefe(npc, ingles)
    if nomesChefe[npc] then return nomesChefe[npc] end
    if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
        local d = chama(C_TooltipInfo.GetHyperlink, "unit:Creature-0-0-0-0-" .. npc .. "-0000000000")
        local l = type(d) == "table" and d.lines and d.lines[1]
        local t = l and l.leftText
        if type(t) == "string" and t ~= "" and not (issecretvalue and issecretvalue(t)) then nomesChefe[npc] = t return t end
    end
    return ingles
end

function M.Masmorra(id)
    for _, m in ipairs(ns.MASMORRAS or {}) do if m.id == id then return m end end
end

------------------------------------------------------------------------
-- 4. Proximo item melhor
------------------------------------------------------------------------
local ESPACO = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
    INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_2HWEAPON = { 16 },
    INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_WEAPONOFFHAND = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}
M.NOME_ESPACO = { [1] = "Cabeça", [2] = "Pescoço", [3] = "Ombros", [5] = "Peito", [6] = "Cintura", [7] = "Pernas", [8] = "Pés",
    [9] = "Pulsos", [10] = "Mãos", [11] = "Dedo", [13] = "Berloque", [15] = "Costas", [16] = "Arma", [17] = "Outra mão", [18] = "À distância" }
local ORDEM_ESPACO = { 16, 17, 18, 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 13 }
-- Armas que cada classe usa (subclasse da arma no jogo).
local ARMAS = {
    WARRIOR = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }, PALADIN = { 0, 1, 4, 5, 6, 7, 8 },
    HUNTER = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 }, ROGUE = { 2, 3, 4, 7, 13, 15, 16, 18 },
    PRIEST = { 4, 10, 15, 19 }, SHAMAN = { 0, 1, 4, 5, 10, 13, 15 }, MAGE = { 7, 10, 15, 19 },
    WARLOCK = { 7, 10, 15, 19 }, DRUID = { 4, 5, 6, 10, 13, 15 },
}
local ESCUDO = { WARRIOR = true, PALADIN = true, SHAMAN = true }
local RELIQUIA = { PALADIN = 7, DRUID = 8, SHAMAN = 9 }
-- Tipo de armadura certo: 1 tecido, 2 couro, 3 malha, 4 placa.
function M.ArmaduraCerta(classe, nivel)
    if classe == "WARRIOR" or classe == "PALADIN" then return nivel >= 40 and 4 or 3 end
    if classe == "HUNTER" or classe == "SHAMAN" then return nivel >= 40 and 3 or 2 end
    if classe == "ROGUE" or classe == "DRUID" then return 2 end
    return 1
end
-- Serve para a classe? (classe e subclasse do item no jogo, e o lugar)
function M.Serve(classe, nivel, cl, sub, lugar)
    if cl == 2 then
        for _, s in ipairs(ARMAS[classe] or {}) do if s == sub then return true end end
        return false
    end
    if cl ~= 4 then return false end
    if sub == 0 then return true end
    if lugar == "INVTYPE_CLOAK" then return sub == 1 end
    if sub == 6 then return ESCUDO[classe] == true end
    if sub >= 7 then return RELIQUIA[classe] == sub end
    return sub == M.ArmaduraCerta(classe, nivel)
end

local function nivelNoCorpo(espaco)
    local link = GetInventoryItemLink and GetInventoryItemLink("player", espaco)
    if not link then return 0 end
    local n = (C_Item and C_Item.GetDetailedItemLevelInfo and chama(C_Item.GetDetailedItemLevelInfo, link))
        or (GetDetailedItemLevelInfo and chama(GetDetailedItemLevelInfo, link))
    return tonumber(n) or 0
end

-- Melhores por espaco: { espaco = { id, nivelItem, minimo, ganho, missao | masmorra+chefe } }
function M.Melhores()
    if not UnitClass then return {} end
    local _, classe, idClasse = UnitClass("player")
    local nivel = nivelMeu()
    local lado = (UnitFactionGroup and UnitFactionGroup("player") == "Horde") and 2 or 1
    local corpo = {}
    for _, e in ipairs(ORDEM_ESPACO) do
        corpo[e] = nivelNoCorpo(e)
        if e == 11 or e == 13 then corpo[e] = math.min(corpo[e], nivelNoCorpo(e + 1)) end
    end
    -- Arma de duas maos ocupa a outra mao: o item de outra mao so vale se passar dela.
    local arma = GetInventoryItemLink and GetInventoryItemLink("player", 16)
    local _, _, _, lugarArma = chama(C_Item and C_Item.GetItemInfoInstant, arma)
    if arma and lugarArma == "INVTYPE_2HWEAPON" then corpo[17] = math.max(corpo[17] or 0, corpo[16] or 0) end
    local melhor = {}
    local function pensar(id, il, rq, origem)
        if rq > nivel + 3 then return end
        local _, _, _, lugar, _, cl, sub = chama(C_Item and C_Item.GetItemInfoInstant, id)
        local es = ESPACO[lugar or ""]
        if not es or not M.Serve(classe, nivel, cl, sub, lugar) then return end
        local e = es[1]
        local ganho = il - (corpo[e] or 0)
        if ganho <= 0 then return end
        local atual = melhor[e]
        -- O que da para usar agora vem antes; entre iguais, o de nivel de item maior.
        local agora = rq <= nivel
        if atual then
            local atualAgora = atual.minimo <= nivel
            if atualAgora and not agora then return end
            if atualAgora == agora and atual.nivelItem >= il then return end
        end
        origem.id, origem.nivelItem, origem.minimo, origem.ganho, origem.espaco = id, il, rq, ganho, e
        melhor[e] = origem
    end
    local Cm = C()
    for id, q, il, rq in (ns.EQUIP or ""):gmatch("(%d+),(%d+),(%d+),(%d+)") do
        q = tonumber(q)
        local m = Cm and Cm.Missao and Cm.Missao(q)
        if m and not m.repete and (m.lado == 0 or m.lado == lado) and m.minimo <= nivel + 2 and (m.nivel or 0) <= nivel + 5
            and (m.classes == 0 or not idClasse or math.floor(m.classes / 2 ^ (idClasse - 1)) % 2 == 1)
            and chama(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, q) ~= true then
            pensar(tonumber(id), tonumber(il), tonumber(rq), { missao = q })
        end
    end
    for id, a, npc, il, rq in (ns.EQUIP_CHEFE or ""):gmatch("(%d+),(%d+),(%d+),(%d+),(%d+)") do
        local ms = M.Masmorra(tonumber(a))
        if ms and not ms.raide and ms.min <= nivel + 2 then
            pensar(tonumber(id), tonumber(il), tonumber(rq), { masmorra = ms, chefe = tonumber(npc) })
        end
    end
    local r = {}
    for _, e in ipairs(ORDEM_ESPACO) do if melhor[e] then r[#r + 1] = melhor[e] end end
    return r
end

function M.Onde(c)
    if c.missao then
        local m = C() and C().Missao and C().Missao(c.missao)
        return "Missão: " .. hexDe("titulo") .. M.NomeMissao(c.missao) .. "|r"
            .. ((m and m.nivel and m.nivel > 0) and (hexDe("legenda") .. "  nível " .. m.nivel .. "|r") or "")
    end
    local nomeChefe = "um chefe"
    for _, ch in ipairs(c.masmorra.chefes) do if ch[1] == c.chefe then nomeChefe = M.NomeChefe(ch[1], ch[2]) end end
    return "Masmorra: " .. hexDe("titulo") .. c.masmorra.nome .. "|r" .. hexDe("apoio") .. ", larga " .. nomeChefe .. "|r"
end

function M.Ir(c)
    local Cm = C()
    if not Cm then return end
    if c.missao then
        local o = Cm.QuemDa and Cm.QuemDa(c.missao)
        if o and Cm.IrAte(o) then
            if ns.Dizer then ns.Dizer("Linha até quem dá a missão " .. M.NomeMissao(c.missao) .. ".") end
            return
        end
        if ns.Dizer then ns.Dizer("Não sei onde fica quem dá essa missão. Ela é " .. M.NomeMissao(c.missao) .. ".") end
    elseif c.masmorra then
        M.IrEntrada(c.masmorra)
    end
end

function M.IrEntrada(ms)
    local e = ms.entrada and ms.entrada[1]
    if not e then
        if ns.Dizer then ns.Dizer("Ainda não tenho a entrada de " .. ms.nome .. " no mapa.") end
        return
    end
    if C() and C().IrPara then C().IrPara(e[1], e[2], e[3], ms.nome) end
    if ns.Dizer then ns.Dizer("Marquei a entrada de " .. ms.nome .. " no mapa.") end
end

local function dicaItem(dono, id)
    dono:EnableMouse(true)
    dono:SetScript("OnEnter", function(self)
        if not self.itemId then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        pcall(GameTooltip.SetItemByID, GameTooltip, self.itemId)
        GameTooltip:Show()
    end)
    dono:SetScript("OnLeave", function() GameTooltip:Hide() end)
    dono.itemId = id
end

local janelaEquip, inicioEquip = nil, 0
local LINHAS_EQUIP = 9
function M.AbrirEquip()
    local v = V()
    if not v then return end
    if not janelaEquip then
        local f = v.Janela("GuiaForeverEquip", 560, 84 + LINHAS_EQUIP * 40 + 30, "Próximo item melhor", "Interface\\Icons\\INV_Chest_Chain_05")
        f.frase = v.Texto(f, "Corpo", v.cor.apoio); f.frase:SetPoint("TOPLEFT", 16, -46); f.frase:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if f.frase.SetWordWrap then f.frase:SetWordWrap(true) end
        f.linhas = {}
        for i = 1, LINHAS_EQUIP do
            local b = CreateFrame("Frame", nil, f)
            b:SetHeight(38); b:SetPoint("TOPLEFT", 12, -72 - (i - 1) * 40); b:SetPoint("RIGHT", f, "RIGHT", -12, 0)
            if i % 2 == 0 then local z = b:CreateTexture(nil, "BACKGROUND"); z:SetAllPoints(); v.Pintar(z, v.cor.zebra) end
            b.espaco = v.Texto(b, "Legenda", v.cor.rotulo); b.espaco:SetPoint("LEFT", 8, 0); b.espaco:SetWidth(96)
            b.icone = v.Icone(b, 28); b.icone.aro:SetPoint("LEFT", 102, 0)
            b.mouse = CreateFrame("Frame", nil, b); b.mouse:SetAllPoints(b.icone.aro); dicaItem(b.mouse)
            b.nome = v.Texto(b, "Corpo", v.cor.texto); b.nome:SetPoint("TOPLEFT", 138, -4); b.nome:SetPoint("RIGHT", b, "RIGHT", -150, 0)
            b.onde = v.Texto(b, "Apoio", v.cor.apoio); b.onde:SetPoint("BOTTOMLEFT", 138, 4); b.onde:SetPoint("RIGHT", b, "RIGHT", -96, 0)
            b.ganho = v.Texto(b, "Apoio", v.cor.fazer, "RIGHT"); b.ganho:SetPoint("TOPRIGHT", b, "TOPRIGHT", -96, -5)
            b.ir = botao(b, "Ir até lá", 80, v.cor.fazer); b.ir:SetPoint("RIGHT", b, "RIGHT", -6, 0)
            f.linhas[i] = b
        end
        f:EnableMouseWheel(true)
        f:SetScript("OnMouseWheel", function(_, d) inicioEquip = inicioEquip - d * 2; M.PintarEquip() end)
        f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
        f:SetScript("OnEvent", function(self) if self:IsShown() then M.PintarEquip() end end)
        janelaEquip = f
    end
    inicioEquip = 0
    janelaEquip:Show()
    M.PintarEquip()
end

function M.PintarEquip()
    local f = janelaEquip
    if not f then return end
    local lista = M.Melhores()
    local nivel = nivelMeu()
    if #lista == 0 then
        f.frase:SetText("Nada melhor por perto: seu equipamento está em dia para o nível " .. nivel .. ". Volte a olhar quando subir de nível.")
    else
        f.frase:SetText(hexDe("fazer") .. #lista .. (#lista == 1 and " espaço pode melhorar" or " espaços podem melhorar") .. "|r"
            .. hexDe("apoio") .. " com missões e masmorras do seu nível. Clique em Ir até lá e siga a linha.|r")
    end
    inicioEquip = math.max(0, math.min(inicioEquip, #lista - LINHAS_EQUIP))
    for i, b in ipairs(f.linhas) do
        local c = lista[inicioEquip + i]
        if c then
            b.espaco:SetText((M.NOME_ESPACO[c.espaco] or ""):upper())
            b.icone:Item(c.id); b.mouse.itemId = c.id; b.c = c
            local nome = ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(c.id)
            b.nome:SetText(nome or "...")
            b.onde:SetText(M.Onde(c))
            b.ganho:SetText("+" .. c.ganho .. " de nível" .. (c.minimo > nivel and (hexDe("atencao") .. "  no " .. c.minimo .. "|r") or ""))
            b.ir:SetScript("OnClick", function() M.Ir(c) end)
            b:Show()
        else b:Hide() end
    end
    f.rodape:SetText((#lista > LINHAS_EQUIP and "Role o mouse para ver todos.  " or "") .. "Compara com o que você usa hoje e só mostra o que a sua classe usa.")
    if C_Timer and not f.repintou then
        f.repintou = true
        C_Timer.After(1.5, function() f.repintou = nil if f:IsShown() then M.PintarEquipNomes() end end)
    end
end
-- Os nomes chegam do servidor aos poucos: uma segunda passada so troca o texto.
function M.PintarEquipNomes()
    local f = janelaEquip
    if not f then return end
    for _, b in ipairs(f.linhas) do
        if b:IsShown() and b.mouse.itemId then
            local nome = ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(b.mouse.itemId)
            if nome then b.nome:SetText(nome) end
            b.icone:Item(b.mouse.itemId)
            if b.c then b.onde:SetText(M.Onde(b.c)) end
        end
    end
end
function M.AlternarEquip()
    if janelaEquip and janelaEquip:IsShown() then janelaEquip:Hide() else M.AbrirEquip() end
end

------------------------------------------------------------------------
-- 3. Diario de masmorras
------------------------------------------------------------------------
local janelaM, escolhida, inicioLista, inicioChefes = nil, nil, 0, 0
local LIN_LISTA, LIN_CHEFE, ICONES = 13, 6, 8
function M.CorFaixa(ms, nivel)
    if nivel < ms.min - 2 then return "atencao", "acima do seu nível" end
    if nivel > ms.max + 3 then return "cinza", "abaixo do seu nível" end
    return "fazer", "do seu nível"
end

local function pintarM()
    local f = janelaM
    if not f then return end
    local v = V()
    local lista = ns.MASMORRAS or {}
    local nivel = nivelMeu()
    if not escolhida then
        for _, ms in ipairs(lista) do if not ms.raide and M.CorFaixa(ms, nivel) == "fazer" then escolhida = ms break end end
        escolhida = escolhida or lista[1]
    end
    inicioLista = math.max(0, math.min(inicioLista, #lista - LIN_LISTA))
    for i, b in ipairs(f.lista) do
        local ms = lista[inicioLista + i]
        if ms then
            local cor = M.CorFaixa(ms, nivel)
            b.t:SetText(hexDe(ms == escolhida and "titulo" or "texto") .. ms.nome .. "|r")
            b.n:SetText(hexDe(cor) .. ms.min .. "-" .. ms.max .. "|r" .. (ms.raide and (hexDe("legenda") .. " raide|r") or ""))
            b.sel:SetShown(ms == escolhida)
            b:SetScript("OnClick", function() escolhida = ms; inicioChefes = 0; pintarM() end)
            b:Show()
        else b:Hide() end
    end
    local ms = escolhida
    if not ms then return end
    local cor, frase = M.CorFaixa(ms, nivel)
    f.nome:SetText(ms.nome)
    f.faixa:SetText(hexDe(cor) .. "níveis " .. ms.min .. " a " .. ms.max .. "  ·  " .. frase .. "|r"
        .. (ms.raide and (hexDe("legenda") .. "  ·  raide, precisa de grupo grande|r") or (hexDe("legenda") .. "  ·  grupo de 5|r")))
    local zona = ms.entrada[1] and C_Map and C_Map.GetMapInfo and chama(C_Map.GetMapInfo, ms.entrada[1][1])
    f.entrada:SetText(ms.entrada[1] and ("Entrada em " .. hexDe("titulo") .. ((zona and zona.name) or "?") .. "|r") or "Entrada ainda sem marca no mapa.")
    f.ir:SetShown(ms.entrada[1] ~= nil)
    -- Missoes: as do seu lado e classe, que voce ainda nao fez
    local Cm = C()
    local lado = (UnitFactionGroup and UnitFactionGroup("player") == "Horde") and 2 or 1
    local faltam, feitas = {}, 0
    for _, q in ipairs(ms.missoes) do
        local m = Cm and Cm.Missao and Cm.Missao(q)
        if not m or m.lado == 0 or m.lado == lado then
            if chama(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, q) == true then feitas = feitas + 1
            else faltam[#faltam + 1] = M.NomeMissao(q) end
        end
    end
    local mostra = {}
    for i = 1, math.min(4, #faltam) do mostra[i] = faltam[i] end
    f.missoes:SetText(#faltam == 0 and (feitas > 0 and "Você já fez as missões daqui." or "Sem missões desta masmorra.")
        or (table.concat(mostra, hexDe("legenda") .. "  ·  |r") .. (#faltam > 4 and (hexDe("legenda") .. "  e mais " .. (#faltam - 4) .. "|r") or "")))
    f.hMissoes:SetText("MISSÕES  " .. hexDe("legenda") .. #faltam .. " para fazer" .. (feitas > 0 and (", " .. feitas .. " feitas") or "") .. "|r")
    -- Chefes e o que largam
    inicioChefes = math.max(0, math.min(inicioChefes, #ms.chefes - LIN_CHEFE))
    for i, b in ipairs(f.chefes) do
        local ch = ms.chefes[inicioChefes + i]
        if ch then
            b.nome:SetText(M.NomeChefe(ch[1], ch[2]) .. (ch[3] > 0 and (hexDe("legenda") .. "  nível " .. ch[3] .. "|r") or ""))
            for k, ic in ipairs(b.icones) do
                local id = ch[4][k]
                if id then ic:Item(id); ic.aro:Show(); ic.ic:Show(); b.mouses[k].itemId = id; b.mouses[k]:Show()
                else ic.aro:Hide(); ic.ic:Hide(); b.mouses[k]:Hide() end
            end
            b:Show()
        else b:Hide() end
    end
    f.hChefes:SetText("CHEFES E O QUE LARGAM  " .. hexDe("legenda") .. #ms.chefes .. (#ms.chefes > LIN_CHEFE and "  ·  role o mouse para ver todos" or "") .. "|r")
    f.rodape:SetText("Passe o mouse num item para ver. Dados do QuestieDB.")
end

function M.AbrirMasmorras()
    local v = V()
    if not v then return end
    if not janelaM then
        local f = v.Janela("GuiaForeverMasmorras", 720, 506, "Masmorras", "Interface\\Icons\\INV_Misc_Key_03")
        f.lista = {}
        for i = 1, LIN_LISTA do
            local b = CreateFrame("Button", nil, f)
            b:SetSize(204, 30); b:SetPoint("TOPLEFT", 12, -46 - (i - 1) * 32)
            if i % 2 == 0 then local z = b:CreateTexture(nil, "BACKGROUND"); z:SetAllPoints(); v.Pintar(z, v.cor.zebra) end
            b.sel = b:CreateTexture(nil, "BORDER"); b.sel:SetAllPoints(); v.Pintar(b.sel, { 1, 0.82, 0.2, 0.12 })
            b.t = v.Texto(b, "Apoio", v.cor.texto); b.t:SetPoint("LEFT", 8, 0); b.t:SetPoint("RIGHT", b, "RIGHT", -56, 0)
            b.n = v.Texto(b, "Legenda", v.cor.apoio, "RIGHT"); b.n:SetPoint("RIGHT", b, "RIGHT", -6, 0)
            f.lista[i] = b
        end
        local x0 = 232
        f.nome = v.Texto(f, "Destaque", v.cor.titulo); f.nome:SetPoint("TOPLEFT", x0, -46)
        f.faixa = v.Texto(f, "Apoio", v.cor.apoio); f.faixa:SetPoint("TOPLEFT", x0, -72)
        f.entrada = v.Texto(f, "Corpo", v.cor.texto); f.entrada:SetPoint("TOPLEFT", x0, -98)
        f.ir = botao(f, "Ir até a entrada", 130, v.cor.fazer); f.ir:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -92)
        f.ir:SetScript("OnClick", function() if escolhida then M.IrEntrada(escolhida) end end)
        f.hMissoes = v.Texto(f, "Legenda", v.cor.rotulo); f.hMissoes:SetPoint("TOPLEFT", x0, -130)
        f.missoes = v.Texto(f, "Apoio", v.cor.texto); f.missoes:SetPoint("TOPLEFT", x0, -148); f.missoes:SetPoint("RIGHT", f, "RIGHT", -16, 0)
        if f.missoes.SetWordWrap then f.missoes:SetWordWrap(true) end
        f.hChefes = v.Texto(f, "Legenda", v.cor.rotulo); f.hChefes:SetPoint("TOPLEFT", x0, -196)
        f.chefes = {}
        for i = 1, LIN_CHEFE do
            local b = CreateFrame("Frame", nil, f)
            b:SetHeight(44); b:SetPoint("TOPLEFT", x0 - 4, -214 - (i - 1) * 46); b:SetPoint("RIGHT", f, "RIGHT", -12, 0)
            if i % 2 == 1 then local z = b:CreateTexture(nil, "BACKGROUND"); z:SetAllPoints(); v.Pintar(z, v.cor.zebra) end
            b.nome = v.Texto(b, "Apoio", v.cor.texto); b.nome:SetPoint("TOPLEFT", 6, -4)
            b.icones, b.mouses = {}, {}
            for k = 1, ICONES do
                local ic = v.Icone(b, 20); ic.aro:SetPoint("BOTTOMLEFT", 6 + (k - 1) * 26, 3)
                local mz = CreateFrame("Frame", nil, b); mz:SetAllPoints(ic.aro); dicaItem(mz)
                b.icones[k], b.mouses[k] = ic, mz
            end
            f.chefes[i] = b
        end
        f:EnableMouseWheel(true)
        f:SetScript("OnMouseWheel", function(self, d)
            local x = GetCursorPosition() / self:GetEffectiveScale() - self:GetLeft()
            if x < x0 then inicioLista = inicioLista - d * 2 else inicioChefes = inicioChefes - d end
            pintarM()
        end)
        janelaM = f
    end
    janelaM:Show()
    pintarM()
    if C_Timer then C_Timer.After(1.5, function() if janelaM:IsShown() then pintarM() end end) end
end
function M.AlternarMasmorras()
    if janelaM and janelaM:IsShown() then janelaM:Hide() else M.AbrirMasmorras() end
end

------------------------------------------------------------------------
-- Entradas de masmorra no mapa da zona (chave), com dica e clique para ir
------------------------------------------------------------------------
local function ligarMapa()
    local W = _G.WorldMapFrame
    local tela = W and W.ScrollContainer and W.ScrollContainer.Child
    if not tela or M.camada then return end
    local q = CreateFrame("Frame", nil, tela)
    q:SetAllPoints(tela)
    q:SetFrameLevel((tela:GetFrameLevel() or 0) + 2110)
    M.camada = q
    local pinos, espera, ultimo = {}, 0, nil
    q:SetScript("OnUpdate", function(_, passou)
        espera = espera - passou
        if espera > 0 then return end
        espera = 0.5
        local m = chama(W.GetMapID, W)
        local e = tonumber((chama(W.ScrollContainer.GetCanvasScale, W.ScrollContainer))) or 1
        if e <= 0 then e = 1 end
        local chave = tostring(m) .. ":" .. e .. tostring(ligado("masmorra_mapa"))
        if chave == ultimo then return end
        ultimo = chave
        local w, h, n = q:GetWidth(), q:GetHeight(), 0
        local nivel = nivelMeu()
        if ligado("masmorra_mapa") and m then
            for _, ms in ipairs(ns.MASMORRAS or {}) do
                for _, en in ipairs(ms.entrada) do
                    if en[1] == m then
                        n = n + 1
                        local b = pinos[n]
                        if not b then
                            b = CreateFrame("Button", nil, q)
                            b:SetSize(26, 26)
                            b.t = b:CreateTexture(nil, "OVERLAY"); b.t:SetAllPoints()
                            -- O redemoinho de masmorra do proprio mapa do jogo (Pablo, 20/12); sem ele, a chave.
                            local ok = b.t.SetAtlas and pcall(b.t.SetAtlas, b.t, "Dungeon") and b.t:GetAtlas() == "Dungeon"
                            if not ok then
                                b.t:SetTexture("Interface\\Icons\\INV_Misc_Key_03")
                                if b.t.SetTexCoord then b.t:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
                            end
                            b:SetScript("OnEnter", function(self)
                                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                                GameTooltip:SetText(self.ms.nome, 1, 0.82, 0)
                                local cor, frase = M.CorFaixa(self.ms, nivelMeu())
                                GameTooltip:AddLine("Níveis " .. self.ms.min .. " a " .. self.ms.max .. ", " .. frase, 1, 1, 1)
                                GameTooltip:AddLine("Clique para ver chefes, saque e missões.", 0.7, 0.7, 0.7)
                                GameTooltip:Show()
                            end)
                            b:SetScript("OnLeave", function() GameTooltip:Hide() end)
                            b:SetScript("OnClick", function(self) escolhida = self.ms; inicioChefes = 0; M.AbrirMasmorras() end)
                            pinos[n] = b
                        end
                        b.ms = ms
                        local cor = M.CorFaixa(ms, nivel)
                        b.t:SetDesaturated(cor == "cinza")
                        b:SetScale(1 / e); b:ClearAllPoints(); b:SetPoint("CENTER", q, "TOPLEFT", en[2] * w * e, -en[3] * h * e)
                        b:Show()
                    end
                end
            end
        end
        for i = n + 1, #pinos do pinos[i]:Hide() end
    end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() pcall(ligarMapa) end)
