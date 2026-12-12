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
