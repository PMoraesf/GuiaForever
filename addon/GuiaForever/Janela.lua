-- Guia Forever: a caixinha. Quadro proprio, nao protegido, sem modelos seguros (nao causa taint).
-- Visual: fundo escuro em degrade, moldura fina dourada, icone da acao ao lado do texto.
local ADDON, ns = ...

-- O jogo mede em jardas; o jogador le em metros (1 jarda = 0,9144 m).
function ns.EmMetros(jardas) return math.floor((jardas or 0) * 0.9144 + 0.5) end
local D = ns.D

local J = {}
ns.Janela = J

local LARGURA = 300
local MARGEM = 10
local ICONE = 34
local ICONE_P = 14
local PADRAO = { "CENTER", "CENTER", 280, -140 }

local OURO = { 0.82, 0.66, 0.33 }
local FUNDO_CIMA = { 0.10, 0.11, 0.15, 0.94 }
local FUNDO_BAIXO = { 0.04, 0.045, 0.07, 0.94 }

local quadro, titulo, nivelTxt, linhaOuro, iconeBox, icone, principal, divisor
local sec = {}
local atual = nil   -- recomendacao principal mostrada agora
local quantas = 0   -- quantas dicas a caixinha mostra agora
local mini, miniIcone, miniNum   -- caixinha minimizada: um botao quadrado
local MINI = 36

local function db()
    MagoGuiaDB = MagoGuiaDB or {}
    return MagoGuiaDB
end

------------------------------------------------------------------------
-- Pecas de desenho
------------------------------------------------------------------------
local function cor(tex, r, g, b, a)
    if tex.SetColorTexture then tex:SetColorTexture(r, g, b, a or 1) else tex:SetTexture(r, g, b, a or 1) end
end

-- Degrade vertical (cima -> baixo). Se a funcao nao existir, usa cor lisa.
local function degrade(tex, cima, baixo)
    cor(tex, 1, 1, 1, 1)
    local ok = false
    if tex.SetGradient and type(CreateColor) == "function" then
        ok = pcall(tex.SetGradient, tex, "VERTICAL",
            CreateColor(baixo[1], baixo[2], baixo[3], baixo[4]),
            CreateColor(cima[1], cima[2], cima[3], cima[4]))
    end
    if not ok then cor(tex, baixo[1], baixo[2], baixo[3], baixo[4]) end
end

-- Moldura de 1 pixel: uma linha escura por fora (contraste) e a cor por dentro.
local function moldura(f, r, g, b, a)
    local function linha(camada, x1, y1, x2, y2, pA, pB, horizontal, cr, cg, cb, ca)
        local t = f:CreateTexture(nil, camada)
        cor(t, cr, cg, cb, ca)
        t:SetPoint(pA, f, pA, x1, y1)
        t:SetPoint(pB, f, pB, x2, y2)
        if horizontal then t:SetHeight(1) else t:SetWidth(1) end
        return t
    end
    for _, d in ipairs({ { -1, 0, 0, 0, 0.85 }, { 0, r, g, b, a } }) do
        local o, cr, cg, cb, ca = d[1], d[2], d[3], d[4], d[5]
        local camada = (o < 0) and "BACKGROUND" or "BORDER"
        linha(camada, o, -o, -o, -o, "TOPLEFT", "TOPRIGHT", true, cr, cg, cb, ca)
        linha(camada, o, o, -o, o, "BOTTOMLEFT", "BOTTOMRIGHT", true, cr, cg, cb, ca)
        linha(camada, o, -o, o, o, "TOPLEFT", "BOTTOMLEFT", false, cr, cg, cb, ca)
        linha(camada, -o, -o, -o, o, "TOPRIGHT", "BOTTOMRIGHT", false, cr, cg, cb, ca)
    end
end

local function texto(pai, fonte, largura, r, g, b)
    local fs = pai:CreateFontString(nil, "OVERLAY", fonte)
    if largura then fs:SetWidth(largura) end
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(false) end
    if r then fs:SetTextColor(r, g, b) end
    return fs
end

-- Visual 2.0: as letras e cores novas (Visual.lua), quando ele ja carregou. Sem ele, fica a fonte do jogo.
local function letra(fs, nome, c)
    local V = ns.Visual
    local obj = V and V.Fonte and V.Fonte(nome)
    if obj then fs:SetFontObject(obj) end
    c = V and V.cor and V.cor[c]
    if c then fs:SetTextColor(c[1], c[2], c[3]) end
end
J.Letra = letra

local function altura(fs)
    local ok, h = pcall(fs.GetStringHeight, fs)
    if ok and type(h) == "number" and h > 0 then return h end
    return 12
end

-- "O que fazer\nPor que" vira titulo e motivo. Texto antigo, de uma linha so, e cortado na primeira frase.
function J.Separar(t)
    t = t or ""
    local a, b = t:match("^(.-)\n(.*)$")
    if a then return a, b end
    a, b = t:match("^(.-)%. (.+)$")
    if a then return a, b end
    return (t:gsub("%.$", "")), ""
end

J.estilo = { cor = cor, degrade = degrade, moldura = moldura, texto = texto,
    OURO = OURO, FUNDO_CIMA = FUNDO_CIMA, FUNDO_BAIXO = FUNDO_BAIXO }

------------------------------------------------------------------------
-- ESC fecha (pedido do Davi, 17/12/2026): o jeito do proprio jogo, a lista UISpecialFrames. O ESC fecha uma
-- janela aberta por vez, como a mochila; com tudo fechado, o proximo ESC abre o menu do jogo como sempre.
-- Nao segura o teclado e nao mexe em janela de outro addon: so entram os nomes do Guia passados aqui.
-- foraDoCombate: a janela sai da lista durante o combate (a caixinha fica sempre aberta; no combate o ESC
-- continua servindo para tirar o alvo, sem fechar o Guia sem querer).
------------------------------------------------------------------------
-- 17/12 (bug do Davi, "a acao falhou devido a um AddOn" ao usar item da bolsa): o Guia NUNCA tira nome da lista
-- do jogo. Tirar (table.remove) empurrava os nomes do proprio jogo de lugar e sujava a lista, e o ESC do jogo passava
-- a rodar "sujo". Agora so poe, uma vez. Para a janela que nao fecha no combate entra um ajudante invisivel: o ESC
-- fecha o ajudante, e o ajudante fecha a janela. No combate o ajudante fica escondido e o ESC passa direto.
local noEsc, ajudantes = {}, {}
local function naLista(nome)
    if type(UISpecialFrames) ~= "table" then return nil end
    for k, n in ipairs(UISpecialFrames) do if n == nome then return k end end
    return nil
