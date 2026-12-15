-- The game's own Skills page (Blizzard_UIPanels_Game, Camelot/SkillsFrame): missing skills
-- sit greyed out at the end of their groups, and picking one fills the detail pane with who
-- teaches it. Only post-hooks; nothing of the game's is replaced:
--   SkillsFrame:Update()                   our rows join the ScrollBox's data provider
--   SkillsFrame.SkillDetailFrame:Refresh()  the pane shows ours while one of our rows is picked
--   ScrollBox OnInitializedFrame           greys our rows and hooks their clicks
local ADDON, ns = ...
local L = ns.L

local function color(name, r, g, b)
    local c = rawget(_G, name)
    if type(c) == "table" and type(c.GetRGB) == "function" then return c end
    return { GetRGB = function() return r, g, b end }
end

local WHITE = color("HIGHLIGHT_FONT_COLOR", 1, 1, 1)
local GOLD = color("NORMAL_FONT_COLOR", 1, 0.82, 0)
local GRAY = color("GRAY_FONT_COLOR", 0.5, 0.5, 0.5)
local GREEN = color("GREEN_FONT_COLOR", 0.1, 1, 0.1)
local TITLE = color("CHARACTER_FRAME_SIDE_PANEL_SKILL_COLOR", 1, 0.82, 0)
local STATUS_COLOR = { ready = GREEN, level = GRAY, open = GOLD }

local PICKED_ALPHA = 0.2
local MAX_PLACES = 9

ns.folded = {}
ns.shown = {}
local picked, lastReal

local function hex(c, text)
    local r, g, b = c:GetRGB()
    local function byte(v) return math.floor(v * 255 + 0.5) end
    return string.format("|cff%02x%02x%02x%s|r", byte(r), byte(g), byte(b), text)
end

local function isOurs(d)
    return type(d) == "table" and (d.yoMissing ~= nil or d.yoMissingHead ~= nil)
end

local function isTopHeader(d) return d.isHeader and not d.isChild end

local function groupStart(list, g)
    for i, d in ipairs(list) do
        if isTopHeader(d) and d.skillID == g.category then return i end
    end
    for i, d in ipairs(list) do
        if not d.isHeader and (d.skillLineCategoryID == g.category or g.lines[d.skillID]) then
            for j = i - 1, 1, -1 do
                if isTopHeader(list[j]) then return j end
            end
        end
    end
end

local function groupEnd(list, i)
    local j = i + 1
    while list[j] and not isTopHeader(list[j]) do j = j + 1 end
    return j
end

local function rowData(e, p)
    local status, short = ns.Status(e, p)
    return { yoMissing = e, yoStatus = status, yoShort = short, name = e.name,
             skillID = 0, rank = 0, maxRank = 0, modifier = 0 }
end

local function headName(folded)
    local marker = folded and "common-button-list-plus" or "common-button-list-minus"
    if type(CreateAtlasMarkup) == "function" then
        return L.SECONDARY_HEAD .. " " .. CreateAtlasMarkup(marker, 14, 14)
    end
    return (folded and "+ " or "- ") .. L.SECONDARY_HEAD
end

