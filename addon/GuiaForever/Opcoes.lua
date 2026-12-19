-- Guia Forever: opcoes. Cada grupo tem uma caixinha mestre e, dentro, uma caixinha para cada coisa.
-- Abre pela engrenagem (caixinha, botaozinho, Mercado), com /guia opcoes ou em Esc > Opcoes > AddOns.
-- Quase tudo muda na hora, sem recarregar.
local ADDON, ns = ...

local O = {}
ns.Opcoes = O

------------------------------------------------------------------------
-- O que da para ligar e desligar.
-- "mago": so existe para Mago (por enquanto). "tambem": so funciona se esta outra chave estiver ligada.
------------------------------------------------------------------------
O.GRUPOS = {
    { chave = "guia", nome = "Guia da classe", texto = "A caixinha na tela que diz o que fazer agora.", coluna = 1, itens = {
        { chave = "guia_talentos", nome = "Talentos", dica = "Avisa onde colocar cada ponto de talento." },
        { chave = "guia_instrutor", nome = "Instrutor", dica = "Avisa quando há habilidade nova para aprender." },
        { chave = "guia_montaria", nome = "Montaria", dica = "Avisa quando dá para comprar a montaria e quanto ouro falta." },
        { chave = "guia_profissoes", nome = "Profissões", dica = "Sugere profissões e o que fabricar para subir." },
        { chave = "guia_equipar", nome = "Equipamento", dica = "Avisa quando um item da bolsa é melhor que o seu, pelos atributos da sua classe." },
        { chave = "vale_mais", nome = "Vender em vez de vestir", dica = "Quando uma peça melhor que a sua rende no Leilão metade do seu ouro ou mais, avisa para vender antes que você vista. Depois de vestir, não dá mais para vender." },
        { chave = "guia_comprar", nome = "Comprar no comerciante", dica = "Avisa quando o comerciante aberto vende uma peça melhor que a sua, e marca com um anel verde. Só sugere o que custa até um quarto do seu ouro." },
        { chave = "fabricacao", nome = "Fabricação de Itens", dica = "Na janela da profissão, marca com uma seta verde as receitas que fazem algo melhor do que você está usando." },
        { chave = "guia_cuidados", nome = "Mana, comida e proteções", dica = "Avisa mana baixa, falta de comida e bebida e proteções da sua classe desligadas." },
        { chave = "guia_vendas", nome = "Lembretes de venda", dica = "Lembra de vender quando a bolsa enche ou o Leilão abre." },
    } },
    { chave = "dicas", nome = "Dicas nos itens", texto = "O que fazer com cada item, ao passar o mouse.", coluna = 1, itens = {
        { chave = "dicas_itens", nome = "Dica ao passar o mouse", dica = "O que fazer com o item: vestir, guardar, vender, leiloar ou desencantar. Nas roupas, diz se o seu é melhor." },
        { chave = "dica_borda", nome = "Borda colorida", dica = "Pinta a borda da dica com a cor da decisão." },
        { chave = "dica_onde", nome = "Onde está meu item", dica = "Na dica do item: quantos você tem na bolsa, no banco e nos outros personagens." },
        { chave = "recompensa", nome = "Recompensa de missão", dica = "Na janela da missão, marca com um anel verde a recompensa que você deve escolher, e diz por quê." },
        { chave = "disputa", nome = "Ajuda na disputa de item", dica = "Na janela de disputa do grupo: para quem o item serve mais (Necessidade, Ganância ou passar)." },
        { chave = "pedir_amigo", nome = "Pedir a um amigo", dica = "Quando alguém do grupo pega uma peça melhor que a sua e não vai usar, o Guia sugere pedir. Ele nunca manda mensagem por você." },
    } },
    { chave = "inventario", nome = "Mexer nos meus itens", texto = "Desligado, o Guia nunca vende nem anuncia nada.", coluna = 1, itens = {
        { chave = "vender", nome = "Botão de moedas no NPC", dica = "Na janela do NPC, um botão vende com um clique o que não serve." },
        { chave = "comprar_lote", nome = "Comprar em lote no NPC", dica = "Shift + clique num item do NPC: embaixo da janelinha do jogo aparece quanto quiser comprar (mais de uma pilha), o total, quanto cabe na bolsa e o lucro se for da Revenda. Um botão compra tudo. Só compra quando você clica." },
        { chave = "venda_auto", nome = "Vender lixo sozinho no NPC", dica = "Ao abrir um NPC, vende sozinho os itens cinza e os que você marcou como lixo." },
        { chave = "lixo_alt", nome = "Alt + clique marca lixo", dica = "Alt + clique num item da bolsa marca como lixo (X vermelho no ícone). De novo, desmarca. Depois de vendido, a marca sai sozinha." },
        { chave = "aparencias", nome = "Guardar aparências novas", dica = "Item com aparência que falta na sua coleção não é vendido sozinho. Vista uma vez para ela ficar salva, e depois venda se quiser." },
        { chave = "venda_auto_guia", nome = "Vender sozinho o resto também", padrao = false, tambem = "venda_auto",
          dica = "Vende sozinho também o que o Guia manda vender no NPC. Começa desligado, por segurança." },
        { chave = "material_velho", nome = "Vender material que não sobe mais", padrao = false, dica = "Material da sua profissão que não dá mais ponto em nenhuma receita (nem nas que você ainda vai aprender) deixa de ser guardado: o Guia mostra onde vender." },
        { chave = "usados", nome = "Guardar o que você usa muito", dica = "O Guia conta as poções, comidas e pergaminhos que você usa. Os que você usa com frequência ficam marcados para guardar e nunca são vendidos." },
        { chave = "organizar_auto", nome = "Organizar a bolsa ao abrir", padrao = false,
          dica = "Ao abrir a bolsa, ela se organiza sozinha (o mesmo botão de organizar do jogo). Não organiza no NPC, banco, Leilão, correio ou em combate." },
    } },
    { chave = "dinheiro", nome = "Leilão e dinheiro", texto = "Preços, Mercado e venda no Leilão.", coluna = 2, itens = {
        { chave = "mercado", nome = "Mercado", dica = "Painel com o que vender, o que fabricar e o que guardar. Abre com /guia mercado." },
        { chave = "mercado_auto", nome = "Abrir o Mercado com o Leilão", tambem = "mercado", dica = "O Mercado abre sozinho ao lado do Leilão." },
        { chave = "leilao", nome = "Anunciar com um clique", tambem = { "inventario", "mercado" }, dica = "Clicar num item do Mercado anuncia logo abaixo do menor preço." },
        { chave = "precos_grupo", nome = "Trocar preços com o grupo", dica = "Quando você ou um amigo do grupo com o Guia abre o Leilão, os preços vistos vão para todos. Cada um fica com o mais novo." },
        { chave = "precos_todos", nome = "Trocar preços com todos do Guia", dica = "Um canal escondido junta todo mundo do seu reino que tem o Guia, mesmo fora do grupo. Quem abre o Leilão manda os preços para todos. Quem entra no jogo recebe os mais novos." },
        { chave = "compra_aviso", nome = "Barato ou caro na compra", dica = "Na tela de compra do Leilão, diz se o preço está abaixo ou acima do normal dos últimos dias. Em receitas e equipamentos, mostra o menor e o maior preço já vistos." },
        { chave = "anuncios", nome = "Meus anúncios", tambem = "mercado", dica = "Acompanha o que você anunciou e avisa quando alguém anuncia o mesmo item mais barato. Também anota o que voltou sem vender." },
        { chave = "banco", nome = "Guarde no banco", dica = "Diz para guardar quando o preço está baixo num item que vende bem." },
        { chave = "fiscal", nome = "Fiscal das vendas", dica = "Anota o que o Guia vende no NPC e depois compara com o Leilão: mostra se a decisão compensou. Veja com /guia fiscal." },
    } },
    { chave = "avisos", nome = "Avisos", texto = "O que aparece no alto da tela.", coluna = 2, itens = {
        { chave = "aviso_item", nome = "Aviso de item melhor", dica = "Pegou algo melhor que o seu, ou subiu de nível e já pode usar: o Guia avisa na tela e marca o item na bolsa com um anel verde." },
        { chave = "aviso_item_som", nome = "Som do aviso de item", tambem = "aviso_item", dica = "Toca um som junto com o aviso de item melhor." },
        { chave = "alta_aviso", nome = "Aviso de material em alta", dica = "Um material seu subiu de preço. Aparece ao entrar, no /reload ou ao abrir o Leilão." },
        { chave = "alta_som", nome = "Som do aviso de alta", tambem = "alta_aviso", dica = "Toca um som junto com o aviso de material em alta." },
        { chave = "alta_queda", nome = "Avisar quando cair", tambem = "alta_aviso", dica = "Um material seu que estava em alta caiu 10% ou saiu da alta: o Guia avisa, para você vender antes de cair mais." },
        { chave = "alta_painel", nome = "Painel Em alta na esquerda", dica = "Lista os seus materiais em alta, com quanto rendem." },
        { chave = "acoes", nome = "Mercado de Ações", padrao = false,
          dica = "Mostra o que está barato agora no Leilão, só entre itens que vendem rápido e cabem no seu dinheiro: quanto comprar, por quanto anunciar e quanto sobra. Comprou, ele lembra você de anunciar pelo preço certo. Veja na barra de ouro da caixinha." },
    } },
    { chave = "caminhos", nome = "Missões", texto = "Para achar o caminho sem se perder.", coluna = 2, itens = {
        { chave = "estrada", nome = "Guia Estrada", dica = "Desenha no minimapa e no mapa um risco, pela estrada, até a missão que você está seguindo. Também leva até a exclamação roxa em que você clicar." },
        { chave = "quente_frio", nome = "Luz quente e frio", dica = "Perto do objetivo da missão que você está seguindo, o quadradinho da caixinha acende e aparece um aviso grande acima do personagem com a distância: azul ainda longe, depois amarelo, laranja e vermelho quando você está em cima." },
        { chave = "exclamacao", nome = "Exclamação roxa no mapa", dica = "No mapa da zona, mostra onde há missão do seu nível que você ainda não pegou. Passe o mouse para ver qual é; clique para ver o caminho." },
        { chave = "npcs_mapa", nome = "Treinadores no mapa", dica = "Um botão no canto do mapa: você escolhe a profissão ou a classe, e o mapa mostra quem ensina e quem vende o material. Clique na pessoa para ver o caminho." },
        { chave = "mapa_roda", nome = "Mapa inteiro no scroll", dica = "O zoom do mapa desliza com o scroll do mouse. Para trás, sai da zona para o continente e o mundo. Para a frente, entra na zona embaixo do mouse. Em combate, só o zoom." },
    } },
    { chave = "combate", nome = "Na luta", texto = "O que aparece enquanto você luta.", coluna = 2, itens = {
        { chave = "medidor", nome = "Medidor de dano", dica = "Uma barra fina por pessoa: o dano total e, entre parênteses, o dano por segundo. Arraste para onde quiser." },
        { chave = "medidor_parte", nome = "Barra do chefe repartida", tambem = "medidor", dica = "Cada um ocupa a parte do dano que fez: tirou 20%, enche 20% da barra. Todas somadas dão uma barra inteira. Desligado, quem bateu mais fica com a barra cheia." },
        { chave = "medidor_some", nome = "Sumir depois da luta", padrao = false, tambem = "medidor", dica = "O medidor some 15 segundos depois que a luta acaba. Desligado, ele fica na tela com a última luta." },
    } },
}

