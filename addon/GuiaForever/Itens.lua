-- Guia Forever: itens. Diz o que equipar, o que vender e o que guardar.
-- Le as bolsas e o que esta vestido, compara pelos atributos que importam para a SUA classe upando,
-- marca cada item na dica do jogo e poe um botao no comerciante para vender o que nao serve.
local ADDON, ns = ...
local D = ns.D

local It = {}
ns.Itens = It

------------------------------------------------------------------------
-- Pesos por ponto de atributo, por classe (subindo de nivel).
-- Quem bate com arma: Forca/Agilidade e o dano da arma. Quem lanca magia: poder magico, Intelecto e Espirito.
------------------------------------------------------------------------
local CRIT_HIT = function(t, crit, acerto, fisico, magico)
    if fisico then
        t.ITEM_MOD_CRIT_MELEE_RATING_SHORT = crit; t.ITEM_MOD_HIT_MELEE_RATING_SHORT = acerto
        t.ITEM_MOD_CRIT_RANGED_RATING_SHORT = crit; t.ITEM_MOD_HIT_RANGED_RATING_SHORT = acerto
    end
    if magico then
        t.ITEM_MOD_CRIT_SPELL_RATING_SHORT = crit; t.ITEM_MOD_SPELL_CRIT_RATING_SHORT = crit
        t.ITEM_MOD_HIT_SPELL_RATING_SHORT = acerto
    end
    t.ITEM_MOD_CRIT_RATING_SHORT = crit; t.ITEM_MOD_HIT_RATING_SHORT = acerto
    t.ITEM_MOD_HASTE_RATING_SHORT = t.ITEM_MOD_HASTE_RATING_SHORT or crit
    t.RESISTANCE0_NAME = t.RESISTANCE0_NAME or 0.02
    return t
end
local PESOS_CLASSE = {
    MAGE = CRIT_HIT({
        ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 1.0, ITEM_MOD_SPELL_POWER_SHORT = 1.0, ITEM_MOD_FROST_DAMAGE_DONE_SHORT = 1.0,
        ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = 0.15, ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = 0.15,
        ITEM_MOD_INTELLECT_SHORT = 0.5, ITEM_MOD_STAMINA_SHORT = 0.35, ITEM_MOD_SPIRIT_SHORT = 0.25,
        ITEM_MOD_MANA_REGENERATION_SHORT = 0.6, ITEM_MOD_HASTE_RATING_SHORT = 0.8,
    }, 0.6, 1.0, false, true),
    WARLOCK = CRIT_HIT({
        ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 1.0, ITEM_MOD_SPELL_POWER_SHORT = 1.0, ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = 1.0,
        ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = 0.3, ITEM_MOD_INTELLECT_SHORT = 0.4, ITEM_MOD_STAMINA_SHORT = 0.5,
        ITEM_MOD_SPIRIT_SHORT = 0.3, ITEM_MOD_MANA_REGENERATION_SHORT = 0.5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 0.1,
    }, 0.6, 1.0, false, true),
    PRIEST = CRIT_HIT({
        ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 1.0, ITEM_MOD_SPELL_POWER_SHORT = 1.0, ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = 0.6,
        ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = 0.3, ITEM_MOD_SPELL_HEALING_DONE_SHORT = 0.6, ITEM_MOD_HEALING_DONE_SHORT = 0.6,
        ITEM_MOD_INTELLECT_SHORT = 0.6, ITEM_MOD_STAMINA_SHORT = 0.35, ITEM_MOD_SPIRIT_SHORT = 0.45,
        ITEM_MOD_MANA_REGENERATION_SHORT = 0.7, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 0.1,
    }, 0.5, 0.8, false, true),
    WARRIOR = CRIT_HIT({
        ITEM_MOD_STRENGTH_SHORT = 1.0, ITEM_MOD_AGILITY_SHORT = 0.5, ITEM_MOD_ATTACK_POWER_SHORT = 0.45,
        ITEM_MOD_STAMINA_SHORT = 0.45, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 3.0, RESISTANCE0_NAME = 0.03,
    }, 0.8, 0.8, true, false),
    DEATHKNIGHT = CRIT_HIT({
        ITEM_MOD_STRENGTH_SHORT = 1.0, ITEM_MOD_AGILITY_SHORT = 0.3, ITEM_MOD_ATTACK_POWER_SHORT = 0.45,
        ITEM_MOD_STAMINA_SHORT = 0.45, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 3.0, RESISTANCE0_NAME = 0.03,
    }, 0.8, 0.8, true, false),
    PALADIN = CRIT_HIT({
        ITEM_MOD_STRENGTH_SHORT = 1.0, ITEM_MOD_AGILITY_SHORT = 0.3, ITEM_MOD_INTELLECT_SHORT = 0.3,
        ITEM_MOD_STAMINA_SHORT = 0.45, ITEM_MOD_SPIRIT_SHORT = 0.1, ITEM_MOD_ATTACK_POWER_SHORT = 0.45,
        ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 0.3, ITEM_MOD_SPELL_POWER_SHORT = 0.3, ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = 0.2,
        ITEM_MOD_SPELL_HEALING_DONE_SHORT = 0.2, ITEM_MOD_HEALING_DONE_SHORT = 0.2,
        ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 3.0, RESISTANCE0_NAME = 0.03,
    }, 0.7, 0.7, true, false),
    ROGUE = CRIT_HIT({
        ITEM_MOD_AGILITY_SHORT = 1.0, ITEM_MOD_STRENGTH_SHORT = 0.45, ITEM_MOD_ATTACK_POWER_SHORT = 0.45,
        ITEM_MOD_STAMINA_SHORT = 0.35, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 3.0,
    }, 0.8, 0.8, true, false),
    HUNTER = CRIT_HIT({
        ITEM_MOD_AGILITY_SHORT = 1.0, ITEM_MOD_ATTACK_POWER_SHORT = 0.4, ITEM_MOD_RANGED_ATTACK_POWER_SHORT = 0.45,
        ITEM_MOD_INTELLECT_SHORT = 0.25, ITEM_MOD_STAMINA_SHORT = 0.35, ITEM_MOD_STRENGTH_SHORT = 0.05,
        ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 2.0,
    }, 0.8, 0.8, true, false),
    SHAMAN = CRIT_HIT({
        ITEM_MOD_STRENGTH_SHORT = 0.7, ITEM_MOD_AGILITY_SHORT = 0.5, ITEM_MOD_INTELLECT_SHORT = 0.45,
        ITEM_MOD_STAMINA_SHORT = 0.4, ITEM_MOD_SPIRIT_SHORT = 0.1, ITEM_MOD_ATTACK_POWER_SHORT = 0.4,
        ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 0.5, ITEM_MOD_SPELL_POWER_SHORT = 0.5, ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = 0.4,
        ITEM_MOD_MANA_REGENERATION_SHORT = 0.4, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 2.5,
    }, 0.6, 0.6, true, true),
    DRUID = CRIT_HIT({
        ITEM_MOD_AGILITY_SHORT = 0.7, ITEM_MOD_STRENGTH_SHORT = 0.6, ITEM_MOD_INTELLECT_SHORT = 0.4,
        ITEM_MOD_STAMINA_SHORT = 0.4, ITEM_MOD_SPIRIT_SHORT = 0.25, ITEM_MOD_ATTACK_POWER_SHORT = 0.4,
        ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 0.5, ITEM_MOD_SPELL_POWER_SHORT = 0.5, ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = 0.4,
        ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = 0.3, ITEM_MOD_SPELL_HEALING_DONE_SHORT = 0.3, ITEM_MOD_HEALING_DONE_SHORT = 0.3,
        ITEM_MOD_MANA_REGENERATION_SHORT = 0.4, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 0.5,
    }, 0.6, 0.6, true, true),
    MONK = CRIT_HIT({
        ITEM_MOD_AGILITY_SHORT = 1.0, ITEM_MOD_INTELLECT_SHORT = 0.5, ITEM_MOD_STRENGTH_SHORT = 0.2, ITEM_MOD_ATTACK_POWER_SHORT = 0.45,
        ITEM_MOD_SPELL_POWER_SHORT = 0.5, ITEM_MOD_SPIRIT_SHORT = 0.2, ITEM_MOD_STAMINA_SHORT = 0.4, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 2.5,
    }, 0.7, 0.7, true, true),
    DEMONHUNTER = CRIT_HIT({
        ITEM_MOD_AGILITY_SHORT = 1.0, ITEM_MOD_STRENGTH_SHORT = 0.2, ITEM_MOD_ATTACK_POWER_SHORT = 0.45,
        ITEM_MOD_STAMINA_SHORT = 0.45, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 3.0,
    }, 0.8, 0.8, true, false),
    EVOKER = CRIT_HIT({
        ITEM_MOD_INTELLECT_SHORT = 1.0, ITEM_MOD_SPELL_POWER_SHORT = 1.0, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 1.0,
        ITEM_MOD_STAMINA_SHORT = 0.4, ITEM_MOD_SPIRIT_SHORT = 0.25, ITEM_MOD_MANA_REGENERATION_SHORT = 0.5,
        ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 0.1,
    }, 0.6, 0.8, false, true),
}

-- O que cada classe pode usar.
-- armas: subclasses de arma (0 machado 1M, 1 machado 2M, 2 arco, 3 arma de fogo, 4 maça 1M, 5 maça 2M, 6 arma de haste,
--   7 espada 1M, 8 espada 2M, 10 cajado, 13 punho, 15 adaga, 16 arremesso, 18 besta, 19 varinha)
-- arm: armadura mais pesada (1 tecido, 2 couro, 3 malha, 4 placa); cedo: a de antes do nivel 40; escudo; reliquia (7 tomo, 8 idolo, 9 totem)
local USO_CLASSE = {
    MAGE = { armas = { 7, 10, 15, 19 }, arm = 1 },
    WARLOCK = { armas = { 7, 10, 15, 19 }, arm = 1 },
    PRIEST = { armas = { 4, 10, 15, 19 }, arm = 1 },
    ROGUE = { armas = { 2, 3, 4, 7, 13, 15, 16, 18 }, arm = 2 },
    DRUID = { armas = { 4, 5, 10, 13, 15 }, arm = 2, reliquia = 8 },
    HUNTER = { armas = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 }, arm = 3, cedo = 2 },
    SHAMAN = { armas = { 0, 1, 4, 5, 10, 13, 15 }, arm = 3, cedo = 2, escudo = true, reliquia = 9 },
    WARRIOR = { armas = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 }, arm = 4, cedo = 3, escudo = true },
    PALADIN = { armas = { 0, 1, 4, 5, 6, 7, 8 }, arm = 4, cedo = 3, escudo = true, reliquia = 7 },
    DEATHKNIGHT = { armas = { 0, 1, 4, 5, 6, 7, 8 }, arm = 4 },
    MONK = { armas = { 0, 4, 6, 7, 10, 13 }, arm = 2 },
    DEMONHUNTER = { armas = { 0, 7, 9, 13, 15 }, arm = 2 },                -- 9 = glaives de guerra
    EVOKER = { armas = { 0, 4, 7, 10, 13, 15 }, arm = 3 },
}
for _, u in pairs(USO_CLASSE) do
    local t = {}
    for _, a in ipairs(u.armas) do t[a] = true end
    u.armas = t
end
local NOME_CLASSE = { MAGE = "Mago", WARLOCK = "Bruxo", PRIEST = "Sacerdote", ROGUE = "Ladino", DRUID = "Druida",
    HUNTER = "Caçador", SHAMAN = "Xamã", WARRIOR = "Guerreiro", PALADIN = "Paladino", DEATHKNIGHT = "Cavaleiro da Morte",
    MONK = "Monge", DEMONHUNTER = "Caçador de Demônios", EVOKER = "Evocador" }

local classeGuardada
local function minhaClasse()
    if classeGuardada and not It.semCache then return classeGuardada end
    local ok, _, arquivo = pcall(UnitClass, "player")
    if ok and type(arquivo) == "string" then classeGuardada = arquivo; return arquivo end
    return ns.ehMago and "MAGE" or nil
end
It.MinhaClasse = minhaClasse

-- Especializacao: muda o que importa nas classes hibridas. Letra curta (vai na mensagem do grupo):
-- "H" cura, "T" tanque, "C" magia de dano, "F" luta fisica. nil = ainda sem especializacao (usa a da classe).
local PESOS_ESPEC = {
    H = CRIT_HIT({ ITEM_MOD_INTELLECT_SHORT = 1.0, ITEM_MOD_SPELL_HEALING_DONE_SHORT = 1.0, ITEM_MOD_HEALING_DONE_SHORT = 1.0,
        ITEM_MOD_SPELL_POWER_SHORT = 0.9, ITEM_MOD_SPIRIT_SHORT = 0.5, ITEM_MOD_MANA_REGENERATION_SHORT = 0.8,
        ITEM_MOD_STAMINA_SHORT = 0.3, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 0.1 }, 0.5, 0.3, false, true),
    C = CRIT_HIT({ ITEM_MOD_INTELLECT_SHORT = 0.6, ITEM_MOD_SPELL_POWER_SHORT = 1.0, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 1.0,
        ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = 0.8, ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = 0.6, ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = 0.8,
        ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = 0.6, ITEM_MOD_SPIRIT_SHORT = 0.2, ITEM_MOD_STAMINA_SHORT = 0.35,
        ITEM_MOD_MANA_REGENERATION_SHORT = 0.5, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 0.1 }, 0.7, 0.9, false, true),
    T = CRIT_HIT({ ITEM_MOD_STAMINA_SHORT = 1.0, ITEM_MOD_STRENGTH_SHORT = 0.6, ITEM_MOD_AGILITY_SHORT = 0.6,
        ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = 0.9, ITEM_MOD_DODGE_RATING_SHORT = 0.8, ITEM_MOD_PARRY_RATING_SHORT = 0.7,
        ITEM_MOD_BLOCK_RATING_SHORT = 0.5, ITEM_MOD_BLOCK_VALUE_SHORT = 0.3, ITEM_MOD_ATTACK_POWER_SHORT = 0.2,
        ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 1.5, RESISTANCE0_NAME = 0.06 }, 0.3, 0.5, true, false),
}
-- Luta fisica nas classes que tambem lancam magia (Druida feral, Xama aperfeicoamento).
local FISICO = {
    DRUID = CRIT_HIT({ ITEM_MOD_AGILITY_SHORT = 1.0, ITEM_MOD_STRENGTH_SHORT = 0.8, ITEM_MOD_ATTACK_POWER_SHORT = 0.45,
        ITEM_MOD_STAMINA_SHORT = 0.4, ITEM_MOD_INTELLECT_SHORT = 0.1, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 0.5 }, 0.8, 0.8, true, false),
    SHAMAN = CRIT_HIT({ ITEM_MOD_STRENGTH_SHORT = 0.8, ITEM_MOD_AGILITY_SHORT = 0.8, ITEM_MOD_ATTACK_POWER_SHORT = 0.45,
        ITEM_MOD_STAMINA_SHORT = 0.4, ITEM_MOD_INTELLECT_SHORT = 0.15, ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 3.0 }, 0.8, 0.8, true, false),
}
-- Qual especializacao de dano usa magia, por classe (indice da especializacao no jogo).
local ESPEC_MAGIA = { DRUID = { [1] = true }, SHAMAN = { [1] = true }, PRIEST = { [3] = true }, PALADIN = {}, MONK = {} }

local function pesosDe(classe, esp)
    if esp == "H" or esp == "T" then return PESOS_ESPEC[esp] end
    if esp == "C" and ESPEC_MAGIA[classe or ""] then return PESOS_ESPEC.C end
    if esp == "F" and FISICO[classe or ""] then return FISICO[classe] end
    return PESOS_CLASSE[classe or ""]
end

-- Especializacao pela arvore de talentos com mais pontos (o Forever nao tem GetSpecialization).
local ESPEC_POR_ARVORE = {
    PALADIN = { "H", "T", "F" }, PRIEST = { "H", "H", "C" }, DRUID = { "C", "F", "H" },
    SHAMAN = { "C", "F", "H" }, WARRIOR = { nil, nil, "T" },
}
local function arvorePrincipal()
    if type(GetPrimaryTalentTree) == "function" then
        local ok, a = pcall(GetPrimaryTalentTree)
        if ok and type(a) == "number" and a > 0 then return a end
    end
    if type(GetNumTalentTabs) ~= "function" or type(GetNumTalents) ~= "function" or type(GetTalentInfo) ~= "function" then return nil end
    local okA, abas = pcall(GetNumTalentTabs)
    if not okA or type(abas) ~= "number" then return nil end
    local melhor, pontos = nil, 0
    for a = 1, abas do
        local soma = 0
        local okN, qtd = pcall(GetNumTalents, a)
        for t = 1, (okN and type(qtd) == "number") and qtd or 0 do
            local okT, _, _, _, _, rank = pcall(GetTalentInfo, a, t)
            if okT and type(rank) == "number" then soma = soma + rank end
        end
        if soma > pontos then melhor, pontos = a, soma end
    end
    return melhor
end

-- Papel escolhido no grupo (tanque, cura): vale para qualquer pessoa do grupo, com ou sem o Guia.
local function papelNoGrupo(unidade)
    if type(UnitGroupRolesAssigned) ~= "function" then return nil end
    local ok, papel = pcall(UnitGroupRolesAssigned, unidade)
    if ok and papel == "HEALER" then return "H" end
    if ok and papel == "TANK" then return "T" end
    return nil
end
It.PapelNoGrupo = papelNoGrupo

-- A minha especializacao agora.
local function minhaEspec()
    if type(GetSpecialization) == "function" then
        local ok, idx = pcall(GetSpecialization)
        if ok and type(idx) == "number" and idx > 0 and type(GetSpecializationRole) == "function" then
            local okR, papel = pcall(GetSpecializationRole, idx)
            if okR and papel == "HEALER" then return "H" end
            if okR and papel == "TANK" then return "T" end
            local m = ESPEC_MAGIA[minhaClasse() or ""]
            if m then return m[idx] and "C" or "F" end
        end
    end
    local t = ESPEC_POR_ARVORE[minhaClasse() or ""]
    local a = t and arvorePrincipal()
    return (a and t[a]) or papelNoGrupo("player")
end
It.MinhaEspec = minhaEspec

local function pesos()
    return pesosDe(minhaClasse(), minhaEspec()) or PESOS_CLASSE.MAGE
end

-- Os atributos do item combinam com a classe? (pelo menos um atributo principal que ela valoriza)
local PRINCIPAIS = { ITEM_MOD_STRENGTH_SHORT = true, ITEM_MOD_AGILITY_SHORT = true, ITEM_MOD_INTELLECT_SHORT = true,
    ITEM_MOD_SPIRIT_SHORT = true, ITEM_MOD_SPELL_POWER_SHORT = true, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = true,
    ITEM_MOD_ATTACK_POWER_SHORT = true, ITEM_MOD_RANGED_ATTACK_POWER_SHORT = true, ITEM_MOD_SPELL_HEALING_DONE_SHORT = true,
    ITEM_MOD_HEALING_DONE_SHORT = true, ITEM_MOD_FROST_DAMAGE_DONE_SHORT = true, ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = true,
    ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = true, ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = true, ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = true,
    ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = true }