-- Our rows go at the end of their group while it's expanded. With no secondary skill learned
-- the game has no such header, so the group gets a header row of ours before Weapon Skills.
function ns.Inject(frame)
    local box = frame and frame.ScrollBox
    if not (box and type(box.GetDataProvider) == "function") then return end
    local dp = box:GetDataProvider()
    local list = dp and type(dp.GetCollection) == "function" and dp:GetCollection()
    if type(list) ~= "table" then return end

    local base, hadOurs = {}, false
    for _, d in ipairs(list) do
        if isOurs(d) then hadOurs = true else base[#base + 1] = d end
    end

    local p = ns.Player()
    local known = ns.KnownCheck()
    local before = {}
    local function add(at, d)
        before[at] = before[at] or {}
        table.insert(before[at], d)
    end
    local shown = {}
    for _, g in ipairs(ns.GROUPS) do
        local missing = ns.Missing(g.key, p, known)
        if #missing > 0 then
            local i = groupStart(base, g)
            local at, open
            if i then
                at, open = groupEnd(base, i), not base[i].isCollapsed
            elseif g.key == "secondary" then
                at = groupStart(base, ns.GROUP.weapons) or groupStart(base, ns.GROUP.armor) or #base + 1
                open = not ns.folded.secondary
                add(at, { yoMissingHead = "secondary", name = headName(not open),
                          skillID = 0, rank = 0, maxRank = 0, modifier = 0 })
            end
            if at and open then
                for _, e in ipairs(missing) do
                    add(at, rowData(e, p))
                    shown[e.key] = e
                end
            end
        end
    end
    ns.shown = shown

    if next(before) or hadOurs then
        local merged = {}
        for i = 1, #base + 1 do
            for _, d in ipairs(before[i] or {}) do merged[#merged + 1] = d end
            merged[#merged + 1] = base[i]
        end
        box:SetDataProvider(CreateDataProvider(merged),
            ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition)
    end

    -- The game refreshed the pane before this ran, from the rows we had then.
    local pane = frame.SkillDetailFrame
    if picked and pane then
        if shown[picked] then
            ns.FillPane(pane, shown[picked])
        else
            picked = nil
            if type(pane.Refresh) == "function" then pane:Refresh() end
        end
    end
end

-- The detail pane

local overlays = {}

local function hideOverlays()
    for _, b in ipairs(overlays) do
        b.place = nil
        b:Hide()
    end
end

local function showTooltip(self)
    local pl = self.place
    if not (pl and GameTooltip) then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(pl.name)
    GameTooltip:AddLine(string.format("%s %.1f, %.1f", ns.MapName(pl.map, pl.mapFallback), pl.x, pl.y), 1, 1, 1)
    GameTooltip:AddLine(L.CLICK_TO_MARK, GREEN:GetRGB())
    GameTooltip:Show()
end

local function overlay(pane, i)
    local b = overlays[i]
    if not b then
        b = CreateFrame("Button", nil, pane)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.08)
        b:SetScript("OnClick", function(self) if self.place then ns.Mark(self.place) end end)
        b:SetScript("OnEnter", showTooltip)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        overlays[i] = b
    end
    return b
end

local function placeText(pl)
    local who = pl.name
    if pl.tag then who = who .. " " .. hex(GRAY, "(" .. pl.tag .. ")") end
    local where = ns.MapName(pl.map, pl.mapFallback)
    if pl.side then where = where .. " (" .. pl.side .. ")" end
    return who .. "\n" .. hex(GRAY, string.format("%s %.1f, %.1f", where, pl.x, pl.y))
end

function ns.FillPane(pane, e)
    local p = ns.Player()
    local status, short, long = ns.Status(e, p)
    local t = ns.Teachers(e, p)
    hideOverlays()
    if pane.ClearEmpty then pane:ClearEmpty() end
    if pane.RankBar then pane.RankBar:Hide() end
    pane:SetPaneTitle(e.name, short)
    pane:SetPaneTitleColor(TITLE, STATUS_COLOR[status])
    pane:SetDescription(long, 40)
    pane:ResetRows()
    pane:AddSpacer(6)
    pane:AddCategory(t.heading)
    if t.cost then pane:AddRow(L.COST, ns.Money(t.cost)) end
    for i, pl in ipairs(t.places) do
        local row = pane:AddWrappedRow(placeText(pl), WHITE)
        if i <= MAX_PLACES and row then
            local b = overlay(pane, i)
            b.place = pl
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", row, "TOPLEFT", -4, 2)
            b:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 4, -2)
            b:SetFrameLevel(row:GetFrameLevel() + 5)
            b:Show()
        end
    end
    local notes = t.notes
    if #t.places > 0 then notes[#notes + 1] = L.CLICK_TO_MARK end
    if #notes > 0 then pane:AddSpacer(8) end
    for _, text in ipairs(notes) do
        pane:AddWrappedRow(text, GRAY)
        pane:AddSpacer(4)
    end
    pane:LayoutRows()
end

local function onPaneRefresh(pane)
    local S = C_SkillInfo
    local sel = S and type(S.GetSelectedSkill) == "function" and S.GetSelectedSkill()
    if type(sel) == "number" and sel > 0 then
        picked, lastReal = nil, sel
    end
    local e = picked and ns.shown[picked]
    if e then
        ns.FillPane(pane, e)
    else
        picked = nil
        hideOverlays()
    end
end

-- The list's rows

local function pickedFrame(frame)
    local d = frame.elementData
    return picked and type(d) == "table" and d.yoMissing and d.yoMissing.key == picked
end

local function keepHighlight(frame)
    local hl = frame.Content and frame.Content.BackgroundHighlight
    if hl and pickedFrame(frame) then hl:SetAlpha(PICKED_ALPHA) end
end

-- With the pane collapsed this only remembers the pick; opening the pane shows it. Opening
-- it from here would taint the character window's panel layout.
local function pick(frame, e)
    picked = e.key
    local pane = SkillsFrame.SkillDetailFrame
    if pane then ns.FillPane(pane, e) end
    keepHighlight(frame)
end

-- The game's click already ran: it selected nothing (our rows have no skill index) and the
-- pane went blank. Put back what was showing.
local function toggleHead()
    ns.folded.secondary = not ns.folded.secondary
    ns.Inject(SkillsFrame)
    local pane = SkillsFrame.SkillDetailFrame
    local e = picked and ns.shown[picked]
    if e and pane then
        ns.FillPane(pane, e)
    elseif lastReal and C_SkillInfo and type(C_SkillInfo.SetSelectedSkill) == "function" then
        C_SkillInfo.SetSelectedSkill(lastReal)
        if EventRegistry then EventRegistry:TriggerEvent("SkillsFrame.NewSkillLineSelected") end
    end
end

local function onRowClick(frame)
    local d = frame.elementData
    if type(d) ~= "table" then return end
    if d.yoMissing then
        pick(frame, d.yoMissing)
    elseif d.yoMissingHead then
        toggleHead()
    end
end

local function hookFrame(frame)
    if frame.yoHooked then return end
    frame.yoHooked = true
    frame:HookScript("OnClick", onRowClick)
    frame:HookScript("OnEnter", keepHighlight)
    frame:HookScript("OnLeave", keepHighlight)
end

local function style(_, frame, d)
    local content = frame.Content
    local bar = content and content.SkillsBar
    if not (content and content.Name and bar) then return end
    hookFrame(frame)
    if type(d) == "table" and d.yoMissing then
        frame.yoStyled = true
        content.Name:SetTextColor(GRAY:GetRGB())
        bar:Show()
        if bar.SetFillPercent then bar:SetFillPercent(0) end
        if bar.UpdateBarProgressText then bar:UpdateBarProgressText(d.yoShort) end
        if bar.TryShowBarProgressText then bar:TryShowBarProgressText() end
        if bar.Text then bar.Text:SetTextColor(STATUS_COLOR[d.yoStatus]:GetRGB()) end
        keepHighlight(frame)
    elseif type(d) == "table" and d.yoMissingHead then
        frame.yoStyled = true
        content.Name:SetTextColor(GOLD:GetRGB())
        bar:Hide()
    elseif frame.yoStyled then
        frame.yoStyled = nil
        content.Name:SetTextColor(WHITE:GetRGB())
        bar:Show()
        if bar.Text then bar.Text:SetTextColor(WHITE:GetRGB()) end
    end
end

-- Setup

local function setup()
    if ns.hooked then return true end
    local frame = rawget(_G, "SkillsFrame")
    if type(frame) ~= "table" or type(frame.Update) ~= "function" or type(frame.ScrollBox) ~= "table"
        or type(ScrollUtil) ~= "table" or type(ScrollUtil.AddInitializedFrameCallback) ~= "function"
        or type(CreateDataProvider) ~= "function" then
        return false
    end
    hooksecurefunc(frame, "Update", ns.Inject)
    local pane = frame.SkillDetailFrame
    if type(pane) == "table" and type(pane.Refresh) == "function" then
        hooksecurefunc(pane, "Refresh", onPaneRefresh)
    end
    ScrollUtil.AddInitializedFrameCallback(frame.ScrollBox, style, ns)
    ns.hooked = true
    if frame:IsShown() then ns.Inject(frame) end
    return true
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("SPELLS_CHANGED")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:SetScript("OnEvent", function(_, event, arg)
    if event == "ADDON_LOADED" then
        if arg == ADDON or arg == "Blizzard_UIPanels_Game" then setup() end
    elseif event == "PLAYER_LOGIN" then
        if not setup() then ns.Say(L.NO_SKILLS_PAGE) end
    else
        -- UnitLevel can still give the old level while PLAYER_LEVEL_UP runs.
        if event == "PLAYER_LEVEL_UP" then ns.levelUp = tonumber(arg) end
        -- Learning dual wield changes no skill line, so the page wouldn't redraw by itself.
        if ns.hooked and SkillsFrame:IsShown() then ns.Inject(SkillsFrame) end
    end
end)
