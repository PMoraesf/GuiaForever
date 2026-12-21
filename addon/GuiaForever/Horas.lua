-- Guia Forever: hora em que vende mais (pedido do Pablo, 17/12/2026: "de manha minhas coisas vendiam mais").
-- Duas fontes:
--  1. O robo de precos: vendas do Leilao todo por hora do dia, com peso que cai pela metade a cada 7 dias.
--     So afirma depois de 7 dias bem medidos; por item, so com 60 vendas e o mesmo horario ganhando nos dias
--     pares e nos impares. O robo conta em hora universal; aqui vira a hora do relogio do computador.
--  2. As vendas da propria pessoa: aviso de "comprador encontrado" (hora exata), carta de venda no correio e
--     anuncio marcado Vendido. A mesma venda vista por duas fontes conta uma vez so. Guarda 30 dias, ate 500 vendas.
--     So afirma com 20 vendas em 5 dias diferentes.
local ADDON, ns = ...
local H = {}
ns.Horas = H

H.DIAS_ROBO = 7
H.VENDAS_MIN, H.DIAS_MIN = 20, 5
H.GUARDA, H.MAX = 30, 500
H.JANELA = 3
H.VEZES_MIN = 2          -- a janela de 3 horas precisa vender o dobro da media...
H.NA_JANELA_MIN = 6      -- ...e ter pelo menos 6 vendas
H.JUNTA = 600            -- a mesma venda em duas fontes: ate 10 minutos de diferenca

local DIA, VIDA = 86400, 30
local CINZA = "|cff9d9d9d"

local function agora() return (GetServerTime and GetServerTime()) or time() end

------------------------------------------------------------------------
-- Relogio: hora universal do robo -> hora do computador da pessoa
------------------------------------------------------------------------
function H.Fuso()
    local t = agora()
    local u, l = date("!*t", t), date("*t", t)
    if type(u) ~= "table" or type(l) ~= "table" then return 0 end
    return ((l.hour - u.hour) % 24 + 24) % 24
end
function H.HoraLocal(t) local d = date("*t", t) return type(d) == "table" and d.hour or 0 end
function H.Janela(ini) return "entre " .. (ini % 24) .. "h e " .. ((ini + H.JANELA) % 24) .. "h" end
local function dentro(hora, ini) return ((hora - ini) % 24) < H.JANELA end

------------------------------------------------------------------------
-- Robo: "dias:c0.c1...c23;item:ini:vezes10,..."
------------------------------------------------------------------------
local cacheTexto, cache
local function casaEscolhida(P)
    local c = (MagoGuiaDB and MagoGuiaDB.casa) or P.casa
    if c and type(P.casas) == "table" and P.casas[c] then return c end
    return nil
