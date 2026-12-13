-- Guia Forever: opcoes. Cada funcionalidade liga e desliga numa caixinha.
-- Abre com /guia opcoes ou em Esc > Opcoes > AddOns > Guia Forever.
local ADDON, ns = ...

local O = {}
ns.Opcoes = O

-- Ordem e textos das funcionalidades. "mago" = so faz sentido para Mago.
O.FUNCOES = {
    { chave = "guia", nome = "Guia da classe",
      texto = "Caixinha que diz o que fazer agora: talentos, instrutor, montaria e o que vender. Detecta a sua classe sozinho." },
    { chave = "dicas_itens", nome = "Dicas nos itens",
      texto = "Ao passar o mouse num item: vender, leiloar, desencantar ou guardar, com a janelinha colorida." },
    { chave = "vender", nome = "Venda rápida no NPC",
      texto = "Botão na janela do NPC que vende, com um clique, o que não serve." },
    { chave = "mercado", nome = "Mercado",
      texto = "Painel com o que vender, o que fabricar em cada profissão e o que guardar. Abre com /guia mercado." },
    { chave = "leilao", nome = "Venda básica no Leilão",
      texto = "Abre o Mercado junto com o Leilão e anuncia um item com um clique, logo abaixo do menor preço." },
    { chave = "recordes", nome = "Alta no Leilão",
      texto = "Avisa no meio da tela quando um material que você tem (bolsa, banco ou outros personagens) entra em alta." },
}

function ns.Ligado(chave)
    local f = MagoGuiaDB and MagoGuiaDB.funcoes
    if f and f[chave] ~= nil then return f[chave] end
    return true
end

local function definir(chave, valor)
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.funcoes = MagoGuiaDB.funcoes or {}
    MagoGuiaDB.funcoes[chave] = valor and true or false
end

------------------------------------------------------------------------
-- Janela de opcoes
------------------------------------------------------------------------
local LARGURA = 420
local janela, marcas, aviso, botaoRecarregar
local mudou = false

local function caixa(pai, E)
    local b = CreateFrame("Button", nil, pai)
    b:SetSize(LARGURA - 24, 46)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    E.cor(hl, 1, 0.85, 0.4, 0.06)
    b.quadro = b:CreateTexture(nil, "ARTWORK")
    b.quadro:SetSize(18, 18)
    b.quadro:SetPoint("TOPLEFT", 4, -6)
    E.cor(b.quadro, 1, 1, 1, 0.06)
    b.borda = CreateFrame("Frame", nil, b)
    b.borda:SetAllPoints(b.quadro)
    E.moldura(b.borda, E.OURO[1], E.OURO[2], E.OURO[3], 0.8)
    b.marca = b:CreateTexture(nil, "OVERLAY")
    b.marca:SetSize(10, 10)
    b.marca:SetPoint("CENTER", b.quadro, "CENTER")
    E.cor(b.marca, E.OURO[1], E.OURO[2], E.OURO[3], 1)
    b.nome = E.texto(b, "GameFontHighlight", LARGURA - 70)
    b.nome:SetPoint("TOPLEFT", b.quadro, "TOPRIGHT", 10, 1)
    b.texto = E.texto(b, "GameFontDisableSmall", LARGURA - 70)
    b.texto:SetPoint("TOPLEFT", b.nome, "BOTTOMLEFT", 0, -3)
    return b
end

local function pintar(b, ligado, bloqueado)
    b.marca:SetShown(ligado)
    if bloqueado then
        b.nome:SetTextColor(0.5, 0.5, 0.55)
    elseif ligado then
        b.nome:SetTextColor(1, 0.82, 0.35)
    else
        b.nome:SetTextColor(0.8, 0.8, 0.85)
    end
end

