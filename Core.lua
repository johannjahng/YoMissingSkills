-- What the character can still learn among weapon skills, dual wield, armor, secondary
-- skills and riding, and who teaches it. No frames here: SkillsFrame.lua shows it on the
-- game's Skills page, and other addons read it through the YoMissingSkills global.
local ADDON, ns = ...
local L = ns.L

local secret = rawget(_G, "issecretvalue")
local function plain(v)
    if v == nil or (secret and secret(v)) then return nil end
    return v
end

function ns.Say(msg)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffe0b25c" .. L.NAME .. "|r: " .. msg)
    end
end

-- category: the game's skill line category, which is a top header's skillID.
-- lines: skill lines found only in that group, for a header whose category reads otherwise.
ns.GROUPS = {
    { key = "secondary", category = 9,
      lines = { [129] = true, [185] = true, [356] = true, [762] = true } },
    { key = "weapons", category = 6,
      lines = { [43] = true, [44] = true, [45] = true, [46] = true, [54] = true, [55] = true, [95] = true,
                [136] = true, [160] = true, [162] = true, [172] = true, [173] = true, [176] = true,
                [226] = true, [228] = true, [229] = true, [473] = true } },
    { key = "armor", category = 8,
      lines = { [293] = true, [413] = true, [414] = true, [415] = true, [433] = true } },
}
ns.GROUP = {}
for _, g in ipairs(ns.GROUPS) do ns.GROUP[g.key] = g end

ns.MAX_TRAINERS = 3

local function spellName(id)
    if C_Spell and type(C_Spell.GetSpellName) == "function" then
        local name = C_Spell.GetSpellName(id)
        if name then return name end
    end
    if type(GetSpellInfo) == "function" then return (GetSpellInfo(id)) end
end

-- Forever's C_SpellBook.IsSpellKnown says no for weapon skills; IsPlayerSpell answers for them.
local function knowsSpell(id)
    if type(IsPlayerSpell) == "function" then
        local ok, known = pcall(IsPlayerSpell, id)
        if ok and known then return true end
    end
    if C_SpellBook and type(C_SpellBook.IsSpellKnown) == "function" and Enum and Enum.SpellBookSpellBank then
        local ok, known = pcall(C_SpellBook.IsSpellKnown, id, Enum.SpellBookSpellBank.Player)
        if ok and known then return true end
    end
    return false
end

-- Also answers for a line under a collapsed header, which GetSkillLineInfo leaves out.
local function hasLine(id)
    local S = C_SkillInfo
    if not (S and type(S.GetSkillLineInfoByID) == "function") then return false end
    local ok, info = pcall(S.GetSkillLineInfoByID, id)
    if not ok or type(info) ~= "table" or info.isHeader then return false end
    return (tonumber(plain(info.rank)) or 0) > 0 or (tonumber(plain(info.maxRank)) or 0) > 0
end

function ns.Money(copper)
    if C_CurrencyInfo and type(C_CurrencyInfo.GetCoinTextureString) == "function" then
        return C_CurrencyInfo.GetCoinTextureString(copper)
    end
    if type(GetCoinTextureString) == "function" then return GetCoinTextureString(copper) end
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    return (g > 0 and g .. "g " or "") .. (s > 0 and s .. "s " or "") .. (c > 0 and c .. "c" or "")
end

function ns.MapName(map, fallback)
    local info = C_Map and type(C_Map.GetMapInfo) == "function" and C_Map.GetMapInfo(map)
    return info and info.name or fallback or tostring(map)
end

function ns.Player()
    local className, class = UnitClass("player")
    local _, race = UnitRace("player")
    local level = UnitLevel("player") or 1
    if ns.levelUp and ns.levelUp > level then level = ns.levelUp end
    return { class = class, className = className or "", race = race, level = level,
             faction = UnitFactionGroup("player") }
end

local function safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a = pcall(fn, ...)
    if ok then return a end
end

-- QuestieDB says who the trainers are and where they stand. Without it, or with a release that
-- doesn't serve our contract, the addon still lists what is missing, only not where to go.
local CONTRACT = 6
local qdb
local function questie()
    if qdb ~= nil then return qdb or nil end
    local get = rawget(_G, "GetLibQuestieDB")
    if type(get) ~= "function" then return nil end
    local lib = safe(get, CONTRACT, ADDON)
    qdb = type(lib) == "table" and type(lib.Npc) == "table" and lib or false
    return qdb or nil
end

