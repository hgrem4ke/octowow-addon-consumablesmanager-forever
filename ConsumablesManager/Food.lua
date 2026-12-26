-- Consumables Manager: buff food and drink
-- Source: Wowhead Forever (www.wowhead.com/forever/items/consumables/food-and-drinks
-- and nether.wowhead.com/forever/tooltip/item/<id>), pulled 2026-11-07.
-- 317 food and drink items listed; these 121 give a buff. Left out: Watered-down
-- Beer and Raptor Punch (trade one stat for another).
--
-- How Forever food works (from the tooltips):
--   * Almost all buff food is Well Fed for 15 min and also gives +5% XP from kills
--     (the third spell on those items, 1243969, is the XP part).
--   * Many foods share one buff spell: every "+3 Strength" food casts 1248384, so
--     buff detection can map spell -> stat without caring which food was eaten.
--   * Grilled Squid / Hot Smoked Bass give +1% crit (not Agility as in Classic).
--   * Healing-power teas and Spirit smoothies are drinks that also restore mana.
--
-- Entries use the same fields as Data.lua; defaults for food are
-- cat = "food", kind = "buff", dur = 900, grp = "wellfed", xp = true.
-- F(id, name, level, buff spell, tags [, overrides])

local _, ns = ...
ns.Food = {}

local OFF = { str = 1, agi = 1, ap = 1, crit = 1, spell = 1, healing = 1, int = 1 }
local DEF = { sta = 1, armor = 1 }

