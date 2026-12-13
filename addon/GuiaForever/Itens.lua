-- Guia Forever: itens. Diz o que equipar, o que vender e o que guardar.
-- Le as bolsas e o que esta vestido, compara pelos atributos que importam para o Mago Gelido upando,
-- marca cada item na dica do jogo e poe um botao no comerciante para vender o que nao serve.
local ADDON, ns = ...
local D = ns.D

local It = {}
ns.Itens = It

------------------------------------------------------------------------
-- Pesos por ponto de atributo (Mago Gelido subindo de nivel).
-- Dano magico vale mais; Intelecto e Vigor seguram a luta; Espirito recupera mana.
------------------------------------------------------------------------
local PESOS = {
    ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 1.0, ITEM_MOD_SPELL_POWER_SHORT = 1.0, ITEM_MOD_FROST_DAMAGE_DONE_SHORT = 1.0,
    ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = 0.15, ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = 0.15,
    ITEM_MOD_INTELLECT_SHORT = 0.5, ITEM_MOD_STAMINA_SHORT = 0.35, ITEM_MOD_SPIRIT_SHORT = 0.25,
    ITEM_MOD_MANA_REGENERATION_SHORT = 0.6,
    ITEM_MOD_CRIT_SPELL_RATING_SHORT = 0.6, ITEM_MOD_SPELL_CRIT_RATING_SHORT = 0.6, ITEM_MOD_CRIT_RATING_SHORT = 0.6,
    ITEM_MOD_HIT_SPELL_RATING_SHORT = 1.0, ITEM_MOD_HIT_RATING_SHORT = 1.0, ITEM_MOD_HASTE_RATING_SHORT = 0.8,
    RESISTANCE0_NAME = 0.02,
}
local MARGEM = 0.3          -- diferenca minima para valer a troca

-- equipLoc -> espaco(s) e nome em portugues
local LUGAR = {
    INVTYPE_HEAD = { 1, "Cabeça" }, INVTYPE_NECK = { 2, "Pescoço" }, INVTYPE_SHOULDER = { 3, "Ombros" },
    INVTYPE_CHEST = { 5, "Peito" }, INVTYPE_ROBE = { 5, "Peito" }, INVTYPE_WAIST = { 6, "Cintura" },
    INVTYPE_LEGS = { 7, "Pernas" }, INVTYPE_FEET = { 8, "Pés" }, INVTYPE_WRIST = { 9, "Pulsos" },
    INVTYPE_HAND = { 10, "Mãos" }, INVTYPE_FINGER = { 11, "Dedo", 12 }, INVTYPE_TRINKET = { 13, "Berloque", 14 },
    INVTYPE_CLOAK = { 15, "Costas" }, INVTYPE_WEAPON = { 16, "Mão Principal" },
    INVTYPE_WEAPONMAINHAND = { 16, "Mão Principal" }, INVTYPE_2HWEAPON = { 16, "Duas Mãos" },
    INVTYPE_HOLDABLE = { 17, "Mão Secundária" }, INVTYPE_RANGEDRIGHT = { 18, "Varinha" },
    INVTYPE_RANGED = { 18, "À Distância" },
}
local ARMA, ARMADURA, BOLSA, MERCADORIA, RECEITA = 2, 4, 1, 7, 9
local ARMAS_DO_MAGO = { [7] = true, [10] = true, [15] = true, [19] = true }  -- espada 1 mão, cajado, adaga, varinha
local NOME_ARMA = { [7] = "espada", [10] = "cajado", [15] = "adaga", [19] = "varinha" }

-- Mercadorias (classe 7) por subclasse
local TECIDO, COURO, METAL, ERVA, ELEMENTAL, CARNE, ENCANTAR = 5, 6, 7, 9, 10, 8, 12

local function chamar(f, ...)
    if type(f) ~= "function" then return false end
    return pcall(f, ...)
end

