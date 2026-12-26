local addonName, ns = ...

---------------------------------------------------------------------------
-- Consumables Manager: what you carry, what's on you, and your sets.
--
-- The catalog joins the data files (Data.lua and its Gear, Food.lua, Weapon.lua, Scrolls.lua)
-- into one list of entries the kit, the sets page and Shop & Prep all share.
-- Everything is matched by ID (item, spell, instance), never by name, so it
-- works in any client language.
---------------------------------------------------------------------------

local B = {}
ns.B = B

ns.MEDIA = "Interface\\AddOns\\" .. addonName .. "\\media\\"

-- Sections, in the order the kit and the panels show them.
B.SECTIONS = {
    { key = "flask",  name = "Flasks" },
    { key = "off",    name = "Offensive" },
    { key = "def",    name = "Defensive" },
    { key = "stat",   name = "Stat buffs" },
    { key = "weapon", name = "Weapon buffs" },
    { key = "combat", name = "Combat potions" },
    { key = "food",   name = "Food" },
    { key = "other",  name = "Other" },
}
B.SECTION_NAME, B.SECTION_ORDER = {}, {}
for i, s in ipairs(B.SECTIONS) do
    B.SECTION_NAME[s.key] = s.name
    B.SECTION_ORDER[s.key] = i
end

