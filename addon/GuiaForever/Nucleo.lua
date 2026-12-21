-- Guia Forever: eventos, agendamento, comandos e diagnostico.
local ADDON, ns = ...
local D = ns.D
local Det = ns.Det
local Regras = ns.Regras
local Janela = ns.Janela

local PREFIXO = "|cffffd100Guia Forever|r: "

local function dizer(texto)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(PREFIXO .. texto)
    elseif print then
        print("Guia Forever: " .. texto)
    end
end
ns.Dizer = dizer

------------------------------------------------------------------------
-- Atualizacao (unica, com atraso curto, nunca em combate)
------------------------------------------------------------------------
local sujo = { tudo = true }
local agendada = false
local pendenteCombate = false
local ativo = false          -- so fica true para Mago
ns.ultimoErro = nil
ns.ultimasRecs = nil
ns.ultimoEstado = nil

local function atualizarAgora()
    agendada = false
    if not ativo then return end
    if Det.EmCombate() then
        pendenteCombate = true
        return
    end
    -- Minimizada, a caixinha segue lendo: o botaozinho mostra o icone da dica de agora.
    local marcas = sujo
    sujo = {}
    local ok, erro = pcall(function()
        local estado = Det.Ler(marcas)
        local recs = Regras.Gerar(estado)
        ns.ultimoEstado = estado
        ns.ultimasRecs = recs
        Janela.Mostrar(recs)
        Janela.AtualizarMana(false)
    end)
    if not ok then
        ns.ultimoErro = tostring(erro)
        sujo.tudo = true
        pcall(Janela.Mostrar, { { chave = "erro", texto = "Não consegui ler seu personagem\nDigite /guia debug e me mande o resultado.", fixa = true } })
    end
end

local function pedir(secao, atraso)
    sujo[secao or "tudo"] = true
    if agendada then return end
    agendada = true
    if C_Timer and type(C_Timer.After) == "function" then
        C_Timer.After(atraso or 0.4, atualizarAgora)
    else
        atualizarAgora()
    end
end
ns.Pedir = pedir

-- Botao direito na caixa: esconde a recomendacao principal ate o proximo nivel.
function ns.Dispensar(rec)
    if rec and rec.recusar then rec.recusar() return end      -- "nao quero este item"
    if not rec or rec.fixa or not rec.chave then return end
    MagoGuiaCharDB = MagoGuiaCharDB or {}
    MagoGuiaCharDB.dispensadas = MagoGuiaCharDB.dispensadas or {}
    MagoGuiaCharDB.dispensadas[rec.chave] = Det.Nivel()
    if rec.chave == "talento" then MagoGuiaCharDB.subiuNivel = nil end
    dizer("Dica escondida até o próximo nível. Para trazer tudo de volta: /guia reset")
    if ns.guiaGeral and ns.GuiaClasse then ns.GuiaClasse.Pedir(0.05) else pedir(nil, 0.05) end
end

------------------------------------------------------------------------
-- Instrutor: guarda o nivel da visita e se nao sobrou nada para aprender.
------------------------------------------------------------------------
local instrutorAtual = nil

local function olharInstrutor()
    local ok, r = pcall(Det.LerInstrutor)
    -- Depois de reconhecido como instrutor de Mago, continua acompanhando mesmo se a lista esvaziar.
    if ok and type(r) == "table" and r.lido and (r.eMago or instrutorAtual) then
        instrutorAtual = r
    end
end

local function fecharInstrutor()
    local r = instrutorAtual
    instrutorAtual = nil
    if not r then return end
    MagoGuiaCharDB = MagoGuiaCharDB or {}
    local nivel = Det.Nivel()
    MagoGuiaCharDB.instrutorVisitaNivel = nivel
    if r.disponiveis == 0 then
        MagoGuiaCharDB.instrutorOkNivel = nivel
    end
end

------------------------------------------------------------------------
-- Eventos
------------------------------------------------------------------------
local quadroEventos = CreateFrame("Frame")
local registrados, recusados = {}, {}

local function registrar(evento, unidade)
    local ok
    if unidade and quadroEventos.RegisterUnitEvent then
        ok = pcall(quadroEventos.RegisterUnitEvent, quadroEventos, evento, unidade)
    else
        ok = pcall(quadroEventos.RegisterEvent, quadroEventos, evento)
    end
    if ok then registrados[evento] = true else recusados[evento] = true end
    return ok
end

local function desregistrar(evento)
    pcall(quadroEventos.UnregisterEvent, quadroEventos, evento)
end

-- evento = secao a reler (false = so as leituras baratas)
local MAPA = {
    PLAYER_ENTERING_WORLD = "tudo",
    PLAYER_LEVEL_UP = "tudo",
    SPELLS_CHANGED = "magias",
    LEARNED_SPELL_IN_TAB = "magias",
    LEARNED_SPELL_IN_SKILL_LINE = "magias",
    CHARACTER_POINTS_CHANGED = "talentos",
    TRAIT_CONFIG_UPDATED = "talentos",
    TRAIT_TREE_CURRENCY_INFO_UPDATED = "talentos",
    TRAIT_NODE_CHANGED = "talentos",
    PLAYER_MONEY = false,
    UNIT_AURA = false,
    UNIT_POWER_UPDATE = false,
    BAG_UPDATE_DELAYED = "bolsas",
    PLAYER_EQUIPMENT_CHANGED = "bolsas",
    MERCHANT_SHOW = "bolsas",
    MERCHANT_CLOSED = "bolsas",
    GET_ITEM_INFO_RECEIVED = "bolsas",
    AUCTION_HOUSE_SHOW = "bolsas",
    AUCTION_HOUSE_CLOSED = "bolsas",
    PLAYER_REGEN_ENABLED = false,
    SKILL_LINES_CHANGED = "profissoes",
    ACTIONBAR_SLOT_CHANGED = "barra",
    NEW_MOUNT_ADDED = "montaria",
    COMPANION_LEARNED = "montaria",
    PLAYER_ALIVE = false,
    PLAYER_UNGHOST = false,
    PLAYER_DEAD = false,
    TRAINER_SHOW = false,
    TRAINER_UPDATE = false,
    TRAINER_CLOSED = "magias",
}
local DE_UNIDADE = { UNIT_AURA = true }