end
local function porNaLista(nome) if type(UISpecialFrames) == "table" and not naLista(nome) then table.insert(UISpecialFrames, nome) end end
local lutando = false   -- o aviso de entrar em combate chega antes do InCombatLockdown virar verdade
local function emLuta() return lutando or (InCombatLockdown and InCombatLockdown()) and true or false end
local function acertar(a)
    local mostra = a.alvo:IsShown() and not emLuta()
    if mostra then a:Show() elseif a:IsShown() then a.calado = true; a:Hide(); a.calado = nil end
end
function J.FecharNoEsc(nome, foraDoCombate, quadro)
    if noEsc[nome] then return end
    noEsc[nome] = true
    if not foraDoCombate then porNaLista(nome) return end
    local alvo = quadro or _G[nome]
    if not (alvo and CreateFrame) then return end
    local a = CreateFrame("Frame", nome .. "Esc", UIParent)
    a:SetSize(1, 1); a:Hide()
    a.alvo = alvo
    a:SetScript("OnHide", function(self)
        if self.calado or emLuta() then return end
        if self.alvo:IsShown() then self.alvo:Hide() end
    end)
    if alvo.HookScript then
        alvo:HookScript("OnShow", function() acertar(a) end)
        alvo:HookScript("OnHide", function() acertar(a) end)
    end
    ajudantes[#ajudantes + 1] = a
    porNaLista(nome .. "Esc")
    acertar(a)
end
function J.Combate(entrou)
    lutando = entrou and true or false
    for _, a in ipairs(ajudantes) do pcall(acertar, a) end
end
do
    local ev = CreateFrame and CreateFrame("Frame")
    if ev and ev.RegisterEvent then
        pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
        pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
        ev:SetScript("OnEvent", function(_, e) J.Combate(e == "PLAYER_REGEN_DISABLED") end)
    end
end

------------------------------------------------------------------------
-- Icones
------------------------------------------------------------------------
local I = "Interface\\Icons\\"
local ICONES = {
    mana = { item = 5350 },
    morto = I .. "Spell_Holy_Resurrection",
    instrutor_novas = I .. "INV_Misc_Book_09",
    instrutor_graus = I .. "INV_Misc_Book_09",
    instrutor_passar = I .. "INV_Misc_Book_09",
    prox_instrutor = I .. "INV_Misc_Book_09",
    portais = { magia = 3561 },
    barra = I .. "INV_Misc_Note_01",
    montaria = I .. "Ability_Mount_RidingHorse",
    meta_montaria = I .. "INV_Misc_Coin_02",
    varinha = I .. "INV_Wand_01",
    agua = { magia = 5504 },
    comida = { magia = 587 },
    alfaiataria = I .. "Trade_Tailoring",
    encantamento = I .. "Trade_Engraving",
    socorros = I .. "Spell_Holy_SealOfSacrifice",
    culinaria = I .. "INV_Misc_Food_15",
    talento = I .. "Spell_Frost_FrostShock",
    tudo_ok = { magia = 116 },
    dica_luta = { magia = 116 },
    dica_geral = I .. "INV_Misc_Note_02",
    erro = I .. "INV_Misc_QuestionMark",
    vender = I .. "INV_Misc_Coin_01",
    leilao = I .. "INV_Misc_Coin_03",
    equipar = I .. "INV_Chest_Cloth_17",
    bolsa = I .. "INV_Misc_Bag_09",
    desencantar = I .. "INV_Enchant_Disenchant",
    fabricar = I .. "INV_Misc_Coin_02",
    subir_prof = I .. "Trade_Tailoring",
    sem_precos = I .. "INV_Misc_QuestionMark",
    grau_prof = I .. "INV_Misc_Book_11",
}
local INTERROGACAO = I .. "INV_Misc_QuestionMark"

local function texturaDe(rec)
    if not rec then return nil end
    local ic = rec.icone or ICONES[rec.chave]
    if type(ic) == "table" then
        if ic.magia and C_Spell and C_Spell.GetSpellTexture then
            local ok, t = pcall(C_Spell.GetSpellTexture, ic.magia)
            if ok and t then return t end
        end
        if ic.item and C_Item and C_Item.GetItemIconByID then
            local ok, t = pcall(C_Item.GetItemIconByID, ic.item)
            if ok and t then return t end
        end
        return INTERROGACAO
    end
    return ic or INTERROGACAO
end

local function aplicarIcone(tex, rec)
    local t = texturaDe(rec)
    if t then
        tex:SetTexture(t)
        tex:Show()
    else
        tex:Hide()
    end
end

------------------------------------------------------------------------
-- Posicao
------------------------------------------------------------------------
local function aplicarPosicao()
    if not quadro then return end
    local pos = db().pos or PADRAO
    quadro:ClearAllPoints()
    local ok = pcall(quadro.SetPoint, quadro, pos[1], UIParent, pos[2], pos[3], pos[4])
    if not ok then
        quadro:ClearAllPoints()
        quadro:SetPoint(PADRAO[1], UIParent, PADRAO[2], PADRAO[3], PADRAO[4])
    end
end

-- Janela do Leilao por cima do Guia: o Guia desce para logo abaixo dela e volta quando o Leilao fecha.
local desviado = false
local function caixa(f)
    local e = (f.GetEffectiveScale and f:GetEffectiveScale()) or 1
    local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
    if not (l and r and t and b) then return nil end
    return l * e, r * e, t * e, b * e
end
local ABAS_DO_LEILAO = 34   -- as abas Comprar/Vender/Leiloes ficam penduradas embaixo da janela do Leilao

local function salvarPosicao()
    if not quadro then return end
    local ponto, _, relativo, x, y = quadro:GetPoint(1)
    if type(ponto) == "string" and type(x) == "number" and type(y) == "number" then
        db().pos = { ponto, relativo or ponto, x, y }
    end
end

-- As outras janelas do Guia (Mercado, precos, opcoes, alta) tambem ficam onde a pessoa deixou, mesmo
-- fechando o jogo (pedido do Davi). chave = nome da janela; texto, ou funcao que devolve o texto.
function J.GuardarLugar(f, chave)
    if type(chave) == "function" then chave = chave() end
    local ponto, _, relativo, x, y = f:GetPoint(1)
    if type(ponto) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then return end
    db().lugares = db().lugares or {}
    db().lugares[chave] = { ponto, relativo or ponto, x, y }
end
-- Poe a janela no lugar guardado. Devolve false se a pessoa nunca arrastou (quem chama usa o lugar de sempre).
function J.LugarGuardado(f, chave)
    local p = type(db().lugares) == "table" and db().lugares[chave]
    if type(p) ~= "table" or type(p[1]) ~= "string" then return false end
    f:ClearAllPoints()
    return (pcall(f.SetPoint, f, p[1], UIParent, p[2], p[3], p[4]))
end
function J.Arrastavel(f, chave)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); J.GuardarLugar(self, chave) end)
end

