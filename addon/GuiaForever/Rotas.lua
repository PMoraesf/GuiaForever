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
