-- What can be learned and from whom, for WoW: Forever (Classic-era weapon masters,
-- Forever's class rules). Each skill is known by its spell (the passive the
-- trainer teaches) and its skill line (the row on the Skills page).
local _, ns = ...

local function set(...)
    local t = {}
    for i = 1, select("#", ...) do t[select(i, ...)] = true end
    return t
end

-- Weapon skills, in the order they're listed. classes: who can learn it.
-- level/cost: only where they differ from ns.WEAPON_LEVEL / ns.WEAPON_COST.
ns.WEAPON_LEVEL = 1
ns.WEAPON_COST = 1000   -- copper: 10 silver
ns.WEAPONS = {
    { key = "axe1", spell = 196, line = 44,
      classes = set("WARRIOR", "PALADIN", "HUNTER", "SHAMAN", "ROGUE") },   -- Forever adds rogues
    { key = "axe2", spell = 197, line = 172,
      classes = set("WARRIOR", "PALADIN", "HUNTER", "SHAMAN") },             -- Forever adds shamans
    { key = "mace1", spell = 198, line = 54,
      classes = set("WARRIOR", "PALADIN", "ROGUE", "PRIEST", "SHAMAN", "DRUID") },
    { key = "mace2", spell = 199, line = 160,
      classes = set("WARRIOR", "PALADIN", "SHAMAN", "DRUID") },              -- Forever adds shamans
    { key = "sword1", spell = 201, line = 43,
      classes = set("WARRIOR", "PALADIN", "HUNTER", "ROGUE", "MAGE", "WARLOCK") },
    { key = "sword2", spell = 202, line = 55,
      classes = set("WARRIOR", "PALADIN", "HUNTER") },
    { key = "dagger", spell = 1180, line = 173,
      classes = set("WARRIOR", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "DRUID", "WARLOCK", "MAGE") },
    { key = "fist", spell = 15590, line = 473,
      classes = set("WARRIOR", "HUNTER", "ROGUE", "SHAMAN", "DRUID") },
    { key = "staff", spell = 227, line = 136,
      classes = set("WARRIOR", "HUNTER", "PRIEST", "SHAMAN", "DRUID", "WARLOCK", "MAGE") },
    { key = "polearm", spell = 200, line = 229, level = 20, cost = 10000,
      classes = set("WARRIOR", "PALADIN", "HUNTER", "DRUID") },
    { key = "bow", spell = 264, line = 45, classes = set("WARRIOR", "HUNTER", "ROGUE") },
    { key = "gun", spell = 266, line = 46, classes = set("WARRIOR", "HUNTER", "ROGUE") },
    { key = "crossbow", spell = 5011, line = 226, classes = set("WARRIOR", "HUNTER", "ROGUE") },
    { key = "thrown", spell = 2567, line = 176, classes = set("WARRIOR", "HUNTER", "ROGUE") },
}

-- Taught by the class trainer, by class: { level, cost in copper }.
ns.DUAL_WIELD = { key = "dualwield", spell = 674,
    train = { WARRIOR = { 20, 3400 }, HUNTER = { 20, 2100 }, ROGUE = { 10, 300 } } }

ns.ARMOR = {
    { key = "mail", spell = 8737, line = 413,
      train = { HUNTER = { 40, 16000 }, SHAMAN = { 40, 12000 } } },
    { key = "plate", spell = 750, line = 293,
      train = { WARRIOR = { 40, 23000 }, PALADIN = { 40, 15000 } } },
}

-- Secondary skills: anyone can learn them from that skill's trainer. Where the trainers
-- stand comes from Polestar's Codex when it's installed (Core.lua, trainerPlaces).
ns.SECONDARY = {
    { key = "firstaid", spell = 3273, line = 129 },
    { key = "cooking", spell = 2550, line = 185 },
    { key = "fishing", spell = 7620, line = 356 },
}