local function tableOf(v)
    if type(v) == "table" then return v end
    if type(v) == "string" and type(loadstring) == "function" then
        local fn = loadstring(v)
        local t = fn and safe(fn)
        if type(t) == "table" then return t end
    end
end

-- QuestieDB places NPCs by AreaID; the map pins and names want the uiMapID.
local areaMaps
local function mapOfArea(lib, area)
    if areaMaps == nil then
        areaMaps = {}
        local zones = type(lib.Support) == "table" and safe(lib.Support.Get, "ZoneDB")
        local private = type(zones) == "table" and zones.private
        if type(private) == "table" then
            for k, v in pairs(tableOf(private.areaIdToUiMapId) or {}) do areaMaps[k] = v end
            for k, v in pairs(tableOf(private.areaIdToUiMapIdOverride) or {}) do areaMaps[k] = v end
        end
    end
    local map = tonumber(areaMaps[area])
    return map and map > 0 and map or nil
end

-- An NPC as QuestieDB knows it: its name in the client's language, the sides it serves ("A",
-- "H" or "AH") and the spots it stands at; nil for one it doesn't know.
local npcs = {}
local function npc(id)
    local hit = npcs[id]
    if hit ~= nil then return hit or nil end
    local lib = questie()
    if not lib then return nil end
    local N = lib.Npc
    local got = false
    if safe(N.Exists, id) then
        local spots = {}
        for area, coords in pairs(safe(N.spawns, id) or {}) do
            local map = mapOfArea(lib, area)
            if map and type(coords) == "table" then
                for _, c in ipairs(coords) do
                    local x, y = type(c) == "table" and tonumber(c[1]), type(c) == "table" and tonumber(c[2])
                    if x and y and x >= 0 and y >= 0 then spots[#spots + 1] = { map = map, x = x, y = y } end
                end
            end
        end
        local name = safe(N.name, id)
        local sides = safe(N.friendlyToFaction, id)
        got = { name = type(name) == "string" and name ~= "" and name or tostring(id),
                sides = type(sides) == "string" and sides or "", spots = spots }
    end
    npcs[id] = got
    return got or nil
end

local function sided(p) return p.faction == "Alliance" or p.faction == "Horde" end

-- Whether an NPC serves the player: one of their side, or of either side for a player of neither.
local function serves(n, p)
    if not sided(p) then return n.sides ~= "" end
    return string.find(n.sides, p.faction == "Alliance" and "A" or "H", 1, true) ~= nil
end

-- The faction to name beside an NPC for a player of neither side.
local function sideName(n, p)
    if sided(p) or n.sides == "AH" then return nil end
    return n.sides == "A" and L.ALLIANCE or n.sides == "H" and L.HORDE or nil
end

local worldCache = {}
local function worldPos(map, x, y)
    local key = map .. ":" .. x .. ":" .. y
    local hit = worldCache[key]
    if hit ~= nil then return hit or nil end
    local got = false
    if C_Map and type(C_Map.GetWorldPosFromMapPos) == "function" and type(CreateVector2D) == "function" then
        local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
        if ok and plain(cont) and type(pos) == "table" and pos.GetXY then
            local wx, wy = pos:GetXY()
            if plain(wx) and plain(wy) then got = { cont = cont, x = wx, y = wy } end
        end
    end
    worldCache[key] = got
    return got or nil
end

local function playerPos()
    if not (C_Map and type(C_Map.GetBestMapForUnit) == "function" and type(C_Map.GetPlayerMapPosition) == "function") then
        return nil
    end
    local okMap, map = pcall(C_Map.GetBestMapForUnit, "player")
    map = okMap and plain(map)
    if not map then return nil end
    local okPos, pos = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if not (okPos and type(pos) == "table" and pos.GetXY) then return nil end
    local x, y = pos:GetXY()
    x, y = plain(x), plain(y)
    if not (x and y) then return nil end
    if not (C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local ok, cont, wp = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x, y))
    if ok and plain(cont) and type(wp) == "table" and wp.GetXY then
        local wx, wy = wp:GetXY()
        if plain(wx) and plain(wy) then return { cont = cont, x = wx, y = wy } end
    end
end

-- On the player's continent by distance; elsewhere, or with no position, after those.
local function farness(here, spot)
    local w = worldPos(spot.map, spot.x / 100, spot.y / 100)
    if here and w and w.cont == here.cont then
        local dx, dy = w.x - here.x, w.y - here.y
        return math.sqrt(dx * dx + dy * dy)
    end
    return math.huge
end