It.NomeClasse = function(classe) return NOME_CLASSE[classe or ""] end

local MARGEM = 0.3          -- diferenca minima para valer a troca

-- equipLoc -> espaco(s) e nome em portugues
local LUGAR = {
    INVTYPE_HEAD = { 1, "Cabeça" }, INVTYPE_NECK = { 2, "Pescoço" }, INVTYPE_SHOULDER = { 3, "Ombros" },
    INVTYPE_CHEST = { 5, "Peito" }, INVTYPE_ROBE = { 5, "Peito" }, INVTYPE_WAIST = { 6, "Cintura" },
    INVTYPE_LEGS = { 7, "Pernas" }, INVTYPE_FEET = { 8, "Pés" }, INVTYPE_WRIST = { 9, "Pulsos" },
    INVTYPE_HAND = { 10, "Mãos" }, INVTYPE_FINGER = { 11, "Dedo", 12 }, INVTYPE_TRINKET = { 13, "Berloque", 14 },
    INVTYPE_CLOAK = { 15, "Costas" }, INVTYPE_WEAPON = { 16, "Mão Principal" },
    INVTYPE_WEAPONMAINHAND = { 16, "Mão Principal" }, INVTYPE_2HWEAPON = { 16, "Duas Mãos" },
    INVTYPE_HOLDABLE = { 17, "Mão Secundária" }, INVTYPE_RANGEDRIGHT = { 18, "À Distância" },
    INVTYPE_RANGED = { 18, "À Distância" }, INVTYPE_THROWN = { 18, "À Distância" }, INVTYPE_RELIC = { 18, "Relíquia" },
    INVTYPE_SHIELD = { 17, "Escudo" }, INVTYPE_WEAPONOFFHAND = { 17, "Mão Secundária" },
}
local ARMA, ARMADURA, BOLSA, MERCADORIA, RECEITA = 2, 4, 1, 7, 9

-- Mercadorias (classe 7) por subclasse
local TECIDO, COURO, METAL, ERVA, ELEMENTAL, CARNE, ENCANTAR = 5, 6, 7, 9, 10, 8, 12

local function chamar(f, ...)
    if type(f) ~= "function" then return false end
    return pcall(f, ...)
end

local function secreto(v)
    if type(issecretvalue) ~= "function" then return false end
    local ok, r = pcall(issecretvalue, v)
    return ok and r == true
end

------------------------------------------------------------------------
-- Informacao basica de um item (por link ou ID).
------------------------------------------------------------------------
local function info(item)
    if not item or secreto(item) then return nil end
    local f = C_Item and C_Item.GetItemInfo
    local r = { chamar(f, item) }
    if not r[1] or not r[2] then
        local idf = C_Item and C_Item.GetItemInfoInstant
        local ok, id = chamar(idf, item)
        if ok and id and C_Item and C_Item.RequestLoadItemDataByID then
            pcall(C_Item.RequestLoadItemDataByID, id)
        end
        It.carregando = true
        return nil
    end
    local okI, id = chamar(C_Item and C_Item.GetItemInfoInstant, item)
    return {
        id = okI and id or nil, nome = r[2], link = r[3], qualidade = r[4], nivelItem = r[5], nivelReq = r[6] or 0,
        lugar = r[10], textura = r[11], preco = r[12] or 0, classe = r[13], sub = r[14], pilha = r[9],   -- r[1] e o "ok" da chamada
    }
end

local function valor(link)
    if not link then return nil end
    local ok, stats = chamar(C_Item and C_Item.GetItemStats, link)
    local soma = 0
    if ok and type(stats) == "table" then
        for chave, v in pairs(stats) do
            local p = pesos()[chave]
            if p and type(v) == "number" then soma = soma + p * v end
        end
    end
    local i = info(link)
    if i and type(i.nivelItem) == "number" then soma = soma + i.nivelItem * 0.01 end
    return soma
end

local function vestido(espaco)
    local ok, link = chamar(GetInventoryItemLink, "player", espaco)
    if ok and link and not secreto(link) then return link end
    return nil
end

local function valorVestido(espaco)
    local link = vestido(espaco)
    if not link then return nil end
    return valor(link) or 0
end

local function lugarVestido(espaco)
    local link = vestido(espaco)
    local i = link and info(link)
    return i and i.lugar
end

-- Conhece a magia (as proficiencias de armadura sao magias passivas)?
local function conheceMagia(id)
    if type(IsPlayerSpell) == "function" then
        local ok, v = pcall(IsPlayerSpell, id)
        if ok then return v and true or false end
    end
    if type(IsSpellKnown) == "function" then
        local ok, v = pcall(IsSpellKnown, id)
        if ok then return v and true or false end
    end
    return nil
end
local MAGIA_ARMADURA = { [3] = 8737, [4] = 750 }   -- Malha, Placa

-- Armadura mais pesada que a classe veste AGORA (malha e placa chegam no nivel 40 para algumas).
local function armaduraAgora(u, outroNivel)
    if not u.cedo then return u.arm end
    if outroNivel then return outroNivel >= 40 and u.arm or u.cedo end
    if conheceMagia(MAGIA_ARMADURA[u.arm]) then return u.arm end
    local ok, n = pcall(UnitLevel, "player")
    return (ok and type(n) == "number" and n >= 40) and u.arm or u.cedo
end

-- Pericia de arma (magia passiva aprendida no mestre de armas). false = a classe usa, mas voce ainda nao treinou.
local PERICIA_ARMA = { [0] = 196, [1] = 197, [2] = 264, [3] = 266, [4] = 198, [5] = 199, [6] = 200, [7] = 201, [8] = 202,
    [10] = 227, [13] = 15590, [15] = 1180, [16] = 2567, [18] = 5011, [19] = 5009 }
local NOME_TIPO_ARMA = { [0] = "machado", [1] = "machado de duas mãos", [2] = "arco", [3] = "arma de fogo", [4] = "maça",
    [5] = "maça de duas mãos", [6] = "arma de haste", [7] = "espada", [8] = "espada de duas mãos", [10] = "cajado",
    [13] = "arma de punho", [15] = "adaga", [16] = "arma de arremesso", [18] = "besta", [19] = "varinha" }
local function treinouArma(sub)
    local magia = PERICIA_ARMA[sub]
    if not magia then return true end
    local sabe = conheceMagia(magia)
    if sabe == nil then return true end
    return sabe
end

-- Ferramentas de profissao que o jogo chama de arma: nunca vender nem comparar.
local FERRAMENTA = { [2901] = true, [7005] = true, [5956] = true, [6219] = true, [10498] = true, [6218] = true,
    [6339] = true, [11130] = true, [11145] = true, [16207] = true, [12709] = true, [9149] = true, [20815] = true,
    [6256] = true, [6365] = true, [6366] = true, [6367] = true, [12225] = true, [19022] = true, [19970] = true }

-- A sua classe pode usar? true, false, "depois" (armadura do nivel 40) ou nil (cosmetico / nao se aplica / classe sem tabela).
-- outraClasse/outroNivel: para olhar por um amigo do grupo (sem eles, e voce).
local function classeUsa(i, outraClasse, outroNivel)
    local u = USO_CLASSE[outraClasse or minhaClasse() or ""]
    if not u then return nil end
    if i.id and FERRAMENTA[i.id] then return nil end
    if i.classe == ARMA then
        if i.sub == 14 or i.sub == 20 then return nil end          -- diversos e vara de pescar
        if i.lugar == "INVTYPE_WEAPONOFFHAND" then
            if outraClasse then
                if not (outraClasse == "WARRIOR" or outraClasse == "ROGUE" or outraClasse == "HUNTER" or outraClasse == "DEATHKNIGHT"
                    or outraClasse == "DEMONHUNTER" or outraClasse == "MONK" or outraClasse == "SHAMAN") then return false end
            else
                local okD, duas = chamar(CanDualWield)
                if okD and not duas then return false end
            end
        end
        return u.armas[i.sub] == true
    end
    if i.classe == ARMADURA then
        if i.lugar == "INVTYPE_BODY" or i.lugar == "INVTYPE_TABARD" then return nil end
        if i.lugar == "INVTYPE_CLOAK" then return true end
        if i.sub == 0 then return true end                      -- aneis, colar, berloque, segurar na mao
        if i.sub == 6 then return u.escudo == true end          -- escudo
        if i.sub >= 7 and i.sub <= 11 then return u.reliquia == i.sub end
        if i.sub >= 1 and i.sub <= 4 then
            if i.sub <= armaduraAgora(u, outroNivel) then return true end
            if i.sub <= u.arm then return "depois" end
            return false
        end
        return nil
    end
    return nil
end
It.ClasseUsa = classeUsa

------------------------------------------------------------------------
-- Comparacao com o que esta vestido.
-- Devolve: melhor (true/false), nome do lugar, nome do item atual (ou nil se vazio).
------------------------------------------------------------------------
local function comparar(i, link)
    local l = LUGAR[i.lugar]
    if not l then return false end
    local meu = valor(link) or 0
    local esp, nomeLugar = l[1], l[2]
    local atual, espacoAtual

    if i.lugar == "INVTYPE_2HWEAPON" then
        local a, b = valorVestido(16), valorVestido(17)
        if a == nil and b == nil then return true, nomeLugar, nil end
        atual, espacoAtual = (a or 0) + (b or 0), 16
    elseif i.lugar == "INVTYPE_WEAPON" then
        -- Arma de uma mao: com duas armas (Ladino, Guerreiro...) compara com a pior das maos; sem isso, so a principal.
        local okD, duas = chamar(CanDualWield)
        local dois = lugarVestido(16) == "INVTYPE_2HWEAPON"
        local a = valorVestido(16)
        if okD and duas and not dois then
            local segunda = vestido(17)
            local iSeg = segunda and info(segunda)
            local b = (iSeg and iSeg.classe == ARMA) and valorVestido(17) or nil
            if a == nil then return true, "Mão Principal", nil end
            if b == nil and not segunda then return true, "Mão Secundária", nil end
            if b and b < a then atual, espacoAtual, nomeLugar = b, 17, "Mão Secundária" else atual, espacoAtual = a, 16 end
        else
            atual, espacoAtual = a, 16
        end
    elseif i.lugar == "INVTYPE_SHIELD" or i.lugar == "INVTYPE_WEAPONOFFHAND" then
        if lugarVestido(16) == "INVTYPE_2HWEAPON" then return false, nomeLugar, nil, "só se usar arma de uma mão" end
        atual, espacoAtual = valorVestido(17), 17
    elseif i.lugar == "INVTYPE_HOLDABLE" then
        if lugarVestido(16) == "INVTYPE_2HWEAPON" then return false, nomeLugar, nil, "só se usar arma de uma mão" end
        atual, espacoAtual = valorVestido(17), 17
    elseif l[3] then
        local a, b = valorVestido(l[1]), valorVestido(l[3])
        if a == nil or b == nil then return true, nomeLugar, nil end
        if a <= b then atual, espacoAtual = a, l[1] else atual, espacoAtual = b, l[3] end
    else
        atual, espacoAtual = valorVestido(esp), esp
    end
    if atual == nil then return true, nomeLugar, nil end
    local linkAtual = vestido(espacoAtual)
    local iAtual = linkAtual and info(linkAtual)
    return meu > atual + MARGEM, nomeLugar, iAtual and iAtual.nome
end

------------------------------------------------------------------------
-- Lixo marcado por voce (Alt + clique): vale para o item em todos os personagens.
------------------------------------------------------------------------
local function lixoDB()
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.lixo = MagoGuiaDB.lixo or {}
    return MagoGuiaDB.lixo
end

function It.EhLixo(id)
    return id ~= nil and lixoDB()[id] == true
end

function It.AlternarLixo(id)
    if not id then return nil end
    local db = lixoDB()
    if db[id] then db[id] = nil else db[id] = true end
    return db[id] == true
end

------------------------------------------------------------------------
-- Material da sua profissao: nunca vai para o NPC nem para as moedas.
------------------------------------------------------------------------
local NOME_PROF = { [164] = "Ferraria", [165] = "Couraria", [171] = "Alquimia", [197] = "Alfaiataria", [202] = "Engenharia",
    [333] = "Encantamento", [755] = "Joalheria", [773] = "Escrivania", [185] = "Culinária", [129] = "Primeiros Socorros",
    [356] = "Pesca", [186] = "Mineração" }
-- Receita (classe 9) -> profissao que aprende.
-- (0 = livro e outros tipos sem profissao: o Guia so mostra o preco, nunca manda vender.)
local PROF_DA_RECEITA = { [1] = 165, [2] = 197, [3] = 202, [4] = 164, [5] = 185, [6] = 171, [7] = 129, [8] = 333,
    [9] = 356, [10] = 755, [11] = 773 }
-- Tipo de material -> profissoes que fabricam com ele.
local QUEM_USA = {
    [1] = { 202 },                                   -- pecas
    [4] = { 755 },                                   -- joalheria
    [TECIDO] = { 197, 129 },                         -- Primeiros Socorros faz atadura com pano
    [COURO] = { 165 },
    [METAL] = { 164, 202, 755 },                     -- metal e pedra
    [CARNE] = { 185 },
    [ERVA] = { 171, 773 },
    [ELEMENTAL] = { 164, 165, 171, 197, 202, 333, 755 },
    [ENCANTAR] = { 333 },
    [16] = { 773 },                                  -- escrivania
}

local cacheProfs, cacheQuando = nil, -100
local tetoProf = {}   -- linha -> teto de pericia de agora (75, 150...), para saber que receitas estao ao alcance
local function minhasProfs()
    local agora = (GetTime and GetTime()) or 0
    if cacheProfs and agora - cacheQuando < 5 then return cacheProfs end
    local t = {}
    if type(GetProfessions) == "function" then
        local r = { pcall(GetProfessions) }
        if r[1] then
            for k = 2, 8 do
                if r[k] then
                    local ok, _, _, _, teto, _, _, linha = chamar(GetProfessionInfo, r[k])
                    if ok and type(linha) == "number" then
                        t[linha] = true
                        if type(teto) == "number" then tetoProf[linha] = teto end
                    end
                end
            end
        end
    end
    -- Guarda as profissoes deste personagem para a conta toda: material de um personagem seu
    -- (ex.: o Ferreiro) nao vai para a venda quando outro personagem pega.
    if type(GetProfessions) == "function" and pcall(GetProfessions) then
        MagoGuiaDB = MagoGuiaDB or {}
        MagoGuiaDB.profsConta = MagoGuiaDB.profsConta or {}
        local nome = UnitName and UnitName("player")
        local reino = GetRealmName and GetRealmName() or ""
        if type(nome) == "string" and nome ~= "" and not (issecretvalue and issecretvalue(nome)) then
            local reg = {}
            for linha in pairs(t) do reg[linha] = tetoProf[linha] or 75 end
            MagoGuiaDB.profsConta[nome .. "-" .. reino] = reg
            It.eu = nome .. "-" .. reino
        end
    end
    -- Plano B: o leitor de profissoes do Guia (linhas de pericia do estilo classico, por ID ou por nome).
    if not next(t) and ns.Det and ns.Det.LerProfissoes then
        local ok, p = pcall(ns.Det.LerProfissoes)
        if ok and type(p) == "table" then
            for linha in pairs(p.ids or {}) do t[linha] = true end
            local norm = ns.Det.norm or string.lower
            for linha, nome in pairs(NOME_PROF) do
                if (p.nomes or {})[norm(nome)] then t[linha] = true end
            end
        end
    end
    -- Mago ainda sem profissao: guarda pano e material de encantamento (o caminho do Guia).
    if ns.ehMago and not next(t) then t[197] = true; t[333] = true end
    cacheProfs, cacheQuando = t, agora
    return t
end
It.LimparProfs = function() cacheProfs = nil end
It.MinhasProfs = minhasProfs
It.ProfDaReceita = PROF_DA_RECEITA
It.NomeProf = NOME_PROF

-- Materiais que as receitas das suas profissoes usam (tabela do Guia, Dados.lua), ate o teto de agora
-- mais um grau. Pega o que o tipo do item nao diz (ex.: Ampola Vazia, de Primeiros Socorros e Encantamento).
-- Tambem entram: as profissoes dos seus outros personagens (MagoGuiaDB.profsConta) e os materiais
-- que o jogo mostrou nas receitas que voce sabe (MagoGuiaDB.matsProf), mesmo as que a tabela nao tem.
local matsCache, matsChave = nil, nil
It.matsVersao = 0

-- Anota os materiais de uma receita aprendida (lida na janela da profissao).
function It.AnotarMatsReceita(linha, mats)
    if not linha or type(mats) ~= "table" then return end
    MagoGuiaDB = MagoGuiaDB or {}
    MagoGuiaDB.matsProf = MagoGuiaDB.matsProf or {}
    local m = MagoGuiaDB.matsProf[linha] or {}
    MagoGuiaDB.matsProf[linha] = m
    for k = 1, #mats, 2 do
        local id = tonumber(mats[k])
        if id and not m[id] then m[id] = true; It.matsVersao = It.matsVersao + 1 end
    end
end