-- Cada dica da caixinha pertence a uma (ou mais) chaves acima.
O.REC = {
    talento = { "guia_talentos" },
    instrutor_novas = { "guia_instrutor" }, instrutor_graus = { "guia_instrutor" }, instrutor_passar = { "guia_instrutor" },
    portais = { "guia_instrutor" }, prox_instrutor = { "guia_instrutor" }, barra = { "guia_instrutor" },
    montaria = { "guia_montaria" }, meta_montaria = { "guia_montaria" },
    alfaiataria = { "guia_profissoes" }, encantamento = { "guia_profissoes" }, socorros = { "guia_profissoes" },
    culinaria = { "guia_profissoes" }, fabricar = { "guia_profissoes" }, subir_prof = { "guia_profissoes" }, grau_prof = { "guia_profissoes" },
    pedir = { "pedir_amigo" }, comprar = { "guia_comprar" }, equipar = { "guia_equipar" }, roupa = { "guia_equipar" }, bolsa = { "guia_equipar" },
    mana = { "guia_cuidados" }, armadura = { "guia_cuidados" }, intelecto = { "guia_cuidados" }, varinha = { "guia_cuidados" },
    agua = { "guia_cuidados" }, comida = { "guia_cuidados" }, protecao = { "guia_cuidados" }, protecao2 = { "guia_cuidados" },
    vender = { "guia_vendas", "vender" }, leilao = { "guia_vendas", "mercado" }, desencantar = { "guia_vendas" },
    sem_precos = { "guia_vendas" },
}