local function iniciar()
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaCharDB = MagoGuiaCharDB or {}
    MagoGuiaCharDB.dispensadas = MagoGuiaCharDB.dispensadas or {}
    -- Uma vez so: ate a 2.0.12 o Guia lia errado a lista do instrutor e guardou "tudo aprendido" sem ser verdade.
    if not MagoGuiaCharDB.instrutorLimpo then
        MagoGuiaCharDB.instrutorLimpo = true
        MagoGuiaCharDB.instrutorOkNivel = nil
        local t = MagoGuiaCharDB.treino
        for _, x in ipairs(type(t) == "table" and type(t.lista) == "table" and t.lista or {}) do
            if type(x) == "table" and type(x.cat) == "number" then MagoGuiaCharDB.treino = nil break end
        end
    end

    -- Funcoes de mercado valem para qualquer classe.
    -- A dica fica sempre instalada; ela mesma confere a opcao a cada item (liga e desliga na hora).
    if ns.Itens then pcall(ns.Itens.InstalarDica); pcall(ns.Itens.InstalarFicha); pcall(ns.Itens.InstalarLixo); pcall(ns.Itens.InstalarDisputa); pcall(ns.Itens.InstalarVigia); pcall(ns.Itens.InstalarEscolhas); pcall(ns.Itens.InstalarUsos) end
    ns.ehMago = Det.Classe() == "MAGE"
    if not ns.Ligado("guia") then
        ativo = false
        return
    end
    if not ns.ehMago then
        -- Outras classes: guia geral, que aprende as magias lendo o instrutor.
        ativo = false
        ns.guiaGeral = true
        if ns.GuiaClasse then pcall(ns.GuiaClasse.Ligar) end
        return
    end
    ativo = true
    ns.ativo = true
    Janela.Criar()
    for evento in pairs(MAPA) do
        if evento ~= "UNIT_POWER_UPDATE" then
            registrar(evento, DE_UNIDADE[evento] and "player" or nil)
        end
    end
    registrar("PLAYER_REGEN_DISABLED")
    if not Det.EmCombate() then registrar("UNIT_POWER_UPDATE", "player") end

    pedir("tudo", 0.5)
    -- Nomes de magia e arvore de talentos podem chegar atrasados depois do login.
    if C_Timer and type(C_Timer.After) == "function" then
        for _, atraso in ipairs({ 2, 6, 15 }) do
            C_Timer.After(atraso, function() pedir("tudo", 0.1) end)
        end
    end
end

quadroEventos:SetScript("OnEvent", function(_, evento, arg1)
    if evento == "PLAYER_LOGIN" then
        local ok, erro = pcall(iniciar)
        if not ok then
            ns.ultimoErro = tostring(erro)
            dizer("Não consegui iniciar. Digite /guia debug e envie o resultado.")
        end
        return
    end
    if not ativo then return end

    if evento == "PLAYER_REGEN_DISABLED" then
        desregistrar("UNIT_POWER_UPDATE")
        pcall(Janela.AtualizarMana, true)
        return
    elseif evento == "UNIT_POWER_UPDATE" then
        -- Barato: so redesenha o aviso de mana (o jogo calcula, o addon nao le).
        if not Det.EmCombate() then pcall(Janela.AtualizarMana, false) end
        return
    elseif evento == "PLAYER_REGEN_ENABLED" then
        registrar("UNIT_POWER_UPDATE", "player")
        if pendenteCombate then
            pendenteCombate = false
            sujo.tudo = true
        end
    elseif evento == "PLAYER_LEVEL_UP" then
        if type(arg1) == "number" then
            ns.nivelEvento = arg1
            MagoGuiaCharDB = MagoGuiaCharDB or {}
            MagoGuiaCharDB.subiuNivel = arg1
        end
    elseif evento == "CHARACTER_POINTS_CHANGED" or evento == "TRAIT_CONFIG_UPDATED" then
        if MagoGuiaCharDB then MagoGuiaCharDB.subiuNivel = nil end
    elseif evento == "TRAINER_SHOW" or evento == "TRAINER_UPDATE" then
        olharInstrutor()
        return
    elseif evento == "TRAINER_CLOSED" then
        fecharInstrutor()
    elseif evento == "GET_ITEM_INFO_RECEIVED" then
        -- So relê se alguma analise ficou esperando dados de item.
        if not (ns.Itens and ns.Itens.carregando) then return end
        pedir("bolsas", 1)
        return
    end

    local secao = MAPA[evento]
    if secao == nil then return end
    -- Mana muda varias vezes por segundo ao beber: espera mais para juntar tudo numa leitura so.
    pedir(secao or "barato", evento == "UNIT_POWER_UPDATE" and 1 or nil)
end)

pcall(quadroEventos.RegisterEvent, quadroEventos, "PLAYER_LOGIN")