-- Forever has one riding skill (line 762, as in TBC): Apprentice at 40 for 100 gold,
-- from your race's riding trainer. spells: Apprentice and Journeyman, where the client has them.
ns.RIDING = { key = "riding", line = 762, spells = { 33388, 33391 }, level = 40, cost = 1000000 }
-- By the race token UnitRace gives. No faction: both sides (Forever's Skyborne).
ns.RIDING_TRAINERS = {
    Human    = { npc = 4732, name = "Randal Hunter", faction = "Alliance", map = 1429, x = 84.3, y = 64.9 },
    Dwarf    = { npc = 4772, name = "Ultham Ironhorn", faction = "Alliance", map = 1426, x = 63.7, y = 50.1 },
    Gnome    = { npc = 7954, name = "Binjy Featherwhistle", faction = "Alliance", map = 1426, x = 49.2, y = 48.1 },
    NightElf = { npc = 4753, name = "Jartsam", faction = "Alliance", map = 1438, x = 25.3, y = 50.2 },
    Orc      = { npc = 4752, name = "Kildar", faction = "Horde", map = 1454, x = 69.4, y = 13.1 },
    Troll    = { npc = 7953, name = "Xar'Ti", faction = "Horde", map = 1411, x = 55.3, y = 75.5 },
    Tauren   = { npc = 3690, name = "Kar Stormsinger", faction = "Horde", map = 1412, x = 46.8, y = 62.0 },
    Scourge  = { npc = 4773, name = "Velma Warnam", faction = "Horde", map = 1420, x = 60.1, y = 52.6 },
    Skyborne = { npc = 265756, name = "Genn Fairweather", map = 2521, x = 53.5, y = 80.5 },
}
ns.RIDING_ORDER = { "Human", "Dwarf", "Gnome", "NightElf", "Orc", "Troll", "Tauren", "Scourge", "Skyborne" }
-- Classes with a mount of their own from a class quest.
ns.CLASS_MOUNT = { PALADIN = true, WARLOCK = true }

-- Capital cities (uiMapID), with an English fallback name for when the map has none.
ns.CITIES = {
    stormwind = { map = 1453, name = "Stormwind City" },
    ironforge = { map = 1455, name = "Ironforge" },
    darnassus = { map = 1457, name = "Darnassus" },
    orgrimmar = { map = 1454, name = "Orgrimmar" },
    thunderbluff = { map = 1456, name = "Thunder Bluff" },
    undercity = { map = 1458, name = "Undercity" },
}

-- Weapon masters. x, y are map percents (Forever's Stormwind map includes the
-- harbor, so Woo Ping sits further east and south than on Classic's map).
ns.MASTERS = {
    { npc = 11867, faction = "Alliance", city = "stormwind", x = 63.9, y = 69.1,
      name = { enUS = "Woo Ping", zhTW = "吳平", zhCN = "吴平" },
      teaches = set("polearm", "sword1", "sword2", "staff", "dagger", "crossbow") },
    { npc = 11865, faction = "Alliance", city = "ironforge", x = 61.2, y = 89.5,
      name = { enUS = "Buliwyf Stonehand", zhTW = "布里維夫·石拳", zhCN = "布里维夫·石手" },
      teaches = set("axe1", "axe2", "mace1", "mace2", "gun", "fist") },
    { npc = 13084, faction = "Alliance", city = "ironforge", x = 62.2, y = 89.6,
      name = { enUS = "Bixi Wobblebonk", zhTW = "比克斯", zhCN = "比克斯" },
      teaches = set("dagger", "thrown", "crossbow") },
    { npc = 11866, faction = "Alliance", city = "darnassus", x = 57.7, y = 46.0,
      name = { enUS = "Ilyenia Moonfire", zhTW = "伊琳尼雅·月火", zhCN = "伊琳尼雅·月火" },
      teaches = set("staff", "bow", "dagger", "thrown", "fist") },
    { npc = 2704, faction = "Horde", city = "orgrimmar", x = 81.5, y = 19.6,
      name = { enUS = "Hanashi", zhTW = "哈納什", zhCN = "哈纳什" },
      teaches = set("axe1", "axe2", "staff", "bow", "thrown") },
    { npc = 11868, faction = "Horde", city = "orgrimmar", x = 81.7, y = 19.6,
      name = { enUS = "Sayoc", zhTW = "塞尤克", zhCN = "塞尤克" },
      teaches = set("axe1", "axe2", "staff", "bow", "dagger", "thrown", "fist") },
    { npc = 11869, faction = "Horde", city = "thunderbluff", x = 40.0, y = 63.1,
      name = { enUS = "Ansekhwa", zhTW = "安塞瓦", zhCN = "安塞瓦" },
      teaches = set("mace1", "mace2", "staff", "gun") },
    { npc = 11870, faction = "Horde", city = "undercity", x = 57.3, y = 32.8,
      name = { enUS = "Archibald", zhTW = "阿基巴德", zhCN = "阿基巴德" },
      teaches = set("polearm", "sword1", "sword2", "dagger", "crossbow") },
}