-- The NPCs, as places nearest first: each at the spot of theirs nearest the player.
local function placesOf(ids, p, tag)
    local here = playerPos()
    local out = {}
    for _, id in ipairs(ids) do
        local n = npc(id)
        if n and serves(n, p) then
            local best, far
            for _, spot in ipairs(n.spots) do
                local d = farness(here, spot)
                if not best or d < far then best, far = spot, d end
            end
            if best then
                out[#out + 1] = { name = n.name, map = best.map, x = best.x, y = best.y,
                                  side = sideName(n, p), tag = tag, far = far }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.far ~= b.far then return a.far < b.far end
        return a.name < b.name
    end)
    for _, pl in ipairs(out) do pl.far = nil end
    return out
end

-- The NPCs QuestieDB marks as trainers of each secondary skill, found by their titles once.
-- It reads every NPC, so it reads the stored rows (GetRaw) rather than fill QuestieDB's cache.
local trainerIds
local function secondaryTrainers(lib, line)
    if not trainerIds then
        trainerIds = {}
        local N = lib.Npc
        local flag = type(lib.Enum) == "table" and type(lib.Enum.npcFlags) == "table" and lib.Enum.npcFlags.TRAINER
        local ids = safe(N.GetAllIds)
        if type(flag) == "number" and flag > 0 and type(ids) == "table" then
            for _, id in ipairs(ids) do
                local flags = safe(N.GetRaw, id, "npcFlags")
                if type(flags) == "number" and math.floor(flags / flag) % 2 == 1 then
                    local title = safe(N.GetRaw, id, "subName")
                    if type(title) == "string" then
                        for _, def in ipairs(ns.SECONDARY) do
                            for _, word in ipairs(def.titles) do
                                if string.find(title, word, 1, true) then
                                    local list = trainerIds[def.line] or {}
                                    trainerIds[def.line] = list
                                    list[#list + 1] = id
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return trainerIds[line] or {}
end

-- A check for whether the player has a skill: by its line, its spell(s), or its name on the page.
function ns.KnownCheck()
    local ids, names = {}, {}
    local S = C_SkillInfo
    if S and type(S.GetNumSkillLines) == "function" and type(S.GetSkillLineInfo) == "function" then
        for i = 1, S.GetNumSkillLines() or 0 do
            local ok, info = pcall(S.GetSkillLineInfo, i)
            if ok and type(info) == "table" and not info.isHeader then
                local id, name = plain(info.skillID), plain(info.name)
                if id then ids[id] = true end
                if name then names[name] = true end
            end
        end
    end
    return function(def)
        if def.line and (ids[def.line] or hasLine(def.line)) then return true end
        for _, spell in ipairs(def.spells or { def.spell }) do
            if knowsSpell(spell) then return true end
            local name = spellName(spell)
            if name and names[name] then return true end
        end
        return false
    end
end

-- kind: "master" (weapon masters), "class" (the class trainer), "trainer" (that skill's
-- trainers) or "riding". level is nil where anyone can learn it.
local function entry(def, group, kind, name, level, cost)
    return { key = def.key, group = group, kind = kind, name = name, level = level, cost = cost, def = def }
end

-- The entries a group is missing, in their listed order.
function ns.Missing(group, p, known)
    p = p or ns.Player()
    known = known or ns.KnownCheck()
    local out = {}
    if not p.class then return out end
    if group == "weapons" then
        for _, w in ipairs(ns.WEAPONS) do
            if w.classes[p.class] and not known(w) then
                out[#out + 1] = entry(w, group, "master", spellName(w.spell) or w.key,
                    w.level or ns.WEAPON_LEVEL, w.cost or ns.WEAPON_COST)
            end
        end
        local dw = ns.DUAL_WIELD
        local train = dw.train[p.class]
        if train and not known(dw) then
            out[#out + 1] = entry(dw, group, "class", spellName(dw.spell) or dw.key, train[1], train[2])
        end
    elseif group == "armor" then
        for _, a in ipairs(ns.ARMOR) do
            local train = a.train[p.class]
            if train and not known(a) then
                out[#out + 1] = entry(a, group, "class", spellName(a.spell) or a.key, train[1], train[2])
            end
        end
    elseif group == "secondary" then
        for _, def in ipairs(ns.SECONDARY) do
            if not known(def) then out[#out + 1] = entry(def, group, "trainer", spellName(def.spell) or def.key) end
        end
        local R = ns.RIDING
        if not known(R) then out[#out + 1] = entry(R, group, "riding", L.RIDING, R.level, R.cost) end
    end
    return out
end

-- "ready" (can learn now), "level" (too low) or "open" (no level to reach), with a short
-- word for the list and a sentence for the detail pane.
function ns.Status(e, p)
    p = p or ns.Player()
    if not e.level then return "open", L.NOT_LEARNED_SHORT, L.NOT_LEARNED end
    if p.level >= e.level then return "ready", L.CAN_LEARN, L.READY end
    return "level", string.format(L.LEVEL_N, e.level), string.format(L.NEED_LEVEL, e.level, p.level)
end

-- Who teaches an entry: a heading, its cost, the places to go and notes to show under them.
function ns.Teachers(e, p)
    p = p or ns.Player()
    local t = { cost = e.cost, places = {}, notes = {} }
    local function note(text) t.notes[#t.notes + 1] = text end
    local lib = questie()
    if e.kind == "master" then
        t.heading = L.WEAPON_MASTERS
        if lib then
            local ids = {}
            for _, m in ipairs(ns.MASTERS) do
                if m.teaches[e.key] then ids[#ids + 1] = m.npc end
            end
            t.places = placesOf(ids, p)
            if #t.places == 0 then note(L.NO_MASTER) end
        else
            note(L.NEED_QUESTIEDB)
        end
        note(L.PRICE_NOTE)
    elseif e.kind == "class" then
        t.heading = string.format(L.CLASS_TRAINERS, p.className)
        note(L.CLASS_TRAINER_WHERE)
        note(L.PRICE_NOTE)
    elseif e.kind == "trainer" then
        if lib then
            local all = placesOf(secondaryTrainers(lib, e.def.line), p)
            t.heading = string.format(L.NEAREST_TRAINERS, e.name)
            t.total = #all
            for i = 1, math.min(ns.MAX_TRAINERS, #all) do t.places[i] = all[i] end
            if #all == 0 then note(L.NO_TRAINER) end
            if #all > ns.MAX_TRAINERS then note(string.format(L.MORE_TRAINERS, #all)) end
        else
            t.heading = string.format(L.SKILL_TRAINERS, e.name)
            note(L.TRAINERS_NEED_QUESTIEDB)
        end
    elseif e.kind == "riding" then
        t.heading = L.RIDING_TRAINERS
        if lib then
            local own = ns.RIDING_TRAINERS[p.race or ""]
            t.places = own and placesOf({ own }, p, L.YOUR_RACE) or {}
            if #t.places == 0 then
                local ids = {}
                for _, race in ipairs(ns.RIDING_ORDER) do ids[#ids + 1] = ns.RIDING_TRAINERS[race] end
                t.places = placesOf(ids, p)
            end
        else
            note(L.NEED_QUESTIEDB)
        end
        if ns.CLASS_MOUNT[p.class or ""] then note(L.CLASS_MOUNT) end
        note(L.PRICE_NOTE)
    end
    return t
end

function ns.Mark(pl)
    local map, x, y = pl.map, pl.x / 100, pl.y / 100
    local placed = false
    local TomTom = rawget(_G, "TomTom")
    if type(TomTom) == "table" and type(TomTom.AddWaypoint) == "function" then
        placed = pcall(TomTom.AddWaypoint, TomTom, map, x, y, { title = pl.name, from = L.NAME })
    end
    if not placed and C_Map and type(C_Map.SetUserWaypoint) == "function"
        and UiMapPoint and type(UiMapPoint.CreateFromCoordinates) == "function"
        and not (type(C_Map.CanSetUserWaypointOnMap) == "function" and C_Map.CanSetUserWaypointOnMap(map) == false) then
        placed = pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(map, x, y))
        if placed and C_SuperTrack and type(C_SuperTrack.SetSuperTrackedUserWaypoint) == "function" then
            pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
        end
    end
    if placed then
        ns.Say(string.format(L.MARKED, pl.name, ns.MapName(pl.map), pl.x, pl.y))
    else
        ns.Say(L.MARK_FAILED)
    end
    return placed
end

local function metadata(field)
    local get = C_AddOns and C_AddOns.GetAddOnMetadata or rawget(_G, "GetAddOnMetadata")
    return type(get) == "function" and get(ADDON, field) or nil
end

YoMissingSkills = {
    version = metadata("Version"),
    GROUPS = ns.GROUPS,
    L = L,
    GetMissing = function(group) return ns.Missing(group) end,
    GetStatus = function(e) return ns.Status(e) end,
    GetTeachers = function(e) return ns.Teachers(e) end,
    MapName = ns.MapName,
    Money = ns.Money,
    Mark = ns.Mark,
}
