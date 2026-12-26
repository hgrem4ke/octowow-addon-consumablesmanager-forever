-- Consumables Manager: OctoWoW (Turtle server) items missing from the Forever lists.
-- Item IDs and effects come from Consumes Manager 2.2.0 by Horyoshi (the OctoWoW
-- 1.12 addon). Required levels are approximate. No buff spell IDs are written
-- here: Core asks the client for each item's Use: spell (NOT confirmed in game).

local _, ns = ...
ns.Octo = {}

local OFF = { str = 1, agi = 1, ap = 1, crit = 1, spell = 1, healing = 1, int = 1, haste = 1, shadow = 1, fire = 1, frost = 1, nature = 1 }
local DEF = { sta = 1, armor = 1, resist = 1, defensive = 1, hp = 1 }

local function A(id, name, cat, kind, lv, dur, tags, o)
  local t = {}
  for tag in tags:gmatch("%S+") do t[#t + 1] = tag end
  local side = "util"
  for _, x in ipairs(t) do if OFF[x] then side = "off" break end end
  if side == "util" then
    for _, x in ipairs(t) do if DEF[x] then side = "def" break end end
  end
  local e = { n = name, cat = cat, kind = kind, side = side, lv = lv, dur = dur, t = t, octo = true }
  if o then for k, v in pairs(o) do e[k] = v end end
  ns.Octo[id] = e
end

-- Elixirs
A(22193, "Bloodkelp Elixir of Resistance", "elixir", "buff", 45, 1800, "resist")
A(50237, "Elixir of Greater Nature Power", "elixir", "buff", 45, 3600, "nature spell")
A(55048, "Elixir of Greater Arcane Power", "elixir", "buff", 45, 3600, "spell")
A(61224, "Dreamshard Elixir", "elixir", "buff", 45, 3600, "spell crit")

-- Concoctions (Turtle 1.18: two long buffs in one item). IDs from the Turtle database.
A(47410, "Concoction of the Emerald Mongoose", "elixir", "buff", 50, 3600, "agi crit spell", { buff = 36928 })
A(47412, "Concoction of the Arcane Giant", "elixir", "buff", 50, 3600, "str spell")
A(47414, "Concoction of the Dreamwater", "elixir", "buff", 50, 1200, "spell ap")

-- More from the OctoWoW database (octowow.st/db), with the buff spell it lists
A(55046, "Elixir of Greater Frost Power", "elixir", "buff", 45, 3600, "frost spell", { buff = 56544 })
A(22192, "Bloodkelp Elixir of Dodging", "elixir", "buff", 45, 1800, "armor", { buff = 27653 })
A(18294, "Elixir of Greater Water Breathing", "elixir", "buff", 35, 3600, "movement", { buff = 22807 })
A(5996,  "Elixir of Water Breathing", "elixir", "buff", 8, 1800, "movement", { buff = 7178 })
A(8827,  "Elixir of Water Walking", "elixir", "buff", 24, 1800, "movement", { buff = 11319 })
A(56113, "Elixir of Rapid Growth", "potion", "combat", 35, 120, "str", { buff = 46102 })
A(8529,  "Noggenfogger Elixir", "potion", "combat", 35, 0, "movement")
A(41961, "Fluidity Potion", "potion", "combat", 26, 300, "movement", { buff = 49370 })
A(65310, "Warsong Swiftness Potion", "potion", "combat", 5, 15, "movement", { buff = 65320 })
A(65311, "Warsong Free Action Potion", "potion", "combat", 20, 30, "defensive", { buff = 65321 })
A(65312, "Warsong Limited Invulnerability Potion", "potion", "combat", 45, 6, "defensive", { buff = 65322 })

-- Healthstones (the talented versions count with the plain one)
for _, s in ipairs({ { 5512, "Minor Healthstone", 1, 19004, 19005 }, { 5511, "Lesser Healthstone", 12, 19006, 19007 },
  { 5509, "Healthstone", 24, 19008, 19009 }, { 5510, "Greater Healthstone", 36, 19010, 19011 },
  { 9421, "Major Healthstone", 48, 19012, 19013 } }) do
  A(s[1], s[2], "potion", "restore", s[3], 0, "restore_hp")
  A(s[4], s[2], "potion", "restore", s[3], 0, "restore_hp", { same = s[1] })
  A(s[5], s[2], "potion", "restore", s[3], 0, "restore_hp", { same = s[1] })
end

-- Potions
A(61423, "Dreamtonic", "potion", "buff", 45, 1200, "spell")
A(61181, "Potion of Quickness", "potion", "combat", 45, 30, "haste")
A(61225, "Lucidity Potion", "potion", "combat", 45, 30, "defensive")
A(61675, "Nordanaar Herbal Tea", "potion", "restore", 45, 0, "restore_hp restore_mana")
A(7676,  "Thistle Tea", "potion", "restore", 25, 0, "rage", { class = "ROGUE" })
A(20520, "Dark Rune", "potion", "restore", 45, 0, "restore_mana")
A(12662, "Demonic Rune", "potion", "restore", 45, 0, "restore_mana")
A(14530, "Heavy Runecloth Bandage", "potion", "restore", 45, 0, "restore_hp")

-- Explosives and thrown items (count only)
A(4390,  "Iron Grenade", "potion", "combat", 30, 0, "damage")
A(15993, "Thorium Grenade", "potion", "combat", 45, 0, "damage")
A(18641, "Dense Dynamite", "potion", "combat", 45, 0, "damage")
A(10646, "Goblin Sapper Charge", "potion", "combat", 40, 0, "damage")
A(13180, "Stratholme Holy Water", "potion", "combat", 45, 0, "damage slaying")
A(12645, "Thorium Shield Spike", "potion", "combat", 40, 0, "damage")

-- Jujus and protection scroll
A(12451, "Juju Power", "elixir", "buff", 55, 1800, "str")
A(12460, "Juju Might", "elixir", "buff", 55, 1800, "ap")
A(12455, "Juju Ember", "elixir", "buff", 55, 1800, "resist absorb_fire")
A(12457, "Juju Chill", "elixir", "buff", 55, 600, "resist absorb_frost")
A(12450, "Juju Flurry", "potion", "combat", 55, 20, "haste")
A(10305, "Scroll of Protection IV", "elixir", "buff", 45, 1800, "armor")

-- Food (Well Fed)
local FOOD = { grp = "wellfed" }
A(51711, "Sweet Mountain Berry (Agility)", "food", "buff", 45, 3600, "agi", FOOD)
A(51714, "Sweet Mountain Berry (Stamina)", "food", "buff", 45, 3600, "sta", FOOD)
A(51717, "Hardened Mushroom", "food", "buff", 45, 900, "sta", FOOD)
A(51720, "Power Mushroom", "food", "buff", 45, 900, "str", FOOD)
A(60976, "Danonzo's Tel'Abim Surprise", "food", "buff", 55, 900, "ap", FOOD)
A(60977, "Danonzo's Tel'Abim Delight", "food", "buff", 55, 900, "spell", FOOD)
A(60978, "Danonzo's Tel'Abim Medley", "food", "buff", 55, 900, "haste", FOOD)
A(84040, "Le Fishe Au Chocolat", "food", "buff", 55, 900, "armor", FOOD)
A(84041, "Gilneas Hot Stew", "food", "buff", 45, 900, "spell", FOOD)
A(18045, "Tender Wolf Steak", "food", "buff", 40, 900, "sta spi", FOOD)
A(53015, "Gurubashi Gumbo", "food", "buff", 55, 900, "sta", FOOD)
A(83309, "Empowering Herbal Salad", "food", "buff", 45, 900, "healing", FOOD)

-- Alcohol (stacks with food)
A(18269, "Gordok Green Grog", "drink", "buff", 55, 900, "sta")
A(18284, "Kreeg's Stout Beatdown", "drink", "buff", 55, 900, "spi")
A(61174, "Medivh's Merlot", "drink", "buff", 55, 900, "sta")
A(61175, "Medivh's Merlot Blue", "drink", "buff", 55, 900, "int")

-- Rogue poisons: found on the weapon by their icon.
local function P(id, name, lv, wgrp) A(id, name, "weapon", "buff", lv, 1800, "ap", { wgrp = wgrp, class = "ROGUE" }) end
P(8928,  "Instant Poison VI", 60, "poison_instant")
P(20844, "Deadly Poison V", 60, "poison_deadly")
P(10922, "Wound Poison IV", 56, "poison_wound")
P(9186,  "Mind-numbing Poison III", 52, "poison_mind")
P(3776,  "Crippling Poison II", 50, "poison_crippling")
P(47409, "Corrosive Poison II", 55, "poison_corrosive")
P(54010, "Dissolvent Poison II", 55, "poison_dissolvent")
P(65032, "Agitating Poison", 40, "poison_agitating")
