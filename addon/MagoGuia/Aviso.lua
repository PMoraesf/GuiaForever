-- MagoGuia virou Guia Forever.
-- Quem ainda tem o MagoGuia antigo recebe so este aviso pelo atualizador velho:
-- ele mostra como instalar o Guia Forever (que se atualiza sozinho).
local LINK = "https://github.com/PMoraesf/GuiaForever/releases/latest/download/Instalar.Guia.Forever.exe"

local function carregado(nome)
    if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(nome) end
    return IsAddOnLoaded and IsAddOnLoaded(nome)
end

local function avisar()
    -- Quem ja tem o Guia Forever nao precisa do aviso.
    if carregado("GuiaForever") then return end
    local f = DEFAULT_CHAT_FRAME
    f:AddMessage("|cffd9b26a[MagoGuia]|r O MagoGuia agora se chama |cffd9b26aGuia Forever|r e esta versão parou de atualizar.")
    f:AddMessage("|cffd9b26a[MagoGuia]|r Feche o jogo, baixe e rode o instalador novo (copie o link da janela). Suas opções continuam.")
    if StaticPopupDialogs and StaticPopup_Show then
        StaticPopupDialogs["MAGOGUIA_VIROU_GUIAFOREVER"] = {
            text = "O MagoGuia agora se chama Guia Forever.\n\nEsta versão parou de atualizar. Feche o jogo e rode o instalador novo.\nCopie o link abaixo (Ctrl+C) e cole no navegador:",
            button1 = OKAY or "OK",
            hasEditBox = true,
            editBoxWidth = 360,
            OnShow = function(self)
                local caixa = self.editBox or self.EditBox
                if caixa then caixa:SetText(LINK); caixa:HighlightText(); caixa:SetFocus() end
            end,
            EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
            timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
        }
        StaticPopup_Show("MAGOGUIA_VIROU_GUIAFOREVER")
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    if C_Timer then C_Timer.After(8, avisar) else avisar() end
end)

if not carregado("GuiaForever") then
    SLASH_MAGOGUIAAVISO1 = "/mago"
    SLASH_MAGOGUIAAVISO2 = "/magoguia"
    SLASH_MAGOGUIAAVISO3 = "/guia"
    SlashCmdList.MAGOGUIAAVISO = avisar
end