local function ajustarAltura()
    local cab = math.max(altura(titulo), 10)
    local total = MARGEM + cab + 6 + 1 + 9 + math.max(ICONE, altura(principal))
    local algum = false
    for i = 1, 2 do
        if sec[i].fs:IsShown() then
            total = total + (algum and 5 or 10) + math.max(ICONE_P, altura(sec[i].fs))
            algum = true
        end
    end
    divisor:SetShown(algum)
    total = total + MARGEM
    quadro:SetHeight(total)
end

------------------------------------------------------------------------
-- Caixinha minimizada: um botao quadrado com o icone da dica de agora.
-- Clique abre a caixinha de novo; arrastar move o botao.
------------------------------------------------------------------------
local function atualizarMini()
    if not mini then return end
    miniIcone:SetTexture(texturaDe(atual) or ICONES.dica_geral)
    if quantas > 0 then miniNum:SetText(tostring(quantas)); miniNum:Show() else miniNum:Hide() end
end

local function posicionarMini()
    mini:ClearAllPoints()
    local pos = db().posMini
    if pos and pcall(mini.SetPoint, mini, pos[1], UIParent, pos[2], pos[3], pos[4]) then return end
    mini:ClearAllPoints()
    -- Sem lugar salvo: no canto de cima, a direita, de onde a caixinha estava.
    local okD, direita = pcall(quadro.GetRight, quadro)
    local okT, topo = pcall(quadro.GetTop, quadro)
    if okD and okT and type(direita) == "number" and type(topo) == "number" then
        mini:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", direita, topo)
    else
        mini:SetPoint("CENTER", UIParent, "CENTER", PADRAO[3] + LARGURA / 2 - MINI / 2, PADRAO[4] + 30)
    end
end

-- Quente e frio (ideia do Pablo e do Davi): o quadradinho da caixinha acende conforme chega perto do objetivo
-- da missao seguida. Longe nao acende; azul, amarelo, laranja e vermelho quando esta em cima.
J.CALOR = { { 15, 1, 0.15, 0.1 }, { 40, 1, 0.5, 0.1 }, { 100, 1, 0.85, 0.2 }, { 250, 0.35, 0.65, 1 } }
function J.CorDoCalor(d)
    if not d then return nil end
    for _, c in ipairs(J.CALOR) do if d <= c[1] then return c[2], c[3], c[4] end end
    return nil
end
local calores = {}
local function brilhoDe(f)
    if not f then return nil end
    if not calores[f] then
        local t = f:CreateTexture(nil, "BACKGROUND", nil, -8)
        t:SetPoint("TOPLEFT", f, "TOPLEFT", -4, 4)
        t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, -4)
        t:Hide()
        calores[f] = t
    end
    return calores[f]
end
function J.PintarCalor(d, onde)
    local r, g, b
    local ligado = ns.Ligado and ns.Ligado("quente_frio")
    if ligado then r, g, b = J.CorDoCalor(d) end
    for _, f in ipairs({ mini, iconeBox }) do
        local t = brilhoDe(f)
        if t then
            if r then cor(t, r, g, b, 0.9) t:Show() else t:Hide() end
        end
    end
    J.calor = r and d or nil
    -- Sem o ponto exato do que a missao pede, a luz nao finge: dentro da area so diz para procurar.
    if not r and ligado and onde == "area" then J.PlacaCalor(nil, nil, nil, nil, true)
    else J.PlacaCalor(r and d or nil, r, g, b) end
    return r ~= nil
end
-- Sinal grande acima do personagem (Pablo, 18/12: "uma sinalizacaozinha na cabeca conforme a gente estivesse perto"):
-- as jardas ate o que a missao pede (o objeto no chao ou o bicho), na cor do quente e frio.
local placa
function J.PlacaCalor(d, r, g, b, procurar)
    if not d and not procurar then if placa then placa:Hide() end return end
    if not placa then
        placa = CreateFrame("Frame", nil, UIParent)
        placa:SetSize(220, 40)
        placa:SetPoint("CENTER", UIParent, "CENTER", 0, 170)
        placa:SetFrameStrata("LOW")
        placa:EnableMouse(false)
        placa.txt = placa:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        placa.txt:SetPoint("CENTER")
        placa.txt:SetShadowOffset(2, -2)
    end
    if not d then
        placa.txt:SetText("Procure na área marcada")
        placa.txt:SetTextColor(0.85, 0.83, 0.78)
        placa:SetAlpha(0.7)
        placa:Show()
        return
    end
    local quente = d <= 15 and "Aqui!" or d <= 40 and "Quente" or d <= 100 and "Morno" or "Frio"
    placa.txt:SetText(quente .. "  " .. ns.EmMetros(d) .. " m")
    placa.txt:SetTextColor(r, g, b)
    placa:SetAlpha(d <= 40 and 1 or 0.75)
    placa:Show()
end

local function criarMini()
    if mini then return mini end
    local b = CreateFrame("Button", "GuiaForeverMini", UIParent)
    mini = b
    b:SetSize(MINI, MINI)
    b:SetFrameStrata("MEDIUM")
    b:SetClampedToScreen(true)
    b:SetMovable(true)
    b:EnableMouse(true)
    b:RegisterForDrag("LeftButton")
    if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
    local fundo = b:CreateTexture(nil, "BACKGROUND")
    fundo:SetAllPoints(b)
    cor(fundo, FUNDO_BAIXO[1], FUNDO_BAIXO[2], FUNDO_BAIXO[3], 0.96)
    miniIcone = b:CreateTexture(nil, "ARTWORK")
    miniIcone:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
    miniIcone:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
    miniIcone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    moldura(b, OURO[1], OURO[2], OURO[3], 0.9)
    local brilho = b:CreateTexture(nil, "HIGHLIGHT")
    brilho:SetAllPoints(miniIcone)
    cor(brilho, 1, 1, 1, 0.18)
    miniNum = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    miniNum:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
    b:SetScript("OnDragStart", function(self) self:StartMoving() end)
    b:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        self.arrastou = GetTime and GetTime() or 0
        local ponto, _, relativo, x, y = self:GetPoint(1)
        if type(ponto) == "string" and type(x) == "number" and type(y) == "number" then
            db().posMini = { ponto, relativo or ponto, x, y }
        end
    end)
    b:SetScript("OnClick", function(self, botao)
        -- Soltar o botao depois de arrastar nao abre a caixinha.
        if self.arrastou and GetTime and (GetTime() - self.arrastou) < 0.3 then return end
        if botao == "RightButton" then
            if ns.Opcoes then ns.Opcoes.Alternar() end
            return
        end
        J.Abrir()
    end)
    b:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(titulo and titulo:GetText() or "Guia Forever")
        if atual and atual.texto then 
            local oQue, motivo = J.Separar(atual.texto)
            GameTooltip:AddLine(oQue, 1, 1, 1, true)
            if motivo ~= "" then GameTooltip:AddLine(motivo, 0.72, 0.72, 0.75, true) end
        end
        GameTooltip:AddLine("Clique para abrir. Arraste para mover.", 0.6, 0.6, 0.6)
        GameTooltip:AddLine("Botão direito: opções.", 0.6, 0.6, 0.6)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:Hide()
    return b
