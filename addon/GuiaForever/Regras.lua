-- Guia Forever: regras. Recebe o estado lido e devolve a lista de recomendacoes, a mais importante primeiro.
-- Nenhum texto daqui usa travessao nem termos em ingles.
local ADDON, ns = ...
local D = ns.D

local R = {}
ns.Regras = R

local function plural(n, um, varios)
    if n == 1 then return um end
    return varios
end

-- Junta ate "limite" nomes: "A, B e C" ou "A, B, C e mais 2".
local function juntar(lista, limite)
    local n = #lista
    if n == 0 then return "" end
    if n == 1 then return lista[1] end
    if n <= limite then
        return table.concat(lista, ", ", 1, n - 1) .. " e " .. lista[n]
    end
    return table.concat(lista, ", ", 1, limite) .. " e mais " .. (n - limite)
end

------------------------------------------------------------------------
-- Proximo talento da rota
------------------------------------------------------------------------
-- Devolve { pt = nome, rank = pontos atuais, max = maximo } ou nil.
function R.ProximoTalento(e)
    local t = e.talentos
    local seq = D.sequencia
    if not t then return nil end

    local function nomeDe(chave, no)
        if no and no.nome then return no.nome end
        return D.talentos[chave].pt
    end

    if t.lido then
        -- Duas passadas: primeiro so o que o jogo diz que pode comprar; depois qualquer um abaixo do alvo.
        for passada = 1, 2 do
            local alvo = {}
            for i, chave in ipairs(seq) do
                alvo[chave] = (alvo[chave] or 0) + 1
                local no = t.porChave[chave]
                if no then
                    local meta = alvo[chave]
                    if meta > no.max then meta = no.max end
                    if no.rank < meta and (passada == 2 or no.pode ~= false) then
                        return { pt = nomeDe(chave, no), rank = no.rank, max = no.max, chave = chave }
                    end
                elseif i > t.gastos then
                    -- Talento da rota que nao achei na arvore: recomenda pela posicao.
                    return { pt = nomeDe(chave), chave = chave, semArvore = true }
                end
            end
        end
        return nil
    end

    -- Sem arvore: posicao = pontos ja gastos + 1.
    local livres = t.livres or 0
    local gastos = e.nivel - (D.primeiroNivelTalento - 1) - livres
    if gastos < 0 then gastos = 0 end
    local chave = seq[gastos + 1]
    if chave then return { pt = nomeDe(chave), chave = chave, semArvore = true } end
    return nil
end

