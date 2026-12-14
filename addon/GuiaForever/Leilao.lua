-- Guia Forever: painel do Mercado. Abre em qualquer lugar (/guia mercado) e sozinho junto com o Leilao.
-- Abas: Bolsa (onde vender cada item), Profissoes (o que fazer para subir e para lucrar)
-- e Materiais (guardar ou vender). Com o Leilao aberto, clicar num item anuncia.
local ADDON, ns = ...

local L = {}
ns.Leilao = L

local LARGURA = 360
local ALT_LINHA = 34
local MAX_LINHAS = 14
local MAX_SECOES = 4
local PRECO_ABAIXO = 0.98   -- sem ninguem vendendo agora: 2% abaixo do preco de mercado do arquivo

local painel, linhas, secoes, resumo, botaoTodos, abas, subAbas, cabecalho
local abertoSozinho = false   -- o painel abriu sozinho com o Leilao: fecha junto com ele
local aba, profEscolhida = "bolsa", 197
local itensAtuais = {}

local function moedas(c)
    if ns.Dinheiro then return ns.Dinheiro.Moedas(c) end
    return tostring(c or 0)
end

local function avisar(t)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffd1a85aGuia Forever:|r " .. t) end
end

-- "A taxa come o lucro": avisa uma vez por item (antes repetia a cada clique).
local avisadoNPC = {}
local function avisarNPC(nome, id, deposito)
    if avisadoNPC[id] then return end
    avisadoNPC[id] = true
    avisar(nome .. " passou para Venda no NPC (a taxa para anunciar, " .. moedas(deposito) .. ", comia o lucro).")
end

------------------------------------------------------------------------
-- Anunciar
------------------------------------------------------------------------
local function arredondar(p)
    local ah = C_AuctionHouse
    local okC, cobre = pcall(ah.SupportsCopperValues)
    if not (okC and cobre) then p = math.max(100, math.floor(p / 100) * 100) end
    return math.max(1, math.floor(p))
end

-- Preco do arquivo (atualizado de hora em hora), usado so quando o Leilao nao mostra ninguem vendendo.
local function precoDoArquivo(item)
    local bruto = item.leilaoBruto
    if not bruto or bruto <= 0 then return nil end
    return arredondar(bruto * PRECO_ABAIXO)
end

local function duracao()
    local d
    if C_CVar and C_CVar.GetCVar then d = tonumber(C_CVar.GetCVar("auctionHouseDurationDropdown")) end
    if d and d >= 1 and d <= 3 then return d end
    return 1
end

-- Preco de agora no Leilao. O jogo so deixa anunciar dentro do clique da pessoa, entao a
-- pesquisa acontece ANTES (assim que o Leilao abre) e o clique anuncia na hora.
local VALIDADE = 120          -- segundos que um preco de agora continua valendo
local vivo = {}               -- id -> { preco (menor por unidade, nil se ninguem vende), meu, quando, respondeu }
local fila = {}               -- itens esperando pesquisa
local pesquisa                -- { item, loc, mercadoria, chave, quando }
-- Leilao neutro (Aguanegra): preco de outra casa. Nao grava nem manda como se fosse da sua faccao.
local neutro = false
local postando                -- { item, loc, preco, recebe, qtd, como }
local visto = {}              -- id -> { anuncio (preco que o Guia anunciaria), quando }: dura 1 hora, para a dica da bolsa
local conhecidos = {}         -- id -> item da bolsa (para aproveitar pesquisas de outros addons)
local tentativas = {}         -- id -> quantas vezes a pesquisa falhou
local aguardando             -- anuncio que o jogo pediu para confirmar: espera o segundo clique
local confirmarBarato = {}    -- id -> momento do primeiro clique quando o preco de agora esta muito baixo

