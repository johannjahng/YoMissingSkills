-- The game's rules for WoW: Forever: who can learn what, from what level, for how much, and
-- which trainer teaches it. Each skill is known by its spell (the passive the trainer teaches)
-- and its skill line (the row on the Skills page). Who the trainers are and where they stand
-- come from QuestieDB (Core.lua).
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

-- Secondary skills: anyone can learn them from that skill's trainer. titles: a trainer in
-- QuestieDB teaches the skill when its English title holds one of these words.
ns.SECONDARY = {
    { key = "firstaid", spell = 3273, line = 129, titles = { "First Aid", "Physician", "Medic" } },
    { key = "cooking", spell = 2550, line = 185, titles = { "Cook" } },
    { key = "fishing", spell = 7620, line = 356, titles = { "Fish" } },
}

-- Forever has one riding skill (line 762, as in TBC): Apprentice at 40 for 100 gold,
-- from your race's riding trainer. spells: Apprentice and Journeyman, where the client has them.
ns.RIDING = { key = "riding", line = 762, spells = { 33388, 33391 }, level = 40, cost = 1000000 }
-- Your race's riding trainer, by the race token UnitRace gives, as an NPC ID.
ns.RIDING_TRAINERS = {
    Human = 4732, Dwarf = 4772, Gnome = 7954, NightElf = 4753, Orc = 4752, Troll = 7953,
    Tauren = 3690, Scourge = 4773, Skyborne = 265756,
}
ns.RIDING_ORDER = { "Human", "Dwarf", "Gnome", "NightElf", "Orc", "Troll", "Tauren", "Scourge", "Skyborne" }
-- Classes with a mount of their own from a class quest.
ns.CLASS_MOUNT = { PALADIN = true, WARLOCK = true }

-- Weapon masters, as NPC IDs, and the weapon skills each teaches.
ns.MASTERS = {
    { npc = 11867, teaches = set("polearm", "sword1", "sword2", "staff", "dagger", "crossbow") },
    { npc = 11865, teaches = set("axe1", "axe2", "mace1", "mace2", "gun", "fist") },
    { npc = 13084, teaches = set("dagger", "thrown", "crossbow") },
    { npc = 11866, teaches = set("staff", "bow", "dagger", "thrown", "fist") },
    { npc = 2704, teaches = set("axe1", "axe2", "staff", "bow", "thrown") },
    { npc = 11868, teaches = set("axe1", "axe2", "staff", "bow", "dagger", "thrown", "fist") },
    { npc = 11869, teaches = set("mace1", "mace2", "staff", "gun") },
    { npc = 11870, teaches = set("polearm", "sword1", "sword2", "dagger", "crossbow") },
}
