local _, ns = ...

---------------------------------------------------------------------------
-- Consumables Manager: buffs other players cast on you (group buffs).
--
-- In a party or raid, a buff you want shows when it's missing or running
-- low, and only when someone in the group can cast it: no priest, no
-- Fortitude. You count too (a mage's own Arcane Intellect shows).
-- Paladins: each one gives you one blessing, so with two paladins you look
-- for the first two of the blessings you've ticked, in your order.
-- Divine Spirit is a talent: it shows once you've seen a priest's on someone
-- in the group (or you're a priest who knows it).
--
-- Settings are account-wide (kit.db.group), not per set.
-- Clicking a missing one asks for every missing group buff in party or raid
-- chat (the button is a macro: sending chat is protected), once every 20
-- seconds at most out of combat.
--
-- Everything goes by spell ID and class token (never names), so it works in
-- any client language. The chat line names the buffs in the client's own
-- language.
---------------------------------------------------------------------------

local G = {}
ns.Group = G
local B = ns.B

local Sealed = function(v) return type(issecretvalue) == "function" and issecretvalue(v) end

-- Every rank of the single-target and group versions (the group one sits in
-- the same slot, so either counts). Spell IDs from the Talents Forever export
-- (beta 1.60.1).
G.BUFFS = {
    { key = "fortitude", from = "PRIEST", on = true, n = "Power Word: Fortitude", note = "Prayer of Fortitude counts too.",
      ids = { 1243, 1244, 1245, 2791, 10937, 10938, 21562, 21564 } },
    { key = "spirit", from = "PRIEST", on = true, talent = true, n = "Divine Spirit",
      note = "A talent: shows once a priest in your group has cast it.",
      ids = { 14752, 14818, 14819, 27841, 27681 } },
    { key = "shadowprot", from = "PRIEST", on = false, n = "Shadow Protection",
      ids = { 976, 10957, 10958, 27683 } },
    { key = "mark", from = "DRUID", on = true, n = "Mark of the Wild", note = "Gift of the Wild counts too.",
      ids = { 1126, 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850 } },
    { key = "thorns", from = "DRUID", on = false, n = "Thorns", note = "Usually only for tanks.",
      ids = { 467, 782, 1075, 8914, 9756, 9910 } },
    { key = "intellect", from = "MAGE", on = true, n = "Arcane Intellect", note = "Arcane Brilliance counts too.",
      ids = { 1459, 1460, 1461, 10156, 10157, 23028 } },
    { key = "amplify", from = "MAGE", on = false, n = "Amplify Magic",
      ids = { 1008, 8455, 10169, 10170 } },
    { key = "dampen", from = "MAGE", on = false, n = "Dampen Magic",
      ids = { 604, 8450, 8451, 10173, 10174 } },
}
-- (Greater Blessings count for the plain ones)
G.BLESS = {
    kings  = { key = "kings", from = "PALADIN", n = "Blessing of Kings", ids = { 20217, 25898 } },
    wisdom = { key = "wisdom", from = "PALADIN", n = "Blessing of Wisdom",
               ids = { 19742, 19850, 19852, 19853, 19854, 25290, 25894, 25918 } },
    might  = { key = "might", from = "PALADIN", n = "Blessing of Might",
               ids = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 25782, 25916 } },
}
G.BLESS_ORDER = { "kings", "wisdom", "might" }
G.CLASSES = { "PRIEST", "DRUID", "MAGE" } -- (the page's sections, before the paladins')
G.MAX = #G.BUFFS + #G.BLESS_ORDER

local CLASS_EN = { PRIEST = "Priest", DRUID = "Druid", MAGE = "Mage", PALADIN = "Paladin" }
local CLASS_RGB = { PRIEST = { 1, 1, 1 }, DRUID = { 1, 0.49, 0.04 }, MAGE = { 0.41, 0.8, 0.94 }, PALADIN = { 0.96, 0.55, 0.73 } }
local ASK_GAP = 20

function G.ClassName(token)
    local t = LOCALIZED_CLASS_NAMES_MALE
    return (t and t[token]) or CLASS_EN[token] or token
end

function G.ClassColor(token)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    if c and c.r then return { c.r, c.g, c.b } end
    return CLASS_RGB[token] or { 1, 1, 1 }
end

function G.Name(def)
    local id = def.ids[1]
    local n = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    return n or def.n
end

function G.Icon(def)
    local id = def.ids[1]
    return (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)) or 134400
