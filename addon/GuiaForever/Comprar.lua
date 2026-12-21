-- Guia Forever: comprar do comerciante quantos quiser de uma vez (pedido do Davi, 17/12/2026; o Pablo quis dentro da janelinha).
-- O jogo so deixa Shift + clique, uma pilha por vez. Quando a pessoa abre essa janelinha num item do comerciante, o Guia
-- pendura embaixo dela um painel: quantidade acima de uma pilha, total em ouro, quantas compras, quanto cabe na bolsa,
-- lucro se for item da Revenda e um botao que compra tudo. Vale para qualquer item que se compra so com dinheiro.
-- So compra no clique da pessoa, nunca sozinho. Compra em varias vezes (pilha maxima do jogo, pacotes inteiros), com um
-- intervalo pequeno entre elas, e para sozinho se o dinheiro acabar, a bolsa encher, o comerciante fechar, o estoque acabar
-- ou o jogo recusar. BuyMerchantItem e liberado para addon: o NaowhForever_QoL instalado no Forever compra assim.
local ADDON, ns = ...
local C = {}
ns.Comprar = C
C.INTERVALO = 0.3     -- segundos entre duas compras
C.CONFERE = 1         -- segundos depois da ultima compra para conferir o que chegou

local function chamar(f, ...)
    if type(f) ~= "function" then return false end
    return pcall(f, ...)
end
local function moedas(c)
    if ns.Dinheiro and ns.Dinheiro.Moedas then return ns.Dinheiro.Moedas(c) end
    return tostring(c or 0)
end
local function avisar(t)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffd1a85aGuia Forever:|r " .. t) end
end
local function ouro()
    local ok, m = chamar(GetMoney)
    return ok and type(m) == "number" and m or nil
end
local function quantos(id)
    local ok, n = chamar(C_Item and C_Item.GetItemCount, id)
    if not ok or type(n) ~= "number" then ok, n = chamar(GetItemCount, id) end
    return ok and type(n) == "number" and n or nil
end

local lojaAberta = false
function C.LojaAberta() return lojaAberta end

-- Um item da loja: id, nome, preco (de uma compra), pacote (unidades por compra), disponivel (-1 = sem limite,
-- contado em compras), maxima (unidades numa chamada so) e extra (custa algo alem de dinheiro).
function C.ItemDaLoja(k)
    local okI, id = chamar(GetMerchantItemID, k)
    if not okI or type(id) ~= "number" then return nil end
    local nome, preco, pacote, disponivel, extra
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local ok, t = pcall(C_MerchantFrame.GetItemInfo, k)
        if ok and type(t) == "table" then
            nome, preco, pacote, disponivel, extra = t.name, t.price, t.stackCount, t.numAvailable, t.hasExtendedCost or t.currencyID
        end
    end
    if not preco then
        local ok, n, _, p, q, d, _, _, ext = chamar(GetMerchantItemInfo, k)
        if ok then nome, preco, pacote, disponivel, extra = n, p, q, d, ext end
    end
    pacote = math.max(1, math.floor(tonumber(pacote) or 1))
    local okM, maxima = chamar(GetMerchantItemMaxStack, k)
    maxima = okM and tonumber(maxima) or pacote
    return { k = k, id = id, nome = nome, preco = preco, pacote = pacote, disponivel = tonumber(disponivel) or -1,
        extra = extra and true or false, maxima = math.max(pacote, maxima) }
end