local GRUPO_DE, ITEM = {}, {}
for _, g in ipairs(O.GRUPOS) do
    for _, it in ipairs(g.itens) do GRUPO_DE[it.chave] = g.chave; ITEM[it.chave] = it end
end

local function funcoes()
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.funcoes = MagoGuiaDB.funcoes or {}
    local f = MagoGuiaDB.funcoes
    -- Versao antiga tinha uma caixinha so para o aviso e o painel de alta.
    -- Migracao das 6 caixinhas antigas, uma vez so.
    if not MagoGuiaDB.funcoesVer then
        MagoGuiaDB.funcoesVer = 2
        if f.recordes == false then f.alta_aviso = false; f.alta_painel = false end
        -- "Venda basica no Leilao" antigo tambem abria o Mercado junto com o Leilao.
        if f.leilao == false then f.mercado_auto = false end
        f.recordes = nil
    end
    -- 1.7: quem desligou o botao de vender nao quer venda nenhuma, nem sozinha.
    if (MagoGuiaDB.funcoesVer or 0) < 3 then
        MagoGuiaDB.funcoesVer = 3
        if f.vender == false and f.venda_auto == nil then f.venda_auto = false end
    end
    return f
end

local function valor(chave)
    local v = funcoes()[chave]
    if v == nil then
        local it = ITEM[chave]
        if it and it.padrao ~= nil then return it.padrao end
        return true
    end
    return v
end

-- Ligado de verdade: a propria caixinha, a do grupo e a que ela precisa ("tambem").
function ns.Ligado(chave)
    local g = GRUPO_DE[chave]
    if g and not valor(g) then return false end
    local it = ITEM[chave]
    if it and it.tambem then
        for _, dep in ipairs(type(it.tambem) == "table" and it.tambem or { it.tambem }) do
            if not ns.Ligado(dep) then return false end
        end
    end
    return valor(chave)
end

-- Primeira dependencia desligada (para explicar na dica da opcao).
local function dependenciaDesligada(it)
    if not it.tambem then return nil end
    for _, dep in ipairs(type(it.tambem) == "table" and it.tambem or { it.tambem }) do
        if not ns.Ligado(dep) then return dep end
    end
    return nil