end

---------------------------------------------------------------------------
-- Settings (kit.db.group, account-wide)
---------------------------------------------------------------------------

local DEFAULTS = { on = true, party = true, raid = true, zone = true, low = 3, place = "need", ask = true }

function G.DB(kit)
    local db = kit.db
    db.group = type(db.group) == "table" and db.group or {}
    local g = db.group
    for k, v in pairs(DEFAULTS) do if g[k] == nil then g[k] = v end end
    g.want = type(g.want) == "table" and g.want or {}
    for _, b in ipairs(G.BUFFS) do if g.want[b.key] == nil then g.want[b.key] = b.on end end
    g.bless = type(g.bless) == "table" and g.bless or {}
    for _, k in ipairs(G.BLESS_ORDER) do if g.bless[k] == nil then g.bless[k] = true end end
    -- The order: every blessing once, ticked ones first.
    local order, seen = {}, {}
    for _, k in ipairs(type(g.order) == "table" and g.order or {}) do
        if G.BLESS[k] and not seen[k] then order[#order + 1], seen[k] = k, true end
    end
    for _, k in ipairs(G.BLESS_ORDER) do if not seen[k] then order[#order + 1] = k end end
    g.order = order
    return g
end

-- Ticked blessings first (in their order), then the rest.
function G.Tidy(g)
    local on, off = {}, {}
    for _, k in ipairs(g.order) do
        if g.bless[k] then on[#on + 1] = k else off[#off + 1] = k end
    end
    for _, k in ipairs(off) do on[#on + 1] = k end
    g.order = on
end

---------------------------------------------------------------------------
-- Who's in the group
---------------------------------------------------------------------------

local function Str(v) if v == nil or Sealed(v) then return nil end return v end

local function InstanceOf(unit)
    if not UnitPosition then return nil end
    local ok, _, _, _, inst = pcall(UnitPosition, unit)
    return ok and Str(inst) or nil
end

local function IsMe(unit)
    local ok, me = pcall(UnitIsUnit, unit, "player")
    return ok and Str(me) and true or false
end

-- Whether a group member is where you are (in the raid's roster: their zone;
-- in a party: the same instance). Not sure: they count.
local function Here(unit, raidIndex)
    if raidIndex and GetRaidRosterInfo then
        local ok, _, _, _, _, _, _, zone = pcall(GetRaidRosterInfo, raidIndex)
        zone = ok and Str(zone) or nil
        local mine = GetRealZoneText and Str(GetRealZoneText())
        if zone and mine and zone ~= "" and mine ~= "" then return zone == mine end
    end
    local a, b = InstanceOf(unit), InstanceOf("player")
    if a and b then return a == b end
    return true
end

local function ClassOf(unit)
    local ok, _, token = pcall(UnitClass, unit)
    token = ok and Str(token) or nil
    return type(token) == "string" and token or nil
end

-- "raid", "party" or nil, and who can cast what: { [class token] = { names } }
-- (you included). zone: only those where you are.
function G.Roster(zone)
    local mode
    if IsInRaid and IsInRaid() then mode = "raid"
    elseif IsInGroup and IsInGroup() then mode = "party"
    else return nil, {} end
    local casters = {}
    local function Add(token, name)
        if not token then return end
        local l = casters[token] or {}
        casters[token] = l
        l[#l + 1] = name or "?"
    end
    Add(ClassOf("player"), Str(UnitName("player")))
    local units = {}
    if mode == "raid" then
        local n = (GetNumGroupMembers and GetNumGroupMembers()) or 0
        for i = 1, n do units[#units + 1] = { "raid" .. i, i } end
    else
        local n = (GetNumSubgroupMembers and GetNumSubgroupMembers()) or 0
        for i = 1, n do units[#units + 1] = { "party" .. i } end
    end
    for _, u in ipairs(units) do
        local unit = u[1]
        if UnitExists(unit) and not IsMe(unit) and (not UnitIsConnected or Str(UnitIsConnected(unit)) ~= false)
            and (not zone or Here(unit, u[2])) then
            Add(ClassOf(unit), Str(UnitName(unit)))
        end
    end
    return mode, casters
end

---------------------------------------------------------------------------
-- What's on you
---------------------------------------------------------------------------

-- Seconds left (true: doesn't run out), or false when it's not on you.
function G.Left(def)
    local best
    for _, id in ipairs(def.ids) do
        local exp = B.auras[id]
        if exp then
            if exp == 0 then return true end
            local left = exp - GetTime()
            if left > 0 and (not best or left > best) then best = left end
        end
    end
    return best or false
end

-- Divine Spirit: seen on you or someone in the group, or you know it yourself.
G.spiritSeen = false
local spiritIDs = {}
for _, b in ipairs(G.BUFFS) do if b.key == "spirit" then for _, id in ipairs(b.ids) do spiritIDs[id] = true end end end

local function KnowsSpirit()
    if not IsPlayerSpell then return false end
    for id in pairs(spiritIDs) do
        local ok, known = pcall(IsPlayerSpell, id)
        if ok and Str(known) then return true end
    end
    return false
end

-- A look over the group's buffs for a priest's Divine Spirit. Out of combat
-- (the game hides others' buffs in a fight), and only until it's been seen.
function G.LookForSpirit()
    if G.spiritSeen or (InCombatLockdown and InCombatLockdown()) then return end
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
    local units = { "player" }
    if IsInRaid and IsInRaid() then
        for i = 1, (GetNumGroupMembers() or 0) do units[#units + 1] = "raid" .. i end
    elseif IsInGroup and IsInGroup() then
        for i = 1, (GetNumSubgroupMembers() or 0) do units[#units + 1] = "party" .. i end
    end
    for _, unit in ipairs(units) do
        if UnitExists(unit) then
            for i = 1, 40 do
                local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
                if not ok or not a or Sealed(a) then break end
                local id = a.spellId
                if id and not Sealed(id) and spiritIDs[id] then G.spiritSeen = true return end
            end
        end
    end
end

---------------------------------------------------------------------------
-- What shows
---------------------------------------------------------------------------

-- Every group buff you'd look for now: { def, from, who, st ("ok", "low",
-- "missing"), left }, in the page's order. And the mode and the casters.
function G.Expected(kit)
    local g = G.DB(kit)
    local out = {}
    if not g.on then return out end
    local mode, casters = G.Roster(g.zone)
    if not mode or not g[mode] then return out, mode, casters end
    if not casters.PRIEST then G.spiritSeen = false end
    for id in pairs(spiritIDs) do if B.auras[id] then G.spiritSeen = true end end
    local function Add(def)
        local left = G.Left(def)
        local st = "ok"
        if left == false then st = "missing"
        elseif left ~= true and left < (g.low or 3) * 60 then st = "low" end
        out[#out + 1] = { def = def, from = def.from, who = casters[def.from], st = st, left = left }
    end
    for _, b in ipairs(G.BUFFS) do
        if g.want[b.key] and casters[b.from] and (not b.talent or G.spiritSeen or KnowsSpirit()) then Add(b) end
    end
    local pals = casters.PALADIN and #casters.PALADIN or 0
    local taken = 0
    for _, k in ipairs(g.order) do
        if taken >= pals then break end
        if g.bless[k] then
            Add(G.BLESS[k])
            taken = taken + 1
        end
    end
    return out, mode, casters
end

-- Just the ones that need something: missing, then running low.
function G.Needed(kit)
    local all, mode, casters = G.Expected(kit)
    local out = {}
    for _, x in ipairs(all) do if x.st == "missing" then out[#out + 1] = x end end
    for _, x in ipairs(all) do if x.st == "low" then out[#out + 1] = x end end
    return out, all, mode, casters
end

---------------------------------------------------------------------------
-- Asking for them
---------------------------------------------------------------------------

local function Join(list)
    if #list <= 1 then return list[1] or "" end
    return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end

function G.Channel()
    if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
        and not (LE_PARTY_CATEGORY_HOME and IsInGroup(LE_PARTY_CATEGORY_HOME)) then return "INSTANCE_CHAT" end
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
    return nil
end

G.lastAsk = nil -- GetTime() of the last ask (a click, out of combat)

-- The line it asks with: every missing group buff, plus the one clicked if
-- it's only running low.
function G.AskText(kit, clicked)
    local names, seen = {}, {}
    local list = G.Needed(kit)
    for _, x in ipairs(list) do
        if x.st == "missing" or (clicked and x.def == clicked.def) then
            if not seen[x.def] then seen[x.def] = true names[#names + 1] = G.Name(x.def) end
        end
    end
    if #names == 0 then return nil end
    return ("Could I get %s, please?"):format(Join(names))
end

-- The button's macro: the line, to party, raid or instance chat. Sending
-- chat is protected in Forever (addon code calling SendChatMessage is
-- blocked), so the button sends it as a macro, as /raid in a macro of your
-- own would. nil: nothing to ask, asking off, or asked under ASK_GAP ago.
local SLASH = { RAID = "/raid", PARTY = "/p", INSTANCE_CHAT = "/i" }
function G.AskMacro(kit, clicked)
    if not G.DB(kit).ask then return nil end
    if G.lastAsk and GetTime() - G.lastAsk < ASK_GAP then return nil end
    local channel = G.Channel()
    local text = channel and G.AskText(kit, clicked)
    if not text then return nil end
    return SLASH[channel] .. " " .. text
end
G.ASK_GAP = ASK_GAP

---------------------------------------------------------------------------
-- The settings page (its own place in the settings window's list, under
-- GROUP: Sets.lua puts it there)
---------------------------------------------------------------------------

local page = {}  -- the page's parts
local kitRef

local function Changed()
    if not kitRef then return end
    if ns.CheckState then ns.CheckState(kitRef) end
    G.PaintPage()
end

-- A gold arrow button, pointing up or down.
local function Arrow(parent, up, fn)
    local UI = ns.UI
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(22, 20)
    UI.Well(b, 0.7)
    local t = b:CreateTexture(nil, "OVERLAY")
    t:SetSize(11, 11)
    t:SetPoint("CENTER")
    t:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    t:SetVertexColor(UI.BRIGHT[1], UI.BRIGHT[2], UI.BRIGHT[3])
    if up then t:SetTexCoord(0, 1, 1, 0) end
    b.arrow = t
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(UI.GOLD[1], UI.GOLD[2], UI.GOLD[3], 0.12)
    b:SetScript("OnClick", fn)
    function b:SetOn(on)
        self:SetEnabled(on)
        self:SetAlpha(on and 1 or 0.3)
    end
    return b
end

function G.BuildPage(p, kit, w, h)
    local UI = ns.UI
    kitRef = kit
    local LEFT_W, RIGHT_X = 470, 494
    local RIGHT_W = w - RIGHT_X
    local title = p:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", 0, -2)
    title:SetText("Group buffs")
    local sub = UI.Text(p, "GameFontDisableSmall", "For every set and character. Shows only what someone in your group can cast.")
    sub:SetPoint("TOPLEFT", 0, -30)
    sub:SetWidth(w)
    local rule = UI.Line(p, 0.25)
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 0, -48)
    rule:SetPoint("TOPRIGHT", 0, -48)

    local sf, c = UI.Scroll(p, LEFT_W, h - 58)
    sf:SetPoint("TOPLEFT", 0, -58)
    c:SetWidth(LEFT_W)
    page.scroll, page.child = sf, c
    local y = 4
    local function Desc(text, at)
        local d = UI.Text(c, "GameFontDisableSmall", text)
        d:SetPoint("TOPLEFT", 22, -at)
        d:SetWidth(LEFT_W - 40)
        return d
    end
    local function Big(check) check.label:SetFontObject("GameFontHighlight") return check end

    page.on = Big(UI.Check(c, "Show missing group buffs", function(on) G.DB(kit).on = on Changed() end))
    page.on:SetPoint("TOPLEFT", 2, -y)
    y = y + 28
    local inl = UI.Text(c, "GameFontHighlight", "When you're in")
    inl:SetPoint("TOPLEFT", 2, -(y + 1))
    page.party = UI.Check(c, "A party", function(on) G.DB(kit).party = on Changed() end)
    page.party:SetPoint("TOPLEFT", 150, -y)
    page.raid = UI.Check(c, "A raid", function(on) G.DB(kit).raid = on Changed() end)
    page.raid:SetPoint("TOPLEFT", 240, -y)
    y = y + 28
    page.zone = Big(UI.Check(c, "Only count people in your zone", function(on) G.DB(kit).zone = on Changed() end))
    page.zone:SetPoint("TOPLEFT", 2, -y)
    Desc("A priest still in Orgrimmar won't make Fortitude show.", y + 20)
    y = y + 44
    local lowL = UI.Text(c, "GameFontHighlight", "Running low at")
    lowL:SetPoint("TOPLEFT", 2, -(y + 3))
    local function Step(d)
        local g = G.DB(kit)
        g.low = math.max(1, math.min(15, (g.low or 3) + d))
        Changed()
    end
    page.lowDown = UI.Button(c, "-", 22, 20, function() Step(-1) end)
    page.lowDown:SetPoint("TOPLEFT", 150, -y)
    page.low = UI.Text(c, "GameFontHighlight", "3")
    page.low:SetPoint("LEFT", page.lowDown, "RIGHT", 6, 0)
    page.low:SetWidth(20)
    page.low:SetJustifyH("CENTER")
    page.lowUp = UI.Button(c, "+", 22, 20, function() Step(1) end)
    page.lowUp:SetPoint("LEFT", page.low, "RIGHT", 6, 0)
    local minL = UI.Text(c, "GameFontHighlight", "min left")
    minL:SetPoint("LEFT", page.lowUp, "RIGHT", 6, 0)
    y = y + 30
    local placeL = UI.Text(c, "GameFontHighlight", "Show them on")
    placeL:SetPoint("TOPLEFT", 2, -(y + 3))
    page.place = UI.Picker(c, 190, function()
        return { { "need", "The elixirs and buffs bar" }, { "own", "A bar of their own" } }
    end, function() return G.DB(kit).place end, function(v)
        G.DB(kit).place = v
        if kitRef then kitRef:Refresh(false) end
        G.PaintPage()
    end)
    page.place:SetHeight(22)
    page.place:SetPoint("TOPLEFT", 150, -y)
    y = y + 28
    -- Place the bars (Kit Core's grid, every bar of this kit's), as on the General page.
    page.move = UI.Button(c, "Move", 80, 22, function()
        if kitRef then kitRef:MoveOwnBars() end
    end)
    page.move:SetPoint("TOPLEFT", 150, -y)
    UI.Tip(page.move, function()
        GameTooltip:AddLine("Move the bars")
        GameTooltip:AddLine("Shows a grid and a box round each bar: drag them where you want. Hold Shift to place one freely.", 0.8, 0.8, 0.8, true)
        if kitRef and kitRef.db.showAs ~= "minimap" then
            GameTooltip:AddLine("Only with Show as: Minimap icon (General page). With the kit button they sit by the kit.", 1, 0.82, 0, true)
        end
    end)
    Desc("With just the minimap icon. On the elixirs and buffs bar, they go in the reminder panel with it if that's where it is. With the kit button they sit by the kit.", y + 28)
    y = y + 72
    page.ask = Big(UI.Check(c, "Click to ask for them in chat", function(on) G.DB(kit).ask = on end))
    page.ask:SetPoint("TOPLEFT", 2, -y)
    Desc("Clicking a missing one asks your party or raid for every group buff you're missing.", y + 20)
    y = y + 48

    -- The classes' buffs.
    page.rows = {}
    local function Section(text, color)
        local hd = UI.Heading(c, text, LEFT_W - 12)
        hd:SetPoint("TOPLEFT", 2, -y)
        hd:SetTextColor(color[1], color[2], color[3])
        y = y + 24
        return hd
    end
    local function Row(def, height)
        local r = CreateFrame("Frame", nil, c)
        r:SetSize(LEFT_W - 12, height)
        r:SetPoint("TOPLEFT", 2, -y)
        r.icon = UI.Icon(r, 22)
        r.icon:SetPoint("LEFT", 2, 0)
        r.name = UI.Text(r, "GameFontHighlight")
        r.check = UI.Check(r, "", nil)
        r.check:SetPoint("RIGHT", -6, 0)
        y = y + height
        return r
    end
    for _, token in ipairs(G.CLASSES) do
        Section(G.ClassName(token), G.ClassColor(token))
        for _, b in ipairs(G.BUFFS) do
            if b.from == token then
                local r = Row(b, b.note and 36 or 28)
                r.def = b
                if b.note then
                    r.name:SetPoint("TOPLEFT", 32, -3)
                    r.note = UI.Text(r, "GameFontDisableSmall", b.note)
                    r.note:SetPoint("TOPLEFT", 32, -19)
                    r.note:SetWidth(LEFT_W - 90)
                else
                    r.name:SetPoint("LEFT", 32, 0)
                end
                r.check:SetScript("OnClick", function(self)
                    local g = G.DB(kit)
                    g.want[b.key] = not g.want[b.key]
                    Changed()
                end)
                page.rows[#page.rows + 1] = r
            end
        end
        y = y + 8
    end

    -- Paladin blessings, in your order.
    Section("Paladin blessings, in order", G.ClassColor("PALADIN"))
    local d = UI.Text(c, "GameFontDisableSmall", "Put them in the order you want them. Each paladin gives you one blessing, so with two paladins you look for your top two ticked.")
    d:SetPoint("TOPLEFT", 4, -y)
    d:SetWidth(LEFT_W - 20)
    y = y + 34
    page.bless = {}
    for i = 1, #G.BLESS_ORDER do
        local r = Row(nil, 30)
        r.num = UI.Text(r, "GameFontNormal", tostring(i))
        r.num:SetPoint("LEFT", 0, 0)
        r.num:SetWidth(14)
        r.num:SetJustifyH("RIGHT")
        r.icon:ClearAllPoints()
        r.icon:SetPoint("LEFT", 20, 0)
        r.name:SetPoint("LEFT", 50, 0)
        local function Move(dir)
            local g = G.DB(kit)
            local j = i + dir
            if j < 1 or j > #g.order then return end
            g.order[i], g.order[j] = g.order[j], g.order[i]
            G.Tidy(g)
            Changed()
        end
        r.down = Arrow(r, false, function() Move(1) end)
        r.down:SetPoint("RIGHT", r.check, "LEFT", -12, 0)
        r.up = Arrow(r, true, function() Move(-1) end)
        r.up:SetPoint("RIGHT", r.down, "LEFT", -4, 0)
        r.check:SetScript("OnClick", function()
            local g = G.DB(kit)
            local k = g.order[i]
            g.bless[k] = not g.bless[k]
            G.Tidy(g)
            Changed()
        end)
        page.bless[i] = r
    end
    local tail = UI.Text(c, "GameFontDisableSmall", "Unticked blessings drop to the bottom and never show.")
    tail:SetPoint("TOPLEFT", 4, -(y + 4))
    y = y + 24
    c:SetHeight(y + 8)

    -- Right now: who's here, and what you'd see.
    local box = CreateFrame("Frame", nil, p)
    box:SetPoint("TOPLEFT", RIGHT_X, -58)
    box:SetSize(RIGHT_W, 300)
    UI.Well(box, 0.45)
    local bh = UI.Heading(box, "Right now", RIGHT_W - 24)
    bh:SetPoint("TOPLEFT", 12, -10)
    page.box = box
    page.who = UI.Text(box, "GameFontHighlightSmall")
    page.who:SetPoint("TOPLEFT", 12, -38)
    page.who:SetWidth(RIGHT_W - 24)
    page.lines = {}
    for i = 1, G.MAX do
        local l = UI.Text(box, "GameFontHighlightSmall")
        l:SetPoint("TOPLEFT", page.who, "BOTTOMLEFT", 0, -8 - (i - 1) * 18)
        l:SetWidth(RIGHT_W - 24)
        l:SetWordWrap(false)
        page.lines[i] = l
    end
    page.built = true
    G.PaintPage()
end

local function Hex(c) return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255) end

function G.PaintPage()
    if not page.built or not kitRef or not page.box:IsVisible() then return end
    local g = G.DB(kitRef)
    page.on:SetChecked(g.on)
    page.party:SetChecked(g.party)
    page.raid:SetChecked(g.raid)
    page.zone:SetChecked(g.zone)
    page.ask:SetChecked(g.ask)
    page.low:SetText(tostring(g.low))
    page.place:Refresh()
    local bars = kitRef.db.showAs == "minimap"
    page.move:SetEnabled(bars)
    page.move:SetAlpha(bars and 1 or 0.45)
    for _, r in ipairs(page.rows) do
        r.icon.icon:SetTexture(G.Icon(r.def))
        r.name:SetText(G.Name(r.def))
        local on = g.want[r.def.key] and true or false
        r.check:SetChecked(on)
        r.name:SetAlpha(on and 1 or 0.55)
    end
    local ticked = 0
    for _, k in ipairs(g.order) do if g.bless[k] then ticked = ticked + 1 end end
    for i, r in ipairs(page.bless) do
        local k = g.order[i]
        local def = G.BLESS[k]
        local on = g.bless[k] and true or false
        r.icon.icon:SetTexture(G.Icon(def))
        r.name:SetText(G.Name(def))
        r.name:SetAlpha(on and 1 or 0.55)
        r.num:SetText(on and tostring(i) or "")
        r.check:SetChecked(on)
        r.up:SetOn(on and i > 1)
        r.down:SetOn(on and i < ticked)
    end

    -- Right now.
    local all, mode, casters = G.Expected(kitRef)
    local B_C = B.COLOR
    if not g.on then
        page.who:SetText("Group buffs are turned off.")
    elseif not mode then
        page.who:SetText("You're not in a group.")
    elseif not g[mode] then
        page.who:SetText(("Off while you're in a %s."):format(mode))
    else
        local parts = {}
        for _, token in ipairs({ "PRIEST", "DRUID", "MAGE", "PALADIN" }) do
            local n = casters[token] and #casters[token] or 0
            if n > 0 then parts[#parts + 1] = Hex(G.ClassColor(token)) .. n .. " " .. G.ClassName(token):lower() .. "|r" end
        end
        local head = mode == "raid" and "In a raid" or "In a party"
        page.who:SetText(head .. (#parts > 0 and (" with " .. table.concat(parts, ", ")) or ": nobody who casts these") .. " (you too).")
        if #all == 0 and #parts > 0 then page.who:SetText(page.who:GetText() .. "\nNothing you've ticked.") end
    end
    for i, l in ipairs(page.lines) do
        local x = (g.on and mode and g[mode]) and all[i]
        if x then
            local st, col
            if x.st == "missing" then st, col = "missing", B_C.missing
            elseif x.left == true then st, col = "up", B_C.ok
            else st, col = B.FormatDur(x.left) .. " left", x.st == "low" and B_C.low or B_C.ok end
            l:SetText(G.Name(x.def) .. ": " .. Hex(col) .. st .. "|r")
            l:Show()
        else
            l:SetText("")
            l:Hide()
        end
    end
    local n = 0
    for _, l in ipairs(page.lines) do if l:IsShown() then n = n + 1 end end
    page.box:SetHeight(math.max(90, 58 + n * 18 + (page.who:GetStringHeight() or 12)))
end
