-- Guia Forever: o visual novo (2.0). Fontes, cores, espacos e pecas que todas as janelas vao usar.
-- Pesquisa em planos/guia-visual-pesquisa.md. Primeira peca de amostra: /guia exemplo (a Revenda no desenho novo).
local ADDON, ns = ...

local V = {}
ns.Visual = V

------------------------------------------------------------------------
-- Cores: cada uma tem um sentido so. Status sempre vem com bolinha ou palavra junto.
------------------------------------------------------------------------
V.cor = {
    fundoCima = { 0.10, 0.11, 0.15, 0.96 }, fundoBaixo = { 0.04, 0.045, 0.07, 0.96 },
    superficie = { 1, 1, 1, 0.05 }, zebra = { 1, 1, 1, 0.03 },
    moldura = { 0.82, 0.66, 0.33, 0.9 }, titulo = { 1, 0.82, 0 }, rotulo = { 0.79, 0.65, 0.35 },
    texto = { 0.95, 0.94, 0.92 }, apoio = { 0.66, 0.64, 0.60 }, legenda = { 0.54, 0.52, 0.49 },
    fazer = { 0.35, 0.88, 0.48 }, atencao = { 1, 0.71, 0.24 }, ruim = { 1, 0.38, 0.38 }, caminho = { 0.35, 0.72, 1 },
    cinza = { 0.55, 0.55, 0.55 },
}
local BOLINHA = { fazer = "Interface\\COMMON\\Indicator-Green", atencao = "Interface\\COMMON\\Indicator-Yellow",
    ruim = "Interface\\COMMON\\Indicator-Red", cinza = "Interface\\COMMON\\Indicator-Gray" }

local function hex(c) return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)) end
V.hex = hex

------------------------------------------------------------------------
-- Fontes: 12 ou mais para o que decide; 10 so para legenda. Numeros em fonte estreita, alinhados a direita.
------------------------------------------------------------------------
local FONTES = {
    Titulo = { "Fonts\\FRIZQT__.TTF", 14 }, Destaque = { "Fonts\\FRIZQT__.TTF", 16 }, Corpo = { "Fonts\\FRIZQT__.TTF", 12 },
    Apoio = { "Fonts\\FRIZQT__.TTF", 11 }, Legenda = { "Fonts\\FRIZQT__.TTF", 10 },
    Numero = { "Fonts\\ARIALN.TTF", 14 }, NumeroGrande = { "Fonts\\ARIALN.TTF", 18 },
}
V.fonte = {}
function V.Fonte(nome)
    if V.fonte[nome] then return V.fonte[nome] end
    local f = FONTES[nome]
    local obj = CreateFont and CreateFont("GuiaForeverFonte" .. nome)
    if obj then
        pcall(obj.SetFont, obj, f[1], f[2], "")
        if obj.SetShadowOffset then obj:SetShadowOffset(1, -1); obj:SetShadowColor(0, 0, 0, 1) end
    end
    V.fonte[nome] = obj
    return obj
end

local function textura(t, c)
    if t.SetColorTexture then t:SetColorTexture(c[1], c[2], c[3], c[4] or 1) else t:SetTexture(c[1], c[2], c[3], c[4] or 1) end
end
V.Pintar = textura

function V.Texto(pai, fonte, c, alinhar)
    local fs = pai:CreateFontString(nil, "OVERLAY")
    local obj = V.Fonte(fonte)
    if obj then fs:SetFontObject(obj) else fs:SetFontObject(GameFontNormal) end
    c = c or V.cor.texto
    fs:SetTextColor(c[1], c[2], c[3])
    fs:SetJustifyH(alinhar or "LEFT")
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    return fs
end

------------------------------------------------------------------------
-- Dinheiro: moedas do jogo e sem poeira (acima de 1 ouro, sem cobre). sinal = true poe "+" verde ou "-" vermelho.
------------------------------------------------------------------------
local OURO, PRATA, COBRE = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t", "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t",
    "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
