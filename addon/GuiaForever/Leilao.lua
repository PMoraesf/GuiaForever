-- Guia Forever: painel do Mercado. Abre em qualquer lugar (/guia mercado) e sozinho junto com o Leilao.
-- Abas: Bolsa (onde vender cada item), Profissoes (o que fazer para subir e para lucrar)
-- e Materiais (guardar ou vender). Com o Leilao aberto, clicar num item anuncia.
local ADDON, ns = ...

local L = {}
ns.Leilao = L

local LARGURA = 360
local ALT_LINHA = 38
local MAX_LINHAS = 14
local MAX_SECOES = 5
local PRECO_ABAIXO = 0.98   -- sem ninguem vendendo agora: 2% abaixo do preco de mercado do arquivo

local painel, linhas, secoes, resumo, botaoTodos, abas, subAbas, cabecalho, cartao, vazioF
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
    avisar(nome .. ": melhor vender ao comerciante. A taxa para anunciar, " .. moedas(deposito) .. ", levaria o lucro.")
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

-- Horas de cada duracao, como o proprio jogo escreve (no Forever: 2, 8 e 24 horas; sem o texto, as do jogo novo).
local function horasDe(d)
    local nomes = { "ONE", "TWO", "THREE" }
    local s = nomes[d] and _G["AUCTION_DURATION_" .. nomes[d]]
    local n = type(s) == "string" and tonumber(s:match("(%d+)")) or nil
    return n or ({ 12, 24, 48 })[d] or 12
end
L.HorasDe = horasDe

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
    while #t > 200 do table.remove(t, 1) end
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

-- Preco pelo tempo do anuncio (Davi, 17/12): so em item com saida medida. Ate o anuncio acabar saem umas
-- "vendas" unidades (metade das vendas certas do dia: os outros tambem anunciam). As mais baratas vao antes;
-- o seu fica logo abaixo da primeira faixa que ainda nao sai nesse tempo, e nunca acima do preco normal.
function L.PrecoPorTempo(item, v, horas)
    local Din = ns.Dinheiro
    local g = Din and Din.Giro and item and item.id and Din.Giro(item.id)
    local certas
    if Din and Din.SaemDia then certas = select(2, Din.SaemDia(g)) end
    if not (g and certas and certas > 0 and g.normal and g.normal > 0) then return nil end
    if not (v and type(v.faixas) == "table" and #v.faixas > 0 and horas) then return nil end
    local vendas = certas / 2 * horas / 24
    local nossa, antes, alvo = math.max(1, item.qtd or 1), 0, nil
    for _, f in ipairs(v.faixas) do
        if antes + nossa <= vendas then alvo = f[1] else break end
        antes = antes + f[2]
    end
    if not alvo then return nil end
    local passo = 1
    local okC, cobre = pcall(C_AuctionHouse.SupportsCopperValues)
    if not (okC and cobre) then passo = 100 end
    return arredondar(math.min(alvo - passo, g.normal)), vendas
end

-- Preco de anuncio a partir do que o Leilao mostrou: (preco por unidade, explicacao).
local function precoPara(item, v, dur)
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
        local horas = horasDe(dur or duracao())
        local porTempo, vendas = L.PrecoPorTempo(item, v, horas)
        if porTempo and porTempo > preco then
            preco = porTempo
            como = "pensando no anúncio de " .. horas .. "h: até lá devem sair umas " .. math.floor(vendas)
                .. ", e os mais baratos vão antes do seu"
        end
        local piso, normal = pisoDe(item.id)
        if piso and preco < piso then
            preco = arredondar(piso)
            como = "perto do preço normal (" .. moedas(normal) .. "): o mais barato de agora (" .. moedas(ref)
                .. ") está bem abaixo e quebraria o mercado"
        end
        -- Comprado pelo Mercado de Acoes: nao anuncia abaixo do preco de venda combinado (senao vendia no prejuizo).
        local alvo = ns.Recordes and ns.Recordes.AlvoAcao and ns.Recordes.AlvoAcao(item.id)
        if alvo and preco < alvo then preco, como = arredondar(alvo), "o preço de venda do Mercado de Ações" end
        return preco, como
    end
    local ref = precoDoArquivo(item)
    if not ref then return nil end
    if v and v.respondeu then return ref, "ninguém está vendendo agora; usei o preço de mercado" end
    return nil
end
L.PrecoPara = function(item, dur)
    local v = L.PrecoAgora(item)
    if v then return precoPara(item, v, dur) end
end
-- Dica do Vender: o preco muda com o tempo do anuncio? Diz os dois mais longos (no Forever, 8h e 24h).
function L.FrasePorTempo(item)
    local v = L.PrecoAgora(item)
    if not (v and v.preco and not v.meu) then return nil end
    local p2, p3 = precoPara(item, v, 2), precoPara(item, v, 3)
    if not (p2 and p3) or p2 == p3 then return nil end
    return "Anúncio de " .. horasDe(2) .. "h: " .. moedas(p2) .. ". De " .. horasDe(3) .. "h: " .. moedas(p3)
        .. " (dá tempo de os mais baratos saírem)."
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
local function enviar(lista, quando, paraQuem, tipo)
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
    local cab = (tipo or "P") .. ":" .. minhaFaccao() .. ":" .. quando .. ":"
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
    local lista, maisVelho, agora = {}, math.huge, agoraServidor()
    -- Le o caderno guardado, nao a memoria do Leilao aberto: fechar o Leilao apagava tudo e quem chegava so recebia "oi".
    for id, x in pairs(precosGrupo() or {}) do
        if x.de == "você" and x.p and x.t and agora - x.t <= 3600 then
            lista[#lista + 1] = { id, x.p }
            maisVelho = math.min(maisVelho, x.t)
        end
    end
    if #lista == 0 then return nil end
    return lista, maisVelho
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
------------------------------------------------------------------------
-- Atualizacao parada: o Guia percebe sozinho e avisa a pessoa.
-- 1) Versao: cada Guia diz a sua versao ("V:1.9.40") no canal escondido, no grupo e na guilda ao entrar.
--    Quem ouve uma versao mais nova que a sua sabe que o atualizador deste PC parou.
-- 2) Precos: o atualizador traz precos novos a cada hora com o jogo aberto. Num /reload com o jogo
--    aberto ha 20 min ou mais, precos de mais de 3 horas atras = o atualizador parou.
------------------------------------------------------------------------
local LINK_INSTALADOR = "https://github.com/PMoraesf/GuiaForever/releases/latest"
local avisouAtualizar = false

