-- Guia Forever: rotas de talento para upar, por classe (IDs de magia na ordem dos pontos, nivel 10 ao 60).
-- Um ID repetido = mais um ponto no mesmo talento. Classe sem rota: o Guia so avisa que ha ponto livre.
local ADDON, ns = ...
ns.ROTAS = ns.ROTAS or {}

ns.ROTAS.HUNTER = { 19552, 19552, 19552, 19552, 19552, 1223755, 1223755, 19583, 19583, 19583, 19559, 19559, 19596, 19616, 19616, 19598, 19598, 19598, 19598, 19598, 19577, 19590, 19590, 19616, 19616, 19621, 19621, 19621, 19621, 19621, 19574, 19426, 19426, 19426, 19426, 19426, 1223984, 1223984, 1223984, 1223984, 1223984, 19416, 19416, 19416, 19416, 19416, 19485, 19485, 19485, 19485, 19485 } -- Beast Mastery Leveling (31 BM / 20 MM), Warcraft Tavern: https://www.warcrafttavern.com/forever/guides/hunter-leveling/ (calc: https://www.warcrafttavern.com/forever/tools/talent-calculator/hunter#?t=A1111144222889aaeeeeehjjaammmmmpB222226666655555eeeee)
ns.ROTAS.ROGUE = { 14144, 14144, 13732, 13732, 14162, 14162, 14162, 13713, 13713, 13713, 13705, 13705, 14251, 13705, 13742, 13742, 1329265, 1310711, 30919, 30919, 18427, 18427, 13877, 13715, 13715, 13960, 13960, 13960, 13960, 13960, 1329284, 1329284, 13750, 1329284, 1329284, 1329284, 1329265, 18427, 14138, 14138, 14138, 14165, 14165, 14165, 14138, 14138, 14128, 14128, 14156, 14156, 14156 } -- Combat Leveling (15 Assassination / 36 Combat), Warcraft Tavern: https://www.warcrafttavern.com/forever/guides/rogue-leveling/ (calc: https://www.warcrafttavern.com/forever/tools/talent-calculator/rogue#?t=A11B11000555669688bdeeffhggiiiiimmpmmmbfA22277722aa444)

ns.ROTAS.PRIEST = { 14524, 14524, 15270, 15270, 15270, 15270, 15270, 15275, 15275, 17322, 17322, 15260, 15407, 1225139, 1225139, 15260, 15260, 15286, 15257, 15257, 15257, 15260, 15487, 1309950, 1309950, 15260, 15273, 1310076, 1310076, 15259, 15259, 15259, 15473, 15259, 15259, 14913, 14913, 14913, 1225132, 1225132, 1225132, 1225132, 1225132, 18551, 18551, 18551, 14521, 14521, 14521, 14751, 18551 } -- Shadow Priest leveling 15/3/33 (WoW Forever), order from https://kami-labs.fr/en/wow-forever/build-pretre-ombre-leveling-wow-forever/ (based on https://mobalytics.gg/wow-forever/classes/priest-leveling-guide)
ns.ROTAS.SHAMAN = { 16255, 16255, 16255, 16255, 16255, 415140, 415140, 415140, 17485, 17485, 1223030, 16266, 16266, 16266, 17485, 17364, 16262, 16262, 16256, 16256, 1223031, 1223031, 16179, 16179, 16179, 16179, 16179, 1223033, 1223033, 1223033, 16173, 16173, 408510, 30812, 30812, 16256, 408498, 408498, 408498, 408498, 408498, 425336, 16268, 16256, 16256, 17485, 17485, 16035, 16035, 16035, 16035 } -- Enhancement Shaman leveling 4/36/11 (WoW Forever), order from https://kami-labs.fr/en/wow-forever/build-chaman-amelioration-leveling-wow-forever/ (based on https://mobalytics.gg/wow-forever/classes/shaman-leveling-guide)

-- Warlock: Affliction Leveling Build (41/7/3), Warcraft Tavern WoW Forever warlock leveling guide
-- https://www.warcrafttavern.com/forever/guides/warlock-leveling/
-- calc: https://www.warcrafttavern.com/forever/tools/talent-calculator/warlock#?t=A00111112222266688999abbbcccccddhiiimmmmmpB3333377C111
ns.ROTAS.WARLOCK = {
    17810, 17810, 17810, 17810, 17810,          -- 10-14 Improved Corruption 5/5
    18174, 18174, 18174,                        -- 15-17 Suppression 3/5
    18769, 18769, 18769, 18769, 18769,          -- 18-22 Unholy Power 5/5 (Demonology)
    1225214, 1225214,                           -- 23-24 Demonic Energies 2/2 (Demonology)
    403511, 403511, 403511,                     -- 25-27 Improved Drains 3/3
    18288,                                      -- 28    Amplify Curse
    18827, 18827,                               -- 29-30 Improved Curse/Bane of Agony 2/2
    18174, 18174,                               -- 31-32 Suppression 5/5
    427712, 427712, 427712,                     -- 33-35 Pandemic 3/3
    18182,                                      -- 36    Improved Life Tap 1/2
    18265,                                      -- 37    Siphon Life
    17804, 17804, 17804,                        -- 38-40 Soul Siphon 3/3
    18182,                                      -- 41    Improved Life Tap 2/2
    18271, 18271, 18271, 18271, 18271,          -- 42-46 Shadow Mastery 5/5
    1316697,                                    -- 47    Wrack
    1310949, 1310949, 1310949, 1310949, 1310949,-- 48-52 Malevolence 5/5
    17783, 17783, 17783,                        -- 53-55 Fel Concentration 3/3
    18094, 18094,                               -- 56-57 Nightfall 2/2
    17793, 17793, 17793,                        -- 58-60 Improved Shadow Bolt 3/5 (Destruction)
} -- Affliction Leveling (Warcraft Tavern, WoW Forever): https://www.warcrafttavern.com/forever/guides/warlock-leveling/

-- Druid: Feral Leveling Build (9/37/5), Warcraft Tavern WoW Forever druid leveling guide (order = calculator point order)
-- https://www.warcrafttavern.com/forever/guides/druid-leveling/
-- calc: https://www.warcrafttavern.com/forever/tools/talent-calculator/druid#?t=B1111144555a99bbedffchccjjkkkkkqpC22222A222227766B22222
ns.ROTAS.DRUID = {
    16934, 16934, 16934, 16934, 16934,          -- 10-14 Ferocity 5/5
    17002, 17002,                               -- 15-16 Feral Swiftness 2/2
    16947, 16947, 16947,                        -- 17-19 Feral Instinct 3/3
    1238122,                                    -- 20    Feral Charge
    16998, 16998,                               -- 21-22 Savage Fury 2/2
    16942, 16942,                               -- 23-24 Sharpened Claws 2/2
    1328613,                                    -- 25    Predatory Discipline
    1328617,                                    -- 26    Lacerate
    16958, 16958,                               -- 27-28 Primal Fury 2/2
    16972,                                      -- 29    Predatory Strikes 1/3
    17007,                                      -- 30    Leader of the Pack
    16972, 16972,                               -- 31-32 Predatory Strikes 3/3
    1223242, 1223242,                           -- 33-34 Natural Instinct 2/2
    1223246, 1223246, 1223246, 1223246, 1223246,-- 35-39 Rend and Tear 5/5
    1322605,                                    -- 40    Shifting Power
    407995,                                     -- 41    Primal Bite
    17003, 17003, 17003, 17003, 17003,          -- 42-46 Heart of the Wild 5/5 (Restoration)
    1223081, 1223081, 1223081, 1223081, 1223081,-- 47-51 Genesis 5/5 (Balance)
    16819, 16819,                               -- 52-53 Nature's Reach 2/2 (Balance)
    1223082, 1223082,                           -- 54-55 Nature's Majesty 2/2 (Balance)
    17056, 17056, 17056, 17056, 17056,          -- 56-60 Furor 5/5 (Feral)
} -- Feral Leveling (Warcraft Tavern, WoW Forever): https://www.warcrafttavern.com/forever/guides/druid-leveling/

ns.ROTAS.WARRIOR = { 12286, 12286, 12286, 16462, 16462, 12295, 12295, 12295, 12290, 12290, 12296, 12834, 12834, 12834, 16462, 12163, 12163, 12163, 16493, 16493, 1290261, 1290261, 1290261, 1290261, 1290261, 1289682, 1289682, 12292, 1310222, 16462, 12294, 16462, 12320, 12320, 12320, 12320, 12320, 12322, 12322, 12322, 12322, 12322, 12323, 12317, 12317, 12317, 12317, 12317, 20502, 20502, 16487 } -- Arms 2H leveling 32/19/0 (Mortal Strike at 40), adapted from Classic Era Arms leveling to the Forever tree using Forever guides: https://www.warcrafttavern.com/forever/guides/warrior-leveling/ , https://www.method.gg/wow-forever/wow-forever-warrior-leveling-guide-and-talents , https://conquestcapped.com/guides/wow-forever/wow-forever-warrior-leveling/
ns.ROTAS.PALADIN = { 20101, 20101, 20101, 20101, 20101, 1311074, 1311074, 1311074, 20117, 20117, 20375, 20117, 26022, 26022, 25956, 1311087, 20111, 20111, 20111, 25956, 20049, 20049, 20049, 20066, 9452, 1311084, 1311084, 1311084, 1311084, 1311084, 1310735, 9452, 9452, 20262, 20262, 20262, 20262, 20262, 20224, 20224, 20224, 20224, 20224, 1310899, 1310899, 20257, 20257, 20257, 20257, 20257, 20210 } -- Retribution leveling 13/5/33 (Unsealed Wrath at 40), Forever-specific talent picks: https://conquestcapped.com/guides/wow-forever/wow-forever-paladin-leveling/

------------------------------------------------------------------------
-- Estilos de talento: cada classe tem o caminho padrao (ns.ROTAS) e outros estilos (ns.ESTILOS).
-- A escolha fica por personagem (MagoGuiaCharDB.estiloTalento) e muda nas opcoes.
------------------------------------------------------------------------
ns.ESTILOS = ns.ESTILOS or {}
-- Nomes iguais aos dos ramos no jogo em portugues. O primeiro e o padrao.
ns.NOMES_ESTILO = {
    MAGE    = { { "padrao", "Gelo" }, { "fogo", "Fogo" }, { "arcano", "Arcano" } },
    WARLOCK = { { "padrao", "Suplício" }, { "demonologia", "Demonologia" }, { "destruicao", "Destruição" } },
    DRUID   = { { "padrao", "Combate Feral" }, { "equilibrio", "Equilíbrio" }, { "restauracao", "Restauração" } },
    HUNTER  = { { "padrao", "Domínio das Feras" }, { "precisao", "Precisão" }, { "sobrevivencia", "Sobrevivência" } },
    ROGUE   = { { "padrao", "Combate" }, { "assassinato", "Assassinato" }, { "sutileza", "Sutileza" } },
    PRIEST  = { { "padrao", "Sombra" }, { "sagrado", "Sagrado" }, { "disciplina", "Disciplina" } },
    SHAMAN  = { { "padrao", "Aperfeiçoamento" }, { "elemental", "Elemental" }, { "restauracao", "Restauração" } },
    WARRIOR = { { "padrao", "Armas" }, { "furia", "Fúria" }, { "protecao", "Proteção" } },
    PALADIN = { { "padrao", "Retribuição" }, { "protecao", "Proteção" }, { "sagrado", "Sagrado" } },
}

for classe in pairs(ns.NOMES_ESTILO) do ns.ESTILOS[classe] = ns.ESTILOS[classe] or {} end

local function minhaClasse()
    local _, c = UnitClass("player")
    return c
end

