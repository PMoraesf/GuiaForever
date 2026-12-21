-- Guia Forever: regras. Recebe o estado lido e devolve a lista de recomendacoes, a mais importante primeiro.
-- Nenhum texto daqui usa travessao nem termos em ingles.
-- Cada texto tem duas partes: "O que fazer\nPor que, ou como". A primeira sai em letra grande e sem ponto no fim.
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
                    if m.outro and UnitFactionGroup and UnitFactionGroup("player") == "Horde" then      -- so ha os portais da Alianca na lista
                    elseif m.outro then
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

-- Para que serve cada magia da rota, quando ela ficou fora da barra.
local SERVE = {
    seta = "Ela machuca e deixa o inimigo lento.",
    impacto = "Ela acerta na hora, ótima para terminar a luta.",
    polimorfia = "Ela tira um inimigo da luta enquanto você cuida do outro.",
    nova = "Ela prende os inimigos em volta e dá tempo de você se afastar.",
    nevasca = "Ela acerta vários inimigos de uma vez.",
    lampejo = "Ela leva você para a frente num piscar de olhos.",
    evocacao = "Ela enche boa parte da sua mana.",
    escudo = "Com ela, o dano sai da sua mana e não da sua vida.",
    contra = "Ela interrompe a magia do inimigo.",
    cone = "Ela acerta quem está na sua frente e deixa todos lentos.",
    lanca = "Ela sai na hora e machuca mais quem está congelado.",
    barreira = "Ela segura parte do dano no seu lugar.",
}