local function criar()
    local E = ns.Janela and ns.Janela.estilo
    if not E then return end
    janela = CreateFrame("Frame", "MagoGuiaOpcoes", UIParent)
    janela:SetWidth(LARGURA)
    janela:SetPoint("CENTER")
    janela:SetFrameStrata("DIALOG")
    janela:SetClampedToScreen(true)
    janela:SetMovable(true)
    janela:EnableMouse(true)
    janela:RegisterForDrag("LeftButton")
    janela:SetScript("OnDragStart", function(self) self:StartMoving() end)
    janela:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    janela:Hide()
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "MagoGuiaOpcoes") end
    local fundo = janela:CreateTexture(nil, "BACKGROUND", nil, 1)
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    E.moldura(janela, E.OURO[1], E.OURO[2], E.OURO[3], 0.9)

    local titulo = E.texto(janela, "GameFontNormal", nil, E.OURO[1], E.OURO[2], E.OURO[3])
    titulo:SetPoint("TOPLEFT", 12, -10)
    titulo:SetText("GUIA FOREVER  ·  FUNCIONALIDADES")
    local sub = E.texto(janela, "GameFontDisableSmall", LARGURA - 24)
    sub:SetPoint("TOPLEFT", 12, -28)
    sub:SetText("Marque o que você quer usar. As mudanças valem depois de recarregar.")
    local fechar = CreateFrame("Button", nil, janela, "UIPanelCloseButton")
    fechar:SetSize(22, 22)
    fechar:SetPoint("TOPRIGHT", -3, -3)
    fechar:SetScript("OnClick", function() janela:Hide() end)

    local ehMago = select(2, UnitClass("player")) == "MAGE"
    marcas = {}
    local y = -48
    for _, f in ipairs(O.FUNCOES) do
        local b = caixa(janela, E)
        b:SetPoint("TOPLEFT", 12, y)
        local bloqueado = f.mago and not ehMago
        b.nome:SetText(f.nome .. (bloqueado and "  |cff9a9aa2(só para Mago)|r" or ""))
        b.texto:SetText(f.texto)
        b:SetScript("OnClick", function(self)
            if bloqueado then return end
            local novo = not ns.Ligado(f.chave)
            definir(f.chave, novo)
            pintar(self, novo, false)
            mudou = true
            aviso:Show(); botaoRecarregar:Show()
        end)
        pintar(b, ns.Ligado(f.chave) and not bloqueado, bloqueado)
        marcas[#marcas + 1] = b
        local okH, h = pcall(b.texto.GetStringHeight, b.texto)
        local alt = 26 + ((okH and h) or 12) + 8
        b:SetHeight(alt)
        y = y - alt - 2
    end

    aviso = E.texto(janela, "GameFontHighlightSmall", LARGURA - 24, 1, 0.82, 0.35)
    aviso:SetPoint("TOPLEFT", 12, y - 6)
    aviso:SetText("Mudou alguma coisa. Recarregue para aplicar.")
    aviso:Hide()
    botaoRecarregar = CreateFrame("Button", nil, janela, "UIPanelButtonTemplate")
    botaoRecarregar:SetSize(160, 24)
    botaoRecarregar:SetPoint("TOPRIGHT", -12, y - 2)
    botaoRecarregar:SetText("Recarregar agora")
    botaoRecarregar:SetScript("OnClick", function() if ReloadUI then ReloadUI() end end)
    botaoRecarregar:Hide()
    janela:SetHeight(-y + 40)
end

function O.Abrir()
    if not janela then criar() end
    if janela then janela:Show() end
end

function O.Alternar()
    if janela and janela:IsShown() then janela:Hide() else O.Abrir() end
end

-- Entrada em Esc > Opcoes > AddOns: um botao que abre a nossa janela.
local function registrarNoJogo()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local painel = CreateFrame("Frame")
    local t = painel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 16, -16)
    t:SetText("Guia Forever")
    local d = painel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8)
    d:SetText("Escolha quais funcionalidades usar.")
    local b = CreateFrame("Button", nil, painel, "UIPanelButtonTemplate")
    b:SetSize(220, 26)
    b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -12)
    b:SetText("Abrir as funcionalidades")
    b:SetScript("OnClick", function()
        if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then pcall(HideUIPanel, SettingsPanel) end
        O.Abrir()
    end)
    local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, painel, "Guia Forever")
    if ok and cat then pcall(Settings.RegisterAddOnCategory, cat) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() pcall(registrarNoJogo) end)