end

function O.RecPermitida(chave)
    local precisa = O.REC[chave]
    if not precisa then return true end
    for _, k in ipairs(precisa) do
        if not ns.Ligado(k) then return false end
    end
    return true
end

local function definir(chave, v)
    funcoes()[chave] = v and true or false
end

function O.Todas(v)
    for _, g in ipairs(O.GRUPOS) do
        definir(g.chave, v)
        for _, it in ipairs(g.itens) do definir(it.chave, v) end
    end
end

function O.Padrao()
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.funcoes = {}
end

-- "Só o guia da classe": a caixinha ligada, todo o resto desligado.
function O.SoGuia()
    O.Todas(false)
    definir("guia", true)
    for _, it in ipairs(O.GRUPOS[1].itens) do definir(it.chave, it.chave ~= "guia_vendas") end
end

------------------------------------------------------------------------
-- Aplicar na hora
------------------------------------------------------------------------
local guiaIniciado = function() return ns.ativo or ns.guiaGeral end

function O.PrecisaRecarregar()
    return ns.Ligado("guia") and not guiaIniciado()
end

local avisouRecarregar = false
function O.Aplicar()
    if O.PrecisaRecarregar() and not avisouRecarregar and DEFAULT_CHAT_FRAME then
        avisouRecarregar = true
        DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Guia Forever|r: digite /reload para a caixinha aparecer.")
    end
    if ns.Recordes and ns.Recordes.EsconderAviso and not ns.Ligado("alta_aviso") then pcall(ns.Recordes.EsconderAviso) end
    if ns.Itens and ns.Itens.vigia and ns.Janela and ns.Janela.FecharAviso and not ns.Ligado("aviso_item") then
        for chave in pairs(ns.Itens.vigia.avisado) do pcall(ns.Janela.FecharAviso, "item:" .. chave) end
    end
    if ns.Janela and ns.Janela.AplicarLigado then pcall(ns.Janela.AplicarLigado, ns.Ligado("guia")) end
    if ns.ativo and ns.Pedir then pcall(ns.Pedir, "tudo", 0.1) end
    if ns.guiaGeral and ns.GuiaClasse then pcall(ns.GuiaClasse.Pedir, 0.1) end
    if ns.Itens then
        if ns.Ligado("vender") then
            if ns.Itens.ComercianteAberto and ns.Itens.ComercianteAberto() then pcall(ns.Itens.MostrarBotao) end
        elseif ns.Itens.EsconderBotao then
            pcall(ns.Itens.EsconderBotao)
        end
    end
    if ns.Leilao then
        if not ns.Ligado("mercado") then pcall(ns.Leilao.Fechar) else pcall(ns.Leilao.Atualizar) end
    end
    if ns.Recordes and ns.Recordes.Esconder and not ns.Ligado("alta_painel") then pcall(ns.Recordes.Esconder) end
    if ns.Dano then pcall(ns.Dano.Aplicar) end
    if ns.Itens and ns.Itens.PedirPintura then pcall(ns.Itens.PedirPintura) end
    if ns.Itens and ns.Itens.PintarLoja and MerchantFrame and MerchantFrame:IsShown() then pcall(ns.Itens.PintarLoja) end
    if ns.Itens and ns.Itens.PintarRecompensa and QuestFrame and QuestFrame:IsShown() then pcall(ns.Itens.PintarRecompensa) end
end

------------------------------------------------------------------------
-- Engrenagem (usada na caixinha, no botaozinho e no Mercado)
------------------------------------------------------------------------
-- Desenho da engrenagem: o primeiro que existir no jogo (o Forever pode nao ter todos).
local ATLAS_ENGRENAGEM = { "QuestLog-icon-setting", "GM-icon-settings", "mechagon-projects" }
local ICONE_RESERVA = "Interface\\Icons\\INV_Misc_Gear_01"
local DOURADO = { 1, 0.80, 0.30 }
local OURO_X = { 1, 0.82, 0.10 }   -- o dourado do X das janelas do jogo

local function desenharEngrenagem(t)
    if C_Texture and type(C_Texture.GetAtlasInfo) == "function" and t.SetAtlas then
        for _, nome in ipairs(ATLAS_ENGRENAGEM) do
            local ok, info = pcall(C_Texture.GetAtlasInfo, nome)
            if ok and info then
                t:SetAtlas(nome)
                if t.SetDesaturated then t:SetDesaturated(true) end
                O.engrenagemFonte = nome
                return
            end
        end
    end
    t:SetTexture(ICONE_RESERVA)
    t:SetTexCoord(0.1, 0.9, 0.1, 0.9)
    if t.SetDesaturated then t:SetDesaturated(true) end
    O.engrenagemFonte = "ícone reserva"
end

