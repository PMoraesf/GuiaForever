-- Guia Forever: leitura do estado do personagem. So le, nunca altera nada no jogo.
-- Cada leitura usa pcall e tem alternativas, porque nao foi possivel testar dentro do Forever.
local ADDON, ns = ...
local D = ns.D

local Det = {}
ns.Det = Det
Det.cache = {}
Det.erros = {}

------------------------------------------------------------------------
-- Utilidades
------------------------------------------------------------------------
local function secreto(v)
    if type(issecretvalue) ~= "function" then return false end
    local ok, r = pcall(issecretvalue, v)
    return ok and r == true
end

local function num(v)
    if v == nil or secreto(v) then return nil end
    if type(v) ~= "number" then return nil end
    return v
end

local function txt(v)
    if v == nil or secreto(v) then return nil end
    if type(v) ~= "string" or v == "" then return nil end
    return v
end

local function verdade(v)
    if v == nil or secreto(v) then return false end
    return v == true or v == 1
end

-- pcall que aceita funcao inexistente: devolve false se "f" nao for funcao.
local function chamar(f, ...)
    if type(f) ~= "function" then return false end
    return pcall(f, ...)
end

local function norm(s)
    s = string.lower(s)
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

Det.num, Det.txt, Det.norm, Det.secreto, Det.chamar = num, txt, norm, secreto, chamar

