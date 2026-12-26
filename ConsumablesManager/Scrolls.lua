-- Consumables Manager: mage scrolls (Comprehension, Forever's mage-only skill).
-- Source: Wowhead Forever item tooltips (nether.wowhead.com/forever/tooltip/item/<id>)
-- and the Use: spells' pages (www.wowhead.com/forever/spell=<id>), pulled 2026-12-01.
-- 25 items, all in the Other type, mage only (class = "MAGE").
-- Left out: Scroll of the Saber, of the Blade and of Wit (each turns one
-- weapon into another, once: nothing to keep up or restock), and Scroll of
-- Imbue Spellbreak (277503), which Wowhead has with Imbue Lesser Flame's spell
-- and text for now (a placeholder).
--
-- Fields as in Data.lua and Weapon.lua, plus
--   cat "scroll"  files it under Other, whatever its kind (Core's SectionOf)
--   sub           tells apart kinds that share a kind and buff types (Confuse
--                 Beast, Rebuke Elemental), so "Best only" keeps both
--
-- Imbues: "Target must be own item", so they're used on a weapon like an oil
-- (click: main hand, right-click: off hand). Each wgrp is one kind (its ranks
-- count for each other); enchant is the value of the spell's effect (#360 on
-- Wowhead, not named there), NOT yet confirmed as the enchant ID that
-- C_Item.GetWeaponEnchantInfo reports. buff is the imbue spell: it isn't an
-- aura, but a cast of it counts as used while the game hides your buffs.
-- Familiars: the Use: spell summons the familiar and puts the Intellect aura
-- (the same spell ID) on you for an hour. One at a time is assumed (grp).
-- The rest are count only, as combat potions: kept under the kit and counted
-- in Shop & Prep.

local _, ns = ...

local MAGE = "MAGE"

ns.Scrolls = {
  -- Familiars (one at a time; Intellect while it's out)
  [275069] = { n = "Scroll of Rat Familiar",  cat = "scroll", kind = "buff", lv = 5,  buff = 1296202, dur = 3600, grp = "familiar", class = MAGE, t = { "int" } },
  [277483] = { n = "Scroll of Frog Familiar", cat = "scroll", kind = "buff", lv = 16, buff = 1302285, dur = 3600, grp = "familiar", class = MAGE, t = { "int" } },
  [277493] = { n = "Scroll of Cat Familiar",  cat = "scroll", kind = "buff", lv = 25, buff = 1302303, dur = 3600, grp = "familiar", class = MAGE, t = { "int" } },

  -- Comprehension +15 for an hour (to read harder scrolls; not in a fight)
  [215257] = { n = "Scroll of Comprehension", cat = "scroll", kind = "buff", lv = 1, buff = 435563, dur = 3600, class = MAGE, t = { "comprehension" } },

  -- Staff imbues
  [274947] = { n = "Scroll of Imbue Lesser Flame",  cat = "scroll", kind = "buff", lv = 5,  buff = 1295720, dur = 3600, wgrp = "imbueflame", enchant = 8700, class = MAGE, t = { "fire" } },  -- Fire up to 4
  [277497] = { n = "Scroll of Imbue Flame",         cat = "scroll", kind = "buff", lv = 25, buff = 1302304, dur = 3600, wgrp = "imbueflame", enchant = 8713, class = MAGE, t = { "fire" } },  -- Fire up to 12
  [277500] = { n = "Scroll of Imbue Greater Flame", cat = "scroll", kind = "buff", lv = 46, buff = 1302311, dur = 3600, wgrp = "imbueflame", enchant = 8716, class = MAGE, t = { "fire" } },  -- Fire up to 20
  [277485] = { n = "Scroll of Imbue Frost",         cat = "scroll", kind = "buff", lv = 16, buff = 1302283, dur = 3600, wgrp = "imbuefrost", enchant = 8709, class = MAGE, t = { "frost" } }, -- Frost up to 8
  [277501] = { n = "Scroll of Imbue Greater Frost", cat = "scroll", kind = "buff", lv = 46, buff = 1302312, dur = 3600, wgrp = "imbuefrost", enchant = 8717, class = MAGE, t = { "frost" } }, -- Frost up to 20
  [277487] = { n = "Scroll of Imbue Baleflame",     cat = "scroll", kind = "buff", lv = 16, buff = 1302219, dur = 3600, wgrp = "baleflame",  enchant = 8706, class = MAGE, t = { "fire" } },  -- targets' Fire resistance -2
  [277496] = { n = "Scroll of Imbue Balefrost",     cat = "scroll", kind = "buff", lv = 25, buff = 1302305, dur = 3600, wgrp = "balefrost",  enchant = 8714, class = MAGE, t = { "frost" } }, -- targets' Frost resistance -3
  [277486] = { n = "Scroll of Imbue Striking",      cat = "scroll", kind = "buff", lv = 16, buff = 1302217, dur = 3600, wgrp = "striking",   enchant = 8708, class = MAGE, t = { "spell" } }, -- Arcane Missile procs
  [277494] = { n = "Scroll of Imbue Accuracy",      cat = "scroll", kind = "buff", lv = 25, buff = 1302306, dur = 3600, wgrp = "accuracy",   enchant = 8711, class = MAGE, t = { "hit" } },   -- spell hit +0.5%
  [277495] = { n = "Scroll of Imbue Quickening",    cat = "scroll", kind = "buff", lv = 25, buff = 1302307, dur = 3600, wgrp = "quickening", enchant = 8712, class = MAGE, t = { "haste" } }, -- wand speed procs
  [277502] = { n = "Scroll of Imbue Precision",     cat = "scroll", kind = "buff", lv = 46, buff = 1302310, dur = 3600, wgrp = "precision",  enchant = 8718, class = MAGE, t = { "crit" } },  -- crit +1%

  -- Dagger imbues
  [275067] = { n = "Scroll of Imbue Chillknife", cat = "scroll", kind = "buff", lv = 5,  buff = 1296225, dur = 3600, wgrp = "chillknife", enchant = 8698, class = MAGE, t = { "frost" } }, -- chills foes
  [277488] = { n = "Scroll of Imbue Iceknife",   cat = "scroll", kind = "buff", lv = 16, buff = 1302284, dur = 3600, wgrp = "iceknife",   enchant = 8710, class = MAGE, t = { "frost" } }, -- freezes foes
  [277498] = { n = "Scroll of Imbue Manablade",  cat = "scroll", kind = "buff", lv = 25, buff = 1302308, dur = 3600, wgrp = "manablade",  enchant = 8715, class = MAGE, t = { "mp5" } },   -- mana on hit

  -- Sword imbue
  [277489] = { n = "Scroll of Imbue Spark", cat = "scroll", kind = "buff", lv = 16, buff = 1302227, dur = 3600, wgrp = "spark", enchant = 8707, class = MAGE, t = { "fire" } }, -- Fire Blast resets when struck

  -- Count only
  [213564] = { n = "Scroll of Minor Evocation",    cat = "scroll", kind = "restore", lv = 1,  buff = 434851,  dur = 0, class = MAGE, t = { "restore_mana" } },        -- 300 mana over 4 sec, 8 min cooldown, not in a fight
  [217495] = { n = "Scroll of Cryoblast",          cat = "scroll", kind = "combat",  lv = 16, dur = 0, class = MAGE, t = { "damage" } },                           -- Frost, 5 yd, 1 min cooldown (Wowhead links no spell)
  [277499] = { n = "Scroll of Greater Cryoblast",  cat = "scroll", kind = "combat",  lv = 46, dur = 0, class = MAGE, t = { "damage" } },
  [277484] = { n = "Scroll of Confuse Beast",      cat = "scroll", kind = "combat",  lv = 16, buff = 1309788, dur = 0, sub = "beast", class = MAGE, t = { "slaying" } },     -- a Beast does 15% less Physical damage to you, 20 sec
  [277491] = { n = "Scroll of Rebuke Elemental",   cat = "scroll", kind = "combat",  lv = 25, buff = 1302301, dur = 0, sub = "elemental", class = MAGE, t = { "slaying" } }, -- an Elemental (level 50 or under) takes 15% more from your spells, 20 sec
  [277492] = { n = "Scroll of Khadgar's Unlocking", cat = "scroll", kind = "combat", lv = 25, buff = 1302297, dur = 0, sub = "unlock", class = MAGE, t = { } },             -- opens a lock up to 125
}