-- tudo = true mostra ate o cobre: quando a conta entre dois precos aparece na tela, ela tem de fechar.
function V.Ouro(cobre, sinal, tudo)
    cobre = math.floor(tonumber(cobre) or 0)
    local neg = cobre < 0
    if neg then cobre = -cobre end
    local o, p, c = math.floor(cobre / 10000), math.floor(cobre % 10000 / 100), cobre % 100
    local t = {}
    if o > 0 then t[#t + 1] = o .. OURO end
    if p > 0 and o < 100 then t[#t + 1] = p .. PRATA end
    if (o == 0 or tudo) and (c > 0 or #t == 0) then t[#t + 1] = c .. COBRE end
    local s = table.concat(t, " ")
    if not sinal then return s end
    return (neg and (hex(V.cor.ruim) .. "-") or (hex(V.cor.fazer) .. "+")) .. "|r" .. s
end

------------------------------------------------------------------------
-- Moldura unica: degrade, borda de 1 px dourada, cabecalho de 32 com icone, titulo e X. Arrasta pelo cabecalho.
------------------------------------------------------------------------
function V.Janela(nome, largura, alturaJ, titulo, icone, semEsc)
    local f = CreateFrame("Frame", nome, UIParent)
    f:SetSize(largura, alturaJ)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    local E = ns.Janela and ns.Janela.estilo
    local fundo = f:CreateTexture(nil, "BACKGROUND")
    fundo:SetAllPoints()
    if E and E.degrade then E.degrade(fundo, V.cor.fundoCima, V.cor.fundoBaixo) else textura(fundo, V.cor.fundoBaixo) end
    if E and E.moldura then local m = V.cor.moldura; E.moldura(f, m[1], m[2], m[3], m[4]) end

    local cab = CreateFrame("Frame", nil, f)
    cab:SetPoint("TOPLEFT"); cab:SetPoint("TOPRIGHT"); cab:SetHeight(32)
    cab:EnableMouse(true)
    cab:RegisterForDrag("LeftButton")
    cab:SetScript("OnDragStart", function() f:StartMoving() end)
    cab:SetScript("OnDragStop", function() f:StopMovingOrSizing(); if ns.Janela and ns.Janela.GuardarLugar then ns.Janela.GuardarLugar(f, nome) end end)
    f.cab = cab

    local ic = cab:CreateTexture(nil, "ARTWORK")
    ic:SetSize(20, 20); ic:SetPoint("LEFT", 12, 0)
    ic:SetTexture(icone or "Interface\\Icons\\INV_Misc_Coin_02")
    if ic.SetTexCoord then ic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    local t = V.Texto(cab, "Titulo", V.cor.titulo)
    t:SetPoint("LEFT", ic, "RIGHT", 8, 0)
    t:SetText(titulo)
    f.titulo, f.icone = t, ic

    local x = CreateFrame("Button", nil, cab, "UIPanelCloseButton")
    x:SetSize(24, 24); x:SetPoint("RIGHT", -4, 0)
    x:SetScript("OnClick", function() f:Hide() end)

    -- Linha dourada sob o cabecalho, que some para a direita.
    local l = f:CreateTexture(nil, "ARTWORK")
    l:SetPoint("TOPLEFT", 12, -32); l:SetPoint("TOPRIGHT", -12, -32); l:SetHeight(1)
    textura(l, { 1, 1, 1, 1 })
    if l.SetGradient and CreateColor then
        local m = V.cor.moldura
        pcall(l.SetGradient, l, "HORIZONTAL", CreateColor(m[1], m[2], m[3], 0.9), CreateColor(m[1], m[2], m[3], 0))
    else textura(l, V.cor.moldura) end

    local rod = V.Texto(f, "Legenda", V.cor.legenda)
    rod:SetPoint("BOTTOMLEFT", 12, 8); rod:SetPoint("BOTTOMRIGHT", -12, 8)
    f.rodape = rod
    if ns.Janela and ns.Janela.LugarGuardado then pcall(ns.Janela.LugarGuardado, f, nome) end
    if not semEsc and ns.Janela and ns.Janela.FecharNoEsc then pcall(ns.Janela.FecharNoEsc, nome) end
    if ns.Janela and ns.Janela.PorCima then ns.Janela.PorCima(f) end
    return f
end

-- Bolinha de status mais a palavra (nunca so cor).
function V.Estado(pai)
    local b = pai:CreateTexture(nil, "ARTWORK")
    b:SetSize(10, 10)
    local p = V.Texto(pai, "Apoio", V.cor.apoio, "RIGHT")
    b:SetPoint("RIGHT", p, "LEFT", -4, 0)      -- quem usa posiciona a palavra; a bolinha vai junto, a esquerda
    local e = { bola = b, palavra = p, ehEstado = true }
    function e:Mostrar(tipo, palavra)
        local c = V.cor[tipo] or V.cor.cinza
        b:SetTexture(BOLINHA[tipo] or BOLINHA.cinza)
        p:SetText(palavra or ""); p:SetTextColor(c[1], c[2], c[3])
        b:SetShown(palavra ~= nil); p:SetShown(palavra ~= nil)
    end
    return e
end

------------------------------------------------------------------------
-- Abas: texto + 16 de cada lado; a ativa fica dourada, com fundo e traco de 2 px embaixo.
------------------------------------------------------------------------
function V.Abas(pai, nomes, aoEscolher)
    local abas, x = {}, 12
    for i, nomeA in ipairs(nomes) do
        local b = CreateFrame("Button", nil, pai)
        local t = V.Texto(b, "Apoio", V.cor.apoio, "CENTER")
        t:SetPoint("CENTER", 0, 1); t:SetText(nomeA)
        local sw = t:GetStringWidth()
        local w = (type(sw) == "number" and sw or 40) + 32
        b:SetSize(w, 24); b:SetPoint("TOPLEFT", pai, "TOPLEFT", x, -40)
        x = x + w + 4
        local fundo = b:CreateTexture(nil, "BACKGROUND"); fundo:SetAllPoints(); textura(fundo, { 0.82, 0.66, 0.33, 0.16 })
        local traco = b:CreateTexture(nil, "ARTWORK"); traco:SetPoint("BOTTOMLEFT"); traco:SetPoint("BOTTOMRIGHT"); traco:SetHeight(2)
        textura(traco, V.cor.moldura)
        b.t, b.fundo, b.traco = t, fundo, traco
        b:SetScript("OnClick", function() for j, o in ipairs(abas) do o:Ativa(j == i) end; aoEscolher(i) end)
        b:SetScript("OnEnter", function() if not b.ativa then t:SetTextColor(V.cor.texto[1], V.cor.texto[2], V.cor.texto[3]) end end)
        b:SetScript("OnLeave", function() if not b.ativa then t:SetTextColor(V.cor.apoio[1], V.cor.apoio[2], V.cor.apoio[3]) end end)
        function b:Ativa(sim)
            b.ativa = sim
            local c = sim and V.cor.titulo or V.cor.apoio
            t:SetTextColor(c[1], c[2], c[3]); fundo:SetShown(sim); traco:SetShown(sim)
        end
        abas[i] = b
    end
    -- Linha fina embaixo de todas as abas.
    local base = pai:CreateTexture(nil, "ARTWORK")
    base:SetPoint("TOPLEFT", 12, -64); base:SetPoint("TOPRIGHT", -12, -64); base:SetHeight(1)
    textura(base, { 1, 1, 1, 0.08 })
    abas[1]:Ativa(true)
    for i = 2, #abas do abas[i]:Ativa(false) end
    return abas
end

------------------------------------------------------------------------
-- Icone de item com aro de 1 px na cor da qualidade.
------------------------------------------------------------------------
function V.Icone(pai, tam)
    local aro = pai:CreateTexture(nil, "BORDER")
    aro:SetSize(tam + 2, tam + 2)
    local ic = pai:CreateTexture(nil, "ARTWORK")
    ic:SetSize(tam, tam); ic:SetPoint("CENTER", aro, "CENTER")
    if ic.SetTexCoord then ic:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    local o = { aro = aro, ic = ic }
    function o:Item(id)
        local icone = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id))
        ic:SetTexture(icone or "Interface\\Icons\\INV_Misc_QuestionMark")
        local gi = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        local q = gi and select(3, gi(id))
        local r, g, b = 0.35, 0.35, 0.37
        if q and q >= 2 and GetItemQualityColor then r, g, b = GetItemQualityColor(q) end
        textura(aro, { r, g, b, 1 })
    end
    return o
end

------------------------------------------------------------------------
-- Amostra: a Revenda no desenho novo. Le os mesmos numeros da Revenda de hoje (Din.Revendas).
------------------------------------------------------------------------
local LINHAS, ALT_LINHA, LARGURA = 8, 40, 560
local janela, inicio, lista, abaAtual = nil, 0, {}, 1
local ordem = {}            -- coluna clicada: { k, menor }

-- Nome do item: o guardado das outras vezes (mesmo idioma) ou o do jogo. Se o servidor ainda nao mandou,
-- mostra reticencias e a janela tenta de novo logo depois (nunca "Item 8924", print do Pablo, 20/12).
local faltouNome, tentativas = false, 0
local function nomeDe(id)
    local R, Din = ns.Recordes, ns.Dinheiro
    local n = R and R.NomeDe and R.NomeDe(id)
    if not n and Din and Din.NomeItem then local ok, x = pcall(Din.NomeItem, id); if ok and type(x) == "string" and x ~= "" then n = x end end
    if not n then
        local gi = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        if gi then n = gi(id) end
        if not n and C_Item and C_Item.GetItemNameByID then n = C_Item.GetItemNameByID(id) end
        if not n and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    end
    if not n or n == "" then faltouNome = true; return "..." end
    return n
end

-- O que a linha diz: o item na primeira; onde comprar e por quanto vender na segunda. Sem "Compre", "Anuncie" ou
-- "Espere" (Pablo, 20/12: a Revenda e so para vender; quem decide comprar ou esperar e o jogador).
function V.FraseRevenda(e)
    local nome = nomeDe(e.id)
    local loja = e.loja or "Comerciante"
    if e.estado == "compre" then
        return nome, loja .. "  ·  vende por " .. V.Ouro(e.venda) .. " cada"
    elseif e.estado == "anuncie" then
        return nome, "você tem " .. (e.tem or 0) .. "  ·  vende por " .. V.Ouro(e.venda) .. " cada"
    elseif e.estado == "espere" then
        if e.picoHoje then return nome, loja .. "  ·  preço do Leilão subiu hoje" end
        return nome, loja .. "  ·  Leilão abaixo do normal hoje"
    elseif e.estado == "semlucro" then
        if (e.sobra or 0) > 0 then return nome, "lucro pequeno  ·  vende por " .. V.Ouro(e.venda) .. " cada" end
        return nome, "prejuízo  ·  vende por " .. V.Ouro(e.venda) .. " cada"
    end
    return nome, "o robô ainda conta quantos vendem por dia"
end


-- Linha cinza que nao pede acao agora: sem lucro (Revenda) ou alta que passou (Em alta).
function V.Cinza(e) return e.estado == "semlucro" or e.estado == "passou" or e.estado == "semresposta" end

-- Anunciado ou vendido: Recebe e Subiu saem do SEU anuncio (Davi, 21/12: "quanto eu coloquei e quanto eu lucraria").
function V.ContaDoAnuncio(e)
    local a = e.anuncio
    if not a then return end
    if (a.qtd or 0) > 0 and a.cada then
        e.recebe = math.floor(a.cada * a.qtd * 0.95)
        if (e.base or 0) > 0 then e.subiu = math.floor((a.cada / e.base - 1) * 100 + 0.5) end
    elseif (a.vendidos or 0) > 0 and (a.valorVendido or 0) > 0 then
        e.recebe = math.floor(a.valorVendido * 0.95)
    end
end

function V.FrasePassou(e)
    local a = e.anuncio
    if a and (a.qtd or 0) > 0 then
        return "no Leilão: " .. a.qtd .. " anunciado" .. (a.qtd == 1 and "" or "s") .. (a.cada and (" a " .. V.Ouro(a.cada) .. (a.qtd == 1 and "" or " cada")) or "")
    elseif a and (a.vendidos or 0) > 0 then
        return "vendeu " .. a.vendidos .. "  ·  o ouro chega pelo correio"
    elseif (e.tem or 0) > 0 then
        return "a alta passou  ·  chegou a " .. V.Ouro(e.pico or 0)
    end
    return "você não tem mais  ·  chegou a " .. V.Ouro(e.pico or 0)
end

function V.FilaDe(e)
    if e.estado == "medindo" then return "cinza", "medindo" end
    local f = e.fila
    if not f then return "cinza", nil end
    -- Cores do Davi (20/12): verde ate 1, laranja acima, cinza quando nao tem nenhum a venda.
    if f == 0 then return "cinza", "nenhum à venda" end
    if f <= 1 then return "fazer", "vende rápido" end
    if f <= 3 then return "atencao", "fila média" end
    return "atencao", "fila longa"
end

local function irAte(e)
    if e and ns.Recordes and ns.Recordes.IrALoja then pcall(ns.Recordes.IrALoja, { id = e.id, nome = nomeDe(e.id), loja = e.loja }) end
end
local function leilaoAberto() local L = ns.Leilao; return L and L.LeilaoAberto and L.LeilaoAberto() or false end
-- Com o Leilao aberto, o clique mostra o item la (o preco mais barato do momento); fechado, leva ate o vendedor
-- (Davi, 20/12: "e para uma simples visualizacao para saber qual o preco mais barato de momento").
local function verNoLeilao(e, preco)
    local L = ns.Leilao
    if e and L and L.PesquisarNoLeilao and leilaoAberto() then pcall(L.PesquisarNoLeilao, nomeDe(e.id), e.id, preco or e.venda); return true end
    return false
end
-- A lista, a hora, quem leu e se e so o resumo (a chamada direta: "a and b()" perde os outros valores).
local function abaixoInfo()
    local L = ns.Leilao
    if not (L and L.AbaixoNPC) then return nil end
    local ok, l, quando, de, resumo = pcall(L.AbaixoNPC)
    if not ok then return nil end
    return l, quando, de, resumo
end
local function cliqueRevenda(e) if not verNoLeilao(e) then irAte(e) end end

------------------------------------------------------------------------
-- As tres abas de ganhar dinheiro, cada uma com a organizacao que ja tem hoje: as mesmas listas e as mesmas colunas.
-- tipo: "ouro" (moedas), "ouro+" (com sinal), "pct", "num", "fila", "mapa". fixa = nao desliga.
------------------------------------------------------------------------
local function moedaOu(v, sinal) return v and V.Ouro(v, sinal) or "" end
local ABAS = {
    {   chave = "revenda", nome = "Revenda", icone = "Interface\\Icons\\INV_Misc_Coin_02",
        colunas = {
            { k = "sobra", nome = "Sobra", w = 76, tipo = "ouro+", fixa = true, dica = "Quanto sobra em cada um, já sem as taxas." },
            { k = "lucro", nome = "Lucro", w = 54, tipo = "pct", dica = "Quanto sobra para cada 100 que você gasta, já sem as taxas." },
            { k = "saida", nome = "Saem/dia", w = 66, tipo = "num", dica = "Quantos vendem por dia no Leilão (certas mais prováveis)." },
            { k = "anunciados", nome = "À venda", w = 62, tipo = "num", dica = "Quantos estão anunciados no Leilão perto do preço normal." },
            { k = "fila", nome = "Fila", w = 116, tipo = "fila", dica = "À venda dividido por Saem/dia. Abaixo de 1 vende rápido; acima de 3 a fila é longa." },
            { k = "mapa", nome = "Mapa", w = 40, tipo = "mapa", dica = "Marca o vendedor no mapa, com o caminho até ele. Clique de novo para apagar." },
        },
        padrao = { lucro = true, saida = true, anunciados = true, fila = true, mapa = true },
        lista = function() local ok, t = pcall(function() return ns.Dinheiro.Revendas() end); return ok and type(t) == "table" and t or {} end,
        frase = function(e) return V.FraseRevenda(e) end,
        cartao = function(l)
            for _, e in ipairs(l) do
                if e.estado == "compre" and e.sobra and (e.ate or 0) >= 1 then   -- o primeiro verde que cabe no bolso
                    return e, (V.FraseRevenda(e)) .. hex(V.cor.apoio) .. "  ·  " .. (e.loja or "Comerciante") .. "|r", "sobra em cada", V.Ouro(e.sobra, true), "MELHOR PARA REVENDER"
                end
            end
            return nil, "Nada dá lucro agora. Volte depois que o comerciante reabastecer."
        end,
        vazio = "Nenhum item do comerciante para revender ainda.\nVisite um comerciante: o Guia aprende o que ele vende.",
        clique = cliqueRevenda,
        dicaClique = function() return leilaoAberto() and "Clique: ver este item no Leilão" or "Clique: caminho até o vendedor" end,
        rodape = function() return leilaoAberto() and "clique para ver o item no Leilão" or "clique para ir até o vendedor" end,
    },
    {   chave = "acoes", nome = "Ações", icone = "Interface\\Icons\\INV_Ingot_03",
        colunas = {
            { k = "sobraCada", nome = "Sobra", w = 80, tipo = "ouro+", fixa = true, dica = "Quanto sobra em cada um, já sem as taxas, se vender pelo preço dito." },
            { k = "lucro", nome = "Lucro", w = 54, tipo = "pct", dica = "Quanto sobra para cada 100 que você gasta." },
            { k = "pague", nome = "Pague até", w = 76, tipo = "ouro", dica = "O preço mais alto que ainda vale pagar em cada um. Mais caro no Leilão: não compre." },
            { k = "venda", nome = "Anuncie por", w = 80, tipo = "ouro", dica = "O preço para anunciar cada um depois." },
            { k = "saida", nome = "Saem/dia", w = 66, tipo = "num", dica = "Quantos vendem por dia no Leilão." },
            { k = "frente", nome = "Na frente", w = 66, tipo = "num", dica = "Quantos estão mais baratos que o seu preço e vendem antes." },
        },
        padrao = { lucro = true, pague = true, venda = true, saida = true, frente = true },
        lista = function()
            local R = ns.Recordes
            local ok, t = pcall(function() return R.ListaAcoes() end)
            -- A pessoa viu a sugestao aqui: guarda o preco combinado, como a janela antiga fazia.
            if ok and type(t) == "table" and R.Combinar and (not ns.Ligado or ns.Ligado("acoes")) then pcall(R.Combinar, t) end
            return ok and type(t) == "table" and t or {}
        end,
        frase = function(e)
            local nome = nomeDe(e.id)
            if e.vender then return "Anuncie " .. e.qtd .. " " .. nome, "você comprou para isso  ·  por " .. V.Ouro(e.venda) .. " cada" end
            return "Compre " .. nome, "no Leilão, até " .. V.Ouro(e.pague) .. " cada  ·  anuncie por " .. V.Ouro(e.venda)
        end,
        cartao = function(l)
            local e = l[1]
            if not e then return nil, "Nenhuma compra boa no Leilão agora: só mostro lucro de 30% ou mais." end
            local a = (e.vender and ("Anuncie " .. e.qtd .. " ") or "Compre ") .. nomeDe(e.id)
            return e, a, e.vender and "você recebe" or "sobra em cada", e.vender and V.Ouro(e.recebe) or V.Ouro(e.sobraCada or e.sobra or 0, true)
        end,
        -- Sem compra boa: o mesmo recado da janela antiga das Acoes (desligado, juntando precos, faltam precos).
        vazio = function()
            if ns.Ligado and not ns.Ligado("acoes") then
                return "O Mercado de Ações está desligado.\nClique na engrenagem da caixinha e ligue no grupo Avisos."
            end
            local Din, dias, pronto = ns.Dinheiro, 0, false
            for _, g in pairs((Din and Din.Giros and Din.Giros()) or {}) do
                if (g.dias or 0) > dias then dias = g.dias end
                if g.menorDia then pronto = true end
            end
            if dias < 5 then return "Ainda estou juntando preços: já tenho " .. dias .. " de 5 dias de Leilão.\nDepois eu digo o que comprar e por quanto vender." end
            if not pronto then return "Faltam os preços novos.\nEles chegam de hora em hora. Dê /reload daqui a pouco." end
            return "Nada vale a pena comprar agora: só mostro lucro de 30% ou mais.\nOs preços mudam de hora em hora: eu aviso quando aparecer algo bom."
        end,
        rodape = "no Leilão mais caro que o Pague até? não compre",
    },
    {   chave = "abaixo", texto = 344, nome = "Preços abaixo do NPC", icone = "Interface\\Icons\\INV_Misc_Coin_17",
        colunas = {
            -- Davi, 20/12: "me de o lucro real por peca". O total (comprando todos) fica ao lado.
            { k = "sobra", nome = "Lucro por peça", w = 92, tipo = "ouro+", fixa = true, dica = "Quanto sobra em cada um comprando pelo mais barato e vendendo no NPC." },
            { k = "lucro", nome = "Lucro total", w = 84, tipo = "ouro+", dica = "Quanto sobra comprando todos os que estão abaixo do NPC (cada um pelo seu preço) e vendendo no NPC." },
            { k = "pague", nome = "Pague até", w = 76, tipo = "ouro", dica = "O preço mais alto que ainda dá lucro vendendo no NPC. Mais caro que isso: não compre." },
            { k = "abaixo", nome = "Faixas", w = 56, tipo = "num", dica = "Quantas linhas de preço do Leilão estão abaixo do que o NPC paga (o jogo junta os anúncios de mesmo preço numa linha)." },
            { k = "qtd", nome = "Unidades", w = 62, tipo = "num", dica = "Quantas unidades esses anúncios somam." },
            { k = "npc", nome = "NPC paga", w = 70, tipo = "ouro", dica = "Quanto o comerciante paga por cada um." },
        },
        padrao = { lucro = true, pague = true, qtd = true },
        versaoColunas = 2,
        lista = function()
            local L = ns.Leilao
            local ok, t = pcall(function() return (L.AbaixoNPC()) end)
            return ok and type(t) == "table" and t or {}
        end,
        frase = function(e)
            if e.estado == "semresposta" then return nomeDe(e.id), "o Leilão não confirmou, pode ter sido comprado" end
            -- "custa" so quando o Guia acabou de ver no Leilao; senao "custava" (o preco e o da ultima leitura).
            return nomeDe(e.id), (e.agora and "custa " or "custava ") .. V.Ouro(e.menor, nil, true) .. "  ·  NPC paga " .. V.Ouro(e.npc, nil, true)
        end,
        cartao = function(l)
            -- Com o Leilao aberto, so indica compra que o Guia acabou de ver la (Pablo, 21/12).
            local e, aberto, esperando = nil, leilaoAberto(), false
            for _, x in ipairs(l) do
                if x.estado ~= "semresposta" then
                    if x.agora or not aberto then e = x break end
                    esperando = true
                end
            end
            if not e and esperando then return nil, "Conferindo os preços no Leilão, um por um..." end
            if not e then
                local L = ns.Leilao
                local _, quando = abaixoInfo()
                return nil, quando and "Nenhum anúncio abaixo do preço do NPC na última leitura." or "Abra o Leilão: o Guia confere todos os anúncios sozinho."
            end
            local todos = (e.qtd and e.qtd > 1) and ("Comprando os " .. e.qtd .. ", sobram " .. V.Ouro(e.lucro, true)) or "Compre no Leilão e venda no NPC"
            return e, nomeDe(e.id) .. "  ·  " .. todos, "lucro por peça", V.Ouro(e.sobra, true), "MELHOR COMPRA"
        end,
        clique = function(e) verNoLeilao(e, e.menor) end,
        dicaClique = function() return leilaoAberto() and "Clique: ver este item no Leilão" or "Abra o Leilão para ver este item lá" end,
        vazio = function()
            local L = ns.Leilao
            local _, t = abaixoInfo()
            if not t then return "Ainda ninguém da turma leu o Leilão.\nQuando você ou um amigo abrir o Leilão, o Guia confere todos os anúncios sozinho." end
            return "Nenhum anúncio abaixo do preço do NPC na última leitura.\nO Guia confere de novo quando alguém da turma abrir o Leilão."
        end,
        -- Quem leu e quando: os anuncios baratos somem rapido.
        rodape = function()
            local L = ns.Leilao
            local _, t, de, resumo = abaixoInfo()
            if not t then return "esperando alguém abrir o Leilão" end
            if resumo then return "pelo mais barato da última leitura; quantos estão abaixo chega na próxima" end
            local agora = GetServerTime and GetServerTime() or t
            local min = math.max(0, math.floor((agora - t) / 60))
            local ha = min < 1 and "agora" or min < 60 and ("há " .. min .. " min") or ("há " .. math.floor(min / 60) .. " h")
            local eu = UnitName and UnitName("player")
            local texto = "lista lida " .. ha .. (de and de ~= eu and (" por " .. de) or "")
            if not leilaoAberto() then return texto end
            local n, falta = 0, L.EsperaTudo and L.EsperaTudo() or 0
            for _, e in ipairs(lista) do if e.agora then n = n + 1 end end
            return n .. (n == 1 and " conferido agora" or " conferidos agora") .. "  ·  " .. texto .. (falta > 0 and (", outra em " .. math.ceil(falta / 60) .. " min") or "")
        end,
    },
    {   chave = "alta", nome = "Em alta", icone = "Interface\\Icons\\Spell_ChargePositive",
        colunas = {
            { k = "recebe", nome = "Recebe", w = 84, tipo = "ouro+", fixa = true, dica = "O que você recebe vendendo tudo o que tem, já sem a taxa de 5%." },
            { k = "preco", nome = "Agora", w = 70, tipo = "ouro", dica = "O preço de cada um no Leilão agora." },
            { k = "base", nome = "Normal", w = 70, tipo = "ouro", dica = "O preço normal da semana." },
            { k = "subiu", nome = "Subiu", w = 54, tipo = "pct", dica = "Quanto o preço está acima do normal." },
            { k = "tem", nome = "Você tem", w = 66, tipo = "num", dica = "Quantos você tem, somando bolsa e banco de todos os personagens." },
            { k = "n", nome = "À venda", w = 62, tipo = "num", dica = "Quantos anúncios estão no Leilão." },
        },
        padrao = { preco = true, base = true, subiu = true, tem = true, n = true },
        lista = function()
            local R = ns.Recordes
            local ok, t = pcall(function() return R.Lista() end)
            t = ok and type(t) == "table" and t or {}
            for _, e in ipairs(t) do
                e.recebe = math.floor((e.preco or 0) * (e.tem or 0) * 0.95)
                e.subiu = (e.base and e.base > 0) and math.floor((e.preco / e.base - 1) * 100 + 0.5) or nil
            end
            local okP, antes = pcall(function() return R.AltasPassadas(t) end)
            if okP then for _, e in ipairs(antes) do V.ContaDoAnuncio(e); t[#t + 1] = e end end
            return t
        end,
        frase = function(e)
            if e.estado == "passou" then return nomeDe(e.id), V.FrasePassou(e) end
            return "Venda " .. (e.tem or 0) .. " " .. nomeDe(e.id), "subiu " .. (e.subiu or 0) .. "%  ·  normal " .. V.Ouro(e.base or 0) .. ", agora " .. V.Ouro(e.preco or 0)
        end,
        cartao = function(todos)
            local l = {}
            for _, e in ipairs(todos) do if e.estado ~= "passou" then l[#l + 1] = e end end
            if #l == 0 then return nil, "Nada em alta agora. Eu aviso quando algum material seu subir." end
            local total = 0
            for _, e in ipairs(l) do total = total + (e.recebe or 0) end
            return l[1], "Boa hora para vender" .. (#l > 1 and (": " .. #l .. " materiais seus subiram") or (": " .. nomeDe(l[1].id))), "vendendo tudo", V.Ouro(total, true)
        end,
        vazio = "Nada seu está em alta agora.\nEu aviso quando algum material seu subir.",
        rodape = "em cinza: o que esteve em alta nas últimas 24 horas",
    },
}
local ESPACO = 16          -- entre colunas (o guia pede 12 no minimo)
local TEXTO = 300          -- largura da parte do item (icone + duas linhas)
local function aba() return ABAS[abaAtual] end
-- Aba com frase mais comprida pede mais espaco (dois precos ate o cobre cortavam em "...").
local function largTexto(a) return (a or aba()).texto or TEXTO end

local function ligadas(a)
    MagoGuiaCharDB = MagoGuiaCharDB or {}
    if type(MagoGuiaCharDB.colunasVisual) ~= "table" then MagoGuiaCharDB.colunasVisual = {} end
    local c = MagoGuiaCharDB.colunasVisual[a.chave]
    -- Aba que trocou de colunas (versaoColunas): volta ao padrao novo uma vez.
    if type(c) == "table" and (a.versaoColunas or 1) ~= (c._v or 1) then c = nil end
    if type(c) ~= "table" then
        c = { _v = a.versaoColunas }
        for k, v in pairs(a.padrao) do c[k] = v end
        MagoGuiaCharDB.colunasVisual[a.chave] = c
    end
    return c
end
local function colunasLigadas(a)
    local c, r = ligadas(a), {}
    for _, col in ipairs(a.colunas) do if col.fixa or c[col.k] then r[#r + 1] = col end end
    return r
end
function V.Largura(a)
    local w = 12 + largTexto(a)
    for _, col in ipairs(colunasLigadas(a or aba())) do w = w + ESPACO + col.w end
    return math.max(LARGURA, w + 12 + 4)
end

-- Lucro em %: verde so quando sobra dinheiro. Vermelho no prejuizo, cinza no zero e no item sem lucro que vale a pena
-- (Pablo, 21/12: "lucro de menos 22% em verde").
function V.Porcento(v, estado)
    local cor = v < 0 and V.cor.ruim or (v == 0 or estado == "semlucro") and V.cor.cinza or V.cor.fazer
    return hex(cor) .. v .. "%|r"
end
local function textoCelula(col, e)
    local v = e[col.k]
    if col.tipo == "ouro+" then return v and V.Ouro(v, true) or "" end
    if col.tipo == "ouro" then return moedaOu(v) end
    if col.tipo == "pct" then return v and V.Porcento(v, e.estado) or "" end
    if col.tipo == "num" then return v and tostring(v) or (e.estado == "medindo" and col.k == "saida" and (hex(V.cor.legenda) .. "medindo|r") or "") end
    return ""
end
-- Item cinza (sem lucro) mostra um tracinho em Sobra, Lucro e Fila (ideia do Davi, 21/12); os numeros ficam na dica do mouse.
function V.CelulaLinha(col, e)
    if e.estado == "passou" and (col.k == "recebe" or col.k == "subiu") and e[col.k] then
        return hex(V.cor.apoio) .. (col.k == "recebe" and V.Ouro(e.recebe) or (e.subiu .. "%")) .. "|r"      -- apagado: ainda nao entrou
    end
    if V.Cinza(e) and (col.k == "sobra" or col.k == "lucro" or col.k == "recebe" or col.k == "subiu") then return hex(V.cor.cinza) .. "-|r" end
    return textoCelula(col, e)
end

-- Dica: o item do jogo, depois cada numero da aba em pares (rotulo e valor), mesmo os das colunas desligadas.
local function dica(linha)
    local e, a = linha.e, aba()
    if not e then return end
    GameTooltip:SetOwner(linha, "ANCHOR_RIGHT")
    GameTooltip.guiaSemDica = true
    pcall(GameTooltip.SetItemByID, GameTooltip, e.id)
    GameTooltip.guiaSemDica = nil
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Guia Forever", V.cor.rotulo[1], V.cor.rotulo[2], V.cor.rotulo[3])
    for _, col in ipairs(a.colunas) do
        local t
        if col.tipo == "fila" then local _, p = V.FilaDe(e); t = p and ((e.fila and (tostring(e.fila):gsub("%.", ",") .. "  ") or "") .. p)
        elseif col.tipo ~= "mapa" then t = textoCelula(col, e) end
        if t and t ~= "" then GameTooltip:AddDoubleLine(col.nome, t, V.cor.apoio[1], V.cor.apoio[2], V.cor.apoio[3], 1, 1, 1) end
    end
    if a.clique then
        GameTooltip:AddLine(" ")
        local txt = a.dicaClique and a.dicaClique() or "Clique: caminho até o vendedor"
        GameTooltip:AddLine(txt, V.cor.caminho[1], V.cor.caminho[2], V.cor.caminho[3])
    end
    GameTooltip:Show()
end

-- Celula criada so quando a aba precisa dela (chave = aba + coluna).
local function celula(b, a, col)
    local id = a.chave .. "." .. col.k
    if b.cel[id] then return b.cel[id] end
    local c
    if col.tipo == "fila" then c = V.Estado(b)
    elseif col.tipo == "mapa" then
        c = CreateFrame("Button", nil, b)
        c:SetSize(18, 18)
        c.t = c:CreateTexture(nil, "ARTWORK"); c.t:SetAllPoints(); c.t:SetTexture("Interface\\Minimap\\Tracking\\None")
        c:SetScript("OnClick", function() irAte(b.e) end)
        c:SetScript("OnEnter", function() GameTooltip:SetOwner(c, "ANCHOR_RIGHT"); GameTooltip:SetText("Marcar o vendedor no mapa"); GameTooltip:Show() end)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    else c = V.Texto(b, "Numero", V.cor.texto, "RIGHT") end
    b.cel[id] = c
    return c
end
local function mostrarCel(c, sim)
    if type(c) == "table" and rawget(c, "ehEstado") then c.palavra:SetShown(sim); c.bola:SetShown(sim) else c:SetShown(sim) end
end

local function criarLinha(pai, i)
    local b = CreateFrame("Button", nil, pai)
    b:SetHeight(ALT_LINHA)
    b:SetPoint("TOPLEFT", pai, "TOPLEFT", 12, -(164 + (i - 1) * ALT_LINHA))
    b:SetPoint("RIGHT", pai, "RIGHT", -12, 0)
    local zebra = b:CreateTexture(nil, "BACKGROUND"); zebra:SetAllPoints(); textura(zebra, i % 2 == 0 and V.cor.zebra or { 0, 0, 0, 0 })
    local luz = b:CreateTexture(nil, "HIGHLIGHT"); luz:SetAllPoints(); textura(luz, { 0.82, 0.66, 0.33, 0.10 })
    b.icone = V.Icone(b, 30)
    b.icone.aro:SetPoint("LEFT", 4, 0)
    b.l1 = V.Texto(b, "Corpo", V.cor.texto)
    b.l1:SetPoint("TOPLEFT", b.icone.aro, "TOPRIGHT", 8, -2); b.l1:SetWidth(TEXTO - 46)
    b.l2 = V.Texto(b, "Apoio", V.cor.apoio)
    b.l2:SetPoint("BOTTOMLEFT", b.icone.aro, "BOTTOMRIGHT", 8, 2); b.l2:SetWidth(TEXTO - 46)
    b.cel = {}
    b:SetScript("OnEnter", dica)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- Botao direito faz o mesmo que o esquerdo (Davi, 20/12: "ao clicar com botao direito ou esquerdo").
    if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    b:SetScript("OnClick", function(self) local a = aba(); if a.clique then a.clique(self.e) end end)
    return b
end

-- Poe cada coluna ligada da aba no seu lugar; esconde as outras (desta e das outras abas).
local function arrumarLinha(b)
    local a = aba()
    for _, c in pairs(b.cel) do mostrarCel(c, false) end
    local x = largTexto(a)
    b.l1:SetWidth(x - 46); b.l2:SetWidth(x - 46)
    for _, col in ipairs(colunasLigadas(a)) do
        local c = celula(b, a, col)
        if col.tipo == "fila" then
            c.palavra:ClearAllPoints(); c.palavra:SetPoint("LEFT", b, "LEFT", x + ESPACO + 14, 0); c.palavra:SetJustifyH("LEFT")
        elseif col.tipo == "mapa" then
            c:ClearAllPoints(); c:SetPoint("CENTER", b, "LEFT", x + ESPACO + col.w / 2, 0)
        else
            c:ClearAllPoints(); c:SetPoint("RIGHT", b, "LEFT", x + ESPACO + col.w, 0)
        end
        mostrarCel(c, true)
        x = x + ESPACO + col.w
    end
end

local function pintarLinha(b, e)
    b.e = e
    if not e then b:Hide() return end
    b:Show()
    local a = aba()
    b.icone:Item(e.id)
    local l1, l2 = a.frase(e)
    b.l1:SetText(l1); b.l2:SetText(l2)
    local c1 = V.Cinza(e) and V.cor.cinza or V.cor.texto
    b.l1:SetTextColor(c1[1], c1[2], c1[3])
    b.icone.ic:SetDesaturated(V.Cinza(e))
    for _, col in ipairs(colunasLigadas(a)) do
        local cel = celula(b, a, col)
        if col.tipo == "fila" then
            local tipo, palavra = V.FilaDe(e)
            if e.estado == "semlucro" then tipo, palavra = "cinza", "-" end      -- so Saem/dia e A venda seguem com numero (Davi, 21/12)
            if palavra and e.fila and e.fila > 0 and e.estado ~= "medindo" and e.estado ~= "semlucro" then palavra = (e.fila >= 999 and "parado" or tostring(e.fila):gsub("%.", ",")) .. "  " .. palavra end
            cel:Mostrar(tipo, palavra)
        elseif col.tipo == "mapa" then
            local marcado = ns.Caminho and ns.Caminho.LojaMarcada and ns.Caminho.LojaMarcada() == e.id
            cel.t:SetTexture(marcado and "Interface\\Minimap\\Tracking\\Target" or "Interface\\Minimap\\Tracking\\None")
        else cel:SetText(V.CelulaLinha(col, e)) end
    end
end

local function pintarCartao(f)
    local cart, a = f.cartao, aba()
    local e, acao, rot, valor, titulo = a.cartao(lista)
    if e then
        textura(cart.barra, V.cor.fazer)
        cart.rot:SetText(titulo or "FAÇA ISTO AGORA")
        cart.icone:Item(e.id); cart.icone.ic:Show(); cart.icone.aro:Show()
    else
        textura(cart.barra, V.cor.cinza)
        cart.rot:SetText("AGORA")
        cart.icone.ic:Hide(); cart.icone.aro:Hide()
    end
    cart.acao:SetText(acao or "")
    cart.valorRot:SetText(rot or ""); cart.valor:SetText(valor or "")
    cart.e = e
end

-- Ordem da coluna clicada. O item cinza (sem lucro) fica sempre embaixo, em qualquer ordem (Davi, 21/12).
function V.Ordenar(lista, k, menor)
    table.sort(lista, function(x1, y1)
        local c1, c2 = V.Cinza(x1), V.Cinza(y1)
        if c1 ~= c2 then return c2 end
        local x, y = x1[k], y1[k]
        if x == nil and y == nil then return x1.id < y1.id end
        if x == nil then return false end
        if y == nil then return true end
        if x == y then return x1.id < y1.id end
        if menor then return x < y end
        return x > y
    end)
end

local function pintar()
    local f = janela
    if not f then return end
    local a = aba()
    faltouNome = false
    lista = a.lista()
    pintarCartao(f)      -- antes de reordenar: o melhor negocio nao muda com a coluna clicada
    -- Clicou num cabecalho: vale so essa coluna (sem valor vai para o fim).
    local o = ordem[a.chave]
    if o then
        local k, menor = o.k, o.menor
        local copia = {}
        for i, x in ipairs(lista) do copia[i] = x end
        lista = copia
        if k == "nome" then for _, x in ipairs(lista) do x.nome = nomeDe(x.id) end end
        V.Ordenar(lista, k, menor)
    end
    f:SetWidth(V.Largura(a))
    f.icone:SetTexture(a.icone)
    f.titulo:SetText("Mercado")
    if f.botaoAvisos then f.botaoAvisos:SetShown(a.chave == "acoes") end
    inicio = math.max(0, math.min(inicio, #lista - LINHAS))
    for _, b in ipairs(f.linhas) do arrumarLinha(b) end
    for i, b in ipairs(f.linhas) do pintarLinha(b, lista[inicio + i]) end
    f.arrumarCab()
    f.arrumarMenu()
    f.vazio:SetShown(#lista == 0)
    f.vazio:SetText(type(a.vazio) == "function" and a.vazio() or a.vazio)
    -- Faltou algum nome: tenta de novo em 1 segundo (ate 10 vezes seguidas).
    if faltouNome and C_Timer and tentativas < 10 then
        tentativas = tentativas + 1
        C_Timer.After(1, function() if f:IsShown() then pintar() end end)
    elseif not faltouNome then tentativas = 0 end
    f.arrumarRodape()
end
V.PintarExemplo = pintar

function V.AbrirExemplo(qual)
    if not janela then
        local alturaJ = 164 + LINHAS * ALT_LINHA + 32
        local f = V.Janela("GuiaForeverGanhar", LARGURA, alturaJ, "Revenda")
        local nomes = {}
        for i, a in ipairs(ABAS) do nomes[i] = a.nome end
        f.abas = V.Abas(f, nomes, function(i) abaAtual = i; inicio = 0; f.menu:Hide(); pintar() end)
        -- O icone do cabecalho muda com a aba.
        -- Cartao "Faca isto agora": barra de 3 px, fundo superficie, uma acao, um valor.
        local c = CreateFrame("Button", nil, f)
        c:SetHeight(56); c:SetPoint("TOPLEFT", 12, -76); c:SetPoint("RIGHT", f, "RIGHT", -12, 0)
        local fundo = c:CreateTexture(nil, "BACKGROUND"); fundo:SetAllPoints(); textura(fundo, V.cor.superficie)
        c.barra = c:CreateTexture(nil, "ARTWORK"); c.barra:SetPoint("TOPLEFT"); c.barra:SetPoint("BOTTOMLEFT"); c.barra:SetWidth(3)
        c.icone = V.Icone(c, 36); c.icone.aro:SetPoint("LEFT", 12, 0)
        c.rot = V.Texto(c, "Legenda", V.cor.rotulo); c.rot:SetPoint("TOPLEFT", 58, -10)
        c.acao = V.Texto(c, "Corpo", V.cor.texto); c.acao:SetPoint("BOTTOMLEFT", 58, 12); c.acao:SetPoint("RIGHT", -130, 0)
        c.valorRot = V.Texto(c, "Legenda", V.cor.legenda, "RIGHT"); c.valorRot:SetPoint("TOPRIGHT", -12, -10)
        c.valor = V.Texto(c, "Destaque", V.cor.texto, "RIGHT"); c.valor:SetPoint("BOTTOMRIGHT", -12, 10)
        c:SetScript("OnEnter", function(self) if self.e then dica(self) end end)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
        c:SetScript("OnClick", function(self) local a = aba(); if a.clique then a.clique(self.e) end end)
        f.cartao = c
        -- "Nome do item": clique ordena de A a Z; de novo, de Z a A (Davi, 20/12).
        local h1 = CreateFrame("Button", nil, f)
        h1:SetSize(TEXTO - 8, 16); h1:SetPoint("TOPLEFT", 16, -144)
        h1.t = V.Texto(h1, "Legenda", V.cor.rotulo); h1.t:SetPoint("LEFT"); h1.t:SetText("NOME DO ITEM")
        h1.seta = h1:CreateTexture(nil, "ARTWORK"); h1.seta:SetSize(9, 9)
        h1.seta:SetTexture("Interface\\Buttons\\Arrow-Down-Up"); h1.seta:SetVertexColor(1, 0.82, 0); h1.seta:Hide()
        h1:SetScript("OnClick", function()
            local a = aba()
            local o = ordem[a.chave]
            if o and o.k == "nome" then o.menor = not o.menor else ordem[a.chave] = { k = "nome", menor = true } end
            inicio = 0; pintar()
        end)
        h1:SetScript("OnEnter", function()
            GameTooltip:SetOwner(h1, "ANCHOR_TOP"); GameTooltip:SetText("Nome do item")
            GameTooltip:AddLine("Clique para ordenar de A a Z; de novo, de Z a A.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        h1:SetScript("OnLeave", function() GameTooltip:Hide() end)
        f.cabNome = h1
        -- Rodape: com o Leilao lendo, diz que esta atualizando (Davi, 20/12: o item sumia sem aviso ao chegar no Leilao).
        function f.arrumarRodape()
            local a = aba()
            local L = ns.Leilao
            local lendo = L and L.Atualizando and select(2, pcall(L.Atualizando)) == true
            local prog = lendo and L.TextoProgresso and select(2, pcall(L.TextoProgresso))
            local rod = type(a.rodape) == "function" and a.rodape() or a.rodape
            if type(prog) == "string" and prog ~= "" then
                f.rodape:SetText("|cffffcc00Atualizando os preços: " .. prog .. "|r")
            else
                f.rodape:SetText(#lista .. (#lista == 1 and " item  ·  " or " itens  ·  ") .. rod .. "  ·  passe o mouse para ver a conta")
            end
        end
        -- Cabecalhos: clique ordena (de novo inverte); a coluna ordenada fica dourada, com seta.
        f.cabs = {}
        local function cabecalho(a, col)
            local id = a.chave .. "." .. col.k
            if f.cabs[id] then return f.cabs[id] end
            local h = CreateFrame("Button", nil, f)
            h:SetSize(col.w, 16)
            h.t = V.Texto(h, "Legenda", V.cor.rotulo, col.tipo == "mapa" and "CENTER" or col.tipo == "fila" and "LEFT" or "RIGHT")
            h.t:SetPoint("RIGHT", h, "RIGHT", 0, 0); h.t:SetPoint("LEFT", h, "LEFT", col.tipo == "fila" and 14 or 0, 0)
            h.t:SetText(string.upper(col.nome))
            h.seta = h:CreateTexture(nil, "ARTWORK"); h.seta:SetSize(9, 9)
            h.seta:SetTexture("Interface\\Buttons\\Arrow-Down-Up"); h.seta:SetVertexColor(1, 0.82, 0); h.seta:Hide()
            h:SetScript("OnClick", function()
                if col.tipo == "mapa" then return end
                local o = ordem[a.chave]
                if o and o.k == col.k then o.menor = not o.menor else ordem[a.chave] = { k = col.k, menor = col.tipo == "fila" } end
                inicio = 0; pintar()
            end)
            h:SetScript("OnEnter", function()
                GameTooltip:SetOwner(h, "ANCHOR_TOP"); GameTooltip:SetText(col.nome)
                GameTooltip:AddLine(col.dica, 1, 1, 1, true)
                if col.tipo ~= "mapa" then GameTooltip:AddLine("Clique para ordenar; de novo inverte.", V.cor.legenda[1], V.cor.legenda[2], V.cor.legenda[3]) end
                GameTooltip:Show()
            end)
            h:SetScript("OnLeave", function() GameTooltip:Hide() end)
            f.cabs[id] = h
            return h
        end
        function f.arrumarCab()
            local a = aba()
            for _, h in pairs(f.cabs) do h:Hide() end
            local o = ordem[a.chave]
            local x = 12 + largTexto()
            do
                local h1, ativa = f.cabNome, o and o.k == "nome"
                local cc = ativa and V.cor.titulo or V.cor.rotulo
                h1.t:SetTextColor(cc[1], cc[2], cc[3])
                h1.seta:SetShown(ativa and true or false)
                if ativa then
                    h1.seta:SetTexCoord(0, 1, o.menor and 1 or 0, o.menor and 0 or 1)
                    local sw = h1.t:GetStringWidth(); sw = type(sw) == "number" and sw or 80
                    h1.seta:ClearAllPoints(); h1.seta:SetPoint("LEFT", h1, "LEFT", sw + 3, 0)
                end
            end
            for i, col in ipairs(colunasLigadas(a)) do
                local h = cabecalho(a, col)
                h:ClearAllPoints(); h:SetPoint("TOPLEFT", f, "TOPLEFT", x + ESPACO, -144); h:Show()
                x = x + ESPACO + col.w
                local ativa = (o and o.k == col.k) or (not o and i == 1)
                local cc = ativa and V.cor.titulo or V.cor.rotulo
                h.t:SetTextColor(cc[1], cc[2], cc[3])
                local seta = ativa and col.tipo ~= "mapa"
                h.seta:SetShown(seta)
                if seta then
                    local menor = o and o.menor
                    h.seta:SetTexCoord(0, 1, menor and 1 or 0, menor and 0 or 1)
                    h.seta:ClearAllPoints()
                    local sw = h.t:GetStringWidth()
                    sw = type(sw) == "number" and sw or 40
                    if col.tipo == "fila" then h.seta:SetPoint("LEFT", h, "LEFT", 14 + sw + 3, 0) else h.seta:SetPoint("RIGHT", h, "RIGHT", -sw - 3, 0) end
                end
            end
        end
        -- Botao Colunas: liga e desliga as colunas da aba aberta, sem perder nenhuma.
        local bc = CreateFrame("Button", nil, f)
        bc:SetSize(76, 24); bc:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -40)
        local bf = bc:CreateTexture(nil, "BACKGROUND"); bf:SetAllPoints(); textura(bf, V.cor.superficie)
        bc.t = V.Texto(bc, "Apoio", V.cor.apoio, "CENTER"); bc.t:SetPoint("CENTER"); bc.t:SetText("Colunas")
        local menu = CreateFrame("Frame", nil, f)
        menu:SetPoint("TOPRIGHT", bc, "BOTTOMRIGHT", 0, -4)
        menu:SetFrameStrata("DIALOG"); menu:EnableMouse(true); menu:Hide()
        local mf = menu:CreateTexture(nil, "BACKGROUND"); mf:SetAllPoints(); textura(mf, { 0.06, 0.065, 0.09, 0.98 })
        local E = ns.Janela and ns.Janela.estilo
        if E and E.moldura then local m = V.cor.moldura; E.moldura(menu, m[1], m[2], m[3], m[4]) end
        menu.itens = {}
        function f.arrumarMenu()
            local a = aba()
            for _, it in ipairs(menu.itens) do it.cb:Hide(); it.t:Hide() end
            local n = 0
            for _, col in ipairs(a.colunas) do
                if not col.fixa then
                    n = n + 1
                    local it = menu.itens[n]
                    if not it then
                        it = { cb = CreateFrame("CheckButton", nil, menu, "UICheckButtonTemplate") }
                        it.cb:SetSize(22, 22); it.cb:SetPoint("TOPLEFT", 8, -8 - (n - 1) * 22)
                        it.t = V.Texto(menu, "Apoio", V.cor.texto); it.t:SetPoint("LEFT", it.cb, "RIGHT", 2, 0)
                        menu.itens[n] = it
                    end
                    it.t:SetText(col.nome); it.cb:Show(); it.t:Show()
                    it.cb:SetChecked(ligadas(a)[col.k] == true)
                    it.cb:SetScript("OnClick", function(self) ligadas(aba())[col.k] = self:GetChecked() and true or nil; pintar() end)
                end
            end
            menu:SetSize(170, 16 + n * 22)
        end
        f.menu = menu
        -- Acoes: os ultimos avisos de preco (a janela antiga mostrava embaixo da lista). Passe o mouse para ler.
        local ba = CreateFrame("Button", nil, f)
        ba:SetSize(76, 24); ba:SetPoint("RIGHT", bc, "LEFT", -6, 0)
        local baf = ba:CreateTexture(nil, "BACKGROUND"); baf:SetAllPoints(); textura(baf, V.cor.superficie)
        ba.t = V.Texto(ba, "Apoio", V.cor.apoio, "CENTER"); ba.t:SetPoint("CENTER"); ba.t:SetText("Avisos")
        ba:SetScript("OnEnter", function()
            ba.t:SetTextColor(V.cor.texto[1], V.cor.texto[2], V.cor.texto[3])
            local R = ns.Recordes
            local ok, txt = pcall(function() return R.TextoAvisos() end)
            GameTooltip:SetOwner(ba, "ANCHOR_BOTTOM")
            local primeira = true
            for l in tostring(ok and txt or "Nenhum aviso de preço ainda."):gmatch("[^\n]+") do
                if primeira then GameTooltip:SetText(l) primeira = false else GameTooltip:AddLine(l, 1, 1, 1, true) end
            end
            GameTooltip:Show()
        end)
        ba:SetScript("OnLeave", function() ba.t:SetTextColor(V.cor.apoio[1], V.cor.apoio[2], V.cor.apoio[3]); GameTooltip:Hide() end)
        f.botaoAvisos = ba
        bc:SetScript("OnClick", function() menu:SetShown(not menu:IsShown()) end)
        bc:SetScript("OnEnter", function() bc.t:SetTextColor(V.cor.texto[1], V.cor.texto[2], V.cor.texto[3]) end)
        bc:SetScript("OnLeave", function() bc.t:SetTextColor(V.cor.apoio[1], V.cor.apoio[2], V.cor.apoio[3]) end)
        f.linhas = {}
        for i = 1, LINHAS do f.linhas[i] = criarLinha(f, i) end
        f.vazio = V.Texto(f, "Corpo", V.cor.apoio, "CENTER")
        f.vazio:SetPoint("CENTER", 0, -40)
        if f.vazio.SetWordWrap then f.vazio:SetWordWrap(true) end
        -- Nome do item chega do servidor depois: repinta (no maximo 2 vezes por segundo).
        local ev, pendente = CreateFrame("Frame"), false
        pcall(ev.RegisterEvent, ev, "GET_ITEM_INFO_RECEIVED")
        pcall(ev.RegisterEvent, ev, "ITEM_DATA_LOAD_RESULT")
        ev:SetScript("OnEvent", function()
            if pendente or not f:IsShown() or not C_Timer then return end
            pendente = true
            C_Timer.After(0.5, function() pendente = false; if f:IsShown() then pintar() end end)
        end)
        if C_Timer and C_Timer.NewTicker then
            local lendo, conta = false, 0
            C_Timer.NewTicker(1, function()
                if not f:IsShown() then return end
                local L = ns.Leilao
                -- Aba "Precos abaixo do NPC" aberta com o Leilao aberto: confere de novo, sem parar, os itens da lista
                -- (cada um no maximo a cada 20 s). Comprou alguem, o item sai na hora (Pablo, 20/12: "tem que ser tempo real").
                conta = conta + 1
                local a = ABAS[abaAtual]
                if a and a.chave == "abaixo" and conta % 5 == 0 and L and L.ConferirAbaixoNPC then pcall(L.ConferirAbaixoNPC, 30) end
                -- Preco de algum item da lista mudou (pesquisa do Guia ou a pessoa olhando/comprando no Leilao): repinta na
                -- hora, sem esperar a rodada de leitura acabar (Pablo, 20/12: Po Cegante a 99 na aba e 1,07 no Leilao).
                if a and a.chave == "abaixo" and L and L.AbaixoNPC then
                    local okA, l = pcall(L.AbaixoNPC)
                    if okA and type(l) == "table" then
                        local sinal = {}
                        for k = 1, math.min(#l, 30) do local x = l[k]; sinal[k] = x.id .. ":" .. x.menor .. ":" .. tostring(x.qtd) .. ":" .. tostring(x.abaixo) .. ":" .. tostring(x.agora) .. tostring(x.estado) end
                        sinal = table.concat(sinal, ";")
                        if f.sinalAbaixo and f.sinalAbaixo ~= sinal then pcall(pintar) end
                        f.sinalAbaixo = sinal
                    end
                end
                local agora = L and L.Atualizando and select(2, pcall(L.Atualizando)) == true
                if agora then pcall(f.arrumarRodape) elseif lendo then pcall(pintar) end   -- terminou de ler: repinta tudo
                lendo = agora
            end)
        end
        f:EnableMouseWheel(true)
        f:SetScript("OnMouseWheel", function(_, d) inicio = inicio - d; pintar() end)
        janela = f
    end
    if qual then
        for i, a in ipairs(ABAS) do if a.chave == qual then abaAtual = i; for j, b in ipairs(janela.abas) do b:Ativa(j == i) end end end
    end
    janela:Show()
    pintar()
end

function V.AlternarExemplo()
    if janela and janela:IsShown() then janela:Hide() else V.AbrirExemplo() end
end

-- As janelas de verdade (2.0): Revenda, Acoes e Em alta sao as tres abas desta janela.
-- Alternar: clicar no mesmo botao de novo fecha; botao de outra aba so troca de aba.
V.Abrir = V.AbrirExemplo
function V.Alternar(qual)
    local a = ABAS[abaAtual]
    if janela and janela:IsShown() and (not qual or (a and a.chave == qual)) then janela:Hide(); return end
    V.AbrirExemplo(qual)
end

------------------------------------------------------------------------
-- Fiscal das vendas (/guia fiscal), no mesmo desenho do Mercado (Pablo, 21/12: a antiga ficou de fora da repaginada).
------------------------------------------------------------------------
do
    local f, dados, desde = nil, nil, 0
    local QTAS, LARG = 8, 620
    local COLS = { { "VENDI POR", 88 }, { "LEILÃO HOJE", 88 }, { "FALTOU GANHAR", 100 } }
    local function pintarFiscal()
        local _, d = ns.Itens.RelatorioFiscal()
        dados = d
        local erros = d and d.erros or {}
        desde = math.max(0, math.min(desde, #erros - QTAS))
        local c = f.cartao
        if not d then
            c.rotulo:SetText("AINDA CONTANDO"); c.frase:SetText("Nenhuma venda do Guia anotada ainda"); c.lado:SetText(""); c.valor:SetText("")
            textura(c.barra, V.cor.cinza)
        elseif d.comPreco == 0 then
            c.rotulo:SetText("SEM COMPARAR"); c.frase:SetText("Abra o Leilão para eu comparar as vendas"); c.lado:SetText("vendido no NPC"); c.valor:SetText(V.Ouro(d.npc))
            textura(c.barra, V.cor.cinza)
        else
            c.rotulo:SetText("VENDER NO COMERCIANTE COMPENSOU EM")
            c.frase:SetText(d.acertos .. " de " .. d.comPreco .. (d.comPreco == 1 and " item" or " itens") .. "  ·  " .. math.floor(d.acertos / d.comPreco * 100 + 0.5) .. "%")
            c.lado:SetText(d.perda > 0 and "no Leilão renderia mais" or "vendido no NPC")
            c.valor:SetText(d.perda > 0 and V.Ouro(d.perda, true) or V.Ouro(d.npc))
            textura(c.barra, V.cor.fazer)
        end
        for i, b in ipairs(f.linhas) do
            local x = erros[desde + i]
            b:SetShown(x ~= nil)
            if x then
                b.icone:Item(x.id)
                local nome = nomeDe(x.id)
                b.l1:SetText(((nome and nome ~= "") and nome or x.n or "") .. (x.q > 1 and (hex(V.cor.legenda) .. "  x" .. x.q .. "|r") or ""))
                b.l2:SetText(x.lixo and "você marcou como lixo" or x.naHora > 0 and "já valia mais no Leilão na hora" or "o preço subiu depois da venda")
                b.v[1]:SetText(V.Ouro(x.cada)); b.v[2]:SetText(V.Ouro(x.hoje)); b.v[3]:SetText(V.Ouro(x.perda, true))
            end
        end
        for _, h in ipairs(f.cabs) do h:SetShown(#erros > 0) end
        f.vazio:SetShown(#erros == 0)
        f.vazio:SetText(not d and "Quando o Guia vender algo no comerciante, a conta aparece aqui."
            or d.comPreco == 0 and "Ainda sem preço do Leilão para comparar."
            or "Nenhuma venda teria rendido bem mais no Leilão.")
        local rod = d and (d.total .. (d.total == 1 and " venda" or " vendas") .. " em " .. d.dias .. " dias, " .. V.Ouro(d.npc)) or ""
        if d and d.fora > 0 then rod = rod .. "  ·  " .. d.fora .. " sem comprador no Leilão, fora da conta" end
        if #erros > QTAS then rod = rod .. "  ·  role o mouse para ver todos" end
        f.rodape:SetText(rod)
    end
    local function criarFiscal()
        f = V.Janela("GuiaForeverFiscal", LARG, 142 + QTAS * ALT_LINHA + 30, "Fiscal das vendas", "Interface\\Icons\\INV_Misc_Spyglass_03")
        local c = CreateFrame("Frame", nil, f)
        c:SetPoint("TOPLEFT", 12, -44); c:SetPoint("TOPRIGHT", -12, -44); c:SetHeight(56)
        local fundo = c:CreateTexture(nil, "BACKGROUND"); fundo:SetAllPoints(); textura(fundo, V.cor.superficie)
        c.barra = c:CreateTexture(nil, "ARTWORK"); c.barra:SetPoint("TOPLEFT"); c.barra:SetPoint("BOTTOMLEFT"); c.barra:SetWidth(3)
        c.rotulo = V.Texto(c, "Legenda", V.cor.rotulo); c.rotulo:SetPoint("TOPLEFT", 16, -10)
        c.frase = V.Texto(c, "Corpo", V.cor.texto); c.frase:SetPoint("BOTTOMLEFT", 16, 10)
        c.lado = V.Texto(c, "Legenda", V.cor.legenda, "RIGHT"); c.lado:SetPoint("TOPRIGHT", -12, -10)
        c.valor = V.Texto(c, "Destaque", V.cor.texto, "RIGHT"); c.valor:SetPoint("BOTTOMRIGHT", -12, 10)
        f.cartao, f.cabs, f.linhas = c, {}, {}
        local function direita(i) local x = -6; for k = #COLS, i + 1, -1 do x = x - COLS[k][2] - ESPACO end return x end
        local h = V.Texto(f, "Legenda", V.cor.rotulo); h:SetPoint("TOPLEFT", 16, -116); h:SetText("NOME DO ITEM"); f.cabs[1] = h
        for i, col in ipairs(COLS) do
            local t = V.Texto(f, "Legenda", V.cor.rotulo, "RIGHT")
            t:SetPoint("TOPRIGHT", -12 + direita(i), -116); t:SetText(col[1]); f.cabs[#f.cabs + 1] = t
        end
        for i = 1, QTAS do
            local b = CreateFrame("Frame", nil, f)
            b:SetHeight(ALT_LINHA); b:SetPoint("TOPLEFT", 12, -(134 + (i - 1) * ALT_LINHA)); b:SetPoint("RIGHT", f, "RIGHT", -12, 0)
            if i % 2 == 0 then local z = b:CreateTexture(nil, "BACKGROUND"); z:SetAllPoints(); textura(z, V.cor.zebra) end
            b.icone = V.Icone(b, 30); b.icone.aro:SetPoint("LEFT", 4, 0)
            b.l1 = V.Texto(b, "Corpo", V.cor.texto); b.l1:SetPoint("TOPLEFT", b.icone.aro, "TOPRIGHT", 8, -2); b.l1:SetWidth(272)
            b.l2 = V.Texto(b, "Apoio", V.cor.apoio); b.l2:SetPoint("BOTTOMLEFT", b.icone.aro, "BOTTOMRIGHT", 8, 2); b.l2:SetWidth(272)
            b.v = {}
            for k in ipairs(COLS) do b.v[k] = V.Texto(b, "Numero", V.cor.texto, "RIGHT"); b.v[k]:SetPoint("RIGHT", direita(k), 0) end
            f.linhas[i] = b
        end
        f.vazio = V.Texto(f, "Corpo", V.cor.apoio, "CENTER"); f.vazio:SetPoint("CENTER", 0, -40)
        f:EnableMouseWheel(true)
        f:SetScript("OnMouseWheel", function(_, d) desde = desde - d * 3; pintarFiscal() end)
    end
    function V.AlternarFiscal()
        if f and f:IsShown() then f:Hide() return end
        if not f then criarFiscal() end
        desde = 0
        f:Show(); pintarFiscal()
    end
end