-- Estilos que existem de verdade para a classe (o padrao e os que tem caminho pesquisado).
function ns.EstilosDaClasse(classe)
    classe = classe or minhaClasse()
    local lista = {}
    for i, par in ipairs(ns.NOMES_ESTILO[classe] or {}) do
        if i == 1 or (ns.ESTILOS[classe] and ns.ESTILOS[classe][par[1]]) then lista[#lista + 1] = par end
    end
    return lista
end

function ns.EstiloAtual(classe)
    local escolhido = type(MagoGuiaCharDB) == "table" and MagoGuiaCharDB.estiloTalento
    for _, par in ipairs(ns.EstilosDaClasse(classe)) do
        if par[1] == escolhido then return par[1], par[2] end
    end
    local lista = ns.EstilosDaClasse(classe)
    return "padrao", lista[1] and lista[1][2]
end

-- Caminho de pontos do estilo escolhido (nil para o padrao do Mago, que vem de Dados.lua).
function ns.RotaAtual(classe)
    classe = classe or minhaClasse()
    local estilo = ns.EstiloAtual(classe)
    if estilo ~= "padrao" and ns.ESTILOS[classe] and ns.ESTILOS[classe][estilo] then return ns.ESTILOS[classe][estilo] end
    return ns.ROTAS[classe]
end

-- Passa para o proximo estilo da classe (volta ao primeiro no fim).
function ns.ProximoEstilo(classe)
    local lista = ns.EstilosDaClasse(classe)
    if #lista < 2 then return end
    local atual = ns.EstiloAtual(classe)
    local prox = lista[1]
    for i, par in ipairs(lista) do
        if par[1] == atual then prox = lista[i % #lista + 1] end
    end
    if type(MagoGuiaCharDB) ~= "table" then MagoGuiaCharDB = {} end
    MagoGuiaCharDB.estiloTalento = prox[1] ~= "padrao" and prox[1] or nil
    return prox[2]
end

-- Caminhos dos outros estilos (51 pontos, nivel 10 ao 60). Conferidos contra a arvore do jogo pelo teste conferir-rotas.py.

ns.ESTILOS.MAGE.fogo = {
    29438, 29438, 29438,                        -- 10-12 Precision 3/3 (Frost)
    11069, 11069, 11069, 11069, 11069,          -- 13-17 Accelerant 5/5
    11119, 11119, 11119, 11119, 11119,          -- 18-22 Ignite 5/5
    11366,                                      -- 23    Pyroblast 1/1
    11083, 11083, 11083,                        -- 24-26 Burning Soul 3/3
    18459,                                      -- 27    Incineration 1/5
    400624,                                     -- 28    Heating Up 1/1
    18459, 18459, 18459, 18459,                 -- 29-32 Incineration 5/5
    11115, 11115, 11115,                        -- 33-35 Critical Mass 3/3
    11078, 11078,                               -- 36-37 Improved Fire Blast 2/2
    11124, 11124, 11124,                        -- 38-40 Fire Power 3/3
    11095, 11095,                               -- 41-42 Improved Scorch 2/3
    11129,                                      -- 43    Combustion 1/1
    11095,                                      -- 44    Improved Scorch 3/3
    11237, 11237, 11237, 11237, 11237,          -- 45-49 Improved Channeling 5/5 (Arcane)
    400588, 400588,                             -- 50-51 Missile Barrage 2/2 (Arcane)
    11213, 11213, 11213, 11213, 11213,          -- 52-56 Arcane Concentration 5/5 (Arcane)
    29074, 29074, 29074,                        -- 57-59 Master of Elements 3/3
    11210,                                      -- 60    Arcane Subtlety 1/2 (Arcane)
} -- Fire leveling 13/35/3 (WoW Forever), order = calculator point order: https://www.warcrafttavern.com/forever/guides/mage-leveling/ (calc: https://www.warcrafttavern.com/forever/tools/talent-calculator/mage#?t=C222B2222244444a8881e1111hhhbbmmmccpcA111117766666BfffA4)

ns.ESTILOS.WARLOCK.demonologia = {
    18769, 18769, 18769, 18769, 18769,          -- 10-14 Unholy Power 5/5
    1225214, 1225214,                           -- 15-16 Demonic Energies 2/2
    18731, 18731, 18731,                        -- 17-19 Fel Vitality 3/3
    18709, 18709,                               -- 20-21 Master Summoner 2/2
    18754, 18754, 18754,                        -- 22-24 Improved Sayaad 3/3
    1293695, 1293695, 1293695,                  -- 25-27 Demonic Brand 3/3
    18788,                                      -- 28    Demonic Sacrifice 1/1
    18708,                                      -- 29    Fel Domination 1/1
    18697,                                      -- 30    Demonic Embrace 1/5
    19028,                                      -- 31    Soul Link 1/1
    412732, 412732, 412732,                     -- 32-34 Demonic Knowledge 3/3
    23785, 23785, 23785, 23785, 23785,          -- 35-39 Master Demonologist 5/5
    425464,                                     -- 40    Demonic Pact 1/1
    17810, 17810, 17810, 17810, 17810,          -- 41-45 Improved Corruption 5/5 (Affliction)
    18174, 18174, 18174, 18174, 18174,          -- 46-50 Suppression 5/5 (Affliction)
    18182, 18182,                               -- 51-52 Improved Life Tap 2/2 (Affliction)
    403511, 403511, 403511,                     -- 53-55 Improved Drains 3/3 (Affliction)
    427712, 427712, 427712,                     -- 56-58 Pandemic 3/3 (Affliction)
    1310949, 1310949,                           -- 59-60 Malevolence 2/5 (Affliction)
} -- Demonology leveling 20/31/0, no-respec variant (Demonology from 10, Demonic Brand 25-27, Demonic Pact 40, then Affliction), final build and level milestones from https://www.warcrafttavern.com/forever/guides/warlock-leveling/ (calc: https://www.warcrafttavern.com/forever/tools/talent-calculator/warlock#?t=A001111122222666bbbccB233333666778889aaefffhiiimmmmmp)

ns.ESTILOS.DRUID.equilibrio = {
    16814, 16814,                               -- 10-11 Starlight Wrath 2/5
    1223081, 1223081, 1223081, 1223081, 1223081, -- 12-16 Genesis 5/5
    16845, 16845, 16845,                        -- 17-19 Moonglow 3/3
    16819, 16819,                               -- 20-21 Nature's Reach 2/2
    1223082, 1223082,                           -- 22-23 Nature's Majesty 2/2
    1223083,                                    -- 24    Nature's Splendor 1/1
    5570,                                       -- 25    Insect Swarm 1/1
    16821, 16821,                               -- 26-27 Moon and Stars 2/2
    16918, 16918, 16918,                        -- 28-30 Improved Entangling Roots 3/3
    16880,                                      -- 31    Nature's Grace 1/1
    408248, 408248, 408248,                     -- 32-34 Eclipse 3/3
    16909, 16909, 16909, 16909, 16909,          -- 35-39 Vengeance 5/5
    24858,                                      -- 40    Moonkin Form 1/1
    16850, 16850,                               -- 41-42 Improved Starfire 2/2
    16814, 16814, 16814,                        -- 43-45 Starlight Wrath 5/5
    17063, 17063, 17063, 17063, 17063,          -- 46-50 Nature's Focus 5/5 (Restoration)
    17069, 17069, 17069, 17069, 17069,          -- 51-55 Naturalist 5/5 (Restoration)
    17106, 17106, 17106,                        -- 56-58 Reflection 3/3 (Restoration)
    17003, 17003,                               -- 59-60 Heart of the Wild 2/5 (Restoration)
} -- Balance leveling 36/0/15 (WoW Forever), order from https://kami-labs.fr/en/wow-forever/build-druide-equilibre-leveling-wow-forever/ (based on https://www.method.gg/wow-forever/wow-forever-druid-leveling-guide-and-talents, adapted to 25 Nov hotfixes)

-- Marksmanship leveling 5/46/0 (point order = Warcraft Tavern calculator order)
ns.ESTILOS.HUNTER.precisao = {
    19426, 19426, 19426, 19426, 19426,          -- 10-14 Lethal Attacks 5/5
    1223984, 1223984, 1223984, 1223984, 1223984,-- 15-19 Careful Aim 5/5
    19416, 19416, 19416, 19416, 19416,          -- 20-24 Efficiency 5/5
    19485, 19485, 19485, 19485, 19485,          -- 25-29 Mortal Shots 5/5
    1299346,                                    -- 30    Trueshot Aura
    415405, 415405,                             -- 31-32 Rapid Killing 2/2
    1223987, 1223987,                           -- 33-34 Rapid Recuperation 2/2
    19461, 19461, 19461,                        -- 35-37 Barrage 3/3
    19507, 19507,                               -- 38-39 Ranged Weapon Specialization 2/5
    1310687,                                    -- 40    Sniper Shot
    19507, 19507, 19507,                        -- 41-43 Ranged Weapon Specialization 5/5
    19552, 19552, 19552, 19552, 19552,          -- 44-48 Deadly Aspects 5/5 (Beast Mastery)
    19454, 19454, 19454, 19454, 19454,          -- 49-53 Improved Arcane Shot 5/5
    19498, 19498, 19498,                        -- 54-56 Hawk Eye 3/3
    1310661, 1310661, 1310661,                  -- 57-59 Improved Stings 3/3
    415370,                                     -- 60    Lone Wolf
} -- Marksmanship leveling 5/46/0 (WoW Forever): https://www.warcrafttavern.com/forever/guides/hunter-leveling/ (calc: https://www.warcrafttavern.com/forever/tools/talent-calculator/hunter#?t=B222226666655555eeeeed88ggiiimmpmmmA11111B99999000444b)

-- Assassination leveling 36/10/5 (point order = Warcraft Tavern calculator order)
ns.ESTILOS.ROGUE.assassinato = {
    14144, 14144,                               -- 10-11 Remorseless Attacks 2/2
    14138, 14138, 14138, 14138, 14138,          -- 12-16 Malice 5/5
    14165, 14165, 14165,                        -- 17-19 Improved Slice and Dice 3/3
    14128, 14128,                               -- 20-21 Lethality 2/2
    14156, 14156, 14156,                        -- 22-24 Ruthlessness 3/3
    14113, 14113, 14113, 14113, 14113,          -- 25-29 Improved Poisons 5/5
    1329328,                                    -- 30    Venom
    14179, 14179, 14179, 14179, 14179,          -- 31-35 Relentless Strikes 5/5
    14186, 14186, 14186,                        -- 36-38 Seal Fate 3/3
    16513,                                      -- 39    Vile Poisons 1/5
    399956,                                     -- 40    Mutilate
    16513, 16513, 16513, 16513,                 -- 41-44 Vile Poisons 5/5
    14057, 14057, 14057, 14057, 14057,          -- 45-49 Opportunity 5/5 (Subtlety)
    14177,                                      -- 50    Cold Blood
    14162, 14162, 14162,                        -- 51-53 Coup de Grace 3/3 (Combat)
    13712, 13712,                               -- 54-55 Lightning Reflexes 2/5 (Combat)
    1224716, 1224716, 1224716,                  -- 56-58 Puncturing Wounds 3/3 (Combat)
    13705, 13705,                               -- 59-60 Precision 2/3 (Combat)
} -- Assassination leveling 36/10/5 (WoW Forever): https://www.warcrafttavern.com/forever/guides/rogue-leveling/ (calc: https://www.warcrafttavern.com/forever/tools/talent-calculator/rogue#?t=A1122222777aa444eeeeehgggggmmmcpccccC22222AdB0002244466)

-- Holy Priest leveling 14/32/5 (point order = Kami Labs levelling order, from Icy Veins)
ns.ESTILOS.PRIEST.sagrado = {
    14524, 14524,                               -- 10-11 Wand Specialization 2/2 (Discipline)
    15270, 15270, 15270, 15270, 15270,          -- 12-16 Spirit Tap 5/5 (Shadow)
    14913, 14913, 14913,                        -- 17-19 Twilight Focus 3/3
    14908, 14908, 14908,                        -- 20-22 Improved Renew 3/3
    1225132, 1225132, 1225132,                  -- 23-25 Twin Disciplines 3/5 (Discipline)
    18551, 18551, 18551, 18551, 18551,          -- 26-30 Mental Strength 5/5 (Discipline)
    14521, 14521, 14521,                        -- 31-33 Meditation 3/3 (Discipline)
    18530, 18530, 18530, 18530,                 -- 34-37 Divine Fury 4/5
    15237,                                      -- 38    Holy Nova
    14892,                                      -- 39    Inspiration 1/3
    18530,                                      -- 40    Divine Fury 5/5
    14889, 14889,                               -- 41-42 Holy Specialization 2/5
    14909, 14909,                               -- 43-44 Searing Light 2/2
    14912, 14912, 14912,                        -- 45-47 Improved Healing 3/3
    20711,                                      -- 48    Spirit of Redemption
    1317006, 1317006,                           -- 49-50 Litany of Light 2/2
    14901, 14901,                               -- 51-52 Spiritual Guidance 2/5
    14898, 14898, 14898,                        -- 53-55 Spiritual Healing 3/3
    14901, 14901,                               -- 56-57 Spiritual Guidance 4/5
    401859,                                     -- 58    Prayer of Mending
    14901,                                      -- 59    Spiritual Guidance 5/5
    14751,                                      -- 60    Inner Focus (Discipline)
} -- Holy Priest leveling 14/32/5 (WoW Forever), order from https://kami-labs.fr/en/wow-forever/build-pretre-sacre-leveling-wow-forever/ (builder: https://kami-labs.fr/en/wow-forever/builder/?lang=en&class=priest&tree=holy&t=t02300500103-33205101032021531-005&o=tBBqqqqqUUUVVVCCCFFFFFKKKYYYYZbYWWeedddhggiijjjiikiI); healer choice per https://www.warcrafttavern.com/forever/guides/priest-leveling/ (Holy for dungeon-heavy leveling)

-- Elemental: Warcraft Tavern calculator point order (33/5/13), decoded A=Elemental B=Enhancement C=Restoration
-- calc: https://www.warcrafttavern.com/forever/tools/talent-calculator/shaman#?t=A222226667787111fdddchiiigmmmmmpgC2222244466aB11111Ac11
ns.ESTILOS.SHAMAN.elemental = {
    16035, 16035, 16035, 16035, 16035,          -- 10-14 Concussion 5/5
    16578, 16578, 16578,                        -- 15-17 Elemental Alacrity 3/3
    16038, 16038,                               -- 18-19 Call of Flame 2/3
    16164,                                      -- 20    Elemental Focus 1/1
    16038,                                      -- 21    Call of Flame 3/3
    16039, 16039, 16039,                        -- 22-24 Convection 3/5
    1222988,                                    -- 25    Earthbound 1/1
    29062, 29062, 29062,                        -- 26-28 Eye of the Storm 3/3
    16086,                                      -- 29    Trial by Fire 1/2
    16120,                                      -- 30    Call of Thunder 1/1
    408438, 408438, 408438,                     -- 31-33 Lightning Overload 3/3
    28999,                                      -- 34    Elemental Reach 1/2
    16089, 16089, 16089, 16089, 16089,          -- 35-39 Elemental Fury 5/5
    16166,                                      -- 40    Lightning Mastery 1/1
    28999,                                      -- 41    Elemental Reach 2/2
    16179, 16179, 16179, 16179, 16179,          -- 42-46 Tidal Focus 5/5 (Restoration)
    1223033, 1223033, 1223033,                  -- 47-49 Mindfulness 3/3 (Restoration)
    16173, 16173,                               -- 50-51 Totemic Focus 2/5 (Restoration)
    408510,                                     -- 52    Water Shield 1/1 (Restoration)
    16255, 16255, 16255, 16255, 16255,          -- 53-57 Thundering Strikes 5/5 (Enhancement)
    16086,                                      -- 58    Trial by Fire 2/2
    16182, 16182,                               -- 59-60 Improved Healing Wave 2/5 (Restoration)
} -- Elemental leveling 33/5/13 (WoW Forever), Warcraft Tavern: https://www.warcrafttavern.com/forever/guides/shaman-leveling/

-- Fury: Warcraft Tavern build image "Talent Order" strip (11/40/0)
-- https://www.warcrafttavern.com/wp-content/uploads/2026/10/fury-warrior-leveling-11-40-0.png
ns.ESTILOS.WARRIOR.furia = {
    12320, 12320, 12320, 12320, 12320,          -- 10-14 Cruelty 5/5
    12322, 12322, 12322, 12322, 12322,          -- 15-19 Unbridled Wrath 5/5
    12317, 12317,                               -- 20-21 Enrage 2/5
    16487, 16487, 16487,                        -- 22-24 Blood Craze 3/3
    1329555,                                    -- 25    Reckless Swings 1/1
    23584, 23584, 23584, 23584,                 -- 26-29 Dual Wield Specialization 4/5
    12328,                                      -- 30    Death Wish 1/1
    23584,                                      -- 31    Dual Wield Specialization 5/5
    1323967, 1323967,                           -- 32-33 Gore Drinker 2/2
    12317,                                      -- 34    Enrage 3/5
    12319, 12319, 12319,                        -- 35-37 Flurry 3/3
    1310315, 1310315,                           -- 38-39 Improved Whirlwind 2/2
    23881,                                      -- 40    Bloodthirst 1/1
    12317, 12317,                               -- 41-42 Enrage 5/5
    1323963, 1323963, 1323963,                  -- 43-45 Furious Precision 3/3
    20502, 20502,                               -- 46-47 Improved Execute 2/2
    20500, 20500,                               -- 48-49 Improved Berserker Rage 2/2
    16462, 16462, 16462, 16462, 16462,          -- 50-54 Deflection 5/5 (Arms)
    12290, 12290,                               -- 55-56 Improved Overpower 2/2 (Arms)
    12295, 12295, 12295,                        -- 57-59 Improved Tactical Mastery 3/3 (Arms)
    12296,                                      -- 60    Anger Management 1/1 (Arms)
} -- Fury dual wield leveling 11/40/0 (WoW Forever), Warcraft Tavern: https://www.warcrafttavern.com/forever/guides/warrior-leveling/

-- Protection: kami-labs builder levelling order (0/35/16), based on Icy Veins Protection Paladin leveling
-- calc: https://kami-labs.fr/en/wow-forever/builder/?lang=en&class=paladin&tree=protection&t=t-05302102313501531-05233000201&o=tppppprrrqqwwVVVVVWWWYYbbZccdeeefhiiiiijjjfkfffsssyc
ns.ESTILOS.PALADIN.protecao = {
    20101, 20101, 20101, 20101, 20101,          -- 10-14 Benediction 5/5 (Retribution)
    20117, 20117, 20117,                        -- 15-17 Conviction 3/3 (Retribution)
    25956, 25956,                               -- 18-19 Improved Judgement 2/2 (Retribution)
    26022, 26022,                               -- 20-21 Pursuit of Justice 2/2 (Retribution)
    20127, 20127, 20127, 20127, 20127,          -- 22-26 Redoubt 5/5
    20189, 20189, 20189,                        -- 27-29 Precision 3/3
    1224697, 1224697,                           -- 30-31 Sacred Duty 2/2
    20150, 20150,                               -- 32-33 Shield Specialization 2/2 (ID conferido na arvore do jogo)
    1311015,                                    -- 34    Templar's Bulwark 1/1
    20143, 20143,                               -- 35-36 Toughness 2/5
    1310994,                                    -- 37    Swift Judgement 1/1
    20468, 20468, 20468,                        -- 38-40 Improved Righteous Fury 3/3
    20096,                                      -- 41    Anticipation 1/5
    20925,                                      -- 42    Holy Shield 1/1
    20177, 20177, 20177, 20177, 20177,          -- 43-47 Reckoning 5/5
    1311034, 1311034, 1311034,                  -- 48-50 Iron Creed 3/3
    20096,                                      -- 51    Anticipation 2/5
    1328544,                                    -- 52    Shieldsworn 1/1
    20096, 20096, 20096,                        -- 53-55 Anticipation 5/5
    1311074, 1311074, 1311074,                  -- 56-58 Sanctified Judgement 3/3 (Retribution)
    1311087,                                    -- 59    Sacred Arbiter 1/1 (Retribution)
    20143,                                      -- 60    Toughness 3/5
} -- Protection leveling 0/35/16 (WoW Forever), kami-labs: https://kami-labs.fr/en/wow-forever/build-paladin-protection-leveling-wow-forever/ (based on https://www.icy-veins.com/wow-forever/protection-paladin-leveling)

------------------------------------------------------------------------
-- Guia Estrada (ideia do Davi): um risco no minimapa e no mapa ate a missao, pela estrada, e uma
-- exclamacao roxa no mapa onde ha missao que a pessoa ainda nao pegou. Dados: ns.CAMINHOS (Dados.lua).
-- Mundo em jardas: x cresce para o norte e y para o oeste, como UnitPosition devolve.
------------------------------------------------------------------------
do
    -- FORA: quanto pesa andar fora da rua. Com 2,4 o risco cortava pelo mato; com 4 segue a estrada e so sai perto do alvo (Davi, 16/12).
    local C = { FORA = 4, EMENDA = 2.4, ENTRA = 600, PERTO = 60, DESVIO = 50, CHEGOU = 12, ALI = 120, VOLTA = 1.5 }
    ns.Caminho = C
    local floor, sqrt, huge = math.floor, math.sqrt, math.huge

    local function limpo(v)
        if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
        return v
    end
    local function chama(f, ...)
        if type(f) ~= "function" then return nil end
        local ok, a, b, c, d = pcall(f, ...)
        if not ok then return nil end
        return limpo(a), limpo(b), limpo(c), limpo(d)
    end
    local function dist(ax, ay, bx, by) return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

    -- Estradas ------------------------------------------------------------
    local grafos = {}
    local function grafo(cont)
        if grafos[cont] ~= nil then return grafos[cont] end
        local dados = ns.CAMINHOS
        local txt = dados and dados.estradas and dados.estradas[cont]
        if not txt then grafos[cont] = false return false end
        local id = {}
        local g = { x = {}, y = {}, viz = {}, id = id }
        local function no(x, y)
            local k = x * 100000 + y
            local n = id[k]
            if not n then
                n = #g.x + 1
                id[k], g.x[n], g.y[n], g.viz[n] = n, x, y, {}
            end
            return n
        end
        local function ler(t, peso)
            for linha in t:gmatch("[^|]+") do
                local x, y, antes = 0, 0, nil
                for dx, dy in linha:gmatch("(%-?%d+),(%-?%d+)") do
                    x, y = x + tonumber(dx), y + tonumber(dy)
                    local n = no(x, y)
                    if antes and antes ~= n then
                        local w = dist(x, y, g.x[antes], g.y[antes]) * peso
                        local a, b = g.viz[antes], g.viz[n]
                        a[#a + 1], a[#a + 2] = n, w
                        b[#b + 1], b[#b + 2] = antes, w
                    end
                    antes = n
                end
            end
        end
        ler(txt, 1)
        ler(dados.emendas and dados.emendas[cont] or "", C.EMENDA)
        ler(dados.metro and dados.metro[cont] or "", 0.2)      -- metro de Ventobravo a Altaforja
        grafos[cont] = g
        return g
    end

    local function poe(h, p, v)
        local i = #h + 1
        h[i] = { p, v }
        while i > 1 do
            local m = floor(i / 2)
            if h[m][1] <= h[i][1] then break end
            h[m], h[i] = h[i], h[m]
            i = m
        end
    end
    local function tira(h)
        local topo, n = h[1], #h
        h[1] = h[n]
        h[n] = nil
        n = n - 1
        local i = 1
        while true do
            local e, d, m = 2 * i, 2 * i + 1, i
            if e <= n and h[e][1] < h[m][1] then m = e end
            if d <= n and h[d][1] < h[m][1] then m = d end
            if m == i then break end
            h[i], h[m] = h[m], h[i]
            i = m
        end
        return topo[1], topo[2]
    end

    -- Missao logo ali (menos de 120 jardas): se pela estrada a volta e bem maior, corta reto (Pablo, 16/12: "estou praticamente em cima da missao").
    -- Nao vale quando se sabe a rua da porta: ali pode haver muro.
    function C.Cortar(r)
        local n = #r
        local bx, by, resto, corte = r[n - 1], r[n], 0, nil
        for i = n - 3, 1, -2 do
            resto = resto + dist(r[i], r[i + 1], r[i + 2], r[i + 3])
            local d = dist(r[i], r[i + 1], bx, by)
            if d <= C.ALI and resto > d * C.VOLTA then corte = i end
        end
        if not corte then return r, true end
        for i = n, corte + 2, -1 do r[i] = nil end
        r[#r + 1], r[#r + 2] = bx, by
        return r, corte > 1
    end
    -- Pontos { x1, y1, x2, y2, ... } de A ate B; o segundo valor diz se vai pela estrada (false = linha reta).
    -- rua = { x, y }: por onde se chega ao destino (a rua da altura dele, nao a mais perto do outro lado do muro).
    function C.Rota(cont, ax, ay, bx, by, rua, livre)
        local reta = dist(ax, ay, bx, by)
        local longe = rua and dist(ax, ay, rua[1], rua[2]) > dist(bx, by, rua[1], rua[2]) + 10   -- ainda nao esta do lado da porta
        local g = reta > (longe and 15 or C.PERTO) and grafo(cont)
        if not g then return { ax, ay, bx, by }, false end
        local X, Y, viz = g.x, g.y, g.viz
        local d, vem, feito, fim, h = {}, {}, {}, {}, {}
        local porta = rua and g.id[rua[1] * 100000 + rua[2]]
        if porta then fim[porta] = dist(X[porta], Y[porta], bx, by) end
        -- Quem ja esta numa rua segue por ela: nao corta reto ate outra rua, que pode estar do outro lado do muro.
        local entra = C.ENTRA
        if not livre then
            local perto = huge
            for n = 1, #X do perto = math.min(perto, dist(X[n], Y[n], ax, ay)) end
            if perto < 40 then entra = perto + 30 end
        end
        for n = 1, #X do
            local b = dist(X[n], Y[n], bx, by)
            if b < C.ENTRA and not porta then fim[n] = b * C.FORA end
            local a = dist(X[n], Y[n], ax, ay)
            if a < entra then d[n] = a * C.FORA poe(h, d[n] + b, n) end
        end
        local melhor, ultimo = reta * (porta and longe and C.FORA * 4 or C.FORA), nil   -- do lado errado do muro, cortar reto so se a volta for enorme
        while #h > 0 do
            local p, u = tira(h)
            if p >= melhor then break end
            if not feito[u] then
                feito[u] = true
                if fim[u] and d[u] + fim[u] < melhor then melhor, ultimo = d[u] + fim[u], u end
                local l = viz[u]
                for k = 1, #l, 2 do
                    local v, nd = l[k], d[u] + l[k + 1]
                    if not d[v] or nd < d[v] then
                        d[v], vem[v] = nd, u
                        poe(h, nd + dist(X[v], Y[v], bx, by), v)
                    end
                end
            end
        end
        if not ultimo then
            if entra < C.ENTRA then return C.Rota(cont, ax, ay, bx, by, rua, true) end   -- a rua de perto nao leva la: procura mais longe
            return { ax, ay, bx, by }, false
        end
        local volta = {}
        while ultimo do volta[#volta + 1] = ultimo ultimo = vem[ultimo] end
        local r = { ax, ay }
        for i = #volta, 1, -1 do r[#r + 1], r[#r + 2] = X[volta[i]], Y[volta[i]] end
        r[#r + 1], r[#r + 2] = bx, by
        if porta then return r, true end
        return C.Cortar(r)
    end

    -- Missoes ---------------------------------------------------------------
    local missoes, quem
    local function lerMissoes()
        if missoes then return end
        missoes, quem = {}, {}
        local dados = ns.CAMINHOS
        if not dados then return end
        for linha in (dados.quem or ""):gmatch("[^;]+") do
            local v = {}
            for n in linha:gmatch("%-?%d+") do v[#v + 1] = tonumber(n) end
            quem[#quem + 1] = { cont = v[1], x = v[2], y = v[3], npc = v[4] ~= 0 and v[4] or nil, rua = v[6] and { v[5], v[6] } or nil, andar = v[7], da = {} }
        end
        local function lista(t)
            local r = {}
            for n in (t or ""):gmatch("%d+") do r[#r + 1] = tonumber(n) end
            return r
        end
        for linha in (dados.missoes or ""):gmatch("[^;]+") do
            local p = {}
            for v in (linha .. ","):gmatch("([^,]*),") do p[#p + 1] = v end
            local m = { id = tonumber(p[1]), nivel = tonumber(p[2]) or 0, minimo = tonumber(p[3]) or 0, lado = tonumber(p[4]) or 0,
                classes = tonumber(p[5]) or 0, racas = tonumber(p[6]) or 0, repete = (tonumber(p[7]) or 0) % 2 == 1,
                grupo = (tonumber(p[7]) or 0) >= 4 and "raide" or (tonumber(p[7]) or 0) >= 2 and "masmorra" or nil,
                da = lista(p[8]), recebe = lista(p[9]), antes = lista(p[10]), basta = (p[10] or ""):sub(1, 1) == "!" }
            local oc, ox, oy = (p[11] or ""):match("^(%d+)%.(%-?%d+)%.(%-?%d+)$")
            if oc then m.alvo = { cont = tonumber(oc), x = tonumber(ox), y = tonumber(oy) } end
            missoes[m.id] = m
            for _, q in ipairs(lista(p[8])) do if quem[q] then table.insert(quem[q].da, m) end end
        end
    end
    function C.Missao(id) lerMissoes() return missoes[id] end

    local function tem(mascara, id)   -- mascara de raca ou classe; 0 = todas
        if mascara == 0 or not id then return true end
        return floor(mascara / 2 ^ (id - 1)) % 2 == 1
    end
    local function completa(id) return chama(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, id) == true end
    local function eu()
        local _, _, classe = UnitClass("player")
        local _, _, raca = UnitRace("player")
        local faixa = tonumber((chama(UnitQuestTrivialLevelRange, "player"))) or 5
        return { nivel = UnitLevel("player") or 1, classe = classe, raca = raca, faixa = faixa,
            lado = UnitFactionGroup("player") == "Horde" and 2 or 1 }
    end
    -- Da para pegar agora? Do lado, da raca e da classe da pessoa, perto do nivel dela, com as anteriores feitas.
    function C.DaParaPegar(m, p)
        if m.repete or m.minimo > p.nivel then return false end
        if m.nivel > 0 and (m.nivel < p.nivel - p.faixa or m.nivel > p.nivel + 7) then return false end
        if m.lado ~= 0 and m.lado ~= p.lado then return false end
        if not tem(m.classes, p.classe) or not tem(m.racas, p.raca) then return false end
        if completa(m.id) or chama(C_QuestLog and C_QuestLog.IsOnQuest, m.id) == true then return false end
        if #m.antes > 0 then
            local feitas = 0
            for _, id in ipairs(m.antes) do if completa(id) then feitas = feitas + 1 end end
            if feitas < (m.basta and 1 or #m.antes) then return false end
        end
        return true
    end
    -- Quadro de um mapa no mundo (o jogo informa os cantos): serve para por qualquer ponto nele.
    function C.Quadro(mapa)
        if not (mapa and C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
        local c1, a = chama(C_Map.GetWorldPosFromMapPos, mapa, CreateVector2D(0, 0))
        local c2, b = chama(C_Map.GetWorldPosFromMapPos, mapa, CreateVector2D(1, 1))
        if not (a and b and c1 == c2 and limpo(a.x) and limpo(b.x)) or a.x == b.x or a.y == b.y then return nil end
        return { cont = c1, x = a.x, y = a.y, dx = b.x - a.x, dy = b.y - a.y }
    end
    function C.NoMapa(q, x, y) return (y - q.y) / q.dy, (x - q.x) / q.dx end   -- 0 a 1, da esquerda e de cima
    -- Quem tem missao para a pessoa dentro deste quadro.
    function C.Faltam(q)
        lerMissoes()
        local r, p = {}, eu()
        for n, o in ipairs(quem) do
            if o.cont == q.cont and #o.da > 0 then
                local mx, my = C.NoMapa(q, o.x, o.y)
                if mx > 0.01 and mx < 0.99 and my > 0.01 and my < 0.99 then
                    local l
                    for _, m in ipairs(o.da) do if C.DaParaPegar(m, p) then l = l or {} l[#l + 1] = m end end
                    if l then r[#r + 1] = { n = n, cont = o.cont, x = o.x, y = o.y, mx = mx, my = my, missoes = l, npc = o.npc, rua = o.rua, andar = o.andar } end
                end
            end
        end
        return r
    end

    -- Para onde ir ------------------------------------------------------------
    local escolhido, superAntes = nil, nil      -- escolhido: exclamacao roxa clicada no mapa
    function C.Escolher(o)
        escolhido = not (escolhido and o and escolhido.n == o.n) and o or nil
        C.Refazer()
        return escolhido ~= nil
    end
    local function noMundo(mapa, x, y)
        if not (mapa and x and y and CreateVector2D) then return nil end
        local cont, pos = chama(C_Map and C_Map.GetWorldPosFromMapPos, mapa, CreateVector2D(x, y))
        if not (cont and pos and limpo(pos.x) and limpo(pos.y)) then return nil end
        return { cont = cont, x = pos.x, y = pos.y }
    end
    -- Dentro da area da missao o risco some (ideia do Davi). Quem sabe o tamanho da area e o proprio jogo.
    -- Na beirada ele nao pisca: so volta a uns passos do ultimo ponto em que a pessoa esteve dentro.
    C.FOLGA = 25
    local area
    function C.DentroDaArea(id, cont, x, y)
        if chama(C_Minimap and C_Minimap.IsInsideQuestBlob, id) == true then
            area = { id = id, cont = cont, x = x, y = y }
            return true
        end
        if area and area.id == id and area.cont == cont and dist(x, y, area.x, area.y) < C.FOLGA then return true end
        area = nil
        return false
    end
    function C.Alvo(cont, x, y)
        local id = chama(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
        if id == 0 then id = nil end
        if id ~= superAntes then superAntes = id if id then escolhido = nil end end   -- escolheu outra missao: vale a ultima escolha
        if escolhido then
            if escolhido.cont == cont and dist(x, y, escolhido.x, escolhido.y) < C.CHEGOU then escolhido = nil
            else return escolhido end
        end
        if id then
            local m = C.Missao(id)
            if chama(C_QuestLog.ReadyForTurnIn, id) == true or chama(C_QuestLog.IsComplete, id) == true then
                local perto, d
                for _, n in ipairs(m and m.recebe or {}) do
                    local o = quem[n]
                    if o and o.cont == cont then
                        local e = dist(x, y, o.x, o.y)
                        if not d or e < d then perto, d = o, e end
                    end
                end
                if perto then return perto end
            elseif C.DentroDaArea(id, cont, x, y) then return nil end
            local mapa, px, py = chama(C_QuestLog.GetNextWaypoint, id)
            local o = noMundo(mapa, px, py)
            if o then return o end
            local aqui = chama(C_Map and C_Map.GetBestMapForUnit, "player")
            local l = aqui and chama(C_QuestLog.GetQuestsOnMap, aqui)
            for _, p in ipairs(type(l) == "table" and l or {}) do
                if limpo(p.questID) == id then
                    o = noMundo(aqui, limpo(p.x), limpo(p.y))
                    if o then return o end
                end
            end
            return m and m.alvo or nil
        end
        if chama(C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint) == true then
            local p = chama(C_Map and C_Map.GetUserWaypoint)
            local v = type(p) == "table" and p.position
            return v and noMundo(p.uiMapID, limpo(v.x), limpo(v.y)) or nil
        end
        return nil
    end

    -- Quente e frio (Pablo e Davi): quantas jardas ate o objetivo da missao seguida, enquanto ela nao esta pronta.
    -- O lugar vem do proprio jogo (o ponto da missao no mapa); sem ele, da base de missoes.
    -- Onde nascem os objetos da missao (Pablo, 18/12: "a area eu ja enxergo, preciso saber do item").
    -- Vem do fim do Dados.lua (ns.OBJETOS); o quente e frio mira o ponto mais perto e o mapa mostra todos.
    local objetos
    local function polestar(id)
        if not objetos then
            objetos = {}
            for q, m, l in (ns.OBJETOS or ""):gmatch("(%d+):(%d+),([^;]+)") do
                local n = tonumber(q)
                local t = objetos[n] or {}
                for x, y in l:gmatch("(%-?%d+),(%-?%d+)") do t[#t + 1] = { cont = tonumber(m), x = tonumber(x), y = tonumber(y) } end
                objetos[n] = t
            end
        end
        return id and objetos[id]
    end
    -- Pablo, 20/12: o quente e frio e para achar o colar enterrado, nao o meio da area.
    -- Do Questie (fim do Dados.lua, ns.PONTOS_MISSAO): "o" = objeto no chao ou lugar, "b" = bicho que a missao pede.
    -- Os pontos vem em decimos de % do mapa da zona; viram mundo so quando a missao e seguida.
    local brutos, prontos, juntos = nil, {}, {}
    -- Esquece o que ja leu (depois de trocar ns.PONTOS_MISSAO ou ns.OBJETOS).
    function C.EsquecerPontos() brutos, prontos, juntos, objetos = nil, {}, {}, nil end
    local function questie(id, k)
        if not brutos then
            brutos = {}
            for q, tipo, m, l in (ns.PONTOS_MISSAO or ""):gmatch("(%d+):([ob]):(%d+),([^;]+)") do
                local n = tonumber(q)
                brutos[n] = brutos[n] or {}
                local lst = brutos[n][tipo] or {}
                lst[#lst + 1] = { tonumber(m), l }
                brutos[n][tipo] = lst
            end
        end
        local chave = id .. k
        if prontos[chave] == nil then
            local t = {}
            for _, par in ipairs(brutos[id] and brutos[id][k] or {}) do
                for x, y in par[2]:gmatch("(%d+),(%d+)") do
                    local o = noMundo(par[1], tonumber(x) / 1000, tonumber(y) / 1000)
                    if o then t[#t + 1] = o end
                end
            end
            prontos[chave] = t
        end
        return prontos[chave]
    end
    -- Objetos da missao: o que ja tinhamos (Polestar) mais o Questie. O mapa e o minimapa mostram estes.
    function C.Objetos(id)
        if not id then return nil end
        if juntos[id] == nil then
            local t = {}
            for _, p in ipairs(polestar(id) or {}) do t[#t + 1] = p end
            for _, p in ipairs(questie(id, "o")) do t[#t + 1] = p end
            juntos[id] = #t > 0 and t or false
        end
        return juntos[id] or nil
    end
    function C.Bichos(id)
        local t = id and questie(id, "b")
        return t and #t > 0 and t or nil
    end
    local function maisPerto(lst, cont, x, y)
        local melhor
        for _, p in ipairs(lst or {}) do
            if p.cont == cont then local d = dist(x, y, p.x, p.y) if not melhor or d < melhor then melhor = d end end
        end
        return melhor
    end
    -- Quente e frio: jardas ate o objeto da missao seguida; sem objeto, ate o bicho que ela pede.
    -- Sem ponto exato a luz fica apagada (nunca mira o meio da area). Segundo valor "area": esta dentro dela.
    function C.Calor()
        local x, y, _, cont = chama(UnitPosition, "player")
        if not (x and y and cont) then return nil end
        local id = chama(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
        if not id or id == 0 then return nil end
        if chama(C_QuestLog.ReadyForTurnIn, id) == true or chama(C_QuestLog.IsComplete, id) == true then return nil end
        local d = maisPerto(C.Objetos(id), cont, x, y) or maisPerto(C.Bichos(id), cont, x, y)
        if d then return d end
        if chama(C_Minimap and C_Minimap.IsInsideQuestBlob, id) == true then return nil, "area" end
        return nil
    end

    -- A rota de agora: refeita quando o alvo muda ou a pessoa sai do caminho; andando nela, so encurta.
    local rota, versao, proxima = nil, 0, 0
    function C.Refazer() rota, proxima, versao = nil, 0, versao + 1 end
    function C.RotaAtual() return rota, versao end
    local function longeDaRota(r, x, y)
        local melhor, onde = huge, r.passo
        for i = r.passo, math.min(#r.p - 3, r.passo + 40), 2 do
            local ax, ay, bx, by = r.p[i], r.p[i + 1], r.p[i + 2], r.p[i + 3]
            local dx, dy = bx - ax, by - ay
            local l2 = dx * dx + dy * dy
            local t = l2 > 0 and math.max(0, math.min(1, ((x - ax) * dx + (y - ay) * dy) / l2)) or 0
            local d = dist(x, y, ax + t * dx, ay + t * dy)
            if d < melhor then melhor, onde = d, i end
        end
        return melhor, onde
    end
    function C.Andar(agora)
        local x, y, _, cont = chama(UnitPosition, "player")
        if not (x and y and cont) or not ns.Ligado("estrada") then
            if rota then C.Refazer() end
            return nil
        end
        if agora >= proxima then
            proxima = agora + 1
            local a = C.Alvo(cont, x, y)
            if not a or a.cont ~= cont or dist(a.x, a.y, x, y) < C.CHEGOU then
                if rota then rota, versao = nil, versao + 1 end
            else
                local novo = not rota or rota.cont ~= cont or dist(rota.bx, rota.by, a.x, a.y) > 5
                if not novo and longeDaRota(rota, x, y) > C.DESVIO and agora >= rota.quando + 3 then novo = true end
                if not novo and rota.estrada and not a.rua and dist(x, y, a.x, a.y) <= C.ALI then      -- chegou perto: ainda vale a volta?
                    local _, i = longeDaRota(rota, x, y)
                    local resto, px, py = 0, x, y
                    for k = i + 2, #rota.p - 1, 2 do resto, px, py = resto + dist(px, py, rota.p[k], rota.p[k + 1]), rota.p[k], rota.p[k + 1] end
                    novo = resto > dist(x, y, a.x, a.y) * C.VOLTA
                end
                if novo then
                    local p, estrada = C.Rota(cont, x, y, a.x, a.y, a.rua)
                    rota, versao = { cont = cont, p = p, estrada = estrada, bx = a.x, by = a.y, quando = agora, passo = 1 }, versao + 1
                end
            end
        end
        if rota then
            local _, onde = longeDaRota(rota, x, y)
            if onde ~= rota.passo then rota.passo, versao = onde, versao + 1 end
        end
        return x, y
    end

    -- Desenho -------------------------------------------------------------------
    local COR, COR_RETA = { 1, 0.87, 0.55 }, { 0.75, 0.75, 0.75 }
    -- O fim fora da rua (entrar na casa, subir a escada) sai cinza: ali o Guia sabe o lugar, mas nao a porta.
    local function corDe(r, i)
        local d = dist(r.p[i], r.p[i + 1], r.p[i - 2], r.p[i - 1])
        if not r.estrada or (i >= #r.p - 1 and d > 8) or d > 2000 then return COR_RETA end      -- mais de 2000 de uma vez: metro
        return COR
    end
    local function riscos(q)                      -- cada risco: um escuro embaixo, para aparecer em qualquer terreno
        local l, usados = {}, 0
        return {
            comeca = function() usados = 0 end,
            risca = function(ax, ay, bx, by, grossura, cor, ancora)
                usados = usados + 1
                local r = l[usados]
                if not r then
                    r = { q:CreateLine(nil, "ARTWORK"), q:CreateLine(nil, "OVERLAY") }
                    l[usados] = r
                end
                for i = 1, 2 do
                    r[i]:SetThickness(i == 1 and grossura * 1.9 or grossura)
                    if i == 1 then r[i]:SetColorTexture(0.08, 0.05, 0.02, 0.65) else r[i]:SetColorTexture(cor[1], cor[2], cor[3], 0.95) end
                    r[i]:SetStartPoint(ancora, q, ax, ay)
                    r[i]:SetEndPoint(ancora, q, bx, by)
                    r[i]:Show()
                end
            end,
            acaba = function() for i = usados + 1, #l do l[i][1]:Hide() l[i][2]:Hide() end return usados end,
        }
    end
    -- Corta o pedaco que fica dentro do circulo do minimapa (centro 0,0).
    function C.NoCirculo(ax, ay, bx, by, r)
        local dx, dy = bx - ax, by - ay
        local a, b, c = dx * dx + dy * dy, 2 * (ax * dx + ay * dy), ax * ax + ay * ay - r * r
        if a == 0 then return nil end
        local d = b * b - 4 * a * c
        if d <= 0 then return nil end
        d = sqrt(d)
        local t1, t2 = math.max(0, (-b - d) / (2 * a)), math.min(1, (-b + d) / (2 * a))
        if t1 >= t2 then return nil end
        return ax + t1 * dx, ay + t1 * dy, ax + t2 * dx, ay + t2 * dy
    end

    function C.DesenharMini(q, r, x, y)
        r.comeca()
        local raio = chama(C_Minimap and C_Minimap.GetViewRadius)
        if rota and x and raio and raio > 0 then
            local meio = q:GetWidth() / 2
            local esc, cabe = meio / raio, meio - 4
            local co, se = 1, 0
            if (C_CVar and C_CVar.GetCVar or GetCVar or function() end)("rotateMinimap") == "1" then
                local v = chama(GetPlayerFacing)
                if v then co, se = math.cos(v), math.sin(v) end
            end
            local function tela(px, py)
                local dir, cima = -(py - y) * esc, (px - x) * esc
                return dir * co + cima * se, cima * co - dir * se
            end
            local p = rota.p
            local ax, ay = 0, 0                    -- o risco sai sempre da pessoa
            for i = rota.passo + 2, #p - 1, 2 do
                local bx, by = tela(p[i], p[i + 1])
                local a, b, c, d = C.NoCirculo(ax, ay, bx, by, cabe)
                if a then r.risca(a, b, c, d, 2.5, corDe(rota, i), "CENTER") end
                if i - rota.passo > 160 then break end
                ax, ay = bx, by
            end
        end
        return r.acaba()
    end

    function C.DesenharMapa(q, r, quadro, escala)
        r.comeca()
        if rota and quadro and quadro.cont == rota.cont then
            local w, h, p = q:GetWidth(), q:GetHeight(), rota.p
            local ax, ay = C.NoMapa(quadro, p[rota.passo], p[rota.passo + 1])
            for i = rota.passo + 2, #p - 1, 2 do
                local bx, by = C.NoMapa(quadro, p[i], p[i + 1])
                if math.max(ax, bx) > 0 and math.min(ax, bx) < 1 and math.max(ay, by) > 0 and math.min(ay, by) < 1 then
                    r.risca(ax * w, -ay * h, bx * w, -by * h, 3 / escala, corDe(rota, i), "TOPLEFT")
                end
                ax, ay = bx, by
            end
        end
        return r.acaba()
    end

    local function tituloDe(m)
        local t = chama(C_QuestLog and C_QuestLog.GetTitleForQuestID, m.id)
        if not t or t == "" then chama(C_QuestLog and C_QuestLog.RequestLoadQuestByID, m.id) t = "Missão" end
        return t
    end
    -- Nome de quem da a missao, na lingua do jogo (a mesma dica que o jogo mostra ao passar o mouse na pessoa).
    local nomes = {}
    local function nomeDe(npc)
        if not npc then return nil end
        -- Os nomes ficam guardados entre sessoes: dentro de masmorra (ou logo depois de um /reload) o jogo nem sempre
        -- responde o nome de um NPC de fora, e a lista de missoes perdia "Entregar a Fulano".
        if type(MagoGuiaDB) == "table" then
            MagoGuiaDB.nomesNPC = MagoGuiaDB.nomesNPC or {}
            if not nomes[npc] and MagoGuiaDB.nomesNPC[npc] then nomes[npc] = MagoGuiaDB.nomesNPC[npc] end
        end
        if not nomes[npc] then
            local d = chama(C_TooltipInfo and C_TooltipInfo.GetHyperlink, "unit:Creature-0-0-0-0-" .. npc .. "-0000000000")
            local l = type(d) == "table" and type(d.lines) == "table" and d.lines[1]
            local s = type(l) == "table" and limpo(l.leftText)
            if type(s) == "string" and s ~= "" then
                nomes[npc] = s
                if type(MagoGuiaDB) == "table" and MagoGuiaDB.nomesNPC then MagoGuiaDB.nomesNPC[npc] = s end
            end
        end
        return nomes[npc]
    end
    function C.Onde(o)      -- "Procure: Fulano." e se fica mais alto ou mais baixo que a rua
        local nome = nomeDe(o.npc)
        local s = nome and ("Procure: " .. nome .. ".") or ""
        if o.andar then s = s .. (s ~= "" and " " or "") .. (o.andar > 0 and "Fica mais alto que a rua." or "Fica mais baixo que a rua.") end
        return s ~= "" and s or nil
    end
    -- Roxa; rosa escuro quando ali so tem missao de masmorra: essa a turma pega quando for para la (ideia da Lara).
    function C.SoMasmorra(o)
        for _, m in ipairs(o.missoes) do if not m.grupo then return false end end
        return true
    end
    local function pinta(b, o)
        local rosa = C.SoMasmorra(o)
        if b.rosa == rosa then return end
        b.rosa = rosa
        if rosa then b.img:SetVertexColor(0.95, 0.16, 0.45) b.luz:SetVertexColor(0.42, 0.03, 0.16)
        else b.img:SetVertexColor(0.86, 0.42, 1) b.luz:SetVertexColor(0.5, 0.2, 0.65) end
    end
    local function dica(b)
        local o = b.o
        if not (GameTooltip and o) then return end
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:AddLine(#o.missoes == 1 and "Missão que você ainda não pegou" or (#o.missoes .. " missões que você ainda não pegou"), 0.8, 0.55, 1)
        for i, m in ipairs(o.missoes) do
            if i > 8 then GameTooltip:AddLine("e mais " .. (#o.missoes - 8), 0.7, 0.7, 0.7) break end
            local nova = ns.Facil and ns.Facil.Nova and ns.Facil.Nova(m.id)
            GameTooltip:AddLine(tituloDe(m) .. (m.nivel > 0 and "  |cff9d9d9dnível " .. m.nivel .. "|r" or "") .. (m.grupo and "  |cfff24d82" .. m.grupo .. "|r" or "") .. (nova and ("  " .. ns.Facil.SELO) or ""), 1, 1, 1)
        end
        local onde = C.Onde(o)
        if onde then GameTooltip:AddLine(onde, 0.8, 0.8, 0.8) end
        GameTooltip:AddLine(escolhido and escolhido.n == o.n and "Clique para apagar o caminho." or "Clique para ver o caminho até lá.", 1, 0.82, 0.35)
        GameTooltip:Show()
    end
    local function marca(pai)
        local b = CreateFrame("Button", nil, pai)
        b:SetSize(16, 16)
        b.img = b:CreateTexture(nil, "OVERLAY")
        b.img:SetAllPoints()
        b.img:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        b.img:SetDesaturated(true)
        b.img:SetVertexColor(0.86, 0.42, 1)   -- roxo: o jogo ja usa amarelo, azul, verde, laranja e vermelho
        b.luz = b:CreateTexture(nil, "OVERLAY", nil, 1)   -- a mesma figura somada por cima: brilha como as do jogo
        b.luz:SetAllPoints()
        b.luz:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        b.luz:SetDesaturated(true)
        b.luz:SetBlendMode("ADD")
        b.luz:SetVertexColor(0.5, 0.2, 0.65)
        b:SetScript("OnClick", function(self)
            if not self.o then return end
            if not ns.Ligado("estrada") then return end
            C.Escolher(self.o)
            dica(self)
        end)
        b:SetScript("OnEnter", dica)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        return b
    end

    local sujo = true
    function C.MarcarSujo() sujo = true end

    -- Treinadores e vendedores de material no mapa: um botao, e a pessoa escolhe quem quer ver (ideia do Davi).
    -- A bandeirinha e a mesma que o guarda da cidade poe no mapa, e o clique da o caminho (ideia da Lara).
    C.COLETA = { { 1, "Herborismo" }, { 2, "Mineração" }, { 3, "Esfolamento" }, { 4, "Pesca" } }
    C.OFICIO = { { 10, "Alfaiataria" }, { 5, "Alquimia" }, { 9, "Couraria" }, { 11, "Culinária" }, { 7, "Encantamento" }, { 8, "Engenharia" }, { 6, "Ferraria" }, { 12, "Primeiros Socorros" } }
    C.CLASSES = { { 28, "Bruxo" }, { 23, "Caçador" }, { 29, "Druida" }, { 21, "Guerreiro" }, { 24, "Ladino" }, { 27, "Mago" }, { 22, "Paladino" }, { 25, "Sacerdote" }, { 26, "Xamã" }, { 30, "Mestre de armas" } }
    local LOJA = 50                              -- codigo da profissao + 50 = vende o material dela
    local nomeCod = {}
    for _, l in ipairs({ C.COLETA, C.OFICIO, C.CLASSES }) do for _, x in ipairs(l) do nomeCod[x[1]] = x[2] end end
    local function escolhas()
        MagoGuiaCharDB = MagoGuiaCharDB or {}
        local e = MagoGuiaCharDB.npcsMapa
        if type(e) ~= "table" then e = {} MagoGuiaCharDB.npcsMapa = e end
        return e
    end
    function C.VendoNPC(cod) return escolhas()[cod] == true end
    function C.VerNPC(cod) local e = escolhas() e[cod] = not e[cod] or nil sujo = true end
    function C.LimparNPCs() local e = escolhas() for k in pairs(e) do if k ~= "semLoja" then e[k] = nil end end sujo = true end
    local npcs
    local function lerNPCs()
        if npcs then return npcs end
        lerMissoes()
        npcs = {}
        for n, lado, faz in ((ns.CAMINHOS and ns.CAMINHOS.npcs) or ""):gmatch("(%d+),(%d),([%d:%.]+)") do
            local o = { n = tonumber(n), lado = tonumber(lado), faz = {} }
            for cod, ate in faz:gmatch("(%d+):?(%d*)") do o.faz[tonumber(cod)] = tonumber(ate) or 0 end
            if quem[o.n] then npcs[#npcs + 1] = o end
        end
        return npcs
    end
    -- Quem a pessoa pediu para ver dentro deste quadro.
    function C.NPCs(q)
        local e, r = escolhas(), {}
        local quer = {}
        for k in pairs(e) do if type(k) == "number" then quer[#quer + 1] = k end end
        if #quer == 0 then return r end
        table.sort(quer)
        local lado = UnitFactionGroup("player") == "Horde" and 2 or 1
        for _, c in ipairs(lerNPCs()) do
            local o = quem[c.n]
            if o.cont == q.cont and (c.lado == 0 or c.lado == lado) then
                local ensina, vende
                for _, cod in ipairs(quer) do
                    if c.faz[cod] then ensina = ensina or {} ensina[#ensina + 1] = { cod, c.faz[cod] } end
                    if c.faz[cod + LOJA] and not e.semLoja then vende = vende or {} vende[#vende + 1] = cod end
                end
                if ensina or vende then
                    local mx, my = C.NoMapa(q, o.x, o.y)
                    if mx > 0.01 and mx < 0.99 and my > 0.01 and my < 0.99 then
                        r[#r + 1] = { n = c.n, cont = o.cont, x = o.x, y = o.y, mx = mx, my = my, npc = o.npc, rua = o.rua, andar = o.andar, ensina = ensina, vende = vende }
                    end
                end
            end
        end
        return r
    end
    -- Quem vende um item (clique na Revenda: ideia do Davi e do Pablo). O mais perto, em linha reta, no mesmo continente.
    C.NomeDe = nomeDe
    local lojas, conjuntos
    local function lerLojas()
        if lojas then return end
        lerMissoes()
        lojas, conjuntos = {}, {}
        local d = ns.CAMINHOS or {}
        for c in (d.lojaConjuntos or ""):gmatch("[^;]+") do
            local t = {}
            for id in c:gmatch("%d+") do t[tonumber(id)] = true end
            conjuntos[#conjuntos + 1] = t
        end
        for n, lado, c in (d.lojas or ""):gmatch("(%d+),(%d),(%d+)") do lojas[#lojas + 1] = { n = tonumber(n), lado = tonumber(lado), c = tonumber(c) } end
    end
    function C.LojaPerto(id, cont, x, y)
        lerLojas()
        local lado = UnitFactionGroup("player") == "Horde" and 2 or 1
        local melhor, d
        for _, l in ipairs(lojas) do
            local o = quem[l.n]
            if o and o.cont == cont and (l.lado == 0 or l.lado == lado) and conjuntos[l.c] and conjuntos[l.c][id] then
                local e = dist(x, y, o.x, o.y)
                if not d or e < d then melhor, d = l, e end
            end
        end
        if not melhor then return nil end
        local o = quem[melhor.n]
        return { n = melhor.n, cont = o.cont, x = o.x, y = o.y, npc = o.npc, rua = o.rua, andar = o.andar, loja = id }, floor(d * 0.9144 + 0.5)
    end
    -- Devolve quem vende e a distancia em metros. Clicar de novo no mesmo item apaga (terceiro valor).
    -- Quem da a missao (o mais perto, se tiver mais de um). Serve para o Guia levar a pessoa ate ele.
    function C.QuemDa(id)
        local m = C.Missao(id)
        local x, y, _, cont = chama(UnitPosition, "player")
        local perto, d
        for _, n in ipairs(m and m.da or {}) do
            local o = quem[n]
            if o then
                local e = (o.cont == cont and x) and dist(x, y, o.x, o.y) or 1e9
                if not d or e < d then perto, d = o, e end
                o.n = o.n or ("quem:" .. n)
            end
        end
        return perto
    end
    -- Quem recebe a missao (o mais perto) e a distancia em metros: a lista de missoes leva ate ele.
    function C.QuemRecebe(id)
        local m = C.Missao(id)
        local x, y, _, cont = chama(UnitPosition, "player")
        local perto, d
        for _, n in ipairs(m and m.recebe or {}) do
            local o = quem[n]
            if o then
                local e = (o.cont == cont and x) and dist(x, y, o.x, o.y) or 1e9
                if not d or e < d then perto, d = o, e end
                o.n = o.n or ("quem:" .. n)
            end
        end
        return perto, (d and d < 1e8) and floor(d * 0.9144 + 0.5) or nil
    end
    function C.NomeNPC(o) return o and nomeDe(o.npc) end
    -- Levar a um ponto do mapa (entrada de masmorra, por exemplo): a linha do Guia e o alfinete do proprio jogo.
    function C.IrPara(mapa, x, y, nome)
        local o = noMundo(mapa, x, y)
        if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
            pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(mapa, x, y))
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
        end
        if not o then return false end
        o.n, o.nome = "ir:" .. tostring(nome), nome
        escolhido = nil
        C.Escolher(o)
        sujo = true
        return true
    end
    function C.IrAte(o)
        if not o then return false end
        escolhido = nil
        C.Escolher(o)
        sujo = true
        return true
    end
    -- Tirar o caminho escolhido (clicar de novo na missao da lista).
    function C.Soltar()
        escolhido = nil
        if C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
        C.Refazer()
        sujo = true
    end
    function C.IrALoja(id)
        local x, y, _, cont = chama(UnitPosition, "player")
        if escolhido and escolhido.loja == id then C.Escolher(escolhido) sujo = true return nil, nil, true end
        if not (x and y and cont) then return nil end
        local o, metros = C.LojaPerto(id, cont, x, y)
        if not o then return nil end
        escolhido = nil
        C.Escolher(o)
        sujo = true
        return o, metros
    end
    -- Porta aprendida (Davi, 17/12: "o NPC do odre esta do outro lado da entrada"). O gerador escolhe a rua mais
    -- perto do vendedor; com a porta do outro lado do predio, o caminho acabava no lado errado. Quando a pessoa abre
    -- um vendedor, o Guia olha por qual rua ela chegou (o ultimo ponto da rua no rastro dos ultimos 90 s) e guarda
    -- como a porta daquele vendedor. Da proxima vez a linha vai por ali. Fica so no computador de quem joga.
    -- Vale tambem para quem da e recebe missao (Pablo, 18/12: a porta do Rei Magni caiu do lado de fora da sala do
    -- trono e a linha dava a volta por fora). As portas aprendidas no computador do Pablo entram nos dados da versao.
    C.RASTRO_SEG, C.NA_RUA, C.PORTA_LONGE, C.LONGE_DELE = 90, 8, 120, 12
    local rastro = {}
    function C.Anotar(x, y, cont, t)
        if not (x and y and cont) then return end
        local u = rastro[#rastro]
        if u and u[3] == cont and dist(u[1], u[2], x, y) < 2 then u[4] = t return end
        rastro[#rastro + 1] = { x, y, cont, t }
        while rastro[1] and t - rastro[1][4] > C.RASTRO_SEG do table.remove(rastro, 1) end
    end
    local function aplicarPorta(npc, rua)
        lerMissoes()
        for _, o in ipairs(quem or {}) do if o.npc == npc then o.rua = rua end end
        if escolhido and escolhido.npc == npc then escolhido.rua = rua end
    end
    function C.PortasGuardadas()
        local db = type(MagoGuiaDB) == "table" and MagoGuiaDB
        if not db then return {} end
        db.portas = type(db.portas) == "table" and db.portas or {}
        return db.portas
    end
    -- Devolve a porta aprendida { x, y } ou nil. npc = numero do vendedor; nx, ny = onde a pessoa esta ao abrir.
    function C.AprenderPorta(npc, nx, ny, cont)
        if not (npc and nx and ny and cont) then return nil end
        local g = grafo(cont)
        if not g then return nil end
        local perto = {}
        for n = 1, #g.x do
            if dist(g.x[n], g.y[n], nx, ny) <= C.PORTA_LONGE then perto[#perto + 1] = n end
        end
        -- Distancia de um ponto ate o trecho de rua n-m; devolve tambem a ponta mais perto (a porta tem que ser um ponto do mapa).
        local function trecho(px, py, n, m)
            local ax, ay, bx, by = g.x[n], g.y[n], g.x[m], g.y[m]
            local dx, dy = bx - ax, by - ay
            local l2 = dx * dx + dy * dy
            local k = l2 > 0 and math.max(0, math.min(1, ((px - ax) * dx + (py - ay) * dy) / l2)) or 0
            local d = dist(px, py, ax + k * dx, ay + k * dy)
            return d, (k <= 0.5) and n or m
        end
        for i = #rastro, 1, -1 do
            local r = rastro[i]
            -- Perto do vendedor nao vale: ali pode haver uma rua do outro lado da parede (o caso do Davi).
            if r[3] == cont and dist(r[1], r[2], nx, ny) > C.LONGE_DELE then
                local melhor, ponta
                for _, n in ipairs(perto) do
                    local viz = g.viz[n]
                    for j = 1, #viz, 2 do
                        local d, p = trecho(r[1], r[2], n, viz[j])
                        if d <= C.NA_RUA and (not melhor or d < melhor) then melhor, ponta = d, p end
                    end
                end
                if ponta then
                    local rua = { g.x[ponta], g.y[ponta] }
                    C.PortasGuardadas()[npc] = rua[1] .. "," .. rua[2]
                    aplicarPorta(npc, rua)
                    return rua
                end
            end
        end
        return nil
    end
    -- Abriu vendedor, missao ou conversa: aprende por qual rua chegou ate ele. Objeto (placa, livro) nao tem porta.
    function C.FalouComNPC()
        local guid = chama(UnitGUID, "npc")
        local npc = type(guid) == "string" and guid:match("^Creature%-") and tonumber((select(6, strsplit("-", guid))))
        local x, y, _, cont = chama(UnitPosition, "player")
        if npc and x then return C.AprenderPorta(npc, x, y, cont) end
    end
    function C.CarregarPortas()
        for npc, s in pairs(C.PortasGuardadas()) do
            local x, y = tostring(s):match("^(%-?%d+),(%-?%d+)$")
            if x and tonumber(npc) then aplicarPorta(tonumber(npc), { tonumber(x), tonumber(y) }) end
        end
    end
    do
        local ev = CreateFrame and CreateFrame("Frame")
        if ev and ev.RegisterEvent then
            for _, nome in ipairs({ "MERCHANT_SHOW", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_GREETING", "GOSSIP_SHOW", "PLAYER_LOGIN" }) do
                pcall(ev.RegisterEvent, ev, nome)
            end
            local passou = 0
            ev:SetScript("OnUpdate", function(_, e)
                passou = passou + (e or 0)
                if passou < 1 then return end
                passou = 0
                local x, y, _, cont = chama(UnitPosition, "player")
                if x then C.Anotar(x, y, cont, GetTime()) end
            end)
            ev:SetScript("OnEvent", function(_, evento)
                if evento == "PLAYER_LOGIN" then pcall(C.CarregarPortas) return end
                pcall(C.FalouComNPC)
            end)
        end
    end
    -- Item da Revenda cujo vendedor esta marcado agora (a caixinha da Revenda acompanha), ou nil.
    function C.LojaMarcada() return escolhido and escolhido.loja or nil end
    -- O vendedor escolhido aparece no mapa, mesmo com os outros desligados.
    function C.LojaNoMapa(q)
        local o = escolhido
        if not (o and o.loja and o.cont == q.cont) then return nil end
        local mx, my = C.NoMapa(q, o.x, o.y)
        if mx <= 0.01 or mx >= 0.99 or my <= 0.01 or my >= 0.99 then return nil end
        o.mx, o.my = mx, my
        return o
    end
    -- As linhas da dica: quem e, o que ensina e ate onde, o que vende.
    function C.TextoNPC(o)
        local t = { nomeDe(o.npc) or (o.ensina and "Treinador" or "Vendedor") }
        for _, x in ipairs(o.ensina or {}) do
            local cod, ate = x[1], x[2]
            if cod == 30 then t[#t + 1] = "Ensina a usar outras armas."
            elseif cod > 20 then t[#t + 1] = "Treinador de " .. nomeCod[cod] .. (ate > 0 and ", só até o nível " .. ate or "") .. "."
            else t[#t + 1] = "Ensina " .. nomeCod[cod] .. (ate > 0 and ", até " .. ate or "") .. "." end
        end
        if o.vende then
            local l = {}
            for _, cod in ipairs(o.vende) do l[#l + 1] = nomeCod[cod] end
            t[#t + 1] = "Vende material de " .. table.concat(l, ", ") .. "."
        end
        if o.loja then
            local nome = ns.Dinheiro and ns.Dinheiro.NomeItem and ns.Dinheiro.NomeItem(o.loja)
            t[#t + 1] = "Vende " .. (nome or "o item que você escolheu") .. "."
        end
        if o.andar then t[#t + 1] = o.andar > 0 and "Fica mais alto que a rua." or "Fica mais baixo que a rua." end
        return t
    end
    local function dicaNPC(b)
        local o = b.o
        if not (GameTooltip and o) then return end
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        for i, s in ipairs(C.TextoNPC(o)) do
            if i == 1 then GameTooltip:AddLine(s, 1, 0.82, 0.35) else GameTooltip:AddLine(s, 1, 1, 1) end
        end
        if ns.Ligado("estrada") then
            GameTooltip:AddLine(escolhido and escolhido.n == o.n and "Clique para apagar o caminho." or "Clique para ver o caminho até lá.", 1, 0.82, 0.35)
        end
        GameTooltip:Show()
    end
    -- Pino redondo, com o aro dos botoes do minimapa (Davi, 17/12: os quadrados de item com fundo escuro ficavam "bugados").
    C.PINO = 22
    local function marcaNPC(pai)
        local b = CreateFrame("Button", nil, pai)
        local S = C.PINO
        b:SetSize(S, S)
        local fundo = b:CreateTexture(nil, "BACKGROUND")
        fundo:SetSize(S * 0.78, S * 0.78)
        fundo:SetPoint("CENTER", 0, 0)
        fundo:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
        fundo:SetVertexColor(0, 0, 0, 0.85)
        b.img = b:CreateTexture(nil, "ARTWORK")
        b.img:SetSize(S * 0.6, S * 0.6)
        b.img:SetPoint("CENTER", 0, 0)
        if b.CreateMaskTexture then      -- figura cortada em circulo (sem o quadrado escuro)
            local ok, m = pcall(b.CreateMaskTexture, b)
            if ok and m then
                m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                m:SetAllPoints(b.img)
                pcall(b.img.AddMaskTexture, b.img, m)
            end
        end
        b.aro = b:CreateTexture(nil, "OVERLAY")
        b.aro:SetSize(S * 53 / 31, S * 53 / 31)
        b.aro:SetPoint("TOPLEFT", 0, 0)
        b.aro:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        local luz = b:CreateTexture(nil, "HIGHLIGHT")
        luz:SetAllPoints(b.img)
        luz:SetColorTexture(1, 0.9, 0.6, 0.25)
        b:SetScript("OnClick", function(self)
            if not self.o or not ns.Ligado("estrada") then return end
            C.Escolher(self.o)
            dicaNPC(self)
        end)
        b:SetScript("OnEnter", dicaNPC)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        return b
    end
    -- Treinador: livro; vendedor de material: bolsa; vendedor da Revenda: moeda. O escolhido ganha o aro dourado.
    -- (A "bandeirinha do guarda" do jogo saia como um estandarte vermelho no Forever: ficou so o livro.)
    function C.FiguraDe(o)
        if o.loja then return "Interface\\Icons\\INV_Misc_Coin_02" end
        return o.ensina and "Interface\\Icons\\INV_Misc_Book_09" or "Interface\\Icons\\INV_Misc_Bag_10"
    end
    local function figura(b, o)
        b.img:SetTexture(C.FiguraDe(o))
        b.img:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local marcado = escolhido and escolhido.n == o.n
        if b.aro then
            if marcado then b.aro:SetVertexColor(1, 0.82, 0.25) else b.aro:SetVertexColor(1, 1, 1) end
        end
    end
    -- Marcas que cairiam umas em cima das outras (ou em cima de uma exclamacao) vao para o lado.
    -- fixos e pontos: { {x, y}, ... } na medida da tela. Devolve { {dx, dy}, ... } para cada ponto.
    function C.Espalhar(fixos, pontos, raio)
        local usados, saida = {}, {}
        for _, f in ipairs(fixos) do usados[#usados + 1] = f end
        local function livre(x, y)
            for _, u in ipairs(usados) do if dist(x, y, u[1], u[2]) < raio - 0.01 then return false end end
            return true
        end
        for i, p in ipairs(pontos) do
            local dx, dy = 0, 0
            if not livre(p[1], p[2]) then
                local achou = false
                for volta = 1, 3 do
                    for k = 0, 7 do
                        local a = k * math.pi / 4
                        local tx, ty = math.cos(a) * raio * volta, math.sin(a) * raio * volta
                        if livre(p[1] + tx, p[2] + ty) then dx, dy, achou = tx, ty, true break end
                    end
                    if achou then break end
                end
            end
            saida[i] = { dx, dy }
            usados[#usados + 1] = { p[1] + dx, p[2] + dy }
        end
        return saida
    end
    -- O menu e o do proprio jogo: clicar numa caixinha nao fecha, da para marcar varias.
    function C.MenuNPC(_, raiz)
        local function caixas(pai, lista)
            for _, x in ipairs(lista) do pai:CreateCheckbox(x[2], C.VendoNPC, C.VerNPC, x[1]) end
        end
        raiz:CreateTitle("Quem você quer ver no mapa?")
        local p = raiz:CreateButton("Profissões")
        p:CreateTitle("Coleta")
        caixas(p, C.COLETA)
        p:CreateTitle("Ofício")
        caixas(p, C.OFICIO)
        caixas(raiz:CreateButton("Classes"), C.CLASSES)
        raiz:CreateCheckbox("Mostrar também quem vende o material", function() return not escolhas().semLoja end,
            function() local e = escolhas() e.semLoja = not e.semLoja or nil sujo = true end)
        raiz:CreateButton("Limpar o mapa", C.LimparNPCs)
    end
    local function botaoNPC(rolo)
        local b = CreateFrame("Button", nil, rolo)
        C.botaoNPC = b
        b:SetSize(32, 32)
        b:SetPoint("TOPRIGHT", rolo, "TOPRIGHT", -6, -6)
        b:SetFrameStrata("HIGH")
        local aro = b:CreateTexture(nil, "BACKGROUND")
        aro:SetAllPoints()
        aro:SetColorTexture(0.05, 0.04, 0.03, 0.9)
        local img = b:CreateTexture(nil, "ARTWORK")
        img:SetPoint("TOPLEFT", 2, -2)
        img:SetPoint("BOTTOMRIGHT", -2, 2)
        img:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        img:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local luz = b:CreateTexture(nil, "HIGHLIGHT")
        luz:SetAllPoints(img)
        luz:SetColorTexture(1, 0.85, 0.5, 0.25)
        b:SetScript("OnClick", function(self)
            if GameTooltip then GameTooltip:Hide() end
            if MenuUtil and MenuUtil.CreateContextMenu then MenuUtil.CreateContextMenu(self, C.MenuNPC) end
        end)
        b:SetScript("OnEnter", function(self) C.DicaLivro(self, false) end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    function C.DicaLivro(self, noMini)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Achar treinador ou vendedor", 1, 0.82, 0.35)
        GameTooltip:AddLine("Clique e escolha a profissão ou a classe.", 1, 1, 1)
        if noMini then
            GameTooltip:AddLine("As marcas aparecem no mapa (M). No minimapa aparece o que você escolher no mapa, com o caminho.", 0.8, 0.8, 0.8, true)
            GameTooltip:AddLine("Arraste para correr pela borda do minimapa.", 0.6, 0.6, 0.6)
        else
            local algum = false
            for k in pairs(escolhas()) do if type(k) == "number" then algum = true end end
            if algum and C.npcsNaTela and #C.npcsNaTela == 0 then GameTooltip:AddLine("Dos que você escolheu, nenhum fica neste mapa. Abra o mapa de uma cidade ou de outra zona.", 0.8, 0.8, 0.8, true) end
        end
        GameTooltip:Show()
    end
    -- O mesmo livrinho, quadradinho, na borda da rodinha do minimapa, como os botoes de minimapa dos addons
    -- (Davi, 17/12: "na parte de baixo da rodinha"). Comeca em 245 graus: embaixo, a esquerda, ao lado do botao do
    -- NaowhForever (220 graus). Antes ficava no canto do quadrado, fora da rodinha e embaixo desse botao.
    -- Arrastar faz ele correr pela borda; o angulo fica guardado. Minimapa quadrado (outros addons): segue a borda dele.
    C.LIVRO_ANGULO = 245
    function C.LugarLivro(angulo, meio, quadrado)
        local a = math.rad(angulo)
        local co, se = math.cos(a), math.sin(a)
        local r = meio + 8
        if quadrado then
            local d = r * 1.41421
            return math.max(-r, math.min(co * d, r)), math.max(-r, math.min(se * d, r))
        end
        return co * r, se * r
    end
    function C.AnguloDe(dx, dy)
        local a = math.deg(math.atan2 and math.atan2(dy, dx) or math.atan(dy, dx))
        return a % 360
    end
    function C.PorLivro(b)
        b = b or C.livroMini
        if not (b and Minimap) then return end
        local ang = type(MagoGuiaDB) == "table" and tonumber(MagoGuiaDB.livroAngulo) or C.LIVRO_ANGULO
        local quadrado = type(GetMinimapShape) == "function" and GetMinimapShape() == "SQUARE"
        local x, y = C.LugarLivro(ang, (Minimap:GetWidth() or 140) / 2, quadrado)
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", x, y)
    end
    function C.LivroMini()
        if C.livroMini or not Minimap then return C.livroMini end
        local b = CreateFrame("Button", "GuiaForeverLivroMini", Minimap)
        C.livroMini = b
        b:SetSize(24, 24)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 8)
        b:RegisterForDrag("LeftButton")
        local aro = b:CreateTexture(nil, "BACKGROUND")
        aro:SetAllPoints()
        aro:SetColorTexture(0.85, 0.68, 0.3, 0.9)
        local fundo = b:CreateTexture(nil, "BORDER")
        fundo:SetPoint("TOPLEFT", 1, -1)
        fundo:SetPoint("BOTTOMRIGHT", -1, 1)
        fundo:SetColorTexture(0.05, 0.04, 0.03, 0.95)
        local img = b:CreateTexture(nil, "ARTWORK")
        img:SetPoint("TOPLEFT", 2, -2)
        img:SetPoint("BOTTOMRIGHT", -2, 2)
        img:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
        img:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local luz = b:CreateTexture(nil, "HIGHLIGHT")
        luz:SetAllPoints(img)
        luz:SetColorTexture(1, 0.85, 0.5, 0.25)
        if type(MagoGuiaDB) == "table" then MagoGuiaDB.livroMini = nil end     -- lugar do jeito antigo (canto do quadrado)
        C.PorLivro(b)
        -- Arrastando: segue o mouse pela borda da rodinha.
        local function seguir(self)
            local okC, cx, cy = pcall(GetCursorPosition)
            local mx, my = Minimap:GetCenter()
            local esc = Minimap:GetEffectiveScale() or 1
            if not (okC and cx and mx) then return end
            if type(MagoGuiaDB) == "table" then MagoGuiaDB.livroAngulo = C.AnguloDe(cx / esc - mx, cy / esc - my) end
            C.PorLivro(self)
        end
        b:SetScript("OnDragStart", function(self)
            if GameTooltip then GameTooltip:Hide() end
            self:SetScript("OnUpdate", seguir)
        end)
        b:SetScript("OnDragStop", function(self)
            self:SetScript("OnUpdate", nil)
            self.arrastou = GetTime and GetTime() or 0
            C.PorLivro(self)
        end)
        b:SetScript("OnClick", function(self)
            if self.arrastou and GetTime and GetTime() - self.arrastou < 0.3 then return end
            if GameTooltip then GameTooltip:Hide() end
            if MenuUtil and MenuUtil.CreateContextMenu then MenuUtil.CreateContextMenu(self, C.MenuNPC) end
        end)
        b:SetScript("OnEnter", function(self) C.DicaLivro(self, true) end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        b:SetShown(ns.Ligado("npcs_mapa") and true or false)
        return b
    end
    -- Pino do vendedor ou treinador escolhido no minimapa (o mapa grande mostra todos; o minimapa, so o escolhido).
    -- Longe demais: fica na beirada, apontando para onde ele esta.
    function C.PosicaoNoMini(o, x, y, cont, raio, meio, giro)
        if not (o and x and y and raio and raio > 0 and o.cont == cont) then return nil end
        local esc = meio / raio
        local dir, cima = -(o.y - y) * esc, (o.x - x) * esc
        if giro then local co, se = math.cos(giro), math.sin(giro) dir, cima = dir * co + cima * se, cima * co - dir * se end
        local d = sqrt(dir * dir + cima * cima)
        local borda = meio - 8
        if d > borda then dir, cima = dir * borda / d, cima * borda / d end
        return dir, cima, d > borda
    end
    function C.PinoMini(q, pino)
        local o = escolhido
        local x, y, _, cont = chama(UnitPosition, "player")
        local raio = chama(C_Minimap and C_Minimap.GetViewRadius)
        local giro
        if (C_CVar and C_CVar.GetCVar or GetCVar or function() end)("rotateMinimap") == "1" then giro = chama(GetPlayerFacing) end
        local dx, dy, longe = C.PosicaoNoMini(o and (o.ensina or o.vende or o.loja) and o or nil, x, y, cont, raio, q:GetWidth() / 2, giro)
        if not dx then pino:Hide() return end
        pino.o = o
        figura(pino, o)
        pino:SetAlpha(longe and 0.7 or 1)
        pino:ClearAllPoints()
        pino:SetPoint("CENTER", q, "CENTER", dx, dy)
        pino:Show()
    end
    -- Os mesmos pontos do item da missao no minimapa (Pablo, 18/12: "nao vou ficar com o M aberto").
    -- Dentro do minimapa: todos; fora: so o mais perto, na borda e mais apagado.
    function C.ItensMini(q, pool)
        local usados = 0
        local id = chama(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
        local pronta = id and (chama(C_QuestLog.ReadyForTurnIn, id) == true or chama(C_QuestLog.IsComplete, id) == true)
        local pts = id and id ~= 0 and not pronta and C.Objetos(id)
        local x, y, _, cont = chama(UnitPosition, "player")
        local raio = chama(C_Minimap and C_Minimap.GetViewRadius)
        if pts and x and raio then
            local giro
            if (C_CVar and C_CVar.GetCVar or GetCVar or function() end)("rotateMinimap") == "1" then giro = chama(GetPlayerFacing) end
            local meio, perto, pd = q:GetWidth() / 2, nil, nil
            local function por(dx, dy, alfa)
                usados = usados + 1
                local b = pool[usados]
                if not b then
                    b = q:CreateTexture(nil, "OVERLAY", nil, 7)
                    b:SetSize(10, 10)
                    b:SetTexture("Interface\\COMMON\\Indicator-Yellow")
                    pool[usados] = b
                end
                b:ClearAllPoints()
                b:SetPoint("CENTER", q, "CENTER", dx, dy)
                b:SetAlpha(alfa)
                b:Show()
            end
            for _, p in ipairs(pts) do
                local dx, dy, longe = C.PosicaoNoMini(p, x, y, cont, raio, meio, giro)
                if dx and not longe then por(dx, dy, 1)
                elseif dx then local d = dist(x, y, p.x, p.y) if not pd or d < pd then perto, pd = { dx, dy }, d end end
            end
            if usados == 0 and perto then por(perto[1], perto[2], 0.6) end
        end
        for i = usados + 1, #pool do pool[i]:Hide() end
    end
    -- Grifos que voce ainda nao ativou (Lara, 18/12): exclamacao verde no mapa da zona; o clique marca no mapa.
    local function marcaGrifo(pai)
        local b = CreateFrame("Button", nil, pai)
        b:SetSize(18, 18)
        b.img = b:CreateTexture(nil, "OVERLAY")
        b.img:SetAllPoints()
        b.img:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
        b.img:SetDesaturated(true)
        b.img:SetVertexColor(0.3, 1, 0.35)
        b:SetScript("OnEnter", function(self)
            if not GameTooltip or not self.n then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("Grifo: " .. (self.n.name or "?"), 0.3, 1, 0.35)
            GameTooltip:AddLine("Você ainda não ativou este voo. Fale com o mestre de voo daqui para liberar.", 1, 1, 1, true)
            GameTooltip:AddLine("O Guia sabe quais você tem pela última vez que abriu o mapa de voo.", 0.6, 0.6, 0.6, true)
            GameTooltip:AddLine("Clique para marcar no mapa.", 0.6, 0.6, 0.6, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        b:SetScript("OnClick", function(self)
            local n = self.n
            if not (n and n.position and self.mapa and UiMapPoint and C_Map and C_Map.SetUserWaypoint) then return end
            local ok, ponto = pcall(UiMapPoint.CreateFromCoordinates, self.mapa, n.position.x, n.position.y)
            if ok and ponto then pcall(C_Map.SetUserWaypoint, ponto) end
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
        end)
        return b
    end
    -- O WoW Forever responde isUndiscovered = false para todos (print do Pablo, 18/12). Entao o Guia anota os grifos
    -- que voce ja tem quando abre o mapa de voo num mestre de voo; os que faltam na anotacao ganham a exclamacao.
    -- Antes da primeira visita a um mestre de voo nao sabemos nada: nenhuma marca.
    local function grifosConhecidos()
        MagoGuiaCharDB = MagoGuiaCharDB or {}
        if type(MagoGuiaCharDB.grifos) ~= "table" then MagoGuiaCharDB.grifos = {} end
        return MagoGuiaCharDB.grifos
    end
    -- O mapa de voo so mostra um continente: cada um so ganha marca depois da visita a um mestre de voo dele.
    local function continenteDe(m)
        for _ = 1, 8 do
            local ok, info = pcall(C_Map.GetMapInfo, m or 0)
            if not ok or type(info) ~= "table" then return nil end
            if info.mapType == 2 then return info.mapID or m end
            m = info.parentMapID
        end
    end
    local function anotarGrifos()
        local k = grifosConhecidos()
        if type(k.nomes) ~= "table" then k.nomes = {} end
        local achou = 0
        -- Jeito antigo, que todo jogo tem: os nomes do mapa de voo aberto (os que voce ja tem).
        local okN, total = pcall(function() return NumTaxiNodes and NumTaxiNodes() or 0 end)
        for i = 1, (okN and total or 0) do
            local okT, tipo = pcall(TaxiNodeGetType, i)
            local okM, nome = pcall(TaxiNodeName, i)
            -- No WoW Forever (conferido no jogo do Pablo, 18/12): os que voce tem vem REACHABLE ou CURRENT; os que faltam, DISTANT.
            local tem = okT and (tipo == "REACHABLE" or tipo == "CURRENT")
            if okM and nome then k.nomes[nome] = tem or nil; if tem then achou = achou + 1 end end
        end
        -- Jeito novo, com o numero do grifo, quando existe.
        if C_TaxiMap and C_TaxiMap.GetAllTaxiNodes then
            for _, m in ipairs({ GetTaxiMapID and GetTaxiMapID() or false, C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or false }) do
                local ok, nos = pcall(C_TaxiMap.GetAllTaxiNodes, m or nil)
                if ok and type(nos) == "table" then
                    for _, n in ipairs(nos) do
                        local tem = n.state == 0 or n.state == 1      -- 2 = ainda nao ativou
                        if n.nodeID then k[n.nodeID] = tem or nil; if tem then achou = achou + 1 end end
                        if n.name then k.nomes[n.name] = tem or nil end
                    end
                end
            end
        end
        if achou > 0 then
            k.visto = true
            local cont = continenteDe(C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"))
            if cont then k.continentes = k.continentes or {}; k.continentes[cont] = true end
        end
        k.ultima = achou
        sujo = true
    end
    local evGrifo = CreateFrame("Frame")
    pcall(evGrifo.RegisterEvent, evGrifo, "TAXIMAP_OPENED")
    evGrifo:SetScript("OnEvent", function() pcall(anotarGrifos) end)
    local function grifosFaltando(m)
        local lista = {}
        if not (C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap) then return lista end
        local k = grifosConhecidos()
        if not k.visto then return lista end
        local cont = k.continentes and continenteDe(m)
        if cont and not k.continentes[cont] then return lista end
        local ok, nos = pcall(C_TaxiMap.GetTaxiNodesForMap, m)
        local meu = UnitFactionGroup and UnitFactionGroup("player")
        local fac = meu == "Alliance" and 2 or meu == "Horde" and 1 or -1      -- 0 e neutro: serve para os dois
        if ok and type(nos) == "table" then
            for _, n in ipairs(nos) do
                local p = n.position
                local dentro = p and p.x and p.y and p.x > 0 and p.x < 1 and p.y > 0 and p.y < 1      -- o jogo manda o continente inteiro
                local tem = (n.nodeID and k[n.nodeID]) or (n.name and type(k.nomes) == "table" and k.nomes[n.name])
                if dentro and not tem and (n.faction == nil or n.faction == 0 or n.faction == fac) then lista[#lista + 1] = n end
            end
        end
        return lista
    end
    local function ligarMapa()
        if C.mapa or not (WorldMapFrame and WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child) then return end
        local tela = WorldMapFrame.ScrollContainer.Child
        local q = CreateFrame("Frame", nil, tela)   -- filho do mapa: so trabalha com o mapa aberto
        C.mapa = q
        q:SetAllPoints(tela)
        q:SetFrameLevel((tela:GetFrameLevel() or 0) + 2100)
        pcall(botaoNPC, WorldMapFrame.ScrollContainer)
        local pessoas, grifos, itens = {}, {}, {}
        local r, marcas, espera = riscos(q), {}, 0
        local mapa, quadro, escala, vi, ultimaSeguida
        q:SetScript("OnShow", function() sujo = true end)
        q:SetScript("OnUpdate", function(_, passou)
            espera = espera - passou
            if espera > 0 then return end
            espera = 0.2
            local m = chama(WorldMapFrame.GetMapID, WorldMapFrame)
            local e = tonumber((chama(WorldMapFrame.ScrollContainer.GetCanvasScale, WorldMapFrame.ScrollContainer))) or 1
            if e <= 0 then e = 1 end
            local mudou = m ~= mapa or e ~= escala
            if m ~= mapa then mapa, quadro, sujo = m, C.Quadro(m), true end
            escala = e
            local seguida = chama(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
            if seguida ~= ultimaSeguida then ultimaSeguida, sujo = seguida, true end      -- trocou a missao: trocam os pontos do item
            if mudou or vi ~= versao then vi = versao C.DesenharMapa(q, r, quadro, e) end
            if sujo or mudou then
                local info = chama(C_Map.GetMapInfo, m)
                local zona = info and (info.mapType == 3 or info.mapType == 5 or info.mapType == 6)   -- zona; no continente viraria um mar de marcas
                if sujo then C.naTela = zona and quadro and ns.Ligado("exclamacao") and C.Faltam(quadro) or {} end
                sujo = false
                local w, h = q:GetWidth(), q:GetHeight()
                for i, o in ipairs(C.naTela) do
                    local b = marcas[i] or marca(q)
                    marcas[i], b.o = b, o
                    pinta(b, o)
                    b:SetScale(1 / e)
                    b:ClearAllPoints()
                    b:SetPoint("CENTER", q, "TOPLEFT", o.mx * w * e, -o.my * h * e)
                    b:Show()
                end
                for i = #C.naTela + 1, #marcas do marcas[i]:Hide() end
                local ligado = ns.Ligado("npcs_mapa")
                if C.botaoNPC then C.botaoNPC:SetShown(ligado and true or false) end
                C.npcsNaTela = zona and quadro and ligado and C.NPCs(quadro) or {}
                local lj = zona and quadro and C.LojaNoMapa(quadro)
                if lj then
                    for i = #C.npcsNaTela, 1, -1 do if C.npcsNaTela[i].n == lj.n then table.remove(C.npcsNaTela, i) end end
                    C.npcsNaTela[#C.npcsNaTela + 1] = lj
                end
                local fixos, pontos = {}, {}
                for _, o in ipairs(C.naTela) do fixos[#fixos + 1] = { o.mx * w * e, -o.my * h * e } end
                for i, o in ipairs(C.npcsNaTela) do pontos[i] = { o.mx * w * e, -o.my * h * e } end
                local lado = C.Espalhar(fixos, pontos, C.PINO - 2)      -- nada encavalado nem em cima das exclamacoes
                for i, o in ipairs(C.npcsNaTela) do
                    local b = pessoas[i] or marcaNPC(q)
                    pessoas[i], b.o = b, o
                    figura(b, o)
                    b:SetScale(1 / e)
                    b:ClearAllPoints()
                    b:SetPoint("CENTER", q, "TOPLEFT", pontos[i][1] + lado[i][1], pontos[i][2] + lado[i][2])
                    b:Show()
                end
                for i = #C.npcsNaTela + 1, #pessoas do pessoas[i]:Hide() end
                local gs = zona and grifosFaltando(m) or {}
                for i, n in ipairs(gs) do
                    local b = grifos[i] or marcaGrifo(q)
                    grifos[i], b.n, b.mapa = b, n, m
                    b:SetScale(1 / e)
                    b:ClearAllPoints()
                    b:SetPoint("CENTER", q, "TOPLEFT", n.position.x * w * e, -n.position.y * h * e)
                    b:Show()
                end
                for i = #gs + 1, #grifos do grifos[i]:Hide() end
                -- Onde o item da missao seguida costuma nascer (bolinhas amarelas).
                local achados = {}
                local idq = chama(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID)
                local pronta = idq and (chama(C_QuestLog.ReadyForTurnIn, idq) == true or chama(C_QuestLog.IsComplete, idq) == true)
                local pts = zona and idq and idq ~= 0 and not pronta and C.Objetos(idq)
                if pts and C_Map.GetMapPosFromWorldPos and CreateVector2D then
                    for _, p in ipairs(pts) do
                        local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, p.cont, CreateVector2D(p.x, p.y), m)
                        if ok and pos and pos.x and pos.y and pos.x > 0 and pos.x < 1 and pos.y > 0 and pos.y < 1 then achados[#achados + 1] = pos end
                    end
                end
                for i, pos in ipairs(achados) do
                    local b = itens[i]
                    if not b then
                        b = CreateFrame("Frame", nil, q)
                        b:SetSize(14, 14)
                        b:SetFrameStrata("HIGH")      -- por cima do icone da missao: muitas vezes o item esta bem no meio dele (Oslow, 18/12)
                        b.img = b:CreateTexture(nil, "OVERLAY")
                        b.img:SetAllPoints()
                        b.img:SetTexture("Interface\\COMMON\\Indicator-Yellow")
                        b:EnableMouse(true)
                        b:SetScript("OnEnter", function(self)
                            if not GameTooltip then return end
                            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                            GameTooltip:AddLine("Item da missão", 1, 0.85, 0.2)
                            GameTooltip:AddLine("Um dos lugares onde ele costuma aparecer. O quente e frio mira o mais perto de você.", 1, 1, 1, true)
                            GameTooltip:Show()
                        end)
                        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
                        itens[i] = b
                    end
                    b:SetScale(1 / e)
                    b:ClearAllPoints()
                    b:SetPoint("CENTER", q, "TOPLEFT", pos.x * w * e, -pos.y * h * e)
                    b:Show()
                end
                for i = #achados + 1, #itens do itens[i]:Hide() end
            end
        end)
    end
    local function ligarMini()
        if C.mini or not Minimap then return end
        local q = CreateFrame("Frame", nil, Minimap)
        C.mini = q
        q:SetAllPoints(Minimap)
        q:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 1)
        local r, espera = riscos(q), 0
        pcall(C.LivroMini)
        local pino, itensMini = marcaNPC(q), {}
        pino:SetFrameLevel(q:GetFrameLevel() + 2)
        pino:Hide()
        q:SetScript("OnUpdate", function(_, passou)
            espera = espera - passou
            if espera > 0 then return end
            local x, y = C.Andar(GetTime())
            espera = rota and 0.04 or 0.5          -- sem caminho, quase parado
            C.DesenharMini(q, r, x, y)
            pcall(C.PinoMini, q, pino)
            pcall(C.ItensMini, q, itensMini)
            if ns.Janela and ns.Janela.PintarCalor then
                local okC, d, onde = pcall(C.Calor)
                pcall(ns.Janela.PintarCalor, okC and d or nil, okC and onde or nil)
            end
            if C.livroMini then C.livroMini:SetShown(ns.Ligado("npcs_mapa") and true or false) end
        end)
    end

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "PLAYER_LEVEL_UP", "SUPER_TRACKING_CHANGED", "QUEST_LOG_UPDATE" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, e, a)
        if e == "PLAYER_LOGIN" or (e == "ADDON_LOADED" and a == "Blizzard_WorldMap") then
            pcall(ligarMini) pcall(ligarMapa)
        elseif e ~= "ADDON_LOADED" then
            proxima = 0
            if e ~= "SUPER_TRACKING_CHANGED" and e ~= "QUEST_LOG_UPDATE" then sujo = true end
            if e == "QUEST_ACCEPTED" and escolhido then
                for _, m in ipairs(escolhido.missoes or {}) do if m.id == a then escolhido = nil break end end
            end
        end
    end)
end

------------------------------------------------------------------------
-- Scroll no mapa-mundi (pedido do Pablo). O jogo salta de um zoom para o outro, sem animar. Aqui ele desliza, o ponto
-- embaixo do mouse fica parado, e no limite troca de mapa: para tras, zona > continente > mundo; para a frente, entra
-- na zona embaixo do mouse. Ao sair, o continente ja abre em cima da zona, do mesmo
-- tamanho, e afasta um pouco a cada giro: da para parar em qualquer ponto e arrastar. Trocar de mapa, so fora de combate.
------------------------------------------------------------------------
do
    local W = {}
    ns.Rodinha = W
    local DESCANSO = 0.25      -- um giro comprido nao pode pular da zona direto para o mundo
    local PASSO = 1.3          -- quanto cada giro aproxima ou afasta
    local RAPIDEZ = 13         -- quanto maior, mais depressa o zoom chega
    local ultima = 0
    local anda                 -- { mapa, alvo, x, y, dx, dy, depois }: o movimento de agora

    local function limites(rolo) return rolo:GetScaleForMinZoom(), rolo:GetScaleForMaxZoom() end
    local function prender(v, a, b) return math.max(a, math.min(b, v)) end
    -- Zoom em que um pedaco do mapa enche a janela.
    local function zoomDoPedaco(rolo, largura) return rolo:GetWidth() / (rolo.Child:GetWidth() * largura) end
    -- x, y = ponto do mapa que fica parado na tela.
    local function ir(rolo, id, alvo, x, y)
        local s = rolo:GetCanvasScale()
        anda = { mapa = id, alvo = alvo, x = x, y = y, dx = (x - rolo:GetCurrentScrollX()) * s, dy = (y - rolo:GetCurrentScrollY()) * s }
    end

    local function sair(mapa, rolo, id)
        local aqui = C_Map.GetMapInfo(id)
        local acima = aqui and (aqui.parentMapID or 0) > 0 and C_Map.GetMapInfo(aqui.parentMapID)
        if not acima or acima.mapType == 0 then return end                             -- 0 = o universo, depois do mundo: nao interessa
        local okR, e, d, c, b = pcall(C_Map.GetMapRectOnMap, id, aqui.parentMapID)
        mapa:NavigateToParentMap()
        ultima = GetTime()
        if not (okR and e and d and c and b and d > e and b > c) then return end
        -- Pode passar do limite de zoom do jogo: sem isso o continente abriria de longe, num salto.
        local mn = limites(rolo)
        local s = math.max(mn, zoomDoPedaco(rolo, d - e))
        rolo:InstantPanAndZoom(s, (e + d) / 2, (c + b) / 2, true)
        ir(rolo, aqui.parentMapID, math.max(mn, s / PASSO), rolo:GetCurrentScrollX(), rolo:GetCurrentScrollY())
    end

    -- A zona embaixo do mouse, e o zoom a partir do qual vale entrar nela.
    local function zonaAqui(mapa, rolo, id)
        local x, y = mapa:GetNormalizedCursorPosition()
        local alvo = x and C_Map.GetMapInfoAtPosition(id, x, y, mapa:ShouldNavigateIgnoreZoneMapPositionData())
        if not alvo or alvo.mapID == id then return nil end
        local _, mx = limites(rolo)
        local okR, e, d = pcall(C_Map.GetMapRectOnMap, alvo.mapID, id)
        if okR and e and d and d > e then mx = zoomDoPedaco(rolo, d - e) end
        return alvo.mapID, mx
    end

    -- Onde a pessoa esta: o mapa do jogo, ou o ultimo que valeu (em masmorra nova o jogo as vezes nao diz nenhum).
    local ondeEstive
    local function ondeEstou()
        local ok, m = pcall(C_Map.GetBestMapForUnit, "player")
        if ok and type(m) == "number" and not (issecretvalue and issecretvalue(m)) then ondeEstive = m return m end
        return ondeEstive
    end
    -- O passo seguinte de id ate onde a pessoa esta (mundo > continente > zona > masmorra). Masmorra nao aparece
    -- embaixo do mouse no mapa de fora: sem isto, quem saiu da masmorra pelo scroll nao conseguia voltar (Lara, 18/12).
    local function passoAteMim(id)
        local m, volta = ondeEstou(), 0
        while m and volta < 10 do
            local info = C_Map.GetMapInfo(m)
            if not info then return nil end
            if info.parentMapID == id then return m end
            m, volta = info.parentMapID, volta + 1
        end
    end

    local function trocar(mapa, rolo, id, delta)
        if (InCombatLockdown and InCombatLockdown()) or GetTime() - ultima < DESCANSO then return end
        if delta < 0 then sair(mapa, rolo, id)
        elseif zonaAqui(mapa, rolo, id) then
            mapa:NavigateToCursor(mapa:ShouldNavigateIgnoreZoneMapPositionData())
            ultima = GetTime()
        else
            local passo = passoAteMim(id)
            if passo then mapa:SetMapID(passo); ultima = GetTime() end
        end
    end
    W.PassoAteMim = passoAteMim

    function W.Girou(rolo, delta)
        local mapa = _G.WorldMapFrame
        local id = mapa:GetMapID()
        if anda and anda.mapa ~= id then anda = nil end
        local mn, mx = limites(rolo)
        local s = rolo:GetCanvasScale()
        local alvo = anda and anda.alvo or s
        local fim = math.max(mx, s)
        if delta > 0 then local z, q = zonaAqui(mapa, rolo, id); if z then fim = math.max(mn, q) end end
        if (delta < 0 and alvo <= mn * 1.001) or (delta > 0 and alvo >= fim * 0.999) then
            local falta = delta < 0 and s / mn or fim / s
            if anda and falta > 1.06 then anda.depois = delta else trocar(mapa, rolo, id, delta) end      -- ainda deslizando: troca quando chegar
            return
        end
        local x, y = mapa:GetNormalizedCursorPosition()
        ir(rolo, id, prender(alvo * PASSO ^ delta, mn, fim), x or 0.5, y or 0.5)
    end

    function W.Andar(rolo, dt)
        local a = anda
        if not a then return end
        local mapa = _G.WorldMapFrame
        if mapa:GetMapID() ~= a.mapa or rolo:IsPanning() then anda = nil return end      -- clicou em outro mapa ou esta arrastando: quem manda e a pessoa
        local s = rolo:GetCanvasScale()
        s = s * (a.alvo / s) ^ (1 - math.exp(-RAPIDEZ * dt))
        local chegou = math.abs(s / a.alvo - 1) < 0.004
        if chegou then s = a.alvo end
        rolo:InstantPanAndZoom(s, a.x - a.dx / s, a.y - a.dy / s, true)
        if a.depois and math.abs(s / a.alvo - 1) < 0.06 then
            local para = a.depois
            a.depois = nil
            trocar(mapa, rolo, a.mapa, para)
        end
        if chegou and anda == a then anda = nil end
    end

    function W.Ligar()
        local rolo = _G.WorldMapFrame and _G.WorldMapFrame.ScrollContainer
        if W.ligada or not (rolo and rolo.GetScript and rolo.InstantPanAndZoom and rolo.GetScaleForMinZoom) then return end
        local doJogo = rolo:GetScript("OnMouseWheel")
        rolo:SetScript("OnMouseWheel", function(self, delta)
            if ns.Ligado("mapa_roda") and pcall(W.Girou, self, delta) then return end
            anda = nil
            if doJogo then doJogo(self, delta) end
        end)
        local motor = CreateFrame("Frame", nil, rolo)       -- so roda com o mapa aberto
        motor:SetScript("OnUpdate", function(_, dt) if anda and not pcall(W.Andar, rolo, dt) then anda = nil end end)
        motor:SetScript("OnHide", function() anda = nil end)
        -- Em masmorra que o jogo nao mapeia, o mapa abria no mundo inteiro: abre onde a pessoa estava por ultimo (Lara, 18/12).
        motor:SetScript("OnShow", function() if C_Timer then C_Timer.After(0, function() pcall(W.Abriu) end) end end)
        W.ligada = true
    end
    function W.Abriu()
        if InCombatLockdown and InCombatLockdown() then return end      -- trocar de mapa, so fora de combate
        local mapa = _G.WorldMapFrame
        local ok, dentro = pcall(IsInInstance)
        if not (ok and dentro) or not ondeEstive then return end
        local okB, agora = pcall(C_Map.GetBestMapForUnit, "player")
        if okB and agora then return end                                  -- o jogo sabe onde e: deixa com ele
        local info = C_Map.GetMapInfo(mapa:GetMapID() or 0)
        if info and info.mapType and info.mapType <= 2 then mapa:SetMapID(ondeEstive) end     -- 0 universo, 1 mundo, 2 continente
    end
    function W.Parado() return anda == nil end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", function(_, e)
        if e == "PLAYER_ENTERING_WORLD" or e == "ZONE_CHANGED_NEW_AREA" then pcall(ondeEstou) return end
        if not W.ligada then pcall(W.Ligar) end
    end)
end

------------------------------------------------------------------------
-- A que distancia esta cada amigo do grupo, ao passar o mouse na bolinha dele no mapa e no minimapa (ideia do Davi).
-- So acrescenta os metros ao lado do nome que o jogo ja escreve. Em masmorra o jogo nao diz a posicao: fica so o nome.
------------------------------------------------------------------------
do
    local G = {}
    ns.Grupo = G
    local function valor(v) return not (issecretvalue and issecretvalue(v)) and v or nil end
    local function posicao(u)
        local ok, x, y, _, cont = pcall(UnitPosition, u)
        x, y, cont = ok and valor(x), ok and valor(y), ok and valor(cont)
        if type(x) == "number" and type(y) == "number" then return x, y, cont end
    end
    function G.Metros(u)
        local x, y, c = posicao("player")
        local a, b, d = posicao(u)
        if not x or not a or c ~= d then return nil end
        local j = math.sqrt((a - x) ^ 2 + (b - y) ^ 2); return ns.EmMetros and ns.EmMetros(j) or math.floor(j + 0.5)
    end
    -- { { nome, metros } } de quem esta no grupo ou na raide.
    function G.Todos()
        local t = {}
        local function junta(prefixo, n)
            for k = 1, n do
                local u = prefixo .. k
                local ok, existe = pcall(UnitExists, u)
                local okN, nome = pcall(UnitName, u)
                nome = okN and valor(nome)
                if ok and valor(existe) and type(nome) == "string" and nome ~= "" then
                    local okE, eu = pcall(UnitIsUnit, u, "player")
                    local m = not (okE and valor(eu)) and G.Metros(u)
                    if m then t[#t + 1] = { nome, m } end
                end
            end
        end
        local okR, raide = pcall(IsInRaid)
        if okR and valor(raide) then junta("raid", 40) else junta("party", 4) end
        return t
    end
    local LETRA = "[%w\128-\255]"
    -- Cada linha do texto que tem o nome inteiro de alguem ganha os metros no fim ("Ana" nao casa com "Anabela").
    function G.Texto(texto, todos)
        texto = texto:gsub("  |cffffd100%d+ m|r", "")
        return (texto:gsub("[^\n]+", function(linha)
            for _, g in ipairs(todos) do
                local i, f = linha:find(g[1], 1, true)
                if i and not linha:sub(f + 1, f + 1):find(LETRA) and not (i > 1 and linha:sub(i - 1, i - 1):find(LETRA) and not linha:sub(1, i - 1):find("|c%x%x%x%x%x%x%x%x$")) then
                    return linha .. "  |cffffd100" .. g[2] .. " m|r"
                end
            end
        end))
    end
    local motor, dono, falta
    function G.Pintar(dica)
        local todos = G.Todos()
        if #todos == 0 then return false end
        local mudou = false
        for k = 1, dica:NumLines() do
            local linha = _G[(dica:GetName() or "") .. "TextLeft" .. k]
            local texto = linha and valor(linha:GetText())
            if type(texto) == "string" then
                local novo = G.Texto(texto, todos)
                if novo ~= texto then linha:SetText(novo); mudou = true end
            end
        end
        if mudou then dica:Show() end
        return mudou
    end
    -- Pinta agora e mantem os metros em dia enquanto o mouse estiver em cima.
    function G.Seguir(dica)
        if dica ~= GameTooltip then return end
        pcall(G.Pintar, dica)
        dono, falta = dica:GetOwner(), 0.5
        motor = motor or CreateFrame("Frame")
        motor:SetScript("OnUpdate", function(self, dt)
            if not dica:IsShown() or dica:GetOwner() ~= dono then self:Hide() return end
            falta = falta - dt
            if falta <= 0 then falta = 0.5; pcall(G.Pintar, dica) end
        end)
        motor:Show()
    end
    function G.Ligar()
        if not G.minimapa and TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.MinimapMouseover then
            G.minimapa = pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.MinimapMouseover, function(dica) pcall(G.Seguir, dica) end)
        end
        local mapa = _G.WorldMapFrame
        if not G.mapa and mapa and mapa.EnumeratePinsByTemplate and hooksecurefunc then
            for pino in mapa:EnumeratePinsByTemplate("GroupMembersPinTemplate") do
                if pino.UpdateUnitTooltips then
                    hooksecurefunc(pino, "UpdateUnitTooltips", function(self, dica)
                        if dica and dica:GetOwner() == self then pcall(G.Seguir, dica) end
                    end)
                    G.mapa = true
                end
            end
        end
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "ADDON_LOADED", "GROUP_ROSTER_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", function() pcall(G.Ligar); if G.mapa and G.minimapa then ev:UnregisterAllEvents() end end)
end

------------------------------------------------------------------------
-- De alminha: os metros ate o corpo, em cima da setinha do corpo no minimapa (ideia do Davi).
-- Fica verde quando o proprio jogo avisa que ja da para reviver. Em masmorra, ou com o corpo em outro mapa, nao mostra.
------------------------------------------------------------------------
do
    local K = { perto = false }
    ns.Corpo = K
    local function le(f, ...)
        if type(f) ~= "function" then return nil end
        local ok, a, b, c, d = pcall(f, ...)
        if not ok or (issecretvalue and (issecretvalue(a) or issecretvalue(b) or issecretvalue(d))) then return nil end
        return a, b, c, d
    end
    -- Metros ate o corpo e o quanto ele esta para o norte e para o oeste.
    function K.Onde()
        if le(UnitIsGhost, "player") ~= true then return nil end
        local x, y, _, cont = le(UnitPosition, "player")
        local mapa = le(C_Map and C_Map.GetBestMapForUnit, "player")
        local p = mapa and le(C_DeathInfo and C_DeathInfo.GetCorpseMapPosition, mapa)
        if not (x and y and p) then return nil end
        local c2, w = le(C_Map.GetWorldPosFromMapPos, mapa, p)
        if not w or c2 ~= cont then return nil end
        local wx, wy = w.x, w.y
        if type(wx) ~= "number" or type(wy) ~= "number" or (issecretvalue and (issecretvalue(wx) or issecretvalue(wy))) then return nil end
        return math.floor(math.sqrt((wx - x) ^ 2 + (wy - y) ^ 2) + 0.5), wx - x, wy - y
    end
    -- Onde escrever, a partir do meio do minimapa: em cima da setinha (na borda, se o corpo esta longe).
    function K.Lugar(norte, oeste, meio, raio, giro)
        local dir, cima = -oeste * meio / raio, norte * meio / raio
        if giro then dir, cima = dir * math.cos(giro) + cima * math.sin(giro), cima * math.cos(giro) - dir * math.sin(giro) end
        local l = math.sqrt(dir * dir + cima * cima)
        if l > meio then dir, cima = dir * meio / l, cima * meio / l end
        return dir, cima + 14
    end
    function K.Pintar(q)
        local m, norte, oeste = K.Onde()
        local raio = le(C_Minimap and C_Minimap.GetViewRadius)
        if not m or not raio or raio <= 0 then q.texto:Hide() return end
        local giro = le(C_CVar and C_CVar.GetCVar or GetCVar, "rotateMinimap") == "1" and le(GetPlayerFacing) or nil
        q.texto:ClearAllPoints()
        q.texto:SetPoint("CENTER", q, "CENTER", K.Lugar(norte, oeste, Minimap:GetWidth() / 2, raio, giro))
        local mt = ns.EmMetros and ns.EmMetros(m) or m
        q.texto:SetText(K.perto and (mt .. " m, já pode reviver") or (mt .. " m"))
        if K.perto then q.texto:SetTextColor(0.35, 1, 0.45) else q.texto:SetTextColor(1, 0.82, 0) end
        q.texto:Show()
    end
    function K.Ver()
        local alma = le(UnitIsGhost, "player") == true
        if not alma then K.perto = false end
        if alma and not K.quadro and Minimap then
            local q = CreateFrame("Frame", nil, Minimap)
            q:SetAllPoints(Minimap)
            q:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 6)
            q.texto = q:CreateFontString(nil, "OVERLAY")
            q.texto:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
            local falta = 0
            q:SetScript("OnUpdate", function(_, dt)
                falta = falta - dt
                if falta <= 0 then falta = 0.2; if not pcall(K.Pintar, q) then q.texto:Hide() end end
            end)
            K.quadro = q
        end
        if K.quadro then K.quadro:SetShown(alma) end
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "CORPSE_IN_RANGE", "CORPSE_OUT_OF_RANGE" }) do pcall(ev.RegisterEvent, ev, e) end
    function K.Evento(e)
        if e == "CORPSE_IN_RANGE" then K.perto = true elseif e == "CORPSE_OUT_OF_RANGE" or e == "PLAYER_DEAD" or e == "PLAYER_UNGHOST" then K.perto = false end
        pcall(K.Ver)
    end
    ev:SetScript("OnEvent", function(_, e) K.Evento(e) end)
end
