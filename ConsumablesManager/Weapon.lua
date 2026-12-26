-- Consumables Manager: weapon buffs (sharpening stones, weightstones, oils) and the
-- warlock's Firestone and Spellstone.
-- Source: Wowhead Forever item tooltips (nether.wowhead.com/forever/tooltip/item/<id>),
-- pulled 2026-11-07. Warlock stone levels are the Create spells' levels from
-- the Talents Forever export (wow-forever-spell-ids.md).
--
-- Fields as in Data.lua, plus
--   wgrp      kind of weapon buff: any rank of the same kind on your weapon
--             counts as up ("sharp", "blunt", "wizard", "mana", "shadowoil",
--             "frostoil", "firestone", "spellstone")
--   enchant   the temporary enchant it puts on the weapon. Classic IDs, NOT yet
--             confirmed in Forever; the enchant's icon matching the item's
--             icon is checked too.
--   class     only shown to this class
--   create    the spell that makes it (warlock stones), to cast when you have none
-- Warlock stones also show as a buff on you (buff = the item's imbue spell),
-- which is checked first. Their duration isn't on the tooltip (dur = 0).

local _, ns = ...

local W = {}
ns.WeaponBuffs = W

local function S(id, n, lv, dur, wgrp, enchant, tags, o)
  local t = {}
  for tag in tags:gmatch("%S+") do t[#t + 1] = tag end
  local e = { n = n, cat = "weapon", kind = "buff", side = "off", lv = lv, dur = dur, wgrp = wgrp,
              enchant = enchant, t = t }
  if o then for k, v in pairs(o) do e[k] = v end end
  W[id] = e
end

-- Sharpening stones (blades)
S(2862,  "Rough Sharpening Stone",       1, 1800, "sharp", 40,   "ap")
S(2863,  "Coarse Sharpening Stone",      5, 1800, "sharp", 13,   "ap")
S(2871,  "Heavy Sharpening Stone",      15, 1800, "sharp", 14,   "ap")
S(7964,  "Solid Sharpening Stone",      25, 1800, "sharp", 483,  "ap")
S(12404, "Dense Sharpening Stone",      35, 1800, "sharp", 1643, "ap")
S(18262, "Elemental Sharpening Stone",  50, 1800, "sharp", 2506, "crit")
S(23122, "Consecrated Sharpening Stone", 50, 3600, "consecrated", 2684, "ap slaying")

-- Weightstones (blunt weapons)
S(3239,  "Rough Weightstone",   1, 1800, "blunt", 19,   "ap")
S(3240,  "Coarse Weightstone",  5, 1800, "blunt", 20,   "ap")
S(3241,  "Heavy Weightstone",  15, 1800, "blunt", 21,   "ap")
S(7965,  "Solid Weightstone",  25, 1800, "blunt", 484,  "ap")
S(12643, "Dense Weightstone",  35, 1800, "blunt", 1703, "ap")

-- Wizard oils
S(20744, "Minor Wizard Oil",       5, 1800, "wizard", 2623, "spell healing")
S(20746, "Lesser Wizard Oil",     30, 1800, "wizard", 2626, "spell healing")
S(20750, "Wizard Oil",            40, 1800, "wizard", 2627, "spell healing")
S(20749, "Brilliant Wizard Oil",  45, 1800, "wizard", 2628, "spell healing crit")
S(23123, "Blessed Wizard Oil",    50, 3600, "blessed", 2685, "spell slaying")

-- Mana oils
S(20745, "Minor Mana Oil",      20, 1800, "mana", 2624, "mp5 healing")
S(20747, "Lesser Mana Oil",     40, 1800, "mana", 2625, "mp5 healing")
S(20748, "Brilliant Mana Oil",  45, 1800, "mana", 2629, "mp5 healing")

-- Proc oils (melee)
S(3824, "Shadow Oil", 24, 1800, "shadowoil", 25, "ap")
S(3829, "Frost Oil",  30, 1800, "frostoil",  26, "ap")

-- Warlock stones: an imbue that stacks with an oil in Forever.
local LOCK = "WARLOCK"
S(1254,  "Lesser Firestone",  28, 0, "firestone", nil, "fire crit", { class = LOCK, buff = 758,     create = 6366 })
S(13699, "Firestone",         36, 0, "firestone", nil, "fire crit", { class = LOCK, buff = 17945,   create = 17951 })
S(13700, "Greater Firestone", 46, 0, "firestone", nil, "fire crit", { class = LOCK, buff = 17947,   create = 17952 })
S(13701, "Major Firestone",   56, 0, "firestone", nil, "fire crit", { class = LOCK, buff = 17949,   create = 17953 })
S(5522,  "Spellstone",         36, 0, "spellstone", nil, "shadow haste", { class = LOCK, buff = 1237152, create = 2362 })
S(13602, "Greater Spellstone", 48, 0, "spellstone", nil, "shadow haste", { class = LOCK, buff = 1237156, create = 17727 })
S(13603, "Major Spellstone",   60, 0, "spellstone", nil, "shadow haste", { class = LOCK, buff = 1237159, create = 17728 })
