local _, ns = ...

---------------------------------------------------------------------------
-- Shop & Prep (was Raid prep): for a set, how many of each consumable to bring, how many are
-- in your bags and bank, and what to do about it. Sectioned by type, each
-- section collapsible with its worst status on the header; rows worst first,
-- as of when you opened it (see held, below).
-- Bank counts are from your last bank visit.
--
-- Across the top: All / Short / In bank / Ready, each with its count, to
-- show just those rows. Each row's status has a mark of its own shape as
-- well as its colour (a "!" short, a square in the bank, a dot ready).
-- Prep.Show(kit, entry) opens it at that item's row (the kit's buttons for
-- things you have none of do this). With the bank open, Take from bank
-- moves what the set is short of to your bags, up to each Bring count.
---------------------------------------------------------------------------

local Prep = {}
ns.Prep = Prep

local B, UI = ns.B, ns.UI
local W, H = 660, 580
local COLS = { name = 8, lasts = 262, bring = 314, bags = 404, bank = 452, status = 500 }
local ORDER = { "flask", "off", "def", "stat", "weapon", "combat", "food", "other" }
local SECTION_LABEL = { flask = "Flasks", off = "Offensive elixirs", def = "Defensive elixirs", stat = "Stat buffs",
    weapon = "Weapon buffs", combat = "Combat potions", food = "Food", other = "Other" }
local FOOT_H = 24
local WHITE8 = "Interface\\Buttons\\WHITE8X8"