-- Divide a compra em chamadas: cada uma com no maximo `maxima` unidades e sempre pacotes inteiros.
-- Ex.: 40 pacotes de 5 com maxima 20 = 10 chamadas de 20 unidades. Devolve a lista em unidades.
function C.Dividir(pacotes, pacote, maxima)
    pacote = math.max(1, math.floor(pacote or 1))
    local porVez = math.max(1, math.floor((maxima or pacote) / pacote)) * pacote
    local t, falta = {}, math.max(0, math.floor(pacotes or 0)) * pacote
    while falta > 0 do
        local n = math.min(falta, porVez)
        t[#t + 1] = n
        falta = falta - n
    end
    return t
end

-- Quantas unidades do item ainda cabem na bolsa (nil = nao da para saber; o jogo avisa se encher).
function C.Espaco(id)
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then return nil end
    local okP, pilha = chamar(C_Item and C_Item.GetItemMaxStackSizeByID, id)
    if not okP or type(pilha) ~= "number" then
        local ok, _, _, _, _, _, _, _, mx = chamar((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
        pilha = ok and mx or nil
    end
    if type(pilha) ~= "number" or pilha < 1 then return nil end
    local okF, familia = chamar(C_Item and C_Item.GetItemFamily, id)
    familia = okF and type(familia) == "number" and familia or 0
    local espaco = 0
    for bolsa = 0, (NUM_BAG_SLOTS or 4) do
        -- Bolsa especial (de ervas, de minerio...) so serve para o que e dela.
        local okL, _, tipo = chamar(C_Container.GetContainerNumFreeSlots, bolsa)
        local serve = not okL or not tipo or tipo == 0 or (bit and bit.band and bit.band(tipo, familia) ~= 0)
        if serve then
            local okN, n = chamar(C_Container.GetContainerNumSlots, bolsa)
            for s = 1, (okN and type(n) == "number" and n or 0) do
                local okI, info = chamar(C_Container.GetContainerItemInfo, bolsa, s)
                if okI and info == nil then
                    espaco = espaco + pilha
                elseif okI and type(info) == "table" and info.itemID == id then
                    espaco = espaco + math.max(0, pilha - (info.stackCount or 0))
                end
            end
        end
    end
    return espaco
end

------------------------------------------------------------------------
-- A compra em si
------------------------------------------------------------------------
local compra       -- { k, id, nome, pacote, preco, maxima, pedidos, feitos (compras), unidades, ouro0, qtd0, erro }
C.ultimo = nil     -- { pacotes, unidades, gasto, pacote, motivo, texto }
function C.Comprando() return compra end
function C.AoMudar() end   -- o painel troca por uma que redesenha

local function texto(c, unid, gasto, motivo)
    local nome = c.nome or ("item " .. c.id)
    if unid <= 0 then return "não comprei " .. nome .. (motivo and (": " .. motivo) or "") .. "." end
    local pac = math.floor(unid / c.pacote)
    local t
    if c.pacote > 1 then
        t = "comprou " .. pac .. (pac == 1 and " pacote" or " pacotes") .. " de " .. nome .. " (" .. unid .. " unidades) por " .. moedas(gasto) .. "."
    else
        t = "comprou " .. unid .. " " .. nome .. " por " .. moedas(gasto) .. "."
    end
    if motivo then t = t .. " Parei antes: " .. motivo .. "." end
    return t
end

local function terminar(motivo)
    local c = compra
    if not c then return end
    compra = nil
    c.motivo = motivo
    -- O jogo confirma a compra um pouco depois: confere o dinheiro e a bolsa depois de 1 s.
    local function fim()
        local agoraO, agoraQ = ouro(), quantos(c.id)
        local veio = (c.qtd0 and agoraQ) and (agoraQ - c.qtd0) or nil
        local unid = (veio and veio > 0) and veio or c.unidades
        local gasto = (c.ouro0 and agoraO) and (c.ouro0 - agoraO) or nil
        -- Nada na bolsa e nenhum dinheiro gasto: o comerciante recusou. Antes dizia "comprou".
        if c.feitos > 0 and veio == 0 and gasto and gasto <= 0 then unid, gasto, motivo = 0, 0, motivo or "o comerciante não entregou" end
        if unid > 0 and (not gasto or gasto <= 0) then gasto = math.floor(unid / c.pacote) * c.preco end
        local t = texto(c, unid, gasto, motivo)
        C.ultimo = { pacotes = math.floor(unid / c.pacote), unidades = unid, gasto = gasto, pacote = c.pacote, motivo = motivo, texto = t }
        avisar(t)
        pcall(C.AoMudar)
    end
    if C_Timer and c.feitos > 0 then C_Timer.After(C.CONFERE, fim) else fim() end
    pcall(C.AoMudar)
end

local passo
passo = function()
    local c = compra
    if not c then return end
    if c.erro then return terminar(c.erro) end
    if c.feitos >= c.pedidos then return terminar() end
    if not lojaAberta then return terminar("o comerciante fechou") end
    local x = C.ItemDaLoja(c.k)
    if not x or x.id ~= c.id then return terminar("a lista do comerciante mudou") end
    local n = math.min(c.pedidos - c.feitos, math.max(1, math.floor(c.maxima / c.pacote)))
    -- Estoque limitado (contado em compras).
    if x.disponivel >= 0 then
        if x.disponivel == 0 then return terminar("o estoque do comerciante acabou") end
        n = math.min(n, x.disponivel)
    end
    -- Dinheiro: o do jogo pode ainda nao ter descontado a compra anterior; vale o menor.
    local o = ouro()
    if o then
        if c.ouro0 then o = math.min(o, c.ouro0 - c.feitos * c.preco) end
        local da = math.floor(o / c.preco)
        if da < 1 then return terminar("o dinheiro acabou") end
        n = math.min(n, da)
    end
    -- Bolsa: desconta o que ja foi comprado e ainda nao chegou.
    local esp = C.Espaco(c.id)
    if esp then
        local agoraQ = quantos(c.id)
        local chegou = (agoraQ and c.qtd0) and math.max(0, agoraQ - c.qtd0) or c.unidades
        esp = esp - math.max(0, c.unidades - chegou)
        local cabe = math.floor(esp / c.pacote)
        if cabe < 1 then return terminar("a bolsa encheu") end
        n = math.min(n, cabe)
    end
    local ok = chamar(BuyMerchantItem, c.k, n * c.pacote)
    if not ok then return terminar("o jogo recusou a compra") end
    c.feitos, c.unidades = c.feitos + n, c.unidades + n * c.pacote
    pcall(C.AoMudar)
    if C_Timer then C_Timer.After(C.INTERVALO, passo) else passo() end
end

-- So chamado pelo clique da pessoa no botao Comprar.
function C.Comprar(k, pacotes)
    if compra then return false, "espere a compra anterior terminar" end
    if not lojaAberta then return false, "abra o comerciante primeiro" end
    local x = C.ItemDaLoja(k)
    if not x or x.extra or type(x.preco) ~= "number" or x.preco <= 0 then return false, "esse item não se compra só com dinheiro" end
    pacotes = math.floor(tonumber(pacotes) or 0)
    if pacotes < 1 then return false, "escreva quantos quer comprar" end
    compra = { k = k, id = x.id, nome = x.nome, pacote = x.pacote, preco = x.preco, maxima = x.maxima, pedidos = pacotes,
        feitos = 0, unidades = 0, ouro0 = ouro(), qtd0 = quantos(x.id) }
    C.ultimo = nil
    passo()
    return true
end

-- O jogo recusou (bolsa cheia, sem dinheiro, esgotado...): para na proxima volta e diz o motivo do jogo.
function C.ErroDoJogo(msg)
    if compra and not compra.erro then
        compra.erro = (type(msg) == "string" and msg ~= "") and ("o jogo disse \"" .. msg .. "\"") or "o jogo recusou a compra"
    end
end

------------------------------------------------------------------------
-- A conta mostrada na janela (sem desenho: os testes conferem isto)
------------------------------------------------------------------------
-- Revenda do item (qualquer cor), ou nil.
function C.Revenda(id)
    local Din = ns.Dinheiro
    local ok, lista = pcall(function() return Din and Din.Revendas and Din.Revendas() end)
    if not ok or type(lista) ~= "table" then return nil end
    for _, e in ipairs(lista) do if e.id == id then return e end end
    return nil
end

-- Quantidade que ja vem escrita, em pacotes (ou unidades, se o item e avulso): uma pilha do jogo.
-- O Guia diz o que comprar, nao quanto (Pablo, 20/12): a pessoa troca o numero se quiser.
function C.Sugestao(x)
    local e = C.Revenda(x.id)
    return math.max(1, math.floor(x.maxima / x.pacote)), e
end

-- O maximo que da para comprar agora, em pacotes, e o que limita: "dinheiro", "bolsa" ou "estoque".
function C.Maximo(x)
    local max, porque = 9999, nil
    local o = ouro()
    if o and x.preco and x.preco > 0 then max, porque = math.floor(o / x.preco), "dinheiro" end
    local esp = C.Espaco(x.id)
    if esp and math.floor(esp / x.pacote) < max then max, porque = math.floor(esp / x.pacote), "bolsa" end
    if x.disponivel >= 0 and x.disponivel < max then max, porque = x.disponivel, "estoque" end
    return math.max(0, max), porque, esp
end

-- O numero que ja vem escrito: a sugestao, mas nunca mais do que cabe na bolsa, o dinheiro e o estoque.
function C.Inicial(x)
    local q = C.Sugestao(x)
    local max = C.Maximo(x)
    if max >= 1 then q = math.min(q, max) end
    return q
end

-- Tudo o que a janela mostra para `pacotes`.
function C.Conta(x, pacotes)
    pacotes = math.max(0, math.floor(tonumber(pacotes) or 0))
    local r = { pacotes = pacotes, unidades = pacotes * x.pacote, total = pacotes * (x.preco or 0),
        compras = #C.Dividir(pacotes, x.pacote, x.maxima) }
    r.maximo, r.limite, r.cabe = C.Maximo(x)
    local e = C.Revenda(x.id)
    if e and e.sobra then r.lucro, r.estado = e.sobra * r.unidades, e.estado end
    return r
end

local function plural(n, um, varios) return n .. " " .. (n == 1 and um or varios) end
local function rotulo(qtd, pacote)
    qtd = math.floor(tonumber(qtd) or 0)
    if pacote > 1 then return "Comprar " .. plural(qtd, "pacote", "pacotes") end
    return "Comprar " .. qtd
end
C.Rotulo = rotulo

-- As linhas de texto da janela: { quantas, total, bolsa, lucro, aviso }.
function C.Textos(x, r)
    local t = {}
    t.quantas = (x.pacote > 1 and (plural(r.unidades, "unidade", "unidades") .. " em ") or "") .. plural(r.compras, "compra", "compras")
    t.total = "Total: " .. moedas(r.total)
    t.bolsa = r.cabe and ("Cabe na bolsa: " .. r.cabe) or nil
    if r.lucro then
        local cor = r.estado == "compre" and "|cff73d973" or "|cffffd100"
        t.lucro = cor .. "Lucro na Revenda: " .. moedas(r.lucro) .. "|r"
            .. (r.estado ~= "compre" and " |cff9d9d9d(hoje não é o melhor dia)|r" or "")
    end
    if r.pacotes > r.maximo then
        local quanto = x.pacote > 1 and plural(r.maximo, "pacote", "pacotes") or tostring(r.maximo)
        t.aviso = "|cffff6060" .. (r.limite == "bolsa" and ("Na bolsa cabem " .. quanto)
            or r.limite == "estoque" and ("O comerciante só tem " .. quanto)
            or ("O dinheiro dá para " .. quanto)) .. "|r"
    end
    return t
end

------------------------------------------------------------------------
-- Painel preso embaixo da janela do Shift + clique do comerciante
------------------------------------------------------------------------
-- O jogo abre a janelinha (StackSplitFrame) para escolher ate uma pilha. O Guia nao mexe em nada dela: so
-- pendura logo embaixo um painel do mesmo tamanho, que some junto com ela. Vale para qualquer item que se
-- compra so com dinheiro. Se a compra em lote do NaowhForever estiver ligada, o Guia fica quieto (ela troca
-- a janelinha pela dela).
local painel, atual, aberto
local LARG = 262   -- 17/12: mais largo para "pacotes de N" nao ficar embaixo do Max

function C.NaowhLigado()
    local ok, sim = pcall(function()
        local S = _G.NaowhForever and _G.NaowhForever.QoLSettings
        return S and S.Get and S.Get("enabled") and S.Get("bulkBuy")
    end)
    return ok and sim and true or false
end

local function estilo() return ns.Janela and ns.Janela.estilo end

local function botao(pai, texto, larg)
    local b = CreateFrame("Button", nil, pai, "UIPanelButtonTemplate")
    b:SetSize(larg, 20)
    b:SetText(texto)
    return b
end

local function criar()
    if painel or not (CreateFrame and StackSplitFrame) then return painel end
    local E = estilo()
    local f = CreateFrame("Frame", "MagoGuiaCompraLote", StackSplitFrame)
    painel = f
    f:SetWidth(LARG)
    -- 17/12 (Davi): "e pra deixar so o lote". O painel cobre a janelinha do jogo no lugar dela, e a
    -- janelinha some (so fica transparente; volta ao fechar). Nenhuma funcao do jogo e trocada.
    local cobre = f.SetIgnoreParentAlpha and StackSplitFrame.SetAlpha and pcall(f.SetIgnoreParentAlpha, f, true)
    if cobre then
        f:SetPoint("TOP", StackSplitFrame, "TOP", 0, 0)
        f:SetScript("OnShow", function() pcall(StackSplitFrame.SetAlpha, StackSplitFrame, 0) end)
        f:SetScript("OnHide", function() pcall(StackSplitFrame.SetAlpha, StackSplitFrame, 1) end)
    else
        f:SetPoint("TOP", StackSplitFrame, "BOTTOM", 0, -2)   -- jogo sem esse recurso: fica embaixo, como antes
    end
    f:SetFrameStrata(StackSplitFrame.GetFrameStrata and StackSplitFrame:GetFrameStrata() or "DIALOG")
    if f.SetFrameLevel and StackSplitFrame.GetFrameLevel then pcall(f.SetFrameLevel, f, StackSplitFrame:GetFrameLevel() + 20) end
    f:EnableMouse(true)
    local base = f:CreateTexture(nil, "BACKGROUND", nil, 0)
    base:SetAllPoints()
    if E then
        E.cor(base, 0.04, 0.04, 0.06, 0.94)
        local fundo = f:CreateTexture(nil, "BACKGROUND", nil, 1)
        fundo:SetAllPoints()
        E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
        E.moldura(f, E.OURO[1], E.OURO[2], E.OURO[3], 0.9)
    elseif base.SetColorTexture then base:SetColorTexture(0.05, 0.05, 0.07, 0.94) end

    f.titulo = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    f.titulo:SetPoint("TOPLEFT", 10, -8)
    f.titulo:SetText("COMPRAR EM LOTE")
    f.marca = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.marca:SetPoint("TOPRIGHT", -10, -8)
    f.marca:SetText("Guia Forever")

    -- Quantidade: campo, - e + (um pacote), Max.
    f.menos = botao(f, "-", 22)
    f.menos:SetPoint("TOPLEFT", 10, -26)
    f.campo = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    f.campo:SetSize(46, 18)
    f.campo:SetPoint("LEFT", f.menos, "RIGHT", 8, 0)
    f.campo:SetAutoFocus(false)
    f.campo:SetNumeric(true)
    f.campo:SetMaxLetters(4)
    f.campo:SetJustifyH("CENTER")
    f.mais = botao(f, "+", 22)
    f.mais:SetPoint("LEFT", f.campo, "RIGHT", 4, 0)
    f.unidade = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.unidade:SetPoint("LEFT", f.mais, "RIGHT", 6, 0)
    f.max = botao(f, "Máx", 44)
    f.max:SetPoint("TOPRIGHT", -10, -26)

    local function texto(fonte, y)
        local fs = f:CreateFontString(nil, "OVERLAY", fonte)
        fs:SetPoint("TOPLEFT", 12, y)
        fs:SetPoint("RIGHT", -12, 0)
        fs:SetJustifyH("LEFT")
        return fs
    end
    f.total = texto("GameFontHighlight", -54)
    f.quantas = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.quantas:SetPoint("TOPLEFT", 12, -70)   -- 17/12: linha propria; ao lado do total ficava encavalado (print do Davi)
    f.bolsa = texto("GameFontDisableSmall", -72)
    f.lucro = texto("GameFontHighlightSmall", -86)
    f.aviso = texto("GameFontHighlightSmall", -100)

    f.comprar = botao(f, "Comprar tudo", LARG - 20)
    f.comprar:SetHeight(22)
    f.status = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    f.status:SetPoint("LEFT", 12, 0)
    f.status:SetPoint("RIGHT", -12, 0)
    f.status:SetJustifyH("LEFT")
    if f.status.SetWordWrap then f.status:SetWordWrap(true) end

    local function valor() return math.floor(tonumber(f.campo:GetText()) or 0) end
    local function por(n)
        f.campo:ClearFocus()
        f.campo:SetText(tostring(math.max(1, n)))
    end
    f.menos:SetScript("OnClick", function() por(valor() - 1) end)
    f.mais:SetScript("OnClick", function() por(valor() + 1) end)
    f.max:SetScript("OnClick", function() if atual then por(C.Maximo(atual)) end end)
    f.campo:SetScript("OnTextChanged", function() pcall(C.Desenhar) end)
    f.campo:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    f.campo:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    f.comprar:SetScript("OnClick", function()
        if not atual then return end
        f.campo:ClearFocus()
        local ok, motivo = C.Comprar(atual.k, valor())
        if not ok and motivo then avisar(motivo .. ".") end
    end)
    f.comprar:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Compra tudo de uma vez", 1, 0.82, 0.35)
        GameTooltip:AddLine("Em várias compras seguidas, sempre pacotes inteiros. Para sozinho se o dinheiro acabar, a bolsa encher, o estoque acabar ou a janela do comerciante fechar.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    f.comprar:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    f:Hide()
    return f
end

-- Redesenha o painel com o item e o numero do campo.
function C.Desenhar()
    local f, x = painel, atual
    if not (f and x) then return end
    local q = tonumber(f.campo:GetText()) or 0
    local r = C.Conta(x, q)
    local t = C.Textos(x, r)
    f.unidade:SetText(x.pacote > 1 and ("pacotes de " .. x.pacote) or "unidades")
    f.total:SetText(t.total)
    f.quantas:SetText(t.quantas)
    local y = -86
    for _, par in ipairs({ { f.bolsa, t.bolsa }, { f.lucro, t.lucro }, { f.aviso, t.aviso } }) do
        local fs, v = par[1], par[2]
        if v then fs:ClearAllPoints(); fs:SetPoint("TOPLEFT", 12, y); fs:SetPoint("RIGHT", -12, 0); fs:SetText(v); fs:Show(); y = y - 14
        else fs:Hide() end
    end
    y = y - 6
    f.comprar:ClearAllPoints()
    f.comprar:SetPoint("TOP", f, "TOP", 0, y)
    f.comprar:SetText(rotulo(r.pacotes, x.pacote))
    local pode = not compra and r.pacotes >= 1 and r.maximo >= 1
    if pode then f.comprar:Enable() else f.comprar:Disable() end
    y = y - 26
    local st
    if compra then
        st = "Comprando " .. (compra.nome or "") .. ": " .. compra.feitos .. " de " .. compra.pedidos .. (compra.pacote > 1 and " pacotes" or "")
    elseif C.ultimo then
        st = C.ultimo.texto:gsub("^%l", string.upper)
    end
    if st then
        f.status:ClearAllPoints(); f.status:SetPoint("TOPLEFT", 12, y); f.status:SetPoint("RIGHT", -12, 0)
        f.status:SetText(st); f.status:Show()
        local ok, h = pcall(f.status.GetStringHeight, f.status)
        y = y - ((ok and type(h) == "number" and h > 0) and h or 24) - 4
    else
        f.status:Hide()
    end
    f:SetHeight(-y + 6)
end
C.AoMudar = function() if painel and painel:IsShown() then pcall(C.Desenhar) end end

-- A janelinha do jogo abriu num item do comerciante: mostra o painel (ou nao, e diz por que).
function C.Abrir(k)
    if ns.Ligado and not ns.Ligado("comprar_lote") then return false, "desligado" end
    if C.NaowhLigado() then return false, "naowh" end
    if not lojaAberta then return false, "loja" end
    if MerchantFrame and MerchantFrame.selectedTab and MerchantFrame.selectedTab ~= 1 then return false, "recompra" end
    local x = C.ItemDaLoja(k)
    if not x or x.extra or type(x.preco) ~= "number" or x.preco <= 0 then return false, "nao e so dinheiro" end
    x.nome = x.nome or ("item " .. x.id)
    local mudou = not atual or atual.id ~= x.id
    atual = x
    if mudou and not compra then C.ultimo = nil end
    if not criar() then return true end
    if mudou then painel.campo:SetText(tostring(C.Inicial(x))) end
    pcall(C.Desenhar)
    painel:Show()
    return true
end
function C.Atual() return atual end

-- Liga nos dois pontos do jogo (so observa: nao troca nenhuma funcao dele, nada de "taint").
local engatado, recemAberta
function C.Engatar()
    if engatado or type(hooksecurefunc) ~= "function" or not StackSplitFrame then return end
    engatado = true
    if StackSplitFrame.OpenStackSplitFrame then
        pcall(hooksecurefunc, StackSplitFrame, "OpenStackSplitFrame", function(_, _, dono) recemAberta = dono end)
    end
    if StackSplitFrame.HookScript then
        pcall(StackSplitFrame.HookScript, StackSplitFrame, "OnHide", function() if painel then painel:Hide() end end)
    end
    if type(MerchantItemButton_OnModifiedClick) == "function" then
        pcall(hooksecurefunc, "MerchantItemButton_OnModifiedClick", function(botaoJogo)
            local fresca = recemAberta == botaoJogo
            recemAberta = nil
            if not fresca or not (StackSplitFrame:IsShown() and StackSplitFrame.owner == botaoJogo) then return end
            local ok, mostrou = pcall(C.Abrir, botaoJogo:GetID())
            if not (ok and mostrou) and painel then painel:Hide() end
        end)
    end
end

------------------------------------------------------------------------
-- Eventos
------------------------------------------------------------------------
local ev = CreateFrame and CreateFrame("Frame")
if ev then
    for _, nome in ipairs({ "PLAYER_LOGIN", "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED", "UI_ERROR_MESSAGE" }) do pcall(ev.RegisterEvent, ev, nome) end
    ev:SetScript("OnEvent", function(_, evento, a1, a2)
        if evento == "PLAYER_LOGIN" then
            pcall(C.Engatar)
        elseif evento == "MERCHANT_SHOW" then
            lojaAberta = true
            C.ultimo = nil
            pcall(C.Engatar)
        elseif evento == "MERCHANT_UPDATE" then
            if lojaAberta and not compra then C.AoMudar() end
        elseif evento == "MERCHANT_CLOSED" then
            lojaAberta = false
            atual = nil
            if painel then painel:Hide() end
        elseif evento == "UI_ERROR_MESSAGE" then
            C.ErroDoJogo(type(a2) == "string" and a2 or a1)
        end
    end)
end

-- Para os testes: abrir e fechar o comerciante sem o evento.
function C.MarcarLoja(aberta) lojaAberta = aberta and true or false end