local function dicaEngrenagem(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine("Opções do Guia")
    GameTooltip:AddLine("Escolha o que o Guia faz.", 1, 1, 1)
    GameTooltip:Show()
end

-- estilo "painel": engrenagem dourada solta, ao lado do X do jogo (Mercado, janelas grandes).
-- sem estilo: so a engrenagem, discreta (caixinha, que usa um X simples).
function O.BotaoEngrenagem(pai, tamanho, estilo)
    local b = CreateFrame("Button", nil, pai)
    local tam = tamanho or 14
    b:SetSize(tam, tam)
    local g = b:CreateTexture(nil, "OVERLAY", nil, 1)
    desenharEngrenagem(g)
    -- O desenho do jogo e cinza: tingido fica apagado. Uma copia somada por cima acende o dourado.
    local acende = b:CreateTexture(nil, "OVERLAY", nil, 2)
    desenharEngrenagem(acende)
    if acende.SetBlendMode then acende:SetBlendMode("ADD") end
    acende:SetAllPoints(g)
    acende:SetVertexColor(0.55, 0.42, 0.0)
    if estilo == "painel" then
        -- So a engrenagem, solta, no mesmo dourado do X do jogo.
        g:SetPoint("TOPLEFT", 1, -1)
        g:SetPoint("BOTTOMRIGHT", -1, 1)
        g:SetVertexColor(OURO_X[1], OURO_X[2], OURO_X[3])
        b:SetScript("OnMouseDown", function() g:ClearAllPoints(); g:SetPoint("TOPLEFT", 2, -2); g:SetPoint("BOTTOMRIGHT", 0, 0) end)
        b:SetScript("OnMouseUp", function() g:ClearAllPoints(); g:SetPoint("TOPLEFT", 1, -1); g:SetPoint("BOTTOMRIGHT", -1, 1) end)
        b:SetScript("OnEnter", function(self) acende:SetVertexColor(0.9, 0.8, 0.35); dicaEngrenagem(self) end)
        b:SetScript("OnLeave", function()
            acende:SetVertexColor(0.55, 0.42, 0.0)
            if GameTooltip then GameTooltip:Hide() end
        end)
    else
        g:SetAllPoints()
        g:SetVertexColor(0.70, 0.62, 0.42)
        b:SetScript("OnEnter", function(self) g:SetVertexColor(DOURADO[1], DOURADO[2], DOURADO[3]); dicaEngrenagem(self) end)
        b:SetScript("OnLeave", function()
            g:SetVertexColor(0.70, 0.62, 0.42)
            if GameTooltip then GameTooltip:Hide() end
        end)
    end
    b:SetScript("OnClick", function() O.Alternar() end)
    return b
end

------------------------------------------------------------------------
-- Janela de opcoes: duas colunas de grupos
------------------------------------------------------------------------
local LARGURA, COL = 640, 300
local janela, linhas, rodape, botaoRecarregar, linhaEstilo
local ehMago = function() return ns.ehMago or (select(2, UnitClass("player")) == "MAGE") end

local function quadradinho(b, E, tam)
    b.quadro = b:CreateTexture(nil, "ARTWORK")
    b.quadro:SetSize(tam, tam)
    b.quadro:SetPoint("LEFT", 2, 0)
    E.cor(b.quadro, 1, 1, 1, 0.06)
    b.borda = CreateFrame("Frame", nil, b)
    b.borda:SetAllPoints(b.quadro)
    E.moldura(b.borda, E.OURO[1], E.OURO[2], E.OURO[3], 0.8)
    -- Marcado = o visto do proprio jogo, maior que o quadrado (antes um pontinho quase igual ao vazio).
    b.marca = b:CreateTexture(nil, "OVERLAY")
    b.marca:SetSize(tam + 8, tam + 8)
    b.marca:SetPoint("CENTER", b.quadro, "CENTER", 1, 1)
    b.marca:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
end

-- estado: "ligado", "desligado" ou "apagado" (o grupo ou a dependencia esta desligada)
local function pintar(b, estado)
    b.marca:SetShown(estado == "ligado" or (estado == "apagado" and b.propria))
    local a = estado == "apagado" and 0.35 or 1
    b.marca:SetAlpha(a)
    b.borda:SetAlpha(a)
    if estado == "apagado" then
        b.nome:SetTextColor(0.45, 0.45, 0.5)
    elseif estado == "ligado" then
        b.nome:SetTextColor(b.ehGrupo and 1 or 0.95, b.ehGrupo and 0.82 or 0.93, b.ehGrupo and 0.35 or 0.88)
    else
        b.nome:SetTextColor(0.62, 0.62, 0.66)
    end
end

local function repintar()
    if not linhas then return end
    for _, b in ipairs(linhas) do
        local c = b.chave
        if b.ehGrupo then
            pintar(b, valor(c) and "ligado" or "desligado")
        else
            b.propria = valor(c)
            local bloqueado = (b.item.mago and not ehMago())
            local depende = not valor(GRUPO_DE[c]) or dependenciaDesligada(b.item) ~= nil
            pintar(b, (bloqueado or depende) and "apagado" or (valor(c) and "ligado" or "desligado"))
        end
    end
    if linhaEstilo then
        local nomeEstilo
        if ns.EstiloAtual then nomeEstilo = select(2, ns.EstiloAtual()) end
        local varios = ns.EstilosDaClasse and #ns.EstilosDaClasse() > 1
        linhaEstilo.nome:SetText("Estilo: |cffffd100" .. (nomeEstilo or "padrão") .. "|r" .. (varios and "  |cff8a857c(clique para trocar)|r" or ""))
        linhaEstilo:SetAlpha(ns.Ligado("guia_talentos") and 1 or 0.4)
    end
    local precisa = O.PrecisaRecarregar()
    rodape.aviso:SetShown(precisa)
    botaoRecarregar:SetShown(precisa)
end

local function linha(pai, E, x, y, largura, ehGrupo)
    local b = CreateFrame("Button", nil, pai)
    b:SetSize(largura, ehGrupo and 38 or 20)
    b:SetPoint("TOPLEFT", x, y)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    E.cor(hl, 1, 0.85, 0.4, 0.06)
    b.ehGrupo = ehGrupo
    if ehGrupo then
        quadradinho(b, E, 16)
        b.quadro:ClearAllPoints(); b.quadro:SetPoint("TOPLEFT", 2, -3)
        b.nome = E.texto(b, "GameFontNormal", largura - 30)
        b.nome:SetPoint("TOPLEFT", b.quadro, "TOPRIGHT", 8, 1)
        b.texto = E.texto(b, "GameFontDisableSmall", largura - 30)
        b.texto:SetPoint("TOPLEFT", b.nome, "BOTTOMLEFT", 0, -2)
        if b.texto.SetWordWrap then b.texto:SetWordWrap(false) end
    else
        quadradinho(b, E, 12)
        b.quadro:ClearAllPoints(); b.quadro:SetPoint("LEFT", 26, 0)
        b.nome = E.texto(b, "GameFontHighlightSmall", largura - 50)
        b.nome:SetPoint("LEFT", b.quadro, "RIGHT", 8, 0)
        if b.nome.SetWordWrap then b.nome:SetWordWrap(false) end
    end
    return b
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
    ns.Janela.Arrastavel(janela, "opcoes")
    ns.Janela.LugarGuardado(janela, "opcoes")
    janela:Hide()
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "MagoGuiaOpcoes") end
    -- Fundo opaco: abre por cima das outras janelas e o texto delas nao pode aparecer atras.
    local base = janela:CreateTexture(nil, "BACKGROUND", nil, 0)
    base:SetAllPoints()
    E.cor(base, 0.03, 0.035, 0.05, 1)
    local fundo = janela:CreateTexture(nil, "BACKGROUND", nil, 1)
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    E.moldura(janela, E.OURO[1], E.OURO[2], E.OURO[3], 0.9)

    local titulo = E.texto(janela, "GameFontNormal", nil, E.OURO[1], E.OURO[2], E.OURO[3])
    titulo:SetPoint("TOPLEFT", 14, -12)
    titulo:SetText("OPÇÕES DO GUIA FOREVER")
    local sub = E.texto(janela, "GameFontDisableSmall", LARGURA - 40)
    sub:SetPoint("TOPLEFT", 14, -30)
    sub:SetText("Marque o que você quer. Muda na hora. Passe o mouse para ver o que cada uma faz.")
    local fechar = CreateFrame("Button", nil, janela, "UIPanelCloseButton")
    fechar:SetSize(22, 22)
    fechar:SetPoint("TOPRIGHT", -3, -3)
    fechar:SetScript("OnClick", function() janela:Hide() end)

    linhas = {}
    local yCol = { -54, -54 }
    for _, g in ipairs(O.GRUPOS) do
        local c = g.coluna
        local x = 14 + (c - 1) * (COL + 12)
        local bg = linha(janela, E, x, yCol[c], COL, true)
        bg.chave = g.chave
        bg.nome:SetText((ns.Janela and ns.Janela.Maiusculas) and ns.Janela.Maiusculas(g.nome) or g.nome)
        bg.texto:SetText(g.texto)
        bg:SetScript("OnClick", function()
            definir(g.chave, not valor(g.chave))
            repintar(); O.Aplicar()
        end)
        linhas[#linhas + 1] = bg
        yCol[c] = yCol[c] - 40
        for _, it in ipairs(g.itens) do
            local b = linha(janela, E, x, yCol[c], COL, false)
            b.chave, b.item = it.chave, it
            b.nome:SetText(it.nome .. ((it.mago and not ehMago()) and "  |cff8a857c(só Mago)|r" or ""))
            b:SetScript("OnClick", function()
                if it.mago and not ehMago() then return end
                definir(it.chave, not valor(it.chave))
                repintar(); O.Aplicar()
            end)
            b:SetScript("OnEnter", function(self)
                if not GameTooltip then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(it.nome)
                GameTooltip:AddLine(it.dica, 1, 1, 1, true)
                if not valor(g.chave) then
                    GameTooltip:AddLine("O grupo \"" .. g.nome .. "\" está desligado.", 1, 0.5, 0.4, true)
                elseif dependenciaDesligada(it) then
                    local dep = dependenciaDesligada(it)
                    local nomeDep = ITEM[dep] and ITEM[dep].nome
                    for _, gg in ipairs(O.GRUPOS) do if gg.chave == dep then nomeDep = gg.nome end end
                    GameTooltip:AddLine("Precisa de \"" .. (nomeDep or dep) .. "\" ligado.", 1, 0.5, 0.4, true)
                end
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            linhas[#linhas + 1] = b
            yCol[c] = yCol[c] - 21
            if it.chave == "guia_talentos" then
                -- Estilo de talento da classe: clique troca (Gelo, Fogo...). Fica por personagem.
                local e = CreateFrame("Button", nil, janela)
                e:SetSize(COL, 18)
                e:SetPoint("TOPLEFT", x, yCol[c])
                local hl = e:CreateTexture(nil, "HIGHLIGHT")
                hl:SetAllPoints()
                E.cor(hl, 1, 0.85, 0.4, 0.06)
                e.nome = E.texto(e, "GameFontDisableSmall", COL - 50)
                e.nome:SetPoint("LEFT", 46, 0)
                e:SetScript("OnClick", function()
                    if not ns.ProximoEstilo then return end
                    local novo = ns.ProximoEstilo()
                    repintar()
                    if novo and DEFAULT_CHAT_FRAME then
                        DEFAULT_CHAT_FRAME:AddMessage("|cffd1a85aGuia Forever:|r talentos no estilo " .. novo .. ". O próximo ponto já segue esse caminho.")
                    end
                    if ns.GuiaClasse and ns.GuiaClasse.Pedir then ns.GuiaClasse.Pedir(0.2) end
                    pcall(O.Aplicar)
                end)
                e:SetScript("OnEnter", function(self)
                    if not GameTooltip then return end
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine("Estilo de talento")
                    local nomes = {}
                    for _, par in ipairs(ns.EstilosDaClasse and ns.EstilosDaClasse() or {}) do nomes[#nomes + 1] = par[2] end
                    GameTooltip:AddLine("O Guia sugere os pontos de talento pelo caminho deste estilo. Cada caminho vem de um guia de subir de nível do WoW Forever.", 1, 1, 1, true)
                    if #nomes > 1 then
                        GameTooltip:AddLine("Estilos da sua classe: " .. table.concat(nomes, ", ") .. ".", 1, 0.82, 0.35, true)
                    else
                        GameTooltip:AddLine("A sua classe ainda tem um estilo só.", 1, 0.82, 0.35, true)
                    end
                    local faltam = ns.GuiaClasse and ns.GuiaClasse.faltandoNaArvore
                    if faltam and faltam > 0 then
                        GameTooltip:AddLine(faltam .. (faltam == 1 and " talento" or " talentos") .. " deste caminho não existem mais na sua árvore: o servidor mudou. O Guia pula esses.", 1, 0.4, 0.3, true)
                    end
                    GameTooltip:AddLine("Os pontos que você já colocou não mudam. Para trocar tudo, reinicie os talentos no instrutor.", 0.7, 0.7, 0.7, true)
                    GameTooltip:Show()
                end)
                e:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
                linhaEstilo = e
                yCol[c] = yCol[c] - 19
            end
        end
        yCol[c] = yCol[c] - 12
    end
    local y = math.min(yCol[1], yCol[2]) - 4

    local base = janela:CreateTexture(nil, "ARTWORK")
    base:SetHeight(1)
    base:SetPoint("TOPLEFT", 14, y)
    base:SetPoint("TOPRIGHT", -14, y)
    E.cor(base, 1, 1, 1, 0.08)

    rodape = {}
    local function botao(texto, larg, acao)
        local b = CreateFrame("Button", nil, janela, "UIPanelButtonTemplate")
        b:SetSize(larg, 22)
        b:SetText(texto)
        b:SetScript("OnClick", function() acao(); repintar(); O.Aplicar() end)
        return b
    end
    local b1 = botao("Ligar tudo", 110, function() O.Todas(true) end)
    b1:SetPoint("TOPLEFT", 14, y - 10)
    local b2 = botao("Desligar tudo", 110, function() O.Todas(false) end)
    b2:SetPoint("LEFT", b1, "RIGHT", 6, 0)
    local b3 = botao("Voltar ao padrão", 130, O.Padrao)
    b3:SetPoint("LEFT", b2, "RIGHT", 6, 0)
    botaoRecarregar = CreateFrame("Button", nil, janela, "UIPanelButtonTemplate")
    botaoRecarregar:SetSize(150, 22)
    botaoRecarregar:SetPoint("TOPRIGHT", -14, y - 10)
    botaoRecarregar:SetText("Recarregar agora")
    botaoRecarregar:SetScript("OnClick", function() if ReloadUI then ReloadUI() end end)
    rodape.aviso = E.texto(janela, "GameFontHighlightSmall", 300, 1, 0.82, 0.35)
    rodape.aviso:SetPoint("TOPRIGHT", -14, y - 38)
    rodape.aviso:SetJustifyH("RIGHT")
    rodape.aviso:SetText("A caixinha liga depois de recarregar.")
    janela:SetHeight(-y + 60)
    repintar()
end

function O.Abrir()
    if not janela then criar() end
    if janela then repintar(); janela:Show() end
end

function O.Fechar()
    if janela then janela:Hide() end
end

function O.Alternar()
    if janela and janela:IsShown() then janela:Hide() else O.Abrir() end
end

------------------------------------------------------------------------
-- Boas-vindas: aparece uma vez, para escolher como usar o Guia.
------------------------------------------------------------------------
local boas

local function opcaoGrande(pai, E, y, titulo, texto, acao, destaque)
    local b = CreateFrame("Button", nil, pai)
    b:SetSize(400, 50)
    b:SetPoint("TOP", 0, y)
    local f = b:CreateTexture(nil, "BACKGROUND")
    f:SetAllPoints()
    E.cor(f, 1, 1, 1, 0.04)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    E.cor(hl, 1, 0.85, 0.4, 0.10)
    local borda = CreateFrame("Frame", nil, b)
    borda:SetAllPoints()
    E.moldura(borda, E.OURO[1], E.OURO[2], E.OURO[3], destaque and 0.9 or 0.35)
    b.titulo = E.texto(b, "GameFontNormal", 380, 1, 0.82, 0.35)
    b.titulo:SetPoint("TOPLEFT", 12, -9)
    b.titulo:SetText(titulo)
    b.texto = E.texto(b, "GameFontHighlightSmall", 380, 0.8, 0.8, 0.82)
    b.texto:SetPoint("TOPLEFT", b.titulo, "BOTTOMLEFT", 0, -3)
    b.texto:SetText(texto)
    b:SetScript("OnClick", function()
        MagoGuiaDB = MagoGuiaDB or {}
        MagoGuiaDB.boasVindas = true
        boas:Hide()
        acao()
        O.Aplicar()
    end)
    return b
end

function O.BoasVindas(forcar)
    MagoGuiaDB = MagoGuiaDB or {}
    if MagoGuiaDB.boasVindas and not forcar then return end
    -- Quem ja tinha escolhido algo na versao antiga nao perde as escolhas nem e incomodado.
    if not forcar and next(funcoes()) ~= nil then MagoGuiaDB.boasVindas = true; return end
    local E = ns.Janela and ns.Janela.estilo
    if not E then return end
    if not boas then
        boas = CreateFrame("Frame", "GuiaForeverBoasVindas", UIParent)
        boas:SetSize(440, 280)
        boas:SetPoint("CENTER", 0, 60)
        boas:SetFrameStrata("DIALOG")
        boas:SetClampedToScreen(true)
        boas:EnableMouse(true)
        if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "GuiaForeverBoasVindas") end
        -- Fechar com Esc tambem conta como visto (fica tudo como esta).
        boas:SetScript("OnHide", function() MagoGuiaDB = MagoGuiaDB or {}; MagoGuiaDB.boasVindas = true end)
        local fundo = boas:CreateTexture(nil, "BACKGROUND", nil, 1)
        fundo:SetAllPoints()
        E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
        E.moldura(boas, E.OURO[1], E.OURO[2], E.OURO[3], 0.9)
        local t = E.texto(boas, "GameFontNormalLarge", 400, E.OURO[1], E.OURO[2], E.OURO[3])
        t:SetPoint("TOP", 0, -16)
        t:SetJustifyH("CENTER")
        t:SetText("Como você quer usar o Guia?")
        opcaoGrande(boas, E, -48, "Tudo ligado  (recomendado)",
            "Guia da classe, dicas nos itens, venda e Leilão.", O.Padrao, true)
        opcaoGrande(boas, E, -104, "Só o guia da classe",
            "Talentos, instrutor e montaria. Nada mexe nos seus itens.", O.SoGuia)
        opcaoGrande(boas, E, -160, "Escolher eu mesmo",
            "Abre as opções para você marcar uma por uma.", O.Abrir)
        local p = E.texto(boas, "GameFontDisableSmall", 400)
        p:SetPoint("BOTTOM", 0, 16)
        p:SetJustifyH("CENTER")
        p:SetText("Dá para mudar quando quiser na engrenagem da caixinha ou com /guia opcoes.")
    end
    boas:Show()
end

------------------------------------------------------------------------
-- Entrada em Esc > Opcoes > AddOns: um botao que abre a nossa janela.
------------------------------------------------------------------------
local function registrarNoJogo()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local painel = CreateFrame("Frame")
    local t = painel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOPLEFT", 16, -16)
    t:SetText("Guia Forever")
    local d = painel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -8)
    d:SetText("Escolha o que o Guia faz.")
    local b = CreateFrame("Button", nil, painel, "UIPanelButtonTemplate")
    b:SetSize(220, 26)
    b:SetPoint("TOPLEFT", d, "BOTTOMLEFT", 0, -12)
    b:SetText("Abrir as opções")
    b:SetScript("OnClick", function()
        if SettingsPanel and SettingsPanel.IsShown and SettingsPanel:IsShown() then pcall(HideUIPanel, SettingsPanel) end
        O.Abrir()
    end)
    local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, painel, "Guia Forever")
    if ok and cat then pcall(Settings.RegisterAddOnCategory, cat) end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function()
    pcall(registrarNoJogo)
    if C_Timer then C_Timer.After(3, function() pcall(O.BoasVindas) end) end
end)