local frame, kit, which
local focus -- an entry's key: the row to open at, lit for a few seconds
local jump -- scroll to that row on the next paint (once, so a click later doesn't scroll back)
-- Each row's status when the list was last laid out, by entry key. Rows are
-- sorted and filtered by it, so none moves while you click: sorted by the
-- status now, a row jumped away as its Bring passed what's in your bags or
-- bank, and the next clicks changed another item's Bring. Laid out again by
-- Prep.Repaint(true): opening, another set or filter, the bank or auction
-- house opening or closing.
local held = {}
local rows, headsPool = {}, {}

local GREEN = "|cff4fc060"
local YELLOW = "|cffe8c840"
local ORANGE = "|cfff0892a"
local MARK = { [0] = { 0.94, 0.54, 0.16 }, [1] = { 0.91, 0.78, 0.25 }, [2] = { 0.31, 0.75, 0.38 } }
-- The filter buttons: what they show (nil: everything) and their label.
local SHOW = { { nil, "All" }, { 0, "Short" }, { 1, "In bank" }, { 2, "Ready" } }

local function cdb() return kit.cdb end

local function TheSet()
    local c = cdb()
    return (which and B.SetByID(c, which)) or B.Active(c)
end

-- 0 short, 1 grab from the bank, 2 ready.
local function Status(c, set, e)
    local bring, bags, bank = B.Bring(set, e), B.Bags(e), B.Bank(c, e)
    if bags >= bring then return 2, GREEN .. "Ready|r" end
    local need = bring - bags
    if bank and bank >= need then return 1, YELLOW .. ("Grab %d from bank"):format(need) .. "|r" end
    local short = need - (bank or 0)
    return 0, ORANGE .. ("Short %d"):format(short) .. "|r", short
end

-- How many of a set's items you're short of (for the kit's Shop & Prep button).
function Prep.Short(c, set)
    local n = 0
    if not (c and set) then return n end
    for _, e in ipairs(B.Entries(set)) do
        if Status(c, set, e) == 0 then n = n + 1 end
    end
    return n
end

local function Row(i, parent)
    local r = rows[i]
    if r then r:SetParent(parent) return r end
    r = CreateFrame("Frame", nil, parent)
    r:SetSize(W - 40, 24)
    r.lit = r:CreateTexture(nil, "BACKGROUND")
    r.lit:SetAllPoints()
    r.lit:SetColorTexture(UI.BRIGHT[1], UI.BRIGHT[2], UI.BRIGHT[3], 0.18)
    r.lit:Hide()
    r.name = CreateFrame("Button", nil, r)
    r.name:SetSize(COLS.lasts - COLS.name - 8, 22)
    r.name:SetPoint("LEFT", COLS.name, 0)
    r.icon = r.name:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(18, 18)
    r.icon:SetPoint("LEFT", 0, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.label = UI.Text(r.name, "GameFontHighlight")
    r.label:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.label:SetPoint("RIGHT", 0, 0)
    r.label:SetWordWrap(false)
    UI.Tip(r.name, function(self) B.TipEntry(self:GetParent().e) end)
    -- With the auction house open: a magnifier at the end of the name, to
    -- search for it there.
    -- (a child of the name button, a level above it: as a sibling at the same
    -- level, the name button could take its clicks)
    r.ah = CreateFrame("Button", nil, r.name)
    r.ah:SetFrameLevel(r.name:GetFrameLevel() + 2)
    r.ah:SetSize(18, 18)
    r.ah:SetPoint("RIGHT", r.name, "RIGHT", -2, 0)
    r.ah:RegisterForClicks("LeftButtonUp")
    r.ah.icon = r.ah:CreateTexture(nil, "ARTWORK")
    r.ah.icon:SetAllPoints()
    r.ah.icon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    r.ah.icon:SetVertexColor(UI.BRIGHT[1], UI.BRIGHT[2], UI.BRIGHT[3])
    local ahl = r.ah:CreateTexture(nil, "HIGHLIGHT")
    ahl:SetAllPoints()
    ahl:SetColorTexture(UI.GOLD[1], UI.GOLD[2], UI.GOLD[3], 0.25)
    r.ah:SetScript("OnClick", function(self)
        local e = r.e
        if not e then return end
        local via = B.SearchAH({ B.Name(e) })
        if via then kit:Print(("Searching the auction house for %s (%s)."):format(B.Name(e), via))
        else kit:Print("Couldn't search the auction house: is it open?") end
    end)
    UI.Tip(r.ah, function(self)
        GameTooltip:AddLine("Search the auction house")
        GameTooltip:AddLine(("For %s."):format(B.Name(r.e)), 0.8, 0.8, 0.8, true)
    end)
    r.ah:Hide()
    r.lasts = UI.Text(r, "GameFontHighlightSmall", nil, UI.DIM)
    r.lasts:SetPoint("LEFT", COLS.lasts, 0)
    r.minus = UI.Button(r, "-", 24, 20, function(self)
        local row = self:GetParent()
        local set = TheSet()
        set.bring[row.e.key] = math.max(0, B.Bring(set, row.e) - 1)
        Prep.Repaint()
        if ns.kit then ns.kit:PaintAll() end
    end)
    r.minus:SetPoint("LEFT", COLS.bring, 0)
    r.bring = UI.Text(r, "GameFontHighlight")
    r.bring:SetPoint("LEFT", r.minus, "RIGHT", 2, 0)
    r.bring:SetWidth(24)
    r.bring:SetJustifyH("CENTER")
    r.plus = UI.Button(r, "+", 24, 20, function(self)
        local row = self:GetParent()
        local set = TheSet()
        set.bring[row.e.key] = math.min(99, B.Bring(set, row.e) + 1)
        Prep.Repaint()
        if ns.kit then ns.kit:PaintAll() end
    end)
    r.plus:SetPoint("LEFT", r.bring, "RIGHT", 2, 0)
    r.bags = UI.Text(r, "GameFontHighlight")
    r.bags:SetPoint("LEFT", COLS.bags, 0)
    r.bank = UI.Text(r, "GameFontHighlight")
    r.bank:SetPoint("LEFT", COLS.bank, 0)
    -- The status mark: a shape per status, so it isn't colour alone.
    r.mark = r:CreateTexture(nil, "ARTWORK")
    r.mark:SetPoint("LEFT", COLS.status - 14, 0)
    r.bang = UI.Text(r, "GameFontNormalSmall", "!")
    r.bang:SetPoint("CENTER", r.mark, "CENTER", 0, 0)
    r.bang:SetTextColor(0.1, 0.05, 0.01)
    r.status = UI.Text(r, "GameFontHighlightSmall")
    r.status:SetPoint("LEFT", COLS.status, 0)
    rows[i] = r
    return r
end

local function Mark(r, st)
    local c = MARK[st]
    if st == 0 then
        r.mark:SetSize(12, 12)
        r.mark:SetTexture(ns.MEDIA .. "circle_mask", nil, nil, "LINEAR")
    elseif st == 1 then
        r.mark:SetSize(8, 8)
        r.mark:SetTexture(WHITE8)
    else
        r.mark:SetSize(8, 8)
        r.mark:SetTexture(ns.MEDIA .. "circle_mask", nil, nil, "LINEAR")
    end
    r.mark:SetVertexColor(c[1], c[2], c[3])
    r.bang:SetShown(st == 0)
end

local function Header(i, parent)
    local h = headsPool[i]
    if h then h:SetParent(parent) return h end
    h = CreateFrame("Button", nil, parent)
    h:SetSize(W - 40, 22)
    h.bg = h:CreateTexture(nil, "BACKGROUND")
    h.bg:SetAllPoints()
    h.bg:SetColorTexture(UI.GOLD[1], UI.GOLD[2], UI.GOLD[3], 0.08)
    local line = UI.Line(h, 0.3)
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(1)
    local hl = h:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(UI.GOLD[1], UI.GOLD[2], UI.GOLD[3], 0.06)
    h.chev = UI.Chevron(h, 12)
    h.chev:SetPoint("LEFT", 6, 0)
    h.text = UI.Text(h, "GameFontNormal")
    h.text:SetPoint("LEFT", h.chev, "RIGHT", 5, 0)
    h.sum = UI.Text(h, "GameFontHighlightSmall")
    h.sum:SetPoint("RIGHT", -8, 0)
    h:SetScript("OnClick", function(self)
        local c = cdb()
        c.prepCollapsed = c.prepCollapsed or {}
        c.prepCollapsed[self.section] = not c.prepCollapsed[self.section] or nil
        Prep.Repaint()
    end)
    headsPool[i] = h
    return h
end

---------------------------------------------------------------------------
-- Take from bank: with the bank open, move what the set is short of from the
-- bank to your bags, up to each item's Bring count. Planned once at the
-- click (so it doesn't hang on the bag counts catching up), then one move at
-- a time: pick up the stack (or split off what's needed), drop it on a
-- stack of the same item with room or an empty bag slot, and wait for both
-- slots to unlock before the next.
---------------------------------------------------------------------------

local Container = C_Container or {}
local function NumSlots(bag)
    local f = Container.GetContainerNumSlots or GetContainerNumSlots
    return f and f(bag) or 0
end
local function SlotInfo(bag, slot) -- item ID, count, locked
    if Container.GetContainerItemInfo then
        local i = Container.GetContainerItemInfo(bag, slot)
        if i then return i.itemID, i.stackCount, i.isLocked end
        return nil
    end
    if GetContainerItemInfo then
        local _, count, locked, _, _, _, _, _, _, id = GetContainerItemInfo(bag, slot)
        return id, count, locked
    end
end
local function Pickup(bag, slot) (Container.PickupContainerItem or PickupContainerItem)(bag, slot) end
local function Split(bag, slot, n) (Container.SplitContainerItem or SplitContainerItem)(bag, slot, n) end
local function MaxStack(id)
    local n = C_Item and C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(id)
    if not n and GetItemInfo then n = select(8, GetItemInfo(id)) end
    return n
end

-- Your bags (not the reagent bag), and the bank's: its main slots, then its bags.
local function MyBags()
    local out = {}
    for b = 0, NUM_BAG_SLOTS or 4 do out[#out + 1] = b end
    return out
end
local function BankBags()
    local out, seen = {}, {}
    local function Add(b) if b and not seen[b] then seen[b] = true out[#out + 1] = b end end
    Add(BANK_CONTAINER or -1)
    local first = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) + 1
    for b = first, first + (NUM_BANKBAGSLOTS or 7) - 1 do Add(b) end
    return out
end

local take -- the run in progress: { jobs = { { e, want, moved } }, wait = { {bag, slot}, ... }, ticker }

local function TakeStop(msg)
    if not take then return end
    if take.ticker then take.ticker:Cancel() end
    if CursorHasItem and CursorHasItem() and ClearCursor then ClearCursor() end
    local got, left = {}, {}
    for _, j in ipairs(take.jobs) do
        if j.moved > 0 then got[#got + 1] = ("%d %s"):format(j.moved, B.Name(j.e)) end
        if j.want > 0 then left[#left + 1] = ("%d %s"):format(j.want, B.Name(j.e)) end
    end
    take = nil
    if kit then
        if #got > 0 then kit:Print("Took from the bank: " .. table.concat(got, ", ") .. ".") end
        if msg then kit:Print(msg) end
        if #left > 0 then kit:Print("Still short: " .. table.concat(left, ", ") .. ".") end
        if #got == 0 and not msg and #left == 0 then kit:Print("Nothing to take from the bank.") end
        if kit.cdb and B.bankOpen then B.ReadBank(kit.cdb) end
    end
    Prep.Repaint()
end

-- The slot in the bank with this entry (or a twin), not locked.
local function FindInBank(e)
    local ids = { [e.id] = true }
    for _, t in ipairs(e.twins or {}) do ids[t] = true end
    for _, bag in ipairs(BankBags()) do
        for slot = 1, NumSlots(bag) do
            local id, count, locked = SlotInfo(bag, slot)
            if id and ids[id] and not locked then return bag, slot, id, count end
        end
    end
end

-- Where in your bags `n` of item `id` can go: a stack of it with room
-- (when the stack size is known), else an empty slot.
local function FindRoom(id, n)
    local max = MaxStack(id)
    if max and max > 1 then
        for _, bag in ipairs(MyBags()) do
            for slot = 1, NumSlots(bag) do
                local sid, count, locked = SlotInfo(bag, slot)
                if sid == id and not locked and count + n <= max then return bag, slot end
            end
        end
    end
    for _, bag in ipairs(MyBags()) do
        for slot = 1, NumSlots(bag) do
            if not SlotInfo(bag, slot) then return bag, slot end
        end
    end
end

local function TakeStep()
    if not take then return end
    if not B.bankOpen then return TakeStop("The bank closed before everything was taken.") end
    if InCombatLockdown and InCombatLockdown() then return TakeStop("Stopped: you're in combat.") end
    -- (the last move still settling)
    for _, w in ipairs(take.wait) do
        local _, _, locked = SlotInfo(w[1], w[2])
        if locked then return end
    end
    if CursorHasItem and CursorHasItem() then return end
    take.wait = {}
    for _, j in ipairs(take.jobs) do
        if j.want > 0 and not j.done then
            local bag, slot, id, count = FindInBank(j.e)
            local n = bag and math.min(j.want, count)
            local dBag, dSlot
            if bag then dBag, dSlot = FindRoom(id, n) end
            if not bag then
                j.done = true -- (no more of it in the bank: what's left stays short)
            elseif not dBag then
                j.done, take.full = true, true -- (no room for it: the rest may still fit on stacks you have)
            else
                if n < count then Split(bag, slot, n) else Pickup(bag, slot) end
                Pickup(dBag, dSlot)
                if CursorHasItem and CursorHasItem() then
                    return TakeStop("Couldn't put it in your bags.")
                end
                j.want, j.moved = j.want - n, j.moved + n
                take.wait = { { bag, slot }, { dBag, dSlot } }
                return
            end
        end
    end
    TakeStop(take.full and "Your bags are full." or nil) -- (nothing left that the bank has, or room for)
end

-- What clicking Take from bank would move: { { e = entry, want = n } } for
-- items short in your bags that the bank (as last read) has some of.
local function TakeList(set)
    local c, out = cdb(), {}
    for _, e in ipairs(B.Entries(set)) do
        local need = B.Bring(set, e) - B.Bags(e)
        local bank = B.Bank(c, e) or 0
        if need > 0 and bank > 0 then out[#out + 1] = { e = e, want = need, moved = 0 } end
    end
    return out
end

-- The names of what the set is short of even with the bank (for Search AH).
local function ShortNames(set)
    local c, out = cdb(), {}
    for _, e in ipairs(B.Entries(set)) do
        if Status(c, set, e) == 0 and not e.gear then out[#out + 1] = B.Name(e) end -- (gear: a drop, not sold)
    end
    return out
end

local function TakeStart()
    if take or not B.bankOpen then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local set = TheSet()
    if not set then return end
    B.ReadBank(cdb())
    local jobs = TakeList(set)
    if #jobs == 0 then kit:Print("Nothing to take from the bank.") return end
    take = { jobs = jobs, wait = {} }
    if C_Timer and C_Timer.NewTicker then take.ticker = C_Timer.NewTicker(0.15, TakeStep) end
    TakeStep()
    Prep.Repaint()
end

-- The bank opened or closed (Kit.lua's events): the button follows it.
function Prep.BankChanged(open)
    if not open and take then TakeStop("The bank closed before everything was taken.") end
    Prep.Repaint(true)
end

-- fresh: lay the rows out again (worst first, and what the filter shows);
-- otherwise every row stays where it is.
function Prep.Repaint(fresh)
    if not (frame and frame:IsShown()) then return end
    if fresh then held = {} end
    local c = cdb()
    local set = TheSet()
    frame.picker:Refresh()
    c.prepHideReady = nil -- (the old "Hide ready" tick: the count buttons do it now)
    local show = c.prepShow
    local child = frame.child
    local y, nRow, nHead = 0, 0, 0
    local collapsed = c.prepCollapsed or {}
    local entries = set and B.Entries(set) or {}
    local any, shownAny = false, false
    local count = { [0] = 0, [1] = 0, [2] = 0 }
    local focusY
    local buy, unpriced = 0, 0
    for _, sec in ipairs(ORDER) do
        local list = {}
        for _, e in ipairs(entries) do
            if e.section == sec then
                local st, text, short = Status(c, set, e)
                -- (what buying the ones you're short of would cost, with Auctionator)
                local p = short and B.Price(e)
                if p then
                    text = text .. "  |cffb3a891" .. "(|r" .. B.Money(p * short) .. "|cffb3a891)|r"
                    buy = buy + p * short
                elseif short then
                    unpriced = unpriced + 1
                end
                held[e.key] = held[e.key] or st
                list[#list + 1] = { e = e, st = st, at = held[e.key], text = text, i = #list + 1 }
                count[st] = count[st] + 1
            end
        end
        if #list > 0 then
            any = true
            table.sort(list, function(a, b) -- worst first, then the set's order
                if a.at ~= b.at then return a.at < b.at end
                return a.i < b.i
            end)
            local short, bank, match = 0, 0, 0
            for _, x in ipairs(list) do
                if x.st == 0 then short = short + 1 elseif x.st == 1 then bank = bank + 1 end
                if show == nil or x.at == show then match = match + 1 end
            end
            if match > 0 then
                shownAny = true
                nHead = nHead + 1
                local h = Header(nHead, child)
                h.section = sec
                h:ClearAllPoints()
                h:SetPoint("TOPLEFT", 0, -y)
                h.chev:SetOpen(not collapsed[sec])
                h.text:SetText(SECTION_LABEL[sec])
                local sum
                if short > 0 then sum = ORANGE .. ("%d short"):format(short) .. "|r"
                elseif bank > 0 then sum = YELLOW .. ("%d in bank"):format(bank) .. "|r"
                else sum = GREEN .. "All ready|r" end
                h.sum:SetText(sum)
                h:Show()
                y = y + 24
                if not collapsed[sec] then
                    for _, x in ipairs(list) do
                        if show == nil or x.at == show then
                            nRow = nRow + 1
                            local r = Row(nRow, child)
                            r.e = x.e
                            r:ClearAllPoints()
                            r:SetPoint("TOPLEFT", 0, -y)
                            r.icon:SetTexture(B.Icon(x.e))
                            r.label:SetText(B.Name(x.e))
                            local ah = B.ahOpen and not x.e.gear -- (gear: a drop, not sold)
                            r.ah:SetShown(ah and true or false)
                            r.label:SetPoint("RIGHT", ah and -22 or 0, 0)
                            r.lasts:SetText(x.e.dur and x.e.dur > 0 and B.FormatDur(x.e.dur) or "")
                            r.bring:SetText(B.Bring(set, x.e))
                            r.bags:SetText(B.Bags(x.e))
                            local bk = B.Bank(c, x.e)
                            r.bank:SetText(bk and bk or "-")
                            r.status:SetText(x.text)
                            Mark(r, x.st)
                            local lit = focus ~= nil and x.e.key == focus
                            r.lit:SetShown(lit)
                            if lit then focusY = y end
                            r:Show()
                            y = y + 25
                        end
                    end
                end
                y = y + 4
            end
        end
    end
    for i = nRow + 1, #rows do rows[i]:Hide() end
    for i = nHead + 1, #headsPool do headsPool[i]:Hide() end
    if not any then
        frame.empty:SetText("This set has no consumables yet. Click Edit set to add some.")
    elseif not shownAny then
        frame.empty:SetText("Nothing with that status.")
    end
    frame.empty:SetShown(not shownAny)
    child:SetHeight(math.max(y, 10))

    -- Under the list: what buying the rest would cost (blank when nothing's priced).
    local note = ""
    if buy > 0 then
        note = "|cfff0e6cfTo buy what you're short of: about " .. B.Money(buy)
            .. (unpriced > 0 and (" (no price for %d)"):format(unpriced) or "") .. ".|r"
    end
    frame.note:SetText(note)

    -- The button by the set: Search AH at the auction house (what's short,
    -- after the bank), otherwise Take from bank (what it would move).
    if B.ahOpen and not B.bankOpen then
        local n = set and #ShortNames(set) or 0
        frame.take.mode, frame.take.n = "ah", n
        frame.take:SetText(n > 0 and ("Search AH (%d)"):format(n) or "Search AH")
        frame.take:SetEnabled(n > 0 and B.CanSearchMany())
    else
        local n = (set and not take) and #TakeList(set) or 0
        frame.take.mode, frame.take.n = "bank", n
        frame.take:SetText(take and "Taking..." or (n > 0 and ("Take from bank (%d)"):format(n) or "Take from bank"))
        frame.take:SetEnabled(B.bankOpen and not take and n > 0 or false)
    end

    -- The count buttons.
    local total = count[0] + count[1] + count[2]
    for _, b in ipairs(frame.showBtns) do
        local n = b.st == nil and total or count[b.st]
        b.text:SetText(("%s %d"):format(b.label, n))
        local on = show == b.st
        b.sel:SetShown(on)
        local col = b.st and MARK[b.st] or UI.TEXT
        b.text:SetTextColor(col[1], col[2], col[3])
        b:SetWidth(b.text:GetStringWidth() + 18)
    end

    -- Opened at an item: bring its row into view.
    local sf = frame.scroll
    local max = math.max(0, child:GetHeight() - sf:GetHeight())
    if focusY and jump then
        jump = nil
        sf:SetVerticalScroll(math.min(max, math.max(0, focusY - 60)))
    else
        sf:SetVerticalScroll(math.min(max, sf:GetVerticalScroll()))
    end
end

local function ShowButton(parent, st, label)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(60, 20)
    UI.Well(b, 0.7)
    b.sel = b:CreateTexture(nil, "ARTWORK")
    b.sel:SetAllPoints()
    b.sel:SetColorTexture(UI.GOLD[1], UI.GOLD[2], UI.GOLD[3], 0.28)
    b.sel:Hide()
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(UI.GOLD[1], UI.GOLD[2], UI.GOLD[3], 0.12)
    b.text = UI.Text(b, "GameFontHighlightSmall")
    b.text:SetPoint("CENTER")
    b.st, b.label = st, label
    b:SetScript("OnClick", function()
        cdb().prepShow = st
        focus = nil
        Prep.Repaint(true)
    end)
    return b
end

local function Build()
    local f = UI.Window("ConsumablesManagerPrep", "Consumables Manager: Shop & Prep", W, H, kit.db, "prepPos")
    frame = f
    local l = UI.Text(f, "GameFontHighlightSmall", "Set")
    l:SetPoint("TOPLEFT", 16, -(UI.TOP + 6))
    f.picker = UI.Picker(f, 124, function()
        local list = {}
        for _, s in ipairs(cdb().sets) do list[#list + 1] = { s.id, s.name } end
        return list
    end, function() local s = TheSet() return s and s.id end, function(v) which = v focus = nil Prep.Repaint(true) end)
    f.picker:SetPoint("LEFT", l, "RIGHT", 8, 0)

    -- Take from bank with the bank open; Search AH with the auction house open.
    f.take = UI.Button(f, "Take from bank", 130, 22, function(self)
        if self.mode == "ah" then
            local names = ShortNames(TheSet())
            local via = B.SearchAH(names)
            if via then kit:Print(("Searching the auction house for %d %s (%s)."):format(#names, #names == 1 and "item" or "items", via))
            else kit:Print("Couldn't search the auction house: is it open?") end
        else
            TakeStart()
        end
    end)
    local edit = UI.Button(f, "Edit set", 64, 22, function()
        local s = TheSet()
        if s then ns.Sets.Open(kit, s.id) end
    end)
    edit:SetPoint("LEFT", f.picker, "RIGHT", 8, 0)
    UI.Tip(edit, function() GameTooltip:AddLine("Change what's in this set.") end)
    f.take:SetPoint("LEFT", edit, "RIGHT", 8, 0)
    UI.Tip(f.take, function(self)
        if self.mode == "ah" then
            GameTooltip:AddLine("Search the auction house")
            if not B.CanSearchMany() then
                GameTooltip:AddLine("Searching for several at once needs Auctionator. Use the magnifier on each row instead.", 0.8, 0.8, 0.8, true)
            elseif (self.n or 0) == 0 then
                GameTooltip:AddLine("Nothing this set is short of.", 0.8, 0.8, 0.8, true)
            else
                GameTooltip:AddLine(("Searches Auctionator's Shopping tab for the %d %s this set is short of, after what's in your bank. The magnifier on a row searches for just that one."):format(
                    self.n, self.n == 1 and "item" or "items"), 0.8, 0.8, 0.8, true)
            end
            return
        end
        GameTooltip:AddLine("Take from bank")
        if take then
            GameTooltip:AddLine("Moving things to your bags...", 0.8, 0.8, 0.8, true)
        elseif not B.bankOpen then
            GameTooltip:AddLine("Open your bank, then click here to move what this set is short of to your bags, up to each Bring count. At the auction house, this searches for what you're short of.", 0.8, 0.8, 0.8, true)
        elseif (self.n or 0) == 0 then
            GameTooltip:AddLine("Nothing this set is short of is in your bank.", 0.8, 0.8, 0.8, true)
        else
            GameTooltip:AddLine(("Moves %d %s this set is short of from your bank to your bags, up to each Bring count."):format(
                self.n, self.n == 1 and "item" or "items"), 0.8, 0.8, 0.8, true)
        end
    end)

    -- All / Short / In bank / Ready, right to left from the window's edge.
    f.showBtns = {}
    local prev
    for i = #SHOW, 1, -1 do
        local b = ShowButton(f, SHOW[i][1], SHOW[i][2])
        if prev then b:SetPoint("RIGHT", prev, "LEFT", 1, 0) else b:SetPoint("TOPRIGHT", -16, -(UI.TOP + 3)) end
        prev = b
        f.showBtns[#f.showBtns + 1] = b
    end

    local cols = {
        { "Consumable", COLS.name }, { "Lasts", COLS.lasts }, { "Bring", COLS.bring + 22 },
        { "Bags", COLS.bags }, { "Bank", COLS.bank }, { "Status", COLS.status },
    }
    for _, c in ipairs(cols) do
        local t = UI.Text(f, "GameFontNormalSmall", c[1], UI.DIM)
        t:SetPoint("TOPLEFT", 16 + c[2], -(UI.TOP + 38))
    end
    local rule = UI.Line(f, 0.25)
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", 16, -(UI.TOP + 54))
    rule:SetPoint("TOPRIGHT", -16, -(UI.TOP + 54))
    local sf, child = UI.Scroll(f, W - 40, H - (UI.TOP + 62) - 14 - FOOT_H)
    sf:SetPoint("TOPLEFT", 16, -(UI.TOP + 62))
    f.scroll, f.child = sf, child
    f.empty = UI.Text(child, "GameFontDisable", "This set has no consumables yet. Click Edit set to add some.")
    f.empty:SetPoint("TOPLEFT", 8, -10)

    -- Under the list: the cost to buy what's short.
    local rule2 = UI.Line(f, 0.2)
    rule2:SetHeight(1)
    rule2:SetPoint("BOTTOMLEFT", 16, 12 + FOOT_H)
    rule2:SetPoint("BOTTOMRIGHT", -16, 12 + FOOT_H)
    local note = UI.Text(f, "GameFontDisableSmall", "")
    note:SetPoint("BOTTOMLEFT", 16, 12)
    note:SetWidth(W - 32)
    note:SetHeight(FOOT_H - 4)
    note:SetJustifyV("TOP")
    f.note = note

    f:SetScript("OnHide", function() focus = nil end)
end

-- Open on one set (the sets page's button).
function Prep.Open(k, id)
    Prep.Toggle(k, true)
    if not frame then return end
    which, focus = id, nil
    frame:Raise()
    Prep.Repaint(true)
end

function Prep.Toggle(k, show)
    kit = k or ns.kit
    if not kit.cdb or not kit.cdb.sets then return end
    if not frame then Build() end
    if show == nil then show = not frame:IsShown() end
    if show then
        which = cdb().active -- (opens on the set in use, and stays on it if the rules switch sets)
        frame:Show()
        Prep.Repaint(true)
    else
        frame:Hide()
    end
end

-- Open at an item's row: its section open, nothing filtered out, the row lit.
function Prep.Show(k, e)
    kit = k or ns.kit
    if not kit.cdb or not kit.cdb.sets then return end
    if not frame then Build() end
    which = cdb().active
    if e then
        local c = cdb()
        focus, jump = e.key, true
        c.prepShow = nil
        if c.prepCollapsed then c.prepCollapsed[e.section] = nil end
        local key = e.key
        if C_Timer and C_Timer.After then
            C_Timer.After(4, function()
                if focus == key then focus = nil Prep.Repaint() end
            end)
        end
    end
    frame:Show()
    Prep.Repaint(true)
end