local function partesVersao(v)
    local t = {}
    for n in tostring(v or ""):gmatch("%d+") do t[#t + 1] = tonumber(n) end
    return t
end
-- a e mais nova que b?
function L.VersaoMaisNova(a, b)
    local x, y = partesVersao(a), partesVersao(b)
    if #x == 0 or #y == 0 then return false end
    for k = 1, math.max(#x, #y) do
        local p, q = x[k] or 0, y[k] or 0
        if p ~= q then return p > q end
    end
    return false
end

-- comReload: o problema pode ser so falta de /reload (versao nova ja baixada): manda tentar isso primeiro.
function L.AvisarAtualizar(motivo, comReload)
    if avisouAtualizar then return false end
    avisouAtualizar = true
    local passo = comReload
        and "Digite /reload. Se este aviso voltar, a atualização automática parou neste computador:\nfeche o jogo e rode o instalador de novo. Copie o link:"
        or "A atualização automática parou neste computador.\nFeche o jogo e rode o instalador de novo. Copie o link:"
    local texto = "|cffffc740Guia Forever|r\n\n" .. motivo .. "\n\n" .. passo
    diag("aviso-atualizar", motivo)
    if DEFAULT_CHAT_FRAME then
        pcall(DEFAULT_CHAT_FRAME.AddMessage, DEFAULT_CHAT_FRAME, "|cffffc740Guia Forever:|r " .. motivo .. " "
            .. passo:gsub("\n", " "):gsub(" Copie o link:", "") .. " (" .. LINK_INSTALADOR .. ")")
    end
    if type(StaticPopupDialogs) == "table" and StaticPopup_Show then
        StaticPopupDialogs.GUIAFOREVER_ATUALIZAR = {
            text = "%s", button1 = OKAY or "OK", hasEditBox = true, editBoxWidth = 320,
            OnShow = function(self)
                local caixa = self.editBox or self.EditBox
                if caixa then caixa:SetText(LINK_INSTALADOR); caixa:HighlightText(); caixa:SetFocus() end
            end,
            EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
            EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
            timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
        }
        pcall(StaticPopup_Show, "GUIAFOREVER_ATUALIZAR", texto)
    end
    return true
end

-- Versao nova no ar: o atualizador deste PC confere a cada 15 min com o jogo aberto. Passados 16 min
-- (contados de quando soube, ou de quando o jogo abriu), avisa no meio da tela, com o botao que recarrega.
-- O jogo nao deixa ver se o arquivo ja chegou: por isso "ja deve ter chegado". Uma vez por versao.
L.ESPERA_VERSAO = 16 * 60
function L.AvisarVersaoChegou()
    local nova, minha = MagoGuiaDB and MagoGuiaDB.versaoNova, ns.D and ns.D.versao
    if not nova or not minha or not L.VersaoMaisNova(nova.v, minha) then return false end
    if nova.avisada == nova.v or avisouAtualizar then return false end
    local falta = L.ESPERA_VERSAO - (agoraServidor() - math.max(nova.tv or nova.t or 0, MagoGuiaDB.sessaoInicio or 0))
    if falta <= 0 then
        local _, lugar = false, nil
        if IsInInstance then _, lugar = IsInInstance() end
        if not (InCombatLockdown and InCombatLockdown()) and not (lugar and lugar ~= "none") then
            if type(StaticPopupDialogs) ~= "table" or not StaticPopup_Show then return false end
            StaticPopupDialogs.GUIAFOREVER_VERSAO = {
                text = "%s", button1 = "Atualizar agora", button2 = "Depois",
                OnAccept = function() ReloadUI() end,
                timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
            }
            local ok, janela = pcall(StaticPopup_Show, "GUIAFOREVER_VERSAO", "|cffffc740Guia Forever|r\n\nA versão " .. nova.v
                .. " do Guia já deve ter chegado.\nAtualizar leva só alguns segundos.")
            if ok and janela then nova.avisada = nova.v; diag("versao-chegou", nova.v); return true end
        end
        falta = 30                                           -- lutando, em masmorra ou sem lugar na tela: tenta de novo
    end
    if C_Timer and not L.esperaVersao then
        L.esperaVersao = true
        C_Timer.After(falta, function() L.esperaVersao = nil; pcall(L.AvisarVersaoChegou) end)
    end
    return false
end

-- Ouviu a versao de outro Guia.
local respondiVersao = {}
function L.OuviuVersao(v, quem, distribuicao)
    local minha = ns.D and ns.D.versao
    if not minha or type(v) ~= "string" then return end
    if L.VersaoMaisNova(v, minha) then
        -- Versao nova acabou de sair: o atualizador traz sozinho e o aviso com o botao aparece uns 15 min depois.
        -- So e problema se continuar velha por mais de 1 hora e meia (conta desde a 1a vez que ouviu, mesmo com /reload).
        MagoGuiaDB = MagoGuiaDB or {}
        local agoraS = agoraServidor()
        local nova = MagoGuiaDB.versaoNova
        if not nova then nova = { v = v, t = agoraS, tv = agoraS }; MagoGuiaDB.versaoNova = nova
        elseif L.VersaoMaisNova(v, nova.v) then nova.v, nova.tv = v, agoraS end
        -- O jogo acabou de abrir: o atualizador ainda nem teve tempo de trazer.
        if agoraS - (nova.t or agoraS) >= 90 * 60 and agoraS - (MagoGuiaDB.sessaoInicio or 0) >= 20 * 60 then
            L.AvisarAtualizar("Seu Guia está na versão " .. minha .. ", mas a " .. nova.v .. " saiu faz mais de 1 hora.", true)
        elseif nova.avisada == nova.v then
            -- Ja avisou no meio da tela e continua a antiga: recarregou antes de o arquivo chegar.
            if not L.avisouNova and DEFAULT_CHAT_FRAME then
                L.avisouNova = true
                pcall(DEFAULT_CHAT_FRAME.AddMessage, DEFAULT_CHAT_FRAME, "|cffffc740Guia Forever:|r a versão " .. nova.v
                    .. " ainda não chegou neste computador. Tente /reload daqui a 15 minutos.")
            end
        else
            L.AvisarVersaoChegou()
        end
    elseif L.VersaoMaisNova(minha, v) and quem and distribuicao ~= "WHISPER" then
        -- Quem esta com versao velha fica sabendo: responde direto para ele (1 vez por hora).
        if GetTime() - (respondiVersao[quem] or -9999) < 3600 then return end
        respondiVersao[quem] = GetTime()
        local function ir() pcall(C_ChatInfo.SendAddonMessage, PREFIXO, "V:" .. minha, "WHISPER", quem) end
        if C_Timer then C_Timer.After(1 + math.random() * 4, ir) else ir() end
    end
end

function L.DizerVersao()
    local v = ns.D and ns.D.versao
    if not v or not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    local m = "V:" .. v
    local n = numeroCanal()
    if n then pcall(C_ChatInfo.SendAddonMessage, PREFIXO, m, "CHANNEL", n) end
    local g = canalDoGrupo()
    if g then pcall(C_ChatInfo.SendAddonMessage, PREFIXO, m, g) end
    if IsInGuild and IsInGuild() then pcall(C_ChatInfo.SendAddonMessage, PREFIXO, m, "GUILD") end
end

-- Precos parados: so num /reload, com o jogo aberto ha 20 min ou mais.
function L.ConferirPrecosParados(inicial, recarga)
    MagoGuiaDB = MagoGuiaDB or {}
    local agora = agoraServidor()
    if inicial or not MagoGuiaDB.sessaoInicio then MagoGuiaDB.sessaoInicio = agora return false end
    if not recarga or agora - MagoGuiaDB.sessaoInicio < 20 * 60 then return false end
    local P = _G.MagoGuiaPrecos
    local t = type(P) == "table" and tonumber(P.tempo)
    if not t or t <= 0 then return false end
    local horas = math.floor((agora - t) / 3600)
    if horas < 3 then return false end
    return L.AvisarAtualizar("Os preços do Leilão não chegam há " .. horas .. " horas.")
end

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
    if nome ~= eu and nome ~= "?" then L.statusCanal.ouvidos[nome] = true end   -- grupo tambem conta (/guia canal)
    -- Versao de outro Guia (vale com qualquer opcao de precos).
    local v = msg:match("^V:([%d%.]+)$")
    if v then
        if nome ~= eu then L.OuviuVersao(v, remetente, distribuicao) end
        return
    end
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
    -- Anuncios abaixo do preco do NPC, achados no Leilao inteiro de outro jogador do Guia.
    local fN, qN, cN = msg:match("^N:(%a?%??):(%d+):(.+)$")
    if cN then
        if nome ~= eu and fN == minhaFaccao() then pcall(L.AnotarAbaixoNPC, tonumber(qN), cN, nome) end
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
    L.statusCanal.recebidos = L.statusCanal.recebidos + novos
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
    -- Trocou de faccao (o arquivo e da conta inteira): preco da Alianca nao serve para a Horda.
    local fac = minhaFaccao()
    if type(MagoGuiaDB) == "table" and fac and fac ~= "" then
        if MagoGuiaDB.precosFaccao and MagoGuiaDB.precosFaccao ~= fac then
            MagoGuiaDB.precosGrupo, MagoGuiaDB.varredura, MagoGuiaDB.abaixoNPC = nil, nil, nil
        end
        MagoGuiaDB.precosFaccao = fac
    end
    local g = precosGrupo()
    for id, x in pairs(g or {}) do
        if agoraServidor() - (x.t or 0) > VALE_GRUPO then g[id] = nil end
    end
end

local proximaPesquisa

-- Ordem da fila (Pablo, 17/12/2026): 0 o clique da pessoa; 1 o que esta na bolsa ou anunciado;
-- 2 a lista verde da Revenda ("compre"); 3 o resto (materiais e interesses do grupo).
local verdeIds, verdeOrdem, verdeQuando = {}, {}, -9999
local function verdesRevenda()
    if GetTime() - verdeQuando < 30 then return verdeIds end
    verdeQuando = GetTime()
    local ids, ordem = {}, {}
    local Din = ns.Dinheiro
    local ok, lista = pcall(function() return Din and Din.Revendas and Din.Revendas() end)
    if ok and type(lista) == "table" then
        for _, e in ipairs(lista) do
            if e.estado == "compre" and e.id and not ids[e.id] then ids[e.id] = true; ordem[#ordem + 1] = e.id end
        end
    end
    verdeIds, verdeOrdem = ids, ordem
    return ids
end
function L.VerdesRevenda() verdesRevenda(); return verdeOrdem end
function L.EsquecerVerdes() verdeQuando = -9999 end

local function naBolsa(id)
    if not (C_Item and C_Item.GetItemCount) then return false end
    local ok, n = pcall(C_Item.GetItemCount, id)
    return ok and type(n) == "number" and n > 0
end
local function prioridade(item)
    if item.doClique then return 0 end
    local meusA = L.MeusAnuncios and L.MeusAnuncios()
    if item.bolsa or item.meuAnuncio or item.naTela or (meusA and meusA[item.id]) or naBolsa(item.id) then return 1 end
    if verdesRevenda()[item.id] then return 2 end
    return 3
end
L.Prioridade = prioridade
-- Porcentagem de carregamento (pedido do Pablo, 17/12): quantos itens entraram na fila desde que o Leilao
-- abriu. O que ja saiu da fila (pesquisado, pulado ou desistido) conta como lido. Nao zera quando a fila
-- esvazia (o Pablo viu "0% a 100%, volta pra 0%" a cada releitura): a leva nova so baixa um pouco a conta.
-- Zera ao fechar o Leilao (L.LimparPesquisas).
local loteTotal = 0
local function contarNaFila(n)
    loteTotal = loteTotal + (n or 1)
end
-- feito, total, terminou (nil se nada entrou na fila desde que o Leilao abriu)
-- Conta so o que a pessoa espera ver (bolsa, listas do Mercado). A pesquisa de fundo (interesses, centenas de
-- itens a 1 por segundo) e a reconferencia da aba abaixo do NPC rodam caladas: antes o "Atualizando" nunca
-- acabava (Pablo, 20/12: "toda hora carregando, nunca para").
function L.ContaNaBarra(item) return item and not item.fundo and not item.forcar end
function L.ProgressoFila()
    if loteTotal <= 0 then return nil end
    local falta = (pesquisa and L.ContaNaBarra(pesquisa.item)) and 1 or 0
    for _, y in ipairs(fila) do if L.ContaNaBarra(y) then falta = falta + 1 end end
    return math.max(0, loteTotal - falta), loteTotal, falta == 0
end

-- Entra no fim da sua prioridade (ou no comeco dela, com `primeiro`).
local function porNaFila(item, primeiro)
    if not item.fundo and not item.forcar then contarNaFila() end
    local p = prioridade(item)
    item.prio = p
    local k = #fila + 1
    for i = 1, #fila do
        local q = fila[i].prio or 3
        if q > p or (primeiro and q == p) then k = i; break end
    end
    table.insert(fila, k, item)
end
function L.Fila() return fila end

-- Ritmo: a proxima pesquisa sai assim que o jogo deixa (IsThrottledMessageSystemReady e o evento
-- AUCTION_HOUSE_THROTTLED_SYSTEM_READY), com uma folga minima entre duas. Antes esperava 0,3 a 1 s parado
-- depois de cada resposta, e o passo de fundo mandava 1 item a cada 2 s (diag do Pablo, 17/12: ~1 por segundo).
local INTERVALO = 0.2
local ultimoEnvio = -9999
-- Chamar duas vezes nao faz mal: proximaPesquisa so manda se nao ha pesquisa em andamento e o jogo deixa.
local function seguir()
    if not C_Timer then return end
    local falta = math.max(0, INTERVALO - (GetTime() - ultimoEnvio))
    C_Timer.After(falta, proximaPesquisa)
end

local function terminarPesquisa(viu)
    local p = pesquisa
    if not p then return end
    pesquisa = nil
    diag(viu and "viu" or "sem-resposta", p.item.id, string.format("%.1fs", GetTime() - (p.quando or GetTime())))
    if not viu then
        -- Sem resposta: tenta de novo mais tarde (ate 3 vezes). Nunca anuncia sem ver o Leilao.
        tentativas[p.item.id] = (tentativas[p.item.id] or 0) + 1
        L.calado = L.calado or {}
        L.calado[p.item.id] = GetServerTime and GetServerTime() or 0      -- a aba abaixo do NPC nao garante preco sem resposta
        -- Falhou com o Leilao normal (sem a lista inteira chegando): na segunda vez, o item fica guardado como "nao
        -- responde" (1 dia; 7 na pesquisa de fundo) e sai das proximas filas. Antes cada um custava 3 s x 3 a cada vez
        -- que o Leilao abria, e a fila nunca acabava (Pablo, 20/12).
        local normal = not (L.LendoTudo and L.LendoTudo()) and not (L.SegurandoParaTudo and L.SegurandoParaTudo())
        if tentativas[p.item.id] >= 2 and normal and type(MagoGuiaDB) == "table" then
            MagoGuiaDB.semMercado = MagoGuiaDB.semMercado or {}
            MagoGuiaDB.semMercado[p.item.id] = GetServerTime and GetServerTime() or 0
        elseif tentativas[p.item.id] < 3 then porNaFila(p.item) end
        atualizarDepois()
        seguir()
        return
    end
    tentativas[p.item.id] = nil
    L.Respondeu(p.item.id)
    if L.calado then L.calado[p.item.id] = nil end
    if C_Timer then C_Timer.After(0.2, function() if L.AvisarLucro then pcall(L.AvisarLucro) end end) end
    local menor, meu = menorDeAgora(p)
    vivo[p.item.id] = { preco = menor, meu = meu, outros = menorDosOutros(p), faixas = faixasDe(p), quando = GetTime(), respondeu = true }
    chegouPreco()
    compartilhar(p.item.id, mercadoDe(vivo[p.item.id]))
    if L.ConferirAnuncio then L.ConferirAnuncio(p.item.id) end
    if menor then
        local anuncio = precoPara(p.item, vivo[p.item.id])
        if anuncio and not neutro then visto[p.item.id] = { anuncio = anuncio, mercado = mercadoDe(vivo[p.item.id]), quando = GetTime() } end
    end
    atualizarDepois()
    seguir()
end

local esperaMarcada = false
-- Pausa das pesquisas automaticas enquanto a pessoa anuncia (o clique dela tem prioridade).
local pausaAte = 0
-- Pedido do Leilao inteiro: a fila espera so enquanto o jogo prepara e o Guia le a lista (teto de 150 s).
-- Antes eram 120 s fixos, que seguiam mesmo depois de ler tudo (Pablo, 19/12: "toda vez fica travado em 0%").
local TETO_TUDO = 150
local tudoAte = 0
local function pausarPesquisas(seg)
    pausaAte = math.max(pausaAte, GetTime() + seg)
    if C_Timer then C_Timer.After(seg + 0.1, function() if proximaPesquisa then proximaPesquisa() end end) end
end
L.PausarPesquisas = pausarPesquisas
proximaPesquisa = function()
    if pesquisa or postando or not leilaoAbertoAgora() then return end
    -- Agora a fila anda rapido: o mouse em cima do Leilao e conferido a cada pesquisa (antes so a cada 2 s).
    if #fila > 0 and not fila[1].doClique and L.ConferirMouse then L.ConferirMouse() end
    -- Pausado: so passa a pesquisa que a propria pessoa pediu com o clique.
    if GetTime() < pausaAte and not (fila[1] and fila[1].doClique) then return end
    if GetTime() < tudoAte and not (fila[1] and fila[1].doClique) then return end
    -- Tela de comprar ou vender aberta: nada de pesquisa automatica (o botao Criar Leilao apagaria e
    -- acenderia). Fica na fila e sai quando a pessoa volta para a lista (o passo de fundo confere a cada 2 s).
    if L.TelaOcupada and L.TelaOcupada() and not (fila[1] and fila[1].doClique) then return end
    local item = table.remove(fila, 1)
    while item and ((not item.forcar and L.PrecoAgora(item)) or (item.fundo and L.Fresco and L.Fresco(item.id))) do item = table.remove(fila, 1) end
    if not item then return end
    local loc = (not item.chave) and localDe(item) or nil
    if not item.chave and not loc then return proximaPesquisa() end
    local ah = C_AuctionHouse
    local okR, pronto = pcall(ah.IsThrottledMessageSystemReady)
    if okR and pronto == false then
        -- Jogo ocupado: nunca pesquisa assim. O evento AUCTION_HOUSE_THROTTLED_SYSTEM_READY chama de novo
        -- assim que liberar; o relogio de 0,5 s fica so de reserva.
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
    ultimoEnvio = GetTime()
    pesquisa = { item = item, loc = loc, mercadoria = mercadoria, chave = chave, quando = GetTime() }
    diag("pesquisa", item.id, item.fundo and "fundo" or (item.doClique and "clique" or "fila"))
    local minha = pesquisa
    -- Visto no jogo: o Leilao as vezes nao responde a primeira pesquisa de um item, e a repeticao logo em seguida
    -- responde em menos de meio segundo. A de fundo tenta de novo depois de 1,5 s; a do clique espera 3 s.
    if C_Timer then C_Timer.After(item.fundo and 1.5 or 3, function() if pesquisa == minha then terminarPesquisa(false) end end) end
end

-- Coloca itens na fila de pesquisa (os que ainda nao tem preco de agora).
-- Clique da pessoa: o item vai para a frente da fila, mesmo que ja estivesse esperando la atras
-- (antes ficava preso atras das pesquisas de fundo, com a tela de vender aberta, e o "vendo o preco" nunca acabava)
-- e mesmo que o Leilao nao tenha respondido 3 vezes antes.
function L.PesquisarClique(item)
    if not (item and item.id) then return end
    for k = #fila, 1, -1 do if fila[k].id == item.id then table.remove(fila, k); loteTotal = loteTotal - 1 end end
    tentativas[item.id] = nil
    item.doClique = true
    item.prio = 0
    if not (pesquisa and pesquisa.item.id == item.id) then contarNaFila(); table.insert(fila, 1, item) end
    conhecidos[item.id] = item
    proximaPesquisa()
end

function L.Pesquisar(itens, primeiro)
    for _, x in ipairs(itens or {}) do
        if x.id then conhecidos[x.id] = x end
        local sem = type(MagoGuiaDB) == "table" and MagoGuiaDB.semMercado and MagoGuiaDB.semMercado[x.id]
        local recusado = sem and not x.doClique and (GetServerTime and GetServerTime() or 0) - sem < 86400
        if x.id and not recusado and (x.forcar or not L.PrecoAgora(x)) and not L.Buscando(x) and (x.forcar or (tentativas[x.id] or 0) < 3) then
            porNaFila(x, primeiro)
        end
    end
    proximaPesquisa()
end

-- Empilhavel (material, pocao) = mercadoria; bolsa, receita e equipamento = item unico.
function L.EhMercadoria(id)
    if C_Item and C_Item.GetItemMaxStackCount then
        local okP, pilha = pcall(C_Item.GetItemMaxStackCount, id)
        if okP and type(pilha) == "number" then return pilha > 1 end
    end
    local okI, _, _, _, _, _, classe = pcall(C_Item.GetItemInfoInstant, id)
    return not (okI and (classe == 1 or classe == 2 or classe == 4 or classe == 9))
end

-- O item respondeu: sai da lista dos que "nao respondem" (antes ficava recusado por 1 dia mesmo depois de responder).
function L.Respondeu(id)
    if type(MagoGuiaDB) == "table" and type(MagoGuiaDB.semMercado) == "table" then MagoGuiaDB.semMercado[id] = nil end
end

-- O jogo avisou que pode pesquisar de novo: a fila anda na hora.
function L.SistemaPronto()
    if not pesquisa and #fila > 0 then seguir() end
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
        L.Respondeu(a1)
        chegouPreco()
        compartilhar(a1, mercadoDe(vivo[a1]))
        if L.ConferirAnuncio then L.ConferirAnuncio(a1) end
        if menor then
            local anuncio = precoPara(item, vivo[a1])
            if anuncio and not neutro then visto[a1] = { anuncio = anuncio, mercado = mercadoDe(vivo[a1]), quando = GetTime() } end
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
            L.Respondeu(a1)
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
        L.PesquisarClique(item)
        avisar("vendo o preço de agora de " .. item.nome .. ". Clique de novo em 1 segundo.")
        atualizarDepois()
        return
    end
    local preco, como = precoPara(item, v)
    if not preco then
        if not v.respondeu then
            L.PesquisarClique(item)
            avisar("o Leilão não respondeu sobre " .. item.nome .. ". Vendo de novo, clique em 1 segundo.")
        else
            avisar("sem preço para " .. item.nome .. ".")
        end
        return
    end
    if math.floor(preco * 0.95) <= (item.lojaCada or 0) then
        avisar(item.nome .. ": agora o comerciante paga mais que o Leilão, " .. moedas(item.lojaCada or 0) .. ". Venda a ele.")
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

-- Quantos estao a venda agora, de outros vendedores, no que voce viu no Leilao nos ultimos 30 min (Davi, 18/12:
-- a Revenda dizia 36 pela foto do robo e havia muito mais). O jogo mostra ate 30 faixas de preco: com 30, e "pelo menos".
function L.AVendaAgora(id)
    local v = id and vivo[id]
    if not (v and type(v.faixas) == "table" and #v.faixas > 0 and GetTime() - (v.quando or 0) <= 1800) then return nil end
    local total = 0
    for _, f in ipairs(v.faixas) do total = total + (f[2] or 0) end
    return total, #v.faixas >= 30
end

-- Um amigo viu o item depois de voce? O preco do grupo guarda sempre o mais novo (o seu entra como "você"),
-- entao basta ver de quem e. Compara hora do servidor com hora do servidor.
-- Mas o que VOCE acabou de ver no Leilao (ate 10 min) vale mais: sem isso, com voce e um amigo no Leilao
-- ao mesmo tempo, o preco pulava entre o seu e o dele a cada segundo (e o aviso de alta/queda piscava).
local MEU_VALE = 600
function L.AmigoMaisNovo(id)
    local p, _, de = L.DoGrupo(id)
    if p == nil or de == "você" then return false end
    local v, w = id and vivo[id], id and visto[id]
    local q = math.max((v and v.preco and v.quando) or -99999, (w and w.quando) or -99999)
    return GetTime() - q > MEU_VALE
end

function L.Visto(id)
    local v = id and visto[id]
    if v and GetTime() - v.quando <= 3600 then return v.anuncio, v.mercado or v.anuncio end
end

function L.LimparPesquisas()
    fila, pesquisa, postando, aguardando = {}, nil, nil, nil
    vivo, tentativas, conhecidos = {}, {}, {}
    loteTotal = 0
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

-- Quando o Guia viu cada venda (id do leilao -> hora do servidor). Limpa as de mais de 1 dia.
local function vendaVista()
    if type(MagoGuiaDB) ~= "table" then return nil end
    MagoGuiaDB.vendaVista = MagoGuiaDB.vendaVista or {}
    local t, agoraS = MagoGuiaDB.vendaVista, GetServerTime and GetServerTime() or 0
    for k, v in pairs(t) do if type(v) ~= "number" or agoraS - v > 86400 then t[k] = nil end end
    return t
end

-- "chega em 40 min" ou "já está no correio".
local function textoChega(chega)
    local agoraS = GetServerTime and GetServerTime() or 0
    if not chega or chega <= agoraS then return "o dinheiro já está no correio" end
    local min = math.ceil((chega - agoraS) / 60)
    return "o dinheiro chega ao correio em " .. min .. " min"
end

-- O que voltou do Leilao sem vender (ideia do Pablo). Quando o anuncio expira, o item volta por carta; o assunto
-- diz se expirou ou vendeu. Conta RODADAS seguidas: cinco pilhas que voltam juntas sao uma vez. Vendeu, zera.
-- MagoGuiaCharDB.voltou = { itens = { [id] = { nome, voltas = {hora...}, venda } }, cartas = { {id, qtd, hora} }, pedia = { [id] = preco } }
do
    local DIA, VIDA = 86400, 30          -- a carta do Leilao fica 30 dias no correio
    local V = {}
    L.Voltou = V
    local function agoraS() return GetServerTime and GetServerTime() or 0 end
    local function guardado()
        if type(MagoGuiaCharDB) ~= "table" then MagoGuiaCharDB = {} end
        local t = MagoGuiaCharDB.voltou
        if type(t) ~= "table" then t = {}; MagoGuiaCharDB.voltou = t end
        t.itens, t.cartas, t.pedia = t.itens or {}, t.cartas or {}, t.pedia or {}
        return t
    end
    -- "Leilao expirado: %s" do jogo vira um padrao de busca.
    local function bate(assunto, formato)
        if type(assunto) ~= "string" or type(formato) ~= "string" then return nil end
        local p = formato:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "%%d+")
        return assunto:match("^" .. p .. "$")
    end
    function V.Pedia(id, cada) if id and cada then guardado().pedia[id] = cada end end
    function V.Vendeu(id, quando)
        local r = guardado().itens[id]
        if r and quando > (r.venda or 0) then r.venda = quando end
    end
    -- Quantas rodadas seguidas voltaram sem vender, nos ultimos 30 dias.
    function V.Vezes(id)
        local r = id and type(MagoGuiaCharDB) == "table" and type(MagoGuiaCharDB.voltou) == "table"
            and MagoGuiaCharDB.voltou.itens and MagoGuiaCharDB.voltou.itens[id]
        if not r then return 0 end
        local n, limite = 0, math.max(r.venda or 0, agoraS() - VIDA * DIA)
        for _, t in ipairs(r.voltas) do if t > limite then n = n + 1 end end
        return n, r
    end
    function V.Conselho(id, vezes)
        if vezes < 2 then return nil end
        local pedia = guardado().pedia[id]
        local okL, loja = pcall(function() return (select(11, C_Item.GetItemInfo(id))) end)
        loja = okL and tonumber(loja) or 0
        if ns.Dinheiro and ns.Dinheiro.SemVendaNPC and ns.Dinheiro.SemVendaNPC(id) then loja = 0 end   -- comerciante recusa
        -- Pedindo muito mais que o comerciante paga, o problema e o preco, nao o Leilao.
        if vezes >= 3 and loja > 0 and pedia and pedia * 0.95 <= loja * 3 then return "Melhor vender no comerciante.", loja end
        return vezes >= 3 and "Baixe bem o preço." or "Tente um preço menor.", loja
    end
    function V.Frase(id)
        local n = V.Vezes(id)
        if n < 1 then return nil end
        local c = V.Conselho(id, n)
        return "Voltou " .. n .. (n == 1 and " vez" or " vezes seguidas") .. " do Leilão sem vender." .. (c and (" " .. c) or "")
    end
    function V.LerCorreio()
        if not ns.Ligado("anuncios") or type(GetInboxNumItems) ~= "function" or type(GetInboxHeaderInfo) ~= "function" then return end
        local db, agora = guardado(), agoraS()
        for k = #db.cartas, 1, -1 do if agora - db.cartas[k][3] > (VIDA + 1) * DIA then table.remove(db.cartas, k) end end
        local jaVista, vendas, mudou = {}, {}, {}
        -- O jogo costuma dizer o prazo da carta com fracao de dia (hora exata). Se so disser dias inteiros, a folga e maior.
        for c = 1, GetInboxNumItems() or 0 do
            local dias = select(7, GetInboxHeaderInfo(c))
            if type(dias) == "number" and dias % 1 ~= 0 then db.exato = true end
        end
        for c = 1, GetInboxNumItems() or 0 do
            local _, _, _, assunto, _, _, dias = GetInboxHeaderInfo(c)
            if type(dias) == "number" then
                local hora = math.floor(agora + (dias - VIDA) * DIA)
                if bate(assunto, AUCTION_EXPIRED_MAIL_SUBJECT) then
                    for anexo = 1, ATTACHMENTS_MAX_RECEIVE or 12 do
                        local nome, id, _, qtd = GetInboxItem(c, anexo)
                        if nome and type(id) == "number" then
                            qtd = qtd or 1
                            -- A mesma carta aparece a cada visita: cada carta conhecida casa com uma so.
                            local folga, conhecida = db.exato and 120 or DIA + 120, false
                            for k, v in ipairs(db.cartas) do
                                if not jaVista[k] and v[1] == id and v[2] == qtd and math.abs(v[3] - hora) <= folga then
                                    jaVista[k], conhecida = true, true
                                    break
                                end
                            end
                            if not conhecida then
                                db.cartas[#db.cartas + 1] = { id, qtd, hora }
                                jaVista[#db.cartas] = true
                                local r = db.itens[id] or { voltas = {} }
                                db.itens[id], r.nome = r, nome
                                local mesma = false
                                for _, t in ipairs(r.voltas) do if math.abs(t - hora) <= 3600 then mesma = true end end
                                if not mesma then
                                    r.voltas[#r.voltas + 1] = hora
                                    table.sort(r.voltas)
                                    if #r.voltas > 20 then table.remove(r.voltas, 1) end
                                    mudou[id] = true
                                end
                            end
                        end
                    end
                elseif type(GetInboxInvoiceInfo) == "function" then
                    local tipo, nome = GetInboxInvoiceInfo(c)
                    if tipo == "seller" and nome then vendas[nome] = math.max(vendas[nome] or 0, hora) end
                end
            end
        end
        for id, r in pairs(db.itens) do
            if vendas[r.nome] then V.Vendeu(id, vendas[r.nome]) end
            if agora - (r.voltas[#r.voltas] or 0) > VIDA * DIA then db.itens[id] = nil end
        end
        for id in pairs(mudou) do
            if V.Vezes(id) >= 3 then avisar(db.itens[id].nome .. ": " .. V.Frase(id):gsub("^V", "v")) end
        end
        if next(mudou) and L.Atualizar then L.Atualizar() end
    end
    function V.Lista()
        local t = {}
        for id, r in pairs(guardado().itens) do
            local n = V.Vezes(id)
            if n > 0 then
                local c, loja = V.Conselho(id, n)
                t[#t + 1] = { id = id, nome = r.nome, vezes = n, pedia = guardado().pedia[id], conselho = c, loja = loja }
            end
        end
        table.sort(t, function(a, b) if a.vezes ~= b.vezes then return a.vezes > b.vezes end return (a.nome or "") < (b.nome or "") end)
        return t
    end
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
                L.Voltou.Vendeu(id, GetServerTime and GetServerTime() or 0)
                m.vendidos = m.vendidos + qtd
                m.valorVendido = m.valorVendido + (cada or 0)     -- no vendido o jogo ja manda o total da venda (print do Davi: 12 Linhos, 228)
                -- O dinheiro so chega ao correio 1 hora depois da venda. O jogo diz quanto falta
                -- (timeLeftSeconds); sem isso, conta 1 hora a partir de quando o Guia viu a venda.
                local agoraS = GetServerTime and GetServerTime() or 0
                local chega
                if type(info.timeLeftSeconds) == "number" and info.timeLeftSeconds > 0 then
                    chega = agoraS + info.timeLeftSeconds
                    -- Hora da venda (o dinheiro chega 1 hora depois), para o horario que mais vende.
                    if ns.Horas and info.auctionID then pcall(ns.Horas.Anotar, m.nome, chega - 3600, ns.Horas.ANUNCIO, info.auctionID) end
                else
                    local vistos = vendaVista()
                    local idL = info.auctionID
                    if vistos and idL then
                        vistos[idL] = vistos[idL] or agoraS
                        chega = vistos[idL] + 3600
                    end
                end
                if chega and (not m.chega or chega > m.chega) then m.chega = chega end
                m.aCair = m.aCair or {}
                m.aCair[#m.aCair + 1] = { v = cada or 0, t = chega or 0 }      -- uma a uma: cada venda cai numa hora
            else
                m.qtd = m.qtd + qtd
                m.leiloes[#m.leiloes + 1] = info.auctionID
                if cada and (not m.cada or cada < m.cada) then m.cada = cada end
                L.Voltou.Pedia(id, m.cada)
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
            c[id] = { nome = m.nome, cada = m.cada, qtd = m.qtd, vendidos = m.vendidos, valorVendido = m.valorVendido, chega = m.chega, aCair = m.aCair,
                outros = L.Concorrente(m, velho), quando = GetServerTime and GetServerTime() or 0 }
        end
    end
    -- Pesquisa o preco de agora de cada item anunciado (para saber se venderam mais barato).
    local busca = {}
    for _, m in pairs(novos) do
        if m.qtd > 0 then busca[#busca + 1] = { id = m.id, nome = m.nome, chave = m.chave, mercadoria = m.mercadoria, meuAnuncio = true } end
    end
    pcall(L.MostrarACair)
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

-- Preco do concorrente para a aba Anuncios, com a mesma regra do aviso do chat: anuncio solto a preco de lixo nao
-- conta, e quem ja esta no piso nao precisa baixar. Antes a aba mandava baixar (e pagar a taxa) quando o chat calava.
function L.Concorrente(m, v)
    if not v then return nil end
    local p = precoJusto(v.faixas) or v.outros
    if p and m.cada and p < m.cada and situacao(m, v.outros) ~= "barato" then return nil end
    return p
end

-- Depois de cada pesquisa: guarda o preco dos outros e avisa no chat uma vez.
function L.ConferirAnuncio(id)
    local m = meus[id]
    local v = vivo[id]
    if not m or not v then return end
    local c = caderno()
    if c and c[id] then c[id].outros = L.Concorrente(m, v); c[id].quando = GetServerTime and GetServerTime() or 0 end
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
local TOPO_CONTEUDO = -74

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
    b:SetSize(largura, 22)
    b.fundo = b:CreateTexture(nil, "BACKGROUND", nil, 3)
    b.fundo:SetAllPoints()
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
    -- Um clique da pessoa tambem serve para pedir o Leilao inteiro (o jogo so atende pedido feito num clique).
    b:SetScript("OnClick", function(...) if L.PedirTudo then pcall(L.PedirTudo, "clique") end; return aoClicar(...) end)
    return b
end

local function marcar(b, ativo)
    b.linha:SetShown(ativo)
    if b.fundo then
        if ativo then b.fundo:SetColorTexture(1, 0.78, 0.3, 0.13) else b.fundo:SetColorTexture(1, 1, 1, 0.035) end
    end
    if ativo then b.rotulo:SetTextColor(1, 0.82, 0.35) else b.rotulo:SetTextColor(0.6, 0.6, 0.66) end
end

local function criarLinha(E)
    local b = CreateFrame("Button", nil, painel)
    b:SetSize(LARGURA - 2 * MARGEM + 4, ALT_LINHA - 2)
    b.zebra = b:CreateTexture(nil, "BACKGROUND", nil, 2)
    b.zebra:SetAllPoints()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    E.cor(hl, 1, 0.85, 0.4, 0.10)
    b.aro = b:CreateTexture(nil, "BACKGROUND", nil, 3)
    b.aro:SetSize(30, 30)
    b.aro:SetPoint("LEFT", 3, 0)
    b.icone = b:CreateTexture(nil, "ARTWORK")
    b.icone:SetSize(28, 28)
    b.icone:SetPoint("CENTER", b.aro, "CENTER")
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
    b:SetScript("OnClick", function(self)
        if L.PedirTudo then pcall(L.PedirTudo, "clique") end
        if self.dados and self.dados.clique then self.dados.clique() end
    end)
    b:SetScript("OnEnter", function(self)
        local d = self.dados
        if not d or not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        -- A linha ja traz a dica dela: o bloco do Guia dos itens da bolsa nao entra por cima (ficava repetido).
        GameTooltip.guiaSemDica = d.dica and true or nil
        if d.bolsa then
            pcall(GameTooltip.SetBagItem, GameTooltip, d.bolsa, d.espaco)
        elseif d.itemID then
            pcall(GameTooltip.SetItemByID, GameTooltip, d.itemID)
        else
            GameTooltip:AddLine(d.titulo or "", 1, 0.82, 0.35)
        end
        GameTooltip.guiaSemDica = nil
        if d.dica then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Guia Forever", 0.79, 0.65, 0.35)
            L.EscreverDica(GameTooltip, d.dica)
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
    -- Com o Leilao aberto e sem ele sao dois lugares: cada um volta onde a pessoa deixou.
    ns.Janela.Arrastavel(painel, function()
        local ah = _G.AuctionHouseFrame
        return ah and ah:IsShown() and "mercado_leilao" or "mercado"
    end)
    painel:Hide()
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "MagoGuiaLeilao") end
    if ns.Janela.PorCima then ns.Janela.PorCima(painel) end
    -- Base quase opaca: o que esta atras (nomes de jogadores, cenario) nao aparece pelo painel.
    local base0 = painel:CreateTexture(nil, "BACKGROUND", nil, 0)
    base0:SetAllPoints()
    E.cor(base0, 0.04, 0.04, 0.06, 0.92)
    local fundo = painel:CreateTexture(nil, "BACKGROUND", nil, 1)
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    E.moldura(painel, E.OURO[1], E.OURO[2], E.OURO[3], 0.9)

    -- Cabecalho: moeda, titulo e, embaixo dele, de quando sao os precos.
    local brilho = painel:CreateTexture(nil, "BACKGROUND", nil, 2)
    brilho:SetPoint("TOPLEFT", 1, -1); brilho:SetPoint("TOPRIGHT", -1, -1); brilho:SetHeight(40)
    E.cor(brilho, E.OURO[1], E.OURO[2], E.OURO[3], 0.05)
    local moeda = painel:CreateTexture(nil, "ARTWORK")
    moeda:SetSize(26, 26)
    moeda:SetPoint("TOPLEFT", MARGEM, -9)
    moeda:SetTexture("Interface\\Icons\\INV_Misc_Coin_02")
    moeda:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local aroMoeda = painel:CreateTexture(nil, "BACKGROUND", nil, 3)
    aroMoeda:SetPoint("TOPLEFT", moeda, -1, 1); aroMoeda:SetPoint("BOTTOMRIGHT", moeda, 1, -1)
    E.cor(aroMoeda, E.OURO[1], E.OURO[2], E.OURO[3], 0.7)
    local titulo = E.texto(painel, "GameFontNormal", nil, E.OURO[1], E.OURO[2], E.OURO[3])
    titulo:SetPoint("TOPLEFT", moeda, "TOPRIGHT", 9, -1)
    titulo:SetText(ns.Janela.TituloDe and ns.Janela.TituloDe("MERCADO") or "MERCADO")
    painel.titulo = titulo
    painel.idade = E.texto(painel, "GameFontDisableSmall", nil)
    painel.idade:SetPoint("TOPLEFT", titulo, "BOTTOMLEFT", 0, -2)
    painel.idade:SetPoint("RIGHT", painel, "RIGHT", -60, 0)
    if painel.idade.SetWordWrap then painel.idade:SetWordWrap(false) end
    if ns.Opcoes and ns.Opcoes.BotaoEngrenagem then
        -- Mesmo tamanho e estilo do X do jogo, com um respiro entre os dois.
        local eng = ns.Opcoes.BotaoEngrenagem(painel, 20, "painel")
        eng:SetPoint("TOPRIGHT", -30, -4)
    end
    painel.idade:SetJustifyH("LEFT")
    local fechar = CreateFrame("Button", nil, painel, "UIPanelCloseButton")
    fechar:SetSize(22, 22)
    fechar:SetPoint("TOPRIGHT", -3, -3)
    fechar:SetScript("OnClick", function() painel:Hide() end)

    abas = {}
    local nomes = { { "bolsa", "Vender" }, { "prof", "Profissões" }, { "mat", "Materiais" }, { "anuncios", "Anúncios" } }
    local larg = math.floor((LARGURA - 2 * MARGEM) / #nomes)
    for k, par in ipairs(nomes) do
        local b = botaoAba(painel, E, par[2], larg - 6, function() aba = par[1]; L.Atualizar() end)
        b:SetPoint("TOPLEFT", MARGEM + (k - 1) * larg, -44)
        abas[par[1]] = b
    end
    local base = painel:CreateTexture(nil, "ARTWORK")
    base:SetHeight(1)
    base:SetPoint("TOPLEFT", MARGEM, -67)
    base:SetPoint("TOPRIGHT", -MARGEM, -67)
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

    -- Cartao de destaque no topo da aba: o numero que importa agora.
    cartao = CreateFrame("Frame", nil, painel)
    cartao:SetSize(LARGURA - 2 * MARGEM, 46)
    cartao.fundo = cartao:CreateTexture(nil, "BACKGROUND", nil, 2)
    cartao.fundo:SetAllPoints()
    cartao.barra = cartao:CreateTexture(nil, "ARTWORK")
    cartao.barra:SetPoint("TOPLEFT"); cartao.barra:SetPoint("BOTTOMLEFT"); cartao.barra:SetWidth(3)
    cartao.rotulo = E.texto(cartao, "GameFontDisableSmall", nil)
    cartao.rotulo:SetPoint("TOPLEFT", 12, -7)
    cartao.valor = E.texto(cartao, "GameFontNormalLarge", nil)
    if cartao.valor.SetWordWrap then cartao.valor:SetWordWrap(false) end
    cartao.valor:SetPoint("TOPLEFT", cartao.rotulo, "BOTTOMLEFT", 0, -3)
    cartao.dica = E.texto(cartao, "GameFontHighlightSmall", 170)
    cartao.dica:SetPoint("RIGHT", -10, 0)
    cartao.dica:SetJustifyH("RIGHT")
    cartao:Hide()

    -- Aba vazia: um icone apagado e duas frases no meio, em vez de uma linha cinza solta.
    vazioF = CreateFrame("Frame", nil, painel)
    vazioF:SetSize(LARGURA - 2 * MARGEM, 150)
    vazioF.icone = vazioF:CreateTexture(nil, "ARTWORK")
    vazioF.icone:SetSize(40, 40)
    vazioF.icone:SetPoint("TOP", 0, -14)
    vazioF.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    vazioF.icone:SetAlpha(0.5)
    vazioF.titulo = E.texto(vazioF, "GameFontHighlight", LARGURA - 2 * MARGEM - 20)
    vazioF.titulo:SetPoint("TOP", vazioF.icone, "BOTTOM", 0, -10)
    vazioF.titulo:SetJustifyH("CENTER")
    vazioF.dica = E.texto(vazioF, "GameFontDisableSmall", LARGURA - 2 * MARGEM - 40)
    vazioF.dica:SetPoint("TOP", vazioF.titulo, "BOTTOM", 0, -6)
    vazioF.dica:SetJustifyH("CENTER")
    vazioF:Hide()
end

function L.SegurarParaTudo()
    tudoAte = GetTime() + TETO_TUDO
    if C_Timer then C_Timer.After(TETO_TUDO + 0.1, function() if proximaPesquisa then proximaPesquisa() end end) end
end
function L.LiberarDoTudo()
    if tudoAte == 0 then return end
    tudoAte = 0
    if proximaPesquisa then proximaPesquisa() end
end
function L.SegurandoParaTudo() return GetTime() < tudoAte end

local lendoTudo = false   -- lendo o Leilao inteiro agora (L.LerTudo, mais abaixo)
function L.LendoTudo() return lendoTudo end
local aguardandoTudo = false   -- pediu o Leilao inteiro e o jogo ainda nao mandou (L.PedirTudo)
local tudoLido, tudoTotal = 0, 0

-- Porcentagem de carregamento, numa linha curta (pedido do Pablo, 17/12): a fila de precos e o Leilao inteiro.
-- nil quando nao ha nada lendo nem nada lido desde que o Leilao abriu.
function L.TextoProgresso()
    if not leilaoAberto() then return nil end
    local partes = {}
    -- O motivo vem primeiro: o cabecalho e curto e o fim da linha some (antes so se via "0%, em pausa").
    if lendoTudo and tudoTotal > 0 then
        partes[#partes + 1] = "Lendo o Leilão inteiro: " .. math.min(99, math.floor(tudoLido / tudoTotal * 100)) .. "%"
    elseif aguardandoTudo then
        local ha = L.quandoPediuTudo and math.max(0, math.floor(GetTime() - L.quandoPediuTudo)) or nil
        partes[#partes + 1] = "Leilão inteiro: esperando o jogo" .. (ha and ha >= 5 and (" (" .. ha .. " s)") or "")
    end
    local feito, total, terminou = L.ProgressoFila()
    if total and not terminou then
        local pct = math.min(99, math.floor(feito / total * 100))
        local porque = ""
        if GetTime() < tudoAte and #partes > 0 then porque = ""
        elseif GetTime() < pausaAte then porque = ", espera você parar de pesquisar"
        elseif L.TelaOcupada and L.TelaOcupada() then porque = ", espera você terminar de comprar ou anunciar" end
        partes[#partes + 1] = "Lendo preços: " .. pct .. "%" .. porque
    end
    if #partes > 0 then return CINZA .. table.concat(partes, " · ") .. "|r" end
    if total and terminou then return VERDE .. "Preços em dia|r" end
    return nil
end
-- Ainda lendo algo (o Leilao inteiro ou a fila de pesquisas)? "Precos em dia" nao conta.
function L.Atualizando()
    if not leilaoAberto() then return false end
    if lendoTudo or aguardandoTudo then return true end
    local _, total, terminou = L.ProgressoFila()
    return (total and not terminou) and true or false
end
local ultimoProgresso
-- So troca o texto do topo do Mercado (nada de redesenhar a janela: nao pisca).
function L.MostrarProgresso()
    if not (painel and painel:IsShown() and painel.idade) then return end
    local t = L.TextoProgresso()
    if t and t ~= ultimoProgresso then ultimoProgresso = t; painel.idade:SetText(t) end
end

local function idadeTexto()
    -- Com o Leilao aberto, o que vale e o preco lido agora.
    if leilaoAberto() then
        -- Leilao dos goblins (Pablo, 18/12: "travado 53 min"): mercado separado, o preco daqui nao vai nem vem dos amigos.
        if L.Neutro and L.Neutro() then return "|cffffcc00Leilão neutro: preços só daqui|r" end
        local prog = L.TextoProgresso()
        if prog then ultimoProgresso = prog; return prog end
        for _, v in pairs(vivo) do
            if v.respondeu and GetTime() - v.quando <= VALIDADE then return "|cff66ff66" .. "Preços de agora|r" end
        end
    end
    if lendoTudo then return CINZA .. "Lendo o Leilão inteiro...|r" end
    local meu, dele = ns.Dinheiro.TempoPrecos()
    local t = math.max(meu or 0, dele or 0)
    local tg, de = L.GrupoMaisNovo()
    local doAmigo = tg and tg > t
    if doAmigo then t = tg end
    if t <= 0 or not GetServerTime then return "" end
    local min = math.floor((GetServerTime() - t) / 60)
    -- Curto: o topo do Mercado tem pouco espaco (antes cortava em "preços de 12 min atrás...").
    local quem = (doAmigo and de and de ~= "você") and (", vistos por " .. de) or ""
    if doAmigo and min < 1 then return "|cff66ff66" .. "Preços de agora|r" .. quem end
    if min < 60 then return "Preços de " .. math.max(min, 0) .. " min atrás" .. quem end
    if min < 2880 then return "Preços de " .. math.floor(min / 60) .. " h atrás" .. quem end
    return "Preços de " .. math.floor(min / 1440) .. " dias atrás"
end

-- Montagem: cada aba chama secao() e linha() em ordem; o painel cresce sozinho.
local montagem
local function comecar(y) montagem = { y = y, l = 0, s = 0 } end

local function secao(texto, extra)
    if montagem.s >= MAX_SECOES then return end
    montagem.s = montagem.s + 1
    local f = secoes[montagem.s]
    montagem.y = montagem.y - 10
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
    b.zebra:SetColorTexture(1, 1, 1, (montagem.l % 2 == 1) and 0.035 or 0.012)
    local q = d.qualidade
    if not q and (d.itemID or d.id) and C_Item and C_Item.GetItemQualityByID then
        local okQ, qq = pcall(C_Item.GetItemQualityByID, d.itemID or d.id); if okQ then q = qq end
    end
    local cr, cg, cb = 0.35, 0.35, 0.38
    if q and q >= 2 and C_Item and C_Item.GetItemQualityColor then
        local okC, r1, g1, b1 = pcall(C_Item.GetItemQualityColor, q); if okC and r1 then cr, cg, cb = r1, g1, b1 end
    end
    b.aro:SetColorTexture(cr, cg, cb, 0.9)
    b.nome:SetText(d.nome or "")
    b.sub:SetText(d.sub or "")
    b.valor:SetText(d.valor or "")
    b.valor2:SetText(d.valor2 or "")
    -- O texto de baixo para antes do texto da direita (antes um passava por cima do outro).
    do
        local largura = b:GetWidth() - 2 - 30 - 8 - 4
        local w2 = (d.valor2 and d.valor2 ~= "" and b.valor2.GetStringWidth) and (b.valor2:GetStringWidth() or 0) or 0
        if w2 > 0 then largura = largura - w2 - 10 end
        if largura > 40 then b.sub:SetWidth(largura) end
    end
    if d.botao then b.botao:SetText(d.botao); b.botao:Show() else b.botao:Hide() end
    b:Show()
    montagem.y = montagem.y - ALT_LINHA
    return true
end

-- Cartao de destaque: rotulo pequeno, valor grande e uma dica a direita.
local function destaque(rotulo, valor, dica, r, g, b)
    if not cartao then return end
    r, g, b = r or 1, g or 0.82, b or 0.35
    cartao:ClearAllPoints()
    cartao:SetPoint("TOPLEFT", MARGEM, montagem.y - 4)
    cartao.fundo:SetColorTexture(r, g, b, 0.08)
    cartao.barra:SetColorTexture(r, g, b, 0.9)
    cartao.rotulo:SetText(rotulo or "")
    cartao.valor:SetText(valor or "")
    cartao.dica:SetText(dica or "")
    -- O valor grande nunca passa por cima da dica da direita: o que nao couber termina em "...".
    local wd = (dica and dica ~= "" and cartao.dica.GetStringWidth) and (cartao.dica:GetStringWidth() or 0) or 0
    cartao.valor:SetWidth(math.max(60, cartao:GetWidth() - 12 - wd - 18))
    cartao:Show()
    montagem.y = montagem.y - 54
end

-- Aba vazia, com o que fazer.
local function vazio(icone, titulo, dica)
    if not vazioF then return end
    vazioF:ClearAllPoints()
    vazioF:SetPoint("TOP", painel, "TOP", 0, montagem.y - 20)
    vazioF.icone:SetTexture(icone or 134400)
    if vazioF.icone.SetDesaturated then vazioF.icone:SetDesaturated(true) end
    vazioF.titulo:SetText(titulo or "")
    vazioF.dica:SetText(dica or "")
    vazioF:Show()
    montagem.y = montagem.y - 20 - 14 - 40 - 10 - alturaDe(vazioF.titulo) - 6 - alturaDe(vazioF.dica) - 10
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
        { "LEILAO", "Vale anunciar no Leilão", (not aberto) and "quando passar por lá" or nil },
        { "DESENCANTAR", "Melhor desencantar", nil },
        { "VENDER", "Pode vender ao comerciante", nil },
        { "BANCO", "Guarde no banco", "o preço costuma subir" },
    }
    local algum = false
    local totalAgora = 0
    local nItens = #grupos.LEILAO + #grupos.DESENCANTAR + #grupos.VENDER
    -- O cartao e preenchido no fim, com o valor que de fato entra (o preco de agora muda o total).
    if nItens > 0 then destaque("", "", "", 0.4, 1, 0.45) end
    -- Lucro garantido no topo: comprar no Leilao e vender no NPC na hora.
    if aberto then
        local lucro = L.LucroGarantido()
        if #lucro > 0 then
            algum = true
            secao("Lucro garantido", "compre aqui e venda ao comerciante")
            for _, x in ipairs(lucro) do
                local nome = (ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(x.id)) or ("item " .. x.id)
                local okI, _, _, _, _, icone = pcall(C_Item.GetItemInfoInstant, x.id)
                local d = {
                    icone = okI and icone or nil,
                    nome = nome .. (x.qtd > 1 and (CINZA .. "  (" .. x.qtd .. ")|r") or ""),
                    sub = CINZA .. "compre por até " .. moedas(x.preco) .. " e venda por " .. moedas(x.npc) .. "|r",
                    valor = VERDE .. "+" .. moedas(x.total) .. "|r",
                    dica = { "Está mais barato aqui do que o comerciante paga.", "Clique para abrir no Leilão. Compre até "
                        .. moedas(x.preco) .. " cada um e venda ao comerciante. Sobram " .. moedas(x.total) .. " no total." },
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
                    icone = x.textura, bolsa = x.bolsa, espaco = x.espaco, id = x.id,
                    nome = x.nome .. (qtd > 1 and (CINZA .. "  (" .. qtd .. ")|r") or ""),
                    valor = moedas(x.valorTotal),
                }
                local rende = x.valorTotal
                if o[1] == "LEILAO" and aberto then
                    local preco = L.PrecoPara(x)
                    if preco and math.floor(preco * 0.95) <= (x.lojaCada or 0) then
                        d.sub = AMARELO .. "agora o comerciante paga mais|r"
                        d.apagado = true
                        rende = (x.lojaCada or 0) * qtd
                        d.valor = VERDE_LOJA .. moedas(rende) .. "|r"
                    elseif preco then
                        -- Um preco grande (o de anunciar) e, escrito embaixo, quanto voce recebe.
                        rende = math.floor(preco * qtd * 0.95)
                        d.valor = moedas(preco)
                        d.valor2 = qtd > 1 and "cada um" or ""
                        d.sub = CINZA .. "Se vender, você recebe " .. moedas(rende) .. "|r"
                    elseif L.Buscando(x) then
                        d.sub = CINZA .. "Vendo o preço de agora...|r"
                    else
                        d.sub = CINZA .. "Clique para ver o preço|r"
                    end
                elseif o[1] == "BANCO" then
                    d.sub = CINZA .. "Hoje renderia " .. moedas((x.leilaoCada or 0) * qtd) .. "|r"
                    d.valor = TURQUESA .. moedas(x.valorTotal) .. "|r"
                    d.valor2 = "no preço normal"
                    d.dica = { "O preço está baixo hoje, mas este item vende bem. Guarde no banco, que eu aviso quando subir." }
                    rende = 0
                elseif x.semLucro then
                    d.sub = CINZA .. "No Leilão, a taxa levaria o lucro|r"
                else
                    d.sub = ""
                end
                totalAgora = totalAgora + rende
                if o[1] == "LEILAO" then
                    d.dica = { aberto and "Clique para anunciar um pouquinho abaixo do mais barato de agora." or "Guarde até passar no Leilão." }
                    local okH, hora = pcall(function() return ns.Horas and ns.Horas.FraseItem(x.id) end)
                    if okH and hora then d.dica[#d.dica + 1] = hora end
                    local okT, tempo = pcall(L.FrasePorTempo, x)
                    if okT and tempo then d.dica[#d.dica + 1] = tempo end
                    local okA, frases = pcall(ns.Dinheiro.FrasesAltas, x.id)
                    if okA and frases then for _, f in ipairs(frases) do d.dica[#d.dica + 1] = f end end
                    if aberto then d.clique = function() L.Anunciar(x) end end
                end
                linha(d)      -- passou do limite da tela: nao desenha, mas o total continua somando
            end
        end
    end

    if not algum then
        vazio("Interface\\Icons\\INV_Misc_Bag_08", "Sua bolsa está em ordem",
            "Não há nada para vender agora. Se quiser, veja em Profissões o que vale comprar.")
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
    if nItens > 0 and cartao then
        cartao.rotulo:SetText("Sua bolsa pode render")
        cartao.valor:SetText(moedas(totalAgora))
        cartao.dica:SetText((totalAgora > totalLoja) and (CINZA .. "Ao comerciante,|r\n" .. CINZA .. "seriam só|r " .. moedas(totalLoja))
            or (CINZA .. "É só passar em|r\n" .. CINZA .. "um comerciante|r"))
    end
end

------------------------------------------------------------------------
-- Aba Profissoes
------------------------------------------------------------------------
-- O que a cor da receita quer dizer, em palavras.
local CHANCE_PONTO = { laranja = "sempre dá 1 ponto", amarela = "quase sempre dá 1 ponto", verde = "às vezes dá 1 ponto" }
local CHANCE_TEXTO = { laranja = "ganha ponto sempre", amarela = "quase sempre ganha ponto", verde = "às vezes ganha ponto" }

-- Dica da receita em pares (rotulo a esquerda, numero a direita), como a dica da Revenda (Pablo, 20/12: "essas janelas
-- estao baguncadas"). Uma entrada { a, b } vira linha dupla; texto solto vira frase.
local CHANCE_CURTA = { laranja = "sempre", amarela = "quase sempre", verde = "às vezes" }
local function dicaReceita(x)
    local Din = ns.Dinheiro
    local t = {}
    for _, m in ipairs(x.mats or {}) do
        t[#t + 1] = { m.n .. "×  " .. (Din.NomeItem(m.id) or "?") .. (m.tem > 0 and (VERDE .. "  tem " .. m.tem .. "|r") or ""),
            moedas((m.cada or 0) * m.n) .. CINZA .. (m.onde == "loja" and "  vendedor" or "  Leilão") .. "|r" }
    end
    t[#t + 1] = " "
    t[#t + 1] = { "Custo dos materiais", moedas(x.custo) }
    local duvida = x.revenda > 0 and x.vendeLeilao and not x.vendaCerta
    if x.revenda > 0 then
        t[#t + 1] = { duvida and "Se vender, volta" or "Volta na venda", moedas(x.revenda) .. CINZA .. (x.vendeLeilao and "  Leilão" or "  comerciante") .. "|r" }
    end
    local e = x.vendeLeilao and x.vendaCerta and x.r and Din.SaidaEquip(x.r.item)
    if e then t[#t + 1] = { "Saem/dia no Leilão", tostring(math.floor(e.porDia + 0.5)) } end
    if x.cor and CHANCE_CURTA[x.cor] then t[#t + 1] = { "Ponto na profissão", (CORES_RECEITA[x.cor] or "") .. CHANCE_CURTA[x.cor] .. "|r" } end
    if x.aprender > 0 then t[#t + 1] = { "Aprender no instrutor", AMARELO .. moedas(x.aprender) .. "|r" } end
    if x.pode and x.pode > 0 then t[#t + 1] = { "Dá para fazer agora", VERDE .. x.pode .. "|r" } end
    if duvida then
        t[#t + 1] = " "
        t[#t + 1] = AMARELO .. (Din.BoaSaida(x.r.item) and "Ainda não sei se esta peça vende rápido. Faça uma ou duas e veja se sai antes de fazer mais.|r"
            or "Esta peça quase não vende. Faça só para subir a profissão.|r")
    elseif x.revenda > 0 and x.revenda >= x.custo then
        t[#t + 1] = " "
        t[#t + 1] = VERDE .. "A venda paga todo o material, então subir assim sai de graça.|r"
    end
    return t
end

-- Escreve uma lista de dica na GameTooltip: pares alinhados e frases.
function L.EscreverDica(tt, dica)
    for _, l in ipairs(dica or {}) do
        if type(l) == "table" then
            if tt.AddDoubleLine then tt:AddDoubleLine(l[1], l[2], 0.66, 0.64, 0.60, 1, 1, 1) else tt:AddLine(l[1] .. "  " .. l[2], 1, 1, 1) end
        else tt:AddLine(l, 1, 1, 1, true) end
    end
end

-- Materiais em poucas palavras: "4 Peça de Magitrama + 2".
local function matsCurto(x)
    local m = x.mats and x.mats[1]
    if not m then return "" end
    local resto = #x.mats - 1
    return (ns.Dinheiro.NomeItem(m.id) or "?") .. " (" .. m.n .. ")" .. (resto > 0 and (" e mais " .. resto) or "")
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
    -- A lista verde da Revenda (no maximo 15) tambem e conferida sozinha: e o que se compra para vender ja.
    for k, id in ipairs(L.VerdesRevenda()) do if k > 15 then break end; por(id) end
    if ns.Ligado and ns.Ligado("acoes") then for id in pairs(MagoGuiaDB and MagoGuiaDB.acoes and MagoGuiaDB.acoes.alvo or {}) do por(id) end end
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
--  - a cada 2 s, se a fila esta vazia, poe nela todos os itens cujo preco (seu ou de um amigo) tem mais de 3 min,
--    na ordem da fila (bolsa e anuncios, lista verde da Revenda, o resto) e o mais velho primeiro;
--    a fila anda assim que o jogo deixa (ver `seguir`);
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
    if m == modos.CommoditiesBuy or m == modos.ItemBuy then return true end
    -- Aba Vender (Pablo, 18/12: "Lendo precos: 0%" parado): so ocupa se ha um item no espaco de anunciar.
    -- Sem item, o botao Criar Leilao ja esta apagado e nao pisca: a leitura segue.
    if m == modos.CommoditiesSell or m == modos.ItemSell then
        local soube = false
        for _, f in ipairs({ ah.CommoditiesSellFrame, ah.ItemSellFrame }) do
            if f and f.GetItem then
                local ok, item = pcall(f.GetItem, f)
                if ok then soube = true if item then return true end end
            end
        end
        return not soube   -- sem como saber, fica como antes: ocupada
    end
    return false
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
    -- Rolar a lista com a roda do mouse nao pausa: nao gasta a vez no servidor (Pablo, 19/12: a fila parava o tempo todo).
    engatar(ah, "SendBrowseQuery")
    -- Qualquer clique na janela do Leilao: o Guia aproveita para pedir o Leilao inteiro.
    if ah and ah.HookScript and not ganchos.tudo then
        if pcall(ah.HookScript, ah, "OnMouseDown", function() pcall(L.PedirTudo, "clique") end) then ganchos.tudo = true end
    end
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
L.ConferirMouse = conferirMouse

local function passoDeFundo(minha)
    if minha ~= geracao or not leilaoAbertoAgora() then return end
    if C_Timer then C_Timer.After(RITMO, function() passoDeFundo(minha) end) end
    conferirMouse()
    pcall(L.MostrarProgresso)
    -- Fila parada depois de uma pausa: destrava (sem depender do timer da pausa).
    if not pesquisa and not postando and #fila > 0 and GetTime() >= pausaAte then proximaPesquisa() return end
    if neutro or pesquisa or postando or #fila > 0 or GetTime() < pausaAte or telaOcupada() then return end
    if not (C_AuctionHouse and C_AuctionHouse.MakeItemKey) then return end
    local velhos = {}
    for _, id in ipairs(listaInteresses()) do
        if (tentativas[id] or 0) < 3 then
            local idade = idadeDoPreco(id)
            if idade > FRESCO then velhos[#velhos + 1] = { id = id, idade = idade } end
        end
    end
    if #velhos == 0 then return end
    table.sort(velhos, function(a, b) if a.idade ~= b.idade then return a.idade > b.idade end return a.id < b.id end)
    local busca = {}
    for _, v in ipairs(velhos) do
        local okK, chave = pcall(C_AuctionHouse.MakeItemKey, v.id)
        if okK and chave then
            busca[#busca + 1] = { id = v.id, nome = ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(v.id) or ("item " .. v.id),
                chave = chave, mercadoria = true, fundo = true }
        end
    end
    if #busca > 0 then L.Pesquisar(busca) end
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
        local npc = ns.Dinheiro.NPCGuardado(id)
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
        local npc = ns.Dinheiro.NPCGuardado(id)
        -- 15 min no maximo: "garantido" com preco de uma hora atras ja pode ter sido comprado por outro.
        if v and v.respondeu and GetTime() - (v.quando or 0) <= 900 and npc then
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
            avisar("lucro garantido: " .. nome .. " está no Leilão por até " .. moedas(x.preco) .. " e o comerciante paga "
                .. moedas(x.npc) .. ". Comprando as " .. x.qtd .. " e vendendo a ele, sobram " .. moedas(x.total)
                .. ". Veja na aba Vender do Mercado.")
        end
    end
end

-- Janela de precos com o Leilao aberto: pesquisa o preco de agora dos itens que estao na tela.
function L.PesquisarIds(ids, idade)
    if not leilaoAbertoAgora() or not (C_AuctionHouse and C_AuctionHouse.MakeItemKey) then return 0 end
    local busca = {}
    for _, id in ipairs(ids or {}) do
        local v = vivo[id]
        local recente
        if idade then recente = v and v.respondeu and GetTime() - (v.quando or 0) <= idade
        else recente = L.PrecoAgora({ id = id }) end
        if not recente and not L.Buscando({ id = id }) and (idade or (tentativas[id] or 0) < 3) then
            local okK, chave = pcall(C_AuctionHouse.MakeItemKey, id)
            if okK and chave then
                local merc = L.EhMercadoria(id)
                busca[#busca + 1] = { id = id, nome = ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(id) or ("item " .. id),
                    chave = chave, mercadoria = merc, naTela = true, forcar = idade and true or nil }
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
            if okK and chave then
                busca[#busca + 1] = { id = id, nome = ns.Dinheiro.NomeItem(id) or ("item " .. id), chave = chave,
                    mercadoria = L.EhMercadoria(id) }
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
        vazio(ICONE_PROF[profEscolhida], "Lendo as receitas de " .. nome, "Leva um instante. A aba se atualiza sozinha.")
        if C_Timer then C_Timer.After(2, function() if painel and painel:IsShown() and aba == "prof" then L.Atualizar() end end) end
        return
    end
    local g = plano.proximoGrau
    local noLimite = g and nivel >= g.skill and nivel >= max
    -- Lista de compras ate o limite de agora: calculada antes, para o cartao do topo.
    local alvo = (nivel > 0 and nivel < max) and max or nil
    local okL, compras = false, nil
    if alvo then okL, compras = pcall(Din.ListaCompras, profEscolhida, math.max(1, nivel), alvo) end
    if not okL then compras = nil end

    -- Cartao do topo: o proximo passo, numa frase.
    local primeira = plano.subir[1]
    if nivel == 0 then
        destaque("Para começar", "Aprenda " .. nome, "com o instrutor\nna cidade", 1, 0.82, 0.35)
    elseif g and nivel >= g.skill and nivel >= max then
        destaque("Volte ao instrutor", "Próximo grau", "libera até " .. g.cap
            .. (g.cost and ("\ncusta " .. moedas(g.cost)) or ""), 1, 0.82, 0.35)
    elseif compras then
        -- O caminho inteiro ate o limite: quanto custa e quantas vezes fabricar.
        local vezes = 0
        for _, v in ipairs(compras.receitas or {}) do vezes = vezes + (v.n or 0) end
        -- O mesmo "Faca isto agora" da Revenda (Pablo, 20/12): o passo de agora em cima, o caminho inteiro de apoio.
        local custoTopo = compras.total > 0 and ("cerca de " .. moedas(compras.total)) or "de graça"
        if primeira then
            destaque("FAÇA ISTO AGORA", "Faça " .. primeira.nome, "até o " .. compras.alvo .. ": " .. custoTopo
                .. (vezes == 1 and "\nfabricando 1 vez" or ("\nfabricando umas " .. vezes .. " vezes")), 0.4, 1, 0.45)
        else
            destaque("Para chegar ao " .. compras.alvo .. ", gaste", compras.total > 0 and moedas(compras.total) or "De graça",
                vezes == 1 and "é só fabricar\n1 vez" or ("fabricando umas\n" .. vezes .. " vezes"), 1, 0.82, 0.35)
        end
    elseif primeira then
        destaque("FAÇA ISTO AGORA", "Faça " .. primeira.nome, nil, 0.4, 1, 0.45)
    end

    if g and nivel >= g.skill and nivel < max then
        secao("Você já pode aprender")
        linha({ icone = ICONE_PROF[profEscolhida], nome = "Próximo grau de " .. nome, sub = "Fale com o instrutor e suba até " .. g.cap,
            valor = g.cost and moedas(g.cost) or "", titulo = nome })
    end

    -- Preco de agora: materiais e produtos das receitas mostradas.
    local ids = {}
    for _, grupo in ipairs({ plano.subir, plano.ganhar or plano.lucro }) do
        for k = 1, math.min(3, #grupo) do
            local x = grupo[k]
            if x.r then
                ids[#ids + 1] = x.r.item
                for _, m in ipairs(x.mats or {}) do if m.onde ~= "loja" then ids[#ids + 1] = m.id end end
            end
        end
    end

    if nivel > 0 and not noLimite then
        secao("Para subir", "a mais barata vem primeiro")
        if #plano.subir == 0 then
            linha({ nome = CINZA .. "Ainda não sei o preço dos materiais|r", sub = "Abra o Leilão uma vez para eu ver",
                icone = ICONE_PROF[profEscolhida], apagado = true })
        end
        for k = 1, math.min(3, #plano.subir) do
            local x = plano.subir[k]
            local gratis = x.porPonto <= 0
            linha({
                icone = iconeItem(x.r.item), itemID = x.r.item,
                nome = "Faça " .. (CORES_RECEITA[x.cor] or "") .. x.nome .. "|r",
                -- Em palavras, na cor da receita: a chance de ganhar 1 ponto cada vez que fabrica.
                sub = (CORES_RECEITA[x.cor] or "") .. (CHANCE_PONTO[x.cor] or "") .. "|r"
                    .. (((x.pode or 0) > 0) and (CINZA .. ", |r" .. VERDE .. "e você já pode fazer " .. x.pode .. "|r") or ""),
                -- De graca: vender o que fez paga o material (explicado na dica).
                valor = gratis and (VERDE .. "se paga|r") or x.seVender and (AMARELO .. "se vender,|r") or moedas(math.ceil(x.porPonto)),
                valor2 = gratis and "quando vender" or x.seVender and (AMARELO .. "se paga|r") or "por ponto",
                dica = dicaReceita(x),
            })
        end
    end

    if compras and #compras.itens > 0 then
        for _, m in ipairs(compras.itens) do if m.comprar > 0 and m.onde ~= "loja" then ids[#ids + 1] = m.id end end
        local faltam = 0
        for _, m in ipairs(compras.itens) do if m.comprar > 0 then faltam = faltam + 1 end end
        secao("O que comprar", "total até o " .. compras.alvo .. ", compre aos poucos")
        if faltam == 0 then
            linha({ icone = ICONE_PROF[profEscolhida], nome = VERDE .. "Você já tem todo o material|r",
                sub = "É só fabricar o que está logo acima" })
        else
            local mostradas = 0
            for _, m in ipairs(compras.itens) do
                if m.comprar > 0 and mostradas < 4 then
                    mostradas = mostradas + 1
                    local loja = m.onde == "loja"
                    local nomeMat = Din.NomeItem(m.id)
                    local dica = { "Para chegar ao " .. compras.alvo .. " em " .. nome .. " você precisa de " .. m.precisa .. "." }
                    if m.tem > 0 then dica[#dica + 1] = VERDE .. "Você já tem " .. m.tem .. ".|r" end
                    dica[#dica + 1] = "Compre " .. m.comprar .. (loja and " num vendedor de materiais" or " no Leilão")
                        .. ", cerca de " .. moedas(m.cada or 0) .. " cada."
                    dica[#dica + 1] = " "
                    dica[#dica + 1] = "O caminho:"
                    for k, v in ipairs(compras.receitas) do
                        if k > 4 then break end
                        dica[#dica + 1] = CINZA .. v.n .. "x " .. v.nome .. "  (do " .. v.de .. " ao " .. v.ate .. ")|r"
                    end
                    local agora, completo
                    if not loja then agora, completo = L.CustoAgora(m.id, m.comprar) end
                    if agora and not completo then
                        dica[#dica + 1] = AMARELO .. "O Leilão não tem " .. m.comprar .. " à venda agora. O valor é do que existe.|r"
                    end
                    local clique
                    if not loja and leilaoAberto() and nomeMat then
                        dica[#dica + 1] = " "
                        dica[#dica + 1] = VERDE .. "Clique para abrir a compra no Leilão. Digite " .. m.comprar .. " na quantidade.|r"
                        clique = function() L.PesquisarNoLeilao(nomeMat, m.id, m.cada) end
                    end
                    linha({
                        icone = iconeItem(m.id), itemID = m.id, clique = clique,
                        nome = "Compre " .. (nomeMat or "?") .. CINZA .. "  (" .. m.comprar .. ")|r",
                        sub = (loja and (VERDE_LOJA .. "No vendedor de materiais|r") or (DOURADO .. "No Leilão|r"))
                            .. (m.tem > 0 and (CINZA .. ", e você tem " .. m.tem .. "|r") or ""),
                        valor = moedas(agora or m.custo),
                        valor2 = agora and (completo and (VERDE .. "preço de agora|r") or (AMARELO .. "falta no Leilão|r")) or "estimado",
                        titulo = nomeMat, dica = dica,
                    })
                end
            end
            if faltam > mostradas then
                linha({ icone = ICONE_PROF[profEscolhida], nome = CINZA .. "e mais " .. (faltam - mostradas)
                    .. (faltam - mostradas == 1 and " material" or " materiais") .. "|r", sub = "", apagado = true })
            end
        end
    end

    if nivel > 0 then
        secao("Para ganhar dinheiro", "faça e venda no Leilão")
        local ganhar = plano.ganhar or plano.lucro
        if #ganhar == 0 then
            linha({ nome = CINZA .. "Nada dá lucro no seu nível agora|r", sub = "Eu confiro de novo quando os preços mudarem",
                icone = ICONE_PROF[profEscolhida], apagado = true })
        end
        for k = 1, math.min(3, #ganhar) do
            local x = ganhar[k]
            local certo = x.vendaCerta or (x.daPonto and x.certo)
            local sobra = x.daPonto and x.ganho or x.lucro
            local parado = x.parados and #x.parados > 0
            -- A porcentagem aparece sempre (ideia do Davi); sem venda medida ela vem amarela, com "se vender".
            local pct = sobra >= 1 and (x.custo or 0) > 0 and ("+" .. math.floor(sobra / x.custo * 100 + 0.5) .. "% ") or nil
            local dica = dicaReceita(x)
            if pct and not certo then dica[#dica + 1] = AMARELO .. "O lucro ainda é estimativa, pelo preço dos anúncios.|r" end
            linha({
                icone = iconeItem(x.r.item), itemID = x.r.item,
                clique = L.CliqueNoLeilao(ns.Dinheiro.NomeItem(x.r.item) or x.nome, x.r.item, nil, dica),
                nome = "Faça " .. x.nome,
                sub = (parado and (VERDE .. "Aproveita: " .. (ns.Dinheiro.NomeItem(x.parados[1]) or "material seu") .. "|r"))
                    or (not x.sabe and (AMARELO .. "Aprenda antes no instrutor|r"))
                    or (((x.pode or 0) > 0) and (VERDE .. "Você já pode fazer " .. x.pode .. "|r"))
                    or (CINZA .. matsCurto(x) .. "|r"),
                -- Sem venda medida: "se vender, se paga" (Davi, 17/12), nessa ordem.
                valor = (certo and VERDE or AMARELO) .. (sobra >= 1 and ("+" .. moedas(sobra)) or certo and "se paga" or "se vender,") .. "|r",
                valor2 = not certo and (AMARELO .. (pct or "") .. (sobra >= 1 and "se vender" or "se paga") .. "|r") or x.daPonto and ((pct or "") .. "e dá ponto") or ((pct or "") .. "de lucro"),
                dica = dica,
            })
        end
    end
    pesquisarDaProfissao(ids)
    if g and nivel < g.skill and nivel > 0 then
        textoFinal(CINZA .. "No " .. g.skill .. " você já pode aprender o próximo grau no instrutor"
            .. (g.cost and (" (" .. moedas(g.cost) .. ")") or "") .. ". Sem ele, " .. nome .. " não passa do " .. max .. ".|r")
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
        local prof = ns.Itens and ns.Itens.ProfissaoQueUsa and ns.Itens.ProfissaoQueUsa({ id = m.id, classe = 7, sub = m.sub })
        local d = { icone = iconeItem(m.id), itemID = m.id, nome = nome .. (m.qtd > 1 and (CINZA .. "  (" .. m.qtd .. ")|r") or ""), tem = m.qtd }
        if prof then
            -- Verbo na frente (Pablo, 20/12); "no Leilao" saiu da linha e foi para a dica.
            d.nome = "Guarde " .. d.nome
            d.sub = prof .. " usa"
            d.valor = liq and moedas(liq * m.qtd) or ""
            d.dica = { "Guarde: " .. prof .. " usa este material.",
                liq and ("Vale " .. moedas(liq * m.qtd) .. " no Leilão" .. (m.qtd > 1 and (", " .. moedas(liq) .. " cada") or "") .. ".") or "Não tem no Leilão agora.",
                "O comerciante paga " .. moedas(loja * m.qtd) .. "." }
            d.preco = (liq or loja) * m.qtd
            guardar[#guardar + 1] = d
        elseif liq and confiavel and liq > loja then
            d.nome = "Venda " .. d.nome
            d.sub = DOURADO .. "No Leilão.|r O comerciante paga só " .. moedas(loja * m.qtd)
            d.valor = VERDE .. moedas(liq * m.qtd) .. "|r"
            d.preco = liq * m.qtd
            vender[#vender + 1] = d
        else
            d.nome = "Venda " .. d.nome
            d.sub = "Ao comerciante. " .. (liq and "No Leilão vale menos" or "Não tem no Leilão")
            d.valor = VERDE_LOJA .. moedas(loja * m.qtd) .. "|r"
            d.preco = loja * m.qtd
            vender[#vender + 1] = d
        end
    end
    if #guardar == 0 and #vender == 0 then
        vazio("Interface\\Icons\\INV_Fabric_Linen_01", "Nenhum material na bolsa",
            "Quando você pegar couro, pano, erva ou minério, eu digo aqui se vale guardar ou vender.")
        return
    end
    local function porValor(a, b) return a.preco > b.preco end
    table.sort(guardar, porValor)
    table.sort(vender, porValor)
    if #guardar > 0 then
        secao("Melhor guardar", "suas profissões usam")
        for k = 1, math.min(6, #guardar) do linha(guardar[k]) end
    end
    if #vender > 0 then
        secao("Pode vender", "você não usa")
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
                valorVendido = m.valorVendido, chega = m.chega, aCair = m.aCair, outros = L.Concorrente(m, v), agora = true, viu = v and v.respondeu }
        end
    else
        for id, c in pairs(caderno() or {}) do
            lista[#lista + 1] = { id = id, nome = c.nome, cada = c.cada, qtd = c.qtd or 0, vendidos = c.vendidos or 0,
                valorVendido = c.valorVendido or 0, chega = c.chega, aCair = c.aCair, outros = c.outros, quando = c.quando }
        end
    end
    table.sort(lista, function(a, b) return (a.nome or "") < (b.nome or "") end)
    return lista, aberto
end

-- O seu anuncio de um item, mesmo com o Leilao fechado: { cada, qtd, vendidos } ou nil.
function L.AnuncioDe(id)
    for _, x in ipairs((itensDoCaderno())) do if x.id == id then return x end end
end

function L.ContarBaratos()
    local n = 0
    for _, x in ipairs((itensDoCaderno())) do
        if x.qtd > 0 and x.cada and x.outros and x.outros < x.cada then n = n + 1 end
    end
    return n
end

-- Vendido e ainda a caminho do correio (pedido do Pablo): total ja sem a taxa de 5%, quantas vendas, quando cai a
-- primeira e a ultima, e a lista por item. O que ja caiu no correio sai da conta.
function L.ACair()
    local agoraS = GetServerTime and GetServerTime() or 0
    local r = { total = 0, n = 0, itens = {} }
    for _, x in ipairs((itensDoCaderno())) do
        local do_item, cai = 0, nil
        for _, v in ipairs(type(x.aCair) == "table" and x.aCair or {}) do
            if (v.t or 0) > agoraS then
                do_item, r.n = do_item + math.floor((v.v or 0) * 0.95), r.n + 1
                if not cai or v.t < cai then cai = v.t end
                if not r.primeira or v.t < r.primeira then r.primeira = v.t end
                if not r.ultima or v.t > r.ultima then r.ultima = v.t end
            end
        end
        if do_item > 0 then
            r.total = r.total + do_item
            r.itens[#r.itens + 1] = { nome = x.nome, valor = do_item, cai = cai }
        end
    end
    table.sort(r.itens, function(a, b) return a.cai < b.cai end)
    r.daqui = function(t) return math.max(1, math.ceil((t - agoraS) / 60)) .. " min" end
    return r
end

-- A mesma soma na tela Leiloes do proprio jogo, ao lado de Cancelar leilao (some sozinha na aba de lances, junto com o botao).
function L.MostrarACair()
    local ah = _G.AuctionHouseFrame
    local pai = ah and ah.AuctionsFrame and ah.AuctionsFrame.CancelAuctionButton
    if not (pai and CreateFrame) then return end
    local f = L.quadroACair
    if not f then
        f = CreateFrame("Frame", nil, pai)
        L.quadroACair = f
        f:SetSize(260, 22)
        f:SetPoint("RIGHT", pai, "LEFT", -12, 0)
        f.texto = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        f.texto:SetPoint("RIGHT")
        f.texto:SetJustifyH("RIGHT")
        f:EnableMouse(true)
        f:SetScript("OnEnter", function(self)
            local r = L.ACair()
            if r.n == 0 or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("Vendido, a caminho do correio", 1, 0.82, 0.35)
            for k = 1, math.min(#r.itens, 12) do
                local x = r.itens[k]
                GameTooltip:AddDoubleLine(x.nome .. "  |cff9d9d9dem " .. r.daqui(x.cai) .. "|r", moedas(x.valor), 1, 1, 1, 1, 1, 1)
            end
            if #r.itens > 12 then GameTooltip:AddLine("e mais " .. (#r.itens - 12), 0.7, 0.7, 0.7) end
            GameTooltip:AddLine("Já sem a taxa de 5%. O que já caiu no correio não entra.", 0.7, 0.7, 0.7, true)
            GameTooltip:Show()
        end)
        f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        -- O tempo passa com a tela aberta: refaz a conta de 10 em 10 segundos (so roda com a tela visivel).
        local passou = 0
        f:SetScript("OnUpdate", function(_, dt)
            passou = passou + (dt or 0)
            if passou >= 10 then passou = 0 pcall(L.MostrarACair) end
        end)
    end
    local r = L.ACair()
    f.texto:SetText(r.n > 0 and ("Ainda a caminho: " .. moedas(r.total)) or "")   -- vendido, sem chegar ao correio (Pablo, 20/12: o "Vai cair" parecia brigar com o "Hoje voce ganhou")
end

-- Salario do dia (ideia do Davi): o dinheiro das vendas do Leilao, contado quando entra na bolsa vindo do correio.
-- Pegou a carta: anota o que espera. So conta quando o dinheiro da pessoa sobe de verdade, entao clicar duas vezes,
-- carta que falha ou carta de amigo nao entram. O deposito devolvido nao e ganho: fica de fora. Vale para todos os personagens.
L.Salario = {}
do
    local S = L.Salario
    S.GUARDA, S.ESPERA = 30, 15
    local fila, base = {}, nil
    local function dia(t) return date("%Y%m%d", t) end
    local function hoje() return GetServerTime and GetServerTime() or time() end
    local function bolso() local ok, m = pcall(GetMoney) return ok and type(m) == "number" and m or nil end
    function S.Pegou(c)
        if type(GetInboxInvoiceInfo) ~= "function" or type(GetInboxHeaderInfo) ~= "function" then return end
        local tipo, nome, _, _, _, deposito = GetInboxInvoiceInfo(c)
        local _, _, _, _, dinheiro = GetInboxHeaderInfo(c)
        if tipo ~= "seller" or type(dinheiro) ~= "number" or dinheiro <= 0 then return end
        if #fila == 0 then base = bolso() end
        fila[#fila + 1] = { t = GetTime(), m = dinheiro, v = math.max(0, dinheiro - (tonumber(deposito) or 0)), nome = nome or "?" }
    end
    local function guardar(x)
        -- Por personagem (cada um ve o que ele mesmo vendeu).
        if type(MagoGuiaCharDB) ~= "table" then MagoGuiaCharDB = {} end
        if type(MagoGuiaCharDB.salario) ~= "table" then MagoGuiaCharDB.salario = {} end
        local db, k = MagoGuiaCharDB.salario, dia(hoje())
        if not db[k] then
            db[k] = { total = 0, itens = {} }
            local velho = dia(hoje() - S.GUARDA * 86400)
            for d in pairs(db) do if d < velho then db[d] = nil end end
        end
        local d = db[k]
        d.total = d.total + x.v
        d.itens[x.nome] = (d.itens[x.nome] or 0) + x.v
    end
    -- O dinheiro mudou: o que subiu e de quais cartas? Primeiro a de valor igual; senao, varias que chegaram juntas.
    function S.Mudou()
        if #fila == 0 then return end
        local agora = bolso()
        local subiu = agora and base and agora - base or 0
        base = agora
        for k = #fila, 1, -1 do if GetTime() - fila[k].t > S.ESPERA then table.remove(fila, k) end end
        if subiu <= 0 then return end
        for k, x in ipairs(fila) do
            if x.m == subiu then table.remove(fila, k) guardar(x) if L.Atualizar then L.Atualizar() end return end
        end
        local k = 1
        while fila[k] do
            if fila[k].m <= subiu then
                subiu = subiu - fila[k].m
                guardar(table.remove(fila, k))
            else k = k + 1 end
        end
        if L.Atualizar then L.Atualizar() end
    end
    -- Total de hoje, os itens que mais renderam e os ultimos 7 dias com venda.
    function S.Resumo()
        local db = type(MagoGuiaCharDB) == "table" and type(MagoGuiaCharDB.salario) == "table" and MagoGuiaCharDB.salario or {}
        local r = { hoje = 0, itens = {}, dias = {}, semana = 0 }
        for k = 0, 6 do
            local t = hoje() - k * 86400
            local d = db[dia(t)]
            if d then
                r.semana = r.semana + d.total
                r.dias[#r.dias + 1] = { nome = k == 0 and "Hoje" or k == 1 and "Ontem" or date("%d/%m", t), total = d.total }
                if k == 0 then
                    r.hoje = d.total
                    for nome, v in pairs(d.itens) do r.itens[#r.itens + 1] = { nome = nome, v = v } end
                end
            end
        end
        table.sort(r.itens, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.nome < b.nome end)
        return r
    end
    function S.Linha()
        local r = S.Resumo()
        if r.semana <= 0 then return nil end
        local dica = {}
        for k = 1, math.min(5, #r.itens) do dica[#dica + 1] = (k == 1 and "Hoje rendeu mais: " or "") .. r.itens[k].nome .. ", " .. moedas(r.itens[k].v) end
        if #r.dias > 1 or r.hoje == 0 then
            for _, d in ipairs(r.dias) do dica[#dica + 1] = "|cffd4aa55" .. d.nome .. ":|r " .. moedas(d.total) end
            dica[#dica + 1] = "|cffd4aa55Em 7 dias:|r " .. moedas(r.semana)
        end
        dica[#dica + 1] = "|cff9d9d9dÉ o que entrou das vendas do Leilão, contado quando você pega no correio. O que você gastou comprando não é descontado.|r"
        -- "Ja entrou" (pegou no correio) e "a caminho" (vendido, ainda nao chegou) lado a lado, para nao parecerem a mesma conta.
        local okC, ac = pcall(L.ACair)
        local caminho = okC and ac and ac.n > 0 and ac.total or 0
        if caminho > 0 then dica[#dica + 1] = "|cffd4aa55Ainda a caminho:|r " .. moedas(caminho) .. " |cff9d9d9d(já vendido, ainda não chegou ao correio)|r" end
        return { icone = "Interface\\Icons\\INV_Misc_Coin_02", nome = "Já entrou hoje",
            sub = caminho > 0 and ("+ " .. moedas(caminho) .. " a caminho") or ("7 dias: " .. moedas(r.semana)),
            valor = "|cff73d973" .. moedas(r.hoje) .. "|r", valor2 = "pego no correio", dica = dica }
    end
    function S.Engatar()
        if S.engatado or type(hooksecurefunc) ~= "function" then return end
        S.engatado = true
        for _, nome in ipairs({ "TakeInboxMoney", "AutoLootMailItem" }) do
            if type(_G[nome]) == "function" then pcall(hooksecurefunc, nome, function(c) pcall(S.Pegou, c) end) end
        end
    end
end

local function abaAnuncios()
    local lista, aberto = itensDoCaderno()
    local salario = L.Salario.Linha()
    local voltaram = ns.Ligado("anuncios") and L.Voltou.Lista() or {}
    local okD, desejos = pcall(function() return ns.Ligado("anuncios") and ns.Dinheiro.ComoEstaoDesejos() or {} end)
    if not okD then desejos = {} end
    if #lista == 0 and #voltaram == 0 and not salario and #desejos == 0 then
        vazio("Interface\\Icons\\INV_Letter_15", aberto and "Nada anunciado agora" or "Nenhum anúncio guardado",
            "Quando você anunciar, eu fico de olho e aviso se alguém vender mais barato.")
        return
    end
    local baratos, certos, vendidos = {}, {}, {}
    for _, x in ipairs(lista) do
        local icone = iconeItem(x.id)
        if x.vendidos > 0 then
            local dv = { icone = icone, itemID = x.id, nome = x.nome .. (x.vendidos > 1 and (CINZA .. "  (" .. x.vendidos .. ")|r") or ""),
                sub = (textoChega(x.chega):gsub("^o dinheiro", "O dinheiro")),
                valor = VERDE .. moedas(math.floor(x.valorVendido * 0.95)) .. "|r", valor2 = "você recebe", dica = {} }
            dv.clique = L.CliqueNoLeilao(x.nome, x.id, nil, dv.dica)      -- clicar abre o Leilao no item (Davi, 17/12)
            if not dv.clique then dv.dica = nil end
            vendidos[#vendidos + 1] = dv
        end
        if x.qtd > 0 and x.cada then
            local d = { icone = icone, itemID = x.id, nome = x.nome .. (x.qtd > 1 and (CINZA .. "  (" .. x.qtd .. ")|r") or "") }
            if x.outros and x.outros < x.cada then
                d.sub = "Você pede " .. moedas(x.cada) .. ", " .. VERMELHO .. "outro pede " .. moedas(x.outros) .. "|r"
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
                d.clique = L.CliqueNoLeilao(x.nome, x.id, x.outros, d.dica)
                baratos[#baratos + 1] = d
            else
                d.sub = aberto and (x.viu and (VERDE .. "O seu é o mais barato|r") or "Vendo o preço de agora...")
                    or (x.outros and ("Era o mais barato") or "Abra o Leilão para conferir")
                d.valor = moedas(x.cada)
                d.valor2 = x.qtd > 1 and "cada um" or ""
                d.dica = {}
                d.clique = L.CliqueNoLeilao(x.nome, x.id, x.cada, d.dica)
                if not d.clique then d.dica = nil end
                certos[#certos + 1] = d
            end
        end
    end
    local nAnunciados = 0
    for _, x in ipairs(lista) do if x.qtd > 0 then nAnunciados = nAnunciados + 1 end end
    if #baratos > 0 then
        destaque("Alguém está vendendo mais barato", #baratos .. (#baratos == 1 and " anúncio seu" or " anúncios seus"),
            "quem compra leva\no mais barato", 1, 0.38, 0.38)
    elseif #vendidos > 0 then
        local chegaMax
        for _, x in ipairs(lista) do if x.vendidos > 0 and x.chega and (not chegaMax or x.chega > chegaMax) then chegaMax = x.chega end end
        local r = L.ACair()
        if r.n > 0 then
            destaque("Ainda a caminho do correio", moedas(r.total), r.n .. (r.n == 1 and " venda" or " vendas") .. ", a última\nem " .. r.daqui(r.ultima), 0.4, 1, 0.45)
        else destaque("Boa notícia", #vendidos .. (#vendidos == 1 and " item vendido" or " itens vendidos"),
            (textoChega(chegaMax):gsub("^o dinheiro ", ""):gsub(" em ", "\nem ", 1)), 0.4, 1, 0.45) end
    elseif nAnunciados > 0 then
        destaque("Você tem no Leilão", nAnunciados .. (nAnunciados == 1 and " anúncio" or " anúncios"), aberto and "o seu preço é\no menor em todos" or "", 1, 0.82, 0.35)
    end
    if salario then montagem.y = montagem.y - ((#baratos > 0 or #vendidos > 0 or nAnunciados > 0) and 8 or 0) linha(salario) end
    -- Horario que mais vende (pedido do Pablo): o seu, e o do Leilao todo na dica.
    if ns.Horas then
        local okH, h = pcall(ns.Horas.Linha)
        if okH and h then
            if not salario then montagem.y = montagem.y - ((#baratos > 0 or #vendidos > 0 or nAnunciados > 0) and 8 or 0) end
            linha(h)
        end
    end
    if #baratos > 0 then
        secao("Passaram na sua frente", (not aberto) and "na sua última visita" or nil)
        for _, d in ipairs(baratos) do linha(d) end
    end
    if #vendidos > 0 then
        local r = L.ACair()
        secao("Vendidos", r.n > 0 and ("vai cair " .. moedas(r.total)) or "o dinheiro já está no correio")
        for _, d in ipairs(vendidos) do linha(d) end
    end
    if #certos > 0 then
        secao("Esperando comprador")
        for _, d in ipairs(certos) do linha(d) end
    end
    if #voltaram > 0 then
        secao("Voltaram sem vender", "vezes seguidas, nos últimos 30 dias")
        for k = 1, math.min(#voltaram, 8) do
            local v = voltaram[k]
            local dicaV = { "O anúncio acabou e ninguém comprou" .. (v.pedia and (". Você pedia " .. moedas(v.pedia) .. " a unidade.") or "."),
                "Cada volta perde a taxa de anunciar. Quando vender, a conta recomeça." }
            linha({ icone = iconeItem(v.id), itemID = v.id, nome = v.nome, clique = L.CliqueNoLeilao(v.nome, v.id, nil, dicaV),
                sub = v.vezes .. (v.vezes == 1 and " vez" or " vezes") .. (v.conselho and (". " .. v.conselho) or (v.pedia and (", você pedia " .. moedas(v.pedia)) or "")),
                valor = (v.loja or 0) > 0 and moedas(v.loja) or "", valor2 = (v.loja or 0) > 0 and "no comerciante" or "",
                dica = dicaV })
        end
    end
    if #desejos > 0 then
        secao("Lista de desejos", "eu aviso quando ficar barato")
        for k = 1, math.min(#desejos, 8) do
            local w = desejos[k]
            local nomeW = ns.Dinheiro.NomeItem(w.id) or ("item " .. w.id)
            local dicaW = { w.texto or "Ainda não sei o preço normal deste item: o robô precisa de uns dias de Leilão.",
                "Ctrl + Alt + clique no item tira da lista." }
            linha({ icone = iconeItem(w.id), itemID = w.id, nome = nomeW, clique = L.CliqueNoLeilao(nomeW, w.id, nil, dicaW),
                sub = w.estado == "barato" and (VERDE .. "Barato agora|r") or w.estado == "caro" and (VERMELHO .. "Caro agora|r")
                    or w.estado == "normal" and "No preço normal" or (CINZA .. "Ainda medindo o preço normal|r"),
                valor = w.agora and moedas(w.agora) or "", valor2 = w.agora and "agora" or "", dica = dicaW })
        end
    end
    if not aberto and #lista > 0 then textoFinal(CINZA .. "Abra o Leilão para ver os preços de agora.|r") end
end

function L.Atualizar()
    if not painel or not painel:IsShown() then return end
    painel.idade:SetText(idadeTexto())
    for nome, b in pairs(abas) do marcar(b, nome == aba) end
    for _, b in pairs(subAbas) do b:Hide() end
    for _, b in ipairs(linhas) do b:Hide(); b.dados = nil end
    for _, f in ipairs(secoes) do f:Hide() end
    cabecalho:Hide(); botaoTodos:Hide(); resumo:Hide()
    if cartao then cartao:Hide() end
    if vazioF then vazioF:Hide() end
    comecar(TOPO_CONTEUDO)
    local nBaratos = 0
    pcall(function() nBaratos = L.ContarBaratos() end)
    if abas.anuncios then abas.anuncios.rotulo:SetText(nBaratos > 0 and ("Anúncios " .. VERMELHO .. "(" .. nBaratos .. ")|r") or "Anúncios") end
    local f = (aba == "prof" and abaProf) or (aba == "mat" and abaMat) or (aba == "anuncios" and abaAnuncios) or abaBolsa
    local ok, erro = pcall(f)
    if not ok then textoFinal("Não consegui montar esta aba. Mande este texto para quem cuida do Guia: " .. tostring(erro)) end
    -- Encostado no leilao: no minimo da altura dele, alinhado com o leilao e o painel vizinho.
    local alt = -montagem.y + 14
    local ah = _G.AuctionHouseFrame
    if ah and ah.IsShown and ah:IsShown() and ah.GetHeight then
        local okH, h = pcall(ah.GetHeight, ah)
        if okH and type(h) == "number" and h > alt then alt = h end
    end
    painel:SetHeight(alt)
end

-- Escreve o nome na busca do Leilao do jogo e pesquisa.
-- Clicar na linha abre o item no Leilao, para ver os precos (ideia do Davi). Leilao fechado: nao ha clique.
function L.CliqueNoLeilao(nome, itemID, preco, dica)
    if not (nome and itemID and L.LeilaoAberto()) then return nil end
    if dica then dica[#dica + 1] = VERDE .. "Clique para ver este item no Leilão.|r" end
    return function() L.PesquisarNoLeilao(nome, itemID, preco) end
end

function L.PesquisarNoLeilao(nome, itemID, preco)
    local ah = _G.AuctionHouseFrame
    local barra = ah and ah.SearchBar
    if not barra then return end
    -- Arma (2) e armadura (4) tem nivel e bonus na chave do Leilao: pela chave simples a tela abre vazia. Vai pelo nome.
    local okC, _, _, _, _, _, classe = pcall(C_Item.GetItemInfoInstant, itemID)
    if okC and (classe == 2 or classe == 4) then itemID = nil end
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

-- O que ja esta encostado a direita do leilao (o painel do NaowhForever Market, por exemplo).
-- O Mercado vai depois dele, para nao ficar por cima.
local function vizinhoDoLeilao(ah)
    if not (UIParent and UIParent.GetChildren) then return nil end
    local achado, direita = nil, -1
    local okL, filhos = pcall(function() return { UIParent:GetChildren() } end)
    if not okL or type(filhos) ~= "table" then return nil end
    for _, f in ipairs(filhos) do
        -- Quadros protegidos de outros addons dao erro ao serem lidos: tudo dentro de pcall.
        pcall(function()
            if f == painel or not f:IsShown() then return end
            local ponto, rel, relPonto = f:GetPoint(1)
            if rel ~= ah or ponto ~= "TOPLEFT" or relPonto ~= "TOPRIGHT" then return end
            local d = f:GetRight()
            if type(d) == "number" and d > direita then achado, direita = f, d end
        end)
    end
    return achado
end

local function encostar(ah)
    if not ns.Janela.LugarGuardado(painel, "mercado_leilao") then
        painel:ClearAllPoints()
        local viz = vizinhoDoLeilao(ah)
        painel:SetPoint("TOPLEFT", viz or ah, "TOPRIGHT", viz and 4 or 8, 0)
    end
    if ns.Recordes and ns.Recordes.Posicionar then pcall(ns.Recordes.Posicionar) end
end
L.Encostar = function() local ah = _G.AuctionHouseFrame; if painel and ah and ah:IsShown() then encostar(ah) end end

function L.Abrir(qualAba)
    abertoSozinho = false
    if not painel then criar() end
    if not painel then return end
    if qualAba then aba = qualAba end
    local ah = _G.AuctionHouseFrame
    if ah and ah.IsShown and ah:IsShown() then
        encostar(ah)
        -- O painel vizinho pode aparecer um instante depois do leilao: confere de novo.
        if C_Timer then C_Timer.After(0.3, L.Encostar); C_Timer.After(1, L.Encostar) end
    elseif not ns.Janela.LugarGuardado(painel, "mercado") then
        painel:ClearAllPoints()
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

------------------------------------------------------------------------
-- Leilao inteiro de uma vez (ReplicateItems). O jogo deixa a cada 15 minutos. O Guia pede sozinho
-- ao abrir o leiloeiro; se outro addon pedir, o Guia aproveita a mesma resposta.
-- Para cada item: menor preco, quantos anuncios e o preco "de verdade" (o das unidades que ficam
-- nos 3% mais baratos do estoque, a mesma regra do robo: um anuncio solto barato nao manda no preco).
------------------------------------------------------------------------
local VARREDURA_CADA = 900
local PROFUNDIDADE = 0.03
local POR_QUADRO = 400

function L.LeituraCompleta(lista)
    -- lista: { [id] = { {cada, qtd}, ... } } -> { [id] = { min, anuncios, preco de verdade } }
    local t = {}
    for id, l in pairs(lista) do
        table.sort(l, function(a, b) return a[1] < b[1] end)
        local q = 0
        for _, x in ipairs(l) do q = q + x[2] end
        local alvo, soma, p = math.max(1, math.ceil(q * PROFUNDIDADE)), 0, l[#l][1]
        for _, x in ipairs(l) do soma = soma + x[2]; if soma >= alvo then p = x[1] break end end
        t[id] = { l[1][1], #l, p }
    end
    return t
end

local function guardarVarredura(t)
    local partes = {}
    for id, x in pairs(t) do partes[#partes + 1] = id .. ":" .. x[1] .. ":" .. x[2] .. (x[3] ~= x[1] and (":" .. x[3]) or "") end
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.varredura = { tempo = GetServerTime and GetServerTime() or 0, txt = table.concat(partes, ";"), n = #partes }
    if ns.Dinheiro and ns.Dinheiro.EsquecerVarredura then ns.Dinheiro.EsquecerVarredura() end
    if ns.Dinheiro and ns.Dinheiro.LimparPlano then ns.Dinheiro.LimparPlano() end
    diag("varredura", #partes)
    chegouPreco()   -- preco novo de tudo: confere as altas na hora
end

-- O jogo continua mandando o aviso do Leilao inteiro mesmo depois de tudo chegar: o Guia lia de novo
-- a cada poucos segundos (a janela do Mercado ficava piscando). Agora le uma vez por lista: so de novo
-- se o numero de anuncios mudou.
local ultimoTotalLido
function L.EsquecerLeitura() ultimoTotalLido = nil end
-- Pediu o Leilao inteiro ha menos de 15 min e nunca leu a resposta (um /reload no meio perde a leitura; Pablo, 21/12:
-- "por que esta lido ha 24 minutos?"). Se a lista ainda estiver no jogo, aproveita em vez de esperar outra vez.
function L.PedidoSemLeitura()
    local db = type(MagoGuiaDB) == "table" and MagoGuiaDB or {}
    local v, agoraS = db.varredura, GetServerTime and GetServerTime() or 0
    return db.tudoPedido and agoraS - db.tudoPedido < VARREDURA_CADA and not (v and (v.tempo or 0) >= db.tudoPedido) and true or false
end
function L.RetomarTudo()
    if lendoTudo or L.quandoPediuTudo or not L.PedidoSemLeitura() or not C_AuctionHouse then return end
    local okN, n = pcall(C_AuctionHouse.GetNumReplicateItems)
    diag("tudo-retomar", okN and tostring(n) or "?")
    if okN and type(n) == "number" and n > 0 then L.LerTudo() end
end
function L.LerTudo()
    local ah = C_AuctionHouse
    if lendoTudo or not ah or not ah.GetNumReplicateItems then return end
    if L.Neutro and L.Neutro() then return end   -- Leilao neutro tem outros precos: nao mistura
    local okN, total = pcall(ah.GetNumReplicateItems)
    if not okN or type(total) ~= "number" or total <= 0 then diag("tudo-vazio") return end
    -- Lista pela metade (o jogo manda aos pedacos e as vezes para uns segundos): nao vale como leitura inteira.
    local db = type(MagoGuiaDB) == "table" and MagoGuiaDB or {}
    if L.quandoPediuTudo and GetTime() - L.quandoPediuTudo < 100 and type(db.tudoTotal) == "number" and total < db.tudoTotal * 0.6 then
        diag("tudo-pela-metade", total, db.tudoTotal) return
    end
    -- Depois de um /reload o Guia nao lembra a hora do pedido nesta sessao: vale a hora guardada em disco.
    if not L.quandoPediuTudo and L.PedidoSemLeitura() and type(db.tudoTotal) == "number" and total < db.tudoTotal * 0.6 then
        diag("tudo-pela-metade", total, db.tudoTotal) return
    end
    if total == ultimoTotalLido then aguardandoTudo = false; L.LiberarDoTudo() return end
    -- Mesmo pedido ja lido: so le de novo se a lista cresceu mais de 10% (nada de varias leituras seguidas).
    if ultimoTotalLido and L.lidoNoPedido and L.lidoNoPedido == L.quandoPediuTudo and total <= ultimoTotalLido * 1.1 then aguardandoTudo = false; L.LiberarDoTudo() return end
    L.lidoNoPedido = L.quandoPediuTudo
    ultimoTotalLido = total
    db.tudoTotal = total
    lendoTudo = true
    tudoLido, tudoTotal = 0, total
    local inicio = GetTime()
    local lista, i = {}, 0
    local function fatia()
        local ultimo = math.min(i + POR_QUADRO, total) - 1
        for k = i, ultimo do
            local ok, _, _, qtd, _, _, _, _, _, _, compra, _, _, _, _, _, _, id = pcall(ah.GetReplicateItemInfo, k)
            if ok and id and type(compra) == "number" and compra > 0 and type(qtd) == "number" and qtd > 0 then
                local l = lista[id]
                if not l then l = {}; lista[id] = l end
                l[#l + 1] = { math.floor(compra / qtd), qtd }
            end
        end
        i = ultimo + 1
        tudoLido = i
    end
    -- Le em fatias; um erro numa fatia nunca deixa o Guia preso em "lendo" (antes travava ate o /reload).
    local function passo()
        local ok = pcall(fatia)
        if ok and i < total and C_Timer then pcall(L.MostrarProgresso); C_Timer.After(0, passo) return end
        lendoTudo = false
        aguardandoTudo = false
        if not ok then diag("tudo-erro", i) end
        local okA, erroA = pcall(L.GuardarAbaixoNPC, lista)      -- antes da leitura completa (ela so guarda o resumo)
        diag("abaixo-npc", okA and "ok" or tostring(erroA), okA and MagoGuiaDB and MagoGuiaDB.abaixoNPC and MagoGuiaDB.abaixoNPC.n or "")
        local okG = pcall(function() guardarVarredura(L.LeituraCompleta(lista)) end)
        diag("tudo-lido", total, math.floor(GetTime() - inicio), okG and "ok" or "erro")
        L.LiberarDoTudo()
        atualizarDepois()
    end
    passo()
end

------------------------------------------------------------------------
-- Abaixo do NPC (ideia do Davi, 20/12): anuncios mais baratos do que o comerciante paga pelo item. Compra no Leilao
-- e vende no NPC. Sai da leitura do Leilao inteiro (cada anuncio, com o preco de cada um); vale a leitura mais nova,
-- a sua ou a de qualquer um da turma, que chega pelo mesmo caminho dos precos.
-- MagoGuiaDB.abaixoNPC = { t = hora no servidor, de = quem leu, itens = { [id] = { anuncios, unidades, menor, npc, lucro } } }
------------------------------------------------------------------------
function L.CalcularAbaixoNPC(lista)
    local Din, itens = ns.Dinheiro, {}
    for id, l in pairs(lista or {}) do
        local npc = Din and Din.PrecoNPC and Din.PrecoNPC(id)
        if type(npc) == "number" and npc > 0 then
            -- n = faixas de preco (precos diferentes), como o Leilao mostra na tela de compra e como a pesquisa
            -- ao vivo conta. Antes contava cada anuncio, e a coluna mudava de sentido conforme a fonte.
            local n, qtd, menor, lucro, precos = 0, 0, nil, 0, {}
            for _, x in ipairs(l) do
                if x[1] < npc then
                    if not precos[x[1]] then precos[x[1]] = true; n = n + 1 end
                    qtd, lucro = qtd + x[2], lucro + (npc - x[1]) * x[2]
                    if not menor or x[1] < menor then menor = x[1] end
                end
            end
            if n > 0 then itens[id] = { n, qtd, menor, npc, lucro } end
        end
    end
    return itens
end

-- O preco do NPC so vem do jogo depois que o item carrega (Pablo, 20/12: a primeira leitura achou o preco de so 279
-- itens e a aba ficou vazia). O Guia pede os que faltam e refaz a conta algumas vezes; manda para a turma no fim.
local listaTudo
local function contarAbaixo()
    local itens, n = L.CalcularAbaixoNPC(listaTudo), 0
    for _ in pairs(itens) do n = n + 1 end
    return itens, n
end
local function mandarAbaixo(itens, quando)
    -- So os 60 de mais lucro: o canal tem limite de mensagens. Vai mesmo vazio ("0=..."), para apagar a lista velha.
    local ordem = {}
    for id, x in pairs(itens) do ordem[#ordem + 1] = { id, x } end
    table.sort(ordem, function(p, q) return p[2][5] > q[2][5] end)
    local pares = { { 0, "0/0/0/0/0" } }
    for k = 1, math.min(60, #ordem) do pares[#pares + 1] = { ordem[k][1], table.concat(ordem[k][2], "/") } end
    pcall(enviar, pares, quando, nil, "N")
end
function L.GuardarAbaixoNPC(lista)
    MagoGuiaDB = MagoGuiaDB or {}
    listaTudo = lista
    local quando = agoraServidor()
    local eu = UnitName and UnitName("player") or "?"
    local function guardar()
        local itens, n = contarAbaixo()
        MagoGuiaDB.abaixoNPC = { t = quando, de = eu, itens = itens, n = n }
        if ns.Visual and ns.Visual.PintarExemplo then pcall(ns.Visual.PintarExemplo) end
        return itens
    end
    guardar()
    -- Pede ao jogo os itens que ainda nao tem preco do NPC, devagar (20 a cada 0,25 s): de uma vez, o servidor
    -- respondeu so 65 de 6109 (Pablo, 20/12). Cada resposta marca a conta para refazer; refaz a cada 3 s.
    -- O preco fica guardado (MagoGuiaDB.npc): da segunda vez em diante a conta sai na hora.
    local Din, faltam = ns.Dinheiro, {}
    for id in pairs(lista or {}) do
        if not (Din and Din.PrecoNPC and Din.PrecoNPC(id)) then faltam[#faltam + 1] = id end
    end
    local pedir = C_Item and C_Item.RequestLoadItemDataByID
    if not (C_Timer and C_Timer.NewTicker) then mandarAbaixo(guardar(), quando) return end
    local k, POR = 1, 20
    local fimPedidos = #faltam == 0
    if pedir and #faltam > 0 then
        local tk
        tk = C_Timer.NewTicker(0.25, function()
            if listaTudo ~= lista then tk:Cancel() return end
            for m = k, math.min(k + POR - 1, #faltam) do pcall(pedir, faltam[m]) end
            k = k + POR
            if k > #faltam then tk:Cancel(); fimPedidos = true end
        end)
    else fimPedidos = true end
    local voltas, antes = 0, -1
    local tc
    tc = C_Timer.NewTicker(3, function()
        if listaTudo ~= lista then tc:Cancel() return end
        voltas = voltas + 1
        local ok, itens = pcall(guardar)
        local n = MagoGuiaDB.abaixoNPC and MagoGuiaDB.abaixoNPC.n or 0
        -- Pronto: pediu tudo e a conta parou de mudar (ou 4 minutos). Ai manda para a turma.
        if (fimPedidos and n == antes and voltas >= 10) or voltas >= 80 then
            tc:Cancel()
            if ok then mandarAbaixo(itens, quando) end
            pcall(L.ConferirAbaixoNPC)
            diag("abaixo-npc-fim", n, #faltam, voltas)
        end
        antes = n
    end)
end

function L.AnotarAbaixoNPC(quando, corpo, de)
    if not quando or quando > agoraServidor() + 300 then return end
    MagoGuiaDB = MagoGuiaDB or {}
    local a = MagoGuiaDB.abaixoNPC
    if a and (a.t or 0) > quando then return end            -- ja tenho uma leitura mais nova
    if not a or (a.t or 0) < quando then a = { t = quando, de = de, itens = {} }; MagoGuiaDB.abaixoNPC = a end
    for id, n, q, m, npc, lucro in corpo:gmatch("(%d+)=(%d+)/(%d+)/(%d+)/(%d+)/(%d+)") do
        id = tonumber(id)
        if id and id > 0 then a.itens[id] = { tonumber(n), tonumber(q), tonumber(m), tonumber(npc), tonumber(lucro) } end
    end
    if ns.Visual and ns.Visual.PintarExemplo then pcall(ns.Visual.PintarExemplo) end
end

-- Lista para a aba, mais lucro primeiro; depois a hora da leitura e quem leu.
-- Sem a lista de cada anuncio (antes da primeira leitura com esta aba), usa o resumo guardado da ultima leitura do
-- Leilao inteiro: o mais barato de cada item. Ja diz quais tem anuncio abaixo do NPC; quantos, so a proxima leitura.
local function abaixoDoResumo()
    local v = type(MagoGuiaDB) == "table" and MagoGuiaDB.varredura
    if not (v and type(v.txt) == "string") then return nil end
    local Din, itens, faltam = ns.Dinheiro, {}, {}
    for id, menor in v.txt:gmatch("(%d+):(%d+):%d+") do
        id, menor = tonumber(id), tonumber(menor)
        local npc = Din and Din.PrecoNPC and Din.PrecoNPC(id)
        if type(npc) == "number" and npc > menor then itens[id] = { nil, nil, menor, npc, npc - menor }
        elseif not npc then faltam[#faltam + 1] = id end
    end
    -- Preco do NPC que o jogo ainda nao deu: pede uma vez por sessao (chega aos poucos; a aba repinta sozinha).
    local pedir = C_Item and C_Item.RequestLoadItemDataByID
    if not L.resumoPedido and pedir and C_Timer and C_Timer.NewTicker and #faltam > 0 then
        L.resumoPedido = true
        local k, tk = 1, nil
        tk = C_Timer.NewTicker(0.25, function()      -- devagar: 20 a cada 0,25 s (de uma vez o servidor ignora)
            for m = k, math.min(k + 19, #faltam) do pcall(pedir, faltam[m]) end
            k = k + 20
            if k > #faltam then tk:Cancel() end
        end)
    end
    return { t = v.tempo, de = UnitName and UnitName("player"), itens = itens, resumo = true }
end

-- Com o Leilao aberto, pesquisa ao vivo os itens da aba (os 20 de mais lucro), para tirar os que ja foram comprados.
-- idade: refaz a pesquisa do item visto ha mais que isso (segundos); sem ela, so os que nao tem preco de agora.
function L.ConferirAbaixoNPC(idade)
    if not leilaoAbertoAgora() or not L.PesquisarIds then return end
    if idade and (pesquisa or #fila > 0) then return end        -- ainda pesquisando a volta anterior
    local lista = L.AbaixoNPC()
    local ids = {}
    -- Reconferindo sem parar, so os 8 que aparecem na tela: o jogo deixa ~1 pesquisa por segundo, e 20 a cada 20 s
    -- tomavam o Leilao inteiro (o resto da fila nunca andava). Na primeira vez, os 20 de mais lucro.
    -- O item que nao respondeu fica de fora (gastava a vez dos outros). Os 8 do topo se renovam; sobrando vaga, vai
    -- conferindo os de baixo que ainda nao foram vistos nesta visita (Pablo, 21/12: "nao consigo ter confianca").
    local sem = type(MagoGuiaDB) == "table" and MagoGuiaDB.semMercado
    local quando = select(2, L.AbaixoNPC()) or 0
    local pos, cabem = 0, idade and 8 or 20
    for _, e in ipairs(lista) do
        if #ids >= cabem then break end
        if e.estado ~= "semresposta" then
            pos = pos + 1
            if sem and sem[e.id] and sem[e.id] < quando then sem[e.id] = nil; tentativas[e.id] = nil end     -- a lista nova viu o item: tenta outra vez
            local v = vivo[e.id]
            if not (v and v.respondeu) or (pos <= 8 and GetTime() - (v.quando or 0) > (idade or 0)) then ids[#ids + 1] = e.id end
        end
    end
    if #ids > 0 then L.PesquisarIds(ids, idade) end
end

function L.AbaixoNPC()
    local a = type(MagoGuiaDB) == "table" and MagoGuiaDB.abaixoNPC
    local v = type(MagoGuiaDB) == "table" and MagoGuiaDB.varredura
    local vazia = a and type(a.itens) == "table" and next(a.itens) == nil
    if not (a and type(a.itens) == "table") or vazia or (v and v.tempo and (a.t or 0) + 60 < v.tempo) then a = abaixoDoResumo() or a end
    local r = {}
    if not (a and type(a.itens) == "table") then return r end
    local DinA = ns.Dinheiro
    for id, x in pairs(a.itens) do
        local n, qtd, menor, npc, lucro = x[1], x[2], x[3], x[4], x[5]
        if DinA and DinA.SemVendaNPC and DinA.SemVendaNPC(id) then npc = nil end   -- comerciante recusa
        -- Conferido agora no Leilao (o Guia pesquisa os desta lista ao abrir): vale mais que a leitura inteira, que
        -- pode ter 15 min. Os baratos somem rapido (Pablo, 20/12: Cutelo da Lua a 2g70 na aba, 2g74 no Leilao).
        local vv = vivo[id]
        if vv and GetTime and GetTime() - (vv.quando or 0) > 900 then vv = nil end   -- 15 min, como a leitura inteira
        local vivoAgora = false
        if vv and vv.respondeu and npc then
            vivoAgora = true
            if type(vv.faixas) == "table" and #vv.faixas > 0 then
                n, qtd, menor, lucro = 0, 0, nil, 0
                for _, f in ipairs(vv.faixas) do
                    if f[1] < npc then
                        n = n + 1; qtd = qtd + f[2]; lucro = lucro + (npc - f[1]) * f[2]
                        menor = menor and math.min(menor, f[1]) or f[1]
                    end
                end
                if not menor then lucro = nil end
            elseif vv.outros or vv.preco then
                local p = vv.outros or vv.preco
                if p < npc then
                    menor = p
                    lucro = (npc - p) * math.max(1, (n == 1 and qtd) or 1)
                    if n and n > 1 then n, qtd = nil, nil end   -- so sei o mais barato; quantos, nao
                else menor, lucro = nil, nil end
            else menor, lucro = nil, nil end                     -- ninguem vende mais
        end
        if menor and npc and lucro and lucro > 0 then
            r[#r + 1] = { id = id, abaixo = n, qtd = qtd, menor = menor, npc = npc, pague = npc - 1, sobra = npc - menor,
                lucro = lucro, agora = vivoAgora }
            -- O Guia perguntou depois desta lista e o Leilao nao respondeu: pode ter sido comprado. Vai para o fim, em cinza.
            local sem = MagoGuiaDB.semMercado and MagoGuiaDB.semMercado[id] or 0
            if not vivoAgora and math.max(sem, L.calado and L.calado[id] or 0) > (a.t or 0) then r[#r].estado = "semresposta" end
        end
    end
    -- Ordem: lucro por peca (Davi, 20/12), depois o total.
    table.sort(r, function(p, q)
        if (p.estado == nil) ~= (q.estado == nil) then return p.estado == nil end
        if p.sobra ~= q.sobra then return p.sobra > q.sobra end
        if p.lucro ~= q.lucro then return p.lucro > q.lucro end
        return p.id < q.id
    end)
    return r, a.t, a.de, a.resumo
end

-- Quanto falta para o jogo deixar pedir de novo (0 = pode). Vale mesmo depois de /reload.
local ESPERA_TUDO = 960   -- 15 min do jogo + 1 de folga
function L.EsperaTudo()
    local agoraS = GetServerTime and GetServerTime() or 0
    local falta = 0
    local db = type(MagoGuiaDB) == "table" and MagoGuiaDB or {}
    if db.tudoPedido then falta = math.max(falta, ESPERA_TUDO - (agoraS - db.tudoPedido)) end
    local v = db.varredura
    -- Leitura do meu proprio pedido: ja conta a partir do pedido (contar de novo a partir do fim atrasava uns 2 min).
    local doPedido = v and v.tempo and db.tudoPedido and v.tempo >= db.tudoPedido and v.tempo - db.tudoPedido < 300
    if v and v.tempo and not doPedido then falta = math.max(falta, VARREDURA_CADA - (agoraS - v.tempo)) end
    -- O Naowh, se estiver instalado, gasta a mesma vez: respeita a espera dele.
    local N = _G.NaowhForever
    if type(N) == "table" and type(N.AuctionScanWait) == "function" then
        local ok, w = pcall(N.AuctionScanWait)
        if ok and type(w) == "number" then falta = math.max(falta, w) end
    end
    return math.max(0, falta)
end

local esperandoTudo = false
local ev   -- o frame de eventos, criado mais abaixo
function L.PedirTudo(origem)
    local ah = C_AuctionHouse
    if not ah or type(ah.ReplicateItems) ~= "function" or lendoTudo or esperandoTudo then return end
    if not leilaoAberto() or (L.Neutro and L.Neutro()) then return end
    -- Primeiro os precos que a pessoa ve (bolsa, Revenda, abaixo do NPC), depois o Leilao inteiro: enquanto o jogo
    -- manda a lista inteira (1 a 2 min), nenhuma pesquisa responde, e o Guia ficava "carregando" sem parar
    -- (Pablo, 20/12). Espera a fila da frente acabar, no maximo 75 s depois de abrir.
    if origem ~= "depois" and L.abriuEm and GetTime() - L.abriuEm < 75 then
        local _, total, terminou = L.ProgressoFila()
        if total and not terminou then
            if not L.tudoDepois and C_Timer then
                L.tudoDepois = true
                local function ver()
                    if not leilaoAberto() then L.tudoDepois = nil return end
                    local _, tt, fim = L.ProgressoFila()
                    if (not tt or fim) or GetTime() - L.abriuEm >= 75 then L.tudoDepois = nil; pcall(L.PedirTudo, "depois")
                    else C_Timer.After(2, ver) end
                end
                C_Timer.After(2, ver)
            end
            return
        end
    end
    -- Ainda na espera de 15 min do jogo: com o Leilao aberto, pede sozinho assim que puder (Davi, 20/12: "quero que o
    -- guia faca a pesquisa por mim de forma automatica"). Um pedido marcado por vez.
    local falta = L.EsperaTudo()
    if falta > 0 then
        if not L.tudoMarcado and C_Timer then
            L.tudoMarcado = true
            C_Timer.After(falta + 2, function() L.tudoMarcado = nil; pcall(L.PedirTudo, "espera") end)
        end
        return
    end
    esperandoTudo = true
    aguardandoTudo = true
    -- Espera o Leilao ficar livre (sem pesquisa em curso) antes de pedir; no maximo 10 s.
    local tentativas = 0
    local function pedir()
        tentativas = tentativas + 1
        local pronto = true
        if ah.IsThrottledMessageSystemReady then
            local okP, p = pcall(ah.IsThrottledMessageSystemReady); pronto = okP and p and true or false
        end
        if (not pronto or pesquisa) and tentativas < 10 and C_Timer then C_Timer.After(1, pedir) return end
        -- Item no espaco de anunciar: nao pede o Leilao inteiro agora (Pablo, 20/12: o jogo deu erro no Criar Leilao
        -- do Temperos Suaves enquanto o Guia lia o Leilao inteiro). Tenta de novo quando a pessoa terminar.
        if telaOcupada() then
            esperandoTudo, aguardandoTudo = false, false
            if C_Timer and not L.tudoMarcado then
                L.tudoMarcado = true
                C_Timer.After(15, function() L.tudoMarcado = nil; pcall(L.PedirTudo, "espera") end)
            end
            return
        end
        if not leilaoAberto() then esperandoTudo, aguardandoTudo = false, false return end
        L.SegurarParaTudo()   -- a fila do Guia fica quieta enquanto o jogo prepara o Leilao inteiro (e so ate ler)
        MagoGuiaDB = MagoGuiaDB or {}
        MagoGuiaDB.tudoPedido = GetServerTime and GetServerTime() or 0
        L.EsquecerLeitura()
        local registrado = ev and ev.IsEventRegistered and ev:IsEventRegistered("REPLICATE_ITEM_LIST_UPDATE")
        local ok, erro = pcall(ah.ReplicateItems)
        diag("tudo-pedido", origem or "?", pronto and "pronto" or "ocupado", registrado and "reg" or "sem-reg", ok and "ok" or tostring(erro))
        local quando = GetTime()
        -- O aviso do jogo pode nao vir: confere sozinho se os dados chegaram (ate 90 s).
        -- No Forever a resposta levou uns 105 s (o Naowh desiste aos 60): confere ate 150 s.
        for _, seg in ipairs({ 15, 60, 110, 150 }) do
            C_Timer.After(seg, function()
                if lendoTudo then return end
                local v2 = MagoGuiaDB.varredura
                if v2 and v2.tempo and v2.tempo >= MagoGuiaDB.tudoPedido then aguardandoTudo = false; L.LiberarDoTudo() return end   -- ja leu
                local okN, n = pcall(ah.GetNumReplicateItems)
                diag("tudo-conferido", seg, okN and tostring(n) or "?")
                if okN and type(n) == "number" and n > 0 then pcall(L.LerTudo) end
                if seg == 150 then esperandoTudo = false end
            end)
        end
        C_Timer.After(151, function() esperandoTudo, aguardandoTudo = false, false; if not lendoTudo then L.LiberarDoTudo() end end)
        L.quandoPediuTudo = quando
    end
    pedir()
end

-- Eventos proprios.
local nomesPendentes = false
ev = CreateFrame("Frame")
for _, nome in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "SKILL_LINES_CHANGED",
    "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED", "COMMODITY_SEARCH_RESULTS_ADDED", "ITEM_SEARCH_RESULTS_ADDED",
    "AUCTION_HOUSE_AUCTION_CREATED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
    "AUCTION_HOUSE_POST_ERROR", "AUCTION_HOUSE_SHOW_ERROR", "OWNED_AUCTIONS_UPDATED", "AUCTION_CANCELED",
    "MAIL_INBOX_UPDATE", "PLAYER_MONEY", "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "PLAYER_LOGIN", "REPLICATE_ITEM_LIST_UPDATE", "PLAYER_ENTERING_WORLD",
    "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" }) do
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
    if evento == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
        L.SistemaPronto()
        return
    end
    if evento == "MAIL_INBOX_UPDATE" then
        -- Na hora, antes de a pessoa (ou outro addon) pegar os itens das cartas.
        local ok, erro = pcall(L.Voltou.LerCorreio)
        if not ok then ns.ultimoErro = tostring(erro) end
        return
    end
    if evento == "PLAYER_MONEY" then pcall(L.Salario.Mudou) return end
    if evento == "CHAT_MSG_ADDON" then
        pcall(L.ReceberPrecos, a1, ...)
        return
    end
    if evento == "GROUP_ROSTER_UPDATE" then
        if C_Timer then C_Timer.After(2, function() pcall(L.MandarParaQuemChegou) end) end
        return
    end
    if evento == "PLAYER_ENTERING_WORLD" then
        pcall(L.Salario.Engatar)
        local recarga = ...
        if a1 or recarga then
            if C_Timer then C_Timer.After(15, function() pcall(L.ConferirPrecosParados, a1, recarga) end) end
        end
        return
    end
    if evento == "PLAYER_LOGIN" then
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIXO) end
        pcall(L.LimparGrupo)
        -- Ja esta na versao que faltava (ou mais nova): esquece a espera.
        local nova = MagoGuiaDB and MagoGuiaDB.versaoNova
        if nova and ns.D and ns.D.versao and not L.VersaoMaisNova(nova.v, ns.D.versao) then MagoGuiaDB.versaoNova = nil end
        if C_Timer then C_Timer.After(40, function() pcall(L.AvisarVersaoChegou) end) end
        -- Lista de desejos: confere logo depois de entrar e a cada 2 minutos (o preco muda com o robo e com o Leilao aberto).
        if C_Timer then
            C_Timer.After(30, function() if ns.Ligado("anuncios") then pcall(ns.Dinheiro.ConferirDesejos) end end)
            if C_Timer.NewTicker then C_Timer.NewTicker(120, function() if ns.Ligado("anuncios") then pcall(ns.Dinheiro.ConferirDesejos) end end) end
        end
        -- Diz a versao (canal, grupo e guilda) depois que os canais ficam prontos.
        if C_Timer then C_Timer.After(25, function() pcall(L.DizerVersao) end) end
        -- Os canais do jogo so ficam prontos uns segundos depois do login.
        if C_Timer then
            -- Entrar no canal demora um pouco: se ainda nao entrou, confere de novo (ate 6 vezes).
            local function tentar(vez)
                if pcall(L.EntrarCanal) and L.statusCanal.entrou then
                    C_Timer.After(3, function() pcall(L.PedirPrecos) end)
                    C_Timer.After(6, function() pcall(L.ContarInteresses, true) end)
                    if C_Timer.NewTicker then C_Timer.NewTicker(1800, function() pcall(L.ContarInteresses, true) end) end
                elseif vez < 6 and ns.Ligado("precos_todos") then C_Timer.After(3, function() tentar(vez + 1) end) end
            end
            C_Timer.After(12, function() tentar(1) end)
        end
        return
    end
    if evento == "OWNED_AUCTIONS_UPDATED" then
        L.LerMeusAnuncios()
        return
    end
    if evento == "REPLICATE_ITEM_LIST_UPDATE" then
        local okN, n = pcall(C_AuctionHouse.GetNumReplicateItems)
        -- O jogo manda este aviso varias vezes enquanto prepara a lista: anota so quando ja tem itens.
        if okN and type(n) == "number" and n > 0 and not lendoTudo and n ~= L.ultimoChegou then
            L.ultimoChegou = n      -- o aviso se repete dezenas de vezes no mesmo segundo: anota so quando muda
            diag("chegou-tudo", n, L.quandoPediuTudo and math.floor(GetTime() - L.quandoPediuTudo) or "-")
        end
        -- Lista chegando: as pesquisas nao respondem. A fila fica quieta mais 20 s a cada pedaco que chega.
        tudoAte = math.max(tudoAte, GetTime() + 20)
        if C_Timer then C_Timer.After(20.1, function() if proximaPesquisa then proximaPesquisa() end end) end
        -- Le mesmo que o Leilao tenha fechado no meio (o pedido vale ate a resposta chegar).
        -- Enquanto a lista ainda esta chegando, espera ela parar 3 s (no maximo 30 s) e le uma vez so.
        if C_Timer then
            L.tudoAviso = (L.tudoAviso or 0) + 1
            local este = L.tudoAviso
            L.tudoPrimeiro = L.tudoPrimeiro or GetTime()
            local function ler() L.tudoPrimeiro = nil; pcall(L.LerTudo) end
            -- Pablo, 19/12: "vai de 0 a 100% umas 15 vezes". A lista chega aos pedacos e crescia a cada leitura.
            -- Agora so le quando o total para de crescer por 5 s (no maximo 150 s depois do primeiro aviso).
            local antes = okN and n or -1
            C_Timer.After(5, function()
                if este ~= L.tudoAviso then return end
                local okA, agora = pcall(C_AuctionHouse.GetNumReplicateItems)
                if (okA and agora == antes) or not L.tudoPrimeiro or GetTime() - L.tudoPrimeiro >= 150 then ler() end
            end)
        end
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
        if C_Timer then C_Timer.After(4, function() pcall(L.ConferirAbaixoNPC) end) end
        -- Leilao inteiro: pede uma vez, 3 s depois de abrir (o clique da pessoa tambem pede; vale o primeiro).
        L.abriuEm = GetTime()
        if C_Timer then C_Timer.After(2, function() pcall(L.RetomarTudo) end) end
        if C_Timer then C_Timer.After(3, function() pcall(L.PedirTudo, "abriu") end) end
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
            diag("fechou")
            L.PararFundo()
            L.MarcarNeutro(false)
            L.LimparPesquisas()
            if ns.Janela and ns.Janela.VoltarLugar then pcall(ns.Janela.VoltarLugar) end
            -- A janela "Em alta" saia do lado do Leilao e ficava no meio da tela.
            -- Aberta sozinha pelo Leilao: fecha junto. Aberta por voce (/guia recordes): vai para o canto.
            if ns.Recordes and ns.Recordes.AoFecharLeilao then pcall(ns.Recordes.AoFecharLeilao) end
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

-- Quantos estao a venda pela propria lista de busca do Leilao (a coluna "Disponiveis" do jogo). Pablo, 20/12: a Revenda
-- dizia 33375 Bolas de Neve pela foto do robo e o Leilao aberto mostrava 35107. Vale 30 minutos.
do
    local lista = {}
    function L.AVendaNaLista(id)
        local v = id and lista[id]
        if v and GetTime() - v.quando <= 1800 then return v.q, v.quando end
    end
    local f = CreateFrame("Frame")
    f:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
    f:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
    f:SetScript("OnEvent", function()
        local ah = C_AuctionHouse
        local ok, r = pcall(ah and ah.GetBrowseResults)
        if not ok or type(r) ~= "table" then return end
        local agora = GetTime()
        for _, b in ipairs(r) do
            local k = b.itemKey
            if k and k.itemID and type(b.totalQuantity) == "number" then
                lista[k.itemID] = { q = b.totalQuantity, quando = agora }
            end
        end
        -- A janela da Revenda aberta mostra o numero novo na hora.
        local V = ns.Visual
        local j = _G.GuiaForeverGanhar
        if V and V.PintarExemplo and j and j:IsShown() then pcall(V.PintarExemplo) end
    end)
end