local function F(id, name, lv, buff, tags, o)
  local t = {}
  for tag in tags:gmatch("%S+") do t[#t + 1] = tag end
  local side = "util"
  for _, x in ipairs(t) do if OFF[x] then side = "off" break end end
  if side == "util" then
    for _, x in ipairs(t) do if DEF[x] then side = "def" break end end
  end
  if side == "util" then
    for _, x in ipairs(t) do if x == "spi" then side = "off" break end end
  end
  local e = { n = name, cat = "food", kind = "buff", side = side, lv = lv, buff = buff,
              dur = 900, grp = "wellfed", xp = true, t = t }
  if o then for k, v in pairs(o) do e[k] = v end end
  if e.grp == false then e.grp = nil end
  ns.Food[id] = e
end

local OLD = { xp = false }                         -- Classic-style food: Well Fed, no XP bonus
local DRINK = { cat = "drink", grp = false, xp = false }  -- Rumsey Rum: not Well Fed, stacks with food

-- Strength
F(2681, "Roasted Boar Meat", 1, 1248380, "str")
F(2888, "Beer Basted Boar Ribs", 1, 1248380, "str")
F(6890, "Smoked Bear Meat", 1, 1248380, "str")
F(724, "Goretusk Liver Pie", 5, 1248384, "str")
F(2687, "Dry Pork Ribs", 5, 1248384, "str")
F(3220, "Blood Sausage", 5, 1248384, "str")
F(3726, "Big Bear Steak", 5, 1248384, "str")
F(2685, "Succulent Pork Ribs", 15, 1248389, "str")
F(5480, "Lean Venison", 15, 1248389, "str")
F(250074, "Bear Brisket", 25, 1248393, "str")
F(274976, "Plain Ol' Paletusk", 25, 1248393, "str")
F(250065, "Savory Stag Sliders", 35, 1248397, "str")
F(20452, "Smoked Desert Dumplings", 45, 1248401, "str")
F(250070, "Bear Bruscitti", 45, 1248401, "str")
F(250071, "Steaming Stag Steak", 45, 1248401, "str")
F(13810, "Blessed Sunfruit", 45, 18124, "str", { dur = 600, grp = false, xp = false })  -- Argent Dawn, not Well Fed

-- Agility
F(2680, "Spiced Wolf Meat", 1, 1248378, "agi")
F(2684, "Coyote Steak", 5, 1248382, "agi")
F(3662, "Crocolisk Steak", 5, 1248382, "agi")
F(1017, "Seasoned Wolf Kabob", 15, 1248387, "agi")
F(3664, "Crocolisk Gumbo", 15, 1248387, "agi")
F(3727, "Hot Lion Chops", 15, 1248387, "agi")
F(12209, "Lean Wolf Steak", 15, 1248387, "agi")
F(3728, "Tasty Lion Steak", 25, 1248391, "agi")
F(13851, "Hot Wolf Ribs", 25, 1248391, "agi")
F(20074, "Heavy Crocolisk Stew", 25, 1248391, "agi")
F(12212, "Jungle Stew", 35, 1248395, "agi")
F(287973, "Tender Wolf Steak", 1, 1248395, "agi")
F(250069, "Flank au Poivre", 45, 1248399, "agi")
F(250072, "Swiftstrike Steak", 45, 1248399, "agi")
F(238638, "Filet o' Flank", 55, 1225771, "agi sta", OLD)  -- +25 Agility, +10 Stamina

-- Stamina
F(3663, "Murloc Fin Soup", 1, 1248377, "sta")
F(5472, "Kaldorei Spider Kabob", 1, 1248377, "sta")
F(5474, "Roasted Kodo Meat", 1, 1248377, "sta")
F(6888, "Herb Baked Egg", 1, 1248377, "sta")
F(263509, "Skywall Souffle", 5, 1248377, "sta")
F(5479, "Crispy Lizard Tail", 5, 1248381, "sta")
F(12213, "Carrion Surprise", 5, 1248381, "sta")
F(250080, "Breakfast Omelette", 5, 1248381, "sta")
F(268912, "Expiring Crab Cake", 5, 1248381, "sta")
F(268913, "Expiring Crocolisk Steak", 5, 1248381, "sta")
F(3665, "Curiously Tasty Omelet", 15, 1248386, "sta")
F(3666, "Gooey Spider Cake", 15, 1248386, "sta")
F(3729, "Soothing Turtle Bisque", 15, 1248386, "sta")
F(12214, "Mystery Stew", 15, 1248386, "sta")
F(6038, "Giant Clam Scorcho", 25, 1248390, "sta")
F(12215, "Heavy Kodo Stew", 25, 1248390, "sta")
F(250078, "Giant Scrambled Eggs", 25, 1248390, "sta")
F(12218, "Monster Omelet", 35, 1248394, "sta")
F(17222, "Spider Sausage", 35, 1248394, "sta")
F(250068, "Savory Turtle Stew", 45, 1248398, "sta")
F(21023, "Dirge's Kickin' Chimaerok Chops", 45, 25660, "sta", OLD)  -- +25 Stamina

-- Intellect
F(2682, "Cooked Crab Claw", 1, 1248379, "int")
F(5477, "Strider Stew", 1, 1248379, "int")
F(12224, "Crispy Bat Wing", 1, 1248379, "int")
F(250079, "Tasty Raptor Bites", 1, 1248379, "int")
F(263512, "Pincer Bites", 5, 1248379, "int")
F(1082, "Redridge Goulash", 5, 1248383, "int")
F(2683, "Crab Cake", 5, 1248383, "int")
F(250077, "Twice-Spiced Raptor Slice", 5, 1248383, "int")
F(12210, "Roast Raptor", 15, 1248388, "int")
F(4457, "Barbecued Buzzard Wing", 25, 1248392, "int")
F(12216, "Spiced Chili Crab", 25, 1248392, "int")
F(250073, "Raging Raptor Ribs", 25, 1248392, "int")
F(18254, "Runn Tum Tuber Surprise", 35, 1248396, "int")
F(250076, "Raptor Rouladen", 35, 1248396, "int")
F(250066, "Soaring Pamplona", 45, 1248400, "int")
F(250067, "Bat Hachee", 45, 1248400, "int")
F(250075, "Prehistoric Pulled Raptor", 45, 1248400, "int")

-- Attack power
F(6290, "Brilliant Smallfish", 1, 1249500, "ap")
F(787, "Slitherskin Mackerel", 1, 1249503, "ap")
F(4592, "Longjaw Mud Snapper", 5, 1249506, "ap")
F(8364, "Mithril Head Trout", 25, 1249509, "ap")
F(13927, "Cooked Glossy Mightfish", 35, 1249512, "ap")
F(13932, "Poached Sunscale Salmon", 35, 1249515, "ap")
F(13934, "Mightfish Steak", 45, 1249515, "ap")

-- Spell damage
F(5095, "Rainbow Fin Albacore", 5, 1249501, "spell")
F(21072, "Smoked Sagefish", 10, 1249504, "spell")
F(21217, "Sagefish Delight", 30, 1249507, "spell")
F(274971, "Briny Seafood Stew", 25, 1249510, "spell")
F(6887, "Spotted Yellowtail", 35, 1249513, "spell")
F(13931, "Nightfin Soup", 35, 1249513, "spell")
F(13933, "Lobster Stew", 45, 1249516, "spell")
F(13935, "Baked Salmon", 45, 1249516, "spell")

-- Crit
F(13929, "Hot Smoked Bass", 35, 1249522, "crit")
F(287974, "Grilled Squid", 1, 1249522, "crit")

-- Armor
F(286152, "Plated Armorfish", 35, 1319311, "armor")

-- Healing power (teas: drinks that also restore mana)
F(249865, "Peace Tea", 1, 1249920, "healing")
F(249866, "Royal Tea", 5, 1249921, "healing")
F(249867, "Root Tea", 15, 1249922, "healing")
F(249868, "Triage Tea", 25, 1249923, "healing")
F(249869, "Sunny Tea", 35, 1249924, "healing")
F(249870, "Sage's Tea", 45, 1249925, "healing")

-- Spirit (smoothies: drinks that also restore mana)
F(249871, "Venomous Smoothie", 1, 1249914, "spi")
F(249872, "Slimy Smoothie", 5, 1249915, "spi")
F(249873, "Mrrggl Smrrthle", 15, 1249916, "spi")
F(249874, "Calcified Smoothie", 25, 1249917, "spi")
F(249875, "Spicy Smoothie", 35, 1249918, "spi")
F(249876, "Wicked Smoothie", 45, 1249919, "spi")

-- Stamina and Spirit (Classic-style and holiday food, no XP bonus)
F(7806, "Lollipop", 1, 5004, "sta spi", OLD)
F(7807, "Candy Bar", 1, 5004, "sta spi", OLD)
F(7808, "Chocolate Square", 1, 5004, "sta spi", OLD)
F(11584, "Cactus Apple Surprise", 1, 5004, "sta spi", OLD)
F(17197, "Gingerbread Cookie", 1, 5004, "sta spi", OLD)
F(17198, "Egg Nog", 1, 21149, "sta spi", OLD)
F(20516, "Bobbing Apple", 1, 24869, "sta spi", OLD)       -- tooltip gives no amount
F(21254, "Winter Veil Cookie", 1, 24869, "sta spi", OLD)  -- tooltip gives no amount
F(5527, "Goblin Deviled Clams", 15, 5006, "sta spi", OLD)
F(16971, "Clamlette Surprise", 40, 10256, "sta spi", OLD)

-- Rumsey Rum: Stamina for 15 min, stacks with Well Fed
F(20709, "Rumsey Rum Light", 1, 25037, "sta", DRINK)
F(287972, "Rumsey Rum Dark", 1, 25722, "sta", { cat = "drink", grp = false, xp = false })
F(21151, "Rumsey Rum Black Label", 1, 25804, "sta", DRINK)

-- Profession and zone food (shown under Utility)
F(6316, "Loch Frenzy Delight", 5, 1249502, "fishing")
F(5476, "Fillet of Frenzy", 5, 1249505, "fishing")
F(4593, "Bristle Whisker Catfish", 15, 1249508, "fishing")
F(4594, "Rockscale Cod", 25, 1249511, "fishing")
F(13930, "Filet of Redgill", 35, 1249514, "fishing")
F(8957, "Spinefin Halibut", 45, 1249514, "fishing")
F(10841, "Goldthorn Tea", 25, 1249906, "herbalism")
F(733, "Westfall Stew", 5, 1248687, "movement", { zone = "Westfall" })
F(267341, "Sweetpaw Jam", 55, 1294006, "movement", { zone = "Hyjal" })