local function secreto(v)
    if type(issecretvalue) ~= "function" then return false end
    local ok, r = pcall(issecretvalue, v)
    return ok and r == true
end

------------------------------------------------------------------------
-- Informacao basica de um item (por link ou ID).
------------------------------------------------------------------------
local function info(item)
    if not item or secreto(item) then return nil end
    local f = C_Item and C_Item.GetItemInfo
    local r = { chamar(f, item) }
    if not r[1] or not r[2] then
        local idf = C_Item and C_Item.GetItemInfoInstant
        local ok, id = chamar(idf, item)
        if ok and id and C_Item and C_Item.RequestLoadItemDataByID then
            pcall(C_Item.RequestLoadItemDataByID, id)
        end
        It.carregando = true
        return nil
    end
    local okI, id = chamar(C_Item and C_Item.GetItemInfoInstant, item)
    return {
        id = okI and id or nil, nome = r[2], link = r[3], qualidade = r[4], nivelItem = r[5], nivelReq = r[6] or 0,
        lugar = r[10], textura = r[11], preco = r[12] or 0, classe = r[13], sub = r[14],
    }
end

local function valor(link)
    if not link then return nil end
    local ok, stats = chamar(C_Item and C_Item.GetItemStats, link)
    local soma = 0
    if ok and type(stats) == "table" then
        for chave, v in pairs(stats) do
            local p = PESOS[chave]
            if p and type(v) == "number" then soma = soma + p * v end
        end
    end
    local i = info(link)
    if i and type(i.nivelItem) == "number" then soma = soma + i.nivelItem * 0.01 end
    return soma
end

local function vestido(espaco)
    local ok, link = chamar(GetInventoryItemLink, "player", espaco)
    if ok and link and not secreto(link) then return link end
    return nil
end

local function valorVestido(espaco)
    local link = vestido(espaco)
    if not link then return nil end
    return valor(link) or 0
end

local function lugarVestido(espaco)
    local link = vestido(espaco)
    local i = link and info(link)
    return i and i.lugar
end

-- O Mago pode usar? true, false ou nil (cosmetico / nao se aplica).
local function magoUsa(i)
    if i.classe == ARMA then return ARMAS_DO_MAGO[i.sub] == true end
    if i.classe == ARMADURA then
        if i.lugar == "INVTYPE_BODY" or i.lugar == "INVTYPE_TABARD" then return nil end
        if i.lugar == "INVTYPE_CLOAK" then return true end
        return i.sub == 0 or i.sub == 1    -- diversos (aneis, colar, berloque, segurar) ou tecido
    end
    return nil
end

------------------------------------------------------------------------
-- Comparacao com o que esta vestido.
-- Devolve: melhor (true/false), nome do lugar, nome do item atual (ou nil se vazio).
------------------------------------------------------------------------
local function comparar(i, link)
    local l = LUGAR[i.lugar]
    if not l then return false end
    local meu = valor(link) or 0
    local esp, nomeLugar = l[1], l[2]
    local atual, espacoAtual

    if i.lugar == "INVTYPE_2HWEAPON" then
        local a, b = valorVestido(16), valorVestido(17)
        if a == nil and b == nil then return true, nomeLugar, nil end
        atual, espacoAtual = (a or 0) + (b or 0), 16
    elseif i.lugar == "INVTYPE_HOLDABLE" then
        if lugarVestido(16) == "INVTYPE_2HWEAPON" then return false, nomeLugar, nil, "só se usar arma de uma mão" end
        atual, espacoAtual = valorVestido(17), 17
    elseif l[3] then
        local a, b = valorVestido(l[1]), valorVestido(l[3])
        if a == nil or b == nil then return true, nomeLugar, nil end
        if a <= b then atual, espacoAtual = a, l[1] else atual, espacoAtual = b, l[3] end
    else
        atual, espacoAtual = valorVestido(esp), esp
    end
    if atual == nil then return true, nomeLugar, nil end
    local linkAtual = vestido(espacoAtual)
    local iAtual = linkAtual and info(linkAtual)
    return meu > atual + MARGEM, nomeLugar, iAtual and iAtual.nome
