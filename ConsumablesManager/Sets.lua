local _, ns = ...

---------------------------------------------------------------------------
-- The sets, in the kit's settings window (Kit Core v45's cfg.optionsOwn). At
-- the top of the window's list, over the settings' own sections: your sets
-- (where each is used under its name, a "!" on any that's missing a type it
-- should have), then the rules for when each is used. On the right, the page
-- for whichever you picked:
--
--   a set      its name and actions, where it's used and its running-low
--              time, then two panes:
--                In this set   everything the set holds, by name, under its
--                              type. Click a type to choose for it; the "x"
--                              on an item takes it out. A main type with
--                              nothing gets an orange "!" and a "Don't need
--                              one" button.
--                The chooser   the type you clicked, as a list: a tick, the
--                              name, what it gives, how long it lasts, how
--                              many are in your bags and what one costs
--                              (with Auctionator). Each kind
--                              ("Fortitude Elixirs") is a row with a
--                              chevron, and every one you can use sits
--                              under it, even when there's only one.
--                              Click an item to add or remove it. "Next"
--                              goes to the next type the set has nothing
--                              of.
--   the rules  which set to use where you are, and per raid.
--
-- Under them, a part of its own: GROUP, with the Group buffs page (Group.lua
-- builds it). Those settings are for every set.
--
-- Nothing here needs a hover to read: names are always on screen.
---------------------------------------------------------------------------

local Sets = {}
ns.Sets = Sets

local B, UI = ns.B, ns.UI
local W, H = 1010, 650           -- the settings window's size
local PAD = 14
local NAV_W = 216                -- its list's width (to the gold divider)
local MID_X = NAV_W + 12         -- where the page starts
local MID_W = W - MID_X - PAD - 10
local PAGE_W = W - MID_X - PAD   -- the page's full width
local PAGE_H = H - UI.TOP - PAD
local SUM_W = 252                -- "In this set"
local PICK_X = SUM_W + 24        -- the chooser (a divider down the middle of the gap)
local PICK_W = PAGE_W - PICK_X
local ROW_W = PICK_W - 12        -- a chooser row (room for the scroll bar)
local PANE_TOP = 74              -- where the two panes start, under the set's own rows
local LIST_TOP = PANE_TOP + 84   -- where the chooser's list starts
local FOOT_H = 32                -- the chooser's bottom row
local COL = { tick = 4, icon = 24, name = 48, gives = 246, lasts = 352, bags = 414 }
local NAME_W, GIVES_W = 192, 100
local INDENT = 20                -- an item under its kind's row
local ORANGE = { 0.94, 0.54, 0.16 }
local LOW_CHOICES = { 1, 2, 3, 5, 10, 15, 20, 30, 45, 60 } -- an item's own running-low times, in its menu
local ORANGE_TEXT = { 0.96, 0.71, 0.48 }
local GOLD, BRIGHT = UI.GOLD, UI.BRIGHT

local SECTION_LABEL = { flask = "Flasks", off = "Offensive elixirs", def = "Defensive elixirs", stat = "Stat buffs",
    weapon = "Weapon buffs", combat = "Combat potions", food = "Food", other = "Other" }
-- The order the panes go through the types: the ones a set should have first.
local ORDER = { "flask", "off", "def", "stat", "weapon", "food", "combat", "other" }
local HINT = {
    flask = "Only one flask is up at a time.",
    food = "Only one food buff is up at a time.",
    stat = "These stack with your elixirs and food. Only one Zanza is up at a time.",
    combat = "Always at hand (under the kit, or on their own bar), and counted in Shop & Prep.",
    other = "Buffs get reminders. Things you only use when needed are kept with the combat potions.",
}
local HINT_DEFAULT = "Tick the ones this set should keep up."

local frame, kit    -- frame: the page, inside the settings window
local own           -- Kit Core's handle on the page and the list (see Kit:BuildOptions)
local page = "set"  -- "set", "rules" or "group"
local selected      -- the set being edited
local curSec        -- the type the chooser is showing
local pending       -- a question waiting for Yes or Cancel: { kind = "delete" }, { kind = "fill" } or { kind = "copy", from = set }
-- The chooser holds still while you tick: the order never depends on what's
-- in the set, a kind stays open or shut until you click it, and an item stays
-- listed until the view changes (another set, type or filter), even once
-- taking it out of the set means the filter would hide it.
local expanded = {} -- [kind of item] = true / false: its row open or shut, for the set in expandedFor
local expandedFor   -- the set those are for
local stay = {}     -- [item key] = true: listed in this view, so it stays listed
local stayFor       -- the view those are for
local search        -- the search box's text, lower case (nil: empty): the chooser lists matches from every type
local searchShut = {} -- [kind] = true: a kind's row shut by hand while searching
local secHeads = {} -- the type headings in the search results

local function Wipe(t) for k in pairs(t) do t[k] = nil end end
local listRows, sumHeads, sumRows, sumWarns, pickRows, chips, tagHeads = {}, {}, {}, {}, {}, {}, {}

local function cdb() return kit.cdb end
local function PlayerLevel() return UnitLevel("player") or 1 end

local function Filter()
    local c = cdb()
    c.filter = c.filter or {}
    local f = c.filter
    if f.usable == nil then f.usable = true end
    f.best, f.secAll, f.secTag = nil, nil, nil -- (earlier versions' choices: each kind's row does it now)
    f.from = f.from or 1
    f.to = f.to or 60
    if not f.exclude then f.exclude = B.DefaultExcludes() end
    return f
end

local function Changed()
    if ns.CheckState then ns.CheckState(kit) end
    if ns.Prep.Repaint then ns.Prep.Repaint() end
end

local function GapSet(set)
    local g = {}
    for _, sec in ipairs(B.Gaps(set, PlayerLevel())) do g[sec] = true end
    return g
end

-- A set with nothing in it yet isn't nagged about every type at once: the
-- warnings start with its first item.
local function Empty(set) return not set or #set.items == 0 end

local function RaidName(raid)
    local name = raid.id and GetRealZoneText and GetRealZoneText(raid.id)
    if not name or name == "" then name = raid.name end
    return name
end