------------------------------------------------------------------------
-- Magias pendentes no instrutor
------------------------------------------------------------------------
-- Devolve novas (nomes), graus (nomes com grau), incertas (nivel mais alto sem confirmacao), outras (portais).
function R.Pendentes(e)
    local res = { novas = {}, graus = {}, outras = {}, incertoNivel = nil, custo = 0 }
    local custo = D.custo or {}
    local mg = e.magias
    if not mg or not mg.lido then return res end
    local okAte = e.char.instrutorOkNivel or 0
    for _, m in ipairs(D.magias) do
        local est = mg.porChave[m.chave]
        if est then
            if not est.conhecida then
                local nivelBase = m.graus[1].nivel
                if not m.talento and nivelBase <= e.nivel then
                    if m.outro then
                        res.outras[#res.outras + 1] = est.nome
                    elseif nivelBase > okAte then
                        res.novas[#res.novas + 1] = est.nome
                        res.custo = res.custo + (custo[m.graus[1].id] or 0)
                    end
                end
            elseif not m.outro then
                -- Maior grau que o nivel ja permite.
                local alvo = 0
                for i, grau in ipairs(m.graus) do
                    if grau.nivel <= e.nivel then alvo = i end
                end
                if alvo > est.grau then
                    local nivelAlvo = m.graus[alvo].nivel
                    if nivelAlvo > okAte then
                        if est.certo then
                            res.graus[#res.graus + 1] = est.nome .. " (grau " .. alvo .. ")"
                            for g = est.grau + 1, alvo do
                                local id = m.graus[g].id
                                res.custo = res.custo + ((id and custo[id]) or 0)
                            end
                        elseif not res.incertoNivel or nivelAlvo > res.incertoNivel then
                            res.incertoNivel = nivelAlvo
                        end
                    end
                end
            end
        end
    end
    return res
end

-- Proximo nivel (acima do atual) em que o instrutor de Mago tem algo.
function R.ProximoNivelInstrutor(nivel)
    local melhor
    for _, m in ipairs(D.magias) do
        if not m.outro then
            for i, grau in ipairs(m.graus) do
                local daTalento = (m.talento and i == 1)
                if not daTalento and grau.nivel > nivel and (not melhor or grau.nivel < melhor) then
                    melhor = grau.nivel
                end
            end
        end
    end
    return melhor
end

------------------------------------------------------------------------
-- Gerador principal
------------------------------------------------------------------------
function R.Gerar(e)
    local lista = {}
    local function add(chave, prio, texto, fixa, icone, curto)
        if ns.Opcoes and not ns.Opcoes.RecPermitida(chave) then return end
        lista[#lista + 1] = { chave = chave, prio = prio, texto = texto, fixa = fixa, icone = icone, curto = curto }
    end
    -- Icone da magia pelo grau 1 da tabela (o jogo devolve a textura pelo ID).
    local function iconeDe(chave)
        local m = D.magiaPorChave[chave]
        return m and m.graus[1].id and { magia = m.graus[1].id } or nil
    end

    local nivel = e.nivel
    local mg = e.magias
    local function conhece(chave)
        local est = mg and mg.porChave[chave]
        return est and est.conhecida or false
    end
    local function nomeDe(chave)
        local est = mg and mg.porChave[chave]
        if est then return est.nome end
        return D.magiaPorChave[chave].pt
    end

    if e.morto then
        return { { chave = "morto", prio = 110, texto = "Você morreu. Volte ao seu corpo e depois beba água antes de lutar.", fixa = true } }
    end

    local bolsas = e.bolsas
    local temAgua = bolsas and bolsas.lido and bolsas.agua > 0

    -- Mana baixa (so fora de combate; a atualizacao nem roda em combate).
    if e.mana and e.mana < D.manaBaixa then
        local pct = math.floor(e.mana * 100 + 0.5)
        if temAgua or not conhece("agua") then
            add("mana", 100, "Mana baixa (" .. pct .. "%). Sente e beba água antes de puxar mais inimigos.", true)
        else
            add("mana", 100, "Mana baixa (" .. pct .. "%). Use " .. nomeDe("agua") .. " e beba.", true)
        end
    end

    -- Protecoes.
    if e.auras then
        if e.auras.armadura == false then
            local qual
            if conhece("armgelo") then qual = "armgelo" elseif conhece("armgelida") then qual = "armgelida" end
            if qual then
                add("armadura", 95, "Ative " .. nomeDe(qual) .. ". Dura 30 minutos, mantenha sempre ligada.", true, iconeDe(qual))
            end
        end
        if e.auras.intelecto == false and conhece("intelecto") then
            add("intelecto", 90, "Ative " .. nomeDe("intelecto") .. " em você e nos seus amigos.", true, iconeDe("intelecto"))
        end
    end

    -- Talentos.
    local t = e.talentos
    local estilo, nomeEstilo = "padrao", "Gelo"
    if ns.EstiloAtual then estilo, nomeEstilo = ns.EstiloAtual("MAGE") end
    if t and t.livres and t.livres > 0 and nivel >= D.primeiroNivelTalento and estilo ~= "padrao" then
        -- Mago que escolheu outro estilo: segue o caminho desse estilo.
        local nome, rank, max
        if ns.GuiaClasse and ns.GuiaClasse.ProximoTalento then nome, rank, max = ns.GuiaClasse.ProximoTalento() end
        local mais = t.livres > 1 and (" Você tem " .. t.livres .. " pontos livres.") or ""
        if nome then
            add("talento", 85, "Coloque o ponto de talento em " .. nome .. (max and max > 1 and (" (fica " .. rank .. "/" .. max .. ")") or "")
                .. ". Aperte N para abrir os talentos." .. mais)
        else
            add("talento", 85, "Você tem ponto de talento livre. Aperte N e coloque no ramo " .. (nomeEstilo or "") .. ".")
        end
    elseif t and t.livres and t.livres > 0 and nivel >= D.primeiroNivelTalento then
        local prox = R.ProximoTalento(e)
        if prox then
            local conta = ""
            if prox.rank and prox.max then conta = " (fica " .. (prox.rank + 1) .. "/" .. prox.max .. ")" end
            local no = t.porChave and t.porChave[prox.chave]
            local mais = t.livres > 1 and (" Você tem " .. t.livres .. " pontos livres.") or ""
            add("talento", 85, "Coloque o ponto de talento em " .. prox.pt .. conta .. ". Aperte N para abrir os talentos." .. mais, nil,
                no and no.magiaID and { magia = no.magiaID } or nil)
        else
            add("talento", 85, "Você tem ponto de talento livre. Aperte N e coloque no ramo Gélido.")
        end
    end

    -- Instrutor (com o custo e o aviso de dinheiro curto).
    local pend = R.Pendentes(e)
    local Din = ns.Dinheiro
    local function custoTexto(c)
        if not c or c <= 0 or not Din then return "" end
        local t = " Custa " .. Din.Moedas(c) .. "."
        if e.cobre and e.cobre < c then
            t = t .. " Você tem " .. Din.Moedas(e.cobre) .. ": venda seus itens no NPC antes."
        end
        return t
    end
    if #pend.novas > 0 then
        local texto = "Vá ao instrutor de Mago. " .. plural(#pend.novas, "Magia nova: ", "Magias novas: ") .. juntar(pend.novas, 3) .. "."
        if #pend.graus > 0 then
            texto = texto .. " Há também " .. #pend.graus .. " " .. plural(#pend.graus, "grau novo", "graus novos") .. "."
        end
        add("instrutor_novas", 80, texto .. custoTexto(pend.custo))
    elseif #pend.graus > 0 then
        add("instrutor_graus", 70, "Vá ao instrutor de Mago. " .. plural(#pend.graus, "Grau novo: ", "Graus novos: ") .. juntar(pend.graus, 3) .. "." .. custoTexto(pend.custo) .. " Depois arraste o grau novo para a barra.")
    elseif pend.incertoNivel and (e.char.instrutorVisitaNivel or 0) < pend.incertoNivel then
        add("instrutor_passar", 55, "Passe no instrutor de Mago e aprenda tudo o que estiver disponível. Há graus novos desde o nível " .. pend.incertoNivel .. ".")
    end
    if #pend.outras > 0 then
        add("portais", 50, "Aprenda " .. juntar(pend.outras, 2) .. " com o instrutor de portais, perto do instrutor de Mago em Ventobravo.")
    end

    -- Barra com grau antigo.
    if e.barra and #e.barra.antigos > 0 then
        local a = e.barra.antigos[1]
        local texto = "Sua barra usa " .. a.nome .. " grau " .. a.naBarra .. ", mas você já tem o grau " .. a.conhecido .. ". Abra o grimório (tecla P) e arraste o grau novo para a barra."
        if #e.barra.antigos > 1 then
            texto = texto .. " Há mais " .. (#e.barra.antigos - 1) .. " assim."
        end
        add("barra", 72, texto)
    end

    -- Magia de luta que ja sabe, mas nao esta na barra (ex.: Nova Congelante aprendida e esquecida no grimorio).
    if e.barra and e.barra.faltam and #e.barra.faltam > 0 then
        local f = e.barra.faltam[1]
        local texto = "Você já sabe " .. f.nome .. ", mas ela não está na sua barra. Abra o grimório (tecla P) e arraste " .. f.nome .. " para a barra."
        if #e.barra.faltam > 1 then
            texto = texto .. " Também fora da barra: " .. juntar((function() local t = {} for k = 2, #e.barra.faltam do t[#t + 1] = e.barra.faltam[k].nome end return t end)(), 3) .. "."
        end
        add("barra_falta", 71, texto)
    end

    -- Montaria e ouro.
    local mont = e.montaria
    local temMontaria = mont and mont.tem
    if temMontaria ~= true and e.ouro then
        local falta = D.ouroMontaria - e.ouro
        if nivel >= D.nivelMontaria then
            if falta <= 0 then
                add("montaria", temMontaria == false and 78 or 46, "Você já pode ter montaria. Vá ao instrutor de montaria e compre a sua (cerca de " .. D.ouroMontaria .. " de ouro).")
            else
                add("montaria", 45, "Montaria: faltam " .. falta .. " de ouro (você tem " .. e.ouro .. "). Venda no leilão o que não usa e não gaste com equipamento.")
            end
        elseif nivel >= D.nivelAvisoMontaria then
            if falta > 0 then
                add("meta_montaria", 20, "Meta da montaria no nível " .. D.nivelMontaria .. ": faltam " .. falta .. " de ouro (você tem " .. e.ouro .. ").")
            else
                add("meta_montaria", 20, "Ouro da montaria garantido (" .. D.ouroMontaria .. "). Guarde até o nível " .. D.nivelMontaria .. ".")
            end
        end
    end

    -- Varinha.
    if e.varinha and e.varinha.tem == false and nivel >= D.nivelVarinha then
        local prio = (nivel >= D.nivelVarinhaForte) and 65 or 40
        add("varinha", prio, "Você está sem varinha. Quem tem Encantamento cria a Varinha Mágica Inferior: faça a sua ou peça a um amigo. Ela atira sem gastar mana (tecla R).")
    end

    -- Agua e comida conjuradas.
    if bolsas and bolsas.lido then
        if conhece("agua") and bolsas.agua < D.minimoConjurado then
            add("agua", 60, "Pouca água na bolsa (" .. bolsas.agua .. "). Use " .. nomeDe("agua") .. " algumas vezes e dê um pouco aos amigos.")
        end
        if conhece("comida") and bolsas.comida < D.minimoConjurado then
            add("comida", 52, "Pouca comida na bolsa (" .. bolsas.comida .. "). Use " .. nomeDe("comida") .. " algumas vezes.")
        end
    end

    -- Profissoes.
    local p = e.profissoes
    if p and p.lido and nivel >= D.nivelProfissoes then
        local vaga = (p.primarias == nil) or (p.primarias < 2)
        if p.tem.alfaiataria == false and vaga then
            add("alfaiataria", 42, "Aprenda Alfaiataria com o instrutor de profissão na cidade. Você costura suas próprias roupas e bolsas com o tecido que cai dos inimigos.")
        end
        if p.tem.encantamento == false and vaga then
            add("encantamento", 41, "Aprenda Encantamento com o instrutor de profissão na cidade. Desencante os itens verdes que não usa e crie sua própria varinha.")
        end
        if p.tem.socorros == false then
            add("socorros", 35, "Aprenda Primeiros Socorros na cidade. As ataduras curam você usando o tecido que sobra.")
        end
        if p.tem.culinaria == false then
            add("culinaria", 30, "Aprenda Culinária na cidade quando passar por lá. É barato e rende comida com bônus.")
        end
    end

    -- Itens: equipar, bolsas, vender.
    local it = e.itens
    if it then
        if #it.equipar > 0 then
            local x = it.equipar[1]
            local texto = "Equipe " .. x.nome .. ((x.texto and x.texto ~= "") and (" (" .. x.texto .. ")") or "") .. ": é melhor que o seu. Clique com o botão direito nele na bolsa."
            if #it.equipar > 1 then texto = texto .. " Há mais " .. (#it.equipar - 1) .. " para equipar." end
            add("equipar", 88, texto, true, x.textura)
        end
        if #it.bolsas > 0 then
            add("bolsa", 87, "Equipe a bolsa " .. it.bolsas[1].nome .. ": clique com o botão direito nela. Mais espaço para itens.", true, it.bolsas[1].textura)
        end
        local nv, valorNPC = #it.vender, it.valorVenda
        if ns.Itens.ResumoVenda then nv, valorNPC = ns.Itens.ResumoVenda(it) end
        if nv > 0 then
            local qtos = nv .. (nv == 1 and " item" or " itens")
            if e.comerciante then
                add("vender", 99, "NPC aberto: clique nas moedas douradas do Guia, embaixo na janela dele (" .. qtos .. ", " .. ns.Itens.Moedas(valorNPC) .. ").", true)
            elseif it.livres <= 3 then
                add("vender", 76, "Bolsas quase cheias (" .. it.livres .. " espaços). Vá a um NPC e venda " .. qtos .. " com as moedas douradas do Guia.")
            else
                add("vender", 25, "No próximo NPC, venda " .. qtos .. " (" .. ns.Itens.Moedas(valorNPC) .. "). Passe o mouse num item para ver o que fazer com ele.")
            end
        end
        local function nomesDe(lista) local t = {} for _, x in ipairs(lista) do t[#t + 1] = x.nome end return t end
        if #it.leilao > 0 then
            if e.leilaoAberto then
                add("leilao", 98, "Leilão aberto: anuncie " .. juntar(nomesDe(it.leilao), 3) .. ". Clique nos itens do Mercado, ao lado, para anunciar.", true)
            else
                add("leilao", 28, "Rende mais no Leilão: " .. juntar(nomesDe(it.leilao), 3) .. ". Leve quando passar em Ventobravo. Detalhes: /guia mercado.")
            end
        end
        if #it.desencantar > 0 then
            add("desencantar", 32, "Desencante " .. juntar(nomesDe(it.desencantar), 3) .. ": rende mais que vender.")
        end
    end
    if ns.Dinheiro then pcall(ns.Dinheiro.Recomendacoes, e, add) end

    -- Ordena e remove as dispensadas.
    table.sort(lista, function(a, b)
        if a.prio ~= b.prio then return a.prio > b.prio end
        return a.chave < b.chave
    end)
    local dispensadas = e.char.dispensadas or {}
    local final = {}
    for _, rec in ipairs(lista) do
        if rec.fixa or dispensadas[rec.chave] ~= nivel then
            final[#final + 1] = rec
        end
    end
    if #final > 0 then return final end

    -- Nada pendente: uma linha so, sem dica que nao seja acao.
    local prox = R.ProximoNivelInstrutor(nivel)
    local texto = "Nada pendente. Siga nas missões."
    if prox then texto = texto .. " Próximo instrutor: nível " .. prox .. "." end
    final[1] = { chave = "tudo_ok", prio = 1, texto = texto, fixa = true, ocioso = true }
    return final
end