end

-- auto = true: minimizada pelo proprio Guia (sem dica); reabre sozinha quando aparece dica.
-- Minimizada pela pessoa (X ou /guia): so reabre quando ela clicar.
function J.Minimizar(auto)
    if not quadro then return end
    if GameTooltip then GameTooltip:Hide() end
    criarMini()
    posicionarMini()
    J.ocultando = true
    quadro:Hide()
    J.ocultando = false
    db().escondida = true
    db().autoMin = auto and true or nil
    atualizarMini()
    mini:Show()
end

function J.Abrir()
    if not quadro then return end
    if ns.Ligado and not ns.Ligado("guia") then return end
    if mini then mini:Hide() end
    quadro:Show()
    db().escondida = nil
    db().autoMin = nil
end

-- Sem dica nenhuma ("Tudo em dia"): a caixinha vira o botaozinho. Quando aparece uma dica, abre de novo.
-- So age quando muda (tinha dica e acabou, ou o contrario): se a pessoa abrir na mao, fica aberta.
local estavaVazia
local function minimizarSemDica(recs)
    local vazia = (not recs[1]) or (recs[1].chave == "tudo_ok" and not recs[2])
    if vazia == estavaVazia then return end
    estavaVazia = vazia
    if ns.Ligado and not ns.Ligado("guia") then return end
    if vazia then
        if quadro:IsShown() then J.Minimizar(true) end
    elseif db().escondida and db().autoMin then
        J.Abrir()
    end
end
J.MinimizarSemDica = minimizarSemDica
function J.ReiniciarSemDica() estavaVazia = nil end

-- Opcao "Guia da classe" ligada ou desligada na hora: some tudo ou volta como estava.
function J.AplicarLigado(ligado)
    if not quadro then return end
    if not ligado then
        J.ocultando = true
        quadro:Hide()
        J.ocultando = false
        if mini then mini:Hide() end
        if J.AtualizarMana then pcall(J.AtualizarMana, true) end  -- esconde o aviso de mana
        return
    end
    if db().escondida then
        if not (mini and mini:IsShown()) then J.Minimizar(db().autoMin) end
    elseif not quadro:IsShown() then
        J.Abrir()
    end
end

------------------------------------------------------------------------
-- Criacao
------------------------------------------------------------------------
-- Titulo conforme a classe e o genero: "GUIA DO CAÇADOR", "GUIA DA CAÇADORA", "GUIA DA MAGA"...
-- O nome da classe ja vem no feminino do jogo para personagens femininas; so falta o artigo.
-- Maiuscula que entende acento (o string.upper do jogo deixa "ç", "á"... minusculos).
local ACENTOS = { ["á"] = "Á", ["à"] = "À", ["â"] = "Â", ["ã"] = "Ã", ["é"] = "É", ["ê"] = "Ê", ["í"] = "Í",
    ["ó"] = "Ó", ["ô"] = "Ô", ["õ"] = "Õ", ["ú"] = "Ú", ["ü"] = "Ü", ["ç"] = "Ç" }
function J.Maiusculas(t)
    t = string.upper(t or "")
    for de, para in pairs(ACENTOS) do t = t:gsub(de, para) end
    return t
end

-- Titulo com a classe e o genero de quem joga: TituloDe("MERCADO") -> "MERCADO DA CAÇADORA".
function J.TituloDe(base)
    local okC, nome = pcall(UnitClass, "player")
    local okS, sexo = pcall(UnitSex, "player")
    local feminino = okS and sexo == 3
    if not (okC and nome) then return base end
    return base .. (feminino and " DA " or " DO ") .. J.Maiusculas(nome)
end

function J.TituloPadrao()
    return J.TituloDe("GUIA")
end