------------------------------------------------------------------------
-- Gerador principal
------------------------------------------------------------------------
function R.Gerar(e)
    local lista = {}
    local function add(chave, prio, texto, fixa, icone, curto)
        if ns.Opcoes and not ns.Opcoes.RecPermitida(chave) then return end
        lista[#lista + 1] = { chave = chave, prio = prio, texto = texto, fixa = fixa, icone = icone, curto = curto }
        return lista[#lista]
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
        return { { chave = "morto", prio = 110, texto = "Volte para o seu corpo\nQuando reviver, beba água antes de lutar de novo.", fixa = true } }
    end

    local bolsas = e.bolsas
    local temAgua = bolsas and bolsas.lido and bolsas.agua > 0

    -- Mana baixa (so fora de combate; a atualizacao nem roda em combate).
    if e.mana and e.mana < D.manaBaixa then
        local pct = math.floor(e.mana * 100 + 0.5)
        if temAgua or not conhece("agua") then
            add("mana", 100, "Beba água antes da próxima luta\nVocê está com " .. pct .. "% da mana.", true)
        else
            add("mana", 100, "Beba água antes da próxima luta\nVocê está com " .. pct .. "% da mana e sem água. Use " .. nomeDe("agua") .. " para criar.", true)
        end
    end

    -- Protecoes.
    if e.auras then
        if e.auras.armadura == false then
            local qual
            if conhece("armgelo") then qual = "armgelo" elseif conhece("armgelida") then qual = "armgelida" end
            if qual then
                add("armadura", 95, "Use " .. nomeDe(qual) .. "\nEla protege você por 30 minutos.", true, iconeDe(qual))
            end
        end
        if e.auras.intelecto == false and conhece("intelecto") then
            add("intelecto", 90, "Use " .. nomeDe("intelecto") .. "\nVocê fica com mais mana. Vale usar nos amigos também.", true, iconeDe("intelecto"))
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
        local pontos = t.livres > 1 and ("Você tem " .. t.livres .. " pontos livres. ") or "Você ganhou um ponto. "
        if nome then
            add("talento", 85, "Coloque um ponto em " .. nome .. "\n" .. pontos .. "Aperte N para abrir os talentos."
                .. (max and max > 1 and (" Este talento vai ficar " .. rank .. " de " .. max .. ".") or ""))
        else
            add("talento", 85, "Use seu ponto de talento\nAperte N e coloque no ramo " .. (nomeEstilo or "") .. ".")
        end
    elseif t and t.livres and t.livres > 0 and nivel >= D.primeiroNivelTalento then
        local prox = R.ProximoTalento(e)
        if prox then
            local conta = ""
            if prox.rank and prox.max then conta = " Este talento vai ficar " .. (prox.rank + 1) .. " de " .. prox.max .. "." end
            local no = t.porChave and t.porChave[prox.chave]
            local pontos = t.livres > 1 and ("Você tem " .. t.livres .. " pontos livres. ") or "Você ganhou um ponto. "
            add("talento", 85, "Coloque um ponto em " .. prox.pt .. "\n" .. pontos .. "Aperte N para abrir os talentos." .. conta, nil,
                no and no.magiaID and { magia = no.magiaID } or nil)
        else
            add("talento", 85, "Use seu ponto de talento\nAperte N e coloque no ramo Gélido.")
        end
    end

    -- Instrutor (com o custo e o aviso de dinheiro curto).
    local pend = R.Pendentes(e)
    local Din = ns.Dinheiro
    local function custoTexto(c)
        if not c or c <= 0 or not Din then return "" end
        local t = " Vai custar " .. Din.Moedas(c) .. "."
        if e.cobre and e.cobre < c then
            t = t .. " Você tem " .. Din.Moedas(e.cobre) .. ", então venda alguma coisa antes."
        end
        return t
    end
    if #pend.novas > 0 then
        local texto = "Passe no instrutor de Mago\nVocê já pode aprender " .. juntar(pend.novas, 3) .. "."
        if #pend.graus > 0 then
            texto = texto .. " Também dá para melhorar " .. #pend.graus .. " " .. plural(#pend.graus, "magia", "magias") .. "."
        end
        add("instrutor_novas", 80, texto .. custoTexto(pend.custo))
    elseif #pend.graus > 0 then
        add("instrutor_graus", 70, "Passe no instrutor de Mago\nVocê já pode melhorar " .. juntar(pend.graus, 3) .. "." .. custoTexto(pend.custo))
    elseif pend.incertoNivel and (e.char.instrutorVisitaNivel or 0) < pend.incertoNivel then
        add("instrutor_passar", 55, "Passe no instrutor de Mago\nDesde o nível " .. pend.incertoNivel .. " ele pode melhorar suas magias.")
    end
    if #pend.outras > 0 then
        add("portais", 50, "Aprenda " .. juntar(pend.outras, 2) .. "\nO instrutor de portais fica perto do instrutor de Mago, em Ventobravo.")
    end

    -- Barra com grau antigo.
    -- Com a troca sozinha ligada e funcionando, o que sobrou de grau antigo foi escolha da pessoa: nao insiste.
    if e.barra and #e.barra.antigos > 0 and not (ns.Facil and ns.Facil.BarraSozinha and ns.Facil.BarraSozinha()) then
        local a = e.barra.antigos[1]
        local texto = "Troque " .. a.nome .. " na barra\nVocê já tem o grau " .. a.conhecido .. ", mas ainda usa o " .. a.naBarra .. ". Aperte P e arraste o novo para a barra."
        if #e.barra.antigos > 1 then
            texto = texto .. " Depois faça o mesmo com mais " .. (#e.barra.antigos - 1) .. "."
        end
        add("barra", 72, texto)
    end

    -- Magia de luta que ja sabe, mas nao esta na barra (ex.: Nova Congelante aprendida e esquecida no grimorio).
    if e.barra and e.barra.faltam and #e.barra.faltam > 0 then
        local f = e.barra.faltam[1]
        local texto = "Coloque " .. f.nome .. " na barra\n" .. (SERVE[f.chave] and (SERVE[f.chave] .. " ") or "") .. "Aperte P e arraste a magia para a barra."
        if #e.barra.faltam > 1 then
            local outras = {}
            for k = 2, #e.barra.faltam do outras[#outras + 1] = e.barra.faltam[k].nome end
            texto = texto .. " Aproveite e leve também " .. juntar(outras, 3) .. "."
        end
        add("barra_falta", 71, texto, nil, iconeDe(f.chave))
    end

    -- Montaria e ouro.
    local mont = e.montaria
    local temMontaria = mont and mont.tem
    if temMontaria ~= true and e.ouro then
        local falta = D.ouroMontaria - e.ouro
        if nivel >= D.nivelMontaria then
            if falta <= 0 then
                add("montaria", temMontaria == false and 78 or 46, "Compre sua montaria\nVocê já tem nível e ouro para isso. Ela sai por cerca de " .. D.ouroMontaria .. " de ouro.")
            else
                add("montaria", 45, "Junte ouro para a montaria\nFaltam " .. falta .. " de ouro. Vender no Leilão o que você não usa ajuda bastante.")
            end
        elseif nivel >= D.nivelAvisoMontaria then
            if falta > 0 then
                add("meta_montaria", 20, "Vá juntando ouro para a montaria\nFaltam " .. falta .. " de ouro. Ela chega no nível " .. D.nivelMontaria .. ".")
            else
                add("meta_montaria", 20, "Guarde o ouro da montaria\nVocê já tem os " .. D.ouroMontaria .. " de ouro. Agora é só chegar ao nível " .. D.nivelMontaria .. ".")
            end
        end
    end

    -- Varinha.
    if e.varinha and e.varinha.tem == false and nivel >= D.nivelVarinha then
        local prio = (nivel >= D.nivelVarinhaForte) and 65 or 40
        add("varinha", prio, "Arrume uma varinha\nEla atira sem gastar mana. Quem tem Encantamento consegue fazer uma para você.")
    end

    -- Agua e comida conjuradas.
    if bolsas and bolsas.lido then
        if conhece("agua") and bolsas.agua < D.minimoConjurado then
            add("agua", 60, "Crie mais água\n" .. (bolsas.agua == 0 and "A sua acabou. " or ("Você só tem " .. bolsas.agua .. ". ")) .. "Use " .. nomeDe("agua") .. " algumas vezes e divida com os amigos.")
        end
        if conhece("comida") and bolsas.comida < D.minimoConjurado then
            add("comida", 52, "Crie mais comida\n" .. (bolsas.comida == 0 and "A sua acabou. " or ("Você só tem " .. bolsas.comida .. ". ")) .. "Use " .. nomeDe("comida") .. " algumas vezes.")
        end
    end

    -- Profissoes.
    local p = e.profissoes
    if p and p.lido and nivel >= D.nivelProfissoes then
        local vaga = (p.primarias == nil) or (p.primarias < 2)
        if p.tem.alfaiataria == false and vaga then
            add("alfaiataria", 42, "Aprenda Alfaiataria\nVocê faz roupas e bolsas com o tecido que cai dos inimigos. O instrutor fica na cidade.")
        end
        if p.tem.encantamento == false and vaga then
            add("encantamento", 41, "Aprenda Encantamento\nOs itens verdes que você não usa viram material, e dá até para fazer sua varinha. O instrutor fica na cidade.")
        end
        if p.tem.socorros == false then
            add("socorros", 35, "Aprenda Primeiros Socorros\nVocê se cura com ataduras feitas do tecido que sobra. O instrutor fica na cidade.")
        end
        if p.tem.culinaria == false then
            add("culinaria", 30, "Aprenda Culinária\nÉ barato, e a comida que você faz ainda deixa seu personagem mais forte por um tempo.")
        end
    end

    -- Itens: equipar, bolsas, vender.
    local it = e.itens
    local roupa = ns.Itens and ns.Itens.DicaRoupa and ns.Itens.DicaRoupa(nivel)
    if roupa then add("roupa", 40, roupa, false, "Interface\\Icons\\INV_Chest_Cloth_17") end
    if it then
        ns.Itens.RecEquipar(it, add)
        if #it.bolsas > 0 then
            add("bolsa", 87, "Equipe " .. it.bolsas[1].nome .. "\nVocê ganha mais espaço. Clique com o botão direito nela.", true, it.bolsas[1].textura)
        end
        local nv, valorNPC = #it.vender, it.valorVenda
        if ns.Itens.ResumoVenda then nv, valorNPC = ns.Itens.ResumoVenda(it) end
        if nv > 0 then
            local qtosItens = nv .. (nv == 1 and " item" or " itens")
            if e.comerciante then
                add("vender", 99, "Venda " .. qtosItens .. " aqui\nClique nas moedas douradas, embaixo na janela do comerciante. Você recebe " .. ns.Itens.Moedas(valorNPC) .. ".", true)
            elseif it.livres <= 3 then
                add("vender", 76, "Esvazie a bolsa\n" .. (it.livres == 0 and "Não sobrou nenhum espaço. " or (it.livres == 1 and "Só resta 1 espaço. " or ("Só restam " .. it.livres .. " espaços. "))) .. "Passe num comerciante e venda " .. qtosItens .. ".")
            else
                add("vender", 25, "Venda " .. qtosItens .. " quando puder\nQualquer comerciante compra. Você recebe " .. ns.Itens.Moedas(valorNPC) .. ".")
            end
        end
        local function nomesDe(lista) local t = {} for _, x in ipairs(lista) do t[#t + 1] = x.nome end return t end
        if #it.leilao > 0 then
            if e.leilaoAberto then
                add("leilao", 98, "Anuncie seus itens\n" .. juntar(nomesDe(it.leilao), 3) .. ". É só clicar neles no Mercado, aqui ao lado.", true)
            else
                add("leilao", 28, (#it.leilao == 1 and ("Leve " .. it.leilao[1].nome .. " ao Leilão\nLá você ganha mais do que no comerciante.")
                    or ("Leve " .. #it.leilao .. " itens ao Leilão\n" .. juntar(nomesDe(it.leilao), 3) .. ". Lá você ganha mais do que no comerciante.")))
            end
        end
        if #it.desencantar > 0 then
            add("desencantar", 32, (#it.desencantar == 1 and ("Desencante " .. it.desencantar[1].nome .. "\nVocê ganha mais do que vendendo.")
                or ("Desencante " .. #it.desencantar .. " itens\n" .. juntar(nomesDe(it.desencantar), 3) .. ". Você ganha mais do que vendendo.")))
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
    local texto = "Está tudo em dia\nBoas missões!"
    if prox then texto = texto .. " O instrutor tem novidade no nível " .. prox .. "." end
    final[1] = { chave = "tudo_ok", prio = 1, texto = texto, fixa = true, ocioso = true }
    return final
end