------------------------------------------------------------------------
-- Comercio: profissao, vendedor, Leilao e troca de equipamento. Vale para qualquer classe, com o guia
-- da classe ligado ou nao (antes so o Mago com o guia ligado recebia). Cada funcao confere a propria opcao.
------------------------------------------------------------------------
local quadroComercio = CreateFrame("Frame")
local function lerProfissao()
    if ns.Dinheiro and ns.Dinheiro.LerProfissaoAberta and C_Timer and not (Det and Det.EmCombate()) then
        C_Timer.After(0.5, function() pcall(ns.Dinheiro.LerProfissaoAberta) end)
    end
end
local COMERCIO = {
    TRADE_SKILL_SHOW = lerProfissao,
    TRADE_SKILL_LIST_UPDATE = lerProfissao,
    TRADE_SKILL_CLOSE = function()
        if ns.Itens and ns.Itens.EsconderFabricar then pcall(ns.Itens.EsconderFabricar) end
    end,
    -- Trocou de equipamento com a profissao aberta: a lista da Fabricacao de Itens muda.
    PLAYER_EQUIPMENT_CHANGED = function()
        local q = _G.GuiaForeverFabricar
        if q and q:IsShown() then lerProfissao() end
    end,
    MERCHANT_SHOW = function()
        if ns.Itens and ns.Itens.MarcarNPC then ns.Itens.MarcarNPC(true) end
        if ns.Dinheiro and ns.Dinheiro.AprenderLoja and C_Timer then
            C_Timer.After(0.5, function() pcall(ns.Dinheiro.AprenderLoja) end)
        end
        if ns.Itens and not Det.EmCombate() then
            if ns.Ligado("vender") then pcall(ns.Itens.MostrarBotao) end
            if ns.Ligado("venda_auto") and C_Timer then C_Timer.After(0.3, function() pcall(ns.Itens.VenderSozinho) end) end
        end
    end,
    AUCTION_HOUSE_SHOW = function() ns.leilaoAberto = true end,
    AUCTION_HOUSE_CLOSED = function() ns.leilaoAberto = false end,
}
for evento in pairs(COMERCIO) do pcall(quadroComercio.RegisterEvent, quadroComercio, evento) end
quadroComercio:SetScript("OnEvent", function(_, evento)
    local f = COMERCIO[evento]
    if f then pcall(f) end
end)

------------------------------------------------------------------------
-- Diagnostico
------------------------------------------------------------------------
local FUNCOES = {
    "C_ClassTalents.GetActiveConfigID", "C_Traits.GetConfigInfo", "C_Traits.GetTreeNodes", "C_Traits.GetNodeInfo",
    "C_Traits.GetEntryInfo", "C_Traits.GetDefinitionInfo", "C_Traits.GetTreeCurrencyInfo",
    "GetTalentInfo", "GetNumTalentTabs", "UnitCharacterPoints", "GetNumUnspentTalents",
    "C_Spell.GetSpellName", "C_Spell.GetSpellInfo", "C_Spell.GetSpellSubtext", "GetSpellInfo",
    "C_SpellBook.IsSpellKnown", "C_SpellBook.IsSpellInSpellBook", "C_SpellBook.GetSpellBookItemInfo",
    "C_SpellBook.GetNumSpellBookSkillLines", "IsSpellKnown", "IsPlayerSpell", "GetSpellBookItemName",
    "C_UnitAuras.GetPlayerAuraBySpellID", "C_UnitAuras.GetAuraDataBySpellName", "C_UnitAuras.GetBuffDataByIndex",
    "C_Secrets.ShouldAurasBeSecret", "issecretvalue", "UnitBuff", "UnitAura",
    "GetMoney", "UnitPower", "HasWandEquipped", "GetInventoryItemID",
    "C_Container.GetContainerNumSlots", "C_Container.GetContainerItemInfo", "C_Item.GetItemCount",
    "C_Item.GetItemInfoInstant", "GetItemCount", "GetItemInfoInstant",
    "GetProfessions", "GetProfessionInfo", "C_SkillInfo.GetSkillLineInfoByID", "C_SkillInfo.GetNumSkillLines",
    "C_SkillInfo.GetSkillLineInfo", "GetNumSkillLines", "GetSkillLineInfo", "C_TradeSkillUI.GetProfessionInfoBySkillLineID",
    "C_MountJournal.GetMountIDs", "C_MountJournal.GetMountInfoByID", "GetNumCompanions", "IsMounted",
    "GetActionInfo", "GetNumTrainerServices", "GetTrainerServiceInfo", "IsTradeskillTrainer",
    "C_Timer.After", "InCombatLockdown",
}

local function existe(caminho)
    local alvo = _G
    for parte in string.gmatch(caminho, "[^%.]+") do
        if type(alvo) ~= "table" then return false end
        alvo = alvo[parte]
    end
    return type(alvo) == "function"
end

local function simNao(v)
    if v == true then return "sim" end
    if v == false then return "não" end
    return "não sei"
end