-- Status colours (the mockup's): up, running low, missing, none in your bags.
B.COLOR = {
    ok      = { 0.31, 0.75, 0.38 },
    low     = { 0.91, 0.78, 0.25 },
    missing = { 0.94, 0.54, 0.16 },
    empty   = { 0.66, 0.42, 0.88 },
}

local XP_SPELL = 1243969 -- the +5% XP part of Forever food: shared, never a stat buff

---------------------------------------------------------------------------
-- Catalog
---------------------------------------------------------------------------

B.catalog = {}  -- [key] = entry
B.list = {}     -- every entry, in section then level order
local grpSpells = { flask = {}, zanza = {}, wellfed = {}, familiar = {} } -- spells that fill a one-at-a-time group
local wgrps = {} -- weapon buff kinds: [wgrp] = { enchants = { [id] = true }, buffs = { [spell] = true }, items = { id, ... } }

local function SectionOf(e, id)
    if ns.StatBuffs and ns.StatBuffs[id] then return "stat" end
    if e.cat == "scroll" then return "other" end -- (mage scrolls: buffs, imbues and count-only alike)
    if e.cat == "gear" then return "other" end   -- (Headmaster's Charge: a Use: buff, not used up)
    if e.cat == "flask" then return "flask" end
    if e.cat == "weapon" then return "weapon" end
    if e.kind == "combat" or e.kind == "restore" then return "combat" end
    if e.cat == "food" or e.cat == "drink" then return "food" end
    if e.kind == "buff" and e.side == "off" then return "off" end
    if e.kind == "buff" and e.side == "def" then return "def" end
    return "other"
end

-- Food and drink you eat or drink for its buff (Well Fed or not): the buff
-- lands after a few seconds of eating.
function B.IsFood(e) return e.cat == "food" or e.cat == "drink" end

-- Items from here up only exist in Blizzard's Forever data, not on OctoWoW:
-- they are left out. (Delete the test in AddItem to get them back.)
local FIRST_FOREVER_ID = 200000

local function AddItem(id, d)
    if id >= FIRST_FOREVER_ID then return end
    local e = {
        key = "i:" .. id, isItem = true, id = id, n = d.n, lv = d.lv or 1, buff = d.buff,
        dur = d.dur or 0, grp = d.grp, tags = d.t or {}, same = d.same, kind = d.kind, sub = d.sub,
        cat = d.cat, side = d.side, wgrp = d.wgrp, enchant = d.enchant, class = d.class, create = d.create, bg = d.bg,
    }
    e.section = SectionOf(d, id)
    e.gear = d.cat == "gear" -- (not used up: one is enough, and it counts while equipped)
    -- Keep-up buffs: pips and reminders. The rest (combat potions, and the
    -- count-only mage scrolls under Other) sit under the kit and only count.
    e.tracked = not (d.kind == "combat" or d.kind == "restore")
    B.catalog[e.key] = e
    if e.grp and e.buff and e.buff ~= XP_SPELL then grpSpells[e.grp][e.buff] = true end
    if e.wgrp then
        local w = wgrps[e.wgrp] or { enchants = {}, buffs = {}, items = {} }
        wgrps[e.wgrp] = w
        if e.enchant then w.enchants[e.enchant] = true end
        if e.buff then w.buffs[e.buff] = true end
        w.items[#w.items + 1] = id
    end
end

-- Items with no level requirement that you can't get until much later:
-- the level you can first get them at, used in place of their level.
local AVAILABLE_AT = {
    [8410] = 45, [8411] = 45, [8412] = 45, [8423] = 45, [8424] = 45, -- Blasted Lands (Bloodmage Lynnore)
    [281234] = 55,                                                    -- Potion of Winterspring Shrouding
}

for id, d in pairs(ns.Consumables or {}) do AddItem(id, d) end
for id, lv in pairs(AVAILABLE_AT) do
    local e = B.catalog["i:" .. id]
    if e then e.lv = math.max(e.lv, lv) end
end
for id, d in pairs(ns.Food or {}) do AddItem(id, d) end
for id, d in pairs(ns.WeaponBuffs or {}) do AddItem(id, d) end
for id, d in pairs(ns.Scrolls or {}) do AddItem(id, d) end
for id, d in pairs(ns.Gear or {}) do AddItem(id, d) end
-- OctoWoW items (Octo.lua): never override a Forever entry.
for id, d in pairs(ns.Octo or {}) do
    if not B.catalog["i:" .. id] then
        AddItem(id, d)
        B.catalog["i:" .. id].octo = true
    end
end

-- OctoWoW items carry no buff spell ID: take the item's Use: spell from the client.
-- Not for food (the Use: spell is the eating; Well Fed is found by name) or weapons.
local function ResolveBuff(e)
    if not e.octo or e.buff or e.wgrp or e.grp == "wellfed" then return end
    if C_Item and C_Item.GetItemSpell then
        local _, spell = C_Item.GetItemSpell(e.id)
        e.buff = spell
    end
end

-- Twins (a second item ID for the same potion): counted together, used whichever you have.
for _, e in pairs(B.catalog) do
    if e.same then
        local main = B.catalog["i:" .. e.same]
        if main then
            main.twins = main.twins or {}
            main.twins[#main.twins + 1] = e.id
            e.twinOf = main.key
        end
    end
end

for _, e in pairs(B.catalog) do
    if not e.twinOf then B.list[#B.list + 1] = e end
end
table.sort(B.list, function(a, b)
    local sa, sb = B.SECTION_ORDER[a.section], B.SECTION_ORDER[b.section]
    if sa ~= sb then return sa < sb end
    if a.lv ~= b.lv then return a.lv < b.lv end
    return (a.n or "") < (b.n or "")
end)

---------------------------------------------------------------------------
-- Names and icons (the client's own, in its language)
---------------------------------------------------------------------------

local U -- KitCore.U, once Kit Core has loaded
function B.SetU(u) U = u end

local function SpellName(id) return id and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) or nil end
local function ItemName(id)
    local n = id and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if not n and id and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    return n
end
local function ItemIcon(id) return id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or 134400 end

function B.Name(e)
    if not e then return "?" end
    return ItemName(e.id) or e.n
end

function B.Icon(e)
    if not e then return 134400 end
    return ItemIcon(e.id)
end

-- Item tooltip on GameTooltip, which the caller owns.
function B.TipEntry(e)
    if GameTooltip.SetItemByID then
        GameTooltip:SetItemByID(e.id)
    else
        GameTooltip:AddLine(B.Name(e))
    end
end

function B.FormatDur(sec)
    if not sec or sec <= 0 then return "-" end
    if sec >= 3600 then
        local h, m = math.floor(sec / 3600), math.floor((sec % 3600) / 60)
        return m > 0 and (h .. "h " .. m .. "m") or (h .. "h")
    end
    if sec >= 60 then return math.ceil(sec / 60) .. "m" end
    return math.ceil(sec) .. "s"
end

---------------------------------------------------------------------------
-- What it costs (from Auctionator's last scan, when Auctionator is loaded)
---------------------------------------------------------------------------

local function PriceAPI()
    local a = Auctionator
    local v1 = a and a.API and a.API.v1
    return v1 and v1.GetAuctionPriceByItemID or nil
end

function B.HasPrices() return PriceAPI() ~= nil end

-- An item's auction price in copper (the cheapest of it and its twins), or
-- nil when Auctionator isn't there or has never seen it.
function B.Price(e)
    local get = PriceAPI()
    if not (get and e and e.id) then return nil end
    local best
    for _, id in ipairs({ e.id, unpack(e.twins or {}) }) do
        local ok, p = pcall(get, "ConsumablesManager", id)
        if ok and type(p) == "number" and p > 0 and (not best or p < best) then best = p end
    end
    return best
end

-- Search the auction house (it has to be open) for items, by their names in
-- your client's language. With Auctionator: its Shopping tab, every name at
-- once, exact matches. Without: the game's own search box, the first name
-- only (it matches part of a name, so "Mana Potion" finds Greater ones too).
-- Returns where the search went ("Auctionator", "Browse", "search box"), or
-- nil when it couldn't go out.
function B.CanSearchMany()
    local v1 = Auctionator and Auctionator.API and Auctionator.API.v1
    return v1 and v1.MultiSearchExact and true or false
end
function B.SearchAH(names)
    if not (names and names[1]) then return nil end
    if B.CanSearchMany() then
        local ok, err = pcall(Auctionator.API.v1.MultiSearchExact, "ConsumablesManager", names)
        if ok then return "Auctionator" end
        B.searchError = err -- (then the game's own search, below)
    end
    local name = names[1]
    if BrowseName and AuctionFrameBrowse_Search then -- (the classic auction house: its Browse tab)
        if AuctionFrame and AuctionFrame.selectedTab ~= 1 and AuctionFrameTab1 and AuctionFrameTab_OnClick then
            AuctionFrameTab_OnClick(AuctionFrameTab1)
        end
        BrowseName:SetText(name)
        AuctionFrameBrowse_Search()
        return "Browse"
    end
    local bar = AuctionHouseFrame and AuctionHouseFrame.SearchBar
    if bar and bar.SearchBox and bar.StartSearch then
        bar.SearchBox:SetText(name)
        bar:StartSearch()
        return "search box"
    end
    return nil
end

-- Copper as short text: "12g 40s", "85s", "40c". Over 100g, gold only.
function B.Money(copper)
    if not copper then return "" end
    copper = math.floor(copper + 0.5)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local G, S, C = "|cffffd100g|r", "|cffc7c7cfs|r", "|cffeda55fc|r"
    if g >= 100 then return g .. G end
    if g > 0 then return s > 0 and (g .. G .. " " .. s .. S) or (g .. G) end
    if s > 0 then return c > 0 and (s .. S .. " " .. c .. C) or (s .. S) end
    return c .. C
end

---------------------------------------------------------------------------
-- What you carry
---------------------------------------------------------------------------

local function Count(id, bank)
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id, bank and true or false) or 0 end
    if GetItemCount then return GetItemCount(id, bank and true or false) or 0 end
    return 0
end

-- Whether gear (Headmaster's Charge) is equipped.
function B.Equipped(e)
    if not (e and e.gear) then return false end
    local f = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
    return f and f(e.id) and true or false
end

-- In your bags, twins included. Gear counts while equipped too.
function B.Bags(e)
    if not e then return 0 end
    local n = Count(e.id)
    for _, t in ipairs(e.twins or {}) do n = n + Count(t) end
    if n == 0 and B.Equipped(e) then n = 1 end
    return n
end

-- Which item ID to use: the main one if you have it, else a twin you have.
function B.UseID(e)
    if Count(e.id) > 0 then return e.id end
    for _, t in ipairs(e.twins or {}) do
        if Count(t) > 0 then return t end
    end
    return e.id
end

-- Charges left on the item in a bag slot (oils have 5 and go down as you use
-- them), or nil for an item with no charges. Read off the tooltip with the
-- client's own charges line, so it works in any language.
local chargesPat
local function ChargesPattern()
    if chargesPat ~= nil then return chargesPat end
    chargesPat = false
    local s = type(ITEM_SPELL_CHARGES) == "string" and ITEM_SPELL_CHARGES
    if s then
        s = s:gsub("|4[^;]*;", "\1")          -- the singular/plural choice
        s = s:gsub("%%d", "\2")
        s = s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
        s = s:gsub("\1", ".-")
        s = s:gsub("\2", "(%%d+)")
        chargesPat = "^%s*" .. s .. "%s*$"
    end
    return chargesPat
end

local scanTip
local function TipLines(bag, slot)
    local out = {}
    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        local data = C_TooltipInfo.GetBagItem(bag, slot)
        for _, line in ipairs(data and data.lines or {}) do
            if line.leftText then out[#out + 1] = line.leftText end
        end
        return out
    end
    if not scanTip then
        scanTip = CreateFrame("GameTooltip", "ConsumablesManagerScanTip", nil, "GameTooltipTemplate")
    end
    scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
    scanTip:ClearLines()
    scanTip:SetBagItem(bag, slot)
    for i = 1, scanTip:NumLines() do
        local fs = _G["ConsumablesManagerScanTipTextLeft" .. i]
        local t = fs and fs:GetText()
        if t then out[#out + 1] = t end
    end
    scanTip:Hide()
    return out
end

local function Charges(bag, slot)
    local pat = ChargesPattern()
    if not pat then return nil end
    for _, t in ipairs(TipLines(bag, slot)) do
        local n = t:match(pat)
        if n then return tonumber(n) end
    end
    return nil
end

local Container = C_Container or {}
local function SlotItem(bag, slot)
    if Container.GetContainerItemID then return Container.GetContainerItemID(bag, slot) end
    if GetContainerItemID then return GetContainerItemID(bag, slot) end
    if Container.GetContainerItemInfo then
        local i = Container.GetContainerItemInfo(bag, slot)
        return i and i.itemID
    end
end

-- The bag slot to use a weapon buff from: the one with the fewest charges
-- left (so a 4-charge oil goes before a fresh 5-charge one, and you don't end
-- up with a bag of 1- and 2-charge oils). Equal charges, or no charges at
-- all (stones), go by bag order. nil, nil if you have none.
function B.WeaponSlot(e)
    if not e then return nil end
    local ids = { [e.id] = true }
    for _, t in ipairs(e.twins or {}) do ids[t] = true end
    local numSlots = Container.GetContainerNumSlots or GetContainerNumSlots
    if not numSlots then return nil end
    local bestBag, bestSlot, bestN
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, numSlots(bag) or 0 do
            local id = SlotItem(bag, slot)
            if id and ids[id] then
                local n = Charges(bag, slot) or math.huge
                if not bestN or n < bestN then bestBag, bestSlot, bestN = bag, slot, n end
            end
        end
    end
    return bestBag, bestSlot
end

-- In the bank, as of your last visit (nil: never seen).
function B.Bank(cdb, e)
    if not e then return 0 end
    local bank = cdb.bank or {}
    local n, seen = 0, false
    for _, id in ipairs({ e.id, unpack(e.twins or {}) }) do
        if bank[id] then n, seen = n + bank[id], true end
    end
    if not seen and not cdb.bankSeen then return nil end
    return n
end

-- While the bank is open: what's in it for every catalog item (bags + bank
-- minus bags).
function B.ReadBank(cdb)
    cdb.bank = {}
    for _, e in pairs(B.catalog) do
        if e.isItem then
            local inBank = Count(e.id, true) - Count(e.id)
            if inBank > 0 then cdb.bank[e.id] = inBank end
        end
    end
    cdb.bankSeen = true
end

---------------------------------------------------------------------------
-- What's on you
---------------------------------------------------------------------------

local Sealed = function(v) return type(issecretvalue) == "function" and issecretvalue(v) end

local auras = {}   -- [spellID] = expiration time (0: doesn't run out)
B.auras = auras

-- Well Fed: the aura you get after eating isn't the stat spell the food's
-- tooltip links, so it's found by the client's own name for Well Fed (spell
-- 19705, in whatever language the client runs), the same way Camping Kit does.
local WELL_FED_SPELL = 19705
local wellFedName
B.wellFed = false -- its expiration time (0: doesn't run out), or false

-- One pass over your helpful auras. Keeps what it had when the game won't
-- say (hidden in a fight).
-- When the game hides your buffs from addons (in a fight, and in dungeons
-- and raids), the kit keeps what it last saw and adds what it sees you use
-- (B.used): an item leaving your bags, or a spell you cast.
B.aurasHidden = false
B.used = {} -- [entry key] = GetTime() its buff ends (0: doesn't run out)

local function Hidden()
    B.aurasHidden = true
    return false
end

function B.ScanAuras()
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return Hidden() end
    local fresh, fed = {}, false
    wellFedName = wellFedName or SpellName(WELL_FED_SPELL)
    for i = 1, 60 do
        local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not ok then return Hidden() end
        if not a then break end
        if Sealed(a) then return Hidden() end
        local id, exp = a.spellId, a.expirationTime
        if Sealed(id) then return Hidden() end
        if id then fresh[id] = (exp and not Sealed(exp)) and exp or 0 end
        local name = a.name
        if wellFedName and name and not Sealed(name) and name == wellFedName then
            fed = (exp and not Sealed(exp)) and exp or 0
            B.wellFedSpell = id
        end
    end
    B.wellFed = fed
    wipe(auras)
    for k, v in pairs(fresh) do auras[k] = v end
    B.aurasHidden = false
    wipe(B.used) -- (the real buffs are readable again)
    return true
end

-- You used something while your buffs are hidden: count its buff as on.
function B.NoteUse(e)
    if not e or not B.aurasHidden then return end
    local dur = e.dur or 0
    if B.IsFood(e) then dur = dur + 10 end -- (the buff lands after eating or drinking)
    B.used[e.key] = dur > 0 and (GetTime() + dur) or 0
end

-- Items that left your bags since the last look (used, while buffs are hidden).
local lastBags = {}
function B.NoteBagDrops(entries)
    for _, e in ipairs(entries) do
        if e.isItem and e.tracked then
            local n = B.Bags(e)
            local was = lastBags[e.key]
            if was and n < was then B.NoteUse(e) end
            lastBags[e.key] = n
        end
    end
end

-- A spell you cast (your own casts stay readable): an item's buff spell.
function B.NoteCast(spellID)
    if not spellID or Sealed(spellID) or not B.aurasHidden then return end
    for _, e in pairs(B.catalog) do
        if e.isItem and e.buff == spellID and not B.IsFood(e) then
            B.NoteUse(e)
        end
    end
end

-- Temporary enchants on your weapons (stones, oils, imbues): a hand can
-- carry several in Forever. C_Item.GetWeaponEnchantInfo lists them all.
local hands = {} -- { { id = enchant ID, icon = icon, exp = GetTime() it ends or 0 }, ... }
B.hands = hands
local WEAPON_SLOTS = { (Enum and Enum.WeaponSlot and Enum.WeaponSlot.MainHand) or 0,
                       (Enum and Enum.WeaponSlot and Enum.WeaponSlot.OffHand) or 1 }

function B.ScanHands()
    local fresh = {}
    if C_Item and C_Item.GetWeaponEnchantInfo then
        for _, slot in ipairs(WEAPON_SLOTS) do
            local ok, list = pcall(C_Item.GetWeaponEnchantInfo, slot)
            if not ok or Sealed(list) then return false end
            if type(list) == "table" then
                for _, e in ipairs(list) do
                    if type(e) == "table" and e.hasEnchant and not Sealed(e.hasEnchant) then
                        local ms = not Sealed(e.timeLeft) and e.timeLeft or nil
                        fresh[#fresh + 1] = {
                            id = not Sealed(e.enchantID) and e.enchantID or nil,
                            icon = not Sealed(e.enchantIconID) and e.enchantIconID or nil,
                            exp = (ms and ms > 0) and (GetTime() + ms / 1000) or 0,
                        }
                    end
                end
            end
        end
    elseif GetWeaponEnchantInfo then
        -- (older clients: one enchant per hand, no ID)
        local ok, hasMain, mainMs, _, mainID, hasOff, offMs, _, offID = pcall(GetWeaponEnchantInfo)
        if not ok then return false end
        if hasMain then fresh[#fresh + 1] = { id = mainID, exp = (mainMs or 0) > 0 and GetTime() + mainMs / 1000 or 0 } end
        if hasOff then fresh[#fresh + 1] = { id = offID, exp = (offMs or 0) > 0 and GetTime() + offMs / 1000 or 0 } end
    end
    wipe(hands)
    for i, h in ipairs(fresh) do hands[i] = h end
    return true
end

-- The icons a weapon buff kind's items have (an enchant showing one counts).
local function KindIcons(w)
    if w.icons and w.iconsDone then return w.icons end
    w.icons = w.icons or {}
    local all = true
    for _, id in ipairs(w.items) do
        local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
        if icon then w.icons[icon] = true else all = false end
    end
    w.iconsDone = all
    return w.icons
end

-- Icons that more than one kind's items have (the mage imbue scrolls share a
-- few between them): an enchant showing one of those can't say which kind
-- it is, so only its enchant ID counts.
local sharedIcons, sharedDone = {}, false
local function SharedIcons()
    if sharedDone then return sharedIcons end
    local owner, all = {}, true
    wipe(sharedIcons)
    for g, w in pairs(wgrps) do
        local icons = KindIcons(w)
        if not w.iconsDone then all = false end
        for icon in pairs(icons) do
            if owner[icon] and owner[icon] ~= g then sharedIcons[icon] = true end
            owner[icon] = owner[icon] or g
        end
    end
    sharedDone = all
    return sharedIcons
end

-- Seconds left on an entry's buff: false when it's not on you, true when
-- it's on and doesn't run out. A one-at-a-time group (flask, Zanza, Well
-- Fed) counts as up when any of its buffs is on you.
function B.Left(e)
    ResolveBuff(e)
    local best
    local function Take(exp)
        if exp == 0 then best = true return end
        if best == true then return end
        local left = exp - GetTime()
        if left > 0 and (not best or left > best) then best = left end
    end
    if e.wgrp then
        -- Any rank of the same kind: as a buff on you (warlock stones), or
        -- on a weapon, by enchant ID or by the enchant showing its icon.
        local w = wgrps[e.wgrp]
        for id in pairs(w.buffs) do
            if auras[id] then Take(auras[id]) end
        end
        if not best then
            local icons, shared = KindIcons(w), SharedIcons()
            for _, h in ipairs(hands) do
                if (h.id and w.enchants[h.id]) or (h.icon and icons[h.icon] and not shared[h.icon]) then Take(h.exp) end
            end
        end
    else
        if e.buff and auras[e.buff] then Take(auras[e.buff]) end
        if not best and e.grp == "wellfed" and B.wellFed then Take(B.wellFed) end
        if not best and e.grp and grpSpells[e.grp] then
            for id in pairs(grpSpells[e.grp]) do
                if auras[id] then Take(auras[id]) end
            end
        end
    end
    -- (buffs hidden: what you used since, this entry or one of its group)
    if B.aurasHidden then
        local u = B.used[e.key]
        if u then Take(u) end
        if e.grp or e.wgrp then
            for k, x in pairs(B.used) do
                local o = B.catalog[k]
                if o and ((e.grp and o.grp == e.grp) or (e.wgrp and o.wgrp == e.wgrp)) then Take(x) end
            end
        end
    end
    return best or false
end

-- Class-only items (warlock stones, mage scrolls): only for that class.
function B.ForClass(e)
    if not e.class then return true end
    local _, me = UnitClass("player")
    return e.class == me
end

---------------------------------------------------------------------------
-- Sets (per character)
---------------------------------------------------------------------------

function B.NewSet(cdb, name, items)
    cdb.nextSet = (cdb.nextSet or 0) + 1
    local s = { id = cdb.nextSet, name = name, items = items or {}, bring = {}, lowMin = 5 }
    cdb.sets[#cdb.sets + 1] = s
    return s
end

-- The set every character has from the start (and the three for its specs).
B.DEFAULT_SET = "Default"

-- The five empty sets earlier versions started with.
local OLD_STARTERS = { ["Raid"] = true, ["Dungeon"] = true, ["PvP"] = true, ["Fire Res"] = true, ["Open World"] = true }

function B.InitSets(cdb)
    cdb.sets = cdb.sets or {}
    -- Still exactly those five, and nothing ever put in them: start over
    -- with the one filled set (nothing of yours is lost).
    if #cdb.sets == 5 then
        local untouched = true
        for _, s in ipairs(cdb.sets) do
            if not OLD_STARTERS[s.name] or #(s.items or {}) > 0 or next(s.bring or {}) or next(s.noNeed or {}) then
                untouched = false
            end
        end
        if untouched then cdb.sets, cdb.raidSets = {}, {} end
    end
    if #cdb.sets == 0 then
        -- Four to start with, each filled for your level: an everyday one
        -- (no flask, a couple of elixirs), in use from the start, and a raid
        -- set for each of your class's specs. No rule points anywhere yet:
        -- which spec's set a raid uses is yours to say.
        local level = UnitLevel("player") or 1
        local s = B.NewSet(cdb, B.DEFAULT_SET, B.FillItems(level))
        for _, spec in ipairs(B.Specs()) do B.NewSet(cdb, spec.name, B.FillItems(level, spec)) end
        cdb.auto = {}
        cdb.active = s.id
    end
    cdb.auto = cdb.auto or {}
    cdb.raidSets = cdb.raidSets or {}
    -- (overrides were saved by instance ID before; Onyxia's carries over, the old raids go)
    if cdb.raidSets[249] then cdb.raidSets.ony = cdb.raidSets.ony or cdb.raidSets[249] end
    for k in pairs(cdb.raidSets) do if type(k) == "number" then cdb.raidSets[k] = nil end end
    cdb.bank = cdb.bank or {}
    if not B.SetByID(cdb, cdb.active) then cdb.active = cdb.sets[1] and cdb.sets[1].id end
    -- (drop anything a set holds that's no longer in the catalog)
    for _, s in ipairs(cdb.sets) do
        local keep = {}
        for _, k in ipairs(s.items) do if B.catalog[k] then keep[#keep + 1] = k end end
        s.items = keep
        s.bring = s.bring or {}
        s.lowMin = s.lowMin or 5
    end
end

function B.SetByID(cdb, id)
    for _, s in ipairs(cdb.sets or {}) do if s.id == id then return s end end
end

function B.Active(cdb) return B.SetByID(cdb, cdb.active) end

function B.Has(set, key)
    for i, k in ipairs(set.items) do if k == key then return i end end
end

function B.Toggle(set, key)
    local i = B.Has(set, key)
    if i then
        table.remove(set.items, i)
        if set.lowFor then set.lowFor[key] = nil end -- (its own running-low time goes with it)
    else
        set.items[#set.items + 1] = key
    end
end

-- When an item counts as running low, in minutes left: its own time in this
-- set if it has one, otherwise the set's.
function B.LowMin(set, e)
    local own = set and e and set.lowFor and set.lowFor[e.key]
    return own or (set and set.lowMin) or 5
end

-- Copies of a set's per-item running-low times (nil when it has none).
function B.CopyLowFor(set)
    if not (set and set.lowFor and next(set.lowFor)) then return nil end
    local t = {}
    for k, v in pairs(set.lowFor) do t[k] = v end
    return t
end

function B.CopySet(cdb, set)
    local items, bring = {}, {}
    for i, k in ipairs(set.items) do items[i] = k end
    for k, v in pairs(set.bring) do bring[k] = v end
    local s = B.NewSet(cdb, set.name .. " (copy)", items)
    s.bring, s.lowMin, s.lowFor = bring, set.lowMin, B.CopyLowFor(set)
    if set.noNeed then
        s.noNeed = {}
        for k, v in pairs(set.noNeed) do s.noNeed[k] = v end
    end
    return s
end

---------------------------------------------------------------------------
-- Filling a set for your class
---------------------------------------------------------------------------

-- How many of each main type a filled set gets, at most. Elixirs stack
-- (Forever has no battle / guardian limit), so a raid set takes every
-- offensive kind the spec wants most, and a few defensive ones; a flask, a
-- weapon buff and food are one at a time. core: only the kinds on the fill
-- order with nothing on them the class can't use.
local FILL = { { "flask", 1 }, { "off", 6, core = true }, { "def", 3 }, { "weapon", 1 }, { "food", 1 } }
-- The everyday set, for out in the world: no flask, and a couple of elixirs.
local FILL_LIGHT = { { "off", 2, core = true }, { "def", 1 }, { "weapon", 1 }, { "food", 1 } }
local ANYONE = { crit = true, haste = true, hit = true }
local FILL_BAND = 20 -- (nothing more than this many levels under the best you can use)

-- Your class's specs, in the game's order: { { name, tags }, ... }.
function B.Specs()
    local _, class = UnitClass("player")
    return ns.SpecFill and ns.SpecFill[class] or {}
end

-- Buff types, most wanted first: the fill order given (a spec's), or your
-- class's (Data.lua's ClassFill); then the rest of the types the class uses.
local function ClassRank(order)
    local _, class = UnitClass("player")
    local rank, n = {}, 0
    for _, t in ipairs(order or (ns.ClassFill and ns.ClassFill[class]) or {}) do
        if not rank[t] then n = n + 1 rank[t] = n end
    end
    local core = n -- (ranks up to here are the class's own fill order)
    for _, t in ipairs(ns.ClassTags[class] or {}) do
        if not rank[t] then n = n + 1 rank[t] = n end
    end
    return rank, core
end

-- The best things for you at this level, as a set's items: for each main
-- type, the highest rank you can use of the kinds wanted most, then your
-- best healing potion and, for a class with mana, your best mana potion.
-- A warrior gets no spell power; a mage gets no strength.
--   spec   one of B.Specs(): a raid set for it (a flask, every offensive
--          elixir kind it wants, a few defensive ones, one each of the rest)
--   nil    the everyday set for your class: the same, a little less (no
--          flask, two offensive elixirs, one defensive)
function B.FillItems(level, spec)
    level = math.max(1, level or 1)
    local rank, core = ClassRank(spec and spec.tags)
    local plan = spec and FILL or FILL_LIGHT
    local exclude, best = B.DefaultExcludes(), B.BestLevels(level)
    local function Score(e) -- the most wanted of its buff types (lower: more wanted), and which
        local r, tag
        for _, t in ipairs(e.tags) do
            local x = rank[t]
            if x and (not r or x < r) then r, tag = x, t end
        end
        return r, tag
    end
    local noFill = ns.NoFill or {}
    local function Usable(e, section)
        if not (e.section == section and e.isItem and e.lv <= level and B.ForClass(e)) then return false end
        if noFill[e.id] or e.bg or e.grp == "zanza" then return false end
        -- (the Natural flasks only work in and around Hyjal: for a set of their own)
        for _, t in ipairs(e.tags) do if t == "hyjal" then return false end end
        return true
    end
    -- With Auctionator: of a type's candidates, the ones it has a price for
    -- (something it has never seen for sale is likely not for sale).
    local prices = B.HasPrices()
    local function Priced(list)
        if not prices then return list end
        local out = {}
        for _, x in ipairs(list) do if B.Price(x.e or x) then out[#out + 1] = x end end
        return #out > 0 and out or list
    end
    local items = {}
    for _, f in ipairs(plan) do
        local section, want = f[1], f[2]
        local list, top = {}, 0
        for _, e in ipairs(B.list) do
            if Usable(e, section) and B.TagsPass(e, exclude) and e.lv == best[B.SubKindKey(e)] then
                local r, tag = Score(e)
                if r then
                    -- Buff types on it that are no use: to the class, or for
                    -- a spec's set, to the spec (crit, haste and hit suit anyone).
                    local waste = 0
                    for _, t in ipairs(e.tags) do
                        local x = rank[t]
                        if not x or (spec and x > core and not ANYONE[t]) then waste = waste + 1 end
                    end
                    list[#list + 1] = { e = e, r = r, tag = tag, waste = waste }
                end
            end
        end
        if f.core then
            -- (when the class's own kinds have nothing at this level, the rest stand in, one of them)
            local own = {}
            for _, x in ipairs(list) do if x.r <= core and x.waste == 0 then own[#own + 1] = x end end
            if #own > 0 then list = own else want = 1 end
        end
        list = Priced(list)
        for _, x in ipairs(list) do if x.e.lv > top then top = x.e.lv end end
        table.sort(list, function(a, b)
            if a.r ~= b.r then return a.r < b.r end
            if a.waste ~= b.waste then return a.waste < b.waste end
            if a.e.lv ~= b.e.lv then return a.e.lv > b.e.lv end
            return (a.e.n or "") < (b.e.n or "")
        end)
        local got, tags, grps, kinds = 0, {}, {}, {}
        for pass = 1, 2 do -- (first different kinds; then anything, if that left it short)
            for _, x in ipairs(list) do
                local e = x.e
                local grp = e.grp or e.wgrp
                local kind = B.SubKindKey(e) -- (two of a kind give the same buff: the firewaters)
                if got < want and not x.taken and e.lv >= top - FILL_BAND and not kinds[kind]
                    and not (grp and grps[grp]) and (pass == 2 or not tags[x.tag]) then
                    x.taken = true
                    items[#items + 1] = e.key
                    got = got + 1
                    tags[x.tag] = true
                    kinds[kind] = true
                    if grp then grps[grp] = true end
                end
            end
        end
    end
    -- Potions: the highest-level one that restores health, and mana.
    for _, tag in ipairs({ "restore_hp", "restore_mana" }) do
        if tag == "restore_hp" or rank[tag] then
            local pick, list = nil, {}
            for _, e in ipairs(B.list) do
                if Usable(e, "combat") and e.kind == "restore" and #e.tags == 1 and e.tags[1] == tag then list[#list + 1] = e end
            end
            for _, e in ipairs(Priced(list)) do
                if not pick or e.lv > pick.lv or (e.lv == pick.lv and (e.n or "") < (pick.n or "")) then pick = e end
            end
            if pick then items[#items + 1] = pick.key end
        end
    end
    return items
end

-- Types a set should usually have one of: a set with none gets a "!" in the
-- sets page, unless you've said it doesn't need one (set.noNeed[section]).
B.WARN_SECTIONS = { "flask", "off", "def", "weapon", "food" }

-- Whether there's anything of a section your class can use by this level.
local function AnyUsable(section, level)
    for _, e in ipairs(B.list) do
        if e.section == section and e.lv <= level and B.ForClass(e) then return true end
    end
    return false
end

-- The types a set is missing: { section, ... } in panel order.
function B.Gaps(set, level)
    local gaps = {}
    if not set then return gaps end
    local has = {}
    for _, k in ipairs(set.items) do
        local e = B.catalog[k]
        if e then has[e.section] = true end
    end
    for _, sec in ipairs(B.WARN_SECTIONS) do
        if not has[sec] and not (set.noNeed and set.noNeed[sec]) and AnyUsable(sec, level) then
            gaps[#gaps + 1] = sec
        end
    end
    return gaps
end

function B.DeleteSet(cdb, set)
    for i, s in ipairs(cdb.sets) do
        if s == set then table.remove(cdb.sets, i) break end
    end
    for k, v in pairs(cdb.auto) do if v == set.id then cdb.auto[k] = nil end end
    for k, v in pairs(cdb.raidSets) do if v == set.id then cdb.raidSets[k] = nil end end
    if cdb.active == set.id then cdb.active = cdb.sets[1] and cdb.sets[1].id end
end

-- How many to bring to a raid: what you set, else enough for about three
-- hours of a buff, or five of anything used in a fight (or only counted).
function B.Bring(set, e)
    local n = set.bring[e.key]
    if n then return n end
    if e.gear then return 1 end -- (not used up)
    if not e.tracked then return 5 end
    if e.dur and e.dur > 0 then return math.max(1, math.min(20, math.ceil(10800 / e.dur))) end
    return 1
end

-- A set's entries, in section order then the order you added them.
function B.Entries(set)
    local out = {}
    for i, k in ipairs(set and set.items or {}) do
        local e = B.catalog[k]
        if e and B.ForClass(e) then out[#out + 1] = { e = e, i = i } end
    end
    table.sort(out, function(a, b)
        local sa, sb = B.SECTION_ORDER[a.e.section], B.SECTION_ORDER[b.e.section]
        if sa ~= sb then return sa < sb end
        return a.i < b.i
    end)
    for i, x in ipairs(out) do out[i] = x.e end
    return out
end

---------------------------------------------------------------------------
-- Which set, where you are
---------------------------------------------------------------------------

-- Raids for the per-raid list: instance ID (from GetInstanceInfo) and the
-- English name, shown until the client can name the zone itself.
-- Forever's raids. Per-raid overrides are saved by key. id: the instance ID
-- (GetInstanceInfo's 8th value); Onyxia's is Classic's, the other two aren't
-- known yet. A raid with no id is matched once by the instance's name (an
-- English client), then by the ID it learned (cdb.raidIDs).
B.RAIDS = {
    { key = "ony",    id = 249, name = "Onyxia's Lair" },
    { key = "barrow", name = "The Barrow Deeps" },
    { key = "hyjal",  name = "Mount Hyjal" },
}

local function Plain(name)
    return (tostring(name or ""):lower():gsub("^the ", ""):gsub("[^%w]", ""))
end

-- The raid you're in, by its instance ID (or name, the first time): its key, or nil.
function B.RaidKey(cdb, instanceID, instanceName)
    cdb.raidIDs = cdb.raidIDs or {}
    for _, r in ipairs(B.RAIDS) do
        if instanceID and (r.id == instanceID or cdb.raidIDs[r.key] == instanceID) then return r.key end
    end
    local want = Plain(instanceName)
    if want == "" then return nil end
    for _, r in ipairs(B.RAIDS) do
        local p = Plain(r.name)
        if not r.id and (want == p or want:find(p, 1, true) or p:find(want, 1, true)) then
            if instanceID then cdb.raidIDs[r.key] = instanceID end
            return r.key
        end
    end
end

B.SITUATIONS = {
    { key = "raid",    name = "Raids" },
    { key = "dungeon", name = "Dungeons" },
    { key = "bg",      name = "Battlegrounds" },
    { key = "pvp",     name = "PvP flagged" },
    { key = "world",   name = "Everywhere else" },
}

-- The situation you're in, and the raid's instance ID when in one.
function B.Situation()
    local inInstance, kind = IsInInstance()
    if inInstance then
        if kind == "raid" then
            local name, _, _, _, _, _, _, id = GetInstanceInfo()
            return "raid", id, name
        end
        if kind == "party" then return "dungeon" end
        if kind == "pvp" or kind == "arena" then return "bg" end
    end
    if UnitIsPVP and UnitIsPVP("player") then return "pvp" end
    return "world"
end

-- The set the rules pick here, or nil to leave it as it is.
function B.AutoSet(cdb)
    local sit, instance, name = B.Situation()
    if sit == "raid" then
        local key = B.RaidKey(cdb, instance, name)
        if key and cdb.raidSets[key] then return cdb.raidSets[key], sit end
    end
    return cdb.auto[sit], sit
end

---------------------------------------------------------------------------
-- Filters for the sets page
---------------------------------------------------------------------------

function B.ClassTagSet()
    local _, class = UnitClass("player")
    local on = {}
    for _, t in ipairs(ns.ClassTags[class] or {}) do on[t] = true end
    return on
end

-- Tags left out by default: everything your class's starting filter doesn't include.
function B.DefaultExcludes()
    local on, ex = B.ClassTagSet(), {}
    for _, g in ipairs(ns.TagGroups) do
        for _, t in ipairs(g.tags) do if not on[t] then ex[t] = true end end
    end
    return ex
end

-- "Best only": for each kind of item (same section, same use, same buff
-- types), the highest level at or under the cap. A lower one is outgrown.
function B.BestLevels(cap)
    local best = {}
    for _, e in ipairs(B.list) do
        if e.isItem and e.lv <= cap then
            local k = B.SubKindKey(e)
            if not best[k] or e.lv > best[k] then best[k] = e.lv end -- (k: the item's own kind)
        end
    end
    return best
end

-- One kind of item: same type, use, one-at-a-time group and buff types.
-- Filling a set goes by these (the best of each kind).
function B.SubKindKey(e)
    if not e.subKindKey then
        local t = {}
        for i, x in ipairs(e.tags) do t[i] = x end
        table.sort(t)
        e.subKindKey = e.section .. "|" .. (e.kind or "") .. "|" .. (e.wgrp or e.grp or e.sub or "") .. "|" .. table.concat(t, ",")
    end
    return e.subKindKey
end

-- Weapon buffs of different kinds that share a row in the sets page: the
-- wizard oils (Brilliant adds crit), the elemental oils (frost and shadow),
-- the warlock stones (fire and spell), and the mage's imbue scrolls by the
-- weapon they go on (staff, dagger, sword). Keyed by weapon buff group.
local WEAPON_FAMILY = { wizard = "wizard", frostoil = "elemental", shadowoil = "elemental",
    firestone = "warlockstone", spellstone = "warlockstone",
    imbueflame = "staffimbue", imbuefrost = "staffimbue", baleflame = "staffimbue", balefrost = "staffimbue",
    striking = "staffimbue", accuracy = "staffimbue", quickening = "staffimbue", precision = "staffimbue",
    chillknife = "daggerimbue", iceknife = "daggerimbue", manablade = "daggerimbue",
    spark = "swordimbue" }

-- Kinds that sit under another kind's row: Mighty Rage Potion (rage and
-- strength) under Rage Potions.
local ROW_OF = { ["combat|restore||rage,str"] = "combat|restore||rage" }

-- The row an item sits under in the sets page: its kind, or its family.
-- Besides the weapon buffs above, the protection potions share one row
-- (fire, frost, nature, shadow, holy, arcane; Magic Resistance stays apart),
-- and flasks are two rows: Hyjal's (the Natural flasks) and Classic.
function B.KindKey(e)
    if not e.kindKey then
        local fam = e.wgrp and WEAPON_FAMILY[e.wgrp]
        if fam then
            e.kindKey = e.section .. "|buff|" .. fam .. "|*"
        elseif e.section == "combat" and #e.tags == 1 and e.tags[1]:find("^absorb_") then
            e.kindKey = "combat|combat|protection|*"
        elseif e.section == "flask" then
            local hyjal = false
            for _, t in ipairs(e.tags) do if t == "hyjal" then hyjal = true end end
            e.kindKey = hyjal and "flask|buff|flask|*hyjal" or "flask|buff|flask|*classic"
        else
            local sub = B.SubKindKey(e)
            e.kindKey = ROW_OF[sub] or sub
        end
    end
    return e.kindKey
end

-- What the sets page calls each kind of item (B.KindKey's keys): the row
-- its items sit under. A kind not named here gets its buff types and type.
local KIND_NAMES = {
    ["def|buff||hp"] = "Fortitude Elixirs",
    ["def|buff||armor"] = "Defense Elixirs",
    ["def|buff||hp5"] = "Troll's Blood Elixirs",
    ["def|buff||armor,hp"] = "Phalanx Elixirs",
    ["def|buff||hp5,mp5"] = "Wicked Regeneration Elixirs",
    ["def|buff||resist"] = "Gift of Arthas",
    ["off|buff||agi"] = "Agility Elixirs",
    ["off|buff||ap"] = "Attack Power Elixirs",
    ["off|buff||crit,spi"] = "Crit & Spirit Elixirs",
    ["off|buff||healing"] = "Cleric's Elixirs",
    ["off|buff||int"] = "Intellect Elixirs",
    ["def|buff||mp5"] = "Mageblood Elixirs",
    ["off|buff||spell"] = "Arcane Elixirs",
    ["off|buff||spi"] = "Spirit Elixirs",
    ["off|buff||str"] = "Strength Elixirs",
    ["off|buff||sta,str"] = "Brute Force Elixirs",
    ["off|buff||agi,crit"] = "Mongoose Elixirs",
    ["off|buff||agi,int"] = "Cunning Elixirs",
    ["off|buff||agi,str"] = "Ferocity Elixirs",
    ["off|buff||crit,int"] = "Owl Elixirs",
    ["off|buff||crit,str"] = "Grizzly Elixirs",
    ["off|buff||int,spi"] = "Sages Elixirs",
    ["off|buff||fire"] = "Fire Power Elixirs",
    ["off|buff||frost"] = "Frost Power Elixirs",
    ["off|buff||holy"] = "Holy Power Elixirs",
    ["off|buff||nature"] = "Nature Power Elixirs",
    ["off|buff||shadow"] = "Shadow Power Elixirs",
    ["flask|buff|flask|*hyjal"] = "Hyjal Flasks",
    ["flask|buff|flask|*classic"] = "Classic Flasks",
    ["weapon|buff|blunt|ap"] = "Weightstones",
    ["weapon|buff|sharp|ap"] = "Sharpening Stones",
    ["weapon|buff|mana|healing,mp5"] = "Mana Oils",
    ["weapon|buff|wizard|*"] = "Wizard Oils",
    ["weapon|buff|warlockstone|*"] = "Warlock Stones",
    ["weapon|buff|blessed|slaying,spell"] = "Blessed Wizard Oils",
    ["weapon|buff|consecrated|ap,slaying"] = "Consecrated Sharpening Stones",
    ["weapon|buff|sharp|crit"] = "Elemental Sharpening Stones",
    ["weapon|buff|elemental|*"] = "Elemental Oils",
    ["combat|restore||restore_hp"] = "Healing Potions",
    ["combat|restore||restore_mana"] = "Mana Potions",
    ["combat|restore||restore_hp,restore_mana"] = "Rejuvenation Potions",
    ["combat|restore||rage"] = "Rage Potions",
    ["combat|combat||ap"] = "Frenzy Potions",
    ["combat|combat||spell"] = "Spellblasting Potions",
    ["combat|combat||healing"] = "Mender's Potions",
    ["combat|combat||str"] = "Strength Potions",
    ["combat|combat||damage"] = "Grenade Potions",
    ["combat|combat||armor"] = "Stoneshield Potions",
    ["combat|combat||defensive"] = "Invulnerability Potions",
    ["combat|combat||cleanse"] = "Cleansing Potions",
    ["combat|combat||cleanse,defensive"] = "Free Action Potions",
    ["combat|combat||resist"] = "Magic Resistance Potions",
    ["combat|combat||slaying"] = "Slaying Potions",
    ["combat|combat||movement"] = "Movespeed Potions",
    ["combat|combat||stealth_detect"] = "Invisibility Potions",
    ["combat|combat|protection|*"] = "Elemental Protection Potions",
    ["food|buff|wellfed|sta"] = "Stamina Food",
    ["food|buff|wellfed|spi,sta"] = "Stamina & Spirit Food",
    ["food|buff|wellfed|str"] = "Strength Food",
    ["food|buff|wellfed|agi"] = "Agility Food",
    ["food|buff|wellfed|ap"] = "Attack Power Food",
    ["food|buff|wellfed|crit"] = "Crit Food",
    ["food|buff|wellfed|int"] = "Intellect Food",
    ["food|buff|wellfed|spell"] = "Spell Damage Food",
    ["food|buff|wellfed|spi"] = "Spirit Smoothies",
    ["food|buff|wellfed|healing"] = "Healing Teas",
    ["food|buff|wellfed|movement"] = "Movespeed Food",
    ["food|buff|wellfed|fishing"] = "Fishing Food",
    ["food|buff|wellfed|agi,sta"] = "Agility & Stamina Food",
    ["food|buff|wellfed|armor"] = "Armor Food",
    ["food|buff|wellfed|herbalism"] = "Herbalism Food",
    ["other|buff||stealth_detect"] = "Detection Draughts",
    ["stat|buff||str"] = "Strength Buffs",
    ["stat|buff||agi"] = "Agility Buffs",
    ["stat|buff||int"] = "Intellect Buffs",
    ["stat|buff||spi"] = "Spirit Buffs",
    ["stat|buff||sta"] = "Stamina Buffs",
    ["stat|buff|zanza|spi,sta"] = "Spirit of Zanza",
    ["stat|buff|zanza|defensive"] = "Sheen of Zanza",
    ["stat|buff|zanza|movement"] = "Swiftness of Zanza",
    ["other|utility||stealth_detect"] = "Winterspring Shrouding Potions",
    -- Mage scrolls (Scrolls.lua)
    ["other|buff|familiar|int"] = "Familiars",
    ["other|buff||comprehension"] = "Scrolls of Comprehension",
    ["other|buff|staffimbue|*"] = "Staff Imbues",
    ["other|buff|daggerimbue|*"] = "Dagger Imbues",
    ["other|buff|swordimbue|*"] = "Sword Imbues",
    ["other|restore||restore_mana"] = "Minor Evocation",
    ["other|combat||damage"] = "Cryoblast Scrolls",
    ["other|combat|beast|slaying"] = "Confuse Beast",
    ["other|combat|elemental|slaying"] = "Rebuke Elemental",
    ["other|combat|unlock|"] = "Khadgar's Unlocking",
    -- Gear (Data.lua's Gear)
    ["other|buff|headmaster|int"] = "Headmaster's Charge",
}
local KIND_NOUN = { flask = "Flasks", off = "Elixirs", def = "Elixirs", stat = "Buffs", weapon = "Weapon Buffs",
    combat = "Potions", food = "Food", other = "Draughts" }

function B.KindName(e)
    local name = KIND_NAMES[B.KindKey(e)]
    if name then return name end
    local t = {}
    for _, x in ipairs(e.tags) do t[#t + 1] = ns.TagNames and ns.TagNames[x] or x end
    return (#t > 0 and table.concat(t, " & ") .. " " or "") .. (KIND_NOUN[e.section] or "")
end

-- Whether an item passes the filter's buff types (any of its tags still in).
function B.TagsPass(e, exclude)
    if #e.tags == 0 then return true end
    for _, t in ipairs(e.tags) do
        if not exclude[t] then return true end
    end
    return false
end