local function anotarErro(onde, erro)
    local lista = Det.erros
    if #lista >= 20 then table.remove(lista, 1) end
    lista[#lista + 1] = onde .. ": " .. tostring(erro)
end

-- Roda uma secao de leitura isolada. Se der erro, devolve nil e guarda o erro para o debug.
local function secao(nome, f, ...)
    local ok, r = pcall(f, ...)
    if ok then return r end
    anotarErro(nome, r)
    return nil
end

------------------------------------------------------------------------
-- Basico
------------------------------------------------------------------------
function Det.Nivel()
    local ok, n = chamar(UnitLevel, "player")
    n = (ok and num(n)) or 1
    if ns.nivelEvento and ns.nivelEvento > n then n = ns.nivelEvento end
    return n
end

function Det.Classe()
    local ok, _, arquivo = chamar(UnitClass, "player")
    if ok then return txt(arquivo) end
    return nil
end

function Det.EmCombate()
    local ok, r = chamar(InCombatLockdown)
    if ok and verdade(r) then return true end
    ok, r = chamar(UnitAffectingCombat, "player")
    return ok and verdade(r)
end

------------------------------------------------------------------------
-- Magias
------------------------------------------------------------------------
function Det.NomeMagia(id)
    if not id then return nil end
    if C_Spell then
        local ok, n = chamar(C_Spell.GetSpellName, id)
        if ok and txt(n) then return n end
        local ok2, info = chamar(C_Spell.GetSpellInfo, id)
        if ok2 and type(info) == "table" and txt(info.name) then return info.name end
    end
    local ok, n = chamar(GetSpellInfo, id)
    if ok and txt(n) then return n end
    return nil
end

function Det.GrauSubtexto(id)
    if not id then return nil end
    local sub
    if C_Spell then
        local ok, s = chamar(C_Spell.GetSpellSubtext, id)
        if ok then sub = txt(s) end
    end
    if not sub then
        local ok, s = chamar(GetSpellSubtext, id)
        if ok then sub = txt(s) end
    end
    if not sub then return nil end
    return tonumber(string.match(sub, "%d+"))
end

function Det.ConheceID(id)
    if not id then return false end
    local sb = C_SpellBook
    if sb then
        local ok, r = chamar(sb.IsSpellKnown, id)
        if ok and verdade(r) then return true end
        ok, r = chamar(sb.IsSpellInSpellBook, id)
        if ok and verdade(r) then return true end
        ok, r = chamar(sb.IsSpellKnownOrInSpellBook, id)
        if ok and verdade(r) then return true end
    end
    local ok, r = chamar(IsSpellKnown, id)
    if ok and verdade(r) then return true end
    ok, r = chamar(IsPlayerSpell, id)
    if ok and verdade(r) then return true end
    ok, r = chamar(IsSpellKnownOrOverridesKnown, id)
    if ok and verdade(r) then return true end
    return false
end

-- Varre o grimorio: nomes[nome normalizado] = maior grau visto (0 se a magia nao mostra grau).
local function lerLivro()
    local livro = { nomes = {}, melhor = {}, total = 0, fonte = "nenhuma" }

    local function registrar(nome, sub, id)
        nome = txt(nome)
        if not nome then return end
        local grau = 0
        sub = txt(sub)
        if sub then grau = tonumber(string.match(sub, "%d+")) or 0 end
        if grau == 0 and id then grau = Det.GrauSubtexto(id) or 0 end
        local chave = norm(nome)
        if livro.nomes[chave] == nil or grau > livro.nomes[chave] then livro.nomes[chave] = grau end
        if id and grau > 0 and (not livro.melhor[chave] or grau > livro.melhor[chave].grau) then livro.melhor[chave] = { id = id, grau = grau, nome = nome } end
        livro.total = livro.total + 1
    end

    local sb = C_SpellBook
    if sb and type(sb.GetNumSpellBookSkillLines) == "function"
        and type(sb.GetSpellBookSkillLineInfo) == "function"
        and type(sb.GetSpellBookItemInfo) == "function" then
        local banco, tipoFuturo, tipoMagia = 0, nil, nil
        if type(Enum) == "table" then
            if type(Enum.SpellBookSpellBank) == "table" and Enum.SpellBookSpellBank.Player ~= nil then
                banco = Enum.SpellBookSpellBank.Player
            end
            if type(Enum.SpellBookItemType) == "table" then
                tipoFuturo = Enum.SpellBookItemType.FutureSpell
                tipoMagia = Enum.SpellBookItemType.Spell
            end
        end
        local ok, n = pcall(sb.GetNumSpellBookSkillLines)
        n = (ok and num(n)) or 0
        for i = 1, n do
            local ok2, linha = pcall(sb.GetSpellBookSkillLineInfo, i)
            if ok2 and type(linha) == "table" then
                local ini = num(linha.itemIndexOffset) or 0
                local qtd = num(linha.numSpellBookItems) or 0
                for j = ini + 1, ini + qtd do
                    local ok3, item = pcall(sb.GetSpellBookItemInfo, j, banco)
                    if ok3 and type(item) == "table" then
                        local tipo = item.itemType
                        local futuro = (tipoFuturo ~= nil and tipo == tipoFuturo)
                        local eMagia = (tipoMagia == nil or tipo == nil or tipo == tipoMagia)
                        if not futuro and eMagia and not verdade(item.isOffSpec) then
                            registrar(item.name, item.subName, num(item.spellID) or num(item.actionID))
                        end
                    end
                end
            end
        end
        if livro.total > 0 then livro.fonte = "C_SpellBook" end
    end

    -- Alternativa no estilo classico.
    if livro.total == 0 and type(GetNumSpellTabs) == "function"
        and type(GetSpellTabInfo) == "function" and type(GetSpellBookItemName) == "function" then
        local ok, abas = pcall(GetNumSpellTabs)
        abas = (ok and num(abas)) or 0
        for a = 1, abas do
            local ok2, _, _, ini, qtd = pcall(GetSpellTabInfo, a)
            ini = (ok2 and num(ini)) or 0
            qtd = (ok2 and num(qtd)) or 0
            for j = ini + 1, ini + qtd do
                local ok3, nome, sub, id = pcall(GetSpellBookItemName, j, "spell")
                if ok3 then registrar(nome, sub, num(id)) end
            end
        end
        if livro.total > 0 then livro.fonte = "GetSpellBookItemName" end
    end

    return livro
end

-- O maior grau que voce ja tem de cada habilidade: [nome normalizado] = { id, grau, nome }. Qualquer classe.
function Det.MelhoresGraus() return lerLivro().melhor end
function Det.ChaveNome(nome) return norm(nome) end

-- Para cada magia da tabela: conhecida, grau, se o grau e confiavel, nome no cliente.
local function lerMagias(livro)
    local r = { porChave = {}, idsAltos = false, subtextos = false, porNome = {} }
    for _, m in ipairs(D.magias) do
        local nome = Det.NomeMagia(m.graus[1].id)
        local porID, completos = 0, true
        for i, grau in ipairs(m.graus) do
            if grau.id then
                if Det.ConheceID(grau.id) then porID = i end
            else
                completos = false
            end
        end
        local noLivro
        if nome then noLivro = livro.nomes[norm(nome)] end
        if noLivro == nil then noLivro = livro.nomes[norm(m.pt)] end
        local e = {
            magia = m,
            nome = nome or m.pt,
            porID = porID,
            noLivro = noLivro,
            completos = completos,
            conhecida = (porID > 0 or noLivro ~= nil),
            grau = math.max(porID, noLivro or 0),
        }
        if e.conhecida and e.grau == 0 then e.grau = 1 end
        if porID >= 2 then r.idsAltos = true end
        if (noLivro or 0) > 0 then r.subtextos = true end
        r.porChave[m.chave] = e
        r.porNome[norm(e.nome)] = e
        r.porNome[norm(m.pt)] = e
    end
    -- Se o grimorio veio vazio e nenhum ID respondeu, a leitura de magias nao e confiavel.
    r.lido = livro.total > 0
    for _, e in pairs(r.porChave) do
        if e.conhecida then r.lido = true end
    end
    -- O grau e confiavel se: a magia so tem 1 grau, ou o grimorio mostrou o numero,
    -- ou um ID de grau alto casou, ou (IDs completos e ja vimos IDs altos funcionarem neste cliente).
    for _, e in pairs(r.porChave) do
        local m = e.magia
        if #m.graus <= 1 then
            e.certo = true
        elseif (e.noLivro or 0) > 0 or e.porID >= 2 then
            e.certo = true
        elseif e.porID == 1 and e.completos and r.idsAltos then
            e.certo = true
        else
            e.certo = false
        end
    end
    return r
end

------------------------------------------------------------------------
-- Talentos (arvore de tracos do motor moderno, com alternativa classica)
------------------------------------------------------------------------
local function lerTalentos(nivel)
    local t = { lido = false, fonte = "nenhuma", nos = {}, porChave = {}, gastos = 0, livres = nil, fonteLivres = "nenhuma" }

    local ct, tr = C_ClassTalents, C_Traits
    if ct and tr and type(ct.GetActiveConfigID) == "function" and type(tr.GetConfigInfo) == "function"
        and type(tr.GetTreeNodes) == "function" and type(tr.GetNodeInfo) == "function" then
        local ok, cfg = pcall(ct.GetActiveConfigID)
        cfg = ok and num(cfg) or nil
        if cfg then
            t.config = cfg
            local ok2, info = pcall(tr.GetConfigInfo, cfg)
            local arvores = (ok2 and type(info) == "table" and type(info.treeIDs) == "table") and info.treeIDs or {}
            t.arvores = arvores
            for _, arvore in ipairs(arvores) do
                local ok3, nos = pcall(tr.GetTreeNodes, arvore)
                if ok3 and type(nos) == "table" then
                    for _, noID in ipairs(nos) do
                        local ok4, ni = pcall(tr.GetNodeInfo, cfg, noID)
                        if ok4 and type(ni) == "table" and ni.isVisible ~= false and num(ni.ID) ~= 0 then
                            local entrada
                            if type(ni.activeEntry) == "table" then entrada = ni.activeEntry.entryID end
                            if not entrada and type(ni.entryIDs) == "table" then entrada = ni.entryIDs[1] end
                            local nome, magiaID, maxEntrada
                            if entrada then
                                local ok5, ei = chamar(tr.GetEntryInfo, cfg, entrada)
                                if ok5 and type(ei) == "table" then
                                    maxEntrada = num(ei.maxRanks)
                                    if ei.definitionID then
                                        local ok6, di = chamar(tr.GetDefinitionInfo, ei.definitionID)
                                        if ok6 and type(di) == "table" then
                                            magiaID = num(di.spellID)
                                            nome = txt(di.overrideName) or Det.NomeMagia(magiaID)
                                        end
                                    end
                                end
                            end
                            local rank = num(ni.ranksPurchased) or num(ni.currentRank) or num(ni.activeRank) or 0
                            local no = {
                                no = noID,
                                nome = nome,
                                magiaID = magiaID,
                                rank = rank,
                                max = num(ni.maxRanks) or maxEntrada or 1,
                                pode = ni.canPurchaseRank,
                                disponivel = ni.isAvailable,
                            }
                            if secreto(no.pode) then no.pode = nil end
                            if secreto(no.disponivel) then no.disponivel = nil end
                            t.nos[#t.nos + 1] = no
                            t.gastos = t.gastos + rank
                        end
                    end
                end
                -- Pontos livres pela moeda da arvore.
                local ok7, moedas = chamar(tr.GetTreeCurrencyInfo, cfg, arvore, false)
                if ok7 and type(moedas) == "table" then
                    for _, moeda in ipairs(moedas) do
                        if type(moeda) == "table" then
                            local q = num(moeda.quantity)
                            t.moeda = "livres " .. tostring(q) .. ", gastos " .. tostring(num(moeda.spent)) .. ", máximo " .. tostring(num(moeda.maxQuantity))
                            if q then
                                t.livres = (t.livres or 0) + q
                                t.fonteLivres = "moeda da árvore"
                            end
                        end
                    end
                end
            end
            if #t.nos > 0 then
                t.lido = true
                t.fonte = "C_Traits"
            end
        end
    end

    -- Alternativa classica.
    if not t.lido and type(GetNumTalentTabs) == "function" and type(GetNumTalents) == "function"
        and type(GetTalentInfo) == "function" then
        local ok, abas = pcall(GetNumTalentTabs)
        abas = (ok and num(abas)) or 0
        for a = 1, abas do
            local ok2, qtd = pcall(GetNumTalents, a)
            qtd = (ok2 and num(qtd)) or 0
            for i = 1, qtd do
                local ok3, nome, _, _, _, rank, maximo = pcall(GetTalentInfo, a, i)
                if ok3 and txt(nome) then
                    rank = num(rank) or 0
                    t.nos[#t.nos + 1] = { nome = nome, rank = rank, max = num(maximo) or 1 }
                    t.gastos = t.gastos + rank
                end
            end
        end
        if #t.nos > 0 then
            t.lido = true
            t.fonte = "GetTalentInfo"
        end
    end

    -- Pontos livres: alternativas.
    if t.livres == nil then
        local ok, q = chamar(UnitCharacterPoints, "player")
        q = ok and num(q) or nil
        if q and q > 0 then t.livres = q; t.fonteLivres = "UnitCharacterPoints" end
    end
    if t.livres == nil then
        local ok, q = chamar(GetNumUnspentTalents)
        q = ok and num(q) or nil
        if q and q > 0 then t.livres = q; t.fonteLivres = "GetNumUnspentTalents" end
    end
    if t.livres == nil and t.lido then
        local q = nivel - (D.primeiroNivelTalento - 1) - t.gastos
        if q < 0 then q = 0 end
        t.livres = q
        t.fonteLivres = "conta pelo nível"
    end
    if t.livres == nil and MagoGuiaCharDB and MagoGuiaCharDB.subiuNivel == nivel
        and nivel >= D.primeiroNivelTalento then
        t.livres = 1
        t.fonteLivres = "subiu de nível agora"
    end

    -- Casa os nos da arvore com os talentos da rota.
    local porNome, porID = {}, {}
    for _, no in ipairs(t.nos) do
        if no.nome then porNome[norm(no.nome)] = no end
        if no.magiaID then porID[no.magiaID] = no end
    end
    for chave, tal in pairs(D.talentos) do
        local achou
        for _, nome in ipairs(tal.nomes) do
            achou = porNome[norm(nome)]
            if achou then break end
        end
        if not achou then
            for _, id in ipairs(tal.ids) do
                achou = porID[id]
                if achou then break end
            end
        end
        if achou then
            t.porChave[chave] = achou
            achou.chave = chave
        end
    end
    return t
end

------------------------------------------------------------------------
-- Auras (so fora de combate; em combate podem ser secretas)
------------------------------------------------------------------------
local function aurasSecretas()
    if C_Secrets then
        local ok, s = chamar(C_Secrets.ShouldAurasBeSecret)
        if ok and verdade(s) then return true end
    end
    return false
end

-- Devolve true (tem), false (nao tem) ou nil (nao deu para saber).
function Det.TemAura(ids, nomes)
    if aurasSecretas() then return nil end
    local respondeu = false
    local ua = C_UnitAuras
    if ua and type(ua.GetPlayerAuraBySpellID) == "function" then
        for _, id in ipairs(ids) do
            local ok, a = pcall(ua.GetPlayerAuraBySpellID, id)
            if ok then
                respondeu = true
                if a ~= nil then return true end
            end
        end
    end
    if ua and type(ua.GetAuraDataBySpellName) == "function" then
        for _, nome in ipairs(nomes) do
            local ok, a = pcall(ua.GetAuraDataBySpellName, "player", nome, "HELPFUL")
            if ok then
                respondeu = true
                if a ~= nil then return true end
            end
        end
    end
    if respondeu then return false end

    local idSet, nomeSet = {}, {}
    for _, id in ipairs(ids) do idSet[id] = true end
    for _, nome in ipairs(nomes) do nomeSet[norm(nome)] = true end

    local porIndice = ua and (ua.GetBuffDataByIndex or ua.GetAuraDataByIndex)
    if type(porIndice) == "function" then
        for i = 1, 40 do
            local ok, a = pcall(porIndice, "player", i, "HELPFUL")
            if not ok then break end
            respondeu = true
            if type(a) ~= "table" then break end
            local id, nome = num(a.spellId), txt(a.name)
            if (id and idSet[id]) or (nome and nomeSet[norm(nome)]) then return true end
        end
        if respondeu then return false end
    end
    if type(UnitBuff) == "function" then
        for i = 1, 40 do
            local ok, nome, _, _, _, _, _, _, _, _, id = pcall(UnitBuff, "player", i)
            if not ok then break end
            respondeu = true
            nome = txt(nome)
            if not nome then break end
            id = num(id)
            if (id and idSet[id]) or nomeSet[norm(nome)] then return true end
        end
        if respondeu then return false end
    end
    return nil
end

local function idsDe(chave)
    local ids = {}
    local m = D.magiaPorChave[chave]
    if m then
        for _, grau in ipairs(m.graus) do
            if grau.id then ids[#ids + 1] = grau.id end
        end
    end
    return ids
end

local function lerAuras(magias)
    local function nomesDe(...)
        local nomes = {}
        for i = 1, select("#", ...) do
            local e = magias.porChave[select(i, ...)]
            if e then
                nomes[#nomes + 1] = e.nome
                if e.nome ~= e.magia.pt then nomes[#nomes + 1] = e.magia.pt end
            end
        end
        return nomes
    end
    local idsArm = {}
    for _, chave in ipairs({ "armgelida", "armgelo", "armmago" }) do
        for _, id in ipairs(idsDe(chave)) do idsArm[#idsArm + 1] = id end
    end
    local idsInt = idsDe("intelecto")
    idsInt[#idsInt + 1] = D.auraBrilhoArcano
    local nomesInt = nomesDe("intelecto")
    local brilho = Det.NomeMagia(D.auraBrilhoArcano)
    if brilho then nomesInt[#nomesInt + 1] = brilho end
    return {
        armadura = Det.TemAura(idsArm, nomesDe("armgelida", "armgelo", "armmago")),
        intelecto = Det.TemAura(idsInt, nomesInt),
    }
end

------------------------------------------------------------------------
-- Mana, ouro, varinha
------------------------------------------------------------------------
-- Descreve um valor para o diagnostico: "secreto", "nil", tipo ou o proprio numero.
local function descrever(ok, v)
    if not ok then return "erro" end
    if v == nil then return "nil" end
    if secreto(v) then return "secreto" end
    if type(v) == "number" then return tostring(v) end
    return type(v)
end

local curvaMana
local function lerMana()
    local ok, atual = chamar(UnitPower, "player", 0)
    local ok2, maximo = chamar(UnitPowerMax, "player", 0)
    Det.manaInfo = "atual " .. descrever(ok, atual) .. ", máximo " .. descrever(ok2, maximo)
    local a = ok and num(atual) or nil
    local m = ok2 and num(maximo) or nil
    Det.ultimaManaLegivel = nil
    if a and m and m > 0 then
        Det.ultimaManaLegivel = a / m
        return a / m
    end

    -- Alternativa: porcentagem pronta do jogo (0 a 1).
    if type(UnitPowerPercent) == "function" then
        if not curvaMana and C_CurveUtil and type(C_CurveUtil.CreateCurve) == "function" then
            local okC, c = pcall(C_CurveUtil.CreateCurve)
            if okC and c then
                pcall(function()
                    if Enum and Enum.LuaCurveType then c:SetType(Enum.LuaCurveType.Linear) end
                    c:AddPoint(0, 0)
                    c:AddPoint(1, 1)
                end)
                curvaMana = c
            end
        end
        local okP, p = pcall(UnitPowerPercent, "player", 0, false, curvaMana)
        Det.manaInfo = Det.manaInfo .. ", porcentagem " .. descrever(okP, p)
        p = okP and num(p) or nil
        if p then
            if p > 1 then p = p / 100 end
            Det.ultimaManaLegivel = p
            return p
        end
    end
    return nil
end

local function lerOuro()
    local ok, cobre = chamar(GetMoney)
    cobre = ok and num(cobre) or nil
    if not cobre then return nil end
    return math.floor(cobre / 10000)
end

local function classeDoItem(id)
    if not id then return nil, nil end
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local ok, _, _, _, _, _, classe, subclasse = chamar(f, id)
    if not ok then return nil, nil end
    return num(classe), num(subclasse)
end

local function lerVarinha()
    local v = { tem = nil, funcao = nil, espaco18 = nil }
    local respondeu = false
    local ok, r = chamar(HasWandEquipped)
    if ok then
        respondeu = true
        v.funcao = verdade(r)
        if v.funcao then v.tem = true end
    end
    for _, espaco in ipairs({ 18, 16, 17 }) do
        local ok2, id = chamar(GetInventoryItemID, "player", espaco)
        if ok2 then
            respondeu = true
            id = num(id)
            if espaco == 18 then
                v.espaco18 = id
                if id then v.tem = true end
            elseif id then
                local classe, subclasse = classeDoItem(id)
                if classe == 2 and subclasse == 19 then v.tem = true end
            end
        end
    end
    if v.tem == nil and respondeu then v.tem = false end
    return v
end

------------------------------------------------------------------------
-- Bolsas
------------------------------------------------------------------------
local function lerBolsas()
    local b = { lido = false, agua = 0, comida = 0, itemMontaria = false, fonte = "nenhuma" }
    local cc = C_Container
    local numEspacos = (cc and cc.GetContainerNumSlots) or GetContainerNumSlots
    local infoNova = cc and cc.GetContainerItemInfo
    local infoVelha = GetContainerItemInfo

    local function classificar(id, qtd, nome)
        if D.aguas[id] then
            b.agua = b.agua + qtd
        elseif D.comidas[id] then
            b.comida = b.comida + qtd
        elseif nome and (string.find(nome, "onjurad", 1, true) or string.find(nome, "onjured", 1, true)) then
            if string.find(nome, "gua", 1, true) or string.find(nome, "ater", 1, true) then
                b.agua = b.agua + qtd
            else
                b.comida = b.comida + qtd
            end
        end
        if not b.itemMontaria then
            local classe, subclasse = classeDoItem(id)
            if classe == 15 and subclasse == 5 then b.itemMontaria = true end
        end
    end

    if type(numEspacos) == "function" and (type(infoNova) == "function" or type(infoVelha) == "function") then
        for bolsa = 0, 4 do
            local ok, n = pcall(numEspacos, bolsa)
            if ok then b.lido = true end
            n = (ok and num(n)) or 0
            for espaco = 1, n do
                local id, qtd, nome
                if type(infoNova) == "function" then
                    local ok2, item = pcall(infoNova, bolsa, espaco)
                    if ok2 and type(item) == "table" then
                        id = num(item.itemID)
                        qtd = num(item.stackCount) or 1
                        nome = txt(item.itemName)
                    end
                else
                    local ok2, _, quantidade, _, _, _, _, _, _, _, itemID = pcall(infoVelha, bolsa, espaco)
                    if ok2 then
                        id = num(itemID)
                        qtd = num(quantidade) or 1
                    end
                end
                if id then classificar(id, qtd or 1, nome) end
            end
        end
        if b.lido then b.fonte = "bolsas" end
    end

    if not b.lido then
        local contar = (C_Item and C_Item.GetItemCount) or GetItemCount
        if type(contar) == "function" then
            local algum = false
            for id in pairs(D.aguas) do
                local ok, q = pcall(contar, id)
                if ok and num(q) then algum = true; b.agua = b.agua + q end
            end
            for id in pairs(D.comidas) do
                local ok, q = pcall(contar, id)
                if ok and num(q) then algum = true; b.comida = b.comida + q end
            end
            if algum then b.lido = true; b.fonte = "contagem por ID" end
        end
    end
    return b
end

------------------------------------------------------------------------
-- Profissoes
------------------------------------------------------------------------
local lerProfissoes
function Det.LerProfissoes() return lerProfissoes() end
lerProfissoes = function()
    local p = { lido = false, primarias = nil, tem = {}, nomes = {}, ids = {}, linhas = false, fontes = {} }

    if type(GetProfessions) == "function" then
        local r = { pcall(GetProfessions) }
        if r[1] then
            p.lido = true
            p.primarias = 0
            p.fontes[#p.fontes + 1] = "GetProfessions"
            for i = 2, 8 do
                local indice = r[i]
                if indice ~= nil and not secreto(indice) then
                    if i <= 3 then p.primarias = p.primarias + 1 end
                    local ok, nome, _, _, _, _, _, linha = chamar(GetProfessionInfo, indice)
                    if ok then
                        if txt(nome) then p.nomes[norm(nome)] = true end
                        if num(linha) then p.ids[linha] = true end
                    end
                end
            end
        end
    end

    -- Varredura das linhas de pericia (estilo classico, global ou em C_SkillInfo).
    local si = C_SkillInfo
    local quantas = (si and si.GetNumSkillLines) or GetNumSkillLines
    local linhaInfo = (si and si.GetSkillLineInfo) or GetSkillLineInfo
    if type(quantas) == "function" and type(linhaInfo) == "function" then
        local ok, n = pcall(quantas)
        n = (ok and num(n)) or 0
        for i = 1, n do
            local r = { pcall(linhaInfo, i) }
            if r[1] then
                local nome, id
                if type(r[2]) == "table" then
                    nome = txt(r[2].name) or txt(r[2].skillName)
                    id = num(r[2].skillLineID) or num(r[2].skillID)
                else
                    nome = txt(r[2])
                end
                if nome then p.nomes[norm(nome)] = true; p.linhas = true end
                if id then p.ids[id] = true end
            end
        end
        if p.linhas then
            p.lido = true
            p.fontes[#p.fontes + 1] = "linhas de perícia"
        end
    end

    -- Consulta direta por ID: true, false ou nil.
    function p.porID(id)
        if p.ids[id] then return true end
        local sabe = nil
        if si then
            local r = { chamar(si.GetSkillLineInfoByID, id) }
            if r[1] then
                if r[2] ~= nil then return true end
                sabe = false
            end
        end
        if C_TradeSkillUI then
            local ok, info = chamar(C_TradeSkillUI.GetProfessionInfoBySkillLineID, id)
            if ok and type(info) == "table" then
                local nivel = num(info.skillLevel)
                if nivel and nivel > 0 then return true end
            end
        end
        return sabe
    end

    for chave, per in pairs(D.pericias) do
        local tem = nil
        for _, nome in ipairs(per.nomes) do
            if p.nomes[norm(nome)] then tem = true end
        end
        if not tem then
            local direto = p.porID(per.id)
            if direto == true then
                tem = true
            elseif direto == false or p.linhas or (per.primaria and p.primarias ~= nil) then
                tem = false
            end
        end
        if tem ~= nil then p.lido = true end
        p.tem[chave] = tem
    end
    return p
end

------------------------------------------------------------------------
-- Montaria
------------------------------------------------------------------------
local function lerMontaria(prof, bolsas)      -- tambem usado pelo guia das outras classes, sem prof nem bolsas
    local m = { tem = nil, motivo = "nenhuma verificação respondeu", checagens = {} }
    if MagoGuiaCharDB and MagoGuiaCharDB.temMontaria then
        m.tem = true
        m.motivo = "já vista antes"
        return m
    end
    local respondeu = false
    local function achou(motivo)
        m.tem = true
        m.motivo = motivo
        if MagoGuiaCharDB then MagoGuiaCharDB.temMontaria = true end
        return m
    end

    local ok, montado = chamar(IsMounted)
    if ok and verdade(montado) then return achou("está montado") end

    local mj = C_MountJournal
    if mj and type(mj.GetMountIDs) == "function" and type(mj.GetMountInfoByID) == "function" then
        local ok2, ids = pcall(mj.GetMountIDs)
        if ok2 and type(ids) == "table" then
            respondeu = true
            m.checagens[#m.checagens + 1] = "diário de montarias (" .. #ids .. ")"
            for _, id in ipairs(ids) do
                local r = { pcall(mj.GetMountInfoByID, id) }
                if r[1] and verdade(r[12]) then return achou("diário de montarias") end
            end
        end
    end

    local ok3, n = chamar(GetNumCompanions, "MOUNT")
    if ok3 then
        respondeu = true
        m.checagens[#m.checagens + 1] = "companheiros"
        n = num(n)
        if n and n > 0 then return achou("lista de montarias") end
    end

    if prof then
        for _, id in ipairs(D.periciasMontaria) do
            local tem = prof.porID(id)
            if tem == true then return achou("perícia de montaria") end
            if tem == false then respondeu = true end
        end
        for _, nome in ipairs(D.nomesMontaria) do
            if prof.nomes[norm(nome)] then return achou("perícia de montaria") end
        end
    end

    if Det.ConheceID(D.magiaMontaria) then return achou("magia de montaria") end

    if bolsas and bolsas.lido then
        respondeu = true
        m.checagens[#m.checagens + 1] = "bolsas"
        if bolsas.itemMontaria then return achou("item de montaria na bolsa") end
    end

    if respondeu then
        m.tem = false
        m.motivo = "nenhuma montaria encontrada"
    end
    return m
end
Det.LerMontaria = lerMontaria

------------------------------------------------------------------------
-- Barra de acao: graus antigos
------------------------------------------------------------------------
local function lerBarra(magias)
    local r = { lido = false, antigos = {}, temChave = {}, faltam = {} }
    if type(GetActionInfo) ~= "function" or not magias then return r end
    local vistos = {}
    for k = 1, 108 do
        local espaco = k <= 72 and k or k + 72      -- 145 a 180: barras 6 a 8 do jogo de hoje (73 a 144 sao de forma e bonus)
        local ok, tipo, id, sub = pcall(GetActionInfo, espaco)
        if ok then
            r.lido = true
            tipo, id, sub = txt(tipo), num(id), txt(sub)
            -- Macro com a magia dentro tambem conta como na barra (o grau dela quem escolhe e a macro).
            if tipo == "macro" and id then
                local magia = sub == "spell" and id or nil
                if not magia and type(GetMacroSpell) == "function" then
                    local okM, m = pcall(GetMacroSpell, id)
                    magia = okM and num(m) or nil
                end
                if magia then
                    local ref = D.magiaPorID[magia]
                    local nome = not ref and Det.NomeMagia(magia)
                    local e = ref and magias.porChave[ref.magia.chave] or (nome and magias.porNome[norm(nome)])
                    if e then r.temChave[e.magia.chave] = true end
                end
            end
            if tipo == "spell" and id then
                local e, grauBarra
                local ref = D.magiaPorID[id]
                if ref then
                    e = magias.porChave[ref.magia.chave]
                    grauBarra = ref.grau
                else
                    local nome = Det.NomeMagia(id)
                    if nome then e = magias.porNome[norm(nome)] end
                    if e then grauBarra = Det.GrauSubtexto(id) end
                end
                if e then r.temChave[e.magia.chave] = true end
                if e and grauBarra and e.certo and e.grau > grauBarra and not vistos[e.magia.chave] then
                    vistos[e.magia.chave] = true
                    r.antigos[#r.antigos + 1] = { nome = e.nome, naBarra = grauBarra, conhecido = e.grau, espaco = espaco }
                end
            end
        end
    end
    -- Magia de luta que voce ja sabe e nao esta em nenhuma barra (na ordem da tabela: a mais antiga primeiro).
    if r.lido then
        for _, m in ipairs(D.magias) do
            local e = magias.porChave[m.chave]
            if m.barra and e and e.conhecida and not r.temChave[m.chave] then
                r.faltam[#r.faltam + 1] = { nome = e.nome, chave = m.chave }
            end
        end
    end
    return r
end

------------------------------------------------------------------------
-- Instrutor aberto
------------------------------------------------------------------------
-- O jogo mudou a ordem do que devolve (nome, tipo, icone, nivel): o tipo e a palavra conhecida, em qualquer lugar.
-- Devolve nome, grau (texto, quando existe) e tipo ("available", "unavailable", "used" ou "header").
local TIPO_SERVICO = { available = true, unavailable = true, used = true, header = true }
function Det.ServicoInstrutor(i)
    local v = { pcall(GetTrainerServiceInfo, i) }
    if not v[1] then return nil end
    local grau, tipo
    for k = 3, 6 do
        local x = txt(v[k])
        if x and TIPO_SERVICO[x] then tipo = tipo or x elseif x and k == 3 and x ~= "" then grau = x end
    end
    return txt(v[2]), grau, tipo
end

function Det.LerInstrutor()
    local r = { lido = false, total = 0, disponiveis = 0, eMago = false }
    if type(GetNumTrainerServices) ~= "function" or type(GetTrainerServiceInfo) ~= "function" then return r end
    local ok, profissao = chamar(IsTradeskillTrainer)
    if ok and verdade(profissao) then return r end
    local ok2, n = pcall(GetNumTrainerServices)
    n = (ok2 and num(n)) or 0
    if not ok2 then return r end
    r.lido = true
    r.total = n
    local nomesMago = {}
    for _, m in ipairs(D.magias) do
        if not m.outro then
            nomesMago[norm(m.pt)] = true
            local nome = Det.NomeMagia(m.graus[1].id)
            if nome then nomesMago[norm(nome)] = true end
        end
    end
    for i = 1, n do
        local nome, _, categoria = Det.ServicoInstrutor(i)
        if nome then
            if nomesMago[norm(nome)] then r.eMago = true end
            if categoria == "available" then r.disponiveis = r.disponiveis + 1 end
        end
    end
    return r
end

------------------------------------------------------------------------
-- Leitura completa. "sujo" diz quais secoes pesadas precisam ser relidas.
------------------------------------------------------------------------
function Det.Ler(sujo)
    sujo = sujo or { tudo = true }
    local c = Det.cache
    local tudo = sujo.tudo
    local e = {}

    e.nivel = Det.Nivel()
    e.classe = Det.Classe()
    local ok, morto = chamar(UnitIsDeadOrGhost, "player")
    e.morto = ok and verdade(morto)

    if tudo or sujo.magias or not c.magias then
        c.livro = secao("grimório", lerLivro) or { nomes = {}, total = 0, fonte = "erro" }
        c.magias = secao("magias", lerMagias, c.livro)
        c.barra = nil
    end
    if tudo or sujo.talentos or not c.talentos then
        c.talentos = secao("talentos", lerTalentos, e.nivel)
    end
    if tudo or sujo.bolsas or not c.bolsas then
        c.bolsas = secao("bolsas", lerBolsas)
        if ns.Itens then c.itens = secao("itens", ns.Itens.Analisar, e.nivel) end
        c.montaria = nil
    end
    if tudo or sujo.profissoes or not c.profissoes then
        c.profissoes = secao("profissões", lerProfissoes)
        c.montaria = nil
    end
    if tudo or sujo.montaria or not c.montaria then
        c.montaria = secao("montaria", lerMontaria, c.profissoes, c.bolsas)
    end
    if tudo or sujo.barra or not c.barra then
        c.barra = secao("barra", lerBarra, c.magias)
    end

    e.livro, e.magias, e.talentos = c.livro, c.magias, c.talentos
    e.bolsas, e.profissoes, e.montaria, e.barra = c.bolsas, c.profissoes, c.montaria, c.barra
    e.itens = c.itens
    e.comerciante = ns.Itens and ns.Itens.ComercianteAberto() or false
    e.leilaoAberto = ns.leilaoAberto or false

    -- Leituras baratas: sempre.
    if e.magias then e.auras = secao("auras", lerAuras, e.magias) end
    e.mana = secao("mana", lerMana)
    e.ouro = secao("ouro", lerOuro)
    local okC, cobre = chamar(GetMoney)
    e.cobre = okC and num(cobre) or nil
    e.varinha = secao("varinha", lerVarinha)
    e.char = MagoGuiaCharDB or {}
    return e
end