end

------------------------------------------------------------------------
-- Classificacao de um item (para a dica e para as bolsas).
-- codigo: EQUIPAR, FUTURO, VENDER, LEILAO, GUARDAR ou nil.
------------------------------------------------------------------------
function It.Classificar(link, nivel)
    local i = info(link)
    if not i then return nil end
    nivel = nivel or 1
    local semValor = (i.preco or 0) <= 0

    local Din = ns.Dinheiro
    local function onde(motivo)
        if Din then
            local c, t = Din.OndeVender(i, link, motivo)
            if c then return c, t, i end
            return nil, nil, i
        end
        if semValor then return nil end
        return "VENDER", motivo, i
    end

    if i.qualidade == 0 then
        if semValor then return nil end
        return "VENDER", (Din and Din.Moedas(i.preco) or ""), i
    end

    -- Outras classes: so conselho de dinheiro para materiais (equipamento depende da classe e da build).
    if ns.ehMago == false then
        if i.classe == MERCADORIA then return onde(nil) end
        return nil, nil, i
    end

    local usa = magoUsa(i)
    if usa == false then
        local tipo = (i.classe == ARMA) and "esta arma." or "esta armadura."
        local okC, classe = chamar(UnitClass, "player")
        return onde(((okC and classe) or "Mago") .. " não usa " .. tipo)
    end
    if usa == true then
        local melhor, nomeLugar, atual, obs = comparar(i, link)
        if obs then return nil, nil, i end
        if melhor then
            if (i.nivelReq or 0) > nivel then
                return "FUTURO", nomeLugar .. ", nível " .. i.nivelReq, i
            end
            return "EQUIPAR", nomeLugar, i
        end
        return onde("Pior que o seu (" .. nomeLugar .. ").")
    end

    if i.classe == BOLSA then
        return nil, nil, i
    end
    if i.classe == MERCADORIA then
        if i.sub == TECIDO then return "GUARDAR", "Alfaiataria", i end
        if i.sub == ENCANTAR then return "GUARDAR", "Encantamento", i end
        if i.sub == CARNE then return "GUARDAR", "Culinária", i end
        if i.sub == COURO or i.sub == ERVA or i.sub == METAL or i.sub == ELEMENTAL then
            return onde("Você não usa.")
        end
    end
    return nil, nil, i
end

------------------------------------------------------------------------
-- Varredura das bolsas.
------------------------------------------------------------------------
local function lerEspaco(bolsa, espaco)
    local cc = C_Container
    if not cc then return nil end
    local ok, d = chamar(cc.GetContainerItemInfo, bolsa, espaco)
    if not ok or type(d) ~= "table" then return nil end
    local link = d.hyperlink
    if not link or secreto(link) then return nil end
    return link, d.stackCount or 1, d.hasNoValue, d.itemID, d.isBound
end