-- Where the rules use a set: { "Raids", "Mount Hyjal", ... }.
local function UsedIn(set)
    local c, out = cdb(), {}
    for _, sit in ipairs(B.SITUATIONS) do
        if c.auto and c.auto[sit.key] == set.id then out[#out + 1] = sit.name end
    end
    for _, raid in ipairs(B.RAIDS) do
        if c.raidSets and c.raidSets[raid.key] == set.id then out[#out + 1] = RaidName(raid) end
    end
    return out
end

-- A small round orange "!" badge.
local function Bang(parent, size)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(size, size)
    local t = b:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    t:SetTexture(ns.MEDIA .. "circle_mask", nil, nil, "LINEAR")
    t:SetVertexColor(ORANGE[1], ORANGE[2], ORANGE[3])
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("CENTER", 0, 0)
    fs:SetText("!")
    fs:SetTextColor(0.1, 0.05, 0.01)
    return b
end

---------------------------------------------------------------------------
-- Left: your sets, and the rules
---------------------------------------------------------------------------

-- Put a page up: a set's, or the rules.
local function Go(which, set)
    page, pending = which, nil
    if set then selected = set end
    frame.nameBox:ClearFocus()
    own.Show() -- (paints it: own.OnChange)
end

local function PaintList()
    local child = own.nav
    local on = own.IsOn()
    local y = 22 -- (under the group's label)
    for i, s in ipairs(cdb().sets) do
        local r = listRows[i]
        if not r then
            r = UI.NavRow(child, own.navW, 38)
            r.text:ClearAllPoints()
            r.text:SetPoint("TOPLEFT", 10, -6)
            r.text:SetPoint("TOPRIGHT", -52, -6)
            r.sub = UI.Text(r, "GameFontDisableSmall")
            r.sub:SetPoint("BOTTOMLEFT", 10, 6)
            r.sub:SetPoint("BOTTOMRIGHT", -6, 6)
            r.sub:SetWordWrap(false)
            r.dot = UI.Text(r, "GameFontNormalSmall", "")
            r.dot:SetPoint("TOPRIGHT", -6, -7)
            r.bang = Bang(r, 15)
            UI.Tip(r, function(self)
                local set = self.set
                local gaps = B.Gaps(set, PlayerLevel())
                GameTooltip:AddLine(set.name)
                local used = UsedIn(set)
                GameTooltip:AddLine(#used > 0 and ("Used in: " .. table.concat(used, ", ")) or "No rule uses this set.", 0.8, 0.8, 0.8, true)
                if Empty(set) then
                    GameTooltip:AddLine("Nothing in it yet.", 0.8, 0.8, 0.8, true)
                elseif #gaps == 0 then
                    GameTooltip:AddLine("Has something of every main type.", 0.8, 0.8, 0.8, true)
                else
                    local names = {}
                    for _, sec in ipairs(gaps) do names[#names + 1] = SECTION_LABEL[sec]:lower() end
                    GameTooltip:AddLine("No " .. table.concat(names, ", ") .. ".", ORANGE_TEXT[1], ORANGE_TEXT[2], ORANGE_TEXT[3], true)
                end
            end)
            listRows[i] = r
        end
        r.set = s
        r:SetScript("OnClick", function()
            Go("set", s)
        end)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -y)
        r.text:SetText(s.name)
        r:Select(on and page == "set" and s == selected)
        r.listY = y
        local used = UsedIn(s)
        if Empty(s) then r.sub:SetText("Empty")
        elseif #used > 0 then r.sub:SetText(table.concat(used, ", "))
        else r.sub:SetText("Not used by a rule") end
        local inUse = cdb().active == s.id
        r.dot:SetText(inUse and "|cff6fd18ain use|r" or "")
        r.bang:ClearAllPoints()
        if inUse then r.bang:SetPoint("RIGHT", r.dot, "LEFT", -5, 0) else r.bang:SetPoint("TOPRIGHT", -6, -6) end
        r.bang:SetShown(not Empty(s) and #B.Gaps(s, PlayerLevel()) > 0)
        r:Show()
        y = y + 39
    end
    for i = #cdb().sets + 1, #listRows do listRows[i]:Hide() end
    frame.newSet:ClearAllPoints()
    frame.newSet:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -(y + 4))
    y = y + 32
    frame.rulesRow:ClearAllPoints()
    frame.rulesRow:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
    frame.rulesRow:Select(on and page == "rules")
    frame.rulesRow.listY = y
    y = y + 34
    frame.navLine:ClearAllPoints()
    frame.navLine:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
    -- GROUP: the group buffs, apart from the sets and the kit's own settings.
    y = y + 12
    frame.groupHead:ClearAllPoints()
    frame.groupHead:SetPoint("TOPLEFT", child, "TOPLEFT", 2, -y)
    y = y + 18
    frame.groupRow:ClearAllPoints()
    frame.groupRow:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
    frame.groupRow:Select(on and page == "group")
    y = y + 30
    frame.groupLine:ClearAllPoints()
    frame.groupLine:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
    own.SetNavHeight(y + 7)
end

---------------------------------------------------------------------------
-- What the chooser lists
---------------------------------------------------------------------------

-- Passes the level, class and buff-type filters.
local function Candidate(e, f)
    if not B.ForClass(e) then return false end
    local top = f.usable and PlayerLevel() or f.to
    if e.lv < f.from or e.lv > top then return false end
    return B.TagsPass(e, f.exclude)
end

local function Visible(e, f)
    if not B.ForClass(e) then return false end
    if B.Has(selected, e.key) then return true end
    return Candidate(e, f)
end

-- New since you last had the panel open (the level-up notice's "Show me").
local function IsNew(e)
    local seen = cdb().seenLevel or PlayerLevel()
    return e.lv > seen and e.lv <= PlayerLevel()
end

-- What an item gives, from its buff types: "Intellect, Crit".
local function Gives(e)
    local out = {}
    for _, t in ipairs(e.tags or {}) do
        if t ~= "hyjal" then out[#out + 1] = ns.TagNames[t] or t end -- (where it works, not what it gives: its row says)
    end
    return table.concat(out, ", ")
end

-- The next type after the chooser's that the set has nothing of (and should).
local function NextGap()
    if not selected then return nil end
    local gaps = GapSet(selected)
    local at = 1
    for i, k in ipairs(ORDER) do if k == curSec then at = i end end
    for step = 1, #ORDER - 1 do
        local k = ORDER[(at + step - 1) % #ORDER + 1]
        if gaps[k] then return k end
    end
    return nil
end

local function FirstGap()
    if not selected then return "flask" end
    local gaps = GapSet(selected)
    for _, k in ipairs(ORDER) do if gaps[k] then return k end end
    return "flask"
end

local function Pick(key)
    curSec = key
    Filter().tagsOpen = nil
    if search and frame and frame.search then frame.search:SetText("") end -- (a type picked: out of the search)
    search = nil
    Sets.Repaint()
end

---------------------------------------------------------------------------
-- A set's page, left pane: in this set
---------------------------------------------------------------------------

local function SumHead(key, parent)
    local h = sumHeads[key]
    if h then return h end
    h = UI.NavRow(parent, SUM_W - 4, 24)
    h.text:SetPoint("RIGHT", -78, 0)
    h.hint = UI.Text(h, "GameFontDisableSmall")
    h.hint:SetPoint("RIGHT", -8, 0)
    h.line = UI.Line(h, 0.18)
    h.line:SetPoint("BOTTOMLEFT")
    h.line:SetPoint("BOTTOMRIGHT")
    h.line:SetHeight(1)
    h:SetScript("OnClick", function() Pick(key) end)
    sumHeads[key] = h
    return h
end

local function SumRow(i, parent)
    local r = sumRows[i]
    if r then return r end
    r = CreateFrame("Button", nil, parent)
    r:SetSize(SUM_W - 4, 22)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(18, 18)
    r.icon:SetPoint("LEFT", 10, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.label = UI.Text(r, "GameFontHighlight")
    r.label:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.label:SetPoint("RIGHT", -70, 0)
    r.label:SetWordWrap(false)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.06)
    r:SetScript("OnClick", function(self) Pick(self.e.section) end)
    UI.Tip(r, function(self) B.TipEntry(self.e) end)
    -- Its running-low time, as a small drop-down (the panel's picker look: a
    -- dark well with a gold arrow): grey while it uses the set's time, gold
    -- once it has its own. Click for a menu of times (or, with no menus, the
    -- next one).
    r.low = CreateFrame("Button", nil, r)
    r.low:SetSize(42, 18)
    r.low:SetPoint("RIGHT", -24, 0)
    UI.Well(r.low, 0.7)
    r.low.text = UI.Text(r.low, "GameFontHighlightSmall")
    r.low.text:SetPoint("LEFT", 5, 0)
    r.low.arrow = r.low:CreateTexture(nil, "OVERLAY")
    r.low.arrow:SetSize(9, 9)
    r.low.arrow:SetPoint("RIGHT", -4, 0)
    r.low.arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    r.low.arrow:SetVertexColor(BRIGHT[1], BRIGHT[2], BRIGHT[3])
    local lhl = r.low:CreateTexture(nil, "HIGHLIGHT")
    lhl:SetAllPoints()
    lhl:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.12)
    r.low:SetScript("OnClick", function(self)
        local e = self:GetParent().e
        if not (selected and e) then return end
        local function SetOwn(v)
            if v then
                selected.lowFor = selected.lowFor or {}
                selected.lowFor[e.key] = v
            elseif selected.lowFor then
                selected.lowFor[e.key] = nil
            end
            Sets.Repaint()
            Changed()
        end
        local own = selected.lowFor and selected.lowFor[e.key]
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self, function(_, root)
                if root.CreateTitle then root:CreateTitle("Running low at") end
                local function Opt(text, v)
                    if root.CreateRadio then
                        root:CreateRadio(text, function() return own == v end, function() SetOwn(v) end)
                    else
                        root:CreateButton(text, function() SetOwn(v) end)
                    end
                end
                Opt(("The set's time (%d min)"):format(selected.lowMin or 5), nil)
                for _, v in ipairs(LOW_CHOICES) do Opt(("%d min left"):format(v), v) end
            end)
        else
            local nxt
            for _, v in ipairs(LOW_CHOICES) do if v > (own or 0) then nxt = v break end end
            SetOwn(nxt) -- (past the last one: back to the set's time)
        end
    end)
    UI.Tip(r.low, function(self)
        local e = self:GetParent().e
        local own = selected and selected.lowFor and selected.lowFor[e.key]
        GameTooltip:AddLine("Running low at")
        if own then
            GameTooltip:AddLine(("%d min left: its own time in this set (the set's is %d)."):format(own, selected.lowMin or 5), 1, 0.85, 0.45, true)
        else
            GameTooltip:AddLine(("%d min left: the set's time."):format(selected and selected.lowMin or 5), 0.8, 0.8, 0.8, true)
        end
        GameTooltip:AddLine("Click to give it a time of its own, or back to the set's.", 0.8, 0.8, 0.8, true)
    end)
    -- The "x": take it out of the set.
    r.x = CreateFrame("Button", nil, r)
    r.x:SetSize(20, 20)
    r.x:SetPoint("RIGHT", -3, 0)
    r.x.text = UI.Text(r.x, "GameFontDisable", "x")
    r.x.text:SetPoint("CENTER", 0, 1)
    local xhl = r.x:CreateTexture(nil, "HIGHLIGHT")
    xhl:SetAllPoints()
    xhl:SetColorTexture(ORANGE[1], ORANGE[2], ORANGE[3], 0.25)
    r.x:SetScript("OnClick", function(self)
        local e = self:GetParent().e
        if not (selected and e) then return end
        if B.Has(selected, e.key) then B.Toggle(selected, e.key) end
        Sets.Repaint()
        Changed()
    end)
    UI.Tip(r.x, function() GameTooltip:AddLine("Take it out of this set") end)
    sumRows[i] = r
    return r
end

-- "!" Nothing yet   [Don't need one]   /   Not needed in this set [Warn me]
local function SumWarn(key, parent)
    local w = sumWarns[key]
    if w then return w end
    w = CreateFrame("Frame", nil, parent)
    w:SetSize(SUM_W - 4, 22)
    w.bang = Bang(w, 16)
    w.bang:SetPoint("LEFT", 10, 0)
    w.text = UI.Text(w, "GameFontNormalSmall")
    w.btn = UI.Button(w, "Don't need one", 104, 18, function()
        if not selected then return end
        selected.noNeed = selected.noNeed or {}
        selected.noNeed[key] = not selected.noNeed[key] or nil
        Sets.Repaint()
    end)
    w.btn:SetPoint("RIGHT", -4, 0)
    sumWarns[key] = w
    return w
end

local function PaintSummary()
    local child = frame.sumChild
    local f = Filter()
    local gaps = GapSet(selected)
    local empty = Empty(selected)
    local bySec, n = {}, 0
    local cost, priced = 0, 0
    for _, e in ipairs(B.Entries(selected)) do
        bySec[e.section] = bySec[e.section] or {}
        table.insert(bySec[e.section], e)
        n = n + 1
        local p = B.Price(e)
        if p then cost, priced = cost + p, priced + 1 end
    end
    -- Types with something new to look at (after a level-up).
    local newIn = {}
    for _, e in ipairs(B.list) do
        if IsNew(e) and not B.Has(selected, e.key) and Candidate(e, f) then newIn[e.section] = true end
    end
    frame.setPage.sumLabel:SetText(("IN THIS SET (%d)"):format(n))
    -- What one of each costs, when Auctionator has prices.
    local sc = frame.setPage.sumCost
    if priced > 0 then
        sc:SetText(B.Money(cost) .. (priced < n and " +" or ""))
        sc.all = priced == n
    else
        sc:SetText("")
    end

    local y, nRow = 0, 0
    for _, key in ipairs(ORDER) do
        local list = bySec[key] or {}
        local warned = gaps[key] and not empty
        local waived = #list == 0 and selected.noNeed and selected.noNeed[key]
        local cur = key == curSec

        local h = SumHead(key, child)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", 0, -y)
        h:Select(cur)
        h.text:SetFontObject("GameFontNormal")
        h.text:SetText(SECTION_LABEL[key])
        if warned then h.text:SetTextColor(ORANGE_TEXT[1], ORANGE_TEXT[2], ORANGE_TEXT[3]) else h.text:SetTextColor(1, 0.82, 0) end
        local hint = cur and "|cffffd973Choosing|r" or (#list > 0 and "Change" or "Choose")
        if newIn[key] and not cur then hint = "|cffffd133New|r  " .. hint end
        h.hint:SetText(hint)
        if warned then h.line:SetColorTexture(ORANGE[1], ORANGE[2], ORANGE[3], 0.6)
        else h.line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.18) end
        h:Show()
        y = y + 26

        for _, e in ipairs(list) do
            nRow = nRow + 1
            local r = SumRow(nRow, child)
            r.e = e
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -y)
            r.icon:SetTexture(B.Icon(e))
            r.label:SetText(B.Name(e))
            -- (keep-up buffs only: combat potions don't run low)
            r.low:SetShown(e.tracked and true or false)
            r.label:SetPoint("RIGHT", e.tracked and -70 or -26, 0)
            local own = selected.lowFor and selected.lowFor[e.key]
            r.low.text:SetText(("%dm"):format(own or selected.lowMin or 5))
            if own then r.low.text:SetTextColor(1, 0.85, 0.45)
            else r.low.text:SetTextColor(UI.DIM[1], UI.DIM[2], UI.DIM[3]) end
            r:Show()
            y = y + 23
        end

        local w = SumWarn(key, child)
        if warned or waived then
            w:ClearAllPoints()
            w:SetPoint("TOPLEFT", 0, -y)
            w.bang:SetShown(warned and true or false)
            w.text:ClearAllPoints()
            if warned then
                w.text:SetPoint("LEFT", w.bang, "RIGHT", 6, 0)
                w.text:SetText("Nothing yet")
                w.text:SetTextColor(ORANGE_TEXT[1], ORANGE_TEXT[2], ORANGE_TEXT[3])
                w.btn:SetText("Don't need one")
            else
                w.text:SetPoint("LEFT", 10, 0)
                w.text:SetText("Not needed in this set")
                w.text:SetTextColor(UI.DIM[1], UI.DIM[2], UI.DIM[3])
                w.btn:SetText("Warn me")
            end
            w:Show()
            y = y + 24
        else
            w:Hide()
        end
        y = y + 6
    end
    for i = nRow + 1, #sumRows do sumRows[i]:Hide() end
    child:SetHeight(math.max(y, 10))
end

---------------------------------------------------------------------------
-- A set's page, right pane: the chooser
---------------------------------------------------------------------------

local function PickRow(i, parent)
    local r = pickRows[i]
    if r then return r end
    r = CreateFrame("Button", nil, parent)
    r:SetSize(ROW_W, 26)
    r.sel = r:CreateTexture(nil, "BACKGROUND")
    r.sel:SetAllPoints()
    r.sel:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.1)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.08)
    local line = UI.Line(r, 0.08)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(1)
    -- The tick box (an item), or in its place the chevron (a kind: its items
    -- sit under it).
    r.box = CreateFrame("Frame", nil, r)
    r.box:SetSize(15, 15)
    UI.Well(r.box, 0.7)
    r.tick = r.box:CreateTexture(nil, "OVERLAY")
    r.tick:SetPoint("CENTER", 1, 0)
    r.tick:SetSize(21, 21)
    r.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    r.tick:SetVertexColor(BRIGHT[1], BRIGHT[2], BRIGHT[3])
    r.chev = UI.Chevron(r, 12)
    r.chev:SetPoint("CENTER", r, "LEFT", COL.tick + 7.5, 0)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.label = UI.Text(r, "GameFontHighlight")
    r.label:SetWordWrap(false)
    r.gives = UI.Text(r, "GameFontHighlightSmall")
    r.gives:SetPoint("LEFT", COL.gives, 0)
    r.gives:SetWidth(GIVES_W)
    r.gives:SetWordWrap(false)
    r.lasts = UI.Text(r, "GameFontHighlightSmall", nil, UI.DIM)
    r.lasts:SetPoint("LEFT", COL.lasts, 0)
    r.bags = UI.Text(r, "GameFontHighlight")
    r.bags:SetPoint("RIGHT", r, "LEFT", COL.bags, 0)
    r.bags:SetJustifyH("RIGHT")
    r.price = UI.Text(r, "GameFontHighlightSmall")
    r.price:SetPoint("RIGHT", -6, 0)
    r.price:SetJustifyH("RIGHT")
    r:SetScript("OnClick", function(self)
        if self.g then -- a kind: open or shut it
            if search then searchShut[self.g.kind] = self.g.open or nil
            else expanded[self.g.kind] = not self.g.open end
            Sets.Repaint()
            return
        end
        if not (selected and self.e) then return end
        B.Toggle(selected, self.e.key)
        Sets.Repaint()
        Changed()
    end)
    UI.Tip(r, function(self)
        local g = self.g
        if g then
            GameTooltip:AddLine(g.name)
            if g.sub then GameTooltip:AddLine("Only usable in battlegrounds.", 1, 0.82, 0, true) end
            local n = #g.list
            GameTooltip:AddLine((n == 1 and "1 to choose from. Click to %s it." or (n .. " to choose from. Click to %s them."))
                :format(g.open and "hide" or "show"), 0.8, 0.8, 0.8, true)
            if g.nOn > 0 then GameTooltip:AddLine(("%d of them in this set."):format(g.nOn), 0.3, 1, 0.4) end
            return
        end
        local e = self.e
        B.TipEntry(e)
        GameTooltip:AddLine(" ")
        if e.lv > 1 then
            local ok = e.lv <= PlayerLevel()
            GameTooltip:AddLine(("Level %d"):format(e.lv), ok and 0.8 or 1, ok and 0.8 or 0.35, ok and 0.8 or 0.35)
        end
        if B.Has(selected, e.key) then
            GameTooltip:AddLine("In this set. Click to take it out.", 0.3, 1, 0.4)
        else
            GameTooltip:AddLine("Click to add it to this set.", 0.3, 1, 0.4)
        end
    end)
    pickRows[i] = r
    return r
end

-- Which view the chooser is showing: the set, the type and the filter.
local function ViewKey(f)
    local ex = {}
    for t, v in pairs(f.exclude or {}) do if v then ex[#ex + 1] = t end end
    table.sort(ex)
    return table.concat({ tostring(selected and selected.id), tostring(curSec), tostring(f.usable),
        tostring(f.from), tostring(f.to), table.concat(ex, ",") }, "|")
end

-- The chooser's list. Each kind of item (same buff types) is a row of its
-- own, "Fortitude Elixirs", with a chevron: open, every one you can use sits
-- under it, best first, even when there's only one. When the set is first
-- shown, a kind starts open if the set holds one of them or one is new;
-- after that only its chevron opens or shuts it. Order: kinds with
-- something new first, then the highest level, by name (never what's in
-- the set, so ticking moves nothing).
-- Whether an item matches the search: its name (in your client's language),
-- its kind's name or what it gives.
local function Matches(e, q)
    if (B.Name(e) or ""):lower():find(q, 1, true) then return true end
    if B.KindName(e):lower():find(q, 1, true) then return true end
    return Gives(e):lower():find(q, 1, true) and true or false
end

local function PaintRows(child, f)
    local level = PlayerLevel()
    local view = ViewKey(f)
    if stayFor ~= view then Wipe(stay) stayFor = view end
    local setID = selected and selected.id
    if expandedFor ~= setID then Wipe(expanded) expandedFor = setID end
    local q = search -- (searching: every type, whatever the level and buff type filters)
    local groups, byKind = {}, {}
    local on, new, name = {}, {}, {}
    for _, e in ipairs(B.list) do
        local show
        if q then show = B.ForClass(e) and Matches(e, q)
        else show = e.section == curSec and (stay[e.key] or Visible(e, f)) end
        if show then
            if not q then stay[e.key] = true end
            local k = B.KindKey(e)
            local g = byKind[k]
            if not g then
                g = { kind = k, list = {}, nOn = 0 }
                byKind[k] = g
                groups[#groups + 1] = g
            end
            g.list[#g.list + 1] = e
            on[e] = B.Has(selected, e.key) and true or false
            new[e] = not on[e] and IsNew(e)
            name[e] = B.Name(e) or ""
        end
    end
    for _, g in ipairs(groups) do
        -- (a row holding more than one kind, as the warlock stones: each kind
        -- together, the one with the best you can use first)
        local subBest = {}
        for _, e in ipairs(g.list) do
            local s, lv = B.SubKindKey(e), e.lv <= level and e.lv or 0
            if not subBest[s] or lv > subBest[s] then subBest[s] = lv end
        end
        -- Best first: what you can use before what you can't, the highest level, by name.
        table.sort(g.list, function(a, b)
            local ua, ub = a.lv <= level, b.lv <= level
            if ua ~= ub then return ua end
            if (a.bg or false) ~= (b.bg or false) then return not a.bg end -- (battleground-only after the rest)
            local sa, sb = B.SubKindKey(a), B.SubKindKey(b)
            if sa ~= sb then
                if subBest[sa] ~= subBest[sb] then return subBest[sa] > subBest[sb] end
                return sa < sb
            end
            if a.lv ~= b.lv then return a.lv > b.lv end
            return name[a] < name[b]
        end)
        g.top = g.list[1]
        g.name = B.KindName(g.top)
        -- What they all give (the row says it); when some give more or other
        -- things, each item says its own.
        local shared, gives = {}, Gives(g.top)
        for _, t in ipairs(g.top.tags) do shared[#shared + 1] = t end
        for _, e in ipairs(g.list) do
            if Gives(e) ~= gives then g.mixed = true end
            local has = {}
            for _, t in ipairs(e.tags) do has[t] = true end
            for i = #shared, 1, -1 do if not has[shared[i]] then table.remove(shared, i) end end
        end
        g.gives = Gives({ tags = shared })
        for _, e in ipairs(g.list) do
            if on[e] then g.on = true g.nOn = g.nOn + 1 end
            if new[e] then g.new = true end
            if IsNew(e) then g.fresh = true end -- (new whether or not it's ticked: for the order)
        end
    end
    table.sort(groups, function(a, b)
        if q and a.top.section ~= b.top.section then -- (search results: by type)
            return B.SECTION_ORDER[a.top.section] < B.SECTION_ORDER[b.top.section]
        end
        if (a.fresh or false) ~= (b.fresh or false) then return a.fresh or false end
        if a.top.lv ~= b.top.lv then return a.top.lv > b.top.lv end
        return name[a.top] < name[b.top]
    end)

    local prices = B.HasPrices()
    local y, n = 0, 0
    local function Next()
        n = n + 1
        local r = PickRow(n, child)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -y)
        y = y + 26
        return r
    end
    local function Indent(r, ind)
        r.box:ClearAllPoints()
        r.box:SetPoint("LEFT", COL.tick + ind, 0)
        r.chev:ClearAllPoints()
        r.chev:SetPoint("CENTER", r, "LEFT", COL.tick + ind + 7.5, 0)
        r.icon:ClearAllPoints()
        r.icon:SetPoint("LEFT", COL.icon + ind, 0)
        r.label:ClearAllPoints()
        r.label:SetPoint("LEFT", COL.name + ind, 0)
        r.label:SetWidth(NAME_W - ind)
    end
    local function BagsText(r, bags)
        r.bags:SetText(bags)
        if bags > 0 then r.bags:SetTextColor(UI.TEXT[1], UI.TEXT[2], UI.TEXT[3]) else r.bags:SetTextColor(0.5, 0.5, 0.5) end
    end

    -- An item, under its kind's row (ind: how far in).
    local function Item(e, g, ind)
        local r = Next()
        r.e, r.g = e, nil
        Indent(r, ind or INDENT)
        r.box:Show()
        r.chev:Hide()
        r.sel:SetShown(on[e])
        r.tick:SetShown(on[e])
        r.icon:SetTexture(B.Icon(e))
        local label = name[e]
        if g.mixed and e.lv > level then label = label .. (" |cffff5959(level %d)|r"):format(e.lv)
        elseif new[e] then label = label .. " |cffffd133New|r" end
        r.label:SetText(label)
        if on[e] then r.label:SetTextColor(1, 0.91, 0.66)
        else r.label:SetTextColor(UI.TEXT[1], UI.TEXT[2], UI.TEXT[3]) end
        -- (its kind's row already says what they give: here, the level each
        -- needs; in a row of more than one kind, what this one gives)
        if g.mixed then
            r.gives:SetText(Gives(e))
            r.gives:SetTextColor(1, 1, 1)
        else
            r.gives:SetText(e.lv > 1 and ("Level %d"):format(e.lv) or "Any level")
            if e.lv > level then r.gives:SetTextColor(1, 0.35, 0.35)
            else r.gives:SetTextColor(1, 1, 1) end
        end
        r.lasts:SetText(e.dur and e.dur > 0 and B.FormatDur(e.dur) or "")
        BagsText(r, B.Bags(e))
        local p = prices and B.Price(e) or nil
        r.price:SetText(p and B.Money(p) or (prices and "|cff808080-|r" or ""))
        r:Show()
    end

    -- A kind's own row (or, one in, a part of a kind: PvP Battlegrounds).
    -- Shut, it says what's under it: how many are in the set, anything new,
    -- and how many you have in your bags.
    local function Kind(g, ind)
        local r = Next()
        r.e, r.g = nil, g
        Indent(r, ind or 0)
        r.box:Hide()
        r.chev:Show()
        r.chev:SetOpen(g.open)
        r.icon:SetTexture(B.Icon(g.top))
        local label = g.name
        if not g.open then
            if g.nOn > 0 then label = label .. ("  |cffffe8a8%d in set|r"):format(g.nOn) end
            if g.new then label = label .. "  |cffffd133New|r" end
        end
        r.label:SetText(label)
        r.label:SetTextColor(1, 0.82, 0)
        r.sel:SetShown(not g.open and g.nOn > 0)
        r.gives:SetText(g.gives)
        r.gives:SetTextColor(1, 1, 1)
        -- (how long they last, when they all last as long)
        local dur = g.top.dur or 0
        for _, e in ipairs(g.list) do if (e.dur or 0) ~= dur then dur = 0 end end
        r.lasts:SetText(dur > 0 and B.FormatDur(dur) or "")
        if g.open then
            r.bags:SetText("")
        else
            local bags = 0
            for _, e in ipairs(g.list) do bags = bags + B.Bags(e) end
            BagsText(r, bags)
        end
        r.price:SetText("")
        r:Show()
    end

    -- A type's heading, over its kinds in the search results.
    local nHead = 0
    local function Heading(sec)
        nHead = nHead + 1
        local h = secHeads[nHead]
        if not h then h = UI.Text(child, "GameFontNormalSmall") secHeads[nHead] = h end
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", 4, -(y + 8))
        h:SetText(SECTION_LABEL[sec]:upper())
        h:Show()
        y = y + 26
    end

    local lastSec
    for _, g in ipairs(groups) do
        if q then
            if g.top.section ~= lastSec then Heading(g.top.section) lastSec = g.top.section end
            g.open = not searchShut[g.kind]
        else
            if expanded[g.kind] == nil then expanded[g.kind] = (g.on or g.fresh) and true or false end
            g.open = expanded[g.kind]
        end
        Kind(g)
        if g.open then
            -- Battleground-only items (the draughts, the Combat potions) in a
            -- part of their own at the top, shut until you open it.
            local bg, rest = {}, {}
            for _, e in ipairs(g.list) do
                if e.bg then bg[#bg + 1] = e else rest[#rest + 1] = e end
            end
            if #bg > 0 and #rest > 0 then
                local sub = { kind = "bg|" .. g.kind, name = "PvP Battlegrounds", list = bg, top = bg[1],
                    mixed = g.mixed, gives = "Battlegrounds only", sub = true, nOn = 0 }
                for _, e in ipairs(bg) do
                    if on[e] then sub.nOn = sub.nOn + 1 end
                    if new[e] then sub.new = true end
                end
                if q then sub.open = not searchShut[sub.kind]
                else sub.open = expanded[sub.kind] or false end
                Kind(sub, INDENT)
                if sub.open then
                    for _, e in ipairs(bg) do Item(e, sub, INDENT * 2) end
                end
            else
                rest = g.list
            end
            for _, e in ipairs(rest) do Item(e, g) end
        end
    end
    for i = n + 1, #pickRows do pickRows[i]:Hide() end
    for i = nHead + 1, #secHeads do secHeads[i]:Hide() end
    frame.none:SetText(q and "Nothing matches." or "Nothing here at these levels and buff types.")
    frame.none:SetShown(n == 0)
    child:SetHeight(math.max(y, 30))
end

-- Buff types, in place of the list while they're open: chips per group.
local function PaintChips(child, f)
    for _, r in ipairs(pickRows) do r:Hide() end
    for _, h in ipairs(secHeads) do h:Hide() end
    frame.none:Hide()
    local y, nChip, nHead = 2, 0, 0
    for _, g in ipairs(ns.TagGroups) do
        nHead = nHead + 1
        local h = tagHeads[nHead]
        if not h then h = UI.Text(child, "GameFontDisableSmall") tagHeads[nHead] = h end
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", 0, -(y + 3))
        h:SetText(g.name:upper())
        h:Show()
        local x = 78
        for _, t in ipairs(g.tags) do
            nChip = nChip + 1
            local c = chips[nChip]
            if not c then
                c = CreateFrame("Button", nil, child)
                c:SetHeight(18)
                c.bg = c:CreateTexture(nil, "BACKGROUND")
                c.bg:SetAllPoints()
                UI.GoldEdge(c, 0.3)
                c.text = UI.Text(c, "GameFontHighlightSmall")
                c.text:SetPoint("CENTER")
                c:SetScript("OnClick", function(self)
                    local fl = Filter()
                    fl.exclude[self.tag] = not fl.exclude[self.tag] or nil
                    Sets.Repaint()
                end)
                UI.Tip(c, function(self)
                    GameTooltip:AddLine(ns.TagNames[self.tag] or self.tag)
                    GameTooltip:AddLine(Filter().exclude[self.tag] and "Left out: click to include items with this."
                        or "Included: click to leave out items that only have this.", 0.8, 0.8, 0.8, true)
                end)
                chips[nChip] = c
            end
            c.tag = t
            c.text:SetText(ns.TagNames[t] or t)
            local cw = c.text:GetStringWidth() + 14
            if x + cw > ROW_W - 4 then x = 78 y = y + 22 end
            c:SetWidth(cw)
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", x, -y)
            local out = f.exclude[t]
            c.bg:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], out and 0.04 or 0.28)
            c.text:SetTextColor(out and 0.5 or 1, out and 0.5 or 0.95, out and 0.5 or 0.85)
            c:Show()
            x = x + cw + 4
        end
        y = y + 27
    end
    for i = nChip + 1, #chips do chips[i]:Hide() end
    for i = nHead + 1, #tagHeads do tagHeads[i]:Hide() end
    child:SetHeight(y + 6)
end

local function PaintChooser()
    local p = frame.setPage
    local f = Filter()
    local open = f.tagsOpen and true or false

    p.pickHead:SetText(open and "Buff types" or (search and "Search") or SECTION_LABEL[curSec])
    p.pickHint:SetText(open and "Which buff types every list shows. Click one to leave it out or bring it back."
        or (search and "What matches in every type, whatever your level and buff types. Click one to add it to this set.")
        or (HINT[curSec] or HINT_DEFAULT))
    frame.search:SetShown(not open)
    p.tags:SetText(open and "Done" or "Buff types...")
    p.classDefault:SetShown(open)
    for _, h in ipairs(p.colHeads) do h:SetShown(not open) end
    p.priceHead:SetShown(not open and B.HasPrices())

    local child = frame.pickChild
    if open then
        PaintChips(child, f)
    else
        for _, c in ipairs(chips) do c:Hide() end
        for _, h in ipairs(tagHeads) do h:Hide() end
        PaintRows(child, f)
    end
    frame.pickScroll:SetVerticalScroll(math.min(frame.pickScroll:GetVerticalScroll(),
        math.max(0, child:GetHeight() - frame.pickScroll:GetHeight())))

    -- The bottom row: on to the next type with nothing in it.
    local nxt = not open and not search and NextGap() or nil
    p.next.to = nxt
    if nxt then
        p.next:SetText("Next: " .. SECTION_LABEL[nxt])
        local fs = p.next.GetFontString and p.next:GetFontString()
        p.next:SetWidth(math.max(110, (fs and fs:GetStringWidth() or 100) + 30))
    end
    p.next:SetShown(nxt ~= nil)
end

---------------------------------------------------------------------------
-- A set's page: the frame
---------------------------------------------------------------------------

local function CopyFrom(from)
    if not (selected and from) then return end
    local items, bring, noNeed = {}, {}, {}
    for i, k in ipairs(from.items) do items[i] = k end
    for k, v in pairs(from.bring or {}) do bring[k] = v end
    for k, v in pairs(from.noNeed or {}) do noNeed[k] = v end
    selected.items, selected.bring, selected.lowMin, selected.noNeed = items, bring, from.lowMin, noNeed
    selected.lowFor = B.CopyLowFor(from)
    kit:Print(("%s now has what %s has."):format(selected.name, from.name))
end

local function BuildSetPage(f)
    local p = CreateFrame("Frame", nil, f)
    p:SetAllPoints()
    f.setPage = p

    -- The set's name (Rename swaps in a box), and whether it's in use.
    p.title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    p.title:SetPoint("TOPLEFT", 0, -2)
    p.title:SetJustifyH("LEFT")
    p.title:SetWordWrap(false)
    f.nameBox = UI.TextBox(p, 200, function(text)
        text = strtrim and strtrim(text) or text
        if selected and text ~= "" then selected.name = text end
        if ns.Prep.Repaint then ns.Prep.Repaint() end
    end)
    f.nameBox:SetPoint("TOPLEFT", 0, 0)
    f.nameBox:Hide()
    f.nameBox:HookScript("OnEditFocusLost", function(self)
        self:Hide()
        Sets.Repaint()
    end)
    function f.Rename()
        if not selected then return end
        p.title:Hide()
        p.inUse:Hide()
        p.use:Hide()
        f.nameBox:SetText(selected.name)
        f.nameBox:Show()
        f.nameBox:SetFocus()
        f.nameBox:HighlightText()
    end
    p.inUse = UI.Text(p, "GameFontNormalSmall", "In use now")
    p.inUse:SetTextColor(0.44, 0.82, 0.54)
    p.inUse:SetPoint("LEFT", p.title, "RIGHT", 12, 0)
    p.use = UI.Button(p, "Use now", 70, 20, function()
        if selected then ns.SetActive(kit, selected.id) Sets.Repaint() end
    end)
    p.use:SetPoint("LEFT", p.title, "RIGHT", 10, 0)

    -- Actions, right to left.
    local function Menu(owner, fill)
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(owner, function(_, root) fill(root) end)
        else
            kit:Print("That needs the game's menus, which this client doesn't have.")
        end
    end
    p.more = UI.Button(p, "More...", 66, 22, function(self)
        if not selected then return end
        Menu(self, function(root)
            root:CreateButton("Rename", f.Rename)
            root:CreateButton("Duplicate", function()
                selected = B.CopySet(cdb(), selected)
                Sets.Repaint()
            end)
            root:CreateButton("Delete...", function()
                pending = { kind = "delete" }
                Sets.Repaint()
            end)
        end)
    end)
    p.more:SetPoint("TOPRIGHT", 0, 0)
    UI.Tip(p.more, function()
        GameTooltip:AddLine("Rename, duplicate or delete this set")
        GameTooltip:AddLine("Delete asks first.", 0.8, 0.8, 0.8, true)
    end)
    p.copy = UI.Button(p, "Copy from...", 96, 22, function(self)
        if not selected then return end
        Menu(self, function(root)
            if root.CreateTitle then root:CreateTitle("Make this set the same as") end
            for _, s in ipairs(cdb().sets) do
                if s ~= selected then
                    local from = s
                    root:CreateButton(s.name, function()
                        if Empty(selected) then
                            CopyFrom(from) -- (nothing to lose: no need to ask)
                            Changed()
                        else
                            pending = { kind = "copy", from = from }
                        end
                        Sets.Repaint()
                    end)
                end
            end
        end)
    end)
    p.copy:SetPoint("RIGHT", p.more, "LEFT", -6, 0)
    UI.Tip(p.copy, function()
        GameTooltip:AddLine("Copy from another set")
        GameTooltip:AddLine("Replace what this set tracks, its Shop & Prep counts and its running-low time with another set's.", 0.8, 0.8, 0.8, true)
    end)
    -- (spec: one of B.Specs(), or nil for the everyday fill)
    local function Fill(spec)
        if not selected then return end
        if Empty(selected) then
            selected.items = B.FillItems(PlayerLevel(), spec) -- (nothing to lose: no need to ask)
            selected.lowFor = nil
            Changed()
        else
            pending = { kind = "fill", spec = spec }
        end
        Sets.Repaint()
    end
    p.fill = UI.Button(p, "Fill for...", 84, 22, function(self)
        if not selected then return end
        if not (MenuUtil and MenuUtil.CreateContextMenu) then Fill(nil) return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            if root.CreateTitle then root:CreateTitle("Fill this set for") end
            for _, spec in ipairs(B.Specs()) do
                local sp = spec
                root:CreateButton(sp.name .. " (raid)", function() Fill(sp) end)
            end
            root:CreateButton("Every day (no flask, fewer elixirs)", function() Fill(nil) end)
        end)
    end)
    p.fill:SetPoint("RIGHT", p.copy, "LEFT", -6, 0)
    UI.Tip(p.fill, function()
        GameTooltip:AddLine("Fill this set")
        GameTooltip:AddLine("Put in the best of each type at your level. For a spec: a raid set, with a flask, every offensive elixir the spec wants (they stack), a few defensive ones, a weapon buff, food, and your best healing and mana potions. Every day: the same with no flask and fewer elixirs. Change anything after.", 0.8, 0.8, 0.8, true)
    end)

    p.shop = UI.Button(p, "Shop & Prep", 96, 22, function()
        if selected then ns.Prep.Open(kit, selected.id) end
    end)
    p.shop:SetPoint("RIGHT", p.fill, "LEFT", -6, 0)
    UI.Tip(p.shop, function()
        GameTooltip:AddLine("Shop & Prep")
        GameTooltip:AddLine("What this set needs, what's in your bags and bank, and what to grab.", 0.8, 0.8, 0.8, true)
    end)

    -- The question, in place of the actions: "Delete this set?  [Delete] [Cancel]"
    p.askNo = UI.Button(p, "Cancel", 64, 22, function() pending = nil Sets.Repaint() end)
    p.askNo:SetPoint("TOPRIGHT", 0, 0)
    p.askYes = UI.Button(p, "Delete", 72, 22, function()
        local q = pending
        pending = nil
        if not (q and selected) then Sets.Repaint() return end
        if q.kind == "delete" then
            B.DeleteSet(cdb(), selected)
            selected = cdb().sets[1]
        elseif q.kind == "fill" then
            selected.items = B.FillItems(PlayerLevel(), q.spec)
            selected.lowFor = nil
        elseif q.kind == "copy" and B.SetByID(cdb(), q.from.id) then
            CopyFrom(q.from)
        end
        Sets.Repaint()
        Changed()
    end)
    p.askYes:SetPoint("RIGHT", p.askNo, "LEFT", -6, 0)
    p.askText = UI.Text(p, "GameFontNormalSmall", nil, ORANGE_TEXT)
    p.askText:SetPoint("RIGHT", p.askYes, "LEFT", -10, 0)
    p.askText:SetWidth(380)
    p.askText:SetJustifyH("RIGHT")
    p.askText:SetWordWrap(false)

    -- Where it's used, then running low.
    local fy = 38
    p.used = UI.Text(p, "GameFontHighlightSmall")
    p.used:SetPoint("TOPLEFT", 2, -(fy + 5))
    p.used:SetWordWrap(false)
    p.change = UI.Button(p, "Change", 62, 18, function()
        Go("rules")
    end)
    p.change:SetPoint("LEFT", p.used, "RIGHT", 8, 0)
    UI.Tip(p.change, function() GameTooltip:AddLine("Open the rules for when each set is used.") end)

    -- Running low: a gold label, then - [minutes] + (or type a number).
    -- The - and + go a minute at a time up to 10, then in bigger steps.
    local STEPS = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 20, 25, 30, 40, 50, 60 }
    local function SetLow(v)
        if not selected then return end
        selected.lowMin = math.max(1, math.min(60, v))
        f.lowBox:SetText(selected.lowMin)
        f.lowMinus:SetEnabled(selected.lowMin > 1)
        f.lowPlus:SetEnabled(selected.lowMin < 60)
        Changed()
    end
    local function Step(dir)
        if not selected then return end
        local cur, nxt = selected.lowMin or 5, nil
        if dir > 0 then
            for _, v in ipairs(STEPS) do if v > cur then nxt = v break end end
        else
            for i = #STEPS, 1, -1 do if STEPS[i] < cur then nxt = STEPS[i] break end end
        end
        if nxt then SetLow(nxt) end
    end
    local function LowTip()
        GameTooltip:AddLine("Running low")
        GameTooltip:AddLine("For this set: each set has its own. With less than this left on a buff, it gets a button, with the time left over it. At zero the button turns orange.",
            0.8, 0.8, 0.8, true)
        GameTooltip:AddLine("An item can have a time of its own: click its time beside it under In this set.", 0.8, 0.8, 0.8, true)
    end
    local l2 = UI.Text(p, "GameFontHighlightSmall", "min left")
    l2:SetPoint("TOPRIGHT", 0, -(fy + 5))
    f.lowPlus = UI.Button(p, "+", 24, 20, function() Step(1) end)
    f.lowPlus:SetPoint("RIGHT", l2, "LEFT", -6, 0)
    f.lowBox = UI.NumberBox(p, 30, SetLow)
    f.lowBox:SetPoint("RIGHT", f.lowPlus, "LEFT", -2, 0)
    f.lowMinus = UI.Button(p, "-", 24, 20, function() Step(-1) end)
    f.lowMinus:SetPoint("RIGHT", f.lowBox, "LEFT", -2, 0)
    local l1 = UI.Text(p, "GameFontNormal", "Running low at")
    l1:SetPoint("RIGHT", f.lowMinus, "LEFT", -8, 0)
    local l1Tip = CreateFrame("Frame", nil, p)
    l1Tip:SetAllPoints(l1)
    l1Tip:EnableMouse(true)
    UI.Tip(l1Tip, LowTip)
    UI.Tip(f.lowBox, LowTip)
    UI.Tip(f.lowMinus, LowTip)
    UI.Tip(f.lowPlus, LowTip)

    local rule = UI.Line(p, 0.25)
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 0, -(fy + 30))
    rule:SetPoint("TOPRIGHT", 0, -(fy + 30))

    -- Left pane: in this set.
    p.sumLabel = UI.Text(p, "GameFontDisableSmall", "IN THIS SET")
    p.sumLabel:SetPoint("TOPLEFT", 4, -(PANE_TOP + 4))
    p.sumCost = UI.Text(p, "GameFontHighlightSmall")
    p.sumCost:SetPoint("TOPRIGHT", p, "TOPLEFT", SUM_W - 6, -(PANE_TOP + 4))
    local costTip = CreateFrame("Frame", nil, p)
    costTip:SetPoint("TOPLEFT", p.sumCost, "TOPLEFT", -4, 4)
    costTip:SetPoint("BOTTOMRIGHT", p.sumCost, "BOTTOMRIGHT", 4, -4)
    costTip:EnableMouse(true)
    UI.Tip(costTip, function()
        GameTooltip:AddLine("One of each")
        GameTooltip:AddLine(p.sumCost.all and "What one of everything in this set costs, from Auctionator's last scan."
            or "What one of each costs, from Auctionator's last scan. A \"+\" means it has no price for some.", 0.8, 0.8, 0.8, true)
    end)
    local ssf, schild = UI.Scroll(p, SUM_W - 4, PAGE_H - (PANE_TOP + 22))
    ssf:SetPoint("TOPLEFT", 0, -(PANE_TOP + 22))
    f.sumChild = schild
    UI.VLine(p, SUM_W + 12, PANE_TOP + 2, 0)

    -- Right pane: the chooser. Its heading, with the buff types on its right.
    p.pickHead = UI.Text(p, "GameFontNormalLarge")
    p.pickHead:SetPoint("TOPLEFT", PICK_X, -(PANE_TOP + 2))
    p.tags = UI.Button(p, "Buff types...", 96, 20, function()
        local fl = Filter()
        fl.tagsOpen = not fl.tagsOpen or nil
        Sets.Repaint()
    end)
    p.tags:SetPoint("TOPRIGHT", 0, -PANE_TOP)
    UI.Tip(p.tags, function()
        GameTooltip:AddLine("Buff types")
        GameTooltip:AddLine("Which buff types the lists show. Starts with your class's usual ones.", 0.8, 0.8, 0.8, true)
    end)
    p.classDefault = UI.Button(p, "Class default", 90, 20, function()
        Filter().exclude = B.DefaultExcludes()
        Sets.Repaint()
    end)
    p.classDefault:SetPoint("RIGHT", p.tags, "LEFT", -6, 0)
    UI.Tip(p.classDefault, function() GameTooltip:AddLine("Buff types back to your class's usual ones.") end)
    p.pickHint = UI.Text(p, "GameFontDisableSmall")
    p.pickHint:SetPoint("TOPLEFT", PICK_X, -(PANE_TOP + 24))
    p.pickHint:SetWidth(PICK_W)
    p.pickHint:SetWordWrap(false)

    -- Filters.
    local fr = PANE_TOP + 42
    -- Search every type: the filter row's right.
    f.search = UI.TextBox(p, 180)
    f.search:SetPoint("TOPRIGHT", -2, -fr)
    f.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    f.search:SetScript("OnTextChanged", function(self)
        local t = self:GetText() or ""
        t = (strtrim and strtrim(t) or t):lower()
        local was = search
        search = t ~= "" and t or nil
        if search ~= was then Wipe(searchShut) end
        self.hint:SetShown(t == "" and not self:HasFocus())
        self.clear:SetShown(t ~= "")
        Sets.Repaint()
    end)
    f.search:HookScript("OnEditFocusGained", function(self) self.hint:Hide() end)
    f.search:HookScript("OnEditFocusLost", function(self) self.hint:SetShown((self:GetText() or "") == "") end)
    f.search.hint = UI.Text(f.search, "GameFontDisableSmall", "Search every type")
    f.search.hint:SetPoint("LEFT", 7, 0)
    f.search.clear = CreateFrame("Button", nil, f.search)
    f.search.clear:SetSize(18, 18)
    f.search.clear:SetPoint("RIGHT", -2, 0)
    f.search.clear.text = UI.Text(f.search.clear, "GameFontDisable", "x")
    f.search.clear.text:SetPoint("CENTER", 0, 1)
    f.search.clear:SetScript("OnClick", function() f.search:SetText("") f.search:ClearFocus() end)
    f.search.clear:Hide()
    f.search:SetTextInsets(6, 20, 0, 0)
    UI.Tip(f.search, function()
        GameTooltip:AddLine("Search every type")
        GameTooltip:AddLine("By name, by kind (\"Fortitude\") or by what it gives (\"Stamina\"). Shows matches from every type, whatever your level and buff types.", 0.8, 0.8, 0.8, true)
    end)

    p.usable = UI.Check(p, "My level only", function(on) Filter().usable = on Sets.Repaint() end)
    p.usable:SetPoint("TOPLEFT", PICK_X + 2, -(fr + 2))
    UI.Tip(p.usable, function()
        GameTooltip:AddLine("My level only")
        GameTooltip:AddLine("Hide items above your level. Off: pick a level range.", 0.8, 0.8, 0.8, true)
    end)
    -- (the level range, only with "My level only" off)
    p.levels = CreateFrame("Frame", nil, p)
    p.levels:SetSize(130, 20)
    p.levels:SetPoint("LEFT", p.usable.label, "RIGHT", 12, 0)
    local lv = UI.Text(p.levels, "GameFontHighlightSmall", "Levels")
    lv:SetPoint("LEFT", 0, 0)
    f.from = UI.NumberBox(p.levels, 30, function(v) Filter().from = math.max(1, math.min(60, v)) Sets.Repaint() end)
    f.from:SetPoint("LEFT", lv, "RIGHT", 6, 0)
    local to = UI.Text(p.levels, "GameFontHighlightSmall", "to")
    to:SetPoint("LEFT", f.from, "RIGHT", 5, 0)
    f.to = UI.NumberBox(p.levels, 30, function(v) Filter().to = math.max(1, math.min(60, v)) Sets.Repaint() end)
    f.to:SetPoint("LEFT", to, "RIGHT", 5, 0)

    -- Column headings, over the list.
    p.colHeads = {}
    local function Col(text, x, right)
        local t = UI.Text(p, "GameFontNormalSmall", text, UI.DIM)
        if right then
            t:SetPoint("TOPRIGHT", p, "TOPLEFT", PICK_X + COL.bags, -(LIST_TOP - 18))
        else
            t:SetPoint("TOPLEFT", PICK_X + x, -(LIST_TOP - 18))
        end
        p.colHeads[#p.colHeads + 1] = t
    end
    Col("Name", COL.name)
    Col("Gives", COL.gives)
    Col("Lasts", COL.lasts)
    Col("Bags", 0, true)
    p.priceHead = UI.Text(p, "GameFontNormalSmall", "Each", UI.DIM)
    p.priceHead:SetPoint("TOPRIGHT", p, "TOPLEFT", PICK_X + ROW_W - 6, -(LIST_TOP - 18))
    local priceTip = CreateFrame("Frame", nil, p)
    priceTip:SetAllPoints(p.priceHead)
    priceTip:EnableMouse(true)
    UI.Tip(priceTip, function()
        GameTooltip:AddLine("Each")
        GameTooltip:AddLine("What one costs on the auction house, from Auctionator's last scan.", 0.8, 0.8, 0.8, true)
    end)
    local rule2 = UI.Line(p, 0.25)
    rule2:SetHeight(1)
    rule2:SetPoint("TOPLEFT", PICK_X, -(LIST_TOP - 4))
    rule2:SetPoint("TOPRIGHT", 0, -(LIST_TOP - 4))

    local csf, cchild = UI.Scroll(p, ROW_W, PAGE_H - LIST_TOP - FOOT_H)
    csf:SetPoint("TOPLEFT", PICK_X, -LIST_TOP)
    f.pickScroll, f.pickChild = csf, cchild
    f.none = UI.Text(cchild, "GameFontDisableSmall", "Nothing here at these levels and buff types.")
    f.none:SetPoint("TOPLEFT", 4, -8)

    -- The bottom row.
    local rule3 = UI.Line(p, 0.2)
    rule3:SetHeight(1)
    rule3:SetPoint("BOTTOMLEFT", PICK_X, FOOT_H - 4)
    rule3:SetPoint("BOTTOMRIGHT", 0, FOOT_H - 4)
    p.next = UI.Button(p, "Next", 130, 22, function(self)
        if self.to then Pick(self.to) end
    end)
    p.next:SetPoint("BOTTOMRIGHT", 0, 0)
    UI.Tip(p.next, function(self)
        if not self.to then return end
        GameTooltip:AddLine(("This set has no %s yet."):format(SECTION_LABEL[self.to]:lower()))
    end)
end

local function PaintSetPage()
    local p = frame.setPage
    local f = Filter()
    local has = selected ~= nil
    if frame.nameBox:IsShown() then
        p.title:Hide()
    else
        p.title:SetText(has and selected.name or "")
        p.title:SetWidth(math.min(230, p.title:GetStringWidth() + 2))
        p.title:Show()
    end
    local inUse = has and cdb().active == selected.id
    local naming = frame.nameBox:IsShown()
    p.inUse:SetShown(inUse and not naming)
    p.use:SetShown(has and not inUse and not naming)

    -- The actions, or the question waiting on them.
    if pending and pending.kind == "copy" and not B.SetByID(cdb(), pending.from.id) then pending = nil end
    local asking = has and pending ~= nil
    p.shop:SetShown(not asking)
    p.fill:SetShown(not asking)
    p.copy:SetShown(not asking)
    p.more:SetShown(not asking)
    p.askText:SetShown(asking)
    p.askYes:SetShown(asking)
    p.askNo:SetShown(asking)
    p.copy:SetEnabled(has and #cdb().sets > 1)
    if asking then
        if pending.kind == "delete" then
            local used = UsedIn(selected)
            p.askText:SetText(#used > 0 and ("Delete this set? These rules stop switching: %s."):format(table.concat(used, ", "))
                or "Delete this set?")
            p.askYes:SetText("Delete")
        elseif pending.kind == "fill" then
            p.askText:SetText(("Replace everything in this set with the best for %s?"):format(
                pending.spec and pending.spec.name or "every day"))
            p.askYes:SetText("Replace")
        else
            p.askText:SetText(("Replace everything in this set with what %s has?"):format(pending.from.name))
            p.askYes:SetText("Replace")
        end
    end

    if has then
        local used = UsedIn(selected)
        p.used:SetText(#used > 0 and ("|cffb3a891Used in|r  " .. table.concat(used, ", ")) or "|cffb3a891No rule uses this set yet|r")
        p.used:SetWidth(math.min(380, p.used:GetStringWidth() + 2))
    else
        p.used:SetText("")
    end
    p.change:SetShown(has)

    p.usable:SetChecked(f.usable)
    p.levels:SetShown(not f.usable and not f.tagsOpen)
    p.usable:SetShown(not f.tagsOpen)
    frame.from:SetText(f.from)
    frame.to:SetText(f.to)
    local low = has and selected.lowMin or 5
    frame.lowBox:SetText(low)
    frame.lowMinus:SetEnabled(has and low > 1)
    frame.lowPlus:SetEnabled(has and low < 60)
    if has then
        if not curSec then curSec = FirstGap() end
        PaintSummary()
        PaintChooser()
    else
        frame.sumChild:SetHeight(1)
        frame.pickChild:SetHeight(1)
    end
end

---------------------------------------------------------------------------
-- The rules page
---------------------------------------------------------------------------

local function SetChoices(none)
    return function()
        local list = { { 0, none } }
        for _, s in ipairs(cdb().sets) do list[#list + 1] = { s.id, s.name } end
        return list
    end
end

local function BuildRulesPage(f)
    local p = CreateFrame("Frame", nil, f)
    p:SetAllPoints()
    p:Hide()
    f.rulesPage = p
    f.pickers = {}

    local t = p:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    t:SetPoint("TOPLEFT", 0, -2)
    t:SetText("When sets are used")
    p.auto = UI.Check(p, "Switch sets by where you are", function(on)
        kit.db.autoSwitch = on
        if on and ns.AutoSwitch then ns.AutoSwitch(kit, true) end
    end)
    p.auto:SetPoint("TOPLEFT", 2, -40)
    p.auto.label:SetFontObject("GameFontHighlight")
    local d = UI.Text(p, "GameFontDisableSmall", "The kit picks the set for you when you zone in. You can still switch by hand from the kit's right-click menu.")
    d:SetPoint("TOPLEFT", 24, -62)
    d:SetWidth(MID_W - 24)
    local rule = UI.Line(p, 0.25)
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 0, -84)
    rule:SetPoint("TOPRIGHT", 0, -84)

    local colW = math.floor((MID_W - 40) / 2)
    local function Row(x, y, label, choices, current, pick)
        local l = UI.Text(p, "GameFontHighlight", label)
        l:SetPoint("TOPLEFT", x, -(y + 5))
        local pk = UI.Picker(p, 180, choices, current, pick)
        pk:SetHeight(22)
        pk:SetPoint("TOPRIGHT", p, "TOPLEFT", x + colW, -y)
        f.pickers[#f.pickers + 1] = pk
    end

    local y = 100
    local h1 = UI.Heading(p, "Where you are", colW)
    h1:SetPoint("TOPLEFT", 0, -y)
    for i, sit in ipairs(B.SITUATIONS) do
        local key = sit.key
        Row(0, y + 30 + (i - 1) * 32, sit.name, SetChoices("Don't change"),
            function() return cdb().auto[key] or 0 end,
            function(v)
                cdb().auto[key] = (v ~= 0) and v or nil
                if ns.AutoSwitch then ns.AutoSwitch(kit, true) end
                PaintList() -- (where each set is used shows under its name)
            end)
    end

    local x2 = colW + 40
    local h2 = UI.Heading(p, "A different set for one raid", colW)
    h2:SetPoint("TOPLEFT", x2, -y)
    for i, raid in ipairs(B.RAIDS) do
        local id = raid.key
        Row(x2, y + 30 + (i - 1) * 32, RaidName(raid), SetChoices("Same as Raids"),
            function() return cdb().raidSets[id] or 0 end,
            function(v)
                cdb().raidSets[id] = (v ~= 0) and v or nil
                if ns.AutoSwitch then ns.AutoSwitch(kit, true) end
                PaintList()
            end)
    end
    local note = UI.Text(p, "GameFontDisableSmall", "Leave a raid on \"Same as Raids\" to use the set from the Raids rule.")
    note:SetPoint("TOPLEFT", x2, -(y + 30 + #B.RAIDS * 32 + 6))
    note:SetWidth(colW)
end

---------------------------------------------------------------------------
-- The group buffs page
---------------------------------------------------------------------------

local function BuildGroupPage(f)
    local p = CreateFrame("Frame", nil, f)
    p:SetAllPoints()
    p:Hide()
    f.groupPage = p
    ns.Group.BuildPage(p, kit, PAGE_W, PAGE_H)
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------

-- Filled in by Kit Core as it makes the settings window (Kit.lua's
-- optionsOwn): the list's top part, and the two pages.
local function Build(k, o)
    kit, own = k, o
    local f = own.page
    frame = f

    local g = UI.Text(own.nav, "GameFontDisableSmall", "SETS")
    g:SetPoint("TOPLEFT", 2, -2)
    f.newSet = UI.Button(own.nav, "+ New set", own.navW, 22, function()
        local s = B.NewSet(cdb(), "New set")
        curSec = ORDER[1] -- (a new set is filled in order: Next walks the types)
        Filter().tagsOpen = nil
        Go("set", s)
        own.InSight(listRows[#cdb().sets].listY, 39)
        f.Rename()
    end)
    f.rulesRow = UI.NavRow(own.nav, own.navW, 24)
    f.rulesRow.text:SetText("When sets are used")
    f.rulesRow:SetScript("OnClick", function() Go("rules") end)
    f.navLine = UI.Line(own.nav, 0.2)
    f.navLine:SetSize(own.navW, 1)
    f.groupHead = UI.Text(own.nav, "GameFontDisableSmall", "GROUP")
    f.groupRow = UI.NavRow(own.nav, own.navW, 24)
    f.groupRow.text:SetText("Group buffs")
    f.groupRow:SetScript("OnClick", function() Go("group") end)
    f.groupLine = UI.Line(own.nav, 0.2)
    f.groupLine:SetSize(own.navW, 1)

    BuildSetPage(f)
    BuildRulesPage(f)
    BuildGroupPage(f)

    -- (the page came or went: light the list to match)
    own.OnChange = function() Sets.Repaint() end
    own.nav:SetScript("OnShow", function() Sets.Repaint() end) -- (the window opened)
    f:SetScript("OnHide", function()
        pending = nil
        f.nameBox:ClearFocus()
        cdb().seenLevel = PlayerLevel() -- (New marks are for levels you hadn't seen the page at)
        if ns.kit then ns.kit:PaintAll() end
    end)
end

-- For Kit.lua: the settings window's size, where its place is kept (the old
-- sets panel's, so it opens where that did), and the page in it.
Sets.OWN = { w = W, h = H, nav = NAV_W, pos = "setsPos", Build = Build }

function Sets.Repaint()
    if not (own and own.frame:IsShown()) then return end
    local c = cdb()
    if not selected or not B.SetByID(c, selected.id) then
        selected = B.Active(c) or c.sets[1]
        pending = nil
    end
    PaintList()
    if not own.IsOn() then return end
    frame.setPage:SetShown(page == "set")
    frame.rulesPage:SetShown(page == "rules")
    frame.groupPage:SetShown(page == "group")
    if page == "set" then
        PaintSetPage()
    elseif page == "group" then
        ns.Group.PaintPage()
    else
        frame.rulesPage.auto:SetChecked(kit.db.autoSwitch and true or false)
        for _, p in ipairs(frame.pickers) do p:Refresh() end
    end
end

-- Open the settings window at a set's page: the set with this id, or (nil)
-- the one in use.
function Sets.Open(k, id)
    kit = k or ns.kit
    if not kit.cdb or not kit.cdb.sets then return end
    if not kit.optionsUI then
        kit:OpenOptions() -- (makes it; says why in chat if it can't)
        if not kit.optionsUI then return end
    end
    if not own then
        kit:Print("The sets need Kit Core v45 or newer.")
        return
    end
    Filter().tagsOpen = nil
    expandedFor, stayFor = nil, nil -- (each time it opens, kinds start open or shut by what the set holds)
    search = nil
    frame.search:SetText("")
    Go("set", id and B.SetByID(cdb(), id) or B.Active(cdb()))
    if selected then
        for _, r in ipairs(listRows) do if r.set == selected and r:IsShown() then own.InSight(r.listY, 39) end end
    end
end

-- The kit's Sets button, /cm sets: shut the window if a set is what it's showing.
function Sets.Toggle(k)
    if own and own.frame:IsShown() and own.IsOn() then own.frame:Hide() return end
    Sets.Open(k)
end

function Sets.Show(k) Sets.Open(k) end

-- Open the settings window at the group buffs page (/cm group).
function Sets.OpenGroup(k)
    kit = k or ns.kit
    if not kit.cdb or not kit.cdb.sets then return end
    if not kit.optionsUI then
        kit:OpenOptions()
        if not kit.optionsUI then return end
    end
    if not own then
        kit:Print("The group buffs page needs Kit Core v45 or newer.")
        return
    end
    Go("group")
end