local function montarDiagnostico()
    local L = {}
    -- A barra vertical e caractere especial no chat do jogo: troca por barra comum.
    local function l(texto) L[#L + 1] = (string.gsub(tostring(texto), "|", "/")) end

    l("Guia Forever " .. D.versao .. " diagnóstico")
    local okB, versao, compilacao, _, interface = pcall(GetBuildInfo)
    if okB then
        l("Jogo: versão " .. tostring(versao) .. ", compilação " .. tostring(compilacao) .. ", interface " .. tostring(interface))
    end
    local okL, idioma = pcall(GetLocale)
    l("Idioma: " .. tostring(okL and idioma or "?") .. "; Tipo de cliente: " .. tostring(WOW_PROJECT_ID))

    local okE, e = pcall(Det.Ler, { tudo = true })
    if not okE then
        l("ERRO ao ler o estado: " .. tostring(e))
        e = nil
    end
    if e then
        local okR, raca = pcall(UnitRace, "player")
        l("Personagem: classe " .. tostring(e.classe) .. ", raça " .. tostring(okR and raca or "?") .. ", nível " .. tostring(e.nivel) .. ", morto " .. simNao(e.morto))
        l("Em combate: " .. simNao(Det.EmCombate()))
        l("Mana: " .. (e.mana and (math.floor(e.mana * 100 + 0.5) .. "%") or "não sei") .. " (" .. tostring(Det.manaInfo or "?") .. "; aviso de mana: " .. tostring(Janela.manaMetodo) .. "; engrenagem: " .. tostring(ns.Opcoes and ns.Opcoes.engrenagemFonte) .. "); Ouro: " .. tostring(e.ouro or "não sei"))
        if C_Secrets then
            local partes = {}
            for nome, f in pairs(C_Secrets) do
                if type(f) == "function" and string.find(nome, "^Should") then
                    local okS, r = pcall(f)
                    partes[#partes + 1] = nome .. "=" .. (okS and tostring(r) or "precisa de argumento")
                end
            end
            table.sort(partes)
            l("Segredos: " .. (#partes > 0 and table.concat(partes, ", ") or "nenhum"))
        end

        local v = e.varinha or {}
        l("Varinha: " .. simNao(v.tem) .. " (função do jogo: " .. simNao(v.funcao) .. ", item no espaço 18: " .. tostring(v.espaco18 or "nenhum") .. ")")

        local a = e.auras or {}
        l("Proteções: armadura " .. simNao(a.armadura) .. ", intelecto " .. simNao(a.intelecto))

        local t = e.talentos
        if t then
            l("Talentos: fonte " .. t.fonte .. ", gastos " .. t.gastos .. ", livres " .. tostring(t.livres or "não sei") .. " (" .. t.fonteLivres .. "), configuração " .. tostring(t.config or "?") .. ", nós " .. #t.nos .. ", moeda " .. tostring(t.moeda or "?"))
            local prox = Regras.ProximoTalento(e)
            l("Próximo talento da rota: " .. (prox and prox.pt or "nenhum"))
            local partes = {}
            for _, no in ipairs(t.nos) do
                if no.rank > 0 or no.chave then
                    partes[#partes + 1] = tostring(no.nome or ("nó " .. tostring(no.no))) .. " " .. no.rank .. "/" .. no.max .. (no.chave and " [rota]" or "") .. (no.pode == true and " [pode]" or "")
                end
            end
            l("Talentos com ponto ou da rota: " .. (#partes > 0 and table.concat(partes, "; ") or "nenhum"))
            local faltam = {}
            for chave, tal in pairs(D.talentos) do
                if not t.porChave[chave] then faltam[#faltam + 1] = tal.pt end
            end
            table.sort(faltam)
            l("Talentos da rota NÃO achados na árvore: " .. (#faltam > 0 and table.concat(faltam, ", ") or "nenhum"))
            local todos = {}
            for _, no in ipairs(t.nos) do
                if no.rank == 0 and not no.chave then todos[#todos + 1] = tostring(no.nome or ("nó " .. tostring(no.no))) end
            end
            l("Outros nomes na árvore: " .. (#todos > 0 and table.concat(todos, ", ") or "nenhum"))
        else
            l("Talentos: leitura falhou")
        end

        local mg = e.magias
        if mg then
            l("Grimório: leitura confiável " .. simNao(mg.lido) .. ", fonte " .. tostring(e.livro and e.livro.fonte) .. ", itens " .. tostring(e.livro and e.livro.total) .. ", graus por ID funcionam " .. simNao(mg.idsAltos) .. ", graus por texto funcionam " .. simNao(mg.subtextos))
            local partes = {}
            for _, m in ipairs(D.magias) do
                local est = mg.porChave[m.chave]
                if est.conhecida then
                    partes[#partes + 1] = est.nome .. " g" .. est.grau .. (est.certo and "" or "?") .. " (id " .. est.porID .. ", livro " .. tostring(est.noLivro) .. ")"
                end
            end
            l("Magias conhecidas da lista: " .. (#partes > 0 and table.concat(partes, "; ") or "nenhuma"))
            local pend = Regras.Pendentes(e)
            l("No instrutor, novas: " .. (#pend.novas > 0 and table.concat(pend.novas, ", ") or "nenhuma"))
            l("No instrutor, graus: " .. (#pend.graus > 0 and table.concat(pend.graus, ", ") or "nenhum") .. "; graus incertos desde o nível: " .. tostring(pend.incertoNivel or "nenhum"))
            l("Portais pendentes: " .. (#pend.outras > 0 and table.concat(pend.outras, ", ") or "nenhum"))
        else
            l("Magias: leitura falhou")
        end
        l("Instrutor: última visita no nível " .. tostring(e.char.instrutorVisitaNivel or "nunca") .. ", tudo aprendido até o nível " .. tostring(e.char.instrutorOkNivel or "não sei"))

        local br = e.barra
        if br then
            local partes = {}
            for _, x in ipairs(br.antigos) do
                partes[#partes + 1] = x.nome .. " g" .. x.naBarra .. " no botão " .. x.espaco .. " (tem g" .. x.conhecido .. ")"
            end
            l("Barra: lida " .. simNao(br.lido) .. ", graus antigos: " .. (#partes > 0 and table.concat(partes, "; ") or "nenhum"))
        end

        local it = e.itens
        if it then
            local function nomes(lista)
                local t = {}
                for k, x in ipairs(lista) do if k <= 8 then t[#t + 1] = x.nome end end
                return #t > 0 and table.concat(t, ", ") or "nenhum"
            end
            l("Itens: espaços livres " .. it.livres .. "/" .. it.total .. "; equipar: " .. nomes(it.equipar) .. "; guardar para depois: " .. nomes(it.futuro) .. "; bolsas para equipar: " .. nomes(it.bolsas))
            l("Itens: vender (" .. ns.Itens.Moedas(it.valorVenda) .. "): " .. nomes(it.vender) .. "; leilão: " .. nomes(it.leilao) .. "; dica nos itens instalada " .. simNao(ns.Itens.dicaInstalada))
        end
        local b = e.bolsas
        if b then
            l("Bolsas: lidas " .. simNao(b.lido) .. " (" .. b.fonte .. "), água " .. b.agua .. ", comida " .. b.comida .. ", item de montaria " .. simNao(b.itemMontaria))
        end

        local p = e.profissoes
        if p then
            local partes = {}
            for chave, per in pairs(D.pericias) do
                partes[#partes + 1] = per.pt .. " " .. simNao(p.tem[chave])
            end
            table.sort(partes)
            local nomes = {}
            for nome in pairs(p.nomes) do nomes[#nomes + 1] = nome end
            table.sort(nomes)
            l("Profissões: lidas " .. simNao(p.lido) .. ", principais ocupadas " .. tostring(p.primarias or "não sei") .. ", " .. table.concat(partes, ", "))
            l("Perícias vistas: " .. (#nomes > 0 and table.concat(nomes, ", ") or "nenhuma") .. "; fontes: " .. (#p.fontes > 0 and table.concat(p.fontes, ", ") or "nenhuma"))
        end

        local m = e.montaria
        if m then
            l("Montaria: " .. simNao(m.tem) .. " (" .. m.motivo .. "; checagens: " .. (#m.checagens > 0 and table.concat(m.checagens, ", ") or "nenhuma") .. ")")
        end

        local okG, recs = pcall(Regras.Gerar, e)
        if okG then
            for i, rec in ipairs(recs) do
                if i > 6 then break end
                l("Recomendação " .. i .. " [" .. rec.chave .. ", " .. tostring(rec.prio) .. "]: " .. rec.texto)
            end
        else
            l("ERRO ao gerar recomendações: " .. tostring(recs))
        end
        local disp = {}
        for chave, nivel in pairs(e.char.dispensadas or {}) do disp[#disp + 1] = chave .. "@" .. tostring(nivel) end
        l("Dicas escondidas: " .. (#disp > 0 and table.concat(disp, ", ") or "nenhuma"))
    end

    local tem, falta = {}, {}
    for _, caminho in ipairs(FUNCOES) do
        if existe(caminho) then tem[#tem + 1] = caminho else falta[#falta + 1] = caminho end
    end
    l("Funções que EXISTEM: " .. table.concat(tem, ", "))
    l("Funções que NÃO existem: " .. (#falta > 0 and table.concat(falta, ", ") or "nenhuma"))

    local rec = {}
    for evento in pairs(recusados) do rec[#rec + 1] = evento end
    table.sort(rec)
    l("Eventos recusados pelo jogo: " .. (#rec > 0 and table.concat(rec, ", ") or "nenhum"))
    l("Último erro: " .. tostring(ns.ultimoErro or "nenhum"))
    l("Erros de leitura: " .. (#Det.erros > 0 and table.concat(Det.erros, " || ") or "nenhum"))
    return L
end

local function debug()
    local ok, linhas = pcall(montarDiagnostico)
    if not ok then
        dizer("O diagnóstico falhou: " .. tostring(linhas))
        return
    end
    for _, linha in ipairs(linhas) do dizer(linha) end
    local texto = table.concat(linhas, "\n")
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.ultimoDebug = texto
    if Janela.MostrarCopia(texto) then
        dizer("Abri uma janela com o diagnóstico. Aperte Ctrl+C para copiar e cole para quem está ajudando.")
    else
        dizer("O diagnóstico também foi salvo e fica no arquivo GuiaForever.lua da pasta SavedVariables depois de sair do jogo.")
    end
end

------------------------------------------------------------------------
-- Medicao das missoes (/guia medir; desligada para todos): o jogo da a posicao do objetivo?
-- Serve para decidir a luz de "quente e frio" (ideia do Pablo e do Davi). So anota no proprio computador:
-- missoes = em quantas leituras o jogo deu um ponto; avancos = onde a pessoa estava quando o objetivo andou,
-- e onde o jogo dizia que ele ficava LOGO ANTES (depois de andar, o ponto muda de lugar).
------------------------------------------------------------------------
do
    local M = { SEGUNDOS = 2, MAX = 300 }
    ns.Medir = M
    local antes, ponto = {}, {}   -- por missao: o que cada objetivo marcava, e a ultima leitura da posicao
    local rodando = false
    local function limpo(v)       -- valor que o jogo esconde dos addons em certos momentos nao serve
        if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
        return v
    end
    local function num(f, ...)
        if type(f) ~= "function" then return nil end
        local ok, a, b, c, d = pcall(f, ...)
        if not ok then return nil end
        return limpo(a), limpo(b), limpo(c), limpo(d)
    end
    local function inteiro(v) return type(v) == "number" and math.floor(v + 0.5) or nil end
    function M.Ligada() return MagoGuiaDB and type(MagoGuiaDB.medida) == "table" and MagoGuiaDB.medida.ligada == true end

    -- Onde o jogador esta (jardas) e, por missao, o ponto que o jogo mostra no mapa e a distancia que ele informa.
    local function ler(ids)
        local x, y, _, cont = num(UnitPosition, "player")
        local mapa = num(C_Map and C_Map.GetBestMapForUnit, "player")
        local noMapa = {}
        local lista = mapa and num(C_QuestLog.GetQuestsOnMap, mapa)
        for _, p in ipairs(type(lista) == "table" and lista or {}) do
            local id, px, py = limpo(p.questID), limpo(p.x), limpo(p.y)
            if id and px and py then noMapa[id] = { px, py, limpo(p.inProgress) } end
        end
        local t = {}
        for id in pairs(ids) do
            local r = { x = inteiro(x), y = inteiro(y), cont = cont, mapa = mapa }
            local p = noMapa[id]
            if p then
                r.px, r.py, r.andamento = p[1], p[2], p[3]
                local c2, pos = num(C_Map.GetWorldPosFromMapPos, mapa, CreateVector2D and CreateVector2D(p[1], p[2]))
                if pos and x and c2 == cont and limpo(pos.x) and limpo(pos.y) then
                    r.longe = inteiro(math.sqrt((pos.x - x) ^ 2 + (pos.y - y) ^ 2))
                end
            end
            local d2 = num(C_QuestLog.GetDistanceSqToQuest, id)
            if type(d2) == "number" and d2 >= 0 then r.jogo = inteiro(math.sqrt(d2)) end
            t[id] = r
        end
        return t
    end

    function M.Olhar()
        if not M.Ligada() or not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return end
        local db = MagoGuiaDB.medida
        db.missoes, db.avancos = db.missoes or {}, db.avancos or {}
        local ids, n = {}, num(C_QuestLog.GetNumQuestLogEntries)
        for k = 1, tonumber(n) or 0 do
            local q = num(C_QuestLog.GetInfo, k)
            if type(q) == "table" and not q.isHeader and q.questID then ids[q.questID] = q.title or "?" end
        end
        local agora = ler(ids)
        for id, nome in pairs(ids) do
            local r = agora[id]
            local m = db.missoes[id] or { nome = nome, leituras = 0, comPonto = 0, comDistancia = 0 }
            db.missoes[id] = m
            m.leituras = m.leituras + 1
            if r.px then m.comPonto = m.comPonto + 1 end
            if r.jogo then m.comDistancia = m.comDistancia + 1 end
            local objs = num(C_QuestLog.GetQuestObjectives, id)
            local era, novo = antes[id], {}
            for i, o in ipairs(type(objs) == "table" and objs or {}) do
                local feito = tonumber(limpo(o.numFulfilled)) or (limpo(o.finished) and 1 or 0)
                novo[i] = feito
                if era and era[i] and feito > era[i] and #db.avancos < M.MAX then
                    db.avancos[#db.avancos + 1] = { t = num(GetServerTime), missao = id, nome = nome, objetivo = limpo(o.text), tipo = limpo(o.type),
                        dentro = num(IsIndoors) and true or nil, antes = ponto[id], depois = r }
                end
            end
            antes[id] = novo
            ponto[id] = r
        end
        for id in pairs(antes) do if not ids[id] then antes[id], ponto[id] = nil, nil end end
    end

    function M.Rodar()
        if rodando or not C_Timer or not M.Ligada() then return end
        rodando = true
        local function passo()
            if not M.Ligada() then rodando = false return end
            local ok, erro = pcall(M.Olhar)
            if not ok then MagoGuiaDB.medida.erro = tostring(erro) end
            C_Timer.After(M.SEGUNDOS, passo)
        end
        passo()
    end

    function M.Alternar()
        MagoGuiaDB = MagoGuiaDB or {}
        local db = type(MagoGuiaDB.medida) == "table" and MagoGuiaDB.medida or {}
        MagoGuiaDB.medida = db
        db.ligada = not db.ligada
        if db.ligada then
            antes, ponto = {}, {}
            M.Rodar()
            dizer("Medição das missões ligada. Jogue normalmente: eu anoto sozinho, só neste computador. Para desligar: /guia medir")
        else
            dizer("Medição das missões desligada. Já anotei " .. #(db.avancos or {}) .. " avanços de missão.")
        end
    end

    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
    ev:SetScript("OnEvent", function() M.Rodar() end)
end

------------------------------------------------------------------------
-- Comandos
------------------------------------------------------------------------
local function ajuda()
    dizer("Comandos:")
    dizer("/guia  mostra ou esconde a caixa")
    dizer("/guia opcoes  escolhe o que o Guia faz (ou clique na engrenagem da caixa)")
    dizer("/guia recordes  mostra seus materiais em alta no Leilão")
    dizer("/guia mercado  abre o Mercado: onde vender, o que fabricar e o que guardar")
    dizer("/guia acoes  abre ou fecha o Mercado de Ações, com os últimos avisos de preço")
    dizer("/guia precos  pesquisa o preço de qualquer item do Leilão (também na moeda da janela do Guia)")
    dizer("/guia revenda  mostra o que comprar no comerciante para vender no Leilão (também no pergaminho)")
    dizer("/guia receitas  mostra as receitas que você ainda não tem, com o nível de cada uma")
    dizer("/guia fiscal  mostra se as vendas no NPC compensaram, comparando com o Leilão")
    dizer("/guia bolsa  mostra o que vale menos na bolsa, para apagar com um clique")
    dizer("/guia habilidades  as habilidades da sua classe, com nível e custo")
    dizer("/guia compras  lista do que comprar no Leilão para subir as profissões")
    dizer("/guia equipamento  onde pegar um item melhor para cada espaço do corpo")
    dizer("/guia masmorras  entrada, chefes, saque e missões de cada masmorra")
    dizer("/guia cinzas  mostra as missões cinzas, para abandonar com um clique")
    dizer("/guia aviso  repete o aviso de item melhor que está na sua bolsa")
    dizer("/guia canal  mostra se os preços estão chegando dos outros jogadores com o Guia")
    dizer("/guia debug  mostra tudo o que foi detectado, para copiar")
    dizer("/guia reset  devolve as janelas ao lugar e traz de volta as dicas escondidas")
end

SLASH_MAGOGUIA1 = "/guia"
SLASH_MAGOGUIA2 = "/guiaforever"
SLASH_MAGOGUIA3 = "/mago"  -- comando antigo, continua funcionando
SlashCmdList["MAGOGUIA"] = function(msg)
    msg = string.lower(tostring(msg or ""))
    msg = string.gsub(msg, "^%s+", "")
    msg = string.gsub(msg, "%s+$", "")
    if msg == "opcoes" or msg == "opções" or msg == "config" or msg == "o" then
        if ns.Opcoes then ns.Opcoes.Alternar() end
        return
    end
    if msg == "leilao" or msg == "leilão" or msg == "mercado" or msg == "m" then
        if not ns.Ligado("mercado") then
            dizer("O Mercado está desligado. Ligue em /guia opcoes.")
        elseif ns.Leilao then
            ns.Leilao.Alternar()
        end
        return
    end
    if msg == "precos" or msg == "preços" or msg == "preco" or msg == "preço" or msg == "lupa" then
        if ns.Recordes and ns.Recordes.AbrirPrecos then ns.Recordes.AbrirPrecos("pesquisa") end
        return
    end
    if msg == "bolsa" or msg == "bolsa cheia" then
        if ns.Facil then ns.Facil.AlternarBolsa() end
        return
    end
    if msg == "habilidades" or msg == "magias" or msg == "grimorio" or msg == "grimório" then
        if ns.Facil then ns.Facil.AlternarGrimorio() end
        return
    end
    if msg == "equipamento" or msg == "equip" or msg == "itens" then
        if ns.Masmorras then ns.Masmorras.AlternarEquip() end
        return
    end
    if msg == "missoes" or msg == "missões" then
        if ns.Facil and ns.Facil.AlternarMissoes then ns.Facil.AlternarMissoes() end
        return
    end
    if msg == "masmorras" or msg == "masmorra" or msg == "diario" or msg == "diário" then
        if ns.Masmorras then ns.Masmorras.AlternarMasmorras() end
        return
    end
    -- Toca o som de venda do Leilao para ouvir como e (Pablo, 20/12).
    do
        local n = msg:match("^som ?venda%s*(%d*)$")
        if n then
            if ns.Horas and ns.Horas.EscolherSom then ns.Horas.EscolherSom(n ~= "" and n or nil) end
            return
        end
    end
    if msg == "compras" or msg == "lista" then
        if ns.Facil then ns.Facil.AlternarCompras() end
        return
    end
    if msg == "cinzas" or msg == "cinza" then
        if ns.Facil then ns.Facil.AlternarCinzas() end
        return
    end
    if msg == "alta" or msg == "em alta" then
        if ns.Visual and ns.Visual.Alternar then ns.Visual.Alternar("alta") end
        return
    end
    if msg == "exemplo" or msg == "visual" then
        if ns.Visual and ns.Visual.AlternarExemplo then ns.Visual.AlternarExemplo() end
        return
    end
    if msg == "revenda" or msg == "revender" then
        if ns.Visual and ns.Visual.Abrir then ns.Visual.Abrir("revenda")
        elseif ns.Recordes and ns.Recordes.AbrirPrecos then ns.Recordes.AbrirPrecos("revenda") end
        return
    end
    if msg == "receitas" then
        if ns.Recordes and ns.Recordes.AbrirPrecos then ns.Recordes.AbrirPrecos("receitas") end
        return
    end
    if msg == "acoes" or msg == "ações" or msg == "acao" or msg == "ação" then
        if ns.Visual and ns.Visual.Alternar then ns.Visual.Alternar("acoes")
        elseif ns.Recordes and ns.Recordes.AlternarAcao then ns.Recordes.AlternarAcao() end
        return
    end
    if msg == "recordes" or msg == "recorde" then
        if ns.Recordes then ns.Recordes.Mostrar(true) end
        return
    end
    if msg == "debug" then
        debug()
        return
    end
    -- Repete o aviso dos itens melhores que estao na bolsa agora.
    if msg == "aviso" then
        local ok, quantos = pcall(ns.Itens.RepetirAviso)
        if not ok then ns.ultimoErro = tostring(quantos)
        elseif quantos == 0 then dizer("Nada na sua bolsa é melhor do que o que você usa.") end
        return
    end
    if msg == "medir" then ns.Medir.Alternar() return end
    if msg == "grifos" then      -- conferencia dos grifos no mapa (Lara, 18/12)
        local okN, total = pcall(function() return NumTaxiNodes and NumTaxiNodes() or 0 end)
        if okN and total and total > 0 then
            print("|cff33ff66Guia:|r mapa de voo aberto, " .. total .. " pontos:")
            for i = 1, total do local _, nome = pcall(TaxiNodeName, i); local _, tipo = pcall(TaxiNodeGetType, i); print("  " .. tostring(nome) .. " | tipo " .. tostring(tipo)) end
            if C_TaxiMap and C_TaxiMap.GetAllTaxiNodes then
                local ok, nos = pcall(C_TaxiMap.GetAllTaxiNodes, GetTaxiMapID and GetTaxiMapID() or nil)
                if ok and type(nos) == "table" then for _, n in ipairs(nos) do print("  novo: " .. tostring(n.name) .. " | estado " .. tostring(n.state)) end else print("  novo: erro " .. tostring(nos)) end
            end
            return
        end
        local m = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        if not (m and C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) then print("|cff33ff66Guia:|r este jogo não informa grifos no mapa (mapa " .. tostring(m) .. ").") return end
        local ok, nos = pcall(C_TaxiMap.GetTaxiNodesForMap, m)
        if not ok or type(nos) ~= "table" then print("|cff33ff66Guia:|r erro ao ler os grifos: " .. tostring(nos)) return end
        print("|cff33ff66Guia:|r mapa " .. m .. ", " .. #nos .. " grifos:")
        for _, n in ipairs(nos) do local k = MagoGuiaCharDB and MagoGuiaCharDB.grifos; local tem = k and (k[n.nodeID] or (k.nomes and k.nomes[n.name])); local p = n.position; print("  " .. tostring(n.name) .. " | facção " .. tostring(n.faction) .. " | lugar " .. (p and p.x and string.format("%.2f %.2f", p.x, p.y) or "?") .. " | já tem: " .. ((k and k.visto) and (tem and "sim" or "não") or ("abra um mestre de voo (anotou " .. tostring(k and k.ultima) .. ")"))) end
        return
    end
    if msg == "canal" then
        local L, s = ns.Leilao, ns.Leilao and ns.Leilao.statusCanal
        if not s then return end
        if not ns.Ligado("precos_todos") then dizer("A troca de preços com todos está desligada nas opções.") return end
        local ok = L.EntrarCanal()
        if ok then L.PedirPrecos() end
        local function mostrar()
            local nomes = {}
            for n in pairs(s.ouvidos) do nomes[#nomes + 1] = n end
            table.sort(nomes)
            local estado = not ok and "não conectado"
                or (s.eco and "funcionando (sua mensagem passou pelo canal)" or "conectado, testando (espere uns segundos e repita)")
            dizer("Canal de preços: " .. estado
                .. ". Jogadores do Guia ouvidos: " .. (#nomes > 0 and table.concat(nomes, ", ") or "nenhum ainda (quem tem o Guia 1.9.9 ou mais novo responde)")
                .. ". Preços recebidos: " .. s.recebidos .. ".")
        end
        if C_Timer then C_Timer.After(2, mostrar) else mostrar() end
        return
    end
    if msg == "fiscal" then
        if not ns.Ligado("fiscal") then dizer("O fiscal das vendas está desligado nas opções.") return end
        if ns.Itens and ns.Itens.RelatorioFiscal then
            if ns.Visual and ns.Visual.AlternarFiscal and pcall(ns.Visual.AlternarFiscal) then return end
            local ok, linhas = pcall(ns.Itens.RelatorioFiscal)      -- sem a janela, sai no chat
            if ok and linhas then for _, l in ipairs(linhas) do dizer(l) end end
        end
        return
    end
    if msg == "ajuda" or msg == "help" or msg == "?" then
        ajuda()
        return
    end
    if (msg == "" or msg == "reset") and not ns.Ligado("guia") then
        dizer("O guia da classe está desligado. Ligue nas opções, que abri agora.")
        if ns.Opcoes then ns.Opcoes.Abrir() end
        return
    end
    if not ativo and ns.guiaGeral then
        if msg == "" then
            if Janela.Alternar() then
                ns.GuiaClasse.Pedir(0.05)
                dizer("Caixa aberta. Digite /guia de novo para minimizar.")
            else
                dizer("Caixa minimizada. Clique no botãozinho ou digite /guia para abrir.")
            end
        elseif msg == "reset" then
            MagoGuiaCharDB = MagoGuiaCharDB or {}
            MagoGuiaCharDB.dispensadas, MagoGuiaCharDB.naoQuero = {}, nil
            if ns.Itens and ns.Itens.Vigiar then pcall(ns.Itens.Vigiar) end
            Janela.Resetar()
            dizer("Caixa de volta ao lugar padrão e dicas restauradas.")
            ns.GuiaClasse.Pedir(0.05)
        else
            ajuda()
        end
        return
    end
    if not ativo then
        if ns.Opcoes and ns.Opcoes.PrecisaRecarregar() then
            dizer("Digite /reload para a caixinha aparecer.")
        else
            dizer("O Guia está desligado. Ligue em /guia opcoes.")
        end
        return
    end
    if msg == "" then
        if Janela.Alternar() then
            dizer("Caixa aberta. Digite /guia de novo para minimizar.")
            pedir("tudo", 0.05)
        else
            dizer("Caixa minimizada. Clique no botãozinho ou digite /guia para abrir.")
        end
    elseif msg == "reset" then
        MagoGuiaCharDB = MagoGuiaCharDB or {}
        MagoGuiaCharDB.dispensadas, MagoGuiaCharDB.naoQuero = {}, nil
        if ns.Itens and ns.Itens.Vigiar then pcall(ns.Itens.Vigiar) end
        MagoGuiaCharDB.instrutorOkNivel = nil
        Janela.Resetar()
        pedir("tudo", 0.05)
        dizer("Caixa de volta ao lugar padrão e dicas restauradas.")
    else
        ajuda()
    end
end