function J.Criar()
    if quadro then return quadro end
    local f = CreateFrame("Frame", "MagoGuiaJanela", UIParent)
    quadro = f
    f:SetWidth(LARGURA)
    f:SetHeight(90)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")

    local fundo = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    fundo:SetAllPoints(f)
    degrade(fundo, FUNDO_CIMA, FUNDO_BAIXO)
    moldura(f, OURO[1], OURO[2], OURO[3], 0.75)

    -- Cabecalho: nome a esquerda, nivel a direita, filete dourado que some para a direita.
    titulo = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    titulo:SetPoint("TOPLEFT", f, "TOPLEFT", MARGEM, -MARGEM)
    titulo:SetTextColor(OURO[1] + 0.12, OURO[2] + 0.12, OURO[3] + 0.08)
    letra(titulo, "Apoio", "titulo")
    titulo:SetText(J.tituloPendente or J.TituloPadrao())

    -- Minimizar: o mesmo X vermelho e dourado das janelas do jogo (e do Mercado).
    local fechar = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    fechar:SetSize(20, 20)
    fechar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -3, -3)
    fechar:SetScript("OnEnter", function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("Guardar a caixinha")
            GameTooltip:AddLine("Ela vira um botãozinho. Clique nele para abrir de novo.", 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    fechar:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
    fechar:SetScript("OnClick", function() J.Minimizar() end)

    -- Engrenagem dourada ao lado do X, igual ao Mercado: abre as opcoes.
    local ancoraNivel = fechar
    if ns.Opcoes and ns.Opcoes.BotaoEngrenagem then
        local eng = ns.Opcoes.BotaoEngrenagem(f, 18, "painel")
        eng:SetPoint("RIGHT", fechar, "LEFT", -5, 0)
        ancoraNivel = eng
    end

    -- Cinco botoes, nesta ordem (pedidos do Davi): pergaminho (Revenda), moeda (precos), barra de ouro
    -- (Mercado de Acoes), engrenagem e fechar. A lista vai da direita para a esquerda.
    local BOTOES_PRECO = {
        { "acoes", "Interface\\Icons\\INV_Ingot_03", "Mercado de Ações", "O que comprar barato no Leilão, quanto e por quanto vender, e os últimos avisos de preço." },
        { "pesquisa", "Interface\\Icons\\INV_Misc_Coin_01", "Preços do Leilão", "Procure um item, veja preços por tipo e as receitas que faltam." },
        { "revenda", "Interface\\Icons\\INV_Scroll_03", "Revenda", "O que comprar no comerciante para vender com lucro no Leilão." },
    }
    for _, bp in ipairs(BOTOES_PRECO) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(16, 16)
        b:SetPoint("RIGHT", ancoraNivel, "LEFT", -5, 0)
        local tx = b:CreateTexture(nil, "ARTWORK")
        tx:SetAllPoints(b); tx:SetTexture(bp[2]); tx:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(b); hl:SetColorTexture(1, 1, 1, 0.25)
        b:SetScript("OnClick", function()
            local R = ns.Recordes
            if not R then return end
            local V = ns.Visual
            if V and V.Alternar and (bp[1] == "acoes" or bp[1] == "revenda") then V.Alternar(bp[1])
            elseif bp[1] == "acoes" then R.AlternarAcao() else R.AbrirPrecos(bp[1]) end
        end)
        b:SetScript("OnEnter", function(self)
            if GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(bp[3])
                GameTooltip:AddLine(bp[4], 1, 1, 1, true)
                GameTooltip:AddLine("Uso o preço mais novo: o que você viu, o de um amigo ou o da Blizzard.", 0.7, 0.7, 0.7, true)
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        ancoraNivel = b
    end

    nivelTxt = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    nivelTxt:SetPoint("RIGHT", ancoraNivel, "LEFT", -6, 0)
    nivelTxt:SetTextColor(0.55, 0.56, 0.62)
    letra(nivelTxt, "Legenda", "legenda")

    linhaOuro = f:CreateTexture(nil, "ARTWORK")
    linhaOuro:SetHeight(1)
    linhaOuro:SetPoint("TOPLEFT", titulo, "BOTTOMLEFT", 0, -6)
    linhaOuro:SetPoint("RIGHT", f, "RIGHT", -MARGEM, 0)
    cor(linhaOuro, 1, 1, 1, 1)
    local okG = false
    if linhaOuro.SetGradient and type(CreateColor) == "function" then
        okG = pcall(linhaOuro.SetGradient, linhaOuro, "HORIZONTAL",
            CreateColor(OURO[1], OURO[2], OURO[3], 0.8), CreateColor(OURO[1], OURO[2], OURO[3], 0))
    end
    if not okG then cor(linhaOuro, OURO[1], OURO[2], OURO[3], 0.4) end

    -- Linha principal: icone grande + texto.
    iconeBox = CreateFrame("Frame", nil, f)
    iconeBox:SetSize(ICONE, ICONE)
    iconeBox:SetPoint("TOPLEFT", linhaOuro, "BOTTOMLEFT", 0, -9)
    icone = iconeBox:CreateTexture(nil, "ARTWORK")
    icone:SetAllPoints(iconeBox)
    icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    moldura(iconeBox, OURO[1], OURO[2], OURO[3], 0.55)

    principal = texto(f, "GameFontHighlight", LARGURA - 2 * MARGEM - ICONE - 10, 0.96, 0.95, 0.92)
    principal:SetPoint("TOPLEFT", iconeBox, "TOPRIGHT", 10, -1)
    letra(principal, "Corpo", "texto")
    principal:SetSpacing(3)
    principal:SetText("Só um instante, estou vendo como está o seu personagem.")

    -- Filete fraco separando o "depois".
    divisor = f:CreateTexture(nil, "ARTWORK")
    divisor:SetHeight(1)
    cor(divisor, 1, 1, 1, 0.07)
    divisor:SetPoint("LEFT", f, "LEFT", MARGEM, 0)
    divisor:SetPoint("RIGHT", f, "RIGHT", -MARGEM, 0)

    -- Duas linhas menores, cada uma com icone pequeno.
    for i = 1, 2 do
        local s = {}
        s.ic = f:CreateTexture(nil, "ARTWORK")
        s.ic:SetSize(ICONE_P, ICONE_P)
        s.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        s.fs = texto(f, "GameFontHighlightSmall", LARGURA - 2 * MARGEM - ICONE_P - 8, 0.72, 0.72, 0.75)
        s.fs:SetPoint("TOPLEFT", s.ic, "TOPRIGHT", 8, 0)
        letra(s.fs, "Apoio", "apoio")
        sec[i] = s
    end

    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        desviado = false
        salvarPosicao()
    end)
    f:SetScript("OnMouseUp", function(_, botao)
        if botao == "RightButton" and ns.Dispensar then ns.Dispensar(atual) end
    end)
    f:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(titulo and titulo:GetText() or "Guia")
        GameTooltip:AddLine("Arraste para mudar de lugar.", 1, 1, 1)
        GameTooltip:AddLine((atual and atual.recusar) and "Não quer este item? Clique com o botão direito e eu não falo mais dele."
            or "Não quer ver esta dica? Clique com o botão direito e ela some até o próximo nível.", 1, 1, 1)
        GameTooltip:AddLine("A engrenagem abre as opções.", 1, 1, 1)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    icone:SetTexture(INTERROGACAO)
    for i = 1, 2 do sec[i].ic:Hide(); sec[i].fs:Hide() end
    ajustarAltura()
    aplicarPosicao()
    -- ESC (o jogo so esconde a janela): vira o botaozinho, igual ao X. Se foi a tela toda que sumiu
    -- (Alt+Z, cena do jogo), a caixinha continua aberta por dentro e nao faz nada.
    f:SetScript("OnHide", function(self)
        if J.ocultando or self:IsShown() then return end
        local function virarBotao() if not quadro:IsShown() and not (ns.Ligado and not ns.Ligado("guia")) then J.Minimizar() end end
        if C_Timer and C_Timer.After then C_Timer.After(0, virarBotao) else virarBotao() end
    end)
    J.FecharNoEsc("MagoGuiaJanela", true, f)
    if ns.Ligado and not ns.Ligado("guia") then J.ocultando = true f:Hide() J.ocultando = false
    elseif db().escondida then J.Minimizar(db().autoMin) else f:Show() end
    return f
end

------------------------------------------------------------------------
-- Conteudo: 1 principal e ate 2 menores.
------------------------------------------------------------------------
function J.SairDeBaixo(outro)
    if not quadro or not outro or not (quadro.IsShown and quadro:IsShown()) then return false end
    local okA, l1, r1, t1, b1 = pcall(caixa, quadro)
    local okB, l2, r2, t2, b2 = pcall(caixa, outro)
    if not (okA and l1 and okB and l2) then return false end
    local folga = ABAS_DO_LEILAO * ((outro.GetEffectiveScale and outro:GetEffectiveScale()) or 1)
    if l1 < r2 and r1 > l2 and b1 < t2 and t1 > b2 - folga then
        quadro:ClearAllPoints()
        quadro:SetPoint("TOPLEFT", outro, "BOTTOMLEFT", 0, -ABAS_DO_LEILAO)
        desviado = true
        return true
    end
    return false
end

function J.VoltarLugar()
    if not desviado then return end
    desviado = false
    aplicarPosicao()
end

function J.Titulo(t)
    if titulo then titulo:SetText(t) else J.tituloPendente = t end
end

function J.Mostrar(recs)
    if not quadro then return end
    recs = recs or {}
    atual = recs[1]
    quantas = #recs
    atualizarMini()

    local okN, n = pcall(UnitLevel, "player")
    if okN and type(n) == "number" then nivelTxt:SetText("Nível " .. n) else nivelTxt:SetText("") end

    -- Em cima o que fazer; embaixo, em letra mais clara, o motivo.
    local oQue, motivo = J.Separar(recs[1] and recs[1].texto)
    principal:SetText(oQue .. (motivo ~= "" and ("\n|cffa8a399" .. motivo .. "|r") or ""))
    aplicarIcone(icone, recs[1])

    -- O "depois" comeca abaixo do que for mais alto: icone ou texto principal.
    local base = (altura(principal) > ICONE) and principal or iconeBox
    divisor:ClearAllPoints()
    divisor:SetPoint("TOP", base, "BOTTOM", 0, -5)
    divisor:SetPoint("LEFT", quadro, "LEFT", MARGEM, 0)
    divisor:SetPoint("RIGHT", quadro, "RIGHT", -MARGEM, 0)

    local anterior, textoAnterior = nil, ""
    for i = 1, 2 do
        local s, rec = sec[i], recs[i + 1]
        if rec then
            -- So o que fazer (o motivo aparece quando ela virar a dica de agora).
            local t = rec.curto or (J.Separar(rec.texto))
            local DEPOIS = "Quando der, suba "
            local mostrado = t
            if t:sub(1, #DEPOIS) == DEPOIS and textoAnterior:sub(1, #DEPOIS) == DEPOIS then
                mostrado = "E também " .. t:sub(#DEPOIS + 1)
            end
            textoAnterior = t
            s.fs:SetText(mostrado)
            aplicarIcone(s.ic, rec)
            s.ic:ClearAllPoints()
            if anterior then
                s.ic:SetPoint("TOPLEFT", anterior, "BOTTOMLEFT", -(ICONE_P + 8), -5)
            else
                s.ic:SetPoint("TOPLEFT", divisor, "BOTTOMLEFT", 0, -5)
            end
            s.fs:Show()
            anterior = s.fs
        else
            s.fs:SetText("")
            s.fs:Hide()
            s.ic:Hide()
        end
    end
    ajustarAltura()
    minimizarSemDica(recs)
end

function J.Alternar()
    if not quadro then return end
    if quadro:IsShown() then
        J.Minimizar()
        return false
    end
    J.Abrir()
    return true
end

function J.Resetar()
    db().pos = nil
    db().posMini = nil
    db().lugares = nil
    db().escondida = nil
    if not quadro then return end
    aplicarPosicao()
    J.Abrir()
end

------------------------------------------------------------------------
-- Janela de avisos, no alto da tela: material em alta e item melhor usam a mesma, um aviso por vez.
-- a = { id (o mesmo id troca o aviso antigo), tempo (segundos na tela; sem ele, 60), icone, titulo, texto, alta (verde) ou nao (vermelho), som, chat (texto do chat) }
------------------------------------------------------------------------
local quadroAviso, avisoAtual
local filaAvisos, senhaAviso = {}, 0
local TEMPO_AVISO, TEMPO_COM_FILA = 60, 12

local function criarAviso()
    local E = J.estilo
    local f = CreateFrame("Button", "GuiaForeverAviso", UIParent)
    f:SetSize(380, 54)
    f:SetPoint("TOP", UIParent, "TOP", 0, -150)
    f:SetFrameStrata("HIGH")
    local fundo = f:CreateTexture(nil, "BACKGROUND")
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    -- Borda, seta e titulo mudam de cor: verde com seta para cima (alta), vermelho com seta para baixo (queda).
    f.borda = {}
    local function lado(pA, pB, horizontal)
        local t = f:CreateTexture(nil, "BORDER")
        t:SetPoint(pA, f, pA, 0, 0)
        t:SetPoint(pB, f, pB, 0, 0)
        if horizontal then t:SetHeight(1) else t:SetWidth(1) end
        f.borda[#f.borda + 1] = t
    end
    lado("TOPLEFT", "TOPRIGHT", true); lado("BOTTOMLEFT", "BOTTOMRIGHT", true)
    lado("TOPLEFT", "BOTTOMLEFT", false); lado("TOPRIGHT", "BOTTOMRIGHT", false)
    f.icone = f:CreateTexture(nil, "ARTWORK")
    f.icone:SetSize(34, 34)
    f.icone:SetPoint("LEFT", 10, 0)
    f.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.seta = f:CreateTexture(nil, "ARTWORK")
    f.seta:SetSize(14, 14)
    f.seta:SetPoint("TOPLEFT", f, "TOPLEFT", 54, -10)
    f.seta:SetTexture("Interface\\Buttons\\Arrow-Up-Up")
    f.seta:SetDesaturated(true)
    f.titulo = E.texto(f, "GameFontNormal", 280, 1, 0.78, 0.25)
    f.titulo:SetPoint("LEFT", f.seta, "RIGHT", 4, 0)
    f.texto = E.texto(f, "GameFontHighlightSmall", 300)
    f.texto:SetPoint("TOPLEFT", f.seta, "BOTTOMLEFT", 0, -5)
    f.texto:SetSpacing(2)
    local ok, x = pcall(CreateFrame, "Button", nil, f, "UIPanelCloseButton")
    if ok and x then
        x:SetSize(24, 24)
        x:SetPoint("TOPRIGHT", 0, 0)
        x:SetScript("OnClick", function() J.ProximoAviso() end)
    end
    -- Altura conforme o texto.
    f.Ajustar = function()
        local h = 0
        for _, fs in ipairs({ f.titulo, f.texto }) do
            local a = fs:GetStringHeight()
            h = h + 3 + (type(a) == "number" and a or 12)
        end
        f:SetHeight(math.max(54, h + 17))
    end
    f.Pintar = function(alta)
        local r, g, b = 1, 0.3, 0.3
        if alta then r, g, b = 0.3, 0.9, 0.4 end
        for _, t in ipairs(f.borda) do t:SetColorTexture(r, g, b, 1) end
        f.titulo:SetTextColor(r, g, b)
        f.seta:SetVertexColor(r, g, b)
        f.seta:SetDesaturated(true)
        f.seta:SetTexture(alta and "Interface\\Buttons\\Arrow-Up-Up" or "Interface\\Buttons\\Arrow-Down-Up")
        -- Aviso de vender: dourado, com uma moeda no lugar da seta.
        if alta == "moeda" then
            for _, t in ipairs(f.borda) do t:SetColorTexture(1, 0.78, 0.25, 1) end
            f.titulo:SetTextColor(1, 0.78, 0.25)
            f.seta:SetDesaturated(false)
            f.seta:SetVertexColor(1, 1, 1)
            f.seta:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
        end
    end
    f:SetScript("OnClick", function() J.ProximoAviso() end)
    f:Hide()
    return f
end

local function fecharDepois(segundos)
    if not C_Timer then return end
    local minha = senhaAviso
    C_Timer.After(segundos, function() if minha == senhaAviso and avisoAtual then J.ProximoAviso() end end)
end

-- 17/12 (print do Pablo): o aviso caia em cima das abas do Mercado do Mago. Ele fica no alto da tela, como sempre;
-- se ali tiver uma janela aberta (do Guia ou do Leilao), desce para cima das barras de acao; se ali tambem, sobe para o topo.
local JANELAS_SOB_AVISO = { "MagoGuiaLeilao", "GuiaForeverPrecos", "AuctionHouseFrame", "MagoGuiaOpcoes", "MagoGuiaRecordes" }
local LUGARES_AVISO = { { "TOP", "TOP", 0, -150 }, { "BOTTOM", "BOTTOM", 0, 200 }, { "TOP", "TOP", 0, -12 } }
local function caixaNaTela(q)
    if not (q and q.GetLeft and q:GetLeft() and q:GetBottom()) then return nil end
    local s = q.GetEffectiveScale and q:GetEffectiveScale() or 1
    return q:GetLeft() * s, q:GetRight() * s, q:GetBottom() * s, q:GetTop() * s
end
local function cobre(f)
    local l, r, b, t = caixaNaTela(f)
    if not l then return false end
    for _, nome in ipairs(JANELAS_SOB_AVISO) do
        local q = _G[nome]
        if q and q.IsShown and q:IsShown() and q ~= f then
            local l2, r2, b2, t2 = caixaNaTela(q)
            if l2 and l < r2 and l2 < r and b < t2 and b2 < t then return true end
        end
    end
    return false
end
local function posicionarAviso(f)
    for _, p in ipairs(LUGARES_AVISO) do
        f:ClearAllPoints()
        f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
        if not cobre(f) then return end
    end
    f:ClearAllPoints()
    f:SetPoint(LUGARES_AVISO[1][1], UIParent, LUGARES_AVISO[1][2], LUGARES_AVISO[1][3], LUGARES_AVISO[1][4])
end

local function abrirAviso(a)
    quadroAviso = quadroAviso or criarAviso()
    avisoAtual = a
    senhaAviso = senhaAviso + 1
    local f = quadroAviso
    f.icone:SetTexture(a.icone or 134400)
    pcall(f.Pintar, a.alta)
    f.titulo:SetText(a.titulo)
    f.texto:SetText(a.texto)
    pcall(f.Ajustar)
    pcall(posicionarAviso, f)
    f:Show()
    if a.som and PlaySound then pcall(PlaySound, a.som) end
    fecharDepois(#filaAvisos > 0 and TEMPO_COM_FILA or a.tempo or TEMPO_AVISO)
end

function J.ProximoAviso()
    avisoAtual = nil
    senhaAviso = senhaAviso + 1
    local a = table.remove(filaAvisos, 1)
    if a then abrirAviso(a) elseif quadroAviso then quadroAviso:Hide() end
end

function J.Aviso(a)
    if not a or not a.titulo then return false end
    -- Fica escrito no chat, com a hora: quem nao estava olhando acha depois.
    pcall(function()
        local hora = type(date) == "function" and date("%H:%M") or ""
        DEFAULT_CHAT_FRAME:AddMessage("|cffffc740Guia|r " .. hora .. "  " .. (a.chat or (a.titulo .. ". " .. a.texto)))
    end)
    if avisoAtual and avisoAtual.id ~= a.id then
        for k, b in ipairs(filaAvisos) do
            if b.id == a.id then filaAvisos[k] = a return true end
        end
        filaAvisos[#filaAvisos + 1] = a
        fecharDepois(TEMPO_COM_FILA)
        return true
    end
    abrirAviso(a)
    return true
end

-- O assunto do aviso acabou (vestiu o item, desligou a opcao...): tira da tela e da fila.
function J.FecharAviso(id)
    for k = #filaAvisos, 1, -1 do if filaAvisos[k].id == id then table.remove(filaAvisos, k) end end
    if avisoAtual and avisoAtual.id == id then J.ProximoAviso() end
end
J.AvisoAtual = function() return avisoAtual, #filaAvisos end

------------------------------------------------------------------------
-- Aviso de mana baixa.
-- No Forever a mana atual chega "secreta" para addons: nao da para comparar.
-- Mas o jogo deixa um addon USAR o valor secreto para desenhar. Uma curva
-- transforma a porcentagem de mana em 1 (abaixo de 40%) ou 0 (acima), e esse
-- numero vira a transparencia do aviso. O addon nunca sabe o valor; o jogo acende sozinho.
------------------------------------------------------------------------
local aviso, curvaAviso
J.manaMetodo = "não testado"

local function criarCurvaAviso()
    if curvaAviso ~= nil then return curvaAviso end
    curvaAviso = false
    if not (C_CurveUtil and type(C_CurveUtil.CreateCurve) == "function") then return false end
    local ok, c = pcall(C_CurveUtil.CreateCurve)
    if not ok or not c then return false end
    local limite = (D and D.manaBaixa) or 0.40
    local okPts = pcall(function()
        local tipos = Enum and Enum.LuaCurveType
        if tipos and tipos.Step ~= nil then
            c:SetType(tipos.Step)
            c:AddPoint(0, 1)
            c:AddPoint(limite, 0)
        else
            if tipos and tipos.Linear ~= nil then c:SetType(tipos.Linear) end
            c:AddPoint(0, 1)
            c:AddPoint(limite - 0.01, 1)
            c:AddPoint(limite + 0.01, 0)
            c:AddPoint(1, 0)
        end
    end)
    if okPts then curvaAviso = c end
    return curvaAviso
end

local AZUL = { 0.40, 0.65, 1.00 }

local function criarAviso()
    if aviso or not quadro then return aviso end
    local ok, f = pcall(CreateFrame, "Frame", "MagoGuiaMana", quadro)
    if not ok or not f then return nil end
    aviso = f
    f:SetWidth(LARGURA)
    f:SetHeight(30)
    f:SetPoint("TOP", quadro, "BOTTOM", 0, -4)

    local fundo = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    fundo:SetAllPoints(f)
    degrade(fundo, { 0.07, 0.12, 0.22, 0.94 }, { 0.03, 0.05, 0.10, 0.94 })
    moldura(f, AZUL[1], AZUL[2], AZUL[3], 0.7)

    -- Faixa azul na esquerda, como um marcador.
    local faixa = f:CreateTexture(nil, "ARTWORK")
    cor(faixa, AZUL[1], AZUL[2], AZUL[3], 0.9)
    faixa:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    faixa:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
    faixa:SetWidth(3)

    local ic = f:CreateTexture(nil, "ARTWORK")
    ic:SetSize(18, 18)
    ic:SetPoint("LEFT", f, "LEFT", MARGEM, 0)
    ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local t
    if C_Item and C_Item.GetItemIconByID then
        local okI, r = pcall(C_Item.GetItemIconByID, 5350)
        if okI then t = r end
    end
    ic:SetTexture(t or (I .. "INV_Drink_06"))

    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", ic, "RIGHT", 8, 0)
    fs:SetPoint("RIGHT", f, "RIGHT", -MARGEM, 0)
    fs:SetJustifyH("LEFT")
    fs:SetText("|cff8cc4ffSua mana está baixa.|r Beba água antes da próxima luta.")
    f:SetAlpha(0)
    return f
end

-- Chamada fora de combate (e no fim do combate). Em combate o aviso fica escondido.
function J.AtualizarMana(emCombate)
    if not quadro then return end
    local f = criarAviso()
    if not f then J.manaMetodo = "sem quadro"; return end
    if emCombate or not quadro:IsShown() or (ns.Ligado and not ns.Ligado("guia_cuidados")) then
        f:Hide()
        return
    end
    -- Primeiro tenta o valor legivel (se um dia o jogo liberar).
    local pct = ns.Det and ns.Det.ultimaManaLegivel
    if type(pct) == "number" then
        f:SetAlpha(pct < ((D and D.manaBaixa) or 0.40) and 1 or 0)
        f:Show()
        J.manaMetodo = "valor legível"
        return
    end
    local curva = criarCurvaAviso()
    if not curva or type(UnitPowerPercent) ~= "function" then
        f:Hide()
        J.manaMetodo = "sem curva ou sem UnitPowerPercent"
        return
    end
    local okP, alfa = pcall(UnitPowerPercent, "player", 0, false, curva)
    if not okP or alfa == nil then
        f:Hide()
        J.manaMetodo = "UnitPowerPercent falhou: " .. tostring(alfa)
        return
    end
    local okA, erro = pcall(f.SetAlpha, f, alfa)
    if okA then
        f:Show()
        J.manaMetodo = "curva secreta na transparência"
    else
        f:Hide()
        J.manaMetodo = "SetAlpha recusou: " .. tostring(erro)
    end
end

------------------------------------------------------------------------
-- Janela de copia do diagnostico (o chat do jogo nao deixa copiar texto).
------------------------------------------------------------------------
-- Janela de relatorio (Fiscal e afins): mesmo visual das outras, fecha no X ou com Esc.
local relatorio
function J.MostrarRelatorio(titulo, linhas)
    local ok = pcall(function()
        if not relatorio then
            local f = CreateFrame("Frame", "GuiaForeverRelatorio", UIParent)
            f:SetWidth(460)
            f:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
            f:SetFrameStrata("DIALOG")
            f:SetClampedToScreen(true)
            f:SetMovable(true)
            f:EnableMouse(true)
            f:RegisterForDrag("LeftButton")
            f:SetScript("OnDragStart", function(self) self:StartMoving() end)
            f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
            local fundo = f:CreateTexture(nil, "BACKGROUND", nil, 1)
            fundo:SetAllPoints()
            degrade(fundo, FUNDO_CIMA, FUNDO_BAIXO)
            moldura(f, 1, 0.78, 0.25, 1)
            local brilho = f:CreateTexture(nil, "BACKGROUND", nil, 2)
            brilho:SetPoint("TOPLEFT", 1, -1); brilho:SetPoint("TOPRIGHT", -1, -1); brilho:SetHeight(34)
            cor(brilho, 1, 0.78, 0.25, 0.10)
            f.titulo = texto(f, "GameFontNormal", nil, 1, 0.78, 0.25)
            f.titulo:SetPoint("TOPLEFT", 12, -10)
            local fechar = CreateFrame("Button", nil, f, "UIPanelCloseButton")
            fechar:SetSize(22, 22); fechar:SetPoint("TOPRIGHT", -3, -3)
            fechar:SetScript("OnClick", function() f:Hide() end)
            f.corpo = texto(f, "GameFontHighlightSmall", 436)
            f.corpo:SetPoint("TOPLEFT", 12, -40)
            if f.corpo.SetSpacing then f.corpo:SetSpacing(3) end
            if UISpecialFrames then table.insert(UISpecialFrames, "GuiaForeverRelatorio") end
            relatorio = f
        end
        relatorio.titulo:SetText(titulo or "")
        relatorio.corpo:SetText(table.concat(linhas or {}, "\n"))
        relatorio:SetHeight(altura(relatorio.corpo) + 56)
        relatorio:Show()
    end)
    return ok
end

local copia, caixa

function J.MostrarCopia(texto)
    local ok = pcall(function()
        if not copia then
            local modelo = (type(BackdropTemplateMixin) == "table") and "BackdropTemplate" or nil
            copia = CreateFrame("Frame", "MagoGuiaCopia", UIParent, modelo)
            copia:SetWidth(520)
            copia:SetHeight(360)
            copia:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
            copia:SetFrameStrata("DIALOG")
            J.FecharNoEsc("MagoGuiaCopia")
            copia:EnableMouse(true)
            if type(copia.SetBackdrop) == "function" then
                copia:SetBackdrop({
                    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
                    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                    tile = true, tileSize = 16, edgeSize = 14,
                    insets = { left = 3, right = 3, top = 3, bottom = 3 },
                })
                copia:SetBackdropColor(0.04, 0.04, 0.07, 0.96)
                copia:SetBackdropBorderColor(0.85, 0.68, 0.25, 1)
            end
            local cab = copia:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            cab:SetPoint("TOPLEFT", copia, "TOPLEFT", 12, -10)
            cab:SetText("Diagnóstico: aperte Ctrl+C para copiar e Esc para fechar")

            local rolagem = CreateFrame("ScrollFrame", "MagoGuiaCopiaRolagem", copia, "UIPanelScrollFrameTemplate")
            rolagem:SetPoint("TOPLEFT", copia, "TOPLEFT", 12, -32)
            rolagem:SetPoint("BOTTOMRIGHT", copia, "BOTTOMRIGHT", -32, 12)

            caixa = CreateFrame("EditBox", "MagoGuiaCopiaTexto", rolagem)
            caixa:SetMultiLine(true)
            caixa:SetAutoFocus(false)
            caixa:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
            caixa:SetWidth(460)
            caixa:SetScript("OnEscapePressed", function(self)
                self:ClearFocus()
                copia:Hide()
            end)
            rolagem:SetScrollChild(caixa)

            local okBotao, fechar = pcall(CreateFrame, "Button", nil, copia, "UIPanelCloseButton")
            if okBotao and fechar then
                fechar:SetPoint("TOPRIGHT", copia, "TOPRIGHT", 0, 0)
                fechar:SetScript("OnClick", function() copia:Hide() end)
            end
        end
        caixa:SetText(texto)
        copia:Show()
        caixa:SetFocus()
        caixa:HighlightText()
    end)
    return ok
end