function It.Analisar(nivel)
    It.carregando = false
    local r = { equipar = {}, futuro = {}, vender = {}, leilao = {}, desencantar = {}, banco = {}, bolsas = {}, livres = 0, total = 0, valorVenda = 0 }
    local cc = C_Container
    if not cc or type(cc.GetContainerNumSlots) ~= "function" then return r end

    local vagaBolsa = false
    for b = 1, 4 do
        local ok, n = pcall(cc.GetContainerNumSlots, b)
        if ok and n == 0 then vagaBolsa = true end
    end

    for bolsa = 0, 4 do
        local ok, n = pcall(cc.GetContainerNumSlots, bolsa)
        n = (ok and type(n) == "number") and n or 0
        r.total = r.total + n
        for espaco = 1, n do
            local link, qtd, semValor, _, vinculado = lerEspaco(bolsa, espaco)
            if not link then
                r.livres = r.livres + 1
            else
                local codigo, texto, i = It.Classificar(link, nivel)
                -- Item vinculado ao personagem nao pode ir ao Leilao: vai para o NPC.
                if (codigo == "LEILAO" or codigo == "BANCO") and vinculado and i then
                    codigo = "VENDER"
                    texto = (ns.Dinheiro and ns.Dinheiro.Moedas(i.preco or 0) or "?")
                end
                local item = { bolsa = bolsa, espaco = espaco, link = link, qtd = qtd,
                    nome = i and i.nome or "?", textura = i and i.textura, texto = texto,
                    id = i and i.id, qualidade = i and i.qualidade, lojaCada = i and i.preco or 0 }
                if codigo == "LEILAO" and ns.Dinheiro and i then
                    local liq, _, _, bruto = ns.Dinheiro.Leilao(i.id, link)
                    item.leilaoCada, item.leilaoBruto = liq, bruto
                elseif codigo == "DESENCANTAR" and ns.Dinheiro and i then
                    item.desencanto = ns.Dinheiro.Desencanto(i, link)
                elseif codigo == "BANCO" and ns.Dinheiro and i then
                    local liq, _, _, bruto = ns.Dinheiro.Leilao(i.id, link)
                    local g = ns.Dinheiro.Giro(i.id)
                    item.leilaoCada, item.leilaoBruto = liq, bruto
                    item.normalCada = g and ns.Dinheiro.Liquido(g.normal) or 0
                end
                if codigo == "EQUIPAR" then
                    r.equipar[#r.equipar + 1] = item
                elseif codigo == "FUTURO" then
                    r.futuro[#r.futuro + 1] = item
                elseif codigo == "VENDER" and not semValor then
                    r.vender[#r.vender + 1] = item
                    r.valorVenda = r.valorVenda + (i.preco or 0) * (qtd or 1)
                elseif codigo == "LEILAO" then
                    r.leilao[#r.leilao + 1] = item
                elseif codigo == "DESENCANTAR" then
                    r.desencantar[#r.desencantar + 1] = item
                elseif codigo == "BANCO" then
                    r.banco[#r.banco + 1] = item
                end
                if vagaBolsa and i and i.classe == BOLSA and i.sub == 0 then
                    r.bolsas[#r.bolsas + 1] = item
                end
            end
        end
    end
    It.ultima = r
    return r
end

------------------------------------------------------------------------
-- Linha na dica do jogo (bolsa, saque, recompensa de missao, comerciante...).
------------------------------------------------------------------------
-- Cada decisao tem uma cor so: a palavra na dica e o contorno da janelinha usam a mesma.
local COR_DECISAO = {
    VENDER = { 0.30, 0.85, 0.40 },       -- verde: comerciante
    LEILAO = { 1.00, 0.78, 0.25 },       -- dourado: Leilao
    DESENCANTAR = { 0.75, 0.50, 1.00 },  -- lilas
    EQUIPAR = { 0.35, 0.70, 1.00 },      -- azul
    FUTURO = { 0.80, 0.80, 0.85 },       -- prata: guardar
    GUARDAR = { 0.80, 0.80, 0.85 },
    BANCO = { 0.35, 0.85, 0.85 },        -- turquesa: guarde no banco e espere o preco voltar
}
local ROTULO = { VENDER = "VENDA NO NPC", LEILAO = "VENDA NO LEILÃO", DESENCANTAR = "DESENCANTE", EQUIPAR = "EQUIPAR",
    FUTURO = "GUARDAR", GUARDAR = "GUARDAR", BANCO = "GUARDE NO BANCO" }
local function hex(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end
local CORES = {}
for k, c in pairs(COR_DECISAO) do CORES[k] = hex(c) .. ROTULO[k] .. "|r" end

-- Contorno colorido: guarda a cor original e devolve quando a dica e limpa.
local corOriginal, ganchos = {}, {}
local function bordaDe(tooltip)
    local n = tooltip.NineSlice
    if n and type(n.SetBorderColor) == "function" then return n end
    return nil
end

local function restaurarBorda(tooltip)
    local orig = corOriginal[tooltip]
    if not orig then return end
    corOriginal[tooltip] = nil
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    local n = bordaDe(tooltip)
    if n then
        pcall(n.SetBorderColor, n, orig[1], orig[2], orig[3], orig[4])
        if orig.fundo and type(n.SetCenterColor) == "function" then
            local f = orig.fundo
            pcall(n.SetCenterColor, n, f[1], f[2], f[3], f[4])
        end
    end
end

local function pintarBorda(tooltip, c)
    local n = bordaDe(tooltip)
    if not n then return end
    if not corOriginal[tooltip] then
        local r, g, b, a = 1, 1, 1, 1
        if type(n.GetBorderColor) == "function" then
            local ok, r2, g2, b2, a2 = pcall(n.GetBorderColor, n)
            if ok and type(r2) == "number" then r, g, b, a = r2, g2, b2, a2 or 1 end
        end
        corOriginal[tooltip] = { r, g, b, a }
        if type(n.GetCenterColor) == "function" then
            local ok, r3, g3, b3, a3 = pcall(n.GetCenterColor, n)
            if ok and type(r3) == "number" then corOriginal[tooltip].fundo = { r3, g3, b3, a3 or 0.9 } end
        end
    end
    if not ganchos[tooltip] and tooltip.HookScript then
        ganchos[tooltip] = true
        pcall(tooltip.HookScript, tooltip, "OnTooltipCleared", restaurarBorda)
        pcall(tooltip.HookScript, tooltip, "OnHide", restaurarBorda)
    end
    pcall(n.SetBorderColor, n, c[1], c[2], c[3], 1)
    -- Fundo inteiro tingido com a cor da decisao, mantendo a transparencia original.
    local f = corOriginal[tooltip].fundo
    if f and type(n.SetCenterColor) == "function" then
        pcall(n.SetCenterColor, n, c[1] * 0.28, c[2] * 0.28, c[3] * 0.28, f[4])
    end
end

local function naDica(tooltip, data)
    if not tooltip or (tooltip.IsForbidden and tooltip:IsForbidden()) then return end
    if not ns.Ligado or not ns.Ligado("dicas_itens") then return end
    local link
    if tooltip.GetItem then
        local ok, _, l = pcall(tooltip.GetItem, tooltip)
        if ok then link = l end
    end
    if (not link or secreto(link)) and data and data.id and not secreto(data.id) then link = data.id end
    if not link or secreto(link) then return end
    local okN, nivel = chamar(UnitLevel, "player")
    local ok, codigo, texto = pcall(It.Classificar, link, okN and nivel or 1)
    if not ok or not codigo then return end
    -- Para outras classes, so as dicas de dinheiro (equipar e guardar sao pensadas para o Mago).
    if not ns.ehMago and (codigo == "EQUIPAR" or codigo == "FUTURO" or codigo == "GUARDAR") then return end
    tooltip:AddLine("|cffd4aa55Guia Forever:|r " .. (CORES[codigo] or codigo) .. "  " .. texto, 1, 1, 1, true)
    if COR_DECISAO[codigo] and ns.Ligado("dica_borda") then pintarBorda(tooltip, COR_DECISAO[codigo]) end
end

function It.InstalarDica()
    if It.dicaInstalada then return end
    if TooltipDataProcessor and type(TooltipDataProcessor.AddTooltipPostCall) == "function"
        and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        local ok = pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, naDica)
        It.dicaInstalada = ok
    end
end

------------------------------------------------------------------------
-- Botao no comerciante: vende o que esta marcado como VENDER, um por vez.
------------------------------------------------------------------------
local botao
local vendendo = false

local function dizer(t)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Guia Forever|r: " .. t) end
end

local function moedas(cobre)
    local o = math.floor(cobre / 10000)
    local p = math.floor((cobre % 10000) / 100)
    local c = cobre % 100
    local partes = {}
    if o > 0 then partes[#partes + 1] = o .. " de ouro" end
    if p > 0 then partes[#partes + 1] = p .. " de prata" end
    if c > 0 or #partes == 0 then partes[#partes + 1] = c .. " de cobre" end
    return table.concat(partes, ", ")
end
It.Moedas = moedas

local function comercianteAberto()
    return MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown()
end

function It.AtualizarBotao()
    if not botao then return end
    local r = It.ultima
    local n = r and #r.vender or 0
    if n > 0 then
        botao:SetText("Vender o que não serve (" .. n .. ")")
        botao:Enable()
    else
        botao:SetText("Nada para vender")
        botao:Disable()
    end
end

local function venderTudo()
    if vendendo then return end
    local okN, nivel = chamar(UnitLevel, "player")
    local r = It.Analisar(okN and nivel or 1)
    local fila = {}
    -- Sem precos carregados, so vende item cinza (nada de valor vai embora por engano).
    local temPrecos = ns.Dinheiro and ns.Dinheiro.TemPrecos and ns.Dinheiro.TemPrecos()
    for _, item in ipairs(r.vender) do if temPrecos or item.qualidade == 0 then fila[#fila + 1] = item end end
    if #fila == 0 then dizer("Nada para vender.") return end
    vendendo = true
    local vendidos, total = 0, 0
    local i = 0
    local function passo()
        i = i + 1
        local item = fila[i]
        local emCombate = InCombatLockdown and InCombatLockdown()
        if not item or emCombate or not comercianteAberto() or (ns.Ligado and not ns.Ligado("vender")) then
            vendendo = false
            if vendidos > 0 then
                dizer("Vendi " .. vendidos .. (vendidos == 1 and " item" or " itens") .. " por " .. moedas(total) .. ". Se vendeu algo errado, recompre na aba Recomprar do NPC.")
            end
            if ns.Pedir then ns.Pedir("bolsas", 0.3) end
            return
        end
        local link = lerEspaco(item.bolsa, item.espaco)
        if link == item.link then
            local inf = info(link)
            pcall(C_Container.UseContainerItem, item.bolsa, item.espaco)
            vendidos = vendidos + 1
            total = total + ((inf and inf.preco) or 0) * (item.qtd or 1)
        end
        C_Timer.After(0.2, passo)
    end
    passo()
end

function It.MostrarBotao()
    if not MerchantFrame then return end
    if not botao then
        local ok, b = pcall(CreateFrame, "Button", "MagoGuiaVender", MerchantFrame, "UIPanelButtonTemplate")
        if not ok or not b then return end
        botao = b
        b:SetSize(200, 24)
        b:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 6, -28)
        b:SetScript("OnClick", venderTudo)
        b:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Guia Forever")
            local r = It.ultima
            if r and #r.vender > 0 then
                GameTooltip:AddLine("Vai vender (" .. moedas(r.valorVenda) .. "):", 1, 1, 1)
                for k, item in ipairs(r.vender) do
                    if k > 15 then GameTooltip:AddLine("e mais " .. (#r.vender - 15) .. "...", 0.7, 0.7, 0.7) break end
                    GameTooltip:AddLine(item.link .. ((item.qtd or 1) > 1 and (" x" .. item.qtd) or ""), 1, 1, 1)
                end
                GameTooltip:AddLine("Errou? A aba Recomprar devolve.", 0.6, 0.6, 0.6)
            else
                GameTooltip:AddLine("Nada marcado para vender.", 1, 1, 1)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    local okN, nivel = chamar(UnitLevel, "player")
    It.Analisar(okN and nivel or 1)
    It.AtualizarBotao()
    botao:Show()
end

function It.EsconderBotao()
    if botao then botao:Hide() end
end

function It.ComercianteAberto()
    return comercianteAberto() and true or false
end
