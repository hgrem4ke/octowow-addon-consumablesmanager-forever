local addonName, ns = ...

---------------------------------------------------------------------------
-- Consumables Manager: the kit on screen.
--
-- Above the orb, nearest first:
--   pips         every buff your set tracks, grouped by type, coloured by
--                state (green up, yellow running low, orange missing, a purple
--                glow when you have none in your bags). Status only: a click
--                does nothing (the full buttons are the ones that use things).
--   buttons      a full button for every item whose buff has run out or is
--                running low (with the time left over it), rows of six, two
--                rows at most; the rest wait their turn.
-- Under the orb: the set's combat potions, then Shop & Prep, the set's name
-- (click it to switch sets) and Sets. Closed, the set's name shows there for
-- a few seconds whenever the set changes.
--
-- A pip's icon wipes dark, clockwise, as its buff's time runs down, and a
-- missing buff's pip has a broken ring, so status isn't colour alone. The
-- Shop & Prep button carries a count of what the set is short of. A button
-- for something you have none of opens Shop & Prep at that item.
--
-- Closed, the kit shows just those full buttons (no small pips, so nothing
-- small ends up tucked under the orb in a Kit Dock box or trailing off it
-- on an edge). Pinning the pips (the gold stud or the settings)
-- keeps every pip and the combat potions out too.
--
-- All that is with the kit button. With just the minimap icon (Show as:
-- db.showAs = "minimap", the start for a new install) there's no orb and no
-- pips: the full buttons sit on a bar of their own (or in Kit Core's reminder
-- panel), the combat potions on another, and the minimap icon has the count,
-- the settings and the menu. Kit Core does the bars (cfg.ownBars).
--
-- Group buffs (Group.lua): in a party or raid, the buffs others cast on you
-- that you want and someone there can cast, when they're missing or running
-- low. Full buttons after the missing items (with the kit button), on the
-- elixirs-and-buffs bar or a bar of their own (minimap icon). A click asks
-- for the missing ones in party or raid chat.
--
-- Kit Core runs the kit (opening, combat toggles, dragging, edges, the
-- dock); this file says what each slot holds. Slots are a fixed pool, given
-- an item on every refresh (out of combat).
---------------------------------------------------------------------------

local Core = ns.Core
local U = Core.U
local B = ns.B
local Group = ns.Group
B.SetU(U)

local MAX_PIPS, MAX_MISS, MAX_COMBAT = 24, 12, 6
local MAX_GROUP = Group.MAX
local PIPS_PER_ROW, MISS_PER_ROW = 14, 6
local SMALL, FULL = 22, 37
local PILL_W, PILL_H = 96, 20
local KIT_HALF = 30
local GAP = 6

local model = { pips = {}, miss = {}, combat = {}, group = {}, sig = "" }
ns.model = model

---------------------------------------------------------------------------
-- State
---------------------------------------------------------------------------

local function Snoozed(kit)
    return (kit.cdb.snoozeUntil or 0) > time()
end

-- Reminders limited to dungeons and/or raids, and you're somewhere else.
-- Neither box ticked: they show everywhere.
local function Elsewhere(kit)
    local dungeon, raid = kit.db.onlyDungeon, kit.db.onlyRaid
    if not dungeon and not raid then return false end
    local sit = B.Situation()
    return not ((dungeon and sit == "dungeon") or (raid and sit == "raid"))
end

