-- Runs YoMissingSkills against a stand-in for the game: the Skills page, its detail pane,
-- the skill and spell APIs and Polestar's Codex. Usage, from the repository root:
--   luajit tests/run.lua
local ROOT = ((arg and arg[0]) or ""):match("^(.*)[/\\]tests[/\\][^/\\]*$") or "."
local ADDON = "YoMissingSkills"
local FILES = { "Locales.lua", "Data.lua", "Core.lua", "SkillsFrame.lua" }

local failures, passes = 0, 0
local current = ""
local function check(cond, what)
    if cond then
        passes = passes + 1
    else
        failures = failures + 1
        print("FAIL [" .. current .. "] " .. what)
    end
end
local function eq(got, want, what)
    check(got == want, what .. ": got " .. tostring(got) .. ", want " .. tostring(want))
end

local function copy(t)
    local o = {}
    for k, v in pairs(t) do o[k] = v end
    return o
end

local function readFile(path)
    local f = assert(io.open(path, "rb"))
    local s = f:read("*a")
    f:close()
    return s
end

-- Frames

local Frame = {}
Frame.__index = Frame

local created
local function newFrame(kind, parent)
    local f = setmetatable({ kind = kind, parent = parent, scripts = {}, hooks = {}, shown = true,
                             level = (parent and parent.level or 0) + 1, alpha = 1, events = {} }, Frame)
    created[#created + 1] = f
    return f
end
function Frame:RegisterEvent(e) self.events[e] = true end
function Frame:UnregisterEvent(e) self.events[e] = nil end
function Frame:SetScript(name, fn) self.scripts[name] = fn end
function Frame:GetScript(name) return self.scripts[name] end
function Frame:HookScript(name, fn)
    self.hooks[name] = self.hooks[name] or {}
    table.insert(self.hooks[name], fn)
end
function Frame:Fire(name, ...)
    if self.scripts[name] then self.scripts[name](self, ...) end
    for _, fn in ipairs(self.hooks[name] or {}) do fn(self, ...) end
end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:SetShown(v) self.shown = v and true or false end
function Frame:IsShown() return self.shown end
function Frame:SetPoint(...) self.point = { ... } end
function Frame:ClearAllPoints() self.point = nil end
function Frame:SetAllPoints() end
function Frame:SetFrameLevel(l) self.level = l end
function Frame:GetFrameLevel() return self.level end
function Frame:SetAlpha(a) self.alpha = a end
function Frame:GetAlpha() return self.alpha end
function Frame:SetHeight(h) self.height = h end
function Frame:CreateTexture()
    return { SetAllPoints = function() end, SetColorTexture = function() end }
end

local function fontString()
    local fs = { text = "", color = { 1, 1, 1 } }
    function fs:SetText(t) self.text = t end
    function fs:GetText() return self.text end
    function fs:SetTextColor(r, g, b) self.color = { r, g, b } end
    return fs
end

local function isGray(fs) return fs.color[1] < 0.6 and fs.color[1] == fs.color[2] end
local function isWhite(fs) return fs.color[1] == 1 and fs.color[2] == 1 and fs.color[3] == 1 end

-- A stand-in world

local SPELLS = {
    [196] = "One-Handed Axes", [197] = "Two-Handed Axes", [198] = "One-Handed Maces",
    [199] = "Two-Handed Maces", [201] = "One-Handed Swords", [202] = "Two-Handed Swords",
    [1180] = "Daggers", [15590] = "Fist Weapons", [227] = "Staves", [200] = "Polearms", [264] = "Bows",
    [266] = "Guns", [5011] = "Crossbows", [2567] = "Thrown", [674] = "Dual Wield", [8737] = "Mail",
    [750] = "Plate Mail", [3273] = "First Aid", [2550] = "Cooking", [7620] = "Fishing",
}

local MAPS = {
    [1429] = { "Elwynn Forest", 1, 0, 0 }, [1453] = { "Stormwind City", 1, 100, 100 },
    [1455] = { "Ironforge", 1, 500, -300 }, [1426] = { "Dun Morogh", 1, 500, -300 },
    [1434] = { "Stranglethorn Vale", 1, 0, 800 }, [1420] = { "Tirisfal Glades", 1, 0, -900 },
    [1458] = { "Undercity", 1, 0, -900 }, [1438] = { "Teldrassil", 2, 0, 0 },
    [1457] = { "Darnassus", 2, 0, 0 }, [1454] = { "Orgrimmar", 2, 900, 0 },
    [1456] = { "Thunder Bluff", 2, 500, 300 }, [1411] = { "Durotar", 2, 900, 100 },
    [1412] = { "Mulgore", 2, 500, 300 }, [2521] = { "Skyborne Isle", 3, 0, 0 },
}

local function header(cat, name)
    return { skillID = cat, name = name, isHeader = true, isCollapsed = false, rank = 0, maxRank = 0,
             modifier = 0, parentSkillLineID = 0, skillLineCategoryID = 0, description = "" }
end
local function skill(id, name, cat)
    return { skillID = id, name = name, isHeader = false, isCollapsed = false, rank = 5, maxRank = 60,
             modifier = 0, parentSkillLineID = 0, skillLineCategoryID = cat, description = name .. " skill" }
end

local function skillAPI(lines)
    local S = { selected = 0, lines = lines }
    local function visible()
        local out, hidden = {}, false
        for _, l in ipairs(S.lines) do
            if l.isHeader then
                hidden = l.isCollapsed
                out[#out + 1] = l
            elseif not hidden then
                out[#out + 1] = l
            end
        end
        return out
    end
    function S.GetNumSkillLines() return #visible() end
    function S.GetSkillLineInfo(i)
        local l = visible()[i]
        return l and copy(l)
    end
    function S.GetSkillLineInfoByID(id)
        for _, l in ipairs(S.lines) do
            if l.skillID == id and not l.isHeader then return copy(l) end
        end
    end
    function S.GetSelectedSkill() return S.selected end
    function S.SetSelectedSkill(i) S.selected = i end
    function S.CollapseSkillHeader(i) visible()[i].isCollapsed = true end
    function S.ExpandSkillHeader(i) visible()[i].isCollapsed = false end
    return S
end

local CODEX_NPCS = {
    [1001] = { name = "Near Medic", faction = "A", spawns = { { map = 1429, x = 40, y = 60 } } },
    [1002] = { name = "Horde Medic", faction = "H", spawns = { { map = 1454, x = 50, y = 50 } } },
    [1003] = { name = "Neutral Medic", spawns = { { map = 1434, x = 30, y = 40 } } },
    [1004] = { name = "City Medic", faction = "A", spawns = { { map = 1453, x = 50, y = 50 } } },
    [1005] = { name = "Far Medic", faction = "A", spawns = { { map = 1438, x = 50, y = 50 } } },
    [1006] = { name = "Shared Medic", faction = "AH", spawns = { { map = 1426, x = 50, y = 50 } } },
}

local function polestar()
    local C = { loaded = false }
    function C.IsLoaded() return C.loaded end
    function C.Load() C.loaded = true; return true end
    function C.WithRole(role)
        if role == "trainer:129" or role == "trainer:185" or role == "trainer:356" then
            return { 1001, 1002, 1003, 1004, 1005, 1006 }
        end
        return {}
    end
    function C.Npc(id) return CODEX_NPCS[id] end
    function C.Name(_, id) return "Codex-" .. id end
    return { Codex = C }
end

-- The game's Skills page, as Camelot/SkillsFrame.lua builds it

local function buildGame(env, opts)
    local S = env.C_SkillInfo
    local registry = { callbacks = {} }
    env.EventRegistry = registry
    function registry:TriggerEvent(name)
        for _, fn in ipairs(self.callbacks[name] or {}) do fn() end
    end
    function registry:Register(name, fn)
        self.callbacks[name] = self.callbacks[name] or {}
        table.insert(self.callbacks[name], fn)
    end

    local character = newFrame("Frame")
    character.collapsed = opts.paneCollapsed or false
    function character:IsRightPaneCollapsed() return self.collapsed end
    env.CharacterFrame = character

    local frame = newFrame("Frame")
    frame.shown = false
    env.SkillsFrame = frame

    local pane = newFrame("Frame", frame)
    frame.SkillDetailFrame = pane
    pane.RankBar = newFrame("StatusBar", pane)
    pane.rows = {}
    function character:SetRightPaneCollapsed(c)
        self.collapsed = c
        pane:SetShown(not c)
        if not c then pane:Refresh() end
    end
    pane.shown = not character.collapsed
    function pane:SetPaneTitle(t, sub) self.title, self.subtitle = t, sub end
    function pane:SetPaneTitleColor(tc, sc) self.titleColor, self.subtitleColor = tc, sc end
    function pane:SetDescription(d) self.description = d end
    function pane:ResetRows() self.rows = {} end
    local function row(kind, a, b)
        local r = newFrame("Frame", pane)
        r.rowKind, r.a, r.b = kind, a, b
        table.insert(pane.rows, r)
        return r
    end
    function pane:AddRow(label, value) return row("row", label, value) end
    function pane:AddWrappedRow(text) return row("wrapped", text) end
    function pane:AddCategory(text) return row("category", text) end
    function pane:AddSpacer() return row("spacer") end
    function pane:LayoutRows() end
    function pane:SetEmpty(text)
        self.rows = {}
        self.title, self.subtitle, self.description = nil, nil, nil
        self.empty = text
    end
    function pane:ClearEmpty() self.empty = nil end
    function pane:Refresh()
        local sel = S.GetSelectedSkill()
        local info = sel > 0 and S.GetSkillLineInfo(sel)
        if not info or info.isHeader then
            self:SetEmpty("PROMPT")
            self.RankBar:Hide()
            return
        end
        self:ClearEmpty()
        self.RankBar:Show()
        self:SetPaneTitle(info.name, nil)
        self:SetDescription(info.description)
        self:ResetRows()
        self:LayoutRows()
    end

    local box = { frames = {}, callbacks = {} }
    frame.ScrollBox = box
    function box:RegisterCallback(event, fn, owner)
        table.insert(self.callbacks, function(...) fn(owner, ...) end)
    end
    function box:GetDataProvider() return self.dp end

    local function entryFrame(i)
        local f = newFrame("Button", frame)
        f.slot = i
        f.Content = { Name = fontString(), BackgroundHighlight = newFrame("Frame") }
        local bar = newFrame("StatusBar")
        bar.Text = fontString()
        function bar:SetFillPercent(p) self.fill = p end
        function bar:UpdateBarProgressText(t) self.barProgressText = t end
        function bar:TryShowBarProgressText() self.Text:SetText(self.barProgressText) end
        f.Content.SkillsBar = bar
        function f:IsSelected() return S.GetSelectedSkill() == self.skillIndex end
        function f:RefreshHighlightVisuals()
            self.Content.BackgroundHighlight:SetAlpha(self:IsSelected() and 0.2 or 0)
        end
        f:SetScript("OnClick", function(self)
            S.SetSelectedSkill(self.skillIndex or 0)
            if self:IsSelected() and character:IsRightPaneCollapsed() then
                character:SetRightPaneCollapsed(false)
            end
            registry:TriggerEvent("SkillsFrame.NewSkillLineSelected")
        end)
        return f
    end

    function box:SetDataProvider(dp)
        self.dp = dp
        self.shownFrames = {}
        for i, d in ipairs(dp:GetCollection()) do
            local isTop = d.isHeader and not d.isChild
            local key = (isTop and "head" or "entry") .. i
            local f = self.frames[key]
            if not f then
                f = isTop and newFrame("Button", frame) or entryFrame(i)
                self.frames[key] = f
            end
            f.elementData = d
            f.skillIndex = d.skillIndex
            if f.Content then
                f.Content.Name:SetText(d.name or "")
                f.Content.SkillsBar:UpdateBarProgressText(d.rank .. " / " .. d.maxRank)
                f.Content.SkillsBar:TryShowBarProgressText()
                f:RefreshHighlightVisuals()
            end
            self.shownFrames[i] = f
            for _, cb in ipairs(self.callbacks) do cb(f, d) end
        end
    end

    registry:Register("SkillsFrame.NewSkillLineSelected", function()
        for _, f in ipairs(box.shownFrames or {}) do
            if f.RefreshHighlightVisuals then f:RefreshHighlightVisuals() end
        end
        pane:Refresh()
    end)

    function frame:Update()
        local list = {}
        for i = 1, S.GetNumSkillLines() do
            local info = S.GetSkillLineInfo(i)
            local hidden = (info.isHeader and info.skillID == 7) or (not info.isHeader and info.skillLineCategoryID == 7)
            if info.parentSkillLineID == 0 and not hidden then
                info.skillIndex = i
                list[#list + 1] = info
            end
        end
        self.ScrollBox:SetDataProvider(env.CreateDataProvider(list))
        self.SkillDetailFrame:Refresh()
    end
    function frame:Open()
        self.shown = true
        local sel = S.GetSelectedSkill()
        local info = sel > 0 and S.GetSkillLineInfo(sel)
        if not info or info.isHeader then
            for i = 1, S.GetNumSkillLines() do
                local l = S.GetSkillLineInfo(i)
                if not l.isHeader and l.skillLineCategoryID ~= 7 then S.SetSelectedSkill(i) break end
            end
        end
        self:Update()
    end
end

local function newEnv(opts)
    created = {}
    local env = setmetatable({}, { __index = _G })
    env._G = env
    env.chat = {}
    env.waypoints = {}
    env.GetLocale = function() return opts.locale end
    env.UnitClass = function() return opts.className, opts.class end
    env.UnitRace = function() return opts.race, opts.race end
    env.UnitLevel = function() return opts.level end
    env.UnitFactionGroup = function() return opts.faction end
    env.InCombatLockdown = function() return false end
    env.IsPlayerSpell = function(id) return opts.spells[id] or false end
    env.C_Spell = { GetSpellName = function(id) return SPELLS[id] end }
    env.C_SkillInfo = skillAPI(opts.lines)
    env.C_CurrencyInfo = { GetCoinTextureString = function(c) return "<" .. c .. "c>" end }
    env.C_AddOns = { GetAddOnMetadata = function(_, field)
        return readFile(ROOT .. "/" .. ADDON .. ".toc"):match("## " .. field .. ": ([^\r\n]+)")
    end }
    env.CreateVector2D = function(x, y) return { GetXY = function() return x, y end } end
    env.C_Map = {
        GetMapInfo = function(map) return MAPS[map] and { name = MAPS[map][1] } end,
        GetBestMapForUnit = function() return opts.map or 1429 end,
        GetPlayerMapPosition = function() return env.CreateVector2D(0.42, 0.65) end,
        GetWorldPosFromMapPos = function(map, v)
            local m = MAPS[map]
            if not m then return nil end
            local x, y = v:GetXY()
            return m[2], env.CreateVector2D(m[3] + x * 100, m[4] + y * 100)
        end,
        CanSetUserWaypointOnMap = function() return true end,
        SetUserWaypoint = function(point) table.insert(env.waypoints, point) end,
    }
    env.UiMapPoint = { CreateFromCoordinates = function(map, x, y) return { map = map, x = x, y = y } end }
    env.C_SuperTrack = { SetSuperTrackedUserWaypoint = function() end }
    env.DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) table.insert(env.chat, msg) end }
    env.GameTooltip = { SetOwner = function() end, SetText = function() end, AddLine = function() end,
                        Show = function() end, Hide = function() end }
    env.CreateFrame = function(kind, _, parent) return newFrame(kind, parent) end
    env.hooksecurefunc = function(t, name, fn)
        local original = t[name]
        t[name] = function(...)
            local a, b, c = original(...)
            fn(...)
            return a, b, c
        end
    end
    env.CreateDataProvider = function(list)
        return { GetCollection = function() return list end }
    end
    env.ScrollBoxConstants = { RetainScrollPosition = true }
    env.ScrollUtil = { AddInitializedFrameCallback = function(box, cb, owner)
        box:RegisterCallback("OnInitializedFrame", cb, owner)
    end }
    if opts.polestar then env.Polestar = polestar() end
    buildGame(env, opts)

    local ns = {}
    for _, file in ipairs(FILES) do
        local chunk = assert(loadfile(ROOT .. "/" .. file))
        setfenv(chunk, env)
        chunk(ADDON, ns)
    end
    local events = {}
    for _, f in ipairs(created) do
        if f.events.ADDON_LOADED then events = f end
    end
    env.fire = function(event, ...) events:Fire("OnEvent", event, ...) end
    env.fire("ADDON_LOADED", ADDON)
    env.fire("PLAYER_LOGIN")
    return env, ns
end

-- Reading the page

local function rows(env)
    local out = {}
    for _, d in ipairs(env.SkillsFrame.ScrollBox.dp:GetCollection()) do out[#out + 1] = d end
    return out
end

local function indexOf(list, pred)
    for i, d in ipairs(list) do
        if pred(d) then return i end
    end
end

local function ourKeys(list, from, to)
    local out = {}
    for i = from, to do
        local d = list[i]
        if d and d.yoMissing then out[#out + 1] = d.yoMissing.key end
    end
    return table.concat(out, ",")
end

local function frameFor(env, pred)
    for _, f in ipairs(env.SkillsFrame.ScrollBox.shownFrames) do
        if pred(f.elementData) then return f end
    end
end

local function headerAt(cat) return function(d) return d.isHeader and d.skillID == cat end end
local function ours(key) return function(d) return d.yoMissing and d.yoMissing.key == key end end

local function paneText(env)
    local out = {}
    for _, r in ipairs(env.SkillsFrame.SkillDetailFrame.rows) do
        if r.a then out[#out + 1] = r.a .. (r.b and (" = " .. r.b) or "") end
    end
    return table.concat(out, "\n")
end

local function overlays(env)
    local out = {}
    for _, f in ipairs(created) do
        if f.parent == env.SkillsFrame.SkillDetailFrame and f.kind == "Button" and f.shown then
            out[#out + 1] = f
        end
    end
    return out
end

local function has(text, part) return text and text:find(part, 1, true) ~= nil end

-- Tests

current = "locales"
do
    local env, ns = newEnv({ locale = "enUS", lines = {}, spells = {}, class = "WARRIOR", className = "Warrior",
                             race = "Human", level = 1, faction = "Alliance" })
    local function specs(s)
        local out = {}
        for spec in s:gmatch("%%[%d%.]*[a-z]") do out[#out + 1] = spec end
        return table.concat(out, " ")
    end
    local toc = readFile(ROOT .. "/" .. ADDON .. ".toc")
    for code, words in pairs(ns.LOCALES) do
        for key, text in pairs(ns.enUS) do
            local own = rawget(words, key)
            if key ~= "NAME" then check(own ~= nil, code .. " translates " .. key) end
            if own then eq(specs(own), specs(text), code .. " " .. key .. " placeholders") end
        end
        for key in pairs(words) do check(ns.enUS[key] ~= nil, code .. " has no stray key " .. key) end
        check(has(toc, "## Notes-" .. code .. ":"), "toc has Notes-" .. code)
    end
    eq(env.YoMissingSkills.version, "0.3.0", "API version from the toc")
end

current = "zhTW human warrior"
do
    local env, ns = newEnv({
        locale = "zhTW", class = "WARRIOR", className = "戰士", race = "Human", level = 12,
        faction = "Alliance", polestar = true, spells = { [201] = true, [198] = true },
        lines = {
            header(6, "武器技能"), skill(43, "劍", 6), skill(54, "錘", 6), skill(162, "徒手", 6), skill(95, "防禦", 6),
            header(8, "護甲熟練"), skill(415, "布甲", 8), skill(414, "皮甲", 8), skill(413, "鎖甲", 8), skill(433, "盾牌", 8),
            header(10, "語言"), skill(98, "通用語", 10),
        },
    })
    local S = env.SkillsFrame
    S:Open()
    local list = rows(env)
    local head = indexOf(list, function(d) return d.yoMissingHead == "secondary" end)
    local weapons, armor, lang = indexOf(list, headerAt(6)), indexOf(list, headerAt(8)), indexOf(list, headerAt(10))
    check(head and head < weapons, "secondary header of ours sits before Weapon Skills")
    eq(ourKeys(list, head, weapons), "firstaid,cooking,fishing,riding", "secondary rows")
    eq(ourKeys(list, weapons, armor),
        "axe1,axe2,mace2,sword2,dagger,fist,staff,polearm,bow,gun,crossbow,thrown,dualwield", "weapon rows")
    eq(ourKeys(list, armor, lang), "plate", "armor rows")
    eq(ourKeys(list, lang, #list), "", "nothing among languages")

    local axe = frameFor(env, ours("axe1"))
    check(isGray(axe.Content.Name), "our row's name is grey")
    eq(axe.Content.SkillsBar.Text.text, "可學習", "a level 1 weapon reads learnable")
    eq(frameFor(env, ours("polearm")).Content.SkillsBar.Text.text, "等級 20", "polearms need level 20")
    eq(frameFor(env, ours("riding")).Content.SkillsBar.Text.text, "等級 40", "riding needs level 40")
    eq(frameFor(env, ours("fishing")).Content.SkillsBar.Text.text, "未學會", "fishing has no level")
    check(not frameFor(env, function(d) return d.yoMissingHead end).Content.SkillsBar:IsShown(),
        "our header row hides its bar")

    local realSelection = env.C_SkillInfo.selected
    check(realSelection > 0, "the page opened on a real skill")
    axe:Fire("OnClick")
    local pane = S.SkillDetailFrame
    eq(pane.title, "One-Handed Axes", "pane title")
    eq(pane.subtitle, "可學習", "pane subtitle")
    eq(pane.description, "尚未學會，現在就能學。", "pane sentence")
    check(not pane.RankBar:IsShown(), "rank bar hidden for ours")
    local text = paneText(env)
    check(has(text, "武器大師"), "masters heading")
    check(has(text, "學費 = <1000c>"), "cost row")
    check(has(text, "布里維夫·石拳"), "Buliwyf in zhTW")
    check(not has(text, "哈納什"), "no Horde master for an Alliance player")
    eq(axe.Content.BackgroundHighlight:GetAlpha(), 0.2, "picked row stays highlighted")
    local marks = overlays(env)
    eq(#marks, 1, "one clickable trainer")
    marks[1]:Fire("OnClick")
    local wp = env.waypoints[1]
    check(wp and wp.map == 1455 and math.abs(wp.x - 0.612) < 1e-9, "waypoint on Buliwyf in Ironforge")
    check(has(env.chat[#env.chat], "已在地圖標記 布里維夫·石拳"), "chat says what was marked")

    frameFor(env, ours("firstaid")):Fire("OnClick")
    text = paneText(env)
    check(has(text, "最近的First Aid訓練師"), "nearest trainers heading")
    local order = {}
    for _, r in ipairs(pane.rows) do
        if r.rowKind == "wrapped" and r.a:find("Medic") then order[#order + 1] = r.a:match("^(%a+ Medic)") end
    end
    eq(table.concat(order, ","), "Near Medic,City Medic,Shared Medic", "nearest three, Horde left out")
    check(has(text, "依距離排序，共 5 位。"), "says how many trainers there are")
    eq(#overlays(env), 3, "three clickable trainers")

    frameFor(env, ours("riding")):Fire("OnClick")
    text = paneText(env)
    check(has(text, "Codex-4732 |cff"), "riding trainer named by Polestar")
    check(has(text, "(你的種族)"), "tagged as your race's trainer")
    check(has(text, "<1000000c>"), "riding costs 100 gold")

    frameFor(env, function(d) return d.yoMissingHead end):Fire("OnClick")
    list = rows(env)
    head = indexOf(list, function(d) return d.yoMissingHead == "secondary" end)
    weapons = indexOf(list, headerAt(6))
    eq(weapons - head, 1, "folding our header leaves only the header")
    eq(env.C_SkillInfo.selected, realSelection, "folding put back the real skill")
    eq(pane.title, "劍", "and the pane shows it again")
    eq(#overlays(env), 0, "no trainer buttons left over")

    frameFor(env, ours("dagger")):Fire("OnClick")
    eq(pane.title, "Daggers", "picked dagger")
    local real = frameFor(env, function(d) return d.skillID == 54 end)
    real:Fire("OnClick")
    eq(pane.title, "錘", "a real skill takes the pane back")
    eq(#overlays(env), 0, "and no trainer buttons stay")

    S:Update()
    local count = 0
    for _, d in ipairs(rows(env)) do
        if d.yoMissing and d.yoMissing.key == "axe1" then count = count + 1 end
    end
    eq(count, 1, "updating again adds no duplicates")

    local reused = frameFor(env, function(d) return d.skillID == 98 end)
    S.ScrollBox.frames["entry" .. reused.slot] = axe
    S:Update()
    local plain = frameFor(env, function(d) return d.skillID == 98 end)
    check(isWhite(plain.Content.Name), "a game row in a frame we greyed is white again")

    env.C_SkillInfo.lines[1].isCollapsed = true
    S:Update()
    list = rows(env)
    eq(ourKeys(list, indexOf(list, headerAt(6)), indexOf(list, headerAt(8))), "", "collapsed group gets no rows")
    env.C_SkillInfo.lines[1].isCollapsed = false

    S:Update()
    frameFor(env, ours("dualwield")):Fire("OnClick")
    check(has(paneText(env), "戰士訓練師"), "dual wield is taught by the class trainer")
    env.IsPlayerSpell = function(id) return id == 674 or id == 201 or id == 198 end
    env.fire("SPELLS_CHANGED")
    check(not indexOf(rows(env), ours("dualwield")), "learning dual wield removes its row")
    eq(pane.empty, "PROMPT", "and the pane no longer shows it")

    local api = env.YoMissingSkills.GetMissing("armor")
    eq(#api, 1, "API: one armor entry")
    eq(select(1, env.YoMissingSkills.GetStatus(api[1])), "level", "API: plate needs a level")
    eq(env.YoMissingSkills.GetTeachers(api[1]).heading, "戰士訓練師", "API: teachers heading")
end

current = "enUS orc hunter"
do
    local env = newEnv({
        locale = "enUS", class = "HUNTER", className = "Hunter", race = "Orc", level = 42, faction = "Horde",
        map = 1411, spells = {}, paneCollapsed = true,
        lines = {
            header(9, "Secondary Skills"), skill(129, "First Aid", 9),
            header(6, "Weapon Skills"), skill(45, "Bows", 6), skill(44, "Axes", 6),
            header(8, "Armor Proficiencies"), skill(414, "Leather", 8), skill(413, "Mail", 8),
        },
    })
    local S = env.SkillsFrame
    S:Open()
    local list = rows(env)
    check(not indexOf(list, function(d) return d.yoMissingHead end), "no header of ours when the game has one")
    eq(ourKeys(list, indexOf(list, headerAt(9)), indexOf(list, headerAt(6))), "cooking,fishing,riding",
        "secondary rows under the game's header")
    eq(frameFor(env, ours("riding")).Content.SkillsBar.Text.text, "Learnable", "riding learnable at 42")

    frameFor(env, ours("riding")):Fire("OnClick")
    check(env.CharacterFrame.collapsed, "picking a row leaves the collapsed pane alone")
    env.CharacterFrame:SetRightPaneCollapsed(false)
    eq(env.SkillsFrame.SkillDetailFrame.title, "Riding", "opening the pane shows the picked row")
    local text = paneText(env)
    check(has(text, "Kildar"), "Orc riding trainer")
    check(has(text, "(your race)"), "your race tag")
    check(has(text, "Orgrimmar 69.4, 13.1"), "where Kildar stands")

    frameFor(env, ours("cooking")):Fire("OnClick")
    text = paneText(env)
    check(has(text, "Cooking trainers"), "heading without Polestar")
    check(has(text, "With Polestar enabled"), "says Polestar would list them")
    eq(#overlays(env), 0, "nothing to click without Polestar")
end

current = "deDE skyborne paladin"
do
    local env = newEnv({
        locale = "deDE", class = "PALADIN", className = "Paladin", race = "Skyborne", level = 45, faction = nil,
        map = 2521, spells = {},
        lines = { header(6, "Waffenfertigkeiten"), skill(54, "Streitkolben", 6) },
    })
    local S = env.SkillsFrame
    S:Open()
    eq(frameFor(env, ours("plate")) and frameFor(env, ours("plate")).Content.SkillsBar.Text.text, nil,
        "no armor header, so no armor rows")
    eq(frameFor(env, ours("polearm")).Content.SkillsBar.Text.text, "Erlernbar", "German status")
    frameFor(env, ours("axe1")):Fire("OnClick")
    local text = paneText(env)
    check(has(text, "Waffenmeister"), "German heading")
    check(has(text, "Buliwyf Stonehand"), "English name without Polestar")
    check(has(text, "(Allianz)") and has(text, "(Horde)"), "both sides' masters for a neutral player")
    frameFor(env, ours("riding")):Fire("OnClick")
    text = paneText(env)
    check(has(text, "Genn Fairweather"), "Skyborne riding trainer")
    check(has(text, "Klassenquest"), "class mount note in German")
end

print(string.format("%d passed, %d failed", passes, failures))
os.exit(failures == 0 and 0 or 1)