local function materiaisDasReceitas(tenho)
    local D = ns.D
    local receitas = D and type(D.receitas) == "table" and D.receitas or {}
    -- Quem: eu primeiro (nome vazio), depois os outros personagens da conta.
    local quemTem = { { "", tenho, tetoProf } }
    for chave, reg in pairs((MagoGuiaDB and MagoGuiaDB.profsConta) or {}) do
        if chave ~= It.eu and type(reg) == "table" then
            quemTem[#quemTem + 1] = { (chave:match("^([^%-]+)") or chave), reg, reg }
        end
    end
    local chave = tostring(It.matsVersao)
    for _, q in ipairs(quemTem) do
        chave = chave .. "|" .. q[1]
        for linha in pairs(q[2]) do chave = chave .. linha .. ":" .. tostring(q[3][linha] or 0) .. ";" end
    end
    if matsCache and matsChave == chave then return matsCache end
    local t = {}
    local function marcar(id, linha, dono)
        if id and not t[id] and NOME_PROF[linha] then
            t[id] = dono == "" and NOME_PROF[linha] or (NOME_PROF[linha] .. " (" .. dono .. ")")
        end
    end
    for _, q in ipairs(quemTem) do
        local dono, profs, tetos = q[1], q[2], q[3]
        for linha in pairs(profs) do
            local txt = receitas[linha]
            local teto = tonumber(tetos[linha]) or 75
            local limite = teto + 75
            if type(txt) == "string" then
                for r in txt:gmatch("[^;]+") do
                    local f = {}
                    for v in (r .. ","):gmatch("([^,]*),") do f[#f + 1] = v end
                    if (tonumber(f[4]) or 0) <= limite then
                        for k = 9, #f, 2 do marcar(tonumber(f[k]), linha, dono) end
                    end
                end
            end
            for id in pairs(((MagoGuiaDB and MagoGuiaDB.matsProf) or {})[linha] or {}) do marcar(tonumber(id), linha, dono) end
        end
    end
    matsCache, matsChave = t, chave
    return t
end
It.MateriaisDasReceitas = function() return materiaisDasReceitas(minhasProfs()) end

-- Nome da sua profissao que usa este material, ou nil.
function It.ProfissaoQueUsa(i)
    if not i then return nil end
    if i.id then
        local tenho = minhasProfs()
        local ok, mats = pcall(materiaisDasReceitas, tenho)
        local quem = ok and mats and mats[i.id]
        if quem then return quem end
    end
    if i.classe ~= MERCADORIA then return nil end
    local lista = QUEM_USA[i.sub]
    if not lista then return nil end
    local tenho = minhasProfs()
    for _, linha in ipairs(lista) do
        if tenho[linha] then return NOME_PROF[linha] end
    end
    return nil
end

-- O mesmo, so pelo numero do item (para os avisos de alta e de queda).
function It.ProfissaoDoItem(id)
    if not id or not (C_Item and C_Item.GetItemInfoInstant) then return nil end
    local ok, _, _, _, _, _, classe, sub = pcall(C_Item.GetItemInfoInstant, id)
    if not ok or not classe then return nil end
    return It.ProfissaoQueUsa({ id = id, classe = classe, sub = sub })
end

------------------------------------------------------------------------
-- Classificacao de um item (para a dica e para as bolsas).
-- codigo: EQUIPAR, FUTURO, VENDER, LEILAO, GUARDAR ou nil.
------------------------------------------------------------------------
local classificarBase, so_preco, so_preco_texto

-- Receita/molde que o personagem ja aprendeu? (o jogo escreve "Ja conhecido" na dica)
local function receitaConhecida(link)
    local ti = C_TooltipInfo
    local conhecido = ITEM_SPELL_KNOWN
    if not ti or type(ti.GetHyperlink) ~= "function" or type(conhecido) ~= "string" or type(link) ~= "string" then return false end
    local ok, d = pcall(ti.GetHyperlink, link)
    if not ok or type(d) ~= "table" or type(d.lines) ~= "table" then return false end
    for _, l in ipairs(d.lines) do
        local t = l and l.leftText
        if type(t) == "string" and not secreto(t) and t == conhecido then return true end
    end
    return false
end
It.ReceitaConhecida = receitaConhecida

-- Aparencia (Transmog) que este personagem pode guardar na colecao e ainda nao tem.
-- Sem colecao no jogo, ou sem a informacao, devolve false (o Guia segue como antes).
function It.AparenciaNova(link)
    local T = C_TransmogCollection
    if not link or not T or not T.GetItemInfo then return false end
    local ok, aparencia, fonte = pcall(T.GetItemInfo, link)
    if not ok or not fonte then return false end
    if T.PlayerHasTransmogItemModifiedAppearance then
        local okH, tem = pcall(T.PlayerHasTransmogItemModifiedAppearance, fonte)
        if okH and tem then return false end
    end
    -- A mesma aparencia pode ja ter vindo de outro item.
    if aparencia and T.GetAllAppearanceSources and T.GetSourceInfo then
        local okA, fontes = pcall(T.GetAllAppearanceSources, aparencia)
        if okA and type(fontes) == "table" then
            for _, f in ipairs(fontes) do
                local okS, si = pcall(T.GetSourceInfo, f)
                if okS and type(si) == "table" and si.isCollected then return false end
            end
        end
    end
    -- Este personagem consegue guardar? (se o jogo disser que nao, vender nao perde nada)
    if T.PlayerCanCollectSource then
        local okC, temDados, pode = pcall(T.PlayerCanCollectSource, fonte)
        if okC and temDados and not pode then return false end
    end
    return true
end

local SAI_DA_BOLSA = { VENDER = true, LEILAO = true, DESENCANTAR = true }

-- Decisao unica (dica, Mercado, moedas e venda sozinha usam esta): item vinculado nao vai ao Leilao.
-- Itens que uma missao do seu diario pede ("5/14 Isomola de Golem"): nome -> nome da missao.
-- Le o diario no maximo a cada 2 s (a bolsa e classificada item por item).
local missaoCache, missaoQuando = nil, -99
local function limparObjetivo(t)
    t = t:gsub("^%s*%d+%s*/%s*%d+%s*", ""):gsub("%s*:?%s*%d+%s*/%s*%d+%s*$", "")
    return (t:gsub("^%s+", ""):gsub("%s+$", ""))
end
It._limparObjetivo = limparObjetivo
function It.LimparMissoes() missaoCache = nil end
function It.ItensDeMissao()
    local agora = GetTime and GetTime() or 0
    if missaoCache and agora - missaoQuando < 2 then return missaoCache end
    local t = {}
    local Q = C_QuestLog
    if Q and Q.GetNumQuestLogEntries and Q.GetInfo then
        local okN, n = pcall(Q.GetNumQuestLogEntries)
        for k = 1, (okN and tonumber(n)) or 0 do
            local okI, q = pcall(Q.GetInfo, k)
            if okI and type(q) == "table" and not q.isHeader and q.questID then
                local okO, objs = pcall(Q.GetQuestObjectives, q.questID)
                for _, o in ipairs((okO and type(objs) == "table") and objs or {}) do
                    if o.type == "item" and type(o.text) == "string" then
                        local nome = limparObjetivo(o.text)
                        if nome ~= "" then t[nome] = q.title or "missão" end
                    end
                end
            end
        end
    end
    missaoCache, missaoQuando = t, agora
    return t
end

function It.Classificar(link, nivel, vinculado)
    local codigo, texto, i = classificarBase(link, nivel)
    -- Item que uma missao sua ainda pede: nunca manda vender.
    if i and i.nome and codigo and codigo ~= "GUARDAR" then
        local okM, m = pcall(It.ItensDeMissao)
        local missao = okM and m and m[i.nome]
        if missao then return "GUARDAR", "|cffffd100item de missão|r  |cff8a857c(" .. missao .. ")|r", i end
    end
    -- Aparencia que falta na colecao: nao vende sozinho. A pessoa veste uma vez (fica salva) e decide.
    if codigo and SAI_DA_BOLSA[codigo] and ns.Ligado and ns.Ligado("aparencias") and It.AparenciaNova(link) then
        return "GUARDAR", "|cffd8b4feaparência nova|r  |cff8a857c(vista uma vez para guardar na coleção)|r", i
    end
    if vinculado and i and codigo == "PRECO" then return so_preco(i, link, true) end
    if vinculado and i and (codigo == "LEILAO" or codigo == "BANCO") then
        if (i.preco or 0) <= 0 then return nil, nil, i end
        return "VENDER", (ns.Dinheiro and ns.Dinheiro.Moedas(i.preco) or "") .. "  |cff8a857c(vinculado: não vai ao Leilão)|r", i
    end
    return codigo, texto, i
end

-- Itens de usar (pocao, comida, pergaminho, receita, gema...): so mostra quanto vale.
-- Nao recomenda vender e nunca entra na venda (PRECO nao e VENDER nem LIXO).
so_preco = function(i, link, vinculado)
    local Din = ns.Dinheiro
    if not Din or type(Din.Moedas) ~= "function" then return nil, nil, i end
    if It.UsadoMuito and It.UsadoMuito(i.id) then
        local _, valor = so_preco_texto(i, link, vinculado, Din)
        return "GUARDAR", "usado com frequência" .. (valor and (", vale " .. valor) or ""), i
    end
    local codigo, valor = so_preco_texto(i, link, vinculado, Din)
    return codigo, valor, i
end

-- Texto do preco de um item de usar: Leilao e NPC (vinculado: so NPC).
so_preco_texto = function(i, link, vinculado, Din)
    local loja = i.preco or 0
    local leilao
    if not vinculado and type(Din.Leilao) == "function" then
        local ok, v = pcall(Din.Leilao, i.id, link)
        if ok then leilao = v end
    end
    -- Preco por unidade: em pilha diz "cada" (o jogo mostra o NPC da pilha toda).
    local cada = (type(i.pilha) == "number" and i.pilha > 1) and " cada" or ""
    if cada == "" and C_Item and C_Item.GetItemMaxStackCount then
        local okP, pilha = pcall(C_Item.GetItemMaxStackCount, i.id)
        if okP and type(pilha) == "number" and pilha > 1 then cada = " cada" end
    end

    if leilao and leilao > 0 then
        -- O que paga mais vem primeiro, com o lugar escrito.
        if loja > 0 and loja >= leilao then
            return "PRECO", Din.Moedas(loja) .. cada .. " no NPC  |cff8a857c(Leilão " .. Din.Moedas(leilao) .. ")|r"
        end
        if loja > 0 then return "PRECO", Din.Moedas(leilao) .. cada .. " no Leilão  |cff8a857c(NPC " .. Din.Moedas(loja) .. ")|r" end
        return "PRECO", Din.Moedas(leilao) .. cada .. " no Leilão"
    end
    if loja > 0 then return "PRECO", Din.Moedas(loja) .. cada .. " no NPC" end
    return nil, nil
end

classificarBase = function(link, nivel)
    local i = info(link)
    if not i then return nil end
    nivel = nivel or 1
    local semValor = (i.preco or 0) <= 0

    -- Voce marcou como lixo: manda direto para o NPC (antes de qualquer outra conta).
    if It.EhLixo(i.id) and ns.Ligado and ns.Ligado("lixo_alt") then
        if semValor then return "LIXO", "|cff8a857cNPC não compra|r", i end
        return "LIXO", (ns.Dinheiro and ns.Dinheiro.Moedas(i.preco) or "") .. "  |cff8a857c(Alt + clique desmarca)|r", i
    end

    local Din = ns.Dinheiro
    local function onde(motivo)
        if Din then
            local c, t = Din.OndeVender(i, link, motivo)
            if c then return c, t, i end
            return nil, nil, i
        end
        if semValor then return nil end
        return "VENDER", motivo, i
    end

    if i.qualidade == 0 then
        if semValor then return nil end
        return "VENDER", (Din and Din.Moedas(i.preco) or ""), i
    end

    -- Material da sua profissao: guarde (vale para todas as classes).
    local prof = It.ProfissaoQueUsa(i)
    if prof then
        -- Nao da mais ponto em nenhuma receita (nem nas que faltam aprender): pode vender.
        -- (Material de outro personagem seu: este personagem nao sabe se ainda da ponto la; guarda.)
        if not prof:find("(", 1, true) and ns.Ligado and ns.Ligado("material_velho") and Din and Din.MaterialAindaSobe then
            local ok, sobe = pcall(Din.MaterialAindaSobe, i.id)
            if ok and sobe == false then return onde("Não sobe mais " .. prof .. ".") end
        end
        return "GUARDAR", prof, i
    end

    -- Molde/receita: da sua profissao e ainda nao aprendido = guarde e aprenda; senao, Leilao ou NPC.
    if i.classe == RECEITA then
        local linha = PROF_DA_RECEITA[i.sub]
        local tenho = minhasProfs()
        -- Livro/tipo desconhecido, ou o Guia nao conseguiu ler suas profissoes: so o preco (nunca vende).
        if not linha or not next(tenho) then return so_preco(i, link) end
        if tenho[linha] and not receitaConhecida(link) then
            return "GUARDAR", "aprenda (" .. (NOME_PROF[linha] or "sua profissão") .. ")", i
        end
        if tenho[linha] then return onde("Você já sabe.") end
        return onde(nil)
    end

    local usa = classeUsa(i)
    if usa == false then
        local tipo = (i.classe == ARMA) and "esta arma." or "esta armadura."
        return onde((NOME_CLASSE[minhaClasse() or ""] or "Sua classe") .. " não usa " .. tipo)
    end
    if usa == "depois" then
        -- Malha/placa antes do nivel 40: perto do 40, guarda se for melhor; antes disso, vende.
        local pesada = (i.sub == 4) and "placa" or "malha"
        if nivel >= 36 then
            local melhor, nomeLugar = comparar(i, link)
            if melhor then return "FUTURO", nomeLugar .. ", " .. pesada .. " no nível 40", i end
        end
        return onde("Você só veste " .. pesada .. " no nível 40.")
    end
    if usa == true then
        local melhor, nomeLugar, atual, obs = comparar(i, link)
        if obs or not nomeLugar then return nil, nil, i end
        if melhor then
            if (i.nivelReq or 0) > nivel then
                return "FUTURO", nomeLugar .. ", nível " .. i.nivelReq, i
            end
            if i.classe == ARMA and not treinouArma(i.sub) then
                return "FUTURO", "aprenda " .. (NOME_TIPO_ARMA[i.sub] or "esta arma") .. " no mestre de armas", i
            end
            return "EQUIPAR", nomeLugar, i
        end
        return onde("Pior que o seu (" .. nomeLugar .. ").")
    end

    if i.classe == BOLSA then
        return nil, nil, i
    end
    if i.classe == MERCADORIA and QUEM_USA[i.sub] then
        return onde("Você não usa.")
    end
    if i.classe == MERCADORIA then return onde(nil) end
    return so_preco(i, link)
end

------------------------------------------------------------------------
-- Varredura das bolsas.
------------------------------------------------------------------------
local function lerEspaco(bolsa, espaco)
    local cc = C_Container
    if not cc then return nil end
    local ok, d = chamar(cc.GetContainerItemInfo, bolsa, espaco)
    if not ok or type(d) ~= "table" then return nil end
    local link = d.hyperlink
    if not link or secreto(link) then return nil end
    return link, d.stackCount or 1, d.hasNoValue, d.itemID, d.isBound
end

function It.Analisar(nivel)
    It.carregando = false
    local r = { equipar = {}, futuro = {}, vender = {}, leilao = {}, desencantar = {}, banco = {}, bolsas = {}, livres = 0, total = 0, valorVenda = 0 }
    local cc = C_Container
    if not cc or type(cc.GetContainerNumSlots) ~= "function" then return r end

    local vagaBolsa = false
    for b = 1, 4 do
        local ok, n = pcall(cc.GetContainerNumSlots, b)
        if ok and n == 0 then vagaBolsa = true end
    end

    for bolsa = 0, 4 do
        local ok, n = pcall(cc.GetContainerNumSlots, bolsa)
        n = (ok and type(n) == "number") and n or 0
        r.total = r.total + n
        for espaco = 1, n do
            local link, qtd, semValor, _, vinculado = lerEspaco(bolsa, espaco)
            if not link then
                r.livres = r.livres + 1
            else
                local codigo, texto, i = It.Classificar(link, nivel, vinculado)
                local item = { bolsa = bolsa, espaco = espaco, link = link, qtd = qtd,
                    nome = i and i.nome or "?", textura = i and i.textura, texto = texto,
                    id = i and i.id, qualidade = i and i.qualidade, lojaCada = i and i.preco or 0 }
                if codigo == "LEILAO" and ns.Dinheiro and i then
                    local liq, _, _, bruto = ns.Dinheiro.Leilao(i.id, link)
                    item.leilaoCada, item.leilaoBruto = liq, bruto
                elseif codigo == "DESENCANTAR" and ns.Dinheiro and i then
                    item.desencanto = ns.Dinheiro.Desencanto(i, link)
                elseif codigo == "BANCO" and ns.Dinheiro and i then
                    local liq, _, _, bruto = ns.Dinheiro.Leilao(i.id, link)
                    local g = ns.Dinheiro.Giro(i.id)
                    item.leilaoCada, item.leilaoBruto = liq, bruto
                    item.normalCada = g and ns.Dinheiro.Liquido(g.normal) or 0
                end
                if codigo == "EQUIPAR" then
                    r.equipar[#r.equipar + 1] = item
                elseif codigo == "FUTURO" then
                    r.futuro[#r.futuro + 1] = item
                elseif (codigo == "VENDER" or codigo == "LIXO") and not semValor then
                    item.lixo = codigo == "LIXO"
                    r.vender[#r.vender + 1] = item
                    r.valorVenda = r.valorVenda + (i.preco or 0) * (qtd or 1)
                elseif codigo == "LEILAO" then
                    r.leilao[#r.leilao + 1] = item
                elseif codigo == "DESENCANTAR" then
                    r.desencantar[#r.desencantar + 1] = item
                elseif codigo == "BANCO" then
                    r.banco[#r.banco + 1] = item
                end
                if vagaBolsa and i and i.classe == BOLSA and i.sub == 0 then
                    r.bolsas[#r.bolsas + 1] = item
                end
            end
        end
    end
    It.ultima = r
    return r
end

------------------------------------------------------------------------
-- Linha na dica do jogo (bolsa, saque, recompensa de missao, comerciante...).
------------------------------------------------------------------------
-- Cada decisao tem uma cor so: a palavra na dica e o contorno da janelinha usam a mesma.
local COR_DECISAO = {
    VENDER = { 0.30, 0.85, 0.40 },       -- verde: comerciante
    LEILAO = { 1.00, 0.78, 0.25 },       -- dourado: Leilao
    DESENCANTAR = { 0.75, 0.50, 1.00 },  -- lilas
    EQUIPAR = { 0.35, 0.70, 1.00 },      -- azul
    FUTURO = { 0.80, 0.80, 0.85 },       -- prata: guardar
    GUARDAR = { 0.80, 0.80, 0.85 },
    BANCO = { 0.35, 0.85, 0.85 },        -- turquesa: guarde no banco e espere o preco voltar
    LIXO = { 0.90, 0.35, 0.25 },         -- vermelho-tijolo: voce marcou como lixo
    PRECO = { 0.85, 0.80, 0.70 },        -- creme: so o valor, sem recomendar nada
}
local ROTULO = { VENDER = "VENDA NO NPC", LEILAO = "VENDA NO LEILÃO", DESENCANTAR = "DESENCANTE", EQUIPAR = "EQUIPAR",
    FUTURO = "GUARDAR", GUARDAR = "GUARDAR", BANCO = "GUARDE NO BANCO", LIXO = "LIXO", PRECO = "VALE" }
local function hex(c) return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255)) end
local CORES = {}
for k, c in pairs(COR_DECISAO) do CORES[k] = hex(c) .. ROTULO[k] .. "|r" end
COR_DECISAO.PRECO = nil   -- so o valor: a palavra tem cor, mas o contorno da dica fica como o jogo deixou

-- Contorno colorido: guarda a cor original e devolve quando a dica e limpa.
local corOriginal, ganchos = {}, {}
local function bordaDe(tooltip)
    local n = tooltip.NineSlice
    if n and type(n.SetBorderColor) == "function" then return n end
    return nil
end

local function restaurarBorda(tooltip)
    local orig = corOriginal[tooltip]
    if not orig then return end
    corOriginal[tooltip] = nil
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    local n = bordaDe(tooltip)
    if n then
        pcall(n.SetBorderColor, n, orig[1], orig[2], orig[3], orig[4])
        if orig.fundo and type(n.SetCenterColor) == "function" then
            local f = orig.fundo
            pcall(n.SetCenterColor, n, f[1], f[2], f[3], f[4])
        end
    end
end

local function pintarBorda(tooltip, c)
    local n = bordaDe(tooltip)
    if not n then return end
    if not corOriginal[tooltip] then
        local r, g, b, a = 1, 1, 1, 1
        if type(n.GetBorderColor) == "function" then
            local ok, r2, g2, b2, a2 = pcall(n.GetBorderColor, n)
            if ok and type(r2) == "number" then r, g, b, a = r2, g2, b2, a2 or 1 end
        end
        corOriginal[tooltip] = { r, g, b, a }
        if type(n.GetCenterColor) == "function" then
            local ok, r3, g3, b3, a3 = pcall(n.GetCenterColor, n)
            if ok and type(r3) == "number" then corOriginal[tooltip].fundo = { r3, g3, b3, a3 or 0.9 } end
        end
    end
    if not ganchos[tooltip] and tooltip.HookScript then
        ganchos[tooltip] = true
        pcall(tooltip.HookScript, tooltip, "OnTooltipCleared", restaurarBorda)
        pcall(tooltip.HookScript, tooltip, "OnHide", restaurarBorda)
    end
    pcall(n.SetBorderColor, n, c[1], c[2], c[3], 1)
    -- Fundo inteiro tingido com a cor da decisao, mantendo a transparencia original.
    local f = corOriginal[tooltip].fundo
    if f and type(n.SetCenterColor) == "function" then
        pcall(n.SetCenterColor, n, c[1] * 0.28, c[2] * 0.28, c[3] * 0.28, f[4])
    end
end

local dicaVinculada
-- A dica mostra "Vinculado"? (le as linhas que o jogo montou; o item da bolsa tambem e conferido pelo lugar)
local VINCULOS = {}
for _, nome in ipairs({ "ITEM_SOULBOUND", "ITEM_ACCOUNTBOUND", "ITEM_BNETACCOUNTBOUND", "ITEM_BIND_QUEST", "ITEM_ACCOUNTBOUND_UNTIL_EQUIP" }) do
    local t = _G[nome]
    if type(t) == "string" then VINCULOS[t] = true end
end
if not next(VINCULOS) then VINCULOS["Vinculado"] = true; VINCULOS["Soulbound"] = true end
dicaVinculada = function(tooltip, data)
    if data and type(data.lines) == "table" then
        for k = 1, math.min(6, #data.lines) do
            local l = data.lines[k]
            local t = l and l.leftText
            if type(t) == "string" and not secreto(t) and VINCULOS[t] then return true end
        end
    end
    -- Item na bolsa: pergunta ao jogo pelo lugar dele.
    local dono = tooltip and tooltip.GetOwner and tooltip:GetOwner()
    if dono and type(dono.GetBagID) == "function" and C_Container then
        local okB, bolsa = pcall(dono.GetBagID, dono)
        local okE, espaco = pcall(dono.GetID, dono)
        if okB and okE then
            local ok, d = pcall(C_Container.GetContainerItemInfo, bolsa, espaco)
            if ok and type(d) == "table" and d.isBound then return true end
        end
    end
    return false
end

local function naDica(tooltip, data)
    if not tooltip or (tooltip.IsForbidden and tooltip:IsForbidden()) then return end
    if not ns.Ligado or not ns.Ligado("dicas_itens") then return end
    local link
    if tooltip.GetItem then
        local ok, _, l = pcall(tooltip.GetItem, tooltip)
        if ok then link = l end
    end
    if (not link or secreto(link)) and data and data.id and not secreto(data.id) then link = data.id end
    if not link or secreto(link) then return end
    local okN, nivel = chamar(UnitLevel, "player")
    local ok, codigo, texto = pcall(It.Classificar, link, okN and nivel or 1, dicaVinculada(tooltip, data))
    if not ok or not codigo then return end
    tooltip:AddLine("|cffd4aa55Guia Forever:|r " .. (CORES[codigo] or codigo) .. "  " .. texto, 1, 1, 1, true)
    if COR_DECISAO[codigo] and ns.Ligado("dica_borda") then pintarBorda(tooltip, COR_DECISAO[codigo]) end
end

-- Linha "onde esta": so aparece se voce tem o item em outro lugar alem da bolsa de agora.
local function linhaOnde(tooltip, data)
    if not tooltip or (tooltip.IsForbidden and tooltip:IsForbidden()) then return end
    if not (ns.Ligado and ns.Ligado("dica_onde")) or not (ns.Recordes and ns.Recordes.Onde) then return end
    local id = data and data.id
    if not id or secreto(id) or type(id) ~= "number" then return end
    local ok, o = pcall(ns.Recordes.Onde, id)
    if not ok or not o or not o.fora or #o.partes == 0 then return end
    tooltip:AddLine("|cff8a857cVocê tem " .. o.total .. ": " .. table.concat(o.partes, ", ") .. "|r", 1, 1, 1, true)
end

function It.InstalarDica()
    if It.dicaInstalada then return end
    if TooltipDataProcessor and type(TooltipDataProcessor.AddTooltipPostCall) == "function"
        and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        local ok = pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, naDica)
        pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, linhaOnde)
        It.dicaInstalada = ok
    end
end

------------------------------------------------------------------------
-- Botao no comerciante: vende o que esta marcado como VENDER, um por vez.
------------------------------------------------------------------------
local botao
local vendendo = false

local function dizer(t)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Guia Forever|r: " .. t) end
end

local function moedas(cobre)
    local o = math.floor(cobre / 10000)
    local p = math.floor((cobre % 10000) / 100)
    local c = cobre % 100
    local partes = {}
    if o > 0 then partes[#partes + 1] = o .. " de ouro" end
    if p > 0 then partes[#partes + 1] = p .. " de prata" end
    if c > 0 or #partes == 0 then partes[#partes + 1] = c .. " de cobre" end
    return table.concat(partes, ", ")
end
It.Moedas = moedas

-- NPC aberto de verdade: o evento do jogo E a janela na tela (vender longe do NPC usaria/equiparia o item).
local npcAberto = false
do
    local ev = CreateFrame and CreateFrame("Frame")
    if ev then
        pcall(ev.RegisterEvent, ev, "MERCHANT_SHOW")
        pcall(ev.RegisterEvent, ev, "MERCHANT_CLOSED")
        ev:SetScript("OnEvent", function(_, evento) npcAberto = evento == "MERCHANT_SHOW" end)
    end
end
function It.MarcarNPC(aberto) npcAberto = aberto and true or false end

local function comercianteAberto()
    return npcAberto and MerchantFrame and MerchantFrame.IsShown and MerchantFrame:IsShown() and true or false
end

-- Quantos itens o clique vende de verdade (mesma regra do venderTudo).
local function podeVender(item)
    if item.lixo or item.qualidade == 0 then return true end
    local temPrecos = ns.Dinheiro and ns.Dinheiro.TemPrecos and ns.Dinheiro.TemPrecos()
    return temPrecos and true or false
end

-- Venda sozinha: so o cinza e o que voce marcou (o resto so se a opcao estiver ligada).
local function filaAuto(r)
    local fila = {}
    local tudo = ns.Ligado and ns.Ligado("venda_auto_guia")
    for _, item in ipairs((r and r.vender) or {}) do
        if item.lixo or item.qualidade == 0 or (tudo and podeVender(item)) then fila[#fila + 1] = item end
    end
    return fila
end
It.FilaAuto = filaAuto

local function filaVenda(r)
    local fila = {}
    for _, item in ipairs((r and r.vender) or {}) do if podeVender(item) then fila[#fila + 1] = item end end
    return fila
end

-- O que as moedas vendem de verdade: quantos e quanto rende (o texto do Guia usa o mesmo numero do botao).
function It.ResumoVenda(r)
    local fila = filaVenda(r or It.ultima)
    local valor = 0
    for _, item in ipairs(fila) do valor = valor + (item.lojaCada or 0) * (item.qtd or 1) end
    return #fila, valor
end

function It.AtualizarBotao()
    if not botao then return end
    local fila = filaVenda(It.ultima)
    local n = #fila
    botao.num:SetText(n > 0 and tostring(n) or "")
    botao.icone:SetDesaturated(n == 0)
    botao.icone:SetAlpha(n > 0 and 1 or 0.45)
    botao.n = n
end

------------------------------------------------------------------------
-- Fiscal das vendas: anota cada venda do Guia no NPC e depois compara com o Leilao.
-- Guarda 30 dias (no maximo 400 vendas). Nao mexe em nada: so anota e mostra em /guia fiscal.
------------------------------------------------------------------------
local FISCAL_DIAS, FISCAL_MAX = 30, 400
local function agoraF() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end

-- Preco liquido (ja sem a taxa do Leilao) em que o Guia confia; nil se nao sabe.
local function leilaoConfiavel(id)
    local Din = ns.Dinheiro
    if not (Din and type(Din.Leilao) == "function") then return nil end
    local ok, liq, _, confiavel = pcall(Din.Leilao, id)
    if ok and confiavel and type(liq) == "number" and liq > 0 then return liq end
    return nil
end

-- Preco do Leilao que da para acreditar contra o NPC: mais de 20x o NPC so vale se o item gira
-- (o robo viu vender). Senao e preco pedido que ninguem paga (ex.: Veste do Aprendiz a 3o, NPC 1c).
local function crivel(id, leilao, npcCada)
    local Din = ns.Dinheiro
    if Din and Din.PrecoCrivel then return Din.PrecoCrivel(id, leilao, npcCada) end
    -- Sem a regra do Dinheiro: a mesma conta, so pelo giro.
    if not leilao or not npcCada or npcCada <= 0 or leilao <= npcCada * 20 then return true end
    local g = Din and Din.Giro and Din.Giro(id)
    return g ~= nil and (g.giro or 0) > 0
end
It.PrecoCrivel = crivel

function It.AnotarVenda(id, nome, qtd, npcCada, lixo)
    if not id or not (ns.Ligado and ns.Ligado("fiscal")) or type(MagoGuiaDB) ~= "table" then return end
    local l = MagoGuiaDB.fiscal
    if type(l) ~= "table" then l = {}; MagoGuiaDB.fiscal = l end
    local agora = agoraF()
    local lei = leilaoConfiavel(id)
    if not crivel(id, lei, npcCada) then lei = nil end
    l[#l + 1] = { id = id, n = nome, q = qtd or 1, npc = npcCada or 0, lei = lei, t = agora, lixo = lixo or nil }
    local corte = agora - FISCAL_DIAS * 86400
    while #l > 0 and ((l[1].t or 0) < corte or #l > FISCAL_MAX) do table.remove(l, 1) end
end

-- Linhas do relatorio. "Errou" = hoje o Leilao paga pelo menos 20% (e 5 cobre) a mais que o NPC pagou.
function It.RelatorioFiscal()
    -- Na janela: moedas com cor (o resto do Guia usa assim), no chat antigo era "de cobre".
    local moedas = (ns.Dinheiro and ns.Dinheiro.Moedas) or moedas
    local l = (type(MagoGuiaDB) == "table" and MagoGuiaDB.fiscal) or {}
    if #l == 0 then return { "Fiscal: nenhuma venda do Guia anotada ainda. Ela começa a contar a partir de agora." } end
    local itens, ordem = {}, {}
    local total, npcTotal = 0, 0
    for _, v in ipairs(l) do
        local x = itens[v.id]
        if not x then x = { id = v.id, n = v.n, q = 0, npc = 0, naHora = 0, lixo = v.lixo }; itens[v.id] = x; ordem[#ordem + 1] = x end
        x.q = x.q + (v.q or 1)
        x.npc = x.npc + (v.npc or 0) * (v.q or 1)
        if v.lei and v.lei > (v.npc or 0) and crivel(v.id, v.lei, v.npc) then x.naHora = x.naHora + (v.lei - (v.npc or 0)) * (v.q or 1) end
        total = total + (v.q or 1); npcTotal = npcTotal + (v.npc or 0) * (v.q or 1)
    end
    local comPreco, acertos, leilaoTotal, erros, foraNormal = 0, 0, 0, {}, 0
    for _, x in ipairs(ordem) do
        local hoje = leilaoConfiavel(x.id)
        if hoje and not crivel(x.id, hoje, x.npc / math.max(x.q, 1)) then
            hoje, foraNormal = nil, foraNormal + 1
        end
        if hoje then
            comPreco = comPreco + 1
            local cada = x.npc / math.max(x.q, 1)
            leilaoTotal = leilaoTotal + hoje * x.q
            if hoje >= cada * 1.2 and hoje - cada >= 5 then
                x.perda = (hoje - cada) * x.q; x.hoje = hoje; x.cada = cada
                erros[#erros + 1] = x
            else
                acertos = acertos + 1
            end
        end
    end
    table.sort(erros, function(a, b) return a.perda > b.perda end)
    local t = {}
    t[#t + 1] = "Nos últimos " .. FISCAL_DIAS .. " dias o Guia vendeu " .. total .. (total == 1 and " item" or " itens") .. " no NPC por " .. moedas(math.floor(npcTotal)) .. "."
    if comPreco == 0 then
        t[#t + 1] = "Ainda sem preço do Leilão para comparar. Abra o Leilão ou espere os preços chegarem."
        return t
    end
    t[#t + 1] = "Acertou em " .. acertos .. " de " .. comPreco .. " itens com preço no Leilão hoje."
        .. (foraNormal > 0 and ("\n|cff8a857c" .. foraNormal .. (foraNormal == 1 and " item ficou" or " itens ficaram") .. " de fora: anunciado caro no Leilão, mas ninguém compra.|r") or "")
    if #erros == 0 then
        t[#t + 1] = "Nenhuma venda teria rendido bem mais no Leilão. Decisões compensaram."
        return t
    end
    local perdaTotal = 0
    for _, x in ipairs(erros) do perdaTotal = perdaTotal + x.perda end
    t[#t + 1] = "No Leilão de hoje (já sem a taxa), estas renderiam " .. moedas(math.floor(perdaTotal)) .. " a mais:"
    for k = 1, math.min(5, #erros) do
        local x = erros[k]
        local nome = x.n
        if not nome and C_Item and C_Item.GetItemInfo then local ok, nm = pcall(C_Item.GetItemInfo, x.id); if ok then nome = nm end end
        t[#t + 1] = "  " .. (nome or ("item " .. x.id)) .. " x" .. x.q .. ":  NPC " .. moedas(math.floor(x.cada)) .. " · Leilão hoje " .. moedas(x.hoje)
            .. "  |cff66ff66+" .. moedas(math.floor(x.perda)):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. "|r"
            .. ((x.lixo or x.naHora > 0) and ("\n      |cff8a857c" .. (x.lixo and "você marcou como lixo" or "já valia mais no Leilão na hora") .. "|r") or "")
    end
    if #erros > 5 then t[#t + 1] = "  e mais " .. (#erros - 5) .. "." end
    return t
end

local function vender(fila, sozinho)
    if vendendo or #fila == 0 then return end
    vendendo = true
    local vendidos, total = 0, 0
    local i = 0
    local function passo()
        i = i + 1
        local item = fila[i]
        local emCombate = InCombatLockdown and InCombatLockdown()
        if not item or emCombate or not comercianteAberto() or (ns.Ligado and not ns.Ligado(sozinho and "venda_auto" or "vender")) then
            vendendo = false
            if vendidos > 0 then
                dizer((sozinho and "Vendi sozinho " or "Vendi ") .. vendidos .. (vendidos == 1 and " item" or " itens") .. " por " .. moedas(total) .. ". Errou? A aba Recomprar do NPC devolve.")
            end
            if ns.Pedir then ns.Pedir("bolsas", 0.3) end
            if C_Timer then C_Timer.After(0.4, function() It.Recontar() end) end
            return
        end
        local link = lerEspaco(item.bolsa, item.espaco)
        if link == item.link then
            local inf = info(link)
            pcall(C_Container.UseContainerItem, item.bolsa, item.espaco)
            vendidos = vendidos + 1
            total = total + ((inf and inf.preco) or 0) * (item.qtd or 1)
            if inf then pcall(It.AnotarVenda, inf.id, inf.nome, item.qtd or 1, inf.preco or 0, item.lixo) end
        end
        if C_Timer then C_Timer.After(0.2, passo) else passo() end
    end
    passo()
end

local function venderTudo()
    if vendendo then return end
    local okN, nivel = chamar(UnitLevel, "player")
    local r = It.Analisar(okN and nivel or 1)
    -- Sem precos carregados, so vende item cinza e lixo marcado (nada de valor vai embora por engano).
    local fila = filaVenda(r)
    It.AtualizarBotao()
    if #fila == 0 then dizer("Nada para vender agora.") return end
    vender(fila, false)
end

-- Ao abrir o NPC: vende sozinho o cinza e o lixo marcado.
function It.VenderSozinho()
    if vendendo or not (ns.Ligado and ns.Ligado("venda_auto")) or not comercianteAberto() then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local okN, nivel = chamar(UnitLevel, "player")
    local r = It.Analisar(okN and nivel or 1)
    vender(filaAuto(r), true)
end

-- Reconta o botao depois que a bolsa muda com o NPC aberto (vendeu, comprou, recomprou).
function It.Recontar()
    if not (botao and botao:IsShown() and comercianteAberto()) or vendendo then return end
    local okN, nivel = chamar(UnitLevel, "player")
    It.Analisar(okN and nivel or 1)
    It.AtualizarBotao()
end

local ICONE_VENDER = "Interface\\Icons\\INV_Misc_Coin_02"

-- Quadradinho com icone de moedas, do tamanho do botao "Vender lixo" do jogo e ao lado dele.
local function posicionar(b)
    b:ClearAllPoints()
    local lixo = _G.MerchantSellAllJunkButton
    if lixo and lixo.IsShown and lixo:IsShown() then
        local okW, w = pcall(lixo.GetWidth, lixo)
        local tam = (okW and type(w) == "number" and w > 10) and w or 32
        b:SetSize(tam, tam)
        b:SetPoint("RIGHT", lixo, "LEFT", -6, 0)
        pcall(b.SetFrameLevel, b, (lixo:GetFrameLevel() or 1) + 1)
    else
        b:SetSize(32, 32)
        local reparo = _G.MerchantRepairItemButton
        if reparo and reparo.IsShown and reparo:IsShown() then
            b:SetPoint("RIGHT", reparo, "LEFT", -6, 0)
        else
            b:SetPoint("BOTTOMLEFT", MerchantFrame, "BOTTOMLEFT", 16, 34)
        end
    end
    -- Na aba Recomprar o jogo esconde o botao de lixo: o Guia some junto.
    local aba = MerchantFrame and MerchantFrame.selectedTab
    b:SetShown(aba ~= 2)
end
It.Posicionar = function() if botao and ns.Ligado and ns.Ligado("vender") and comercianteAberto() then posicionar(botao) end end

function It.MostrarBotao()
    if not MerchantFrame then return end
    if not botao then
        local ok, b = pcall(CreateFrame, "Button", "MagoGuiaVender", MerchantFrame)
        if not ok or not b then return end
        botao = b
        b.icone = b:CreateTexture(nil, "ARTWORK")
        b.icone:SetAllPoints()
        b.icone:SetTexture(ICONE_VENDER)
        b.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local borda = CreateFrame("Frame", nil, b)
        borda:SetPoint("TOPLEFT", -1, 1)
        borda:SetPoint("BOTTOMRIGHT", 1, -1)
        local E = ns.Janela and ns.Janela.estilo
        if E then E.moldura(borda, 0.86, 0.66, 0.24, 1) end
        local brilho = b:CreateTexture(nil, "HIGHLIGHT")
        brilho:SetAllPoints()
        brilho:SetColorTexture(1, 1, 1, 0.18)
        b.num = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        b.num:SetPoint("BOTTOMRIGHT", -2, 2)
        b:SetScript("OnClick", venderTudo)
        b:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local fila = filaVenda(It.ultima)
            if #fila > 0 then
                local valor = 0
                for _, item in ipairs(fila) do valor = valor + (item.lojaCada or 0) * (item.qtd or 1) end
                GameTooltip:AddLine("Vender o que não serve")
                GameTooltip:AddLine(#fila .. (#fila == 1 and " item, " or " itens, ") .. moedas(valor), 1, 1, 1)
                for k, item in ipairs(fila) do
                    if k > 15 then GameTooltip:AddLine("e mais " .. (#fila - 15) .. "...", 0.7, 0.7, 0.7) break end
                    GameTooltip:AddLine(item.link .. ((item.qtd or 1) > 1 and (" x" .. item.qtd) or ""), 1, 1, 1)
                end
                GameTooltip:AddLine("Errou? A aba Recomprar devolve.", 0.6, 0.6, 0.6)
            else
                GameTooltip:AddLine("Nada para vender")
                GameTooltip:AddLine("O Guia não achou nada que só sirva para o NPC.", 1, 1, 1, true)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        local ev = CreateFrame("Frame")
        pcall(ev.RegisterEvent, ev, "BAG_UPDATE_DELAYED")
        local agendado = false
        ev:SetScript("OnEvent", function()
            if agendado or not C_Timer then return end
            agendado = true
            C_Timer.After(0.3, function() agendado = false; It.Recontar() end)
        end)
    end
    local okN, nivel = chamar(UnitLevel, "player")
    It.Analisar(okN and nivel or 1)
    It.AtualizarBotao()
    if ns.Ligado("vender") then posicionar(botao) else botao:Hide() end
end

------------------------------------------------------------------------
-- Alt + clique na bolsa marca/desmarca lixo, e um X vermelho no icone mostra o que esta marcado.
------------------------------------------------------------------------
local MARCA_LIXO = "Interface\\RaidFrame\\ReadyCheck-NotReady"

local function botoesDaBolsa()
    local lista = {}
    local function deQuadro(q)
        if not (q and q.IsShown and q:IsShown()) then return end
        if type(q.EnumerateValidItems) == "function" then
            local ok = pcall(function() for _, b in q:EnumerateValidItems() do lista[#lista + 1] = b end end)
            if ok then return end
        end
        local nome = q.GetName and q:GetName()
        for k = 1, 40 do
            local b = nome and _G[nome .. "Item" .. k]
            if b then lista[#lista + 1] = b end
        end
    end
    deQuadro(_G.ContainerFrameCombinedBags)
    for k = 1, (NUM_CONTAINER_FRAMES or 13) do deQuadro(_G["ContainerFrame" .. k]) end
    return lista
end

local function lugarDoBotao(b)
    if not (b and type(b.GetBagID) == "function") then return nil end
    local okB, bolsa = pcall(b.GetBagID, b)
    local okE, espaco = pcall(b.GetID, b)
    if okB and okE and type(bolsa) == "number" and type(espaco) == "number" then return bolsa, espaco end
    return nil
end

function It.PintarMarcas()
    local ligado = ns.Ligado and ns.Ligado("lixo_alt")
    for _, b in ipairs(botoesDaBolsa()) do
        local bolsa, espaco = lugarDoBotao(b)
        local id
        if ligado and bolsa and C_Container then
            local ok, d = pcall(C_Container.GetContainerItemInfo, bolsa, espaco)
            id = ok and type(d) == "table" and d.itemID or nil
        end
        local marcado = id and It.EhLixo(id)
        if marcado and not b.guiaLixo then
            b.guiaLixo = b:CreateTexture(nil, "OVERLAY", nil, 7)
            b.guiaLixo:SetSize(14, 14)
            b.guiaLixo:SetPoint("TOPLEFT", 1, -1)
            b.guiaLixo:SetTexture(MARCA_LIXO)
        end
        if b.guiaLixo then b.guiaLixo:SetShown(marcado and true or false) end
    end
end

local pintarAgendado = false
local function pedirPintura()
    if pintarAgendado or not C_Timer then return end
    pintarAgendado = true
    C_Timer.After(0.1, function() pintarAgendado = false; pcall(It.PintarMarcas) end)
end
It.PedirPintura = pedirPintura

-- Onde o Alt + clique aconteceu: a bolsa e o espaco.
local function lugarDoClique(itemLocation)
    if type(itemLocation) == "table" and itemLocation.IsBagAndSlot then
        local ok, eh = pcall(itemLocation.IsBagAndSlot, itemLocation)
        if ok and eh then
            local okL, b, e = pcall(itemLocation.GetBagAndSlot, itemLocation)
            if okL then return b, e end
        end
    end
    local foco
    if type(GetMouseFoci) == "function" then
        local ok, t = pcall(GetMouseFoci)
        foco = ok and type(t) == "table" and t[1] or nil
    elseif type(GetMouseFocus) == "function" then
        local ok, f = pcall(GetMouseFocus)
        foco = ok and f or nil
    end
    -- So vale um botao que esteja mesmo dentro de uma janela de bolsa.
    if foco and type(foco.GetBagID) == "function" then
        local pai = foco.GetParent and foco:GetParent()
        local ok = pai == _G.ContainerFrameCombinedBags
        for k = 1, (NUM_CONTAINER_FRAMES or 13) do ok = ok or pai == _G["ContainerFrame" .. k] end
        if ok then return lugarDoBotao(foco) end
    end
    return nil
end

local function idDoLink(link)
    if type(link) ~= "string" or secreto(link) then return nil end
    return tonumber(link:match("item:(%d+)"))
end

function It.CliqueModificado(link, itemLocation)
    if not (ns.Ligado and ns.Ligado("lixo_alt")) then return end
    if not (IsAltKeyDown and IsAltKeyDown()) or (IsShiftKeyDown and IsShiftKeyDown()) or (IsControlKeyDown and IsControlKeyDown()) then return end
    local idClique = idDoLink(link)
    if not idClique then return end
    local bolsa, espaco = lugarDoClique(itemLocation)
    if not bolsa or bolsa < 0 or bolsa > (NUM_BAG_SLOTS or 4) then return end
    local ok, d = pcall(C_Container.GetContainerItemInfo, bolsa, espaco)
    if not ok or type(d) ~= "table" or not d.itemID then return end
    if d.itemID ~= idClique then return end   -- o espaco tem que ter o mesmo item do clique
    local marcado = It.AlternarLixo(d.itemID)
    local link = d.hyperlink or ("item " .. d.itemID)
    if marcado then
        local quando = (ns.Ligado and ns.Ligado("venda_auto")) and "Vende sozinho no próximo NPC." or "Vai junto nas moedas douradas do NPC."
        dizer(link .. " marcado como lixo. " .. quando .. " Alt + clique de novo desmarca.")
    else
        dizer(link .. " desmarcado. Não é mais lixo.")
    end
    pedirPintura()
    if comercianteAberto() then It.Recontar() end
end

------------------------------------------------------------------------
-- Itens de usar que voce usa muito: o Guia conta quando um item de usar some da bolsa
-- sem ser vendido, trocado, enviado, leiloado ou guardado no banco. Guarda 14 dias por personagem.
-- Usado com frequencia = 5 usos em 14 dias, ou usado em 3 dias diferentes.
------------------------------------------------------------------------
local USO_DIAS, USO_VEZES, USO_DIAS_DIFERENTES = 14, 5, 3
local JANELAS_SEM_CONTAR = { "MerchantFrame", "BankFrame", "AuctionHouseFrame", "AuctionFrame", "MailFrame",
    "SendMailFrame", "TradeFrame", "GuildBankFrame" }
local fotoUso = nil
local function diaHoje() return math.floor(((GetServerTime and GetServerTime()) or (time and time()) or 0) / 86400) end

local function contarDeUsar()
    local cc = C_Container
    if not cc or type(cc.GetContainerNumSlots) ~= "function" then return nil end
    local t = {}
    for bolsa = 0, 4 do
        local ok, n = pcall(cc.GetContainerNumSlots, bolsa)
        for espaco = 1, ((ok and type(n) == "number") and n or 0) do
            local okI, d = pcall(cc.GetContainerItemInfo, bolsa, espaco)
            if okI and type(d) == "table" and d.itemID and d.hyperlink and not secreto(d.hyperlink) then
                local i = info(d.hyperlink)
                if i and i.classe == 0 then t[d.itemID] = (t[d.itemID] or 0) + (d.stackCount or 1) end
            end
        end
    end
    return t
end

local function podeContarUso()
    if npcAberto or vendendo then return false end
    for _, nome in ipairs(JANELAS_SEM_CONTAR) do
        local q = _G[nome]
        if q and q.IsShown and q:IsShown() then return false end
    end
    return true
end

function It.ContarUsos()
    if not (ns.Ligado and ns.Ligado("usados")) then fotoUso = nil return end
    local agora = contarDeUsar()
    if not agora then return end
    if fotoUso and podeContarUso() and type(MagoGuiaCharDB) == "table" then
        local usos = MagoGuiaCharDB.usos
        if type(usos) ~= "table" then usos = {}; MagoGuiaCharDB.usos = usos end
        local dia = diaHoje()
        for id, antes in pairs(fotoUso) do
            local menos = antes - (agora[id] or 0)
            if menos > 0 then
                local u = usos[id] or {}
                usos[id] = u
                u[dia] = (u[dia] or 0) + menos
                for d in pairs(u) do if d < dia - USO_DIAS then u[d] = nil end end
            end
        end
    end
    fotoUso = agora
end

function It.UsadoMuito(id)
    if not id or not (ns.Ligado and ns.Ligado("usados")) then return false end
    local u = type(MagoGuiaCharDB) == "table" and type(MagoGuiaCharDB.usos) == "table" and MagoGuiaCharDB.usos[id]
    if not u then return false end
    local dia, vezes, dias = diaHoje(), 0, 0
    for d, n in pairs(u) do
        if d >= dia - USO_DIAS then vezes = vezes + n; dias = dias + 1 end
    end
    return vezes >= USO_VEZES or dias >= USO_DIAS_DIFERENTES
end

function It.InstalarUsos()
    if It.usosInstalado or not CreateFrame then return end
    It.usosInstalado = true
    local ev = CreateFrame("Frame")
    for _, nome in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, nome) end
    ev:SetScript("OnEvent", function() pcall(It.ContarUsos) end)
end

-- Organizar a bolsa sozinha ao abrir (opcao, comeca desligada).
-- Nunca com NPC, banco, Leilao, correio ou troca abertos: a venda do Guia usa o lugar de cada item,
-- e mexer na bolsa nessa hora poderia vender o item errado. Nem em combate.
local JANELAS_SEM_ORGANIZAR = { "MerchantFrame", "BankFrame", "AuctionHouseFrame", "AuctionFrame", "MailFrame",
    "TradeFrame", "GuildBankFrame", "SendMailFrame" }
local ultimaOrganizada = -100
function It.OrganizarAoAbrir()
    if not (ns.Ligado and ns.Ligado("organizar_auto")) then return false end
    if npcAberto then return false end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then return false end
    for _, nome in ipairs(JANELAS_SEM_ORGANIZAR) do
        local q = _G[nome]
        if q and q.IsShown and q:IsShown() then return false end
    end
    local agora = (GetTime and GetTime()) or 0
    if agora - ultimaOrganizada < 3 then return false end
    local organizar = (C_Container and C_Container.SortBags) or _G.SortBags
    if type(organizar) ~= "function" then return false end
    ultimaOrganizada = agora
    return (pcall(organizar))
end

function It.InstalarLixo()
    if It.lixoInstalado then return end
    It.lixoInstalado = true
    if type(hooksecurefunc) == "function" and type(MerchantFrame_Update) == "function" then
        pcall(hooksecurefunc, "MerchantFrame_Update", function() pcall(It.Posicionar) end)
    end
    if type(hooksecurefunc) == "function" and type(HandleModifiedItemClick) == "function" then
        pcall(hooksecurefunc, "HandleModifiedItemClick", function(...) pcall(It.CliqueModificado, ...) end)
    end
    local ev = CreateFrame("Frame")
    for _, nome in ipairs({ "BAG_UPDATE_DELAYED", "BAG_OPEN", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, nome) end
    ev:SetScript("OnEvent", pedirPintura)
    local function aoMostrar(q) if q and q.HookScript then pcall(q.HookScript, q, "OnShow", pedirPintura) end end
    aoMostrar(_G.ContainerFrameCombinedBags)
    for k = 1, (NUM_CONTAINER_FRAMES or 13) do aoMostrar(_G["ContainerFrame" .. k]) end
    -- Bolsa aberta (a juntada ou a mochila): organiza, se a opcao estiver ligada.
    local function aoAbrir() pcall(It.OrganizarAoAbrir) end
    for _, q in ipairs({ _G.ContainerFrameCombinedBags, _G.ContainerFrame1 }) do
        if q and q.HookScript then pcall(q.HookScript, q, "OnShow", aoAbrir) end
    end
end

function It.EsconderBotao()
    if botao then botao:Hide() end
end

------------------------------------------------------------------------
-- Disputa de item no grupo: para quem o item serve mais.
-- 1) Pelo proprio item: tipo de armadura/arma e atributos de cada classe (funciona com qualquer amigo).
-- 2) Amigo com o Guia Forever confirma em segredo se e melhor que o que ele esta vestindo.
------------------------------------------------------------------------
local PREFIXO = "GuiaForever"
local respostas = {}        -- [itemID] = { [nome] = "M" (melhor), "F" (melhor mais tarde), "U" (usa, mas e pior), "N" (nao usa) }

-- Nota de 0 a ~1.2: quanto o item combina com a classe. nil = nao pode usar.
function It.Afinidade(link, classe, nivelUnidade, esp)
    local i = info(link)
    if not i or not (i.classe == ARMA or i.classe == ARMADURA) then return nil end
    local usa = classeUsa(i, classe, nivelUnidade)
    if usa ~= true then return nil end
    local p = pesosDe(classe, esp)
    if not p then return nil end
    local ok, stats = chamar(C_Item and C_Item.GetItemStats, link)
    local soma, total = 0, 0
    if ok and type(stats) == "table" then
        for chave, v in pairs(stats) do
            if PRINCIPAIS[chave] and type(v) == "number" then
                soma = soma + (p[chave] or 0) * v
                total = total + v
            end
        end
    end
    local nota = (total > 0) and (soma / total) or 0.6
    -- Armadura do tipo principal da classe agora (placa para o Guerreiro 40+, malha para o Cacador 40+...) vale mais.
    local u = USO_CLASSE[classe]
    if i.classe == ARMADURA and i.sub >= 1 and i.sub <= 4 and u then
        if i.sub == armaduraAgora(u, nivelUnidade) then nota = nota + 0.2 end
    end
    if i.classe == ARMADURA and i.sub == 6 and u and u.escudo then nota = nota + 0.1 end
    return nota
end

-- Quem esta no grupo: { {unidade, nome, classe, nivel, eu} }
local function membros()
    local lista = {}
    local function por(unidade, eu)
        local okE, existe = chamar(UnitExists, unidade)
        if not (okE and existe) then return end
        local okN, nome = chamar(UnitName, unidade)
        local okC, _, classe = chamar(UnitClass, unidade)
        local okL, nivel = chamar(UnitLevel, unidade)
        if okN and type(nome) == "string" and not secreto(nome) then
            lista[#lista + 1] = { unidade = unidade, nome = nome, classe = okC and classe or nil,
                nivel = (okL and type(nivel) == "number") and nivel or nil, eu = eu }
        end
    end
    por("player", true)
    local okR, raide = chamar(IsInRaid)
    if okR and raide then
        for k = 1, 40 do
            local u = "raid" .. k
            local okI, mesmo = chamar(UnitIsUnit, u, "player")
            if not (okI and mesmo) then por(u, false) end
        end
    else
        for k = 1, 4 do por("party" .. k, false) end
    end
    return lista
end
It.Membros = membros


-- Que profissao do jogador aproveita este item (material ou receita)? nome ou nil.
local function profissaoDoItem(i)
    local prof = It.ProfissaoQueUsa(i)
    if prof then return prof end
    if i.classe == RECEITA then
        local linha = PROF_DA_RECEITA[i.sub]
        if linha and minhasProfs()[linha] and not receitaConhecida(i.link) then return NOME_PROF[linha] end
    end
    return nil
end

-- Nome da profissao que o item pede (mesmo que voce nao tenha).
local function profissaoPedida(i)
    if i.classe == RECEITA then return NOME_PROF[PROF_DA_RECEITA[i.sub] or 0] end
    return nil
end

-- O meu veredito sobre o item (o que mando para o grupo).
local function meuVeredito(link)
    local i0 = info(link)
    if i0 and (i0.classe == MERCADORIA or i0.classe == RECEITA) then
        return profissaoDoItem(i0) and "P" or "N"
    end
    local okN, nivel = chamar(UnitLevel, "player")
    local c = It.Classificar(link, okN and nivel or 1, true)
    if c == "EQUIPAR" then return "M" end
    if c == "FUTURO" then return "F" end
    local i = info(link)
    if i and classeUsa(i) == true then return "U" end
    return "N"
end

local function idDe(link) return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end

-- Quanto (%) o item e melhor que o que estou usando no lugar dele. nil = nao da para medir (lugar vazio...).
local function meuGanho(link)
    local i = info(link)
    local l = i and LUGAR[i.lugar]
    if not l then return nil end
    local esp = l[1]
    if l[3] then
        local a, b = valorVestido(l[1]), valorVestido(l[3])
        if a and b and b < a then esp = l[3] end
    end
    local base, novo = valorVestido(esp), valor(link)
    if not base or base <= 0.05 or not novo then return nil end
    return math.floor((novo - base) / base * 100 + 0.5)
end

-- Respostas do grupo ainda valendo. Uma resposta vale 10 minutos: depois disso a pessoa pode ter trocado
-- de equipamento, e numa disputa nova o Guia dela manda outra.
local VALIDADE = 600
local function agora() return (type(GetTime) == "function" and GetTime()) or 0 end
local function respDe(id)
    local letras, tudo = {}, {}
    for nome, r in pairs(respostas[id] or {}) do
        if agora() - (r.quando or 0) <= VALIDADE then letras[nome] = r.v; tudo[nome] = r end
    end
    return letras, tudo
end

-- Monta o texto da disputa. Devolve a lista de linhas (a 1a e a recomendacao) e o conselho em partes
-- para a janela: { acao = "need"|"greed"|"pass"|"combinar", motivo = frase, extra = frase ou nil }.
local function conselho(linhas, acao, motivo, extra)
    return linhas, { acao = acao, motivo = motivo, extra = extra }
end

local function disputaOutros(i, link)
    local resp = respDe(i.id)
    -- Material e receita: quem tem a profissao.
    if i.classe == MERCADORIA or i.classe == RECEITA then
        local tem = {}
        for _, m in ipairs(membros()) do
            local r = m.eu and meuVeredito(link) or resp[m.nome]
            if r == "P" then tem[#tem + 1] = m.eu and "você" or m.nome end
        end
        local qual = (i.classe == RECEITA) and ("Receita" .. (profissaoPedida(i) and (" de " .. profissaoPedida(i)) or "")) or "Material"
        if #tem == 0 then
            local p = profissaoPedida(i)
            return conselho({ "|cffffd100" .. qual .. ":|r ninguém do grupo com o Guia" .. (p and (" tem " .. p) or " usa") .. ". Escolha Ganância." },
                "greed", p and ("Ninguém do grupo tem " .. p .. ". Vale o dinheiro.") or "Ninguém do grupo usa esse material. Vale o dinheiro.")
        end
        if #tem > 1 then
            return conselho({ "|cff66ff66" .. qual .. " serve para " .. table.concat(tem, " e ") .. ":|r combinem quem fica." },
                "combinar", "Serve para " .. table.concat(tem, " e ") .. ". Vejam quem fica com ele.")
        end
        if tem[1] == "você" then
            local p = profissaoDoItem(i)
            return conselho({ "|cff66ff66" .. qual .. " é para você|r (sua " .. (p or "profissão") .. " usa): escolha Necessidade." },
                "need", "Sua " .. (p or "profissão") .. " usa isso.")
        end
        return conselho({ "|cffff9050" .. qual .. " serve para " .. tem[1] .. "|r (a profissão dele usa): passe." },
            "pass", "Serve para " .. tem[1] .. ", que tem a profissão.")
    end
    -- Bolsa, pocao, pergaminho, comida e o resto: todo mundo usa.
    if i.classe == BOLSA then
        return conselho({ "|cffffd100Bolsa:|r serve para todos. Escolha Ganância, ou combinem quem está com menos espaço." },
            "greed", "Bolsa serve para todos. Se alguém está sem espaço, deixe para ele.")
    end
    if i.classe == 0 then
        return conselho({ "|cffffd100Todo mundo pode usar|r (poção, pergaminho, comida): escolha Ganância." },
            "greed", "Poção, pergaminho ou comida: todo mundo usa.")
    end
    return conselho({ "|cffffd100Ninguém precisa dele:|r escolha Ganância (dinheiro)." }, "greed", "Ninguém precisa dele. Vale o dinheiro.")
end

function It.Disputa(link)
    local i = info(link)
    if not i then return nil end
    if i.id and FERRAMENTA[i.id] then
        return conselho({ "|cffffd100Ferramenta de profissão:|r Ganância, ou quem tem a profissão e ainda não tem a ferramenta." },
            "greed", "Ferramenta de profissão. Se alguém do grupo ainda não tem, deixe para ele.")
    end
    if not (i.classe == ARMA or i.classe == ARMADURA) then return disputaOutros(i, link) end
    if (i.classe == ARMA and (i.sub == 14 or i.sub == 20)) or i.lugar == "INVTYPE_BODY" or i.lugar == "INVTYPE_TABARD" then
        return conselho({ "|cffffd100Ninguém precisa dele:|r escolha Ganância (dinheiro)." }, "greed", "Ninguém precisa dele. Vale o dinheiro.")
    end
    local resp, respX = respDe(i.id)
    local candidatos = {}
    for _, m in ipairs(membros()) do
        local r = m.eu and meuVeredito(link) or resp[m.nome]
        local x = m.eu and { pct = meuGanho(link), esp = minhaEspec() } or respX[m.nome] or {}
        local nota = It.Afinidade(link, m.classe, (not m.eu) and m.nivel or nil, x.esp or papelNoGrupo(m.unidade))
        if r == "N" then nota = nil end
        if nota then
            -- Quem tem o Guia confirma: melhor que o dele sobe (mais, quanto maior a melhora); pior desce.
            local pct = (r == "M") and x.pct or nil
            if r == "M" then nota = nota + 0.5 + math.min(math.max(pct or 0, 0), 60) / 100
            elseif r == "F" then nota = nota + 0.25 elseif r == "U" then nota = nota - 0.3 end
            candidatos[#candidatos + 1] = { m = m, nota = nota, r = r, pct = pct }
        end
    end
    table.sort(candidatos, function(a, b) return a.nota > b.nota end)
    local function quem(c)
        local cl = NOME_CLASSE[c.m.classe or ""] or "?"
        if c.m.eu then return "você" end
        return c.m.nome .. " (" .. cl .. ")"
    end
    local linhas = {}
    if #candidatos == 0 then
        linhas[1] = "|cffffd100Ninguém do grupo usa:|r escolha Ganância (dinheiro)."
        return conselho(linhas, "greed", "Ninguém do grupo usa. Vale o dinheiro.")
    end
    local melhor = candidatos[1]
    local empatados = { melhor }
    for k = 2, #candidatos do
        if candidatos[k].nota >= melhor.nota - 0.1 then empatados[#empatados + 1] = candidatos[k] end
    end
    local nomes = {}
    for _, c in ipairs(empatados) do nomes[#nomes + 1] = quem(c) end
    local euNoTopo = false
    for _, c in ipairs(empatados) do if c.m.eu then euNoTopo = true end end
    local confirmado = (melhor.r == "M") and (melhor.m.eu and " É melhor que o seu." or " É melhor que o dele.") or ""
    local acao, motivo
    if #empatados > 1 then
        linhas[1] = "|cff66ff66Serve para " .. table.concat(nomes, " e ") .. ":|r combinem quem fica."
        acao, motivo = "combinar", "Serve para " .. table.concat(nomes, " e ") .. ". Vejam quem fica com ele."
    elseif euNoTopo then
        if melhor.r == "U" then
            linhas[1] = "|cffffd100Você usa, mas é pior que o seu:|r escolha Ganância."
            acao, motivo = "greed", "Você pode usar, mas o que você tem é melhor."
        else
            linhas[1] = "|cff66ff66É para você:|r escolha Necessidade." .. confirmado
            acao, motivo = "need", (melhor.r == "M")
                and ((melhor.pct and melhor.pct > 0) and ("É " .. melhor.pct .. "% melhor que o que você usa.") or "É melhor que o que você usa.")
                or "Combina com a sua classe."
        end
    else
        linhas[1] = "|cffff9050Serve mais para " .. nomes[1] .. ":|r passe." .. confirmado
        local quanto = (melhor.r == "M") and ((melhor.pct and melhor.pct > 0) and (", " .. melhor.pct .. "% melhor que o dele.") or ", e é melhor que o dele.") or "."
        acao, motivo = "pass", "Serve mais para " .. nomes[1] .. quanto
    end
    -- Outros que tambem usam (fora do topo)
    local outros = {}
    for k = #empatados + 1, math.min(#candidatos, #empatados + 2) do outros[#outros + 1] = quem(candidatos[k]) end
    if #outros > 0 then linhas[2] = "|cff8a857cTambém usa: " .. table.concat(outros, ", ") .. "|r" end
    return conselho(linhas, acao, motivo, #outros > 0 and ("Também usa: " .. table.concat(outros, ", ")) or nil)
end

function It.ReceberDisputa(prefixo, msg, _, remetente)
    if prefixo ~= PREFIXO or type(msg) ~= "string" or secreto(msg) then return end
    -- "D:item:veredito" ou, desde a 1.9.35, "D:item:veredito:melhora%:especializacao".
    local id, v, pct, esp = msg:match("^D:(%d+):(%u):?(%-?%d*):?(%u?)$")
    if not id then return end
    local nome = type(remetente) == "string" and remetente:match("^([^%-%s]+)") or remetente
    if not nome then return end
    id = tonumber(id)
    respostas[id] = respostas[id] or {}
    respostas[id][nome] = { v = v, pct = tonumber(pct), esp = (esp ~= "") and esp or nil, quando = agora() }
    if It.AtualizarDisputas then pcall(It.AtualizarDisputas) end
end

-- Quadros de disputa do jogo (classico e moderno).
local function quadrosDeDisputa()
    local lista = {}
    for k = 1, (NUM_GROUP_LOOT_FRAMES or 4) do
        local f = _G["GroupLootFrame" .. k]
        if f then lista[#lista + 1] = f end
    end
    local c = _G.GroupLootContainer
    if c and type(c.rollFrames) == "table" then
        for _, f in pairs(c.rollFrames) do lista[#lista + 1] = f end
    end
    return lista
end

-- Cara do conselho: palavra, cor e o botao do jogo que ela acende.
local ACAO = {
    need     = { "Necessidade", 0.40, 1.00, 0.45, "NeedButton" },
    greed    = { "Ganância",    1.00, 0.82, 0.30, "GreedButton" },
    pass     = { "Passe",       1.00, 0.56, 0.31, "PassButton" },
    combinar = { "Combinem",    0.45, 0.75, 1.00, nil },
}

local function botaoDaDisputa(f, nome)
    if not nome then return nil end
    local c = f.LootButtonContainer
    local b = (c and c[nome]) or f[nome]
    if not b and f.GetName and f:GetName() then b = _G[f:GetName() .. nome] end
    return b
end

-- Anel que pulsa em volta do botao sugerido, dentro da propria janela de disputa.
local function anelNoBotao(f, b, r, g, bl)
    local a = f.guiaAnel
    if not a then
        a = CreateFrame("Frame", nil, f)
        a.t = a:CreateTexture(nil, "OVERLAY")
        a.t:SetAllPoints()
        a.t:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        a.t:SetBlendMode("ADD")
        if a.CreateAnimationGroup then
            local ag = a:CreateAnimationGroup()
            ag:SetLooping("BOUNCE")
            local al = ag:CreateAnimation("Alpha")
            al:SetFromAlpha(1); al:SetToAlpha(0.35); al:SetDuration(0.7)
            a.pulso = ag
        end
        f.guiaAnel = a
    end
    if not b then a:Hide() return end
    a:SetParent(b)
    a:SetFrameLevel((b.GetFrameLevel and b:GetFrameLevel() or 1) + 5)
    a:ClearAllPoints()
    a:SetPoint("CENTER", b, "CENTER")
    local w = (b.GetWidth and b:GetWidth()) or 28
    a:SetSize(w * 1.9, w * 1.9)
    a.t:SetVertexColor(r, g, bl)
    a:Show()
    if a.pulso then a.pulso:Play() end
end

local ALT_SELO = 58
local function selo(f)
    if f.guiaDisputa then return f.guiaDisputa end
    local E = ns.Janela and ns.Janela.estilo
    local c = CreateFrame("Frame", nil, f)
    -- Encostado a esquerda da janela de disputa: a direita o jogo (e o Naowh) mostram quem ganhou.
    c:SetPoint("RIGHT", f, "LEFT", -4, 0)
    c:SetSize(236, ALT_SELO)
    c:SetFrameStrata(f.GetFrameStrata and f:GetFrameStrata() or "HIGH")
    local fundo = c:CreateTexture(nil, "BACKGROUND", nil, 1)
    fundo:SetAllPoints()
    if E and E.degrade then E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO) else fundo:SetColorTexture(0.06, 0.05, 0.04, 0.94) end
    if E and E.moldura then pcall(E.moldura, c, E.OURO[1], E.OURO[2], E.OURO[3], 0.7) end
    -- Faixa da cor do conselho, do lado que encosta na disputa.
    c.faixa = c:CreateTexture(nil, "ARTWORK")
    c.faixa:SetPoint("TOPRIGHT", -1, -1); c.faixa:SetPoint("BOTTOMRIGHT", -1, 1); c.faixa:SetWidth(3)
    c.brilho = c:CreateTexture(nil, "BACKGROUND", nil, 2)
    c.brilho:SetPoint("TOPRIGHT", -1, -1); c.brilho:SetPoint("BOTTOMRIGHT", -1, 1); c.brilho:SetWidth(90)
    c.brilho:SetTexture("Interface\\Buttons\\WHITE8X8")
    c.marca = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    c.marca:SetPoint("TOPLEFT", 10, -7)
    c.marca:SetText("O GUIA SUGERE")
    if E then c.marca:SetTextColor(E.OURO[1], E.OURO[2], E.OURO[3], 0.75) end
    c.acao = c:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    c.acao:SetPoint("TOPLEFT", c.marca, "BOTTOMLEFT", 0, -2)
    c.motivo = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.motivo:SetPoint("TOPLEFT", c.acao, "BOTTOMLEFT", 0, -3)
    c.motivo:SetPoint("RIGHT", c, "RIGHT", -12, 0)
    c.motivo:SetJustifyH("LEFT")
    c.extra = c:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    c.extra:SetPoint("TOPLEFT", c.motivo, "BOTTOMLEFT", 0, -2)
    c.extra:SetPoint("RIGHT", c, "RIGHT", -12, 0)
    c.extra:SetJustifyH("LEFT")
    if c.extra.SetWordWrap then c.extra:SetWordWrap(false) end
    if f.HookScript then pcall(f.HookScript, f, "OnHide", function() c:Hide(); if f.guiaAnel then f.guiaAnel:Hide() end end) end
    f.guiaDisputa = c
    return c
end

local function altura(fs)
    local ok, h = pcall(fs.GetStringHeight, fs)
    return (ok and type(h) == "number" and h > 0) and h or 12
end

local function mostrarSelo(f, cons)
    local a = ACAO[cons.acao] or ACAO.greed
    local c = selo(f)
    c.acao:SetText(a[1])
    c.acao:SetTextColor(a[2], a[3], a[4])
    c.faixa:SetColorTexture(a[2], a[3], a[4], 1)
    if c.brilho.SetGradient and CreateColor then
        pcall(c.brilho.SetGradient, c.brilho, "HORIZONTAL", CreateColor(a[2], a[3], a[4], 0), CreateColor(a[2], a[3], a[4], 0.16))
    else
        c.brilho:SetVertexColor(a[2], a[3], a[4], 0.08)
    end
    c.motivo:SetText(cons.motivo or "")
    c.extra:SetText(cons.extra or "")
    c.extra:SetShown(cons.extra ~= nil)
    local h = 7 + altura(c.marca) + 2 + altura(c.acao) + 3 + altura(c.motivo) + (cons.extra and (2 + altura(c.extra)) or 0) + 9
    c:SetHeight(math.max(h, (f.GetHeight and f:GetHeight()) or 0))
    c:Show()
    anelNoBotao(f, botaoDaDisputa(f, a[5]), a[2], a[3], a[4])
end

local rolagens = {}          -- [rollID] = link
function It.AtualizarDisputas()
    if not (ns.Ligado and ns.Ligado("disputa")) then
        for _, f in ipairs(quadrosDeDisputa()) do
            if f.guiaDisputa then f.guiaDisputa:Hide() end
            if f.guiaAnel then f.guiaAnel:Hide() end
        end
        return
    end
    for _, f in ipairs(quadrosDeDisputa()) do
        local id = f.rollID
        local link = id and rolagens[id]
        if link and f.IsShown and f:IsShown() then
            local ok, linhas, cons = pcall(It.Disputa, link)
            if ok and linhas and cons then pcall(mostrarSelo, f, cons) end
        else
            if f.guiaDisputa then f.guiaDisputa:Hide() end
            if f.guiaAnel then f.guiaAnel:Hide() end
        end
    end
end

function It.NovaDisputa(rollID)
    if not (ns.Ligado and ns.Ligado("disputa")) then return end
    local ok, link = chamar(GetLootRollItemLink, rollID)
    if not ok or type(link) ~= "string" or secreto(link) then return end
    rolagens[rollID] = link
    -- Conta ao grupo (em segredo) se o item e melhor para mim.
    local id = idDe(link)
    if id and C_ChatInfo and C_ChatInfo.SendAddonMessage then
        local okV, v = pcall(meuVeredito, link)
        local okR, raide = chamar(IsInRaid)
        if okV and v then
            local okG, pct = pcall(meuGanho, link)
            local okE, esp = pcall(minhaEspec)
            local msg = "D:" .. id .. ":" .. v .. ":" .. ((okG and pct) and tostring(pct) or "") .. ":" .. ((okE and esp) or "")
            pcall(C_ChatInfo.SendAddonMessage, PREFIXO, msg, (okR and raide) and "RAID" or "PARTY")
        end
    end
    if C_Timer then
        C_Timer.After(0.2, function() pcall(It.AtualizarDisputas) end)
        C_Timer.After(1.5, function() pcall(It.AtualizarDisputas) end)
    end
end

function It.InstalarDisputa()
    if It.disputaInstalada then return end
    It.disputaInstalada = true
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIXO) end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "START_LOOT_ROLL")
    pcall(ev.RegisterEvent, ev, "CHAT_MSG_ADDON")
    ev:SetScript("OnEvent", function(_, evento, ...)
        if evento == "START_LOOT_ROLL" then pcall(It.NovaDisputa, ...)
        elseif evento == "CHAT_MSG_ADDON" then pcall(It.ReceberDisputa, ...) end
    end)
end

function It.ComercianteAberto()
    return comercianteAberto() and true or false
end

------------------------------------------------------------------------
-- Fabricacao de Itens: com a janela da profissao aberta, mostra ao lado o que voce sabe fabricar
-- e que fica melhor que o seu equipamento no seu nivel (pelos atributos da sua classe).
-- receitas: { { receita = recipeID, nome, saida = link ou ID do item, pode = quantos da para fazer agora }, ... }
------------------------------------------------------------------------
local FABRICAR_MAX = 8
function It.FabricarParaMim(receitas)
    local okN, nivel = chamar(UnitLevel, "player")
    nivel = (okN and type(nivel) == "number") and nivel or 999
    local lista, visto = {}, {}
    local faltou = false
    for _, r in ipairs(receitas or {}) do
        local i = r.saida and info(r.saida)
        if r.saida and not i then faltou = true end
        if i and i.id and not visto[i.id] and (i.classe == ARMA or i.classe == ARMADURA)
            and (i.nivelReq or 0) <= nivel and classeUsa(i) == true then
            visto[i.id] = true
            local link = i.link or r.saida
            local melhor, lugar, atual = comparar(i, link)
            if melhor then
                local ganho = (valor(link) or 0)
                local base
                local l = LUGAR[i.lugar]
                if atual and l then
                    local esp = l[1]
                    if l[3] then
                        local a, b = valorVestido(l[1]), valorVestido(l[3])
                        if a and b and b < a then esp = l[3] end
                    end
                    base = valorVestido(esp) or 0
                    ganho = ganho - base
                end
                lista[#lista + 1] = { receita = r.receita, nome = i.nome or r.nome, link = link, textura = i.textura,
                    lugar = lugar, atual = atual, ganho = ganho, base = base, qualidade = i.qualidade,
                    nivelReq = i.nivelReq or 0, pode = r.pode or 0 }
            end
        end
    end
    table.sort(lista, function(a, b)
        if (a.pode > 0) ~= (b.pode > 0) then return a.pode > 0 end
        return a.ganho > b.ganho
    end)
    while #lista > FABRICAR_MAX do table.remove(lista) end
    return lista, faltou
end

local quadroFabricar
-- A janela de profissao que esta NA TELA. O NaowhForever troca a do jogo pela dele e deixa a do jogo
-- invisivel (transparente): a caixa vai ao lado da que se ve.
local function janelaDaProfissao()
    for _, nome in ipairs({ "NaowhForeverProfessions", "ProfessionsFrame", "TradeSkillFrame" }) do
        local f = _G[nome]
        if f and f.IsShown and f:IsShown() and not (f.GetEffectiveAlpha and f:GetEffectiveAlpha() < 0.05) then return f, nome end
    end
end

function It.EsconderFabricar() if quadroFabricar then quadroFabricar:Hide() end end

-- Melhora em % sobre o que voce usa (lugar vazio: sem numero).
local function textoMelhora(x)
    if not x.atual or not x.base or x.base <= 0.05 then return nil end
    local pct = math.floor(x.ganho / x.base * 100 + 0.5)
    if pct < 1 then return nil end
    return "+" .. pct .. "%"
end

local function corQualidade(q)
    if C_Item and C_Item.GetItemQualityColor and q then
        local ok, r, g, b = pcall(C_Item.GetItemQualityColor, q)
        if ok and r then return r, g, b end
    end
    local c = ITEM_QUALITY_COLORS and q and ITEM_QUALITY_COLORS[q]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

local LARG_FAB, MARGEM_FAB, ALT_LINHA_FAB = 320, 14, 44

local function criarQuadroFabricar(E)
    local f = CreateFrame("Frame", "GuiaForeverFabricar", UIParent)
    f:SetWidth(LARG_FAB)
    f:SetFrameStrata("DIALOG")
    f:EnableMouse(true)
    local fundo = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    E.moldura(f, E.OURO[1], E.OURO[2], E.OURO[3], 0.9)
    -- Faixa de luz no topo, como nas outras janelas do Guia.
    local brilho = f:CreateTexture(nil, "BACKGROUND", nil, 2)
    brilho:SetPoint("TOPLEFT", 1, -1); brilho:SetPoint("TOPRIGHT", -1, -1); brilho:SetHeight(58)
    E.cor(brilho, E.OURO[1], E.OURO[2], E.OURO[3], 0.06)

    f.icone = f:CreateTexture(nil, "ARTWORK")
    f.icone:SetSize(30, 30)
    f.icone:SetPoint("TOPLEFT", MARGEM_FAB, -12)
    f.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icone:SetTexture("Interface\\Icons\\Trade_BlackSmithing")
    local aro = f:CreateTexture(nil, "BACKGROUND", nil, 3)
    aro:SetPoint("TOPLEFT", f.icone, -1, 1); aro:SetPoint("BOTTOMRIGHT", f.icone, 1, -1)
    E.cor(aro, E.OURO[1], E.OURO[2], E.OURO[3], 0.6)

    f.titulo = E.texto(f, "GameFontNormal", nil, E.OURO[1], E.OURO[2], E.OURO[3])
    f.titulo:SetPoint("TOPLEFT", f.icone, "TOPRIGHT", 10, -1)
    f.titulo:SetText("FABRICAÇÃO DE ITENS")
    f.sub = E.texto(f, "GameFontDisableSmall", LARG_FAB - 90)
    f.sub:SetPoint("TOPLEFT", f.titulo, "BOTTOMLEFT", 0, -3)
    if f.sub.SetWordWrap then f.sub:SetWordWrap(false) end

    if ns.Opcoes and ns.Opcoes.BotaoEngrenagem then
        local eng = ns.Opcoes.BotaoEngrenagem(f, 18, "painel")
        eng:SetPoint("TOPRIGHT", -10, -12)
    end

    local fio = f:CreateTexture(nil, "ARTWORK")
    fio:SetHeight(1)
    fio:SetPoint("TOPLEFT", MARGEM_FAB, -54); fio:SetPoint("TOPRIGHT", -MARGEM_FAB, -54)
    E.cor(fio, E.OURO[1], E.OURO[2], E.OURO[3], 0.3)

    -- Estado vazio: icone apagado e duas frases, no meio.
    f.vazio = CreateFrame("Frame", nil, f)
    f.vazio:SetSize(LARG_FAB - 2 * MARGEM_FAB, 120)
    f.vazio.icone = f.vazio:CreateTexture(nil, "ARTWORK")
    f.vazio.icone:SetSize(40, 40)
    f.vazio.icone:SetPoint("TOP", 0, -6)
    f.vazio.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.vazio.icone:SetTexture("Interface\\Icons\\INV_Chest_Cloth_17")
    if f.vazio.icone.SetDesaturated then f.vazio.icone:SetDesaturated(true) end
    f.vazio.icone:SetAlpha(0.45)
    f.vazio.t1 = E.texto(f.vazio, "GameFontHighlight", LARG_FAB - 2 * MARGEM_FAB)
    f.vazio.t1:SetPoint("TOP", f.vazio.icone, "BOTTOM", 0, -10)
    f.vazio.t1:SetJustifyH("CENTER")
    f.vazio.t1:SetText("Nada aqui supera o que você usa")
    f.vazio.t2 = E.texto(f.vazio, "GameFontDisableSmall", LARG_FAB - 2 * MARGEM_FAB - 20)
    f.vazio.t2:SetPoint("TOP", f.vazio.t1, "BOTTOM", 0, -6)
    f.vazio.t2:SetJustifyH("CENTER")
    f.vazio.t2:SetText("Quando você aprender uma receita que melhore seu equipamento, ela aparece aqui.")

    f.secoes, f.linhas = {}, {}
    f.rodape = E.texto(f, "GameFontDisableSmall", LARG_FAB - 2 * MARGEM_FAB)
    f.rodape:SetPoint("BOTTOMLEFT", MARGEM_FAB, 10)
    f.rodape:SetText("Clique num item para abrir a receita.")
    return f
end

local function secaoFabricar(f, E, k)
    local s = f.secoes[k]
    if s then return s end
    s = CreateFrame("Frame", nil, f)
    s:SetSize(LARG_FAB - 2 * MARGEM_FAB, 16)
    s.texto = E.texto(s, "GameFontNormalSmall", nil, E.OURO[1], E.OURO[2], E.OURO[3])
    s.texto:SetPoint("LEFT", 0, 0)
    s.fio = s:CreateTexture(nil, "ARTWORK")
    s.fio:SetHeight(1)
    s.fio:SetPoint("LEFT", s.texto, "RIGHT", 8, 0)
    s.fio:SetPoint("RIGHT", 0, 0)
    E.cor(s.fio, E.OURO[1], E.OURO[2], E.OURO[3], 0.2)
    f.secoes[k] = s
    return s
end

local function linhaFabricar(f, E, k)
    local b = f.linhas[k]
    if b then return b end
    b = CreateFrame("Button", nil, f)
    b:SetSize(LARG_FAB - 2 * MARGEM_FAB + 8, ALT_LINHA_FAB)
    local fundo = b:CreateTexture(nil, "BACKGROUND", nil, 2)
    fundo:SetAllPoints()
    E.cor(fundo, 1, 1, 1, 0.025)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    E.cor(hl, E.OURO[1], E.OURO[2], E.OURO[3], 0.10)
    b.aro = b:CreateTexture(nil, "BACKGROUND", nil, 3)
    b.aro:SetSize(34, 34)
    b.aro:SetPoint("LEFT", 5, 0)
    b.icone = b:CreateTexture(nil, "ARTWORK")
    b.icone:SetSize(32, 32)
    b.icone:SetPoint("CENTER", b.aro, "CENTER")
    b.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.nome = E.texto(b, "GameFontHighlightSmall", 180)
    b.nome:SetPoint("TOPLEFT", b.aro, "TOPRIGHT", 9, -2)
    if b.nome.SetWordWrap then b.nome:SetWordWrap(false) end
    b.sub = E.texto(b, "GameFontDisableSmall", 150)
    b.sub:SetPoint("BOTTOMLEFT", b.aro, "BOTTOMRIGHT", 9, 2)
    if b.sub.SetWordWrap then b.sub:SetWordWrap(false) end
    b.melhora = E.texto(b, "GameFontNormal", 64)
    b.melhora:SetPoint("TOPRIGHT", -8, -6)
    b.melhora:SetJustifyH("RIGHT")
    b.melhora:SetTextColor(0.4, 1, 0.45)
    b.estado = E.texto(b, "GameFontDisableSmall", 86)
    b.estado:SetPoint("BOTTOMRIGHT", -8, 6)
    b.estado:SetJustifyH("RIGHT")
    if b.estado.SetWordWrap then b.estado:SetWordWrap(false) end
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:SetScript("OnEnter", function(self)
        local x = self.dados
        if not (x and GameTooltip) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if x.link then pcall(GameTooltip.SetHyperlink, GameTooltip, x.link) end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(x.atual and ("Supera o que você usa agora (" .. x.atual .. ").") or ("Você está sem nada em " .. (x.lugar or "esse lugar") .. "."), 0.4, 1, 0.45, true)
        GameTooltip:AddLine(x.pode > 0 and ("Você tem material para " .. x.pode .. ".") or "Falta material. A receita mostra o que precisa.", 1, 0.82, 0.35, true)
        GameTooltip:AddLine("Clique para abrir a receita.", 0.6, 0.6, 0.66)
        GameTooltip:Show()
    end)
    b:SetScript("OnClick", function(self)
        local x = self.dados
        if x and x.receita and C_TradeSkillUI and C_TradeSkillUI.OpenRecipe then pcall(C_TradeSkillUI.OpenRecipe, x.receita) end
    end)
    f.linhas[k] = b
    return b
end

local function mostrarGaveta(lista)
    if not (ns.Ligado and ns.Ligado("fabricacao")) then return It.EsconderFabricar() end
    local pai, nomePai = janelaDaProfissao()
    if not pai or not CreateFrame then
        if ns.Leilao and ns.Leilao.Diag then
            local P, T = _G.ProfessionsFrame, _G.TradeSkillFrame
            ns.Leilao.Diag("fabricar-sem-janela", P and tostring(P:IsShown()) or "P-nil", T and tostring(T:IsShown()) or "T-nil")
        end
        return
    end
    local E = ns.Janela and ns.Janela.estilo
    if not E then return end
    quadroFabricar = quadroFabricar or criarQuadroFabricar(E)
    local f = quadroFabricar
    -- Encostada na janela da profissao, da mesma altura, como uma gaveta. A do jogo tem uma coluna de
    -- abas para fora do lado direito: a gaveta fica depois dela.
    f:ClearAllPoints()
    local dx = (nomePai == "ProfessionsFrame") and 38 or 2
    f:SetPoint("TOPLEFT", pai, "TOPRIGHT", dx, 0)
    if pai.HookScript and not (f.ganchos and f.ganchos[pai]) then
        f.ganchos = f.ganchos or {}
        f.ganchos[pai] = true
        pai:HookScript("OnHide", function() f:Hide() end)
    end

    -- Subtitulo: para quem e a lista.
    local okN, nivel = chamar(UnitLevel, "player")
    local classe = NOME_CLASSE[minhaClasse() or ""] or ""
    f.sub:SetText((classe ~= "" and (classe .. " ") or "") .. "nível " .. ((okN and nivel) or "?"))

    for _, s in pairs(f.secoes) do s:Hide() end
    for _, b in pairs(f.linhas) do b:Hide() end
    local altPai = (pai.GetHeight and pai:GetHeight()) or 420
    if #lista == 0 then
        f.vazio:ClearAllPoints()
        f.vazio:SetPoint("TOP", f, "TOP", 0, -76)
        f.vazio:Show()
        f.rodape:Hide()
        f:SetHeight(math.min(altPai, 220))
        f:Show()
        return
    end
    f.vazio:Hide()
    f.rodape:Show()
    local y, k, secaoK = -64, 0, 0
    local function secao(texto)
        secaoK = secaoK + 1
        local s = secaoFabricar(f, E, secaoK)
        s.texto:SetText(texto)
        s:ClearAllPoints(); s:SetPoint("TOPLEFT", MARGEM_FAB, y)
        s:Show()
        y = y - 22
    end
    local prontos, faltam = {}, {}
    for _, x in ipairs(lista) do if x.pode > 0 then prontos[#prontos + 1] = x else faltam[#faltam + 1] = x end end
    local function linhas(grupo)
        for _, x in ipairs(grupo) do
            k = k + 1
            local b = linhaFabricar(f, E, k)
            b.dados = x
            b:ClearAllPoints(); b:SetPoint("TOPLEFT", MARGEM_FAB - 4, y)
            b.icone:SetTexture(x.textura or 134400)
            local r, g, bl = corQualidade(x.qualidade)
            E.cor(b.aro, r, g, bl, 0.9)
            b.nome:SetText(x.nome or "?")
            b.nome:SetTextColor(r, g, bl)
            b.sub:SetText(x.atual and ((x.lugar and (x.lugar .. ", ") or "") .. "no lugar de " .. x.atual)
                or ((x.lugar or "Lugar") .. ", que está vazio"))
            local m = textoMelhora(x)
            b.melhora:SetText(m or (x.atual and "melhor" or "novo"))
            if x.pode > 0 then
                b.estado:SetText("tem material")
                b.estado:SetTextColor(0.4, 1, 0.45)
            else
                b.estado:SetText("falta material")
                b.estado:SetTextColor(0.6, 0.6, 0.66)
            end
            b:Show()
            y = y - (ALT_LINHA_FAB + 4)
        end
    end
    if #prontos > 0 then secao("DÁ PARA FAZER AGORA"); linhas(prontos); y = y - 6 end
    if #faltam > 0 then secao("FALTA MATERIAL"); linhas(faltam) end
    f:SetHeight(math.max(-y + 34, math.min(altPai, 220)))
    f:Show()
end

------------------------------------------------------------------------
-- Dentro da janela da profissao do jogo: seta verde nas receitas que fazem um item melhor que o seu,
-- uma linha do Guia no detalhe da receita e um aviso no topo ("2 itens melhores para voce").
-- Na janela de outro addon (Naowh), que o Guia nao conhece por dentro, fica a gaveta ao lado.
------------------------------------------------------------------------
local porReceita, ordemReceitas, proximaReceita = {}, {}, 0
local guiaLinha, guiaAviso

local function setaVerde(t)
    if t.SetAtlas and pcall(t.SetAtlas, t, "bags-greenarrow") then return end
    t:SetTexture("Interface\\Buttons\\UI-MicroStream-Green")
end

local function marcarLinha(row, ed)
    if not row then return end
    ed = ed or (row.GetElementData and row:GetElementData())
    local okD, d = pcall(function() return ed and ed.GetData and ed:GetData() end)
    local ri = okD and type(d) == "table" and d.recipeInfo or nil
    local x = ri and porReceita[ri.recipeID]
    if not row.guiaSeta then
        if not x then return end
        row.guiaSeta = row:CreateTexture(nil, "OVERLAY")
        row.guiaSeta:SetSize(14, 14)
        row.guiaSeta:SetPoint("RIGHT", row, "RIGHT", -6, 0)
        setaVerde(row.guiaSeta)
    end
    row.guiaSeta:SetShown(x ~= nil)
end

local function listaDaProfissao()
    local P = _G.ProfessionsFrame
    local rl = P and P.CraftingPage and P.CraftingPage.RecipeList
    return rl and rl.ScrollBox, rl
end

local function marcarLista()
    local sb = listaDaProfissao()
    if sb and sb.ForEachFrame then pcall(sb.ForEachFrame, sb, function(frame, ed) marcarLinha(frame, ed) end) end
end

local function linhaDetalhe(recipeInfo)
    local P = _G.ProfessionsFrame
    local form = P and P.CraftingPage and P.CraftingPage.SchematicForm
    if not form then return end
    local E = ns.Janela and ns.Janela.estilo
    if not guiaLinha then
        guiaLinha = CreateFrame("Frame", nil, form)
        guiaLinha:SetHeight(40)
        guiaLinha:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 10, 34)
        guiaLinha:SetPoint("BOTTOMRIGHT", form, "BOTTOMRIGHT", -10, 34)
        local fundo = guiaLinha:CreateTexture(nil, "BACKGROUND")
        fundo:SetAllPoints()
        if fundo.SetColorTexture then fundo:SetColorTexture(0.1, 0.45, 0.15, 0.22) end
        local barra = guiaLinha:CreateTexture(nil, "BORDER")
        barra:SetPoint("TOPLEFT"); barra:SetPoint("BOTTOMLEFT"); barra:SetWidth(3)
        if barra.SetColorTexture then barra:SetColorTexture(0.4, 1, 0.45, 0.9) end
        guiaLinha.seta = guiaLinha:CreateTexture(nil, "ARTWORK")
        guiaLinha.seta:SetSize(18, 18)
        guiaLinha.seta:SetPoint("LEFT", 10, 0)
        setaVerde(guiaLinha.seta)
        guiaLinha.t1 = guiaLinha:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        guiaLinha.t1:SetPoint("TOPLEFT", guiaLinha.seta, "TOPRIGHT", 8, 3)
        guiaLinha.mat = guiaLinha:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        guiaLinha.mat:SetPoint("TOPRIGHT", -10, -9)
        guiaLinha.mat:SetJustifyH("RIGHT")
        guiaLinha.t1:SetJustifyH("LEFT")
        guiaLinha.t1:SetTextColor(0.4, 1, 0.45)
        guiaLinha.t2 = guiaLinha:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        guiaLinha.t2:SetPoint("TOPLEFT", guiaLinha.t1, "BOTTOMLEFT", 0, -3)
        guiaLinha.t2:SetPoint("RIGHT", -8, 0)
        guiaLinha.t2:SetJustifyH("LEFT")
    end
    local x = recipeInfo and porReceita[recipeInfo.recipeID]
    if not x then guiaLinha:Hide() return end
    local m = textoMelhora(x)
    guiaLinha.t1:SetText("Melhora o seu equipamento" .. (m and (" (" .. m .. ")") or ""))
    local onde = x.atual and ("Entra no lugar de " .. x.atual .. ".")
        or ("Você está sem nada " .. (x.lugar and ("em " .. x.lugar) or "nesse lugar") .. ".")
    guiaLinha.t2:SetText(onde)
    if x.pode > 0 then
        guiaLinha.mat:SetText("Tem material para " .. x.pode); guiaLinha.mat:SetTextColor(0.4, 1, 0.45)
    else
        guiaLinha.mat:SetText("Falta material"); guiaLinha.mat:SetTextColor(0.6, 0.6, 0.66)
    end
    guiaLinha:Show()
end

local function avisoTopo(n)
    local sb, rl = listaDaProfissao()
    if not rl then return end
    if not guiaAviso then
        local E = ns.Janela and ns.Janela.estilo
        -- Logo acima da lista de receitas, a esquerda da barra de pontos da profissao.
        local P = _G.ProfessionsFrame
        local barra = P.CraftingPage and P.CraftingPage.RankBar
        guiaAviso = CreateFrame("Button", nil, rl)
        guiaAviso:SetHeight(20)
        guiaAviso:SetPoint("BOTTOMLEFT", rl, "TOPLEFT", 0, 4)
        if barra then guiaAviso:SetPoint("RIGHT", barra, "LEFT", -6, 0) else guiaAviso:SetWidth(130) end
        guiaAviso:SetFrameLevel(rl:GetFrameLevel() + 10)
        local fundo = guiaAviso:CreateTexture(nil, "BACKGROUND")
        fundo:SetAllPoints()
        if fundo.SetColorTexture then fundo:SetColorTexture(0.1, 0.45, 0.15, 0.25) end
        local hl = guiaAviso:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        if hl.SetColorTexture then hl:SetColorTexture(0.4, 1, 0.45, 0.12) end
        guiaAviso.seta = guiaAviso:CreateTexture(nil, "ARTWORK")
        guiaAviso.seta:SetSize(14, 14)
        guiaAviso.seta:SetPoint("LEFT", 6, 0)
        setaVerde(guiaAviso.seta)
        guiaAviso.t = guiaAviso:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        guiaAviso.t:SetPoint("LEFT", guiaAviso.seta, "RIGHT", 6, 0)
        guiaAviso.t:SetPoint("RIGHT", -6, 0)
        guiaAviso.t:SetJustifyH("LEFT")
        guiaAviso.t:SetTextColor(0.4, 1, 0.45)
        if guiaAviso.t.SetWordWrap then guiaAviso.t:SetWordWrap(false) end
        -- Clique: vai para a proxima receita boa para voce.
        guiaAviso:SetScript("OnClick", function()
            if #ordemReceitas == 0 then return end
            proximaReceita = proximaReceita % #ordemReceitas + 1
            local id = ordemReceitas[proximaReceita]
            if C_TradeSkillUI and C_TradeSkillUI.OpenRecipe then pcall(C_TradeSkillUI.OpenRecipe, id) end
        end)
        guiaAviso:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("Guia Forever", 1, 0.82, 0.35)
            GameTooltip:AddLine("As receitas com a seta verde fazem algo melhor do que você está usando. Clique aqui para passar por elas.", 1, 1, 1, true)
            GameTooltip:Show()
        end)
        guiaAviso:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    if n == 0 then guiaAviso:Hide() return end
    guiaAviso.t:SetText(n == 1 and "1 melhor" or (n .. " melhores"))
    guiaAviso:Show()
end

local ganchosProf = false
local function engatarProfissao()
    if ganchosProf then return end
    local P = _G.ProfessionsFrame
    local sb = listaDaProfissao()
    local form = P and P.CraftingPage and P.CraftingPage.SchematicForm
    if not (sb and form) then return end
    ganchosProf = true
    if ScrollUtil and ScrollUtil.AddAcquiredFrameCallback then
        pcall(ScrollUtil.AddAcquiredFrameCallback, sb, function(_, frame, ed) pcall(marcarLinha, frame, ed) end, It, true)
    end
    if sb.Update then pcall(hooksecurefunc, sb, "Update", function() pcall(marcarLista) end) end
    if form.Init then pcall(hooksecurefunc, form, "Init", function(_, recipeInfo) pcall(linhaDetalhe, recipeInfo) end) end
end

------------------------------------------------------------------------
-- Faixa "Subir agora", colada embaixo da janela da profissao do jogo: o que da ponto e da para fazer
-- ja com o que esta na bolsa; se nada, as receitas mais baratas de completar (com o que falta).
------------------------------------------------------------------------
local faixaSubir
-- Cor e palavra de cada dificuldade (as mesmas do jogo): laranja sempre, amarela quase sempre, verde as vezes.
local COR_DIF = { [0] = { 1, 0.55, 0.25 }, [1] = { 1, 0.82, 0.25 }, [2] = { 0.25, 0.75, 0.34 } }
local PONTO_DIF = { [0] = "dá 1 ponto", [1] = "quase sempre dá 1 ponto", [2] = "às vezes dá 1 ponto" }
local LARG_FAIXA_MIN = 300

local function hexDe(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end

local function criarFaixaSubir(P, E)
    local f = CreateFrame("Frame", "GuiaForeverSubirAgora", P)
    f:SetPoint("TOPLEFT", P, "BOTTOMLEFT", 4, 2)
    f:SetPoint("TOPRIGHT", P, "BOTTOMRIGHT", -4, 2)
    f:SetHeight(120)
    -- Na frente de tudo que estiver embaixo (a janela do Guia aparecia por transparencia).
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    local base = f:CreateTexture(nil, "BACKGROUND", nil, -2)
    base:SetAllPoints()
    if base.SetColorTexture then base:SetColorTexture(0.04, 0.04, 0.06, 1) end
    local fundo = f:CreateTexture(nil, "BACKGROUND", nil, -1)
    fundo:SetAllPoints()
    E.degrade(fundo, E.FUNDO_CIMA, E.FUNDO_BAIXO)
    E.moldura(f, 0.79, 0.64, 0.29, 1)
    -- Cabecalho: selo do Guia, titulo e quanto falta para o teto.
    f.selo = f:CreateTexture(nil, "ARTWORK")
    f.selo:SetSize(18, 18)
    f.selo:SetPoint("TOPLEFT", 12, -9)
    f.selo:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.titulo = E.texto(f, "GameFontNormal", 300, 1, 0.78, 0.25)
    f.titulo:SetPoint("LEFT", f.selo, "RIGHT", 8, 0)
    f.nivel = E.texto(f, "GameFontDisableSmall", 260)
    f.nivel:SetPoint("TOPRIGHT", -14, -12)
    f.nivel:SetJustifyH("RIGHT")
    -- Cartao de resumo: rotulo pequeno, valor grande, dica a direita (o mesmo do Mercado).
    local c = CreateFrame("Frame", nil, f)
    c:SetHeight(44)
    c:SetPoint("TOPLEFT", 10, -34)
    c:SetPoint("TOPRIGHT", -10, -34)
    c.fundo = c:CreateTexture(nil, "BACKGROUND")
    c.fundo:SetAllPoints()
    c.barra = c:CreateTexture(nil, "BORDER")
    c.barra:SetPoint("TOPLEFT"); c.barra:SetPoint("BOTTOMLEFT"); c.barra:SetWidth(3)
    c.rotulo = E.texto(c, "GameFontDisableSmall", 260)
    c.rotulo:SetPoint("TOPLEFT", 12, -7)
    c.valor = E.texto(c, "GameFontNormalLarge", 260)
    c.valor:SetPoint("BOTTOMLEFT", 12, 6)
    if c.valor.SetWordWrap then c.valor:SetWordWrap(false) end
    c.dica = E.texto(c, "GameFontHighlightSmall", 300, 0.78, 0.76, 0.7)
    c.dica:SetPoint("RIGHT", -12, 0)
    c.dica:SetJustifyH("RIGHT")
    f.cartao = c
    -- Secao: rotulo dourado e um extra cinza a direita.
    f.secao = E.texto(f, "GameFontNormalSmall", 300, 1, 0.82, 0.35)
    f.secaoExtra = E.texto(f, "GameFontDisableSmall", 260)
    f.secaoExtra:SetJustifyH("RIGHT")
    f.linhas = {}
    for k = 1, 3 do
        local b = CreateFrame("Button", nil, f)
        b:SetHeight(36)
        b.zebra = b:CreateTexture(nil, "BACKGROUND", nil, 2)
        b.zebra:SetAllPoints()
        if b.zebra.SetColorTexture then b.zebra:SetColorTexture(1, 1, 1, (k % 2 == 1) and 0.035 or 0.012) end
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        if hl.SetColorTexture then hl:SetColorTexture(1, 0.85, 0.4, 0.10) end
        b.aro = b:CreateTexture(nil, "BACKGROUND", nil, 3)
        b.aro:SetSize(30, 30)
        b.aro:SetPoint("LEFT", 3, 0)
        b.icone = b:CreateTexture(nil, "ARTWORK")
        b.icone:SetSize(28, 28)
        b.icone:SetPoint("CENTER", b.aro, "CENTER")
        b.icone:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.nome = E.texto(b, "GameFontHighlightSmall", 300)
        b.nome:SetPoint("TOPLEFT", b.icone, "TOPRIGHT", 8, -1)
        if b.nome.SetWordWrap then b.nome:SetWordWrap(false) end
        b.sub = E.texto(b, "GameFontDisableSmall", 300)
        b.sub:SetPoint("BOTTOMLEFT", b.icone, "BOTTOMRIGHT", 8, 1)
        if b.sub.SetWordWrap then b.sub:SetWordWrap(false) end
        b.valor = E.texto(b, "GameFontHighlightSmall", 140)
        b.valor:SetPoint("TOPRIGHT", -6, -4)
        b.valor:SetJustifyH("RIGHT")
        b.valor2 = E.texto(b, "GameFontDisableSmall", 160)
        b.valor2:SetPoint("BOTTOMRIGHT", -6, 4)
        b.valor2:SetJustifyH("RIGHT")
        if b.valor2.SetWordWrap then b.valor2:SetWordWrap(false) end
        b:SetScript("OnClick", function(self)
            if self.receita and C_TradeSkillUI and C_TradeSkillUI.OpenRecipe then pcall(C_TradeSkillUI.OpenRecipe, self.receita) end
        end)
        -- Dica: cada material que falta, quanto custa e onde comprar.
        b:SetScript("OnEnter", function(self)
            local r = self.dados
            if not r or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(r.nome or "", 1, 1, 1)
            local cor = COR_DIF[r.dif] or COR_DIF[2]
            GameTooltip:AddLine(PONTO_DIF[r.dif] or "", cor[1], cor[2], cor[3])
            local Din = ns.Dinheiro
            if r.falta then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Para fazer 1, compre:", 1, 0.82, 0.35)
                for _, m in ipairs(r.falta) do
                    local nome = (Din and Din.NomeItem and Din.NomeItem(m.id)) or "item"
                    local onde = m.de == "loja" and "vendedor" or (m.de == "leilao" and "Leilão" or "sem preço")
                    GameTooltip:AddDoubleLine(m.n .. "  " .. nome, m.preco and ((Din and Din.Moedas(m.preco * m.n) or "") .. "  " .. onde) or onde,
                        1, 1, 1, 0.8, 0.8, 0.8)
                end
            else
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Você tem material para fazer " .. (r.pode or 0) .. ".", 0.4, 1, 0.45)
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Clique para abrir a receita.", 0.6, 0.6, 0.6)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        f.linhas[k] = b
    end
    return f
end

local function nomesCurtos(falta)
    local Din = ns.Dinheiro
    local t = {}
    for _, m in ipairs(falta or {}) do
        t[#t + 1] = m.n .. " " .. ((Din and Din.NomeItem and Din.NomeItem(m.id)) or "item")
    end
    if #t <= 1 then return t[1] or "" end
    return table.concat(t, ", ", 1, #t - 1) .. " e " .. t[#t]
end

function It.MostrarSubir(d)
    local P = _G.ProfessionsFrame
    local _, nomePai = janelaDaProfissao()
    if not (P and nomePai == "ProfessionsFrame") or type(d) ~= "table" then
        if faixaSubir then faixaSubir:Hide() end
        return
    end
    local E = ns.Janela and ns.Janela.estilo
    if not E then return end
    faixaSubir = faixaSubir or criarFaixaSubir(P, E)
    local f = faixaSubir
    local Din = ns.Dinheiro
    local moedas = function(c) return Din and Din.Moedas and Din.Moedas(c) or tostring(c) end
    local prontas, faltam = d.prontas or {}, d.faltam or {}
    -- Cabecalho
    -- Selo: o icone da propria profissao.
    local icone = 134400
    if type(GetProfessions) == "function" then
        local r = { pcall(GetProfessions) }
        for k = 2, 8 do
            if r[1] and r[k] then
                local ok, nome, ic = chamar(GetProfessionInfo, r[k])
                if ok and nome == d.prof and ic then icone = ic end
            end
        end
    end
    f.selo:SetTexture(icone)
    f.titulo:SetText("Subir " .. (d.prof or "profissão"))
    if d.nivel and d.teto and d.teto > d.nivel then
        local faltaP = d.teto - d.nivel
        f.nivel:SetText(d.nivel .. " de " .. d.teto .. "  ·  faltam " .. faltaP .. (faltaP == 1 and " ponto" or " pontos"))
    else
        f.nivel:SetText("")
    end
    local c = f.cartao
    local function cartao(rotulo, valor, dica, r, g, b)
        c.fundo:SetColorTexture(r, g, b, 0.08)
        c.barra:SetColorTexture(r, g, b, 0.9)
        c.rotulo:SetText(rotulo)
        c.valor:SetText(valor)
        c.dica:SetText(dica or "")
        local wd = (dica and dica ~= "" and c.dica.GetStringWidth) and (c.dica:GetStringWidth() or 0) or 0
        c.valor:SetWidth(math.max(60, c:GetWidth() - 24 - wd - 18))
    end
    for _, b in ipairs(f.linhas) do b:Hide() end
    local lista
    if #prontas > 0 then
        local pontos = 0
        for _, r in ipairs(prontas) do if r.dif <= 1 then pontos = pontos + (r.pode or 0) elseif r.dif == 2 then pontos = pontos + 1 end end
        cartao("VOCÊ JÁ PODE SUBIR", "|cff66e07a+" .. pontos .. (pontos == 1 and " ponto" or " pontos") .. "|r",
            "Você já tem o material na bolsa.\nÉ só fazer as receitas abaixo.", 0.3, 0.9, 0.4)
        f.secao:SetText("FAÇA AGORA")
        f.secaoExtra:SetText("clique para abrir a receita")
        lista = prontas
    elseif #faltam > 0 then
        local r1 = faltam[1]
        cartao("O PONTO MAIS BARATO", r1.custo and (moedas(r1.custo) .. " por 1 ponto") or "sem preço",
            "Falta material na bolsa para subir.\nCompre e faça uma receita abaixo.", 1, 0.82, 0.35)
        f.secao:SetText("COMPRE E FAÇA")
        f.secaoExtra:SetText("da mais barata para a mais cara")
        lista = faltam
    else
        cartao("NENHUMA RECEITA DÁ PONTO", "Vá ao instrutor", "As suas receitas já não sobem.\nAprenda receitas novas.", 0.6, 0.6, 0.65)
        f.secao:SetText("")
        f.secaoExtra:SetText("")
        lista = {}
    end
    local y = -34 - 44 - 10
    if #lista > 0 then
        f.secao:ClearAllPoints(); f.secao:SetPoint("TOPLEFT", 12, y); f.secao:Show()
        f.secaoExtra:ClearAllPoints(); f.secaoExtra:SetPoint("TOPRIGHT", -12, y); f.secaoExtra:Show()
        y = y - 16
    else
        f.secao:Hide(); f.secaoExtra:Hide()
    end
    for k, r in ipairs(lista) do
        local b = f.linhas[k]
        if not b then break end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 8, y)
        b:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, y)
        y = y - 36
        b.dados, b.receita = r, r.id
        b.icone:SetTexture(r.icone or 134400)
        local cor = COR_DIF[r.dif] or COR_DIF[2]
        b.aro:SetColorTexture(cor[1], cor[2], cor[3], 0.9)
        b.nome:SetText(r.nome or "?")
        if r.falta then
            b.sub:SetText("compre " .. nomesCurtos(r.falta))
            b.valor:SetText(r.custo and ("|cffffd86bcusta " .. moedas(r.custo) .. "|r") or "|cff9a9484sem preço|r")
        else
            b.sub:SetText("|cff66e07avocê tem material para fazer " .. r.pode .. "|r")
            b.valor:SetText("|cff66e07afaça " .. r.pode .. "|r")
        end
        b.valor2:SetText(hexDe(cor) .. (PONTO_DIF[r.dif] or "") .. "|r")
        -- O texto de baixo para antes do da direita.
        local w2 = b.valor2.GetStringWidth and (b.valor2:GetStringWidth() or 0) or 0
        local largura = (b:GetWidth() or 500) - 2 - 30 - 8 - w2 - 16
        if largura > 60 then b.sub:SetWidth(largura) end
        b:Show()
    end
    f:SetHeight(-y + 8)
    f:Show()
end

function It.MostrarFabricar(lista)
    lista = lista or {}
    porReceita, ordemReceitas = {}, {}
    local ligado = ns.Ligado and ns.Ligado("fabricacao")
    if ligado then
        for _, x in ipairs(lista) do
            if x.receita then porReceita[x.receita] = x; ordemReceitas[#ordemReceitas + 1] = x.receita end
        end
    end
    local _, nomePai = janelaDaProfissao()
    if nomePai == "ProfessionsFrame" and listaDaProfissao() then
        if quadroFabricar then quadroFabricar:Hide() end
        engatarProfissao()
        marcarLista()
        avisoTopo(ligado and #ordemReceitas or 0)
        local form = _G.ProfessionsFrame.CraftingPage.SchematicForm
        local okR, ri = pcall(function() return form.GetRecipeInfo and form:GetRecipeInfo() end)
        pcall(linhaDetalhe, okR and ri or nil)
        return
    end
    if not ligado then return It.EsconderFabricar() end
    return mostrarGaveta(lista)
end

-- Desligado ou janela fechada: tira tudo (gaveta, setas, aviso e linha do detalhe).
function It.EsconderFabricar()
    if quadroFabricar then quadroFabricar:Hide() end
    porReceita, ordemReceitas = {}, {}
    if guiaAviso then guiaAviso:Hide() end
    if guiaLinha then guiaLinha:Hide() end
    pcall(marcarLista)
end