-- No reminders right now: snoozed, resting with Mute reminders in
-- inns/cities on (Kit Core's setting, kit:Muted()), or outside the dungeons
-- or raids they're limited to. What's pinned stays out.
local function Quiet(kit) return Snoozed(kit) or kit:Muted() or Elsewhere(kit) end

-- Just the minimap icon and the bars, no kit button.
local function Minimap(kit) return kit.db.showAs == "minimap" end

local function PipsPinned(kit) return kit.db.pipsPinned and not Minimap(kit) end

-- Each tracked entry's state: "ok", "low" or "missing", with seconds left
-- (true: doesn't run out) and what's in your bags.
local function StateOf(kit, set, e)
    local left = B.Left(e)
    local st
    if left == false then st = "missing"
    elseif left ~= true and left < B.LowMin(set, e) * 60 then st = "low"
    else st = "ok" end
    return st, left, B.Bags(e)
end

-- What the kit shows, worked out from the active set and your buffs.
local function Compute(kit)
    local set = B.Active(kit.cdb)
    if set and not kit.trial then B.NoteBagDrops(B.Entries(set)) end
    wipe(model.pips) wipe(model.miss) wipe(model.combat) wipe(model.group)
    model.set = set
    model.extra = 0
    -- Group buffs (any set, or none): what's missing or running low.
    local gsig = {}
    local need = Group.Needed(kit)
    for i = 1, math.min(#need, MAX_GROUP) do
        local x = need[i]
        model.group[i] = x
        gsig[#gsig + 1] = x.def.key .. x.st
    end
    gsig = "|g" .. table.concat(gsig, ",")
    if not set then model.sig = gsig .. (Quiet(kit) and "z" or "") return end
    local sig, low = {}, {}
    for _, e in ipairs(B.Entries(set)) do
        if not e.tracked then
            local bags = B.Bags(e)
            model.combat[#model.combat + 1] = { e = e, bags = bags }
            sig[#sig + 1] = e.key .. (bags > 0 and "+" or "0")
        else
            local st, left, bags = StateOf(kit, set, e)
            local x = { e = e, st = st, left = left, bags = bags }
            model.pips[#model.pips + 1] = x
            if st == "missing" then
                model.miss[#model.miss + 1] = x
            elseif st == "low" then
                low[#low + 1] = x
            end
            sig[#sig + 1] = e.key .. st .. (bags > 0 and "+" or "0")
            -- (the bag slot a weapon buff is used from: a change re-points its button)
            if e.section == "weapon" and (st == "missing" or st == "low") and bags > 0 then
                local bag, slot = B.WeaponSlot(e)
                if bag then sig[#sig + 1] = "@" .. bag .. ":" .. slot end
            end
        end
    end
    -- Running low gets a full button too, after the missing ones, soonest out first.
    table.sort(low, function(a, b) return a.left < b.left end)
    for _, x in ipairs(low) do model.miss[#model.miss + 1] = x end
    model.extra = math.max(0, #model.miss - MAX_MISS)
    model.sig = table.concat(sig, ",") .. gsig .. (Quiet(kit) and "z" or "") .. (PipsPinned(kit) and "p" or "")
end
ns.Compute = Compute

-- Whether a pip shows with the kit closed: only when they're pinned (a
-- running-low item gets a full button instead).
local function PipOut(kit, x)
    return PipsPinned(kit)
end

---------------------------------------------------------------------------
-- Layout (positions from the orb's centre, +y up; Kit Core turns them the
-- way the kit faces). Worked out for the layout being placed: kit.open is
-- flipped while Kit Core works out the other one (kit.trial).
---------------------------------------------------------------------------

local POS = {} -- [slot key] = { x, y }, the tables the slot defs hold
local function P(key) POS[key] = POS[key] or { 0, 0 } return POS[key] end

local function SetPos(key, x, y)
    local p = P(key)
    p[1], p[2] = math.floor(x + 0.5), math.floor(y + 0.5)
end

-- A centred row of frames of the given widths (gaps[i] extra before item i).
local function Row(keys, size, step, y, gaps)
    local width = 0
    for i = 1, #keys do width = width + (i > 1 and step or 0) + (gaps and gaps[i] or 0) end
    local x = -width / 2
    for i, key in ipairs(keys) do
        if i > 1 then x = x + step end
        x = x + (gaps and gaps[i] or 0)
        SetPos(key, x, y)
    end
    return -width / 2 - size / 2
end

local function Layout(kit)
    local open = kit.open
    local top = KIT_HALF -- (the top of what's placed so far)
    model.studAt = nil

    -- Pips: all of them open (or pinned), else just the running-low ones.
    local shown, gaps, prevSec = {}, {}, nil
    for i, x in ipairs(model.pips) do
        if i > MAX_PIPS then break end
        if open or PipOut(kit, x) then
            local n = #shown + 1
            shown[n] = "p" .. i
            gaps[n] = (prevSec and prevSec ~= x.e.section) and 7 or 0
            prevSec = x.e.section
        end
    end
    local rowY = top + GAP + SMALL / 2
    for r = 1, math.ceil(#shown / PIPS_PER_ROW) do
        local keys, g = {}, {}
        for j = (r - 1) * PIPS_PER_ROW + 1, math.min(#shown, r * PIPS_PER_ROW) do
            keys[#keys + 1] = shown[j]
            g[#g + 1] = (#keys > 1) and gaps[j] or 0
        end
        local left = Row(keys, SMALL, SMALL + 3, rowY, g)
        if r == 1 then model.studAt = { left - 10, rowY } end
        top = rowY + SMALL / 2
        rowY = rowY + SMALL + 3
    end

    -- Missing and running-low items: full buttons, rows of six, the first row nearest the orb.
    local miss = {}
    for i = 1, math.min(#model.miss, MAX_MISS) do miss[i] = "m" .. i end
    if #miss > 0 then
        local y = top + GAP + FULL / 2
        for r = 1, math.ceil(#miss / MISS_PER_ROW) do
            local keys = {}
            for j = (r - 1) * MISS_PER_ROW + 1, math.min(#miss, r * MISS_PER_ROW) do keys[#keys + 1] = miss[j] end
            Row(keys, FULL, FULL + GAP, y)
            top = y + FULL / 2
            y = y + FULL + GAP
        end
    end
    -- Group buffs: full buttons too, rows of six, over the items.
    local grp = {}
    for i = 1, math.min(#model.group, MAX_GROUP) do grp[i] = "g" .. i end
    if #grp > 0 then
        local y = top + GAP + FULL / 2
        for r = 1, math.ceil(#grp / MISS_PER_ROW) do
            local keys = {}
            for j = (r - 1) * MISS_PER_ROW + 1, math.min(#grp, r * MISS_PER_ROW) do keys[#keys + 1] = grp[j] end
            Row(keys, FULL, FULL + GAP, y)
            top = y + FULL / 2
            y = y + FULL + GAP
        end
    end
    model.moreAt = { 0, top + 9 }

    -- Under the orb: combat potions (open, or pinned), then Prep and Sets (open).
    local bottom = -KIT_HALF
    local cmb = {}
    for i = 1, math.min(#model.combat, MAX_COMBAT) do cmb[i] = "c" .. i end
    if #cmb > 0 and (open or PipsPinned(kit)) then
        local y = bottom - GAP - FULL / 2
        Row(cmb, FULL, FULL + GAP, y)
        bottom = y - FULL / 2
    end
    local y = bottom - GAP - SMALL / 2
    -- (this runs for the open layout and the closed one, in either order:
    -- each keeps its own spot for the set's name)
    if not open then model.flashAt = { 0, bottom - GAP - 18 } end
    if kit.edgeSide or kit.parked then
        Row({ "prep", "sets" }, SMALL, SMALL + 10, y)
        model.pillAt = nil
    else
        -- (the set's name sits between them)
        local off = PILL_W / 2 + 6 + SMALL / 2
        SetPos("prep", -off, y)
        SetPos("sets", off, y)
        if open then model.pillAt = { 0, y } end
    end
end

---------------------------------------------------------------------------
-- Painting
---------------------------------------------------------------------------

local C = B.COLOR
local GOLD = { 1, 0.82, 0 }
local GREEN = { 0.3, 1, 0.4 }
local GREY = { 0.6, 0.6, 0.6 }

local function Line(text, c) c = c or { 1, 1, 1 } GameTooltip:AddLine(text, c[1], c[2], c[3], true) end

-- The ring round a slot in a status colour (or back to gold).
local function Tint(btn, color)
    local ring = btn.ring or (btn.roundParts and btn.roundParts.ring)
    if not ring then return end
    if color then
        ring:SetDesaturated(true)
        ring:SetVertexColor(color[1], color[2], color[3])
    else
        ring:SetDesaturated(false)
        ring:SetVertexColor(1, 1, 1)
    end
end

local function StateText(x)
    if x.st == "missing" then return "Missing", C.missing end
    if x.left == true then return "Up", C.ok end
    local t = B.FormatDur(x.left) .. " left"
    if x.st == "low" then return t .. " (running low)", C.low end
    return t, C.ok
end

-- Live state for a slot's entry (so colours keep up in a fight, between refreshes).
local function Live(kit, x)
    if not x or not model.set then return x end
    if not x.e.tracked then x.bags = B.Bags(x.e) return x end
    x.st, x.left, x.bags = StateOf(kit, model.set, x.e)
    return x
end

local function UseHint(e)
    if e.wgrp then return "Click: main hand. Right-click: off hand." end -- (weapon buffs, mage imbue scrolls)
    if e.gear then return B.Equipped(e) and "Click: use" or "Click: equip it, then click again to use it" end
    if e.cat == "food" then return "Click: eat" end
    if e.cat == "potion" or e.cat == "flask" or e.cat == "elixir" or e.cat == "drink" then return "Click: drink" end
    return "Click: use"
end

-- How many you carry ("Equipped" for gear you're wearing).
local function BagsLine(e, bags)
    if e.gear and B.Equipped(e) then return "Equipped" end
    return ("%d in your bags"):format(bags)
end

local CreateSpell -- (below)

local function EntryTooltip(kit, btn)
    local x = Live(kit, btn.x)
    if not x then return end
    local e = x.e
    B.TipEntry(e)
    GameTooltip:AddLine(" ")
    if e.tracked then
        local t, c = StateText(x)
        Line(t, c)
    end
    if btn.statusOnly then
        if x.bags == 0 and not CreateSpell(e) then Line("None in your bags", C.empty)
        else Line(BagsLine(e, x.bags), { 0.8, 0.8, 0.8 }) end
    elseif btn.makes then
        Line("None in your bags", C.empty)
        Line("Click: make one", GREEN)
    elseif x.bags == 0 then
        Line("None in your bags", C.empty)
        Line("Click: open Shop & Prep at this item.", GREEN)
    else
        Line(BagsLine(e, x.bags), { 0.8, 0.8, 0.8 })
        Line(UseHint(e), GREEN)
    end
end

-- A warlock stone you have none of, but know how to make: its Create spell.
function CreateSpell(e)
    if not (e.create and B.Bags(e) == 0) then return nil end
    -- (the best rank you know of this kind, so a missing Spellstone makes your best one)
    local best, bestLv
    for _, x in pairs(B.catalog) do
        if x.wgrp == e.wgrp and x.create and U.Known(x.create) and (not bestLv or x.lv > bestLv) then
            best, bestLv = x.create, x.lv
        end
    end
    return best
end

-- None in your bags, and no way to make one on the spot (a Firestone or
-- Spellstone you know how to create doesn't count as out).
local function Empty(x)
    return x.bags == 0 and not CreateSpell(x.e)
end

local function SetUse(btn, e, kit)
    for _, k in ipairs({ "type", "item", "macrotext", "spell", "type2", "macrotext2" }) do btn:SetAttribute(k, nil) end
    btn.makes = nil
    if not e then return end
    -- None in your bags and no way to make one: the click opens Shop & Prep at it.
    if kit and B.Bags(e) == 0 and not CreateSpell(e) then
        btn:SetAttribute("type", "bkneed")
        btn:SetAttribute("_bkneed", function(b)
            if kit:Debounced() and b.x then ns.Prep.Show(kit, b.x.e) end
        end)
        return
    end
    if e.wgrp then -- (weapon buffs, and the mage's imbue scrolls under Other)
        local spell = CreateSpell(e)
        if spell then
            btn.makes = spell
            btn:SetAttribute("type", "spell")
            btn:SetAttribute("spell", U.SpellName(spell) or spell)
            return
        end
        -- Main hand on a click, off hand on a right-click. From the bag slot
        -- with the fewest charges left, so part-used oils get used up first.
        local bag, slot = B.WeaponSlot(e)
        local use = bag and (bag .. " " .. slot) or ("item:" .. B.UseID(e))
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("macrotext", "/use " .. use .. "\n/use 16")
        btn:SetAttribute("type2", "macro")
        btn:SetAttribute("macrotext2", "/use " .. use .. "\n/use 17")
        return
    end
    btn:SetAttribute("type", "item")
    btn:SetAttribute("item", "item:" .. B.UseID(e))
end

---------------------------------------------------------------------------
-- The slots
---------------------------------------------------------------------------

local slots = {}

-- A pip's time left, as a dark wipe over its icon that grows clockwise as
-- the buff runs down (the game's cooldown sweep, run backwards).
local function Try(fn, ...) if fn then pcall(fn, ...) end end

local function PipSetup(kit, btn)
    local cd = btn.cooldown
    if not cd then return end
    if btn.icon then
        cd:ClearAllPoints()
        cd:SetAllPoints(btn.icon)
    end
    Try(cd.SetSwipeTexture, cd, ns.MEDIA .. "circle_mask")
    Try(cd.SetUseCircularEdge, cd, true)
    Try(cd.SetReverse, cd, true)
    Try(cd.SetSwipeColor, cd, 0, 0, 0, 0.72)
    Try(cd.SetDrawEdge, cd, false)
    Try(cd.SetDrawBling, cd, false)
    Try(cd.SetHideCountdownNumbers, cd, true)
    cd.noCooldownCount = true -- (addons that put numbers on cooldowns leave it alone)
end

local function PipWipe(btn, x)
    local cd = btn.cooldown
    if not cd then return end
    local dur, left = x.e.dur, x.left
    local key
    if x.st ~= "missing" and type(left) == "number" and left > 0 and dur and dur > 0 then
        dur = math.max(dur, left)
        local start = GetTime() - (dur - left)
        key = math.floor(start + 0.5) .. ":" .. math.floor(dur)
        if btn.wipeKey ~= key then pcall(cd.SetCooldown, cd, start, dur) end
    elseif btn.wipeKey then
        pcall(cd.Clear, cd)
    end
    btn.wipeKey = key
end

-- A missing buff's pip has a broken ring; the rest the kits' whole one.
local function PipRing(kit, btn, broken)
    local ring = btn.ring
    if not ring then return end
    local kind = broken and "gap" or "whole"
    if btn.ringKind == kind then return end
    btn.ringKind = kind
    if broken then
        ring:SetTexture(ns.MEDIA .. "ring_gap_64", nil, nil, "LINEAR")
    elseif kit.SmallRingArt then
        ring:SetTexture(kit:SmallRingArt(btn), nil, nil, "LINEAR")
    end
end

-- Pips: small, every tracked buff.
for i = 1, MAX_PIPS do
    slots[#slots + 1] = {
        key = "p" .. i, label = "Status " .. i, pos = P("p" .. i), small = true, noPin = true,
        noMute = true, -- (out with the kit closed only because you pinned them: status, not a reminder)
        Setup = PipSetup,
        Update = function(kit, btn)
            local x = model.pips[i]
            btn.x = x
            -- (status only: no click action)
            btn.statusOnly = true
            SetUse(btn, nil)
            if not x then btn.hidden = true end
        end,
        Pop = function(kit, btn) return btn.x and PipOut(kit, btn.x) or false end,
        Paint = function(kit, btn)
            local x = Live(kit, btn.x)
            if not x then return end
            U.SetIcon(btn, B.Icon(x.e), x.st == "missing")
            PipRing(kit, btn, x.st == "missing")
            Tint(btn, C[x.st] or C.ok)
            PipWipe(btn, x)
            kit:SetGlow(btn, Empty(x) and (kit.open or not (kit:Muted() or Elsewhere(kit))), C.empty)
        end,
        Tooltip = EntryTooltip,
    }
end

-- The time left on a running-low buff, over its button.
local function ShortLeft(left)
    if left == true or not left or left <= 0 then return "" end
    if left >= 3600 then return math.floor(left / 3600) .. "h" end
    if left >= 60 then return math.ceil(left / 60) .. "m" end
    return math.ceil(left) .. ""
end

-- Missing and running-low items: full buttons, a timer over the running-low ones.
for i = 1, MAX_MISS do
    slots[#slots + 1] = {
        key = "m" .. i, label = "Refresh " .. i, pos = P("m" .. i), noPin = true,
        Setup = function(kit, btn)
            -- (on its own frame, so it sits over the cooldown swipe)
            local over = CreateFrame("Frame", nil, btn)
            over:SetAllPoints()
            over:SetFrameLevel(btn:GetFrameLevel() + 6)
            btn.timer = over:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
            btn.timer:SetPoint("CENTER", 0, 1)
            local font, size = btn.timer:GetFont()
            if font then btn.timer:SetFont(font, math.max(13, size or 14), "OUTLINE") end
            btn.timer:SetTextColor(C.low[1], C.low[2], C.low[3])
        end,
        Update = function(kit, btn)
            local x = model.miss[i]
            btn.x = x
            if not x then btn.hidden = true SetUse(btn, nil) return end
            SetUse(btn, x.e, kit)
        end,
        Pop = function(kit, btn) return btn.x ~= nil and not Quiet(kit) end,
        Paint = function(kit, btn)
            local x = Live(kit, btn.x)
            if not x then return end
            U.SetIcon(btn, B.Icon(x.e), Empty(x))
            Tint(btn, x.st == "missing" and C.missing or (C[x.st] or C.ok))
            if btn.count then btn.count:SetText(x.bags) btn.count:Show() end
            if btn.timer then btn.timer:SetText(x.st == "missing" and "" or ShortLeft(x.left)) end
            kit:SetGlow(btn, Empty(x), C.empty)
            local start, dur, enable = U.ItemCooldown(B.UseID(x.e))
            U.SetCooldown(btn.cooldown, start, dur, enable)
        end,
        Tooltip = EntryTooltip,
    }
end

-- Combat potions: always there with the kit open (or pinned).
for i = 1, MAX_COMBAT do
    slots[#slots + 1] = {
        key = "c" .. i, label = "Combat potion " .. i, pos = P("c" .. i), noPin = true,
        noMute = true, -- (pinned out with the pips, not a reminder)
        binding = "Combat potion " .. i,
        Update = function(kit, btn)
            local x = model.combat[i]
            btn.x = x
            if not x then btn.hidden = true SetUse(btn, nil) return end
            SetUse(btn, x.e, kit)
        end,
        Pop = function(kit, btn) return btn.x ~= nil and PipsPinned(kit) end,
        Paint = function(kit, btn)
            local x = Live(kit, btn.x)
            if not x then return end
            U.SetIcon(btn, B.Icon(x.e), x.bags == 0)
            Tint(btn, nil)
            if btn.count then btn.count:SetText(x.bags) btn.count:Show() end
            kit:SetGlow(btn, x.bags == 0 and (kit.open or not (kit:Muted() or Elsewhere(kit))), C.empty)
            local start, dur, enable = U.ItemCooldown(B.UseID(x.e))
            U.SetCooldown(btn.cooldown, start, dur, enable)
        end,
        Tooltip = EntryTooltip,
    }
end

-- Group buffs: a full button for each one missing or running low (the time
-- left over it). Nothing to use: a click asks the group for the missing
-- ones (a macro, Group.AskMacro), with that setting on.
local AskedFrom -- (below)
local function GroupTooltip(kit, btn)
    local x = btn.x
    if not x then return end
    GameTooltip:AddLine(Group.Name(x.def))
    local left = Group.Left(x.def)
    if left == false then Line("Missing", C.missing)
    elseif left == true then Line("Up", C.ok)
    else Line(B.FormatDur(left) .. " left" .. (x.st == "low" and " (running low)" or ""), x.st == "low" and C.low or C.ok) end
    GameTooltip:AddLine(" ")
    Line("Can cast it in your group:", { 0.8, 0.8, 0.8 })
    local c = Group.ClassColor(x.from)
    for _, name in ipairs(x.who or {}) do Line(name, c) end
    local g = Group.DB(kit)
    local ch = Group.Channel()
    if g.ask and ch then
        GameTooltip:AddLine(" ")
        if btn:GetAttribute("type") == "macro" then
            Line(("Click: ask for your missing group buffs in %s chat"):format(ch == "RAID" and "raid" or ch == "PARTY" and "party" or "instance"), GREEN)
        else
            Line("You asked a moment ago.", GREY)
        end
    end
end

-- Just asked (the macro ran): no more asking for a while. Out of combat the
-- buttons stop asking at once and start again after Group.ASK_GAP; in a fight
-- their macros can't change, so it's down to you.
-- Kit Core's slots take both the press and the release, and PostClick fires on
-- both, but the macro only runs on the one useOnKeyDown names (false: the
-- release). Taking the macro away on the press left nothing for the release to
-- run, so the line never went out: only the click that ran it counts.
local function RanAction(b, down)
    local onDown = b:GetAttribute("useOnKeyDown")
    if onDown == nil then onDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown") end
    return (down and true or false) == (onDown and true or false)
end
function AskedFrom(kit, b, down)
    if not RanAction(b, down) then return end
    if b:GetAttribute("type") == "macro" and not InCombatLockdown() then
        Group.lastAsk = GetTime()
        kit:Refresh(false)
        C_Timer.After(Group.ASK_GAP + 0.1, function() kit:Refresh(false) end)
    end
end

for i = 1, MAX_GROUP do
    slots[#slots + 1] = {
        key = "g" .. i, label = "Group buff " .. i, pos = P("g" .. i), noPin = true,
        Setup = function(kit, btn)
            local over = CreateFrame("Frame", nil, btn)
            over:SetAllPoints()
            over:SetFrameLevel(btn:GetFrameLevel() + 6)
            btn.timer = over:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
            btn.timer:SetPoint("CENTER", 0, 1)
            local font, size = btn.timer:GetFont()
            if font then btn.timer:SetFont(font, math.max(13, size or 14), "OUTLINE") end
            btn.timer:SetTextColor(C.low[1], C.low[2], C.low[3])
            btn:HookScript("PostClick", function(b, _, down) AskedFrom(kit, b, down) end)
        end,
        Update = function(kit, btn)
            local x = model.group[i]
            btn.x = x
            -- (on a bar of their own every slot there shows: quiet hides them here)
            if not x or Quiet(kit) then btn.hidden = true end
            -- The click asks in chat: a macro (sending chat is protected).
            -- Kit Core copies type and macrotext to its copy in the reminder panel.
            local macro = x and Group.AskMacro(kit, x)
            btn:SetAttribute("type", macro and "macro" or nil)
            btn:SetAttribute("macrotext", macro)
            local t = btn.twin
            if t and not t.cmAsk then
                t.cmAsk = true
                t:HookScript("PostClick", function(b, _, down) AskedFrom(kit, b, down) end)
            end
        end,
        Pop = function(kit, btn) return btn.x ~= nil and not Quiet(kit) end,
        Paint = function(kit, btn)
            local x = btn.x
            if not x then return end
            local left = Group.Left(x.def)
            local st = left == false and "missing" or x.st
            U.SetIcon(btn, Group.Icon(x.def), false)
            Tint(btn, st == "missing" and C.missing or C.low)
            if btn.count then btn.count:SetText("") end
            if btn.timer then btn.timer:SetText(st == "missing" and "" or ShortLeft(left)) end
            if btn.cooldown then U.SetCooldown(btn.cooldown, 0, 0, 1) end
        end,
        Tooltip = GroupTooltip,
    }
end

-- Shop & Prep and Sets: small buttons that open their windows.
local function PanelSlot(key, label, icon, open, tip, Badge)
    return {
        key = key, label = label, pos = P(key), small = true, noPin = true,
        Setup = Badge and function(kit, btn)
            -- (on its own frame, so it sits over the ring)
            local over = CreateFrame("Frame", nil, btn)
            over:SetAllPoints()
            over:SetFrameLevel(btn:GetFrameLevel() + 6)
            btn.badge = over:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
            btn.badge:SetPoint("CENTER", btn, "TOPRIGHT", -2, -3)
            local font, size = btn.badge:GetFont()
            if font then btn.badge:SetFont(font, math.max(11, size or 11), "OUTLINE") end
            btn.badge:SetTextColor(C.missing[1], C.missing[2], C.missing[3])
        end or nil,
        Update = function(kit, btn)
            btn:SetAttribute("type", "bk" .. key)
            btn:SetAttribute("_bk" .. key, function() if kit:Debounced() then open(kit) end end)
        end,
        Paint = function(kit, btn)
            U.SetIcon(btn, icon, false)
            if btn.badge then
                local n = Badge(kit)
                btn.badge:SetText(n > 0 and n or "")
            end
        end,
        Tooltip = function(kit, btn)
            GameTooltip:AddLine(label)
            Line(tip, { 0.8, 0.8, 0.8 })
            local n = Badge and Badge(kit) or 0
            if n > 0 then Line(("Short of %d thing%s in this set."):format(n, n == 1 and "" or "s"), C.missing) end
        end,
    }
end
slots[#slots + 1] = PanelSlot("prep", "Shop & Prep", "Interface\\Icons\\INV_Misc_Note_01",
    function(kit) ns.Prep.Toggle(kit) end, "What your set needs, what's in your bags and bank, and what to grab.",
    function(kit) return model.set and ns.Prep.Short(kit.cdb, model.set) or 0 end)
slots[#slots + 1] = PanelSlot("sets", "Sets", "Interface\\Icons\\INV_Misc_Book_09",
    function(kit) ns.Sets.Toggle(kit) end, "Pick what each set tracks and when it's used.")

---------------------------------------------------------------------------
-- Extras: the pips' pin stud, and the "+N more" line
---------------------------------------------------------------------------

local function MakeExtras(kit)
    local stud = CreateFrame("Button", nil, kit.holder)
    stud:SetSize(14, 14)
    stud:SetFrameStrata("MEDIUM")
    stud:SetFrameLevel(14)
    stud.tex = stud:CreateTexture(nil, "ARTWORK")
    stud.tex:SetAllPoints()
    stud.tex:SetTexture(ns.MEDIA .. "pin_dot", nil, nil, "LINEAR")
    stud:SetScript("OnClick", function()
        if InCombatLockdown() then kit:Print("That can only change out of combat.") return end
        kit.db.pipsPinned = not kit.db.pipsPinned
        kit:Refresh(false)
    end)
    stud:SetScript("OnEnter", function(f)
        GameTooltip:SetOwner(f, "ANCHOR_TOP")
        GameTooltip:AddLine("Keep status pips out")
        Line(kit.db.pipsPinned and "On: every pip and your combat potions stay out with the kit closed. Click to turn it off."
            or "Off. Click to keep every pip and your combat potions out with the kit closed.", { 0.8, 0.8, 0.8 })
        GameTooltip:Show()
    end)
    stud:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stud:Hide()
    kit.stud = stud

    local more = kit.holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    more:SetTextColor(0.8, 0.75, 0.65)
    more:Hide()
    kit.more = more
    stud:SetHitRectInsets(-4, -4, -4, -4) -- (an easier target than its 14 px)

    -- The set's name, between Shop & Prep and Sets: click to switch sets.
    local pill = ns.UI.Panel("Button", nil, kit.holder)
    pill:SetSize(PILL_W, PILL_H)
    pill:SetFrameStrata("MEDIUM")
    pill:SetFrameLevel(14)
    pill.text = pill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    pill.text:SetPoint("LEFT", 8, 0)
    pill.text:SetPoint("RIGHT", -16, 0)
    pill.text:SetJustifyH("CENTER")
    pill.text:SetWordWrap(false)
    pill.arrow = pill:CreateTexture(nil, "OVERLAY")
    pill.arrow:SetSize(9, 9)
    pill.arrow:SetPoint("RIGHT", -6, 0)
    pill.arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    pill.arrow:SetVertexColor(1, 0.85, 0.45)
    local phl = pill:CreateTexture(nil, "HIGHLIGHT")
    phl:SetPoint("TOPLEFT", 3, -3)
    phl:SetPoint("BOTTOMRIGHT", -3, 3)
    phl:SetColorTexture(0.78, 0.64, 0.3, 0.18)
    pill:SetScript("OnClick", function(self)
        local cdb = kit.cdb
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self, function(_, root)
                if root.CreateTitle then root:CreateTitle("Use this set") end
                for _, s in ipairs(cdb.sets or {}) do
                    local id = s.id
                    if root.CreateRadio then
                        root:CreateRadio(s.name, function() return cdb.active == id end, function() ns.UseSet(kit, id) end)
                    else
                        root:CreateButton(s.name, function() ns.UseSet(kit, id) end)
                    end
                end
            end)
        else
            -- No menus: step to the next set.
            local at = 1
            for i, s in ipairs(cdb.sets or {}) do if s.id == cdb.active then at = i end end
            local nxt = cdb.sets and cdb.sets[at % #cdb.sets + 1]
            if nxt then ns.UseSet(kit, nxt.id) end
        end
    end)
    pill:SetScript("OnEnter", function(f)
        GameTooltip:SetOwner(f, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(model.set and ("Set: " .. model.set.name) or "No set")
        Line("Click to switch sets.", { 0.8, 0.8, 0.8 })
        GameTooltip:Show()
    end)
    pill:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pill:Hide()
    kit.pill = pill

    -- The set's name under the closed kit for a few seconds when the set
    -- changes (zoning in, or by hand), with where you are under it.
    local flash = ns.UI.Panel("Frame", nil, kit.holder)
    flash:SetSize(120, 36)
    flash:SetFrameStrata("MEDIUM")
    flash:SetFrameLevel(14)
    flash.name = flash:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    flash.name:SetPoint("TOP", 0, -6)
    flash.where = flash:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    flash.where:SetPoint("BOTTOM", 0, 6)
    flash:SetScript("OnUpdate", function(self)
        local t = GetTime() - (self.shownAt or 0)
        if t > 4 then
            local a = 1 - (t - 4) / 1.2
            if a <= 0 then self:Hide() else self:SetAlpha(a) end
        end
    end)
    flash:Hide()
    kit.flash = flash
end

-- Show the set's name under the kit for a few seconds (free-standing and
-- closed only: open, the name is already there between Shop & Prep and Sets).
local function FlashSet(kit, set, where)
    local f = kit.flash
    if not (f and set) then return end
    if kit.open or kit.edgeSide or kit.parked or kit.db.shown == false or Minimap(kit) then f:Hide() return end
    f.name:SetText(set.name)
    f.where:SetText(where or "")
    local w = math.max(f.name:GetStringWidth(), f.where:GetStringWidth()) + 28
    f:SetSize(math.max(90, w), (where and where ~= "") and 36 or 26)
    local at = model.flashAt or { 0, -KIT_HALF - GAP - 18 }
    local x, y = kit:Face(at[1], at[2])
    f:SetScale(kit.db.scale or 1)
    f:ClearAllPoints()
    f:SetPoint("CENTER", kit.kit, "CENTER", x, y)
    f.shownAt = GetTime()
    f:SetAlpha(1)
    f:Show()
end

local function PaintStud(kit)
    local s = kit.stud
    if not s then return end
    local on = kit.db.pipsPinned
    s.tex:SetVertexColor(on and 1 or 0.55, on and 0.85 or 0.5, on and 0.4 or 0.4)
    s:SetAlpha(on and 1 or 0.8)
end

local function PlaceExtras(kit, angle)
    local s, more = kit.stud, kit.more
    if not s then return end
    local free = not angle and not kit.edgeSide and not kit.parked and not Minimap(kit)
    local scale = kit.db.scale or 1
    if free and kit.open and model.studAt and #model.pips > 0 then
        local x, y = kit:Face(model.studAt[1], model.studAt[2])
        s:SetScale(scale)
        s:ClearAllPoints()
        s:SetPoint("CENTER", kit.kit, "CENTER", x, y)
        s:Show()
        PaintStud(kit)
    else
        s:Hide()
    end
    local pill = kit.pill
    if pill then
        if free and kit.open and model.pillAt and model.set then
            local x, y = kit:Face(model.pillAt[1], model.pillAt[2])
            pill.text:SetText(model.set.name)
            pill:SetScale(scale)
            pill:ClearAllPoints()
            pill:SetPoint("CENTER", kit.kit, "CENTER", x, y)
            pill:Show()
            if kit.flash then kit.flash:Hide() end
        else
            pill:Hide()
        end
    end
    if free and model.extra > 0 and model.moreAt and (kit.open or not Quiet(kit)) then
        local x, y = kit:Face(model.moreAt[1], model.moreAt[2])
        more:SetText(("+%d more waiting"):format(model.extra))
        more:SetScale(scale)
        more:ClearAllPoints()
        more:SetPoint("CENTER", kit.kit, "CENTER", x, y)
        more:Show()
    else
        more:Hide()
    end
end

---------------------------------------------------------------------------
-- Switching sets
---------------------------------------------------------------------------

function ns.SetActive(kit, id, quiet, where)
    local cdb = kit.cdb
    if cdb.active == id then return end
    cdb.active = id
    local s = B.Active(cdb)
    if s and not quiet then kit:Print(("Set: %s"):format(s.name)) end
    kit:Refresh(false)
    if s and not quiet then FlashSet(kit, s, where) end
    if ns.Prep.Repaint then ns.Prep.Repaint() end
    if ns.Sets.Repaint then ns.Sets.Repaint() end
end

-- Switch sets by hand (the kit's set name). In a fight, once it's over.
function ns.UseSet(kit, id)
    if InCombatLockdown() then
        kit.pendingSet = id
        kit:Print("Switching sets when the fight's over.")
        return
    end
    ns.SetActive(kit, id)
end

-- Where you are, for the line under the set's name when the rules switch it.
local function WhereNow()
    local z = GetRealZoneText and GetRealZoneText() or nil
    if z and z ~= "" then return z end
    return nil
end

local lastSituation
local function AutoSwitch(kit, force)
    if not kit.db.autoSwitch then return end
    local id, sit = B.AutoSet(kit.cdb)
    local key = sit .. tostring(select(2, B.Situation()) or "")
    if key == lastSituation and not force then return end
    lastSituation = key
    if id and B.SetByID(kit.cdb, id) then
        if InCombatLockdown() then kit.pendingSet = id return end
        ns.SetActive(kit, id, nil, WhereNow())
    end
end
ns.AutoSwitch = AutoSwitch

-- Anything that changes what shows: refresh (out of combat) or repaint.
local function CheckState(kit)
    local before = model.sig
    Compute(kit)
    if model.sig ~= before then
        kit:Refresh(false) -- (in a fight: repaints now, refreshes once it's over)
    else
        kit:PaintAll()
    end
    if ns.Prep.Repaint then ns.Prep.Repaint() end
    Group.PaintPage()
end
ns.CheckState = CheckState

---------------------------------------------------------------------------
-- The kit
---------------------------------------------------------------------------

-- The order slots come out when the kit opens (in steps of 0.025 s).
local OPEN_RANK = { prep = 0, sets = 0.5 }
for i = 1, MAX_PIPS do OPEN_RANK["p" .. i] = 1 + (i - 1) * 0.35 end
for i = 1, MAX_COMBAT do OPEN_RANK["c" .. i] = 4 + i end
for i = 1, MAX_MISS do OPEN_RANK["m" .. i] = 8 + i * 0.5 end
for i = 1, MAX_GROUP do OPEN_RANK["g" .. i] = 8 + (MAX_MISS + i) * 0.5 end

local function Count(list, st) local n = 0 for _, x in ipairs(list) do if x.st == st then n = n + 1 end end return n end

local bankOpen = false

-- Bandolier Kit became Consumables Manager (Nov 2026). With the old saved
-- files renamed to the new folder's name, the old tables load too: take them
-- over once (they aren't saved back, so they're gone after that).
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function(self, _, name)
        if name ~= addonName then return end
        if ConsumablesManagerDB == nil and BandolierKitDB then ConsumablesManagerDB = BandolierKitDB end
        if ConsumablesManagerCharDB == nil and BandolierKitCharDB then ConsumablesManagerCharDB = BandolierKitCharDB end
        BandolierKitDB, BandolierKitCharDB = nil, nil
        -- Anyone who had it before the minimap icon could stand alone keeps the kit button.
        if ConsumablesManagerDB and ConsumablesManagerDB.showAs == nil then ConsumablesManagerDB.showAs = "button" end
        self:UnregisterAllEvents()
    end)
end

-- The bars, with just the minimap icon.
local NEED_BAR = { key = "need", label = "Elixirs and buffs", x = 0, y = -150, pop = true, sub = {} }
local POTION_BAR = { key = "potions", label = "Combat potions", x = 0, y = -205, sub = {},
    on = function(kit) return kit.db.potionBar ~= false end }
-- Group buffs: after the items on that bar, or (Show them on: a bar of
-- their own) on this one. Every slot here shows (pop off), so one ticked
-- for the reminder panel stays on this bar; quiet hides them (their Update).
local GROUP_BAR = { key = "group", label = "Group buffs", x = 0, y = -95, sub = {},
    on = function(kit) return Group.DB(kit).place == "own" end }
for i = 1, MAX_MISS do NEED_BAR.sub[i] = "m" .. i end
for i = 1, MAX_GROUP do NEED_BAR.sub[MAX_MISS + i] = "g" .. i GROUP_BAR.sub[i] = "g" .. i end
for i = 1, MAX_COMBAT do POTION_BAR.sub[i] = "c" .. i end

-- Kit button or minimap icon. Out of combat only.
local function ShowAs(kit, v)
    if kit.db.showAs == v then return end
    if InCombatLockdown() then kit:Print("That can only change out of combat.") return end
    kit.db.showAs = v
    kit:ApplyButtonMode()
end

-- What the set's at, for the kit's tooltip and the minimap icon's.
local function StatusLines(kit, Add)
    local s = model.set
    if not s then
        Add("No set yet: right-click, Sets.", GOLD)
        return
    end
    Add(("Set: %s"):format(s.name), GOLD)
    local up = #model.pips - Count(model.pips, "missing")
    Add(("%d of %d up, %d missing, %d running low"):format(up, #model.pips, Count(model.pips, "missing"), Count(model.pips, "low")),
        { 0.8, 0.8, 0.8 })
    if model.extra > 0 then Add(("%d more to refresh than fit at once."):format(model.extra), C.missing) end
    local gm = Count(model.group, "missing")
    if gm > 0 then Add(("Group buffs: %d missing"):format(gm), C.missing)
    elseif #model.group > 0 then Add(("Group buffs: %d running low"):format(#model.group), C.low) end
    if #s.items == 0 then Add("This set tracks nothing yet: right-click, Sets.", GOLD) end
    if Snoozed(kit) then Add(("Reminders snoozed for %s."):format(B.FormatDur(kit.cdb.snoozeUntil - time())), GREY)
    elseif kit:Muted() then Add("Reminders muted while you're in an inn or city.", GREY)
    elseif Elsewhere(kit) then Add("Reminders are off here (limited to dungeons or raids in the settings).", GREY) end
end

ns.kit = Core.NewKit({
    addon = addonName,
    key = "bk", -- (the old key: Kit Dock keeps this kit's place under it)
    name = "Consumables Manager",
    prefix = "ConsumablesManager",
    color = "e8a33a",
    glowColor = { 0.94, 0.54, 0.16 },
    media = ns.MEDIA,
    db = "ConsumablesManagerDB",
    charDb = "ConsumablesManagerCharDB",
    defaults = {
        point = { "CENTER", "CENTER", 260, -160 },
        minimapAngle = 230,
        pipsPinned = false, -- every pip and the combat potions stay out with the kit closed
        autoSwitch = true,  -- pick the set by where you are (the sets' rules page)
        showAs = "minimap", -- "minimap": just the icon and the bars; "button": the kit button (the start for earlier installs, above)
        potionBar = true,   -- the combat potions' bar (with just the icon)
        levelToast = true,  -- a notice when you level into new consumables
        onlyDungeon = false, -- reminders only in dungeons (and raids, with onlyRaid; neither: everywhere)
        onlyRaid = false,    -- reminders only in raids
    },
    dock = ns.Dock,
    minimapArt = ns.MEDIA .. "kit_closed_48",
    minimapPlain = ns.MEDIA .. "minimap_icon", -- (the potions alone: the minimap icon has the usual gold ring)
    mute = "own", -- Mute reminders in inns/cities (Kit Core v37), drawn in Settings below
    optionsWindow = true, -- settings in the kit's own window, as the other kits
    optionsOwn = ns.Sets.OWN, -- the sets, at the top of that window (Kit Core v45)
    slots = slots,
    edgeCols = {
        { "c1", "c2", "c3", "c4", "c5", "c6", "prep", "sets" },
        { "p1", "p2", "p3", "p4", "p5", "p6", "p7", "p8", "p9", "p10", "p11", "p12" },
        { "p13", "p14", "p15", "p16", "p17", "p18", "p19", "p20", "p21", "p22", "p23", "p24" },
        { "m1", "m2", "m3", "m4", "m5", "m6" },
        { "m7", "m8", "m9", "m10", "m11", "m12" },
        { "g1", "g2", "g3", "g4", "g5", "g6" },
        { "g7", "g8", "g9", "g10", "g11" },
    },
    slash = { "/cm", "/consumables", "/bk" },
    bindingHeader = "CONSUMABLESMANAGER",
    helpLines = {
        "/cm sets - your sets, in the settings window",
        "/cm group - which group buffs to look for",
        "/cm prep (or /cm shop) - Shop & Prep: what to bring, from the bank or the auction house",
        "/cm set <name> - switch to a set",
        "/cm check - what it sees on you",
    },
    extraFrames = function(kit) return { kit.stud, kit.pill, kit.flash } end,
    -- (Kit Core put the whole ring art back on every small slot: the broken ones are due again)
    OnShapes = function(kit)
        for _, btn in pairs(kit.slots or {}) do btn.ringKind = nil end
    end,
    PlaceExtras = PlaceExtras,

    AfterBuild = function(kit)
        MakeExtras(kit)
        -- Opening: Kit Core staggers each slot by its place in the slot list
        -- (0.025 s apart), and with ~60 slots the last ones waited over a
        -- second. Here the pips and the Prep/Sets buttons come out first and
        -- quickly, then the rest.
        local base = kit.PlaySlide
        kit.PlaySlide = function(self, btn, index)
            local r = btn.slot and OPEN_RANK[btn.slot.key]
            return base(self, btn, r or index)
        end
        -- Closing: Kit Core staggers by slot-list place too, so the first pips
        -- waited over a second to go back in. Here the reverse of the
        -- opening order, quickly: the last out goes in first.
        local slide = kit.SlideTo
        kit.SlideTo = function(self, btn, target, delay)
            if target == 0 and delay and delay > 0 then
                local r = btn.slot and OPEN_RANK[btn.slot.key]
                if r then delay = math.max(0, 14 - r) * 0.012 end
            end
            return slide(self, btn, target, delay)
        end
        ns.Toast.Build(kit)
    end,
    -- (pinning the pips is out of combat only, so the stud stays hidden in a fight)
    OnCombatToggle = function(kit, open)
        if kit.stud then kit.stud:Hide() end
        if kit.pill then kit.pill:Hide() end
        if kit.flash then kit.flash:Hide() end
    end,
    KitArt = function(kit)
        local b = kit.kit
        -- The potion cluster on the kits' stone and gold ring (art/), corks out
        -- while open, at the size nearest what's on screen.
        local px = U.ScreenPx(b, b:GetWidth())
        b.icon:SetTexture(ns.MEDIA .. (kit.open and "kit_open_" or "kit_closed_") .. U.ArtSize(px, Core.ART_SIZES), nil, nil, "LINEAR")
        if not b.text then
            -- (the missing count: Kit Core only makes this for round-icon kits)
            b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
            b.text:SetPoint("BOTTOMRIGHT", -2, 2)
            b.text:SetShadowOffset(1, -1)
        end
        local missing = Count(model.miss, "missing") + Count(model.group, "missing")
        local low = Count(model.pips, "low") + Count(model.group, "low")
        if not kit.open and missing > 0 and not Quiet(kit) then
            b.text:SetText(missing)
            b.text:SetTextColor(C.missing[1], C.missing[2], C.missing[3])
        else
            b.text:SetText("")
        end
        local glow = not kit.open and not Quiet(kit) and (missing > 0 or low > 0)
        kit:SetGlow(b, glow, missing > 0 and C.missing or C.low)
    end,
    KitTooltip = function(kit) StatusLines(kit, Line) end,
    noButton = Minimap,
    ownBars = { NEED_BAR, POTION_BAR, GROUP_BAR },
    MinimapCount = function(kit)
        if Quiet(kit) then return 0 end
        return Count(model.pips, "missing") + Count(model.pips, "low") + #model.group
    end,
    MinimapTooltip = function(kit, tt)
        StatusLines(kit, function(text, c) c = c or { 1, 1, 1 } tt:AddLine(text, c[1], c[2], c[3], true) end)
    end,
    BeforeRefresh = function(kit)
        if not kit.setsReady then
            B.InitSets(kit.cdb)
            kit.cdb.seenLevel = kit.cdb.seenLevel or UnitLevel("player")
            kit.setsReady = true
        end
        if not kit.trial then
            B.ScanAuras()
            B.ScanHands()
        end
        Compute(kit)
        Layout(kit)
    end,
    Tick = function(kit)
        if kit.cdb.snoozeUntil and kit.cdb.snoozeUntil <= time() then kit.cdb.snoozeUntil = nil end
        B.ScanHands() -- (a weapon buff wearing off raises no aura event)
        Group.LookForSpirit()
        CheckState(kit)
    end,
    events = {
        PLAYER_ENTERING_WORLD = function(kit) AutoSwitch(kit, true) end,
        ZONE_CHANGED_NEW_AREA = function(kit) AutoSwitch(kit) end,
        PLAYER_REGEN_ENABLED = function(kit)
            if kit.pendingSet then
                local id = kit.pendingSet
                kit.pendingSet = nil
                ns.SetActive(kit, id)
            end
        end,
        PLAYER_LEVEL_UP = function(kit, level) ns.Toast.LevelUp(kit, level) end,
        -- (who's in the group, and where: which group buffs to look for)
        GROUP_ROSTER_UPDATE = function(kit) CheckState(kit) end,
        ZONE_CHANGED = function(kit) CheckState(kit) end,
        BANKFRAME_OPENED = function(kit)
            bankOpen = true
            B.bankOpen = true
            B.ReadBank(kit.cdb)
            if ns.Prep.BankChanged then ns.Prep.BankChanged(true) end
        end,
        BANKFRAME_CLOSED = function(kit)
            bankOpen = false
            B.bankOpen = false
            if ns.Prep.BankChanged then ns.Prep.BankChanged(false) end
        end,
        AUCTION_HOUSE_SHOW = function(kit)
            B.ahOpen = true
            if ns.Prep.Repaint then ns.Prep.Repaint(true) end
        end,
        AUCTION_HOUSE_CLOSED = function(kit)
            B.ahOpen = false
            if ns.Prep.Repaint then ns.Prep.Repaint(true) end
        end,
        PLAYERBANKSLOTS_CHANGED = function(kit)
            if bankOpen then B.ReadBank(kit.cdb) if ns.Prep.Repaint then ns.Prep.Repaint() end end
        end,
        BAG_UPDATE_DELAYED = function(kit)
            if bankOpen then B.ReadBank(kit.cdb) end
            CheckState(kit) -- (an oil used up: its button moves to the next one)
            if ns.Prep.Repaint then ns.Prep.Repaint() end
        end,
    },
    unitEvents = {
        UNIT_AURA = { units = { "player" }, fn = function(kit)
            B.ScanAuras()
            CheckState(kit)
        end },
        UNIT_FLAGS = { units = { "player" }, fn = function(kit) AutoSwitch(kit) end },
        UNIT_SPELLCAST_SUCCEEDED = { units = { "player" }, fn = function(kit, unit, castGUID, spellID)
            B.NoteCast(spellID)
            CheckState(kit)
        end },
        UNIT_INVENTORY_CHANGED = { units = { "player" }, fn = function(kit)
            B.ScanHands()
            CheckState(kit)
        end },
    },

    GeneralSettings = function(kit, S)
        local db = kit.db
        local function Bars() return Minimap(kit) end
        local function Relay() kit:Refresh(false) end
        local function Num(v) return tostring(v) end
        S.Subheader("How it shows")
        S.Choice("Show as", "Minimap icon: no kit button. Left-click the icon for these settings, right-click it for the menu, and what needs using shows on bars you can put anywhere. Kit button: the button you open and close, with status pips over it. Changes out of combat.",
            { { "minimap", "Minimap icon" }, { "button", "Kit button" } },
            function() return db.showAs end,
            function(v) ShowAs(kit, v) end)
        S.Subheader("Elixirs and buffs", Bars)
        S.Choice("Where", "A bar of its own: just this addon's, with whatever's missing or running low. Reminder panel: in the one panel all your kits share, with their reminders.",
            { { "bar", "Its own bar" }, { "panel", "Reminder panel" } },
            function() return kit:PanelOn() and "panel" or "bar" end,
            function(v) db.reminderPanel.on = (v == "panel") Core.SharePanel(db.reminderPanel) end)
        local function Shape(bar, on)
            local at = kit:OwnBarAt(bar)
            S.Only(on)
            S.Dropdown(at, "dir", "Layout", "Rows: side by side, then a new row. Columns: one under another, then a new column.",
                "row", { { "row", "Rows" }, { "col", "Columns" } }, Relay)
            S.Only(on)
            S.Slider(at, "per", "Buttons before a new line", "How many in a row (or column) before the next one starts.",
                6, 1, 12, 1, Num, Relay)
        end
        Shape(NEED_BAR, function() return not kit:PanelOn() end)
        S.Subheader("Combat potions", Bars)
        S.Checkbox(db, "potionBar", "Show the combat potions bar",
            "The combat potions in the set you're using, always out, with how many you carry.", true, Relay)
        Shape(POTION_BAR, function() return db.potionBar ~= false end)
        S.Subheader("Group buffs", function() return Bars() and Group.DB(kit).place == "own" end)
        Shape(GROUP_BAR, function() return Group.DB(kit).place == "own" end)
        S.Subheader("Both bars", Bars)
        S.Slider(db, "barGap", "Spacing", "Room between the buttons on a bar. Their size is on the Look page.", 4, 0, 16, 1, Num, Relay)
        S.Button("Place the bars", "Move", "Shows a grid and a box round each bar: drag them where you want. Hold Shift to place one freely. Also in the minimap icon's menu.",
            function() kit:MoveOwnBars() end)
    end,

    Settings = function(kit, S)
        local db = kit.db
        S.Header("Reminders")
        kit:MuteSetting(S)
        local function WhereChanged() kit:PaintAll() kit:Refresh(false) end
        S.Checkbox(db, "onlyDungeon", "Only show reminders in dungeons",
            "Missing and running-low buffs (their buttons, count and glow) only show inside a dungeon. With the raids box ticked too: in dungeons and raids. With neither: everywhere.",
            false, WhereChanged)
        S.Checkbox(db, "onlyRaid", "Only show reminders in raids",
            "Missing and running-low buffs (their buttons, count and glow) only show inside a raid. With the dungeons box ticked too: in dungeons and raids. With neither: everywhere.",
            false, WhereChanged)
        S.Only(function() return not Minimap(kit) end)
        S.Checkbox(db, "pipsPinned", "Keep status pips out",
            "Every status pip and your combat potions stay out with the kit closed. Off: closed, the kit shows only the buttons for what's missing or running low. (The gold stud by the pips does the same.)",
            false, function() kit:Refresh(false) end)
        -- (Switch sets by where you are: with the rules, under When sets are used)
        S.Checkbox(db, "levelToast", "Notice for new consumables",
            "When you level up into consumables you can now use, a small notice offers to show them.", true)
    end,

    Menu = function(kit, root)
        local cdb = kit.cdb
        local sub = root:CreateButton("Set")
        for _, s in ipairs(cdb.sets or {}) do
            local id = s.id
            if sub.CreateRadio then
                sub:CreateRadio(s.name, function() return cdb.active == id end, function() ns.SetActive(kit, id) end)
            else
                sub:CreateButton(s.name, function() ns.SetActive(kit, id) end)
            end
        end
        root:CreateButton("Shop & Prep...", function() ns.Prep.Toggle(kit) end)
        if Snoozed(kit) then
            root:CreateButton("Wake reminders", function() cdb.snoozeUntil = nil kit:Refresh(false) end)
        else
            root:CreateButton("Snooze reminders (30 min)", function() cdb.snoozeUntil = time() + 1800 kit:Refresh(false) end)
        end
    end,

    -- (under the line, with Settings: the same window)
    MenuAfterSettings = function(kit, root)
        root:CreateButton("Sets...", function() ns.Sets.Toggle(kit) end)
    end,

    Slash = function(kit, cmd, rest)
        if cmd == "sets" then ns.Sets.Toggle(kit) return true end
        if cmd == "group" or cmd == "buffs" then ns.Sets.OpenGroup(kit) return true end
        if cmd == "prep" or cmd == "shop" then ns.Prep.Toggle(kit) return true end
        if cmd == "set" then
            local want = (rest or ""):lower()
            for _, s in ipairs(kit.cdb.sets) do
                if s.name:lower() == want then ns.SetActive(kit, s.id) return true end
            end
            kit:Print("No set called \"" .. (rest or "") .. "\".")
            return true
        end
        if cmd == "check" then
            B.ScanAuras()
            Compute(kit)
            local s = model.set
            kit:Print(("Set: %s, %d tracked, %d combat items."):format(s and s.name or "none", #model.pips, #model.combat))
            local sit, inst, iname = B.Situation()
            if sit == "raid" then
                kit:Print(("Raid: %s, instance ID %s, matched as %s."):format(tostring(iname), tostring(inst),
                    tostring(B.RaidKey(kit.cdb, inst, iname) or "nothing")))
            end
            for _, x in ipairs(model.pips) do
                local t = StateText(x)
                kit:Print(("  %s [%s]: %s, %d in bags"):format(B.Name(x.e), x.e.section, t, x.bags or 0))
            end
            local n = 0
            for id in pairs(B.auras) do n = n + 1 end
            kit:Print(("%d helpful auras seen on you."):format(n))
            if B.aurasHidden then
                kit:Print("The game is hiding your buffs from addons right now (a fight, or a dungeon or raid). The kit goes by what it last saw plus what it sees you use.")
            end
            if B.wellFed then kit:Print(("Well Fed: spell %s"):format(tostring(B.wellFedSpell))) end
            local ids = {}
            for id in pairs(B.auras) do ids[#ids + 1] = id end
            table.sort(ids)
            kit:Print("Aura spell IDs: " .. table.concat(ids, ", "))
            B.ScanHands()
            for _, h in ipairs(B.hands) do
                kit:Print(("Weapon enchant: ID %s, icon %s, %s"):format(tostring(h.id), tostring(h.icon),
                    h.exp > 0 and (B.FormatDur(h.exp - GetTime()) .. " left") or "time unknown"))
            end
            if #B.hands == 0 then kit:Print("No weapon enchants seen.") end
            local all, mode, casters = Group.Expected(kit)
            if not mode then
                kit:Print("Group buffs: not in a group.")
            else
                local who = {}
                for token, names in pairs(casters) do who[#who + 1] = ("%d %s"):format(#names, token:lower()) end
                table.sort(who)
                kit:Print(("Group buffs (%s, counted: %s):"):format(mode, table.concat(who, ", ")))
                for _, x in ipairs(all) do
                    kit:Print(("  %s: %s"):format(Group.Name(x.def), x.st == "missing" and "missing"
                        or x.left == true and "up" or (B.FormatDur(x.left) .. " left")))
                end
                if #all == 0 then kit:Print("  nothing to look for") end
            end
            return true
        end
    end,
})