-- Registro curto do que a pesquisa do Leilao fez (ultimos 80 passos), para conferir no jogo.
-- Fica em MagoGuiaDB.diagLeilao (gravado no /reload ou ao sair).
local function diag(...)
    if type(MagoGuiaDB) ~= "table" then return end
    local t = MagoGuiaDB.diagLeilao
    if type(t) ~= "table" then t = {}; MagoGuiaDB.diagLeilao = t end
    local partes = { tostring(GetServerTime and GetServerTime() or 0) }
    for k = 1, select("#", ...) do partes[#partes + 1] = tostring((select(k, ...))) end
    t[#t + 1] = table.concat(partes, " ")
    while #t > 80 do table.remove(t, 1) end
end
L.Diag = diag

local function leilaoAbertoAgora()
    local ah = _G.AuctionHouseFrame
    return ah and ah.IsShown and ah:IsShown() and true or false
end

local function atualizarDepois()
    if C_Timer then C_Timer.After(0.05, function() L.Atualizar() end) end
end

local function localDe(item)
    local loc = ItemLocation and item.bolsa and ItemLocation:CreateFromBagAndSlot(item.bolsa, item.espaco)
    if not loc then return nil end
    local okE, existe = pcall(C_Item.DoesItemExist, loc)
    if not (okE and existe) then return nil end
    local okI, id = pcall(C_Item.GetItemID, loc)
    if okI and item.id and id ~= item.id then return nil end
    return loc
end

local function ehMercadoria(loc)
    local okS, status = pcall(C_AuctionHouse.GetItemCommodityStatus, loc)
    return (okS and Enum and Enum.ItemCommodityStatus and status == Enum.ItemCommodityStatus.Commodity) and true or false
end

function L.PrecoAgora(item)
    local v = item and item.id and vivo[item.id]
    if v and GetTime() - v.quando <= VALIDADE then return v end
end

function L.Buscando(item)
    if not item then return false end
    if pesquisa and pesquisa.item.id == item.id then return true end
    for _, y in ipairs(fila) do if y.id == item.id then return true end end
    return false
end

-- Preco justo dos outros vendedores: pula anuncio solto muito barato (pouca quantidade).
-- E o preco em que os outros juntam pelo menos 5% das unidades a venda.
-- faixas: { {preco, quantidade dos outros}, ... } do mais barato ao mais caro.
local FATIA_JUSTA = 0.05
local function precoJusto(faixas)
    if type(faixas) ~= "table" or #faixas == 0 then return nil end
    local total = 0
    for _, f in ipairs(faixas) do total = total + f[2] end
    local alvo, soma = math.max(1, math.ceil(total * FATIA_JUSTA)), 0
    for _, f in ipairs(faixas) do
        soma = soma + f[2]
        if soma >= alvo then return f[1], f[1] > faixas[1][1] end
    end
    return faixas[#faixas][1], false
end
L.PrecoJusto = precoJusto

-- Preco de mercado de agora (para decidir COMPRE, EM ALTA, GUARDE NO BANCO e para o grupo): o preco justo
-- dos outros, sem o anuncio solto de 1 unidade barata e sem o piso de 85% (o piso e so para anunciar).
local function mercadoDe(v)
    if not v then return nil end
    return precoJusto(v.faixas) or v.outros or v.preco
end
L.MercadoDe = mercadoDe

-- Piso: nunca anunciar abaixo de 85% do preco normal do robo (nao quebra o mercado).
local PISO_NORMAL = 0.85
local function pisoDe(id)
    local Din = ns.Dinheiro
    local g = Din and Din.Giro and id and Din.Giro(id)
    if g and g.normal and g.normal > 0 and (g.dias or 0) >= 2 then return math.floor(g.normal * PISO_NORMAL), g.normal end
end
L.Piso = pisoDe

-- Preco de anuncio a partir do que o Leilao mostrou: (preco por unidade, explicacao).
local function precoPara(item, v)
    if v and v.preco then
        if v.meu then return arredondar(v.preco), "igual ao seu anúncio mais barato" end
        local passo = 1
        local okC, cobre = pcall(C_AuctionHouse.SupportsCopperValues)
        if not (okC and cobre) then passo = 100 end
        local ref, pulou = precoJusto(v.faixas)
        ref = ref or v.preco
        local preco = arredondar(ref - passo)
        local como = pulou
            and ("logo abaixo de " .. moedas(ref) .. " (ignorei quem vende pouquinho a " .. moedas(v.preco) .. ")")
            or ("logo abaixo do menor preço de agora (" .. moedas(ref) .. ")")
        local piso, normal = pisoDe(item.id)
        if piso and preco < piso then
            preco = arredondar(piso)
            como = "perto do preço normal (" .. moedas(normal) .. "): o mais barato de agora (" .. moedas(ref)
                .. ") está bem abaixo e quebraria o mercado"
        end
        return preco, como
    end
    local ref = precoDoArquivo(item)
    if not ref then return nil end
    if v and v.respondeu then return ref, "ninguém está vendendo agora; usei o preço de mercado" end
    return nil
end
L.PrecoPara = function(item)
    local v = L.PrecoAgora(item)
    if v then return precoPara(item, v) end
end

-- Menor preco que esta no Leilao agora: (preco por unidade, se o menor anuncio e seu).
local function menorDeAgora(p)
    local ah = C_AuctionHouse
    if p.mercadoria then
        local okN, n = pcall(ah.GetNumCommoditySearchResults, p.item.id)
        if not okN or not n or n == 0 then return nil end
        local ok, info = pcall(ah.GetCommoditySearchResultInfo, p.item.id, 1)
        if ok and type(info) == "table" and info.unitPrice then
            return info.unitPrice, (info.numOwnerItems or 0) > 0 and (info.numOwnerItems or 0) >= (info.quantity or 1)
        end
    else
        local okN, n = pcall(ah.GetNumItemSearchResults, p.chave)
        if not okN or not n or n == 0 then return nil end
        local menor, meu
        for k = 1, math.min(n, 20) do
            local ok, info = pcall(ah.GetItemSearchResultInfo, p.chave, k)
            if ok and type(info) == "table" and info.buyoutAmount and info.buyoutAmount > 0 then
                local cada = info.buyoutAmount   -- ja e o preco de UMA unidade
                if not menor or cada < menor then menor, meu = cada, (info.containsOwnerItem or info.containsAccountItem) and true or false end
            end
        end
        return menor, meu
    end
end

-- Menor preco de OUTROS vendedores (pula o que e seu). Serve para saber se venderam mais barato que voce.
local function menorDosOutros(p)
    local ah = C_AuctionHouse
    if p.mercadoria then
        local okN, n = pcall(ah.GetNumCommoditySearchResults, p.item.id)
        for k = 1, math.min((okN and n) or 0, 20) do
            local ok, info = pcall(ah.GetCommoditySearchResultInfo, p.item.id, k)
            if ok and type(info) == "table" and info.unitPrice and (info.numOwnerItems or 0) < (info.quantity or 1) then
                return info.unitPrice
            end
        end
    else
        local okN, n = pcall(ah.GetNumItemSearchResults, p.chave)
        local menor
        for k = 1, math.min((okN and n) or 0, 20) do
            local ok, info = pcall(ah.GetItemSearchResultInfo, p.chave, k)
            if ok and type(info) == "table" and info.buyoutAmount and info.buyoutAmount > 0
                and not (info.containsOwnerItem or info.containsAccountItem) then
                if not menor or info.buyoutAmount < menor then menor = info.buyoutAmount end
            end
        end
        return menor
    end
end

-- Faixas de preco de uma mercadoria (do mais barato ao mais caro): { {preco, quantidade}, ... }.
local function faixasDe(p)
    if not p.mercadoria then return nil end
    local ah = C_AuctionHouse
    local okN, n = pcall(ah.GetNumCommoditySearchResults, p.item.id)
    local faixas = {}
    for k = 1, math.min((okN and n) or 0, 30) do
        local ok, info = pcall(ah.GetCommoditySearchResultInfo, p.item.id, k)
        if ok and type(info) == "table" and info.unitPrice and info.quantity then
            local deOutros = info.quantity - (info.numOwnerItems or 0)
            if deOutros > 0 then faixas[#faixas + 1] = { info.unitPrice, deOutros } end
        end
    end
    return faixas
end

-- Quanto custa comprar qtd agora no Leilao, somando as faixas da mais barata para cima.
-- Devolve (total, tem o suficiente) ou nil se o Leilao nao foi visto agora.
function L.CustoAgora(id, qtd)
    local v = id and vivo[id]
    if not v or not v.respondeu or GetTime() - v.quando > VALIDADE * 5 or not v.faixas then return nil end
    local falta, total = qtd or 1, 0
    for _, f in ipairs(v.faixas) do
        local leva = math.min(falta, f[2])
        total = total + leva * f[1]
        falta = falta - leva
        if falta <= 0 then return total, true end
    end
    return total, false
end

-- Chegou preco novo (seu Leilao aberto ou de um amigo): refaz o plano e confere as altas na hora
-- (espera 2 s para juntar varios precos num aviso so).
local conferirMarcado = false
local function chegouPreco()
    if ns.Dinheiro and ns.Dinheiro.LimparPlano then ns.Dinheiro.LimparPlano() end
    if conferirMarcado or not C_Timer then return end
    conferirMarcado = true
    C_Timer.After(2, function()
        conferirMarcado = false
        if ns.Recordes and ns.Recordes.Mostrar then pcall(ns.Recordes.Mostrar, false) end
    end)
end

------------------------------------------------------------------------
-- Precos do grupo: quem abre o Leilao manda o que viu (com a hora) para os amigos do grupo
-- que tem o Guia. Cada um fica sempre com o preco mais novo. Guardado em MagoGuiaDB.precosGrupo.
------------------------------------------------------------------------
local PREFIXO = "GuiaForever"
local VALE_GRUPO = 6 * 3600       -- preco do grupo vale por ate 6 horas
local paraMandar = {}             -- id -> preco (visto agora, esperando ir para o grupo)
local mandarMarcado = false
local ultimoEnvioGeral = 0

local function agoraServidor() return GetServerTime and GetServerTime() or 0 end

local function minhaFaccao()
    local ok, f = pcall(UnitFactionGroup, "player")
    return (ok and f) and f:sub(1, 1) or "?"
end

local function precosGrupo()
    if type(MagoGuiaDB) ~= "table" then return nil end
    if type(MagoGuiaDB.precosGrupo) ~= "table" then MagoGuiaDB.precosGrupo = {} end
    return MagoGuiaDB.precosGrupo
end

local function canalDoGrupo()
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
end

-- Canal escondido: todo mundo com o Guia (no mesmo reino) entra sozinho e troca precos por ele,
-- mesmo fora do grupo. O canal nao aparece no chat.
local CANAL = "GuiaForeverPrecos"
L.statusCanal = { entrou = false, eco = false, recebidos = 0, ouvidos = {} }

local function numeroCanal()
    if not GetChannelName then return nil end
    local ok, id = pcall(GetChannelName, CANAL)
    if ok and type(id) == "number" and id > 0 then return id end
end

local function esconderCanal()
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local f = _G["ChatFrame" .. i]
        if f then
            if ChatFrame_RemoveChannel then pcall(ChatFrame_RemoveChannel, f, CANAL) end
            if ChatFrameUtil and ChatFrameUtil.RemoveChannel then pcall(ChatFrameUtil.RemoveChannel, f, CANAL) end
        end
    end
end

-- Esconde os avisos "entrou no canal" do canal do Guia.
local function filtroAviso(_, _, ...)
    for k = 1, select("#", ...) do
        local v = select(k, ...)
        if type(v) == "string" and v:find(CANAL, 1, true) then return true end
    end
    return false
end
if ChatFrame_AddMessageEventFilter then
    for _, e in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE" }) do
        pcall(ChatFrame_AddMessageEventFilter, e, filtroAviso)
    end
end

function L.EntrarCanal()
    if not ns.Ligado("precos_todos") then return end
    if not numeroCanal() then
        if JoinTemporaryChannel then pcall(JoinTemporaryChannel, CANAL)
        elseif JoinChannelByName then pcall(JoinChannelByName, CANAL) end
    end
    esconderCanal()
    L.statusCanal.entrou = numeroCanal() ~= nil
    return L.statusCanal.entrou
end

-- Manda em pedacos de ate 240 letras: "P:<faccao>:<hora>:id=preco,id=preco".
-- Vai para o grupo (se estiver em um) e para o canal escondido (se estiver nele).
-- paraQuem: nome de um jogador (resposta direta, so para ele).
local function enviar(lista, quando, paraQuem)
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return 0 end
    local destinos = {}
    if paraQuem then
        destinos[1] = { "WHISPER", paraQuem }
    else
        local g = ns.Ligado("precos_grupo") and canalDoGrupo()
        if g then destinos[#destinos + 1] = { g } end
        local n = ns.Ligado("precos_todos") and numeroCanal()
        if n then destinos[#destinos + 1] = { "CHANNEL", n } end
    end
    if #destinos == 0 then return 0 end
    local cab = "P:" .. minhaFaccao() .. ":" .. quando .. ":"
    local msgs, atual = {}, {}
    local tam = #cab
    for _, par in ipairs(lista) do
        local t = par[1] .. "=" .. par[2]
        if tam + #t + 1 > 240 and #atual > 0 then
            msgs[#msgs + 1] = cab .. table.concat(atual, ",")
            atual, tam = {}, #cab
        end
        atual[#atual + 1] = t
        tam = tam + #t + 1
    end
    if #atual > 0 then msgs[#msgs + 1] = cab .. table.concat(atual, ",") end
    local passo = 0
    for _, d in ipairs(destinos) do
        for _, m in ipairs(msgs) do
            local function mandar() pcall(C_ChatInfo.SendAddonMessage, PREFIXO, m, d[1], d[2]) end
            if C_Timer and passo > 0 then C_Timer.After(passo * 0.4, mandar) else mandar() end
            passo = passo + 1
        end
    end
    return #msgs
end
L.EnviarPrecos = enviar

-- Precos que voce viu no Leilao na ultima hora: { {id, preco}, ... } e a hora (a mais antiga, para nao parecer mais novo).
local function meusRecentes()
    if neutro then return nil end
    local lista, maisVelho = {}, math.huge
    for id, v in pairs(vivo) do
        if v.respondeu and v.preco and GetTime() - v.quando <= 3600 then
            lista[#lista + 1] = { id, v.preco }
            maisVelho = math.min(maisVelho, v.quando)
        end
    end
    if #lista == 0 then return nil end
    return lista, agoraServidor() - math.floor(GetTime() - maisVelho)
end

-- Quem acabou de entrar no jogo pede os precos no canal. Quem viu o Leilao na ultima hora responde
-- direto para ele, depois de uns segundos (no maximo 1 vez por minuto).
local ultimaResposta = -999
function L.PedirPrecos()
    local n = ns.Ligado("precos_todos") and numeroCanal()
    if not n or not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
    local ok, r = pcall(C_ChatInfo.SendAddonMessage, PREFIXO, "R:" .. minhaFaccao(), "CHANNEL", n)
    L.statusCanal.resultado = ok and tostring(r) or "erro"
    return true
end

-- Sem preco novo para mandar: responde so um "oi" direto para quem pediu (1 vez por minuto para cada um).
-- Assim o /guia canal mostra quem tem o Guia, mesmo sem ninguem ter aberto o Leilao.
local ultimoOi = {}
local function dizerOi(quem)
    if not (quem and C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    if GetTime() - (ultimoOi[quem] or -999) < 60 then return end
    ultimoOi[quem] = GetTime()
    local function ir() pcall(C_ChatInfo.SendAddonMessage, PREFIXO, "O:" .. minhaFaccao(), "WHISPER", quem) end
    if C_Timer then C_Timer.After(1 + math.random() * 3, ir) else ir() end
end

local function responderPedido(quem)
    local lista, quando = meusRecentes()
    if not lista or GetTime() - ultimaResposta < 60 then dizerOi(quem) return end
    ultimaResposta = GetTime()
    local function ir() enviar(lista, quando, quem) end
    if C_Timer then C_Timer.After(1 + math.random() * 5, ir) else ir() end
end

-- Preco absurdo (10 vezes mais caro ou mais barato que a base do robo) e ignorado: protege de brincadeira.
local function leilaoNeutro()
    if not (UnitExists and UnitExists("npc")) then return false end
    local ok, f = pcall(UnitFactionGroup, "npc")
    return ok and f ~= "Alliance" and f ~= "Horde"
end
function L.Neutro() return neutro end
function L.MarcarNeutro(v) neutro = v and true or false; L.statusCanal.neutro = neutro end

local function precoRazoavel(id, p)
    local tab = ns.Dinheiro and ns.Dinheiro.PrecosProprios and ns.Dinheiro.PrecosProprios()
    local base = tab and tab[id] and tab[id][1]
    if not base or base <= 0 then return true end
    return p <= base * 10 and p >= base / 10
end
L.PrecoRazoavel = precoRazoavel

-- Preco visto agora: entra na fila e vai para o grupo junto com os outros (espera 3 s para juntar).
local function compartilhar(id, preco)
    if not id or not preco or preco <= 0 or neutro then return end
    -- Guarda tambem para voce: o preco que voce viu continua valendo depois de fechar o Leilao
    -- (ate 6 horas, como o de um amigo), para o aviso de alta e o painel EM ALTA.
    local g = precosGrupo()
    if g then g[id] = { p = preco, t = agoraServidor(), de = "você" } end
    paraMandar[id] = preco
    if mandarMarcado or not C_Timer then return end
    mandarMarcado = true
    C_Timer.After(3, function()
        mandarMarcado = false
        local lista = {}
        for i, p in pairs(paraMandar) do lista[#lista + 1] = { i, p } end
        paraMandar = {}
        enviar(lista, agoraServidor())
    end)
end

function L.ReiniciarEnvio() paraMandar, mandarMarcado = {}, false end

-- Alguem entrou no grupo: manda o que voce viu no Leilao na ultima hora (no maximo 1 vez por minuto).
function L.MandarParaQuemChegou()
    if GetTime() - ultimoEnvioGeral < 60 then return end
    local lista, quando = meusRecentes()
    if not lista then return end
    ultimoEnvioGeral = GetTime()
    local canal = canalDoGrupo()
    if not canal or not ns.Ligado("precos_grupo") then return end
    -- So para o grupo: no canal escondido quem entra pede sozinho.
    local cab = "P:" .. minhaFaccao() .. ":" .. quando .. ":"
    local partes = {}
    for _, par in ipairs(lista) do partes[#partes + 1] = par[1] .. "=" .. par[2] end
    local k, atual = 0, {}
    local function soltar()
        if #atual == 0 then return end
        local m = cab .. table.concat(atual, ",")
        local function mandar() pcall(C_ChatInfo.SendAddonMessage, PREFIXO, m, canal) end
        if C_Timer and k > 0 then C_Timer.After(k * 0.4, mandar) else mandar() end
        k, atual = k + 1, {}
    end
    local tam = #cab
    for _, t in ipairs(partes) do
        if tam + #t + 1 > 240 then soltar(); tam = #cab end
        atual[#atual + 1] = t
        tam = tam + #t + 1
    end
    soltar()
end

-- Mensagem de um amigo do grupo. Fica com o preco so se for mais novo que o que voce ja tem.
function L.ReceberPrecos(prefixo, msg, distribuicao, remetente)
    if prefixo ~= PREFIXO or type(msg) ~= "string" then return end
    if type(issecretvalue) == "function" then
        local okS, s = pcall(issecretvalue, msg)
        if okS and s then return end
    end
    -- O nome pode vir com o reino junto ("Nome-Reino" ou "Nome Reino"): fica so com o nome.
    local nome = type(remetente) == "string" and remetente:match("^([^%-%s]+)") or "?"
    local eu = UnitName and UnitName("player")
    local doCanal = distribuicao == "CHANNEL" or distribuicao == "WHISPER"
    if doCanal and nome ~= eu then L.statusCanal.ouvidos[nome] = true end
    if doCanal and not ns.Ligado("precos_todos") then return end
    if not doCanal and not ns.Ligado("precos_grupo") then return end
    -- "Oi" de quem tem o Guia (resposta a um pedido, sem preco novo): so marca que ouviu.
    if msg:match("^O:") then return end
    -- Materiais que outro jogador do Guia tem: quem abrir o Leilao pesquisa estes tambem.
    local fInt, lista = msg:match("^I:(%a?%??):([%d,]+)$")
    if fInt then
        if nome ~= eu and fInt == minhaFaccao() then L.AnotarInteresses(lista) end
        return
    end
    -- Pedido de quem acabou de entrar
    local fPedido = msg:match("^R:(%a?%??)$")
    if fPedido then
        if nome == eu then
            if distribuicao == "CHANNEL" then L.statusCanal.eco = true end   -- o canal funciona
        elseif fPedido == minhaFaccao() then
            responderPedido(remetente)
        end
        return
    end
    local faccao, quando, corpo = msg:match("^P:(%a?%??):(%d+):(.+)$")
    if not corpo then return end
    if nome == eu then
        if distribuicao == "CHANNEL" then L.statusCanal.eco = true end   -- o canal funciona
        return
    end
    if faccao ~= minhaFaccao() then return end    -- Leilao de outra faccao tem outros precos
    quando = tonumber(quando)
    if not quando or quando > agoraServidor() + 300 then return end
    local g = precosGrupo()
    if not g then return end
    local novos = 0
    for id, p in corpo:gmatch("(%d+)=(%d+)") do
        id, p = tonumber(id), tonumber(p)
        local velho = g[id]
        if id and p and p > 0 and (not velho or (velho.t or 0) < quando) and precoRazoavel(id, p) then
            g[id] = { p = p, t = quando, de = nome }
            novos = novos + 1
        end
    end
    if doCanal then L.statusCanal.recebidos = L.statusCanal.recebidos + novos end
    if novos > 0 then
        chegouPreco()
        atualizarDepois()
    end
end

-- Preco do grupo de um item: (preco por unidade, hora no servidor, quem viu) se ainda vale.
function L.DoGrupo(id)
    local g = precosGrupo()
    local x = g and id and g[id]
    if x and agoraServidor() - (x.t or 0) <= VALE_GRUPO then return x.p, x.t, x.de end
end

-- Itens com preco de amigos ainda valendo (para a janela de precos).
function L.IdsDoGrupo()
    local g, t = precosGrupo(), {}
    for id, x in pairs(g or {}) do if agoraServidor() - (x.t or 0) <= VALE_GRUPO then t[#t + 1] = id end end
    return t
end

-- Hora e autor do preco de grupo mais novo (para o topo do Mercado).
function L.GrupoMaisNovo()
    local g = precosGrupo()
    local t, de = 0, nil
    for _, x in pairs(g or {}) do if (x.t or 0) > t then t, de = x.t, x.de end end
    if t > 0 and agoraServidor() - t <= VALE_GRUPO then return t, de end
end

-- Tira o que passou do prazo (no login).
function L.LimparGrupo()
    local g = precosGrupo()
    for id, x in pairs(g or {}) do
        if agoraServidor() - (x.t or 0) > VALE_GRUPO then g[id] = nil end
    end
end

local proximaPesquisa

local function terminarPesquisa(viu)
    local p = pesquisa
    if not p then return end
    pesquisa = nil
    diag(viu and "viu" or "sem-resposta", p.item.id, string.format("%.1fs", GetTime() - (p.quando or GetTime())))
    if not viu then
        -- Sem resposta: tenta de novo mais tarde (ate 3 vezes). Nunca anuncia sem ver o Leilao.
        tentativas[p.item.id] = (tentativas[p.item.id] or 0) + 1
        if tentativas[p.item.id] < 3 then fila[#fila + 1] = p.item
        elseif p.item.fundo and type(MagoGuiaDB) == "table" then
            -- Nunca respondeu: nao e mercadoria. Fica 7 dias fora da pesquisa de fundo.
            MagoGuiaDB.semMercado = MagoGuiaDB.semMercado or {}
            MagoGuiaDB.semMercado[p.item.id] = GetServerTime and GetServerTime() or 0
        end
        atualizarDepois()
        if C_Timer then C_Timer.After(1, proximaPesquisa) end
        return
    end
    tentativas[p.item.id] = nil
    if C_Timer then C_Timer.After(0.2, function() if L.AvisarLucro then pcall(L.AvisarLucro) end end) end
    local menor, meu = menorDeAgora(p)
    vivo[p.item.id] = { preco = menor, meu = meu, outros = menorDosOutros(p), faixas = faixasDe(p), quando = GetTime(), respondeu = true }
    chegouPreco()
    compartilhar(p.item.id, mercadoDe(vivo[p.item.id]))
    if L.ConferirAnuncio then L.ConferirAnuncio(p.item.id) end
    if menor then
        local anuncio = precoPara(p.item, vivo[p.item.id])
        if anuncio then visto[p.item.id] = { anuncio = anuncio, mercado = mercadoDe(vivo[p.item.id]), quando = GetTime() } end
    end
    atualizarDepois()
    if C_Timer then C_Timer.After(0.3, proximaPesquisa) end
end

local esperaMarcada = false
-- Pausa das pesquisas automaticas enquanto a pessoa anuncia (o clique dela tem prioridade).
local pausaAte = 0
local function pausarPesquisas(seg)
    pausaAte = math.max(pausaAte, GetTime() + seg)
    if C_Timer then C_Timer.After(seg + 0.1, function() if proximaPesquisa then proximaPesquisa() end end) end
end
proximaPesquisa = function()
    if pesquisa or postando or not leilaoAbertoAgora() then return end
    -- Pausado: so passa a pesquisa que a propria pessoa pediu com o clique.
    if GetTime() < pausaAte and not (fila[1] and fila[1].doClique) then return end
    -- Tela de comprar ou vender aberta: nada de pesquisa automatica (o botao Criar Leilao apagaria e
    -- acenderia). Fica na fila e sai quando a pessoa volta para a lista (o passo de fundo confere a cada 2 s).
    if L.TelaOcupada and L.TelaOcupada() and not (fila[1] and fila[1].doClique) then return end
    local item = table.remove(fila, 1)
    while item and (L.PrecoAgora(item) or (item.fundo and L.Fresco and L.Fresco(item.id))) do item = table.remove(fila, 1) end
    if not item then return end
    local loc = (not item.chave) and localDe(item) or nil
    if not item.chave and not loc then return proximaPesquisa() end
    local ah = C_AuctionHouse
    local okR, pronto = pcall(ah.IsThrottledMessageSystemReady)
    if okR and pronto == false then
        table.insert(fila, 1, item)
        if C_Timer and not esperaMarcada then
            esperaMarcada = true
            C_Timer.After(0.5, function() esperaMarcada = false; proximaPesquisa() end)
        end
        return
    end
    local mercadoria = item.chave and item.mercadoria or (not item.chave and ehMercadoria(loc))
    local chave = item.chave
    if chave then
        -- anuncio seu que ja esta no Leilao: a chave veio do proprio Leilao
    elseif mercadoria then
        local ok, k = pcall(ah.MakeItemKey, item.id); if ok then chave = k end
    else
        local ok, k = pcall(ah.GetItemKeyFromItem, loc); if ok then chave = k end
    end
    local ordem = { { sortOrder = (Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price) or 0, reverseSort = false } }
    local ok = chave and pcall(ah.SendSearchQuery, chave, ordem, true)
    if not ok then
        tentativas[item.id] = (tentativas[item.id] or 0) + 1
        atualizarDepois()
        return proximaPesquisa()
    end
    pesquisa = { item = item, loc = loc, mercadoria = mercadoria, chave = chave, quando = GetTime() }
    diag("pesquisa", item.id, item.fundo and "fundo" or (item.doClique and "clique" or "fila"))
    local minha = pesquisa
    -- Visto no jogo: o Leilao as vezes nao responde a primeira pesquisa de um item, e a repeticao logo em seguida
    -- responde em menos de meio segundo. A de fundo tenta de novo depois de 1,5 s; a do clique espera 3 s.
    if C_Timer then C_Timer.After(item.fundo and 1.5 or 3, function() if pesquisa == minha then terminarPesquisa(false) end end) end
end

-- Coloca itens na fila de pesquisa (os que ainda nao tem preco de agora).
function L.Pesquisar(itens, primeiro)
    for _, x in ipairs(itens or {}) do
        if x.id then conhecidos[x.id] = x end
        if x.id and not L.PrecoAgora(x) and not L.Buscando(x) and (tentativas[x.id] or 0) < 3 then
            if primeiro then table.insert(fila, 1, x) else fila[#fila + 1] = x end
        end
    end
    proximaPesquisa()
end

-- Resposta da pesquisa (chamada pelos eventos do Leilao).
function L.ResultadoPesquisa(evento, a1)
    local p = pesquisa
    if evento == "COMMODITY_SEARCH_RESULTS_UPDATED" and a1 and (not p or a1 ~= p.item.id) and conhecidos[a1] then
        -- Outro addon (ou o proprio jogo) pesquisou um item da sua bolsa: aproveita o preco.
        local item = conhecidos[a1]
        local menor, meu = menorDeAgora({ mercadoria = true, item = item })
        vivo[a1] = { preco = menor, meu = meu, outros = menorDosOutros({ mercadoria = true, item = item }),
            faixas = faixasDe({ mercadoria = true, item = item }), quando = GetTime(), respondeu = true }
        chegouPreco()
        compartilhar(a1, mercadoDe(vivo[a1]))
        if L.ConferirAnuncio then L.ConferirAnuncio(a1) end
        if menor then
            local anuncio = precoPara(item, vivo[a1])
            if anuncio then visto[a1] = { anuncio = anuncio, mercado = mercadoDe(vivo[a1]), quando = GetTime() } end
        end
        atualizarDepois()
        return
    end
    if evento == "COMMODITY_SEARCH_RESULTS_UPDATED" and type(a1) == "number" and (not p or a1 ~= p.item.id) then
        -- Mercadoria que a pessoa (ou outro addon) pesquisou e o Guia nao conhecia: o preco vale para o grupo
        -- tambem. Nao entra em `conhecidos` (nao e da bolsa) e nunca vira anuncio.
        local item = { id = a1, mercadoria = true }
        local menor, meu = menorDeAgora({ mercadoria = true, item = item })
        if menor then
            vivo[a1] = { preco = menor, meu = meu, outros = menorDosOutros({ mercadoria = true, item = item }),
                faixas = faixasDe({ mercadoria = true, item = item }), quando = GetTime(), respondeu = true }
            chegouPreco()
            compartilhar(a1, mercadoDe(vivo[a1]))
            atualizarDepois()
        end
        return
    end
    if not p then return end
    if evento == "COMMODITY_SEARCH_RESULTS_UPDATED" and p.mercadoria and a1 == p.item.id then
        terminarPesquisa(true)
    elseif evento == "ITEM_SEARCH_RESULTS_UPDATED" and not p.mercadoria then
        local okI, idChave = pcall(function() return a1 and a1.itemID end)
        if not okI or not idChave or idChave == p.item.id then terminarPesquisa(true) end
    end
end

-- Fim do anuncio: so diz "anunciado" quando o jogo confirma (ou o item saiu da bolsa).
local function fimDoAnuncio(deuCerto)
    local p = postando
    if not p then return end
    postando = nil
    if deuCerto then
        vivo[p.item.id] = { preco = p.preco, meu = true, quando = GetTime(), respondeu = true }
        avisar("anunciado " .. p.item.nome .. (p.qtd > 1 and (" x" .. p.qtd) or "") .. " por " .. moedas(p.preco) .. " a unidade, "
            .. p.como .. ". Você recebe ~" .. moedas(p.recebe) .. " quando vender (chega pelo correio).")
    else
        avisar("o jogo não deixou anunciar " .. p.item.nome .. ". Clique de novo; se continuar, anuncie pela aba Vender do Leilão.")
    end
    atualizarDepois()
    if C_Timer then C_Timer.After(0.5, proximaPesquisa) end
end
L.FimDoAnuncio = fimDoAnuncio
L.ParaAnunciar = function() return itensAtuais end
L.Postando = function() return postando end

local function postar(item, loc, mercadoria, preco, como)
    local ah = C_AuctionHouse
    local qtd = item.qtd or 1
    local dur = duracao()

    -- Deposito: se ele comer o lucro, nao anuncia.
    local deposito
    if mercadoria then
        local ok, d = pcall(ah.CalculateCommodityDeposit, item.id, dur, qtd)
        if ok then deposito = d end
    else
        local ok, d = pcall(ah.CalculateItemDeposit, loc, dur, qtd)
        if ok then deposito = d end
    end
    local recebe = math.floor(preco * qtd * 0.95)
    if deposito and ns.Dinheiro and ns.Dinheiro.AprenderDeposito then
        pcall(ns.Dinheiro.AprenderDeposito, item.id, deposito, qtd, item.lojaCada)
    end
    if deposito and deposito >= recebe - (item.lojaCada or 0) * qtd then
        -- Aprendeu a taxa de verdade: na proxima leitura o item vai sozinho para a lista do NPC.
        avisarNPC(item.nome, item.id, deposito)
        atualizarDepois()
        return
    end
    if deposito and GetMoney and GetMoney() < deposito then
        avisar("você não tem " .. moedas(deposito) .. " para a taxa de anunciar " .. item.nome .. ".")
        return
    end

    local function contar()
        local okC, n = pcall(C_Item.GetItemCount, item.id)
        return (okC and type(n) == "number") and n or nil
    end
    local antes = contar()
    local ok, precisaConfirmar
    if mercadoria then
        ok, precisaConfirmar = pcall(ah.PostCommodity, loc, dur, qtd, preco)
    else
        ok, precisaConfirmar = pcall(ah.PostItem, loc, dur, qtd, nil, preco)
    end
    if not ok then avisar("o jogo recusou o anúncio de " .. item.nome .. ".") return end
    local meu = { item = item, loc = loc, preco = preco, recebe = recebe, qtd = qtd, como = como, antes = antes,
        mercadoria = mercadoria, dur = dur, quando = GetTime() }
    if precisaConfirmar then
        -- O jogo tem um aviso para este anuncio: so confirma no segundo clique da pessoa.
        aguardando = meu
        avisar(item.nome .. ": o jogo pede confirmação para anunciar por " .. moedas(preco) .. " a unidade. Clique de novo em até 20 s para confirmar.")
        return
    end
    L.Acompanhar(meu)
end

-- Espera o jogo confirmar o anuncio (evento) ou, depois de 4 s, confere se a quantidade na bolsa caiu.
function L.Acompanhar(meu)
    postando = meu
    if C_Timer then
        C_Timer.After(4, function()
            if postando ~= meu then return end
            local okC, depois = pcall(C_Item.GetItemCount, meu.item.id)
            if meu.antes and okC and type(depois) == "number" then
                fimDoAnuncio(depois <= meu.antes - meu.qtd)
            else
                local okE, existe = pcall(C_Item.DoesItemExist, meu.loc)
                fimDoAnuncio(not (okE and existe))
            end
        end)
    end
end

-- Clique da pessoa: anuncia na hora se ja tem o preco de agora; se nao, busca e pede outro clique.
function L.Anunciar(item)
    local ah = C_AuctionHouse
    if not ah or not ah.PostItem then avisar("este jogo não deixa anunciar por aqui.") return end
    if not leilaoAbertoAgora() then avisar("abra o Leilão primeiro.") return end
    if postando then avisar("espere o anúncio anterior terminar.") return end
    -- Segundo clique de um anuncio que o jogo pediu para confirmar.
    if aguardando and aguardando.item.id == item.id and GetTime() - aguardando.quando <= 20 then
        local a = aguardando
        aguardando = nil
        local ok
        if a.mercadoria then ok = pcall(ah.ConfirmPostCommodity, a.loc, a.dur, a.qtd, a.preco)
        else ok = pcall(ah.ConfirmPostItem, a.loc, a.dur, a.qtd, nil, a.preco) end
        if not ok then avisar("o jogo recusou o anúncio de " .. item.nome .. ".") return end
        L.Acompanhar(a)
        return
    end
    aguardando = nil
    -- Enquanto a pessoa anuncia, o Guia para de pesquisar sozinho (senao o Leilao vive ocupado).
    pausarPesquisas(8)
    local okR, pronto = pcall(ah.IsThrottledMessageSystemReady)
    if okR and pronto == false then
        local agora = GetTime()
        if not L._avisoOcupado or agora - L._avisoOcupado > 5 then
            L._avisoOcupado = agora
            avisar("o Leilão está terminando uma pesquisa. Pausei as pesquisas do Guia: clique de novo.")
        end
        return
    end
    local loc = localDe(item)
    if not loc then avisar("o item saiu do lugar. Feche e abra o Leilão.") return end

    local v = L.PrecoAgora(item)
    if not v then
        item.doClique = true
        L.Pesquisar({ item }, true)
        avisar("vendo o preço de agora de " .. item.nome .. ". Clique de novo em 1 segundo.")
        atualizarDepois()
        return
    end
    local preco, como = precoPara(item, v)
    if not preco then
        if not v.respondeu then
            tentativas[item.id] = nil
            item.doClique = true
            L.Pesquisar({ item }, true)
            avisar("o Leilão não respondeu sobre " .. item.nome .. ". Vendo de novo, clique em 1 segundo.")
        else
            avisar("sem preço para " .. item.nome .. ".")
        end
        return
    end
    if math.floor(preco * 0.95) <= (item.lojaCada or 0) then
        avisar(item.nome .. ": agora o Leilão paga menos que o NPC (" .. moedas(item.lojaCada or 0) .. "). Venda no NPC.")
        return
    end
    -- Alguem vendendo muito barato: pede um segundo clique antes de acompanhar.
    local bruto = item.leilaoBruto
    if v.preco and not v.meu and bruto and bruto > 0 and preco < bruto * 0.6 then
        local antes = confirmarBarato[item.id]
        if not antes or (GetTime() - antes) > 15 then
            confirmarBarato[item.id] = GetTime()
            avisar(item.nome .. ": alguém está vendendo por " .. moedas(v.preco) .. ", bem abaixo do normal ("
                .. moedas(bruto) .. "). Clique de novo em até 15 s para anunciar assim mesmo, ou espere o preço voltar.")
            return
        end
        confirmarBarato[item.id] = nil
    end
    postar(item, loc, ehMercadoria(loc), preco, como)
end

-- Preco que o Guia anunciaria, visto no Leilao na ultima hora (nil se nao viu).
-- Menor preco anunciado agora no Leilao (visto por voce na ultima hora), sem tirar a taxa.
function L.Agora(id)
    local v = id and vivo[id]
    if v and v.preco and v.preco > 0 and GetTime() - (v.quando or 0) <= 3600 then return v.preco end
end

-- Um amigo viu o item depois de voce? O preco do grupo guarda sempre o mais novo (o seu entra como "você"),
-- entao basta ver de quem e. Compara hora do servidor com hora do servidor.
function L.AmigoMaisNovo(id)
    local p, _, de = L.DoGrupo(id)
    return p ~= nil and de ~= "você"
end

function L.Visto(id)
    local v = id and visto[id]
    if v and GetTime() - v.quando <= 3600 then return v.anuncio, v.mercado or v.anuncio end
end

function L.LimparPesquisas()
    fila, pesquisa, postando, aguardando = {}, nil, nil, nil
    vivo, tentativas, conhecidos = {}, {}, {}
end

------------------------------------------------------------------------
-- Caderno de vendas: o que voce tem anunciado no Leilao, se alguem vende mais barato
-- e o botao Baixar meu preco. Guardado em MagoGuiaCharDB.caderno para ver fora do Leilao.
------------------------------------------------------------------------
local meus = {}               -- id -> { id, nome, cada, qtd, leiloes = {auctionID...}, chave, mercadoria, vendidos, valorVendido }
local avisadoBarato = {}      -- id -> preco dos outros ja avisado no chat (avisa uma vez por preco)
local baixarPedido = {}       -- id -> momento do primeiro clique em Baixar meu preco

-- Por personagem: cada um tem os proprios anuncios.
local function caderno()
    if type(MagoGuiaCharDB) ~= "table" then MagoGuiaCharDB = {} end
    if type(MagoGuiaCharDB.caderno) ~= "table" then MagoGuiaCharDB.caderno = {} end
    return MagoGuiaCharDB.caderno
end

local function nomeDe(id, link)
    local nome = link and link:match("%[(.-)%]")
    if not nome and ns.Dinheiro and ns.Dinheiro.NomeItem then nome = ns.Dinheiro.NomeItem(id) end
    return nome or ("item " .. tostring(id))
end

-- Le os seus anuncios (o jogo responde OWNED_AUCTIONS_UPDATED depois de QueryOwnedAuctions).
function L.LerMeusAnuncios()
    local ah = C_AuctionHouse
    if not ah or not ah.GetNumOwnedAuctions then return end
    local okN, n = pcall(ah.GetNumOwnedAuctions)
    if not okN or type(n) ~= "number" then return end
    local VENDIDO = (Enum and Enum.AuctionStatus and Enum.AuctionStatus.Sold) or 1
    local novos = {}
    for k = 1, n do
        local ok, info = pcall(ah.GetOwnedAuctionInfo, k)
        local chave = ok and type(info) == "table" and info.itemKey
        local id = chave and chave.itemID
        if id then
            local m = novos[id]
            if not m then
                local okC, st = pcall(ah.GetItemKeyInfo, chave)
                m = { id = id, nome = nomeDe(id, info.itemLink), qtd = 0, vendidos = 0, valorVendido = 0, leiloes = {}, chave = chave,
                    mercadoria = (okC and type(st) == "table" and st.isCommodity) and true or false }
                novos[id] = m
            end
            local qtd = info.quantity or 1
            local cada = info.buyoutAmount
            if info.status == VENDIDO then
                m.vendidos = m.vendidos + qtd
                m.valorVendido = m.valorVendido + (cada or 0) * qtd
            else
                m.qtd = m.qtd + qtd
                m.leiloes[#m.leiloes + 1] = info.auctionID
                if cada and (not m.cada or cada < m.cada) then m.cada = cada end
            end
        end
    end
    meus = novos
    -- Guarda para ver fora do Leilao (sem os ids de leilao, que so valem com ele aberto).
    local c = caderno()
    if c then
        for id in pairs(c) do c[id] = nil end
        for id, m in pairs(novos) do
            local velho = vivo[id]
            c[id] = { nome = m.nome, cada = m.cada, qtd = m.qtd, vendidos = m.vendidos, valorVendido = m.valorVendido,
                outros = velho and velho.outros, quando = GetServerTime and GetServerTime() or 0 }
        end
    end
    -- Pesquisa o preco de agora de cada item anunciado (para saber se venderam mais barato).
    local busca = {}
    for _, m in pairs(novos) do
        if m.qtd > 0 then busca[#busca + 1] = { id = m.id, nome = m.nome, chave = m.chave, mercadoria = m.mercadoria } end
    end
    if #busca > 0 then L.Pesquisar(busca) end
    for id in pairs(novos) do L.ConferirAnuncio(id) end   -- os que ja tinham preco de agora
    atualizarDepois()
end

function L.PedirMeusAnuncios()
    local ah = C_AuctionHouse
    if ah and ah.QueryOwnedAuctions and leilaoAbertoAgora() then
        pcall(ah.QueryOwnedAuctions, { { sortOrder = 0, reverseSort = false } })
    end
end

-- Situacao de um anuncio: "barato" (alguem vende abaixo), "ok" (o seu e o mais barato), nil (sem dado).
local function situacao(m, outros)
    if not m.cada or m.qtd <= 0 then return nil end
    -- Concorrente de verdade: ignora anuncio solto a preco de lixo.
    local v = vivo[m.id]
    local justo = v and precoJusto(v.faixas)
    if justo then outros = justo end
    -- O seu ja esta no piso (85% do normal): baixar mais quebraria o mercado. Nao avisa.
    local piso = pisoDe(m.id)
    if piso and m.cada <= piso then return "ok" end
    if outros and outros < m.cada then return "barato" end
    if outros or (vivo[m.id] and vivo[m.id].respondeu) then return "ok" end
end

-- Depois de cada pesquisa: guarda o preco dos outros e avisa no chat uma vez.
function L.ConferirAnuncio(id)
    local m = meus[id]
    local v = vivo[id]
    if not m or not v then return end
    local c = caderno()
    if c and c[id] then c[id].outros = v.outros; c[id].quando = GetServerTime and GetServerTime() or 0 end
    local concorre = precoJusto(v.faixas) or v.outros
    if situacao(m, v.outros) == "barato" and avisadoBarato[id] ~= concorre and ns.Ligado("anuncios") then
        avisadoBarato[id] = concorre
        avisar("alguém está vendendo " .. m.nome .. " por " .. moedas(concorre) .. ", mais barato que os seus "
            .. moedas(m.cada) .. ". Veja na aba Anúncios do Mercado.")
    end
end

function L.MeusAnuncios() return meus end

-- Baixar meu preco: cancela o anuncio (o jogo cobra a taxa de cancelar) e o item volta pelo correio.
-- Pede um segundo clique antes, dizendo quanto custa.
function L.BaixarPreco(id)
    local ah = C_AuctionHouse
    local m = meus[id]
    if not m or #m.leiloes == 0 then avisar("esse anúncio não está mais no Leilão.") return end
    if not leilaoAbertoAgora() then avisar("abra o Leilão primeiro.") return end
    local leilao = m.leiloes[1]
    local okP, pode = pcall(ah.CanCancelAuction, leilao)
    if okP and pode == false then avisar("o jogo não deixa cancelar esse anúncio agora.") return end
    local okT, custo = pcall(ah.GetCancelCost, leilao)
    custo = (okT and type(custo) == "number") and custo or 0
    local antes = baixarPedido[id]
    if not antes or (GetTime() - antes) > 15 then
        baixarPedido[id] = GetTime()
        avisar("Baixar o preço de " .. m.nome .. ": o Guia cancela o seu anúncio"
            .. (custo > 0 and (" (o Leilão cobra " .. moedas(custo) .. " para cancelar)") or "")
            .. " e o item volta pelo correio. Depois é só anunciar de novo pela aba Vender, que sai logo abaixo do mais barato. "
            .. "Clique de novo em até 15 s para confirmar.")
        return
    end
    baixarPedido[id] = nil
    if GetMoney and custo > 0 and GetMoney() < custo then avisar("você não tem " .. moedas(custo) .. " para cancelar.") return end
    local ok = pcall(ah.CancelAuction, leilao)
    if not ok then avisar("o jogo recusou cancelar o anúncio de " .. m.nome .. ".") return end
    table.remove(m.leiloes, 1)
    avisar("anúncio de " .. m.nome .. " cancelado. Pegue o item na caixa de correio e anuncie de novo pela aba Vender."
        .. (#m.leiloes > 0 and (" Você ainda tem " .. #m.leiloes .. " anúncio(s) dele: clique em Baixar preço de novo para o próximo.") or ""))
    if C_Timer then C_Timer.After(1, L.PedirMeusAnuncios) end
end

------------------------------------------------------------------------
-- Painel: um sistema so de linhas (icone, nome, detalhe, valor) e titulos de secao.
-- Nada de texto corrido: o detalhe completo aparece ao passar o mouse.
------------------------------------------------------------------------
local VERDE = "|cff66ff66"
local CINZA = "|cff9a9aa2"
local DOURADO = "|cffffc740"
local VERDE_LOJA = "|cff4dd966"
local LILAS = "|cffc080ff"
local AMARELO = "|cffffd100"
local TURQUESA = "|cff59d9d9"
local CORES_RECEITA = { laranja = "|cffff8040", amarela = "|cffffff00", verde = "|cff40c040" }
local ICONE_PROF = {
    [197] = "Interface\\Icons\\Trade_Tailoring", [333] = "Interface\\Icons\\Trade_Engraving",
    [185] = "Interface\\Icons\\INV_Misc_Food_15", [129] = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
}
local MARGEM = 12
local TOPO_CONTEUDO = -58

local function leilaoAberto()
    local ah = _G.AuctionHouseFrame
    return ah and ah.IsShown and ah:IsShown() and true or false
end

local function iconeItem(id)
    if id and C_Item and C_Item.GetItemIconByID then
        local ok, t = pcall(C_Item.GetItemIconByID, id)
        if ok and t then return t end
    end
    return 134400
end

local function alturaDe(fs)
    local ok, h = pcall(fs.GetStringHeight, fs)
    return (ok and type(h) == "number" and h > 0) and h or 12
end

local function botaoAba(pai, E, rotulo, largura, aoClicar)
    local b = CreateFrame("Button", nil, pai)
    b:SetSize(largura, 20)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    E.cor(hl, 1, 0.85, 0.4, 0.10)
    b.linha = b:CreateTexture(nil, "ARTWORK")
    b.linha:SetHeight(2)
    b.linha:SetPoint("BOTTOMLEFT")
    b.linha:SetPoint("BOTTOMRIGHT")
    E.cor(b.linha, E.OURO[1], E.OURO[2], E.OURO[3], 1)
    b.rotulo = E.texto(b, "GameFontHighlightSmall", largura)
    b.rotulo:SetPoint("CENTER", 0, 1)
    b.rotulo:SetJustifyH("CENTER")
    b.rotulo:SetText(rotulo)
    b:SetScript("OnClick", aoClicar)
    return b
end

local function marcar(b, ativo)
    b.linha:SetShown(ativo)
    if ativo then b.rotulo:SetTextColor(1, 0.82, 0.35) else b.rotulo:SetTextColor(0.6, 0.6, 0.66) end
end

local function criarLinha(E)
    local b = CreateFrame("Button", nil, painel)
    b:SetSize(LARGURA - 2 * MARGEM + 4, ALT_LINHA)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    E.cor(hl, 1, 0.85, 0.4, 0.08)
    b.icone = b:CreateTexture(nil, "ARTWORK")
    b.icone:SetSize(26, 26)
    b.icone:SetPoint("LEFT", 2, 0)
    b.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.nome = E.texto(b, "GameFontHighlightSmall", 220)
    b.nome:SetPoint("TOPLEFT", b.icone, "TOPRIGHT", 8, -1)
    if b.nome.SetWordWrap then b.nome:SetWordWrap(false) end
    b.sub = E.texto(b, "GameFontDisableSmall", 206)
    b.sub:SetPoint("BOTTOMLEFT", b.icone, "BOTTOMRIGHT", 8, 1)
    if b.sub.SetWordWrap then b.sub:SetWordWrap(false) end
    b.valor = E.texto(b, "GameFontHighlightSmall", 96)
    b.valor:SetPoint("TOPRIGHT", -4, -4)
    b.valor:SetJustifyH("RIGHT")
    b.valor2 = E.texto(b, "GameFontDisableSmall", 118)
    b.valor2:SetPoint("BOTTOMRIGHT", -4, 4)
    b.valor2:SetJustifyH("RIGHT")
    if b.valor2.SetWordWrap then b.valor2:SetWordWrap(false) end   -- texto da direita nunca quebra (ficava por cima)
    b.botao = CreateFrame("Button", nil, b, "UIPanelButtonTemplate")
    b.botao:SetSize(96, 22)
    b.botao:SetPoint("RIGHT", -2, 0)
    b.botao:SetScript("OnClick", function(self) local d = self:GetParent().dados; if d and d.aoBotao then d.aoBotao() end end)
    b.botao:Hide()
    b:SetScript("OnClick", function(self) if self.dados and self.dados.clique then self.dados.clique() end end)
    b:SetScript("OnEnter", function(self)
        local d = self.dados
        if not d or not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if d.bolsa then
            pcall(GameTooltip.SetBagItem, GameTooltip, d.bolsa, d.espaco)
        elseif d.itemID then
            pcall(GameTooltip.SetItemByID, GameTooltip, d.itemID)
        else
            GameTooltip:AddLine(d.titulo or "", 1, 0.82, 0.35)
        end
        if d.dica then
            GameTooltip:AddLine(" ")
            for _, l in ipairs(d.dica) do GameTooltip:AddLine(l, 1, 1, 1, true) end
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:Hide()
    return b
end

local function criarSecao(E)
    local f = CreateFrame("Frame", nil, painel)
    f:SetSize(LARGURA - 2 * MARGEM, 18)
    f.texto = E.texto(f, "GameFontNormalSmall", nil, E.OURO[1], E.OURO[2], E.OURO[3])
    f.texto:SetPoint("LEFT", 0, 0)
    f.extra = E.texto(f, "GameFontDisableSmall", nil)
    f.extra:SetPoint("LEFT", f.texto, "RIGHT", 6, 0)
    f.fio = f:CreateTexture(nil, "ARTWORK")
    f.fio:SetHeight(1)
    f.fio:SetPoint("LEFT", f.extra, "RIGHT", 6, 0)
    f.fio:SetPoint("RIGHT", 0, 0)
    E.cor(f.fio, E.OURO[1], E.OURO[2], E.OURO[3], 0.25)
    f:Hide()
    return f
end

local function criar()
    local E = ns.Janela and ns.Janela.estilo
    if not E then return end
    painel = CreateFrame("Frame", "MagoGuiaLeilao", UIParent)
    painel:SetWidth(LARGURA)
    painel:SetFrameStrata("HIGH")
    painel:SetClampedToScreen(true)
    painel:SetMovable(true)
    painel:EnableMouse(true)
    painel:RegisterForDrag("LeftButton")
    painel:SetScript("OnDragStart", function(self) self:StartMoving() end)
    painel:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    painel:Hide()
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "MagoGuiaLeilao") end
    local fundo = painel:CreateTexture(nil, "BACKGROUND", nil, 1)
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    E.moldura(painel, E.OURO[1], E.OURO[2], E.OURO[3], 0.9)

    local titulo = E.texto(painel, "GameFontNormal", nil, E.OURO[1], E.OURO[2], E.OURO[3])
    titulo:SetPoint("TOPLEFT", MARGEM, -10)
    titulo:SetText(ns.Janela.TituloDe and ns.Janela.TituloDe("MERCADO") or "MERCADO")
    painel.titulo = titulo
    painel.idade = E.texto(painel, "GameFontDisableSmall", nil)
    painel.idade:SetPoint("TOPRIGHT", -60, -12)
    -- Nunca passa por cima do titulo: o que nao couber termina em "..."
    painel.idade:SetPoint("TOPLEFT", titulo, "TOPRIGHT", 10, -2)
    if painel.idade.SetWordWrap then painel.idade:SetWordWrap(false) end
    if ns.Opcoes and ns.Opcoes.BotaoEngrenagem then
        -- Mesmo tamanho e estilo do X do jogo, com um respiro entre os dois.
        local eng = ns.Opcoes.BotaoEngrenagem(painel, 20, "painel")
        eng:SetPoint("TOPRIGHT", -30, -4)
    end
    painel.idade:SetJustifyH("RIGHT")
    local fechar = CreateFrame("Button", nil, painel, "UIPanelCloseButton")
    fechar:SetSize(22, 22)
    fechar:SetPoint("TOPRIGHT", -3, -3)
    fechar:SetScript("OnClick", function() painel:Hide() end)

    abas = {}
    local nomes = { { "bolsa", "Vender" }, { "prof", "Subir profissão" }, { "mat", "Materiais" }, { "anuncios", "Anúncios" } }
    local larg = math.floor((LARGURA - 2 * MARGEM) / #nomes)
    for k, par in ipairs(nomes) do
        local b = botaoAba(painel, E, par[2], larg - 6, function() aba = par[1]; L.Atualizar() end)
        b:SetPoint("TOPLEFT", MARGEM + (k - 1) * larg, -30)
        abas[par[1]] = b
    end
    local base = painel:CreateTexture(nil, "ARTWORK")
    base:SetHeight(1)
    base:SetPoint("TOPLEFT", MARGEM, -50)
    base:SetPoint("TOPRIGHT", -MARGEM, -50)
    E.cor(base, 1, 1, 1, 0.08)

    -- Escolha da profissao: ate quatro icones (as profissoes do personagem), o escolhido aceso.
    subAbas = {}
    for k = 1, 4 do
        local b = CreateFrame("Button", nil, painel)
        b:SetSize(30, 30)
        b:SetPoint("TOPLEFT", MARGEM + (k - 1) * 36, TOPO_CONTEUDO - 4)
        b.icone = b:CreateTexture(nil, "ARTWORK")
        b.icone:SetAllPoints()
        b.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.borda = b:CreateTexture(nil, "OVERLAY")
        b.borda:SetPoint("TOPLEFT", -2, 2)
        b.borda:SetPoint("BOTTOMRIGHT", 2, -2)
        E.cor(b.borda, E.OURO[1], E.OURO[2], E.OURO[3], 0.35)
        b.borda:SetDrawLayer("BACKGROUND", 3)
        b:SetScript("OnClick", function(self) if self.prof then profEscolhida = self.prof.linha; L.Atualizar() end end)
        b:SetScript("OnEnter", function(self)
            if not self.prof then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:AddLine(self.prof.nome, 1, 0.82, 0.35); GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        subAbas[k] = b
    end

    -- Cabecalho da profissao: nome, nivel e barra de progresso.
    cabecalho = CreateFrame("Frame", nil, painel)
    cabecalho:SetSize(LARGURA - 2 * MARGEM - 150, 30)
    cabecalho:SetPoint("TOPLEFT", MARGEM + 150, TOPO_CONTEUDO - 4)
    cabecalho.nome = E.texto(cabecalho, "GameFontHighlightSmall", LARGURA - 2 * MARGEM - 150)
    cabecalho.nome:SetPoint("TOPLEFT", 0, -1)
    cabecalho.barraFundo = cabecalho:CreateTexture(nil, "ARTWORK")
    cabecalho.barraFundo:SetHeight(6)
    cabecalho.barraFundo:SetPoint("BOTTOMLEFT", 0, 4)
    cabecalho.barraFundo:SetPoint("BOTTOMRIGHT", 0, 4)
    E.cor(cabecalho.barraFundo, 1, 1, 1, 0.08)
    cabecalho.barra = cabecalho:CreateTexture(nil, "OVERLAY")
    cabecalho.barra:SetHeight(6)
    cabecalho.barra:SetPoint("BOTTOMLEFT", 0, 4)
    E.cor(cabecalho.barra, E.OURO[1], E.OURO[2], E.OURO[3], 0.9)
    cabecalho:Hide()

    linhas, secoes = {}, {}
    for k = 1, MAX_LINHAS do linhas[k] = criarLinha(E) end
    for k = 1, MAX_SECOES do secoes[k] = criarSecao(E) end

    botaoTodos = CreateFrame("Button", nil, painel, "UIPanelButtonTemplate")
    botaoTodos:SetSize(LARGURA - 2 * MARGEM, 24)
    botaoTodos:SetScript("OnClick", function() if itensAtuais[1] then L.Anunciar(itensAtuais[1]) end end)

    resumo = E.texto(painel, "GameFontHighlightSmall", LARGURA - 2 * MARGEM)
end

local function idadeTexto()
    -- Com o Leilao aberto, o que vale e o preco lido agora.
    if leilaoAberto() then
        if pesquisa or #fila > 0 then return "|cffffd100lendo o Leilão...|r" end
        for _, v in pairs(vivo) do
            if v.respondeu and GetTime() - v.quando <= VALIDADE then return "|cff66ff66preços de agora|r" end
        end
    end
    local meu, dele = ns.Dinheiro.TempoPrecos()
    local t = math.max(meu or 0, dele or 0)
    local tg, de = L.GrupoMaisNovo()
    local doAmigo = tg and tg > t
    if doAmigo then t = tg end
    if t <= 0 or not GetServerTime then return "" end
    local min = math.floor((GetServerTime() - t) / 60)
    -- Curto: o topo do Mercado tem pouco espaco (antes cortava em "preços de 12 min atrás...").
    local quem = (doAmigo and de and de ~= "você") and (" (" .. de .. ")") or ""
    if doAmigo and min < 1 then return "|cff66ff66preços de agora|r" .. quem end
    if min < 60 then return "preços há " .. math.max(min, 0) .. " min" .. quem end
    if min < 2880 then return "preços há " .. math.floor(min / 60) .. " h" .. quem end
    return "preços há " .. math.floor(min / 1440) .. " dias"
end

-- Montagem: cada aba chama secao() e linha() em ordem; o painel cresce sozinho.
local montagem
local function comecar(y) montagem = { y = y, l = 0, s = 0 } end

local function secao(texto, extra)
    if montagem.s >= MAX_SECOES then return end
    montagem.s = montagem.s + 1
    local f = secoes[montagem.s]
    montagem.y = montagem.y - 6
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", MARGEM, montagem.y)
    f.texto:SetText(texto)
    f.extra:SetText(extra or "")
    f:Show()
    montagem.y = montagem.y - 20
end

local function linha(d)
    if montagem.l >= MAX_LINHAS then return false end
    montagem.l = montagem.l + 1
    local b = linhas[montagem.l]
    b.dados = d
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", MARGEM - 2, montagem.y)
    b.icone:SetTexture(d.icone or 134400)
    b.icone:SetDesaturated(d.apagado and true or false)
    b.nome:SetText(d.nome or "")
    b.sub:SetText(d.sub or "")
    b.valor:SetText(d.valor or "")
    b.valor2:SetText(d.valor2 or "")
    if d.botao then b.botao:SetText(d.botao); b.botao:Show() else b.botao:Hide() end
    b:Show()
    montagem.y = montagem.y - ALT_LINHA
    return true
end

local function textoFinal(t)
    if not t or t == "" then return end
    montagem.y = montagem.y - 8
    resumo:SetText(t)
    resumo:ClearAllPoints()
    resumo:SetPoint("TOPLEFT", MARGEM, montagem.y)
    resumo:Show()
    montagem.y = montagem.y - alturaDe(resumo)
end

------------------------------------------------------------------------
-- Aba Bolsa
------------------------------------------------------------------------
local DESTINO = { LEILAO = DOURADO .. "Leilão|r", VENDER = VERDE_LOJA .. "NPC|r", DESENCANTAR = LILAS .. "Desencantar|r" }

local function abaBolsa()
    local nivel = UnitLevel and UnitLevel("player") or 1
    local ok, r = pcall(ns.Itens.Analisar, nivel)
    if not ok or type(r) ~= "table" then return end
    local aberto = leilaoAberto() and ns.Ligado("leilao")

    local grupos = { LEILAO = {}, DESENCANTAR = {}, VENDER = {}, BANCO = {} }
    local totalLoja, totalMelhor = 0, 0
    local function por(lista, destino, valorDe)
        for _, x in ipairs(lista or {}) do
            local v = valorDe(x)
            if v then
                x.destino, x.valorTotal = destino, v
                local g = grupos[destino]
                g[#g + 1] = x
                -- O que vai para o banco nao entra no total de hoje.
                if destino ~= "BANCO" then
                    totalLoja = totalLoja + (x.lojaCada or 0) * (x.qtd or 1)
                    totalMelhor = totalMelhor + v
                end
            end
        end
    end
    por(r.leilao, "LEILAO", function(x) return x.leilaoBruto and (x.leilaoCada or 0) * (x.qtd or 1) end)
    por(r.desencantar, "DESENCANTAR", function(x) return (x.desencanto or 0) * (x.qtd or 1) end)
    por(r.vender, "VENDER", function(x) return (x.lojaCada or 0) * (x.qtd or 1) end)
    por(r.banco, "BANCO", function(x) return (x.normalCada or 0) * (x.qtd or 1) end)
    -- Com o preco de agora, a taxa para anunciar come o lucro: o item vai para o NPC no painel tambem,
    -- igual ao que o chat diz (antes o painel continuava mandando anunciar).
    if aberto and ns.Dinheiro and ns.Dinheiro.Deposito then
        local fica = {}
        for _, x in ipairs(grupos.LEILAO) do
            local preco = L.PrecoPara(x)
            local loja = x.lojaCada or 0
            if preco and loja > 0 and math.floor(preco * 0.95) - ns.Dinheiro.Deposito(x.id, loja) <= loja then
                x.destino, x.valorTotal, x.semLucro = "VENDER", loja * (x.qtd or 1), true
                grupos.VENDER[#grupos.VENDER + 1] = x
            else
                fica[#fica + 1] = x
            end
        end
        grupos.LEILAO = fica
    end
    for _, g in pairs(grupos) do table.sort(g, function(a, b) return a.valorTotal > b.valorTotal end) end
    itensAtuais = grupos.LEILAO

    local function soma(g) local t = 0 for _, x in ipairs(g) do t = t + x.valorTotal end return t end
    local ordem = {
        { "LEILAO", DOURADO .. "VENDA NO LEILÃO|r", aberto and "clique no item para anunciar" or "quando passar no Leilão" },
        { "DESENCANTAR", LILAS .. "DESENCANTE|r", nil },
        { "VENDER", VERDE_LOJA .. "VENDA NO NPC|r", nil },
        { "BANCO", TURQUESA .. "GUARDE NO BANCO|r", "preço baixo hoje, costuma subir" },
    }
    local algum = false
    local totalAgora = 0
    -- Lucro garantido no topo: comprar no Leilao e vender no NPC na hora.
    if aberto then
        local lucro = L.LucroGarantido()
        if #lucro > 0 then
            algum = true
            secao(VERDE .. "LUCRO GARANTIDO|r", CINZA .. "compre no Leilão e venda no NPC|r")
            for _, x in ipairs(lucro) do
                local nome = (ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(x.id)) or ("item " .. x.id)
                local okI, _, _, _, _, icone = pcall(C_Item.GetItemInfoInstant, x.id)
                local d = {
                    icone = okI and icone or nil,
                    nome = nome .. (x.qtd > 1 and (CINZA .. "  x" .. x.qtd .. "|r") or ""),
                    sub = CINZA .. "compre até " .. moedas(x.preco) .. ", NPC paga " .. moedas(x.npc) .. "|r",
                    valor = VERDE .. "+" .. moedas(x.total) .. "|r",
                    dica = { "Está no Leilão mais barato do que o NPC paga.", "Clique para abrir no Leilão. Compre até "
                        .. moedas(x.preco) .. " cada e venda no NPC: sobram " .. moedas(x.total) .. " no total." },
                }
                d.clique = function() L.PesquisarNoLeilao(nome, x.id, x.preco) end
                if not linha(d) then break end
            end
        end
    end
    for _, o in ipairs(ordem) do
        local g = grupos[o[1]]
        if #g > 0 then
            algum = true
            secao(o[2], o[3] and (CINZA .. o[3] .. "|r") or "")
            for _, x in ipairs(g) do
                local qtd = x.qtd or 1
                local d = {
                    icone = x.textura, bolsa = x.bolsa, espaco = x.espaco,
                    nome = x.nome .. (qtd > 1 and (CINZA .. "  x" .. qtd .. "|r") or ""),
                    valor = VERDE .. moedas(x.valorTotal) .. "|r",
                }
                local rende = x.valorTotal
                if o[1] == "LEILAO" and aberto then
                    local preco = L.PrecoPara(x)
                    if preco and math.floor(preco * 0.95) <= (x.lojaCada or 0) then
                        d.sub = AMARELO .. "agora vale mais no NPC|r"
                        d.apagado = true
                        rende = (x.lojaCada or 0) * qtd
                        d.valor = VERDE_LOJA .. moedas(rende) .. "|r"
                    elseif preco then
                        -- Um preco grande (o de anunciar) e, escrito embaixo, quanto voce recebe.
                        rende = math.floor(preco * qtd * 0.95)
                        d.valor = DOURADO .. moedas(preco) .. "|r"
                        d.valor2 = qtd > 1 and "cada" or ""
                        d.sub = CINZA .. "você recebe " .. moedas(rende) .. "|r"
                    elseif L.Buscando(x) then
                        d.sub = CINZA .. "vendo o preço de agora...|r"
                    else
                        d.sub = CINZA .. "clique para ver o preço|r"
                    end
                elseif o[1] == "BANCO" then
                    d.sub = CINZA .. "hoje " .. moedas((x.leilaoCada or 0) * qtd) .. "|r"
                    d.valor = TURQUESA .. moedas(x.valorTotal) .. "|r"
                    d.valor2 = "normal"
                    d.dica = { "O preço está baixo hoje, mas este item vende bem. Guarde no banco: o Guia avisa quando ele subir." }
                    rende = 0
                elseif x.semLucro then
                    d.sub = CINZA .. "a taxa do Leilão come o lucro|r"
                else
                    d.sub = ""
                end
                totalAgora = totalAgora + rende
                if o[1] == "LEILAO" then
                    d.dica = { aberto and "Clique para anunciar logo abaixo do menor preço que está no Leilão agora." or "Guarde até passar no Leilão." }
                    if aberto then d.clique = function() L.Anunciar(x) end end
                end
                if not linha(d) then break end
            end
        end
    end

    if not algum then
        textoFinal(CINZA .. "Nada para vender na bolsa agora.|r")
        return
    end
    if aberto and #grupos.LEILAO > 0 then
        montagem.y = montagem.y - 8
        local primeiro = grupos.LEILAO[1]
        local preco = L.PrecoPara(primeiro)
        if preco then
            botaoTodos:SetText("Anunciar " .. primeiro.nome .. " a " .. moedas(preco))
        elseif L.Buscando(primeiro) then
            botaoTodos:SetText("Vendo o preço de agora...")
        else
            botaoTodos:SetText("Ver o preço de " .. primeiro.nome)
        end
        botaoTodos:ClearAllPoints()
        botaoTodos:SetPoint("TOPLEFT", MARGEM, montagem.y)
        botaoTodos:Show()
        montagem.y = montagem.y - 24
    end
    if aberto and (#grupos.LEILAO > 0 or #grupos.BANCO > 0) and C_Timer then
        -- O que o arquivo manda guardar tambem e conferido: se o preco de agora estiver bom, vira Leilao.
        local conferir = {}
        for _, x in ipairs(grupos.LEILAO) do conferir[#conferir + 1] = x end
        for _, x in ipairs(grupos.BANCO) do conferir[#conferir + 1] = x end
        C_Timer.After(0.1, function() L.Pesquisar(conferir) end)
    end
    if totalAgora > totalLoja then
        textoFinal("Você recebe: " .. VERDE .. moedas(totalAgora) .. "|r" .. CINZA .. "   (tudo no NPC: " .. moedas(totalLoja) .. ")|r")
    end
end

------------------------------------------------------------------------
-- Aba Profissoes
------------------------------------------------------------------------
-- O que a cor da receita quer dizer, em palavras.
local CHANCE_TEXTO = { laranja = "ganha ponto sempre", amarela = "quase sempre ganha ponto", verde = "às vezes ganha ponto" }

local function dicaReceita(x)
    local Din = ns.Dinheiro
    local t = {}
    for _, m in ipairs(x.mats or {}) do
        t[#t + 1] = m.n .. "x " .. (Din.NomeItem(m.id) or "?") .. "  " .. CINZA .. (m.onde == "loja" and "NPC " or "Leilão ")
            .. moedas((m.cada or 0) * m.n) .. "|r" .. (m.tem > 0 and (VERDE .. "  você tem " .. m.tem .. "|r") or "")
    end
    t[#t + 1] = " "
    if x.cor and CHANCE_TEXTO[x.cor] then t[#t + 1] = (CORES_RECEITA[x.cor] or "") .. "Hoje esta receita " .. CHANCE_TEXTO[x.cor] .. ".|r" end
    t[#t + 1] = "Custo dos materiais: " .. moedas(x.custo)
    if x.revenda > 0 then
        t[#t + 1] = "Você recupera " .. moedas(x.revenda) .. " vendendo o que fizer " .. (x.vendeLeilao and "no Leilão." or "no NPC.")
        if x.revenda >= x.custo then t[#t + 1] = VERDE .. "A venda paga todo o material: subir com esta receita não custa nada.|r" end
    end
    if x.aprender > 0 then t[#t + 1] = AMARELO .. "Aprenda no instrutor: " .. moedas(x.aprender) .. "|r" end
    if x.pode and x.pode > 0 then t[#t + 1] = VERDE .. "Dá para fazer " .. x.pode .. " agora.|r" end
    return t
end

local function resumoMats(x)
    local Din = ns.Dinheiro
    local m = x.mats and x.mats[1]
    if not m then return "" end
    local t = "usa " .. m.n .. " " .. (Din.NomeItem(m.id) or "?")
    local resto = #x.mats - 1
    if resto == 1 then t = t .. " e mais 1 material" elseif resto > 1 then t = t .. " e mais " .. resto .. " materiais" end
    return t
end

------------------------------------------------------------------------
-- Interesses: cada Guia conta no canal quais materiais a pessoa tem (bolsa, banco e outros personagens).
-- Quem abre o Leilao pesquisa os seus e os dos outros e manda os precos para todos.
-- Assim o aviso de alta chega na hora, mesmo quando quem abriu o Leilao nao tem o material.
------------------------------------------------------------------------
local interesses = {}         -- id -> ate quando vale (GetTime)
local MAX_INTERESSE = 40      -- no maximo tantas pesquisas a mais por abertura do Leilao
function L.AnotarInteresses(lista)
    local ate = GetTime() + 2 * 3600
    local n = 0
    for id in tostring(lista):gmatch("(%d+)") do
        n = n + 1
        if n > 40 then break end
        interesses[tonumber(id)] = ate
    end
end
function L.Interesses() return interesses end

-- Seus materiais que tem preco no Leilao, do mais valioso para o menos (no maximo 30).
function L.MeusMateriais()
    local Din = ns.Dinheiro
    local tab = Din and Din.PrecosProprios and Din.PrecosProprios()
    if not tab then return {} end
    local soma = {}
    for _, p in pairs((type(MagoGuiaDB) == "table" and MagoGuiaDB.posse) or {}) do
        for id, x in pairs(p.itens or {}) do
            if tab[id] and (x.n or 0) > 0 then soma[id] = (soma[id] or 0) + x.n * (tab[id][1] or 0) end
        end
    end
    local t = {}
    for id, v in pairs(soma) do t[#t + 1] = { id = id, v = v } end
    table.sort(t, function(a, b) return a.v > b.v end)
    local ids = {}
    for k = 1, math.min(30, #t) do ids[k] = t[k].id end
    return ids
end

local ultimoInteresse = -9999
function L.ContarInteresses(forcar)
    if not forcar and GetTime() - ultimoInteresse < 1800 then return false end
    local n = ns.Ligado("precos_todos") and numeroCanal()
    if not n or not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
    local ids = L.MeusMateriais()
    if #ids == 0 then return false end
    ultimoInteresse = GetTime()
    pcall(C_ChatInfo.SendAddonMessage, PREFIXO, "I:" .. minhaFaccao() .. ":" .. table.concat(ids, ","), "CHANNEL", n)
    return true
end

-- Ao abrir o Leilao: alem da bolsa, pesquisa seus materiais do banco e dos outros personagens
-- e os materiais que os outros jogadores do Guia tem.
local function listaInteresses()
    local ids, ja = {}, {}
    local function por(id) if id and not ja[id] and #ids < MAX_INTERESSE then ja[id] = true; ids[#ids + 1] = id end end
    if ns.Ligado and ns.Ligado("acoes") and MagoGuiaDB and MagoGuiaDB.acoes then por(MagoGuiaDB.acoes.id) end
    if not ns.Ligado or ns.Ligado("alta_aviso") then for _, id in ipairs(L.MeusMateriais()) do por(id) end end
    if ns.Ligado("precos_todos") or ns.Ligado("precos_grupo") then
        local agora = GetTime()
        for id, ate in pairs(interesses) do
            if ate < agora then interesses[id] = nil else por(id) end
        end
    end
    -- So mercadorias: item que nao empilha, ou que nunca respondeu a pesquisa (7 dias), fica de fora.
    local so = {}
    local sem = type(MagoGuiaDB) == "table" and MagoGuiaDB.semMercado or {}
    local agoraS = GetServerTime and GetServerTime() or 0
    for _, id in ipairs(ids) do
        local okS, pilha = pcall(C_Item.GetItemMaxStackCount, id)
        local recusado = sem[id] and agoraS - sem[id] < 7 * 86400
        if not (okS and pilha == 1) and not recusado then so[#so + 1] = id end
    end
    return so
end

------------------------------------------------------------------------
-- Atualizacao continua: com o Leilao aberto, o Guia repesquisa devagar os itens de interesse,
-- sempre o preco mais velho primeiro, e manda para o grupo. Regras para nao atrapalhar:
--  - so pesquisa quando a fila esta vazia e a pessoa ficou 10 s sem mexer no Leilao
--    (pesquisar, comprar, ou mover o mouse / rolar a lista em cima da janela do Leilao);
--  - nunca com a tela de comprar ou vender aberta;
--  - no maximo 1 pesquisa a cada 2 s, e so do item cujo preco (seu ou de um amigo) tem mais de 3 min;
--  - Leilao neutro: nao atualiza (o preco de la nao vale para a sua faccao).
------------------------------------------------------------------------
local FRESCO = 180
local RITMO = 2
local OCIOSO = 10
local ultimoCursor
local geracao = 0

-- Idade (em segundos) do preco mais novo que o Guia tem do item: o seu de agora ou o do grupo.
local function idadeDoPreco(id)
    local v = vivo[id]
    local idade = (v and v.respondeu) and (GetTime() - (v.quando or 0)) or math.huge
    local p, t = L.DoGrupo(id)
    if p and t then idade = math.min(idade, agoraServidor() - t) end
    return idade
end
function L.Fresco(id) return idadeDoPreco(id) <= FRESCO end

-- A pessoa esta comprando ou vendendo pela tela do jogo?
local function telaOcupada()
    local ah, modos = _G.AuctionHouseFrame, _G.AuctionHouseFrameDisplayMode
    local m = ah and ah.displayMode
    if not (m and modos) then return false end
    return m == modos.CommoditiesBuy or m == modos.ItemBuy or m == modos.CommoditiesSell or m == modos.ItemSell
end
L.TelaOcupada = telaOcupada

-- A pessoa pesquisou ou comprou: o Guia espera 10 s parado antes de voltar a pesquisar sozinho.
function L.PessoaUsou(motivo)
    if GetTime() >= pausaAte then diag("pausa", motivo or "?") end
    pausarPesquisas(OCIOSO)
end
local ganchos = {}
local function engatar(tab, nome)
    local chave = tostring(tab) .. nome
    if ganchos[chave] or type(tab) ~= "table" or type(tab[nome]) ~= "function" or not hooksecurefunc then return end
    if pcall(hooksecurefunc, tab, nome, function() L.PessoaUsou(nome) end) then ganchos[chave] = true end
end
-- So as acoes da propria pessoa: os metodos da tela do jogo (o Guia pesquisa direto, sem passar por eles)
-- e as compras (o Guia nunca compra).
function L.EngatarPessoa()
    local ah = _G.AuctionHouseFrame
    engatar(ah, "QueryItem")
    if ah and ah.HookScript and not ganchos.roda then
        -- Rolar a lista com a roda do mouse (sem mover o cursor) tambem conta.
        if pcall(ah.HookScript, ah, "OnMouseWheel", function() L.PessoaUsou("roda") end) then ganchos.roda = true end
    end
    engatar(ah, "SendBrowseQuery")
    for _, nome in ipairs({ "StartCommoditiesPurchase", "ConfirmCommoditiesPurchase", "PlaceBid" }) do engatar(C_AuctionHouse, nome) end
end

-- Mouse mexendo (ou rolando) em cima da janela do Leilao conta como a pessoa usando.
local function conferirMouse()
    local ah = _G.AuctionHouseFrame
    if not (GetCursorPosition and MouseIsOver and ah) then return end
    local okP, x, y = pcall(GetCursorPosition)
    if not okP or not x then return end
    local pos = math.floor(x) .. ":" .. math.floor(y)
    local okM, emCima = pcall(MouseIsOver, ah)
    if ultimoCursor and pos ~= ultimoCursor and okM and emCima then L.PessoaUsou("mouse") end
    ultimoCursor = pos
end

local function passoDeFundo(minha)
    if minha ~= geracao or not leilaoAbertoAgora() then return end
    if C_Timer then C_Timer.After(RITMO, function() passoDeFundo(minha) end) end
    conferirMouse()
    -- Fila parada depois de uma pausa: destrava (sem depender do timer da pausa).
    if not pesquisa and not postando and #fila > 0 and GetTime() >= pausaAte then proximaPesquisa() return end
    if neutro or pesquisa or postando or #fila > 0 or GetTime() < pausaAte or telaOcupada() then return end
    if not (C_AuctionHouse and C_AuctionHouse.MakeItemKey) then return end
    local melhor, idadeMelhor
    for _, id in ipairs(listaInteresses()) do
        if (tentativas[id] or 0) < 3 then
            local idade = idadeDoPreco(id)
            if idade > FRESCO and (not idadeMelhor or idade > idadeMelhor) then melhor, idadeMelhor = id, idade end
        end
    end
    if not melhor then return end
    local okK, chave = pcall(C_AuctionHouse.MakeItemKey, melhor)
    if okK and chave then
        L.Pesquisar({ { id = melhor, nome = ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(melhor) or ("item " .. melhor),
            chave = chave, mercadoria = true, fundo = true } })
    end
end

-- Abriu o Leilao: nova "geracao" (abrir e fechar rapido nunca deixa dois ciclos rodando).
function L.ComecarFundo(atraso)
    geracao = geracao + 1
    local minha = geracao
    if C_Timer then C_Timer.After(atraso or 0, function() passoDeFundo(minha) end) end
    return minha
end
function L.PararFundo() geracao = geracao + 1 end
function L.Geracao() return geracao end

function L.PesquisarInteresses(minha)
    if minha and minha ~= geracao then return 0 end
    if neutro or not leilaoAbertoAgora() or not (C_AuctionHouse and C_AuctionHouse.MakeItemKey) then return 0 end
    local ids = listaInteresses()
    diag("interesses", #ids)
    local busca = {}
    for _, id in ipairs(ids) do
        if not L.PrecoAgora({ id = id }) and not L.Buscando({ id = id }) and not L.Fresco(id) then
            local okK, chave = pcall(C_AuctionHouse.MakeItemKey, id)
            if okK and chave then
                busca[#busca + 1] = { id = id, nome = ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(id) or ("item " .. id),
                    chave = chave, mercadoria = true, fundo = true }
            end
        end
    end
    diag("interesses-pesquisar", #busca)
    if #busca > 0 then L.Pesquisar(busca) end
    return #busca
end

------------------------------------------------------------------------
-- Lucro garantido: item no Leilao mais barato do que o NPC paga por ele (compra e vende na hora).
-- 1. Com o Leilao aberto, aprende devagar quanto o NPC paga por cada item do robo (fica guardado).
-- 2. Escolhe os itens em que o robo viu preco abaixo do NPC e confere no Leilao ao vivo.
-- 3. So mostra o que o Leilao confirmou agora, com quantas unidades e quanto sobra.
------------------------------------------------------------------------
local LUCRO_MAX_PESQUISAS = 15
local LUCRO_MINIMO = 2          -- cobres por unidade, no minimo
local avisadoLucro = {}         -- id -> preco ja avisado no chat
local aprendendoNPC = false

-- Sobra por unidade comprando a "preco" e vendendo ao NPC: precisa de pelo menos 2c e 5% do preco.
local function sobraNPC(preco, npc)
    if not preco or not npc or npc <= 0 then return 0 end
    local sobra = npc - preco
    if sobra < math.max(LUCRO_MINIMO, math.ceil(preco * 0.05)) then return 0 end
    return sobra
end
L.SobraNPC = sobraNPC

-- Aprende o preco do NPC dos itens do robo, 20 por segundo, so com o Leilao aberto.
function L.AprenderNPC()
    local Din = ns.Dinheiro
    local tab = Din and Din.PrecosProprios and Din.PrecosProprios()
    if aprendendoNPC or not tab or not Din.PrecoNPC then return end
    aprendendoNPC = true
    local faltam = {}
    for id in pairs(tab) do if not (MagoGuiaDB and MagoGuiaDB.npc and MagoGuiaDB.npc[id]) then faltam[#faltam + 1] = id end end
    local i, voltas = 1, 0
    local function lote()
        if not leilaoAbertoAgora() then aprendendoNPC = false; return end
        local pedidos = 0
        while i <= #faltam and pedidos < 10 do
            local id = faltam[i]
            if not Din.PrecoNPC(id) and C_Item and C_Item.RequestLoadItemDataByID then
                pcall(C_Item.RequestLoadItemDataByID, id); pedidos = pedidos + 1
            end
            i = i + 1
        end
        if i > #faltam then
            -- Segunda volta: le os que chegaram depois do pedido.
            voltas = voltas + 1
            if voltas >= 2 then aprendendoNPC = false; return end
            i = 1
        end
        if C_Timer then C_Timer.After(0.5, lote) else aprendendoNPC = false end
    end
    lote()
end

-- Itens em que o robo viu preco abaixo do NPC (os de maior sobra primeiro).
function L.CandidatosLucro()
    local Din = ns.Dinheiro
    local tab = Din and Din.PrecosProprios and Din.PrecosProprios()
    local t = {}
    for id, x in pairs(tab or {}) do
        local npc = MagoGuiaDB and MagoGuiaDB.npc and MagoGuiaDB.npc[id]
        local sobra = sobraNPC(x[1], npc)
        if sobra > 0 then t[#t + 1] = { id = id, sobra = sobra } end
    end
    table.sort(t, function(a, b) if a.sobra ~= b.sobra then return a.sobra > b.sobra end return a.id < b.id end)
    local ids = {}
    for k = 1, math.min(#t, LUCRO_MAX_PESQUISAS) do ids[k] = t[k].id end
    return ids
end

-- O que o Leilao confirmou agora: { id, preco (maior que ainda da lucro), qtd, total, npc }.
function L.LucroGarantido()
    local r = {}
    for _, id in ipairs(L.CandidatosLucro()) do
        local v = vivo[id]
        local npc = MagoGuiaDB and MagoGuiaDB.npc and MagoGuiaDB.npc[id]
        if v and v.respondeu and GetTime() - (v.quando or 0) <= 3600 and npc then
            local qtd, total, ate = 0, 0, nil
            if v.faixas and #v.faixas > 0 then
                for _, f in ipairs(v.faixas) do
                    local s = sobraNPC(f[1], npc)
                    if s > 0 then qtd = qtd + f[2]; total = total + s * f[2]; ate = f[1] end
                end
            elseif v.preco and sobraNPC(v.preco, npc) > 0 then
                qtd, total, ate = 1, sobraNPC(v.preco, npc), v.preco
            end
            if qtd > 0 then r[#r + 1] = { id = id, preco = ate, qtd = qtd, total = total, npc = npc } end
        end
    end
    table.sort(r, function(a, b) return a.total > b.total end)
    return r
end

-- Com o Leilao aberto: confere ao vivo os candidatos e avisa no chat (uma vez por item e preco).
function L.ProcurarLucro()
    if not leilaoAbertoAgora() then return end
    L.AprenderNPC()
    local ids = L.CandidatosLucro()
    if #ids > 0 and L.PesquisarIds then L.PesquisarIds(ids) end
end

function L.AvisarLucro()
    if not ns.Ligado or not ns.Ligado("mercado") then return end
    for _, x in ipairs(L.LucroGarantido()) do
        if avisadoLucro[x.id] ~= x.preco then
            avisadoLucro[x.id] = x.preco
            local nome = (ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(x.id)) or ("item " .. x.id)
            avisar("lucro garantido: " .. nome .. " está no Leilão por até " .. moedas(x.preco) .. " e o NPC paga "
                .. moedas(x.npc) .. ". Comprando as " .. x.qtd .. " e vendendo no NPC sobram " .. moedas(x.total)
                .. ". Veja na aba Vender do Mercado.")
        end
    end
end

-- Janela de precos com o Leilao aberto: pesquisa o preco de agora dos itens que estao na tela.
function L.PesquisarIds(ids)
    if not leilaoAbertoAgora() or not (C_AuctionHouse and C_AuctionHouse.MakeItemKey) then return 0 end
    local busca = {}
    for _, id in ipairs(ids or {}) do
        if not L.PrecoAgora({ id = id }) and not L.Buscando({ id = id }) and (tentativas[id] or 0) < 3 then
            local okK, chave = pcall(C_AuctionHouse.MakeItemKey, id)
            if okK and chave then
                -- Empilhavel (material, pocao) = mercadoria; bolsa, receita e equipamento = item unico.
                local merc
                if C_Item and C_Item.GetItemMaxStackCount then
                    local okP, pilha = pcall(C_Item.GetItemMaxStackCount, id)
                    if okP and type(pilha) == "number" then merc = pilha > 1 end
                end
                if merc == nil then
                    local okI, _, _, _, _, _, classe = pcall(C_Item.GetItemInfoInstant, id)
                    merc = not (okI and (classe == 1 or classe == 2 or classe == 4 or classe == 9))
                end
                busca[#busca + 1] = { id = id, nome = ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(id) or ("item " .. id),
                    chave = chave, mercadoria = merc }
            end
        end
    end
    -- O que esta na tela passa na frente da fila (antes ficava atras das pesquisas do Mercado
    -- e a bolinha verde demorava a aparecer). Invertido para a primeira linha sair primeiro.
    local invertida = {}
    for k = #busca, 1, -1 do invertida[#invertida + 1] = busca[k] end
    if #busca > 0 then L.Pesquisar(invertida, true) end
    return #busca
end
L.LeilaoAberto = leilaoAbertoAgora

-- Com o Leilao aberto: pesquisa o preco de agora dos materiais e do que se fabrica.
local function pesquisarDaProfissao(ids)
    if not leilaoAberto() or not C_AuctionHouse or not C_AuctionHouse.MakeItemKey then return end
    local busca, visto2 = {}, {}
    for _, id in ipairs(ids) do
        if id and not visto2[id] and not L.PrecoAgora({ id = id }) then
            visto2[id] = true
            local okK, chave = pcall(C_AuctionHouse.MakeItemKey, id)
            local okI, _, _, _, _, _, classe = pcall(C_Item.GetItemInfoInstant, id)
            if okK and chave then
                busca[#busca + 1] = { id = id, nome = ns.Dinheiro.NomeItem(id) or ("item " .. id), chave = chave,
                    mercadoria = not (okI and (classe == 2 or classe == 4)) }
            end
        end
    end
    if #busca > 0 then L.Pesquisar(busca) end
end

local function abaProf()
    local Din = ns.Dinheiro
    local lista = Din.ProfsDoPersonagem()
    local nome
    for _, pf in ipairs(lista) do if pf.linha == profEscolhida then nome = pf.nome end end
    if not nome and lista[1] then profEscolhida, nome = lista[1].linha, lista[1].nome end
    if not nome then textoFinal(CINZA .. "Nenhuma profissão para mostrar.|r") return end
    for k, b in ipairs(subAbas) do
        local pf = lista[k]
        b.prof = pf
        if pf then
            ICONE_PROF[pf.linha] = ICONE_PROF[pf.linha] or pf.icone or 134400
            b.icone:SetTexture(ICONE_PROF[pf.linha])
            b:Show()
            b.icone:SetDesaturated(pf.linha ~= profEscolhida)
            b.icone:SetAlpha(pf.linha == profEscolhida and 1 or 0.55)
            b.borda:SetAlpha(pf.linha == profEscolhida and 1 or 0)
        else
            b:Hide()
        end
    end
    local n = Din.NiveisProfissoes()[profEscolhida]
    local nivel, max = n and n.nivel or 0, n and n.max or 75
    cabecalho:Show()
    if nivel > 0 then
        cabecalho.nome:SetText(nome .. CINZA .. "   " .. nivel .. " / " .. max .. "|r")
        local w = cabecalho:GetWidth() * math.min(1, nivel / math.max(1, max))
        cabecalho.barra:SetWidth(math.max(1, w))
        cabecalho.barra:Show()
    else
        cabecalho.nome:SetText(nome .. CINZA .. "   ainda não aprendida|r")
        cabecalho.barra:Hide()
    end
    montagem.y = TOPO_CONTEUDO - 40

    local ok, plano = pcall(Din.PlanoProfissao, profEscolhida, math.max(1, nivel), max)
    if not ok or not plano then
        textoFinal(CINZA .. "Lendo as receitas... abra a aba de novo em alguns segundos.|r")
        return
    end
    local g = plano.proximoGrau
    if nivel == 0 then
        secao("PRIMEIRO PASSO")
        linha({ icone = ICONE_PROF[profEscolhida], nome = "Aprenda " .. nome, sub = "com o instrutor de " .. nome .. " na cidade",
            titulo = nome, dica = { "Depois de aprender, esta aba mostra o caminho certo para o seu nível." } })
    elseif g and nivel >= g.skill then
        secao("VOLTE AO INSTRUTOR", CINZA .. "você chegou no limite|r")
        linha({ icone = ICONE_PROF[profEscolhida], nome = "Aprenda o próximo grau de " .. nome, sub = "assim você pode subir até " .. g.cap,
            valor = g.cost and moedas(g.cost) or "", titulo = nome })
    end

    -- Preco de agora: materiais e produtos das receitas mostradas.
    local ids = {}
    for _, grupo in ipairs({ plano.subir, plano.lucro }) do
        for k = 1, math.min(3, #grupo) do
            local x = grupo[k]
            if x.r then
                ids[#ids + 1] = x.r.item
                for _, m in ipairs(x.mats or {}) do if m.onde ~= "loja" then ids[#ids + 1] = m.id end end
            end
        end
    end
    secao("FAÇA PARA SUBIR", CINZA .. "a mais barata primeiro|r")
    if #plano.subir == 0 then linha({ nome = CINZA .. "Ainda não sei o preço dos materiais|r", icone = ICONE_PROF[profEscolhida], apagado = true }) end
    for k = 1, math.min(3, #plano.subir) do
        local x = plano.subir[k]
        local jaPode = (x.pode or 0) > 0
        linha({
            icone = iconeItem(x.r.item), itemID = x.r.item,
            nome = (CORES_RECEITA[x.cor] or "") .. x.nome .. "|r",
            sub = (jaPode and (VERDE .. "você já pode fazer " .. x.pode .. "|r  ·  ") or "") .. resumoMats(x),
            -- Sem custo: vender o que fez paga os materiais. Diz isso numa frase so, nas duas linhas.
            valor = x.porPonto > 0 and moedas(math.ceil(x.porPonto)) or (VERDE .. "sai de graça|r"),
            valor2 = x.porPonto > 0 and "por ponto" or (x.vendeLeilao and "vendendo no Leilão" or "vendendo no NPC"),
            dica = dicaReceita(x),
        })
    end

    -- Lista de compras ate o limite de agora (ou ate o proximo grau, se ja estiver no limite).
    local alvo = (nivel < max) and max or nil
    local okL, lista = false, nil
    if alvo then okL, lista = pcall(Din.ListaCompras, profEscolhida, math.max(1, nivel), alvo) end
    if okL and lista and #lista.itens > 0 then
        local maisIds = {}
        for _, m in ipairs(lista.itens) do if m.comprar > 0 and m.onde ~= "loja" then maisIds[#maisIds + 1] = m.id end end
        for _, id in ipairs(maisIds) do ids[#ids + 1] = id end
        local faltam = 0
        for _, m in ipairs(lista.itens) do if m.comprar > 0 then faltam = faltam + 1 end end
        secao("LISTA DE COMPRAS", CINZA .. "para chegar a " .. lista.alvo .. " em " .. nome .. "|r")
        if faltam == 0 then
            linha({ icone = ICONE_PROF[profEscolhida], nome = VERDE .. "Você já tem todo o material|r",
                sub = "é só fabricar o que está em \"Faça para subir\"" })
        else
            local mostradas = 0
            for _, m in ipairs(lista.itens) do
                if m.comprar > 0 and mostradas < 4 then
                    mostradas = mostradas + 1
                    local ondeTxt = (m.onde == "loja") and (VERDE_LOJA .. "no NPC|r") or (DOURADO .. "no Leilão|r")
                    local dica = { "Para chegar a " .. lista.alvo .. " em " .. nome .. " você precisa de " .. m.precisa .. "." }
                    if m.tem > 0 then dica[#dica + 1] = VERDE .. "Você já tem " .. m.tem .. "." .. "|r" end
                    dica[#dica + 1] = "Compre " .. m.comprar .. " " .. ((m.onde == "loja") and "no NPC de materiais" or "no Leilão")
                        .. ", cerca de " .. moedas(m.cada or 0) .. " cada."
                    dica[#dica + 1] = " "
                    for k, v in ipairs(lista.receitas) do
                        if k > 4 then break end
                        dica[#dica + 1] = CINZA .. v.n .. "x " .. v.nome .. "  (" .. v.de .. " a " .. v.ate .. ")|r"
                    end
                    local nomeMat = Din.NomeItem(m.id)
                    local agora, completo
                    if m.onde ~= "loja" then agora, completo = L.CustoAgora(m.id, m.comprar) end
                    if agora and not completo then
                        dica[#dica + 1] = AMARELO .. "O Leilão não tem " .. m.comprar .. " à venda agora. O valor é do que existe.|r"
                    end
                    local clique
                    if m.onde ~= "loja" and leilaoAberto() and nomeMat then
                        dica[#dica + 1] = " "
                        dica[#dica + 1] = VERDE .. "Clique: abre a compra no Leilão. Digite " .. m.comprar .. " na quantidade.|r"
                        clique = function() L.PesquisarNoLeilao(nomeMat, m.id, m.cada) end
                    end
                    linha({
                        icone = iconeItem(m.id), itemID = m.id, clique = clique,
                        nome = "Compre " .. m.comprar .. " " .. (Din.NomeItem(m.id) or "?"),
                        sub = ondeTxt .. (m.tem > 0 and (CINZA .. "  ·  você já tem " .. m.tem .. "|r") or ""),
                        valor = moedas(agora or m.custo),
                        valor2 = agora and (completo and (VERDE .. "agora|r") or (AMARELO .. "falta no Leilão|r")) or "no total",
                        titulo = Din.NomeItem(m.id), dica = dica,
                    })
                end
            end
            if faltam > mostradas then
                linha({ icone = ICONE_PROF[profEscolhida], nome = CINZA .. "e mais " .. (faltam - mostradas) .. (faltam - mostradas == 1 and " material" or " materiais") .. "|r",
                    sub = "total de tudo: " .. moedas(lista.total), apagado = true })
            end
        end
    end

    secao("FAÇA PARA GANHAR DINHEIRO", CINZA .. "e venda no Leilão|r")
    if #plano.lucro == 0 then linha({ nome = CINZA .. "Nada dá lucro no seu nível agora|r", icone = ICONE_PROF[profEscolhida], apagado = true }) end
    for k = 1, math.min(3, #plano.lucro) do
        local x = plano.lucro[k]
        linha({
            icone = iconeItem(x.r.item), itemID = x.r.item,
            nome = x.nome,
            sub = ((x.parados and #x.parados > 0) and (VERDE .. "usa seu " .. (ns.Dinheiro.NomeItem(x.parados[1]) or "material") .. " parado|r  ·  ") or "")
                .. ((x.pode or 0) > 0 and (VERDE .. "você já pode fazer " .. x.pode .. "|r  ·  ") or "") .. resumoMats(x),
            valor = VERDE .. "+" .. moedas(x.lucro) .. "|r",
            valor2 = x.margem and ("lucro cada, +" .. x.margem .. "%") or "lucro cada",
            dica = dicaReceita(x),
        })
    end
    pesquisarDaProfissao(ids)
    if g and nivel < g.skill and nivel > 0 then
        textoFinal(CINZA .. "Quando chegar a " .. g.skill .. " em " .. nome .. ", volte ao instrutor para aprender o próximo grau"
            .. (g.cost and (" (" .. moedas(g.cost) .. ")") or "") .. ".|r")
    end
end

------------------------------------------------------------------------
-- Aba Materiais
------------------------------------------------------------------------
-- Materiais que estao na sua bolsa agora: guarde o que a sua profissao usa, venda o resto.
local function abaMat()
    local Din = ns.Dinheiro
    local cc = C_Container
    local juntos, ordem = {}, {}
    for bolsa = 0, (NUM_BAG_SLOTS or 4) do
        local okN, n = pcall(cc.GetContainerNumSlots, bolsa)
        for espaco = 1, (okN and type(n) == "number") and n or 0 do
            local ok, d = pcall(cc.GetContainerItemInfo, bolsa, espaco)
            if ok and type(d) == "table" and d.itemID then
                local okI, _, _, _, _, _, _, _, _, _, _, _, classe, sub = pcall(C_Item.GetItemInfo, d.itemID)
                if okI and classe == 7 then
                    local x = juntos[d.itemID]
                    if not x then
                        x = { id = d.itemID, sub = sub, qtd = 0 }
                        juntos[d.itemID] = x
                        ordem[#ordem + 1] = x
                    end
                    x.qtd = x.qtd + (d.stackCount or 1)
                end
            end
        end
    end
    local guardar, vender = {}, {}
    for _, m in ipairs(ordem) do
        local nome = Din.NomeItem(m.id) or "?"
        local liq, _, confiavel = Din.Leilao(m.id)
        local loja = Din.LojaPaga(m.id)
        local prof = ns.Itens and ns.Itens.ProfissaoQueUsa and ns.Itens.ProfissaoQueUsa({ classe = 7, sub = m.sub })
        local d = { icone = iconeItem(m.id), itemID = m.id, nome = nome .. VERDE .. "  x" .. m.qtd .. "|r", tem = m.qtd }
        if prof then
            d.sub = AMARELO .. "guarde|r  ·  sua " .. prof .. " usa"
            d.valor = liq and moedas(liq * m.qtd) or ""
            d.valor2 = liq and "valem no Leilão" or ""
            d.preco = (liq or loja) * m.qtd
            guardar[#guardar + 1] = d
        elseif liq and confiavel and liq > loja then
            d.sub = DOURADO .. "venda no Leilão|r  ·  o NPC paga só " .. moedas(loja * m.qtd)
            d.valor = VERDE .. moedas(liq * m.qtd) .. "|r"
            d.preco = liq * m.qtd
            vender[#vender + 1] = d
        else
            d.sub = VERDE_LOJA .. "venda no NPC|r  ·  " .. (liq and "no Leilão vale menos" or "ninguém vende no Leilão")
            d.valor = VERDE_LOJA .. moedas(loja * m.qtd) .. "|r"
            d.preco = loja * m.qtd
            vender[#vender + 1] = d
        end
    end
    if #guardar == 0 and #vender == 0 then
        textoFinal(CINZA .. "Nenhum material na bolsa agora. Quando você pegar couro, pano, erva ou minério, ele aparece aqui dizendo se vale guardar ou vender.|r")
        return
    end
    local function porValor(a, b) return a.preco > b.preco end
    table.sort(guardar, porValor)
    table.sort(vender, porValor)
    if #guardar > 0 then
        secao("GUARDE", CINZA .. "a sua profissão usa|r")
        for k = 1, math.min(6, #guardar) do linha(guardar[k]) end
    end
    if #vender > 0 then
        secao("PODE VENDER", CINZA .. "nenhuma profissão sua usa|r")
        for k = 1, math.min(#guardar > 0 and 6 or 12, #vender) do linha(vender[k]) end
    end
end

------------------------------------------------------------------------
-- Aba Anuncios (caderno de vendas)
------------------------------------------------------------------------
local VERMELHO = "|cffff6060"

-- Itens do caderno: com o Leilao aberto, o que ele mostra agora; fechado, o que ficou guardado.
local function itensDoCaderno()
    local aberto = leilaoAberto()
    local lista = {}
    if aberto then
        for id, m in pairs(meus) do
            local v = vivo[id]
            lista[#lista + 1] = { id = id, nome = m.nome, cada = m.cada, qtd = m.qtd, vendidos = m.vendidos,
                valorVendido = m.valorVendido, outros = v and v.outros, agora = true, viu = v and v.respondeu }
        end
    else
        for id, c in pairs(caderno() or {}) do
            lista[#lista + 1] = { id = id, nome = c.nome, cada = c.cada, qtd = c.qtd or 0, vendidos = c.vendidos or 0,
                valorVendido = c.valorVendido or 0, outros = c.outros, quando = c.quando }
        end
    end
    table.sort(lista, function(a, b) return (a.nome or "") < (b.nome or "") end)
    return lista, aberto
end

function L.ContarBaratos()
    local n = 0
    for _, x in ipairs((itensDoCaderno())) do
        if x.qtd > 0 and x.cada and x.outros and x.outros < x.cada then n = n + 1 end
    end
    return n
end

local function abaAnuncios()
    local lista, aberto = itensDoCaderno()
    if #lista == 0 then
        textoFinal(CINZA .. (aberto and "Você não tem nada anunciado no Leilão agora." or "Nenhum anúncio guardado.")
            .. " Quando você anunciar, o Guia acompanha aqui se alguém vende o mesmo item mais barato.|r")
        return
    end
    local baratos, certos, vendidos = {}, {}, {}
    for _, x in ipairs(lista) do
        local icone = iconeItem(x.id)
        if x.vendidos > 0 then
            vendidos[#vendidos + 1] = { icone = icone, itemID = x.id, nome = x.nome .. VERDE .. "  x" .. x.vendidos .. "|r",
                sub = VERDE .. "vendeu|r  ·  o dinheiro está no correio",
                valor = VERDE .. moedas(math.floor(x.valorVendido * 0.95)) .. "|r", valor2 = "você recebe" }
        end
        if x.qtd > 0 and x.cada then
            local d = { icone = icone, itemID = x.id, nome = x.nome .. CINZA .. "  x" .. x.qtd .. "|r" }
            if x.outros and x.outros < x.cada then
                d.sub = "você pede " .. moedas(x.cada) .. "  ·  " .. VERMELHO .. "outro pede " .. moedas(x.outros) .. "|r"
                if aberto then
                    d.botao = "Baixar preço"
                    d.aoBotao = function() L.BaixarPreco(x.id) end
                else
                    d.valor2 = "abra o Leilão"
                end
                d.dica = { "Alguém anunciou " .. x.nome .. " por " .. moedas(x.outros) .. " a unidade, abaixo dos seus "
                    .. moedas(x.cada) .. ". Quem compra leva o mais barato primeiro.",
                    "Baixar preço cancela o seu anúncio (o Leilão cobra a taxa de cancelar) e o item volta pelo correio. "
                    .. "Anuncie de novo pela aba Vender: sai logo abaixo do mais barato." }
                baratos[#baratos + 1] = d
            else
                d.sub = aberto and (x.viu and (VERDE .. "o seu é o mais barato|r") or "vendo o preço de agora...")
                    or (x.outros and (VERDE .. "era o mais barato|r") or "abra o Leilão para conferir")
                d.valor = moedas(x.cada)
                d.valor2 = "cada"
                certos[#certos + 1] = d
            end
        end
    end
    if #baratos > 0 then
        secao("MAIS BARATO QUE VOCÊ", CINZA .. (aberto and "agora no Leilão" or "da última vez que você abriu o Leilão") .. "|r")
        for _, d in ipairs(baratos) do linha(d) end
    end
    if #vendidos > 0 then
        secao("VENDIDOS", CINZA .. "pegue o dinheiro no correio|r")
        for _, d in ipairs(vendidos) do linha(d) end
    end
    if #certos > 0 then
        secao("ANUNCIADOS", CINZA .. "esperando comprador|r")
        for _, d in ipairs(certos) do linha(d) end
    end
    if not aberto then textoFinal(CINZA .. "Abra o Leilão para ver os preços de agora.|r") end
end

function L.Atualizar()
    if not painel or not painel:IsShown() then return end
    painel.idade:SetText(idadeTexto())
    for nome, b in pairs(abas) do marcar(b, nome == aba) end
    for _, b in pairs(subAbas) do b:Hide() end
    for _, b in ipairs(linhas) do b:Hide(); b.dados = nil end
    for _, f in ipairs(secoes) do f:Hide() end
    cabecalho:Hide(); botaoTodos:Hide(); resumo:Hide()
    comecar(TOPO_CONTEUDO)
    local nBaratos = 0
    pcall(function() nBaratos = L.ContarBaratos() end)
    if abas.anuncios then abas.anuncios.rotulo:SetText(nBaratos > 0 and ("Anúncios " .. VERMELHO .. "(" .. nBaratos .. ")|r") or "Anúncios") end
    local f = (aba == "prof" and abaProf) or (aba == "mat" and abaMat) or (aba == "anuncios" and abaAnuncios) or abaBolsa
    local ok, erro = pcall(f)
    if not ok then textoFinal("|cffff6060Erro no Mercado:|r " .. tostring(erro)) end
    painel:SetHeight(-montagem.y + 14)
end

-- Escreve o nome na busca do Leilao do jogo e pesquisa.
function L.PesquisarNoLeilao(nome, itemID, preco)
    local ah = _G.AuctionHouseFrame
    local barra = ah and ah.SearchBar
    if not barra then return end
    -- Melhor caminho: abre direto a tela de compra deste item (como clicar nele na lista do Leilao).
    if itemID and ah.SelectBrowseResult and C_AuctionHouse and C_AuctionHouse.MakeItemKey then
        local okK, chave = pcall(C_AuctionHouse.MakeItemKey, itemID)
        local okS = okK and chave and pcall(ah.SelectBrowseResult, ah,
            { itemKey = chave, minPrice = math.max(1, math.floor(preco or 1)), totalQuantity = 0, containsOwnerItem = false })
        if okS then
            if barra.SetSearchText then pcall(barra.SetSearchText, barra, nome) end
            return
        end
    end
    if ah.SetDisplayMode and _G.AuctionHouseFrameDisplayMode then pcall(ah.SetDisplayMode, ah, _G.AuctionHouseFrameDisplayMode.Buy) end
    if barra.SetSearchText then pcall(barra.SetSearchText, barra, nome)
    elseif barra.SearchBox and barra.SearchBox.SetText then pcall(barra.SearchBox.SetText, barra.SearchBox, nome) end
    if barra.StartSearch then pcall(barra.StartSearch, barra) end
end

function L.Abrir(qualAba)
    abertoSozinho = false
    if not painel then criar() end
    if not painel then return end
    if qualAba then aba = qualAba end
    local ah = _G.AuctionHouseFrame
    painel:ClearAllPoints()
    if ah and ah.IsShown and ah:IsShown() then
        painel:SetPoint("TOPLEFT", ah, "TOPRIGHT", 8, 0)
    else
        painel:SetPoint("CENTER", UIParent, "CENTER", 260, 40)
    end
    painel:Show()
    L.Atualizar()
end

function L.Alternar()
    if painel and painel:IsShown() then L.Fechar() else L.Abrir() end
end

function L.Fechar()
    if painel then painel:Hide() end
end

-- Eventos proprios.
local nomesPendentes = false
local ev = CreateFrame("Frame")
for _, nome in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "SKILL_LINES_CHANGED",
    "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED", "COMMODITY_SEARCH_RESULTS_ADDED", "ITEM_SEARCH_RESULTS_ADDED",
    "AUCTION_HOUSE_AUCTION_CREATED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
    "AUCTION_HOUSE_POST_ERROR", "AUCTION_HOUSE_SHOW_ERROR", "OWNED_AUCTIONS_UPDATED", "AUCTION_CANCELED",
    "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "PLAYER_LOGIN" }) do
    pcall(ev.RegisterEvent, ev, nome)
end
ev:SetScript("OnEvent", function(_, evento, a1, ...)
    -- A primeira resposta de uma pesquisa pode vir como ..._ADDED e as seguintes como ..._UPDATED: as duas valem.
    if evento == "COMMODITY_SEARCH_RESULTS_ADDED" then evento = "COMMODITY_SEARCH_RESULTS_UPDATED" end
    if evento == "ITEM_SEARCH_RESULTS_ADDED" then evento = "ITEM_SEARCH_RESULTS_UPDATED" end
    if evento == "COMMODITY_SEARCH_RESULTS_UPDATED" or evento == "ITEM_SEARCH_RESULTS_UPDATED" then
        L.ResultadoPesquisa(evento, a1)
        return
    end
    if evento == "CHAT_MSG_ADDON" then
        pcall(L.ReceberPrecos, a1, ...)
        return
    end
    if evento == "GROUP_ROSTER_UPDATE" then
        if C_Timer then C_Timer.After(2, function() pcall(L.MandarParaQuemChegou) end) end
        return
    end
    if evento == "PLAYER_LOGIN" then
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIXO) end
        pcall(L.LimparGrupo)
        -- Os canais do jogo so ficam prontos uns segundos depois do login.
        if C_Timer then
            C_Timer.After(12, function()
                if pcall(L.EntrarCanal) and L.statusCanal.entrou then
                    C_Timer.After(3, function() pcall(L.PedirPrecos) end)
                    C_Timer.After(6, function() pcall(L.ContarInteresses, true) end)
                    if C_Timer.NewTicker then C_Timer.NewTicker(1800, function() pcall(L.ContarInteresses, true) end) end
                end
            end)
        end
        return
    end
    if evento == "OWNED_AUCTIONS_UPDATED" then
        L.LerMeusAnuncios()
        return
    end
    if evento == "AUCTION_CANCELED" then
        if C_Timer then C_Timer.After(0.5, L.PedirMeusAnuncios) end
        return
    end
    if evento == "AUCTION_HOUSE_AUCTION_CREATED" then
        if L.Postando() then L.FimDoAnuncio(true) end
        if C_Timer then C_Timer.After(1, L.PedirMeusAnuncios) end
        return
    end
    if evento == "ADDON_ACTION_BLOCKED" or evento == "ADDON_ACTION_FORBIDDEN" then
        if a1 == ADDON and L.Postando() then L.FimDoAnuncio(false) end
        return
    end
    if evento == "AUCTION_HOUSE_POST_ERROR" or evento == "AUCTION_HOUSE_SHOW_ERROR" then
        if L.Postando() then L.FimDoAnuncio(false) end
        return
    end
    if evento == "AUCTION_HOUSE_SHOW" then
        -- O Leilao abre por cima da janela do Guia: o Guia desce para ficar visivel.
        if C_Timer and ns.Janela and ns.Janela.SairDeBaixo then
            C_Timer.After(0.2, function() pcall(ns.Janela.SairDeBaixo, _G.AuctionHouseFrame) end)
        end
        if C_Timer and ns.Ligado("anuncios") then C_Timer.After(1.5, L.PedirMeusAnuncios) end
        L.MarcarNeutro(leilaoNeutro())
        diag("abriu", L.Neutro() and "neutro" or "faccao")
        pcall(L.EngatarPessoa)
        local minha = L.ComecarFundo(10 + math.random() * 20)
        if C_Timer then C_Timer.After(4, function() pcall(L.PesquisarInteresses, minha) end) end
        if C_Timer then C_Timer.After(6, function() pcall(L.ProcurarLucro) end) end
        if C_Timer then C_Timer.After(45, function() pcall(L.ProcurarLucro) end) end
        if not ns.Ligado("mercado_auto") then return end
        local function abrirSozinho()
            local jaAberto = painel and painel:IsShown()
            L.Abrir("bolsa")
            abertoSozinho = not jaAberto
        end
        if C_Timer then C_Timer.After(0.1, abrirSozinho) else abrirSozinho() end
    elseif evento == "GET_ITEM_INFO_RECEIVED" then
        if painel and painel:IsShown() and not nomesPendentes and C_Timer then
            nomesPendentes = true
            C_Timer.After(0.6, function() nomesPendentes = false; L.Atualizar() end)
        end
    else
        if evento == "AUCTION_HOUSE_CLOSED" then
            L.PararFundo()
            L.MarcarNeutro(false)
            L.LimparPesquisas()
            if ns.Janela and ns.Janela.VoltarLugar then pcall(ns.Janela.VoltarLugar) end
            -- Abriu sozinho com o Leilao: fecha junto. Aberto pela pessoa (/guia mercado): fica.
            if abertoSozinho and painel and painel:IsShown() then
                abertoSozinho = false
                painel:Hide()
                return
            end
        end
        if painel and painel:IsShown() then L.Atualizar() end
    end
end)