end
function H.Robo()
    local P = _G.MagoGuiaPrecos
    if type(P) ~= "table" or type(P.horas) ~= "table" then return nil end
    local c = casaEscolhida(P)
    local texto = c and P.horas[c]
    if type(texto) ~= "string" then return nil end
    if texto == cacheTexto then return cache end
    local dias, curva, itens = string.match(texto, "^(%d+):([%d%.]*);(.*)$")
    if not dias then return nil end
    local r = { dias = tonumber(dias), itens = {} }
    if curva ~= "" then
        r.curva = {}
        for v in string.gmatch(curva, "%d+") do r.curva[#r.curva + 1] = tonumber(v) end
        if #r.curva ~= 24 then r.curva = nil end
    end
    for id, ini, vz in string.gmatch(itens, "(%d+):(%d+):(%d+)") do
        r.itens[tonumber(id)] = { ini = tonumber(ini), vezes = tonumber(vz) / 10 }
    end
    cacheTexto, cache = texto, r
    return r
end

-- Horario de um item pelo robo, ja no relogio da pessoa: { ini, vezes } ou nil.
function H.DoItem(id)
    local r = H.Robo()
    local x = r and id and r.itens[id]
    if not x then return nil end
    return { ini = (x.ini + H.Fuso()) % 24, vezes = x.vezes }
end

-- Leilao todo: melhor janela de 3 horas da curva (no relogio da pessoa), se for 20% acima da media.
function H.DaCasa()
    local r = H.Robo()
    if not r or not r.curva then return nil end
    local melhor
    for i = 0, 23 do
        local s = 0
        for j = 0, H.JANELA - 1 do s = s + r.curva[((i + j) % 24) + 1] end
        if not melhor or s > melhor.s then melhor = { ini = i, s = s } end
    end
    local vezes = melhor.s / H.JANELA / 100
    if vezes < 1.2 then return nil end
    return { ini = (melhor.ini + H.Fuso()) % 24, vezes = vezes }
end

------------------------------------------------------------------------
-- Vendas da propria pessoa
------------------------------------------------------------------------
local CHAT, CORREIO, ANUNCIO = 1, 2, 4
local function banco()
    if type(MagoGuiaDB) ~= "table" then return nil end
    if type(MagoGuiaDB.vendasHora) ~= "table" then MagoGuiaDB.vendasHora = {} end
    return MagoGuiaDB.vendasHora
end
local function tem(f, b) return f % (b * 2) >= b end
local function limpar(db)
    local velho = agora() - H.GUARDA * DIA
    for k = #db, 1, -1 do if db[k].t < velho then table.remove(db, k) end end
    while #db > H.MAX do table.remove(db, 1) end
end

-- Anota uma venda. A mesma venda vinda de outra fonte (mesmo nome, ate 10 minutos) junta com a que ja existe.
-- O aviso do chat tem a hora exata: se chegar depois, a hora passa a ser a dele.
function H.Anotar(nome, t, fonte, auctionID)
    local db = banco()
    if not db or type(nome) ~= "string" or nome == "" or type(t) ~= "number" then return end
    if auctionID then
        for _, v in ipairs(db) do if v.a == auctionID then return v end end
    end
    local melhor, dif
    for _, v in ipairs(db) do
        local d = math.abs(v.t - t)
        if v.nome == nome and not tem(v.f, fonte) and d <= H.JUNTA and not (auctionID and v.a) and (not dif or d < dif) then melhor, dif = v, d end
    end
    if melhor then
        melhor.f = melhor.f + fonte
        if fonte == CHAT then melhor.t = t end
        if auctionID then melhor.a = auctionID end
        return melhor
    end
    local i = #db + 1
    while i > 1 and db[i - 1].t > t do i = i - 1 end
    local v = { t = t, nome = nome, f = fonte, a = auctionID }
    table.insert(db, i, v)
    limpar(db)
    return v
end

-- "A buyer has been found for your auction of %s." (o texto do proprio jogo, em qualquer idioma)
local padraoVendido
function H.Chat(msg)
    if type(msg) ~= "string" or type(ERR_AUCTION_SOLD_S) ~= "string" then return end
    if not padraoVendido then
        padraoVendido = "^" .. ERR_AUCTION_SOLD_S:gsub("([%%%(%)%.%[%]%*%+%-%?%^%$])", "%%%1"):gsub("%%%%s", "(.+)") .. "$"
    end
    local nome = string.match(msg, padraoVendido)
    -- O som tem a opcao dele: toca mesmo com "Meus anuncios" desligado.
    if nome then
        if not ns.Ligado or ns.Ligado("anuncios") then H.Anotar(nome, agora(), CHAT) end
        pcall(H.SomVenda)
    end
end

-- Som de moedas a cada venda no Leilao (Pablo, 20/12). Varias vendas juntas tocam uma vez so.
local ultimoSom = 0
-- Sons para escolher (Pablo, 20/12: o primeiro "nao empolga"). Cada um tem um nome em portugues para o chat.
-- So entram os que existem neste jogo. /guia somvenda toca todos com o numero; /guia somvenda 3 escolhe o 3.
local SONS_VENDA = {
    { "LEVELUPSOUND", "subir de nível" }, { "UI_LEGENDARY_LOOT_TOAST", "item lendário" }, { "UI_EPICLOOT_TOAST", "item épico" },
    { "UI_70_CHALLENGE_MODE_NEW_RECORD", "recorde novo" }, { "UI_WORLDQUEST_COMPLETE", "missão do mundo completa" },
    { "UI_GARRISON_TOAST_MISSION_COMPLETE", "missão da guarnição completa" }, { "UI_RAID_BOSS_DEFEATED", "chefe de raide derrotado" },
    { "IG_QUEST_LIST_COMPLETE", "missão completa" }, { "UI_IG_STORE_PURCHASE_DELIVERED_TOAST_01", "compra entregue" },
    { "READY_CHECK", "verificação de prontidão" }, { "UI_BONUS_LOOT_ROLL_END", "sorteio de saque" },
}
local function sonsQueExistem()
    local l = {}
    for _, s in ipairs(SONS_VENDA) do
        local id = SOUNDKIT and SOUNDKIT[s[1]]
        if id then l[#l + 1] = { id = id, nome = s[2], chave = s[1] } end
    end
    return l
end
local function avisar(t) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffd1a85aGuia Forever:|r " .. t) end end
function H.SomVenda(teste)
    if not PlaySound or (not teste and ns.Ligado and not ns.Ligado("venda_som")) then return end
    local t = GetTime and GetTime() or 0
    if not teste and t - ultimoSom < 1.5 then return end
    ultimoSom = t
    local escolhido = type(MagoGuiaDB) == "table" and MagoGuiaDB.somVenda
    local l = sonsQueExistem()
    local s
    for _, x in ipairs(l) do if x.chave == escolhido then s = x end end
    s = s or l[1]
    if s then pcall(PlaySound, s.id, "Master") else pcall(PlaySound, (SOUNDKIT and SOUNDKIT.LOOT_WINDOW_COIN_SOUND) or 120, "Master") end
    if teste then avisar("som de venda: " .. (s and s.nome or "moedas")) end
end

-- /guia somvenda: toca cada som com o numero, um a cada 3 s. /guia somvenda N: escolhe e toca.
function H.EscolherSom(n)
    local l = sonsQueExistem()
    if #l == 0 then avisar("este jogo não tem os sons da lista.") return end
    n = tonumber(n)
    if n then
        local s = l[n]
        if not s then avisar("escolha um número de 1 a " .. #l .. ".") return end
        MagoGuiaDB = MagoGuiaDB or {}
        MagoGuiaDB.somVenda = s.chave
        pcall(PlaySound, s.id, "Master")
        avisar("pronto: o som de venda agora é |cffffd100" .. s.nome .. "|r.")
        return
    end
    avisar("vou tocar " .. #l .. " sons, um a cada 3 segundos. Depois digite /guia somvenda e o número do que gostou.")
    for k, s in ipairs(l) do
        local function tocar() avisar("|cffffd100" .. k .. "|r  " .. s.nome); pcall(PlaySound, s.id, "Master") end
        if C_Timer then C_Timer.After((k - 1) * 3 + 0.5, tocar) else tocar() end
    end
end

-- Cartas de venda: o jogo diz o prazo com fracao de dia; a venda foi 1 hora antes de a carta chegar.
-- Carta ja vista (cada visita ao correio mostra as mesmas) casa com a venda anotada, uma carta para cada venda.
function H.Correio()
    if type(GetInboxNumItems) ~= "function" or type(GetInboxHeaderInfo) ~= "function" or type(GetInboxInvoiceInfo) ~= "function" then return end
    local db = banco()
    if not db then return end
    local usadas, t0 = {}, agora()
    for c = 1, GetInboxNumItems() or 0 do
        local dias = select(7, GetInboxHeaderInfo(c))
        local tipo, nome = GetInboxInvoiceInfo(c)
        if tipo == "seller" and type(nome) == "string" and type(dias) == "number" and dias % 1 ~= 0 then
            local t = math.floor(t0 + (dias - VIDA) * DIA) - 3600
            local ja
            for k, v in ipairs(db) do
                if not usadas[k] and v.nome == nome and tem(v.f, CORREIO) and math.abs((v.tc or v.t) - t) <= 180 then ja = k break end
            end
            if ja then
                usadas[ja] = true
            else
                local v = H.Anotar(nome, t, CORREIO)
                if v then
                    v.tc = t
                    for k, x in ipairs(db) do if x == v then usadas[k] = true end end
                end
            end
        end
    end
end

------------------------------------------------------------------------
-- O que dizer
------------------------------------------------------------------------
-- Suas vendas: { pronto, ini, vezes, n, dias } (pronto = passou na regra; ini nil = espalhadas pelo dia).
function H.Suas()
    local db = banco() or {}
    local conta, diasVistos, nDias = {}, {}, 0
    for h = 0, 23 do conta[h] = 0 end
    for _, v in ipairs(db) do
        local h = H.HoraLocal(v.t)
        conta[h] = conta[h] + 1
        local d = date("%Y%m%d", v.t)
        if not diasVistos[d] then diasVistos[d] = true nDias = nDias + 1 end
    end
    local r = { n = #db, dias = nDias }
    r.pronto = r.n >= H.VENDAS_MIN and nDias >= H.DIAS_MIN
    if not r.pronto then return r end
    local melhor
    for i = 0, 23 do
        local s = 0
        for j = 0, H.JANELA - 1 do s = s + conta[(i + j) % 24] end
        if not melhor or s > melhor.s then melhor = { ini = i, s = s } end
    end
    local vezes = (melhor.s / H.JANELA) / (r.n / 24)
    if melhor.s >= H.NA_JANELA_MIN and vezes >= H.VEZES_MIN then r.ini, r.vezes = melhor.ini, vezes end
    return r
end

-- Linha da aba Anuncios: { icone, nome, sub, dica }.
function H.Linha()
    local s, casa, r = H.Suas(), H.DaCasa(), H.Robo()
    local sub, dica = nil, {}
    if s.pronto and s.ini then
        sub = "Suas coisas saem mais " .. H.Janela(s.ini)
        dica[#dica + 1] = "Das suas últimas " .. s.n .. " vendas, " .. string.format("%.1f", s.vezes):gsub("%.", ",")
            .. " vezes mais nessas horas do que no resto do dia. Anuncie um pouco antes."
    elseif s.pronto then
        sub = "Suas vendas se espalham pelo dia"
        dica[#dica + 1] = "Nas suas últimas " .. s.n .. " vendas, nenhum horário se destacou."
    else
        -- So o que ainda falta ("65 de 20 vendas" nao dizia nada; visto no jogo em 21/12).
        local fv, fd, falta = H.VENDAS_MIN - s.n, H.DIAS_MIN - s.dias, {}
        if fv > 0 then falta[#falta + 1] = fv .. (fv == 1 and " venda" or " vendas") end
        if fd > 0 then falta[#falta + 1] = fd .. (fd == 1 and " dia" or " dias") end
        sub = CINZA .. "Ainda medindo" .. (#falta > 0 and (": " .. ((fv == 1 or (fv <= 0 and fd == 1)) and "falta " or "faltam ") .. table.concat(falta, " e ")) or "") .. "|r"
        dica[#dica + 1] = "O Guia anota a hora de cada venda sua. Com " .. H.VENDAS_MIN .. " vendas em " .. H.DIAS_MIN .. " dias diferentes, ele diz o seu melhor horário."
    end
    if casa then
        dica[#dica + 1] = "No Leilão todo, sai mais " .. H.Janela(casa.ini) .. "."
    elseif r then
        dica[#dica + 1] = CINZA .. "Leilão todo: ainda medindo (" .. math.min(r.dias, H.DIAS_ROBO) .. " de " .. H.DIAS_ROBO .. " dias).|r"
    end
    dica[#dica + 1] = CINZA .. "Horas do relógio do seu computador.|r"
    return { icone = "Interface\\Icons\\INV_Misc_PocketWatch_01", nome = "Horário que mais vende", sub = sub, dica = dica }
end

-- Frase para a dica de um item (aba Vender e dica do item), ou nil.
function H.FraseItem(id, hora)
    local x = H.DoItem(id)
    if not x then return nil end
    hora = hora or H.HoraLocal(agora())
    local f = "Costuma sair mais " .. H.Janela(x.ini) .. " (seu relógio)."
    if dentro(hora, x.ini) then f = f .. " Agora é um bom horário para anunciar." end
    return f
end

------------------------------------------------------------------------
-- Eventos
------------------------------------------------------------------------
local f = CreateFrame and CreateFrame("Frame")
if f and f.RegisterEvent then
    f:RegisterEvent("CHAT_MSG_SYSTEM")
    f:RegisterEvent("MAIL_INBOX_UPDATE")
    local marcado = false
    f:SetScript("OnEvent", function(_, ev, msg)
        local anota = not ns.Ligado or ns.Ligado("anuncios")
        if not anota and not (ev == "CHAT_MSG_SYSTEM" and ns.Ligado("venda_som")) then return end
        if ev == "CHAT_MSG_SYSTEM" then pcall(H.Chat, msg)
        elseif ev == "MAIL_INBOX_UPDATE" and not marcado then
            -- O correio manda varios avisos seguidos: le uma vez so, 1 segundo depois do primeiro.
            marcado = true
            local function ler() marcado = false pcall(H.Correio) end
            if C_Timer and C_Timer.After then C_Timer.After(1, ler) else ler() end
        end
    end)
end
H.CHAT, H.CORREIO, H.ANUNCIO = CHAT, CORREIO, ANUNCIO
