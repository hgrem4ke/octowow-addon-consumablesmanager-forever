-- Consumables Manager: consumable data (elixirs, flasks, potions)
-- Source: Wowhead Forever (www.wowhead.com/forever/items/consumables/{elixirs,potions,flasks}
-- and nether.wowhead.com/forever/tooltip/item/<id>), pulled 2026-11-07.
-- 175 items. Left out: placeholders, GM/test potions (Potion of Experience,
-- Tradeskill Testing, McWeaksauce), drinks (Stormwind Tawny, Shimmer Stout),
-- quest-only Light of Elune and Draught of Dream Vision, and potions that
-- aren't in the game (the Perishable healing potions, Restored Healing and
-- Restored Mana Potion).
--
-- Fields
--   n     name (English, for debugging only; show GetItemInfo names in the UI)
--   cat   "elixir" | "flask" | "potion"  (Wowhead's category)
--   kind  "buff"    keep-up buff, 10 min or longer: drives reminders
--         "combat"  short or situational, used mid-fight: prep counts only
--         "restore" instant health / mana / rage: prep counts only
--         "utility" no stat or duration of note
--   lv    required level (1 = none)
--   buff  spell the item casts (its Use: link on Wowhead). Expected to be the
--         aura ID for buff detection; NOT yet confirmed in game.
--   dur   duration in seconds (0 = instant or unknown)
--   side  "off" offensive | "def" defensive | "util" utility (buffs and combat
--         items; restores have none). Forever has no battle / guardian elixirs.
--         Rule: a damage, healing or primary-stat tag makes it "off" (so Brute
--         Force is offensive); otherwise a survival tag makes it "def" (Spirit of
--         Zanza, Wicked Regeneration); Spirit alone is "off". The Mageblood
--         elixirs (mana regen) are "def".
--   grp   one-at-a-time group: "flask" or "zanza". nil = stacks with anything.
--   bg    only usable in battlegrounds (the draughts, the Combat potions):
--         the sets page files them under "PvP Battlegrounds", and a filled
--         set never takes them.
--   t     stat tags, used by the include / exclude filter
--
-- Forever renames worth knowing: 9206 is "Elixir of Greater Strength" (Classic:
-- Elixir of Giants), 13445 is "Elixir of Greater Defense" (Classic: Superior
-- Defense), 21546 is "Elixir of Holy Power" (Classic: Greater Firepower). There
-- is no Greater Firepower in Forever's list.

local _, ns = ...

ns.Consumables = {
  [118] = { n = "Minor Healing Potion", cat = "potion", kind = "restore", lv = 1, buff = 439, dur = 0, t = { "restore_hp" } },
  [858] = { n = "Lesser Healing Potion", cat = "potion", kind = "restore", lv = 3, buff = 440, dur = 0, t = { "restore_hp" } },
  [929] = { n = "Healing Potion", cat = "potion", kind = "restore", lv = 12, buff = 441, dur = 0, t = { "restore_hp" } },
  [1450] = { n = "Potion of Fervor", cat = "potion", kind = "combat", side = "off", lv = 15, buff = 806, dur = 60, t = { "str" } },
  [1710] = { n = "Greater Healing Potion", cat = "potion", kind = "restore", lv = 21, buff = 2024, dur = 0, t = { "restore_hp" } },
  [2454] = { n = "Elixir of Minor Strength", cat = "elixir", kind = "buff", side = "off", lv = 1, buff = 2367, dur = 3600, t = { "str" } },
  [2455] = { n = "Minor Mana Potion", cat = "potion", kind = "restore", lv = 5, buff = 437, dur = 0, t = { "restore_mana" } },
  [2456] = { n = "Minor Rejuvenation Potion", cat = "potion", kind = "restore", lv = 5, buff = 2370, dur = 0, t = { "restore_hp", "restore_mana" } },
  [2457] = { n = "Elixir of Minor Agility", cat = "elixir", kind = "buff", side = "off", lv = 2, buff = 2374, dur = 3600, t = { "agi" } },
  [2458] = { n = "Elixir of Minor Fortitude", cat = "elixir", kind = "buff", side = "def", lv = 2, buff = 2378, dur = 3600, t = { "hp" } },
  [2459] = { n = "Swiftness Potion", cat = "potion", kind = "combat", side = "util", lv = 5, buff = 2379, dur = 15, t = { "movement" } },
  [2633] = { n = "Jungle Remedy", cat = "potion", kind = "combat", side = "def", lv = 22, buff = 3592, dur = 0, t = { "cleanse" } },
  [3382] = { n = "Minor Troll's Blood Elixir", cat = "elixir", kind = "buff", side = "def", lv = 1, buff = 3219, dur = 3600, t = { "hp5" } },
  [3383] = { n = "Elixir of Wisdom", cat = "elixir", kind = "buff", side = "off", lv = 10, buff = 3166, dur = 1800, t = { "int" } },
  [3384] = { n = "Minor Magic Resistance Potion", cat = "potion", kind = "combat", side = "def", lv = 12, buff = 2380, dur = 180, t = { "resist" } },
  [3385] = { n = "Lesser Mana Potion", cat = "potion", kind = "restore", lv = 14, buff = 438, dur = 0, t = { "restore_mana" } },
  [3386] = { n = "Potion of Poison Cleansing", cat = "potion", kind = "combat", side = "def", lv = 14, buff = 26677, dur = 0, t = { "cleanse" } },
  [3387] = { n = "Limited Invulnerability Potion", cat = "potion", kind = "combat", side = "def", lv = 45, buff = 3169, dur = 6, t = { "defensive" } },
  [3388] = { n = "Lesser Troll's Blood Elixir", cat = "elixir", kind = "buff", side = "def", lv = 15, buff = 3222, dur = 3600, t = { "hp5" } },
  [3389] = { n = "Elixir of Lesser Defense", cat = "elixir", kind = "buff", side = "def", lv = 16, buff = 3220, dur = 3600, t = { "armor" } },
  [3390] = { n = "Elixir of Lesser Agility", cat = "elixir", kind = "buff", side = "off", lv = 18, buff = 3160, dur = 3600, t = { "agi" } },
  [3391] = { n = "Elixir of Ogre Strength", cat = "elixir", kind = "buff", side = "off", lv = 20, buff = 3164, dur = 3600, t = { "str" } },
  [3823] = { n = "Lesser Invisibility Potion", cat = "potion", kind = "combat", side = "util", lv = 23, buff = 3680, dur = 15, t = { "stealth_detect" } },
  [3825] = { n = "Elixir of Lesser Fortitude", cat = "elixir", kind = "buff", side = "def", lv = 25, buff = 3593, dur = 3600, t = { "hp" } },
  [3826] = { n = "Troll's Blood Elixir", cat = "elixir", kind = "buff", side = "def", lv = 26, buff = 3223, dur = 3600, t = { "hp5" } },
  [3827] = { n = "Mana Potion", cat = "potion", kind = "restore", lv = 22, buff = 2023, dur = 0, t = { "restore_mana" } },
  [3828] = { n = "Draught of Detect Lesser Invisibility", cat = "elixir", kind = "buff", side = "util", lv = 29, buff = 6512, dur = 600, t = { "stealth_detect" } },
  [3928] = { n = "Superior Healing Potion", cat = "potion", kind = "restore", lv = 35, buff = 4042, dur = 0, t = { "restore_hp" } },
  [4596] = { n = "Minor Discolored Healing Potion", cat = "potion", kind = "restore", lv = 5, buff = 1244863, dur = 0, t = { "restore_hp" } },
  [4623] = { n = "Lesser Stoneshield Potion", cat = "potion", kind = "combat", side = "def", lv = 33, buff = 4941, dur = 90, t = { "armor" } },
  [5631] = { n = "Rage Potion", cat = "potion", kind = "restore", lv = 4, buff = 6612, dur = 0, t = { "rage" } },
  [5633] = { n = "Great Rage Potion", cat = "potion", kind = "restore", lv = 25, buff = 6613, dur = 0, t = { "rage" } },
  [5634] = { n = "Free Action Potion", cat = "potion", kind = "combat", side = "def", lv = 20, buff = 6615, dur = 30, t = { "defensive", "cleanse" } },
  [5997] = { n = "Elixir of Minor Defense", cat = "elixir", kind = "buff", side = "def", lv = 1, buff = 673, dur = 3600, t = { "armor" } },
  [6048] = { n = "Shadow Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 17, buff = 7242, dur = 120, t = { "absorb_shadow" } },
  [6049] = { n = "Fire Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 23, buff = 7233, dur = 120, t = { "absorb_fire" } },
  [6050] = { n = "Frost Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 28, buff = 7239, dur = 120, t = { "absorb_frost" } },
  [6051] = { n = "Holy Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 10, buff = 7245, dur = 120, t = { "absorb_holy" } },
  [6052] = { n = "Nature Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 28, buff = 7254, dur = 120, t = { "absorb_nature" } },
  [6149] = { n = "Greater Mana Potion", cat = "potion", kind = "restore", lv = 31, buff = 11903, dur = 0, t = { "restore_mana" } },
  [6372] = { n = "Swim Speed Potion", cat = "potion", kind = "combat", side = "util", lv = 10, buff = 7840, dur = 20, t = { "movement" } },
  [6373] = { n = "Elixir of Fire Power", cat = "elixir", kind = "buff", side = "off", lv = 18, buff = 7844, dur = 1800, t = { "fire" } },
  [6662] = { n = "Elixir of Giant Growth", cat = "elixir", kind = "combat", side = "off", lv = 8, buff = 8212, dur = 120, t = { "str" } },
  [8410] = { n = "R.O.I.D.S.", cat = "elixir", kind = "buff", side = "off", lv = 1, buff = 10667, dur = 3600, t = { "str" } },
  [8411] = { n = "Lung Juice Cocktail", cat = "elixir", kind = "buff", side = "def", lv = 1, buff = 10668, dur = 3600, t = { "sta" } },
  [8412] = { n = "Ground Scorpok Assay", cat = "elixir", kind = "buff", side = "off", lv = 1, buff = 10669, dur = 3600, t = { "agi" } },
  [8423] = { n = "Cerebral Cortex Compound", cat = "elixir", kind = "buff", side = "off", lv = 1, buff = 10692, dur = 3600, t = { "int" } },
  [8424] = { n = "Gizzard Gum", cat = "elixir", kind = "buff", side = "off", lv = 1, buff = 10693, dur = 3600, t = { "spi" } },
  [8949] = { n = "Elixir of Agility", cat = "elixir", kind = "buff", side = "off", lv = 27, buff = 11328, dur = 3600, t = { "agi" } },
  [8951] = { n = "Elixir of Defense", cat = "elixir", kind = "buff", side = "def", lv = 29, buff = 11349, dur = 3600, t = { "armor" } },
  [9030] = { n = "Restorative Potion", cat = "potion", kind = "combat", side = "def", lv = 32, buff = 11359, dur = 30, t = { "cleanse" } },
  [9036] = { n = "Magic Resistance Potion", cat = "potion", kind = "combat", side = "def", lv = 32, buff = 11364, dur = 180, t = { "resist" } },
  [9088] = { n = "Gift of Arthas", cat = "elixir", kind = "buff", side = "def", lv = 38, buff = 11371, dur = 1800, t = { "resist" } },
  [9144] = { n = "Wildvine Potion", cat = "potion", kind = "restore", lv = 35, buff = 11387, dur = 0, t = { "restore_hp", "restore_mana" } },
  [9154] = { n = "Draught of Detect Undead", cat = "elixir", kind = "buff", side = "util", lv = 36, buff = 11389, dur = 3600, t = { "stealth_detect" } },
  [9155] = { n = "Arcane Elixir", cat = "elixir", kind = "buff", side = "off", lv = 37, buff = 11390, dur = 1800, t = { "spell" } },
  [9172] = { n = "Invisibility Potion", cat = "potion", kind = "combat", side = "util", lv = 37, buff = 11392, dur = 18, t = { "stealth_detect" } },
  [9179] = { n = "Elixir of Greater Intellect", cat = "elixir", kind = "buff", side = "off", lv = 37, buff = 11396, dur = 3600, t = { "int" } },
  [9187] = { n = "Elixir of Greater Agility", cat = "elixir", kind = "buff", side = "off", lv = 38, buff = 11334, dur = 3600, t = { "agi" } },
  [9206] = { n = "Elixir of Greater Strength", cat = "elixir", kind = "buff", side = "off", lv = 48, buff = 11405, dur = 3600, t = { "str" } },
  [9224] = { n = "Potion of Demon Slaying", cat = "elixir", kind = "combat", side = "off", lv = 40, buff = 11406, dur = 300, t = { "slaying" } },
  [9233] = { n = "Draught of Detect Demon", cat = "elixir", kind = "buff", side = "util", lv = 40, buff = 11407, dur = 3600, t = { "stealth_detect" } },
  [9264] = { n = "Elixir of Shadow Power", cat = "elixir", kind = "buff", side = "off", lv = 40, buff = 11474, dur = 1800, t = { "shadow" } },
  [10592] = { n = "Catseye Draught", cat = "elixir", kind = "buff", side = "util", lv = 30, buff = 12608, dur = 600, t = { "stealth_detect" } },
  [12190] = { n = "Dreamless Sleep Potion", cat = "potion", kind = "restore", lv = 35, buff = 15822, dur = 0, t = { "restore_hp", "restore_mana" } },
  [12820] = { n = "Winterfall Firewater", cat = "elixir", kind = "buff", side = "off", lv = 45, buff = 17038, dur = 1200, t = { "ap" } },
  [13442] = { n = "Mighty Rage Potion", cat = "potion", kind = "restore", lv = 46, buff = 17528, dur = 0, t = { "rage", "str" } },
  [13443] = { n = "Superior Mana Potion", cat = "potion", kind = "restore", lv = 41, buff = 17530, dur = 0, t = { "restore_mana" } },
  [13444] = { n = "Major Mana Potion", cat = "potion", kind = "restore", lv = 49, buff = 17531, dur = 0, t = { "restore_mana" } },
  [13445] = { n = "Elixir of Greater Defense", cat = "elixir", kind = "buff", side = "def", lv = 43, buff = 11348, dur = 3600, t = { "armor" } },
  [13446] = { n = "Major Healing Potion", cat = "potion", kind = "restore", lv = 45, buff = 17534, dur = 0, t = { "restore_hp" } },
  [13447] = { n = "Elixir of the Sages", cat = "elixir", kind = "buff", side = "off", lv = 38, buff = 17535, dur = 3600, t = { "int", "spi" } },
  [13452] = { n = "Elixir of the Mongoose", cat = "elixir", kind = "buff", side = "off", lv = 46, buff = 17538, dur = 1800, t = { "agi", "crit" } },
  [13453] = { n = "Elixir of Brute Force", cat = "elixir", kind = "buff", side = "off", lv = 45, buff = 17537, dur = 3600, t = { "str", "sta" } },
  [13454] = { n = "Greater Arcane Elixir", cat = "elixir", kind = "buff", side = "off", lv = 47, buff = 17539, dur = 3600, t = { "spell" } },
  [13455] = { n = "Greater Stoneshield Potion", cat = "potion", kind = "combat", side = "def", lv = 46, buff = 17540, dur = 120, t = { "armor" } },
  [13456] = { n = "Greater Frost Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 48, buff = 17544, dur = 120, t = { "absorb_frost" } },
  [13457] = { n = "Greater Fire Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 48, buff = 17543, dur = 120, t = { "absorb_fire" } },
  [13458] = { n = "Greater Nature Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 48, buff = 17546, dur = 120, t = { "absorb_nature" } },
  [13459] = { n = "Greater Shadow Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 48, buff = 17548, dur = 120, t = { "absorb_shadow" } },
  [13460] = { n = "Greater Holy Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 48, buff = 17545, dur = 120, t = { "absorb_holy" } },
  [13461] = { n = "Greater Arcane Protection Potion", cat = "potion", kind = "combat", side = "def", lv = 48, buff = 17549, dur = 120, t = { "absorb_arcane" } },
  [13462] = { n = "Purification Potion", cat = "potion", kind = "combat", side = "def", lv = 47, buff = 17550, dur = 0, t = { "cleanse" } },
  [13506] = { n = "Flask of Petrification", cat = "potion", kind = "combat", side = "def", lv = 50, buff = 17624, dur = 60, t = { "defensive" } },
  [13510] = { n = "Flask of the Titans", cat = "flask", kind = "buff", side = "def", lv = 50, buff = 17626, dur = 7200, grp = "flask", t = { "hp" } },
  [13511] = { n = "Flask of Distilled Wisdom", cat = "flask", kind = "buff", side = "off", lv = 50, buff = 17627, dur = 7200, grp = "flask", t = { "mana" } },
  [13512] = { n = "Flask of Supreme Power", cat = "flask", kind = "buff", side = "off", lv = 50, buff = 17628, dur = 7200, grp = "flask", t = { "spell" } },
  [13513] = { n = "Flask of Chromatic Resistance", cat = "flask", kind = "buff", side = "def", lv = 50, buff = 17629, dur = 7200, grp = "flask", t = { "resist" } },
  [17348] = { n = "Major Healing Draught", cat = "potion", kind = "restore", lv = 45, buff = 21393, dur = 0, bg = true, t = { "restore_hp" } },
  [17349] = { n = "Superior Healing Draught", cat = "potion", kind = "restore", lv = 35, buff = 21394, dur = 0, bg = true, t = { "restore_hp" } },
  [17351] = { n = "Major Mana Draught", cat = "potion", kind = "restore", lv = 45, buff = 21395, dur = 0, bg = true, t = { "restore_mana" } },
  [17352] = { n = "Superior Mana Draught", cat = "potion", kind = "restore", lv = 35, buff = 21396, dur = 0, bg = true, t = { "restore_mana" } },
  [17708] = { n = "Elixir of Frost Power", cat = "elixir", kind = "buff", side = "off", lv = 28, buff = 21920, dur = 1800, t = { "frost" } },
  [18253] = { n = "Major Rejuvenation Potion", cat = "potion", kind = "restore", lv = 50, buff = 22729, dur = 0, t = { "restore_hp", "restore_mana" } },
  [18839] = { n = "Combat Healing Potion", cat = "potion", kind = "restore", lv = 35, buff = 4042, dur = 0, bg = true, t = { "restore_hp" } },
  [18841] = { n = "Combat Mana Potion", cat = "potion", kind = "restore", lv = 41, buff = 17530, dur = 0, bg = true, t = { "restore_mana" } },
  [20002] = { n = "Greater Dreamless Sleep Potion", cat = "potion", kind = "restore", lv = 55, buff = 24360, dur = 0, t = { "restore_hp", "restore_mana" } },
  [20004] = { n = "Major Troll's Blood Elixir", cat = "elixir", kind = "buff", side = "def", lv = 53, buff = 24361, dur = 3600, t = { "hp5" } },
  [20007] = { n = "Mageblood Elixir", cat = "elixir", kind = "buff", side = "def", lv = 40, buff = 24363, dur = 3600, t = { "mp5" } },
  [20008] = { n = "Living Action Potion", cat = "potion", kind = "combat", side = "def", lv = 47, buff = 24364, dur = 5, t = { "defensive", "cleanse" } },
  [20079] = { n = "Spirit of Zanza", cat = "elixir", kind = "buff", side = "def", lv = 55, buff = 24382, dur = 7200, grp = "zanza", t = { "sta", "spi" } },
  [20080] = { n = "Sheen of Zanza", cat = "elixir", kind = "buff", side = "def", lv = 55, buff = 24417, dur = 7200, grp = "zanza", t = { "defensive" } },
  [20081] = { n = "Swiftness of Zanza", cat = "elixir", kind = "buff", side = "util", lv = 55, buff = 24383, dur = 7200, grp = "zanza", t = { "movement" } },
  [21546] = { n = "Elixir of Holy Power", cat = "elixir", kind = "buff", side = "off", lv = 40, buff = 1310077, dur = 1800, t = { "holy" } },
  [241650] = { n = "Major Discolored Healing Potion", cat = "potion", kind = "restore", lv = 60, buff = 1231578, dur = 0, t = { "restore_hp" } },
  [246948] = { n = "Distilled Firewater", cat = "elixir", kind = "buff", side = "off", lv = 45, buff = 17038, dur = 1200, t = { "ap" } },
  [247239] = { n = "Lesser Discolored Healing Potion", cat = "potion", kind = "restore", lv = 3, buff = 1244864, dur = 0, t = { "restore_hp" } },
  [247240] = { n = "Discolored Healing Potion", cat = "potion", kind = "restore", lv = 12, buff = 1244865, dur = 0, t = { "restore_hp" } },
  [247241] = { n = "Greater Discolored Healing Potion", cat = "potion", kind = "restore", lv = 21, buff = 1244866, dur = 0, t = { "restore_hp" } },
  [247242] = { n = "Superior Discolored Healing Potion", cat = "potion", kind = "restore", lv = 35, buff = 1244867, dur = 0, t = { "restore_hp" } },
  [247754] = { n = "Minor Arcane Elixir", cat = "elixir", kind = "buff", side = "off", lv = 1, buff = 1245244, dur = 1800, t = { "spell" } },
  [247755] = { n = "Elixir of Minor Force", cat = "elixir", kind = "buff", side = "off", lv = 1, buff = 1245249, dur = 1800, t = { "ap" } },
  [250327] = { n = "Potion of Predatory Senses", cat = "elixir", kind = "combat", side = "util", lv = 45, buff = 1250889, dur = 90, t = { "stealth_detect" } },
  [250328] = { n = "Elixir of Cunning", cat = "elixir", kind = "buff", side = "off", lv = 55, buff = 1250918, dur = 1800, t = { "agi", "int" } },
  [250329] = { n = "Elixir of the Phalanx", cat = "elixir", kind = "buff", side = "def", lv = 55, buff = 1250920, dur = 1800, t = { "hp", "armor" } },
  [250330] = { n = "Minor Cleric's Elixir", cat = "elixir", kind = "buff", side = "off", lv = 5, buff = 1250922, dur = 1800, t = { "healing" } },
  [250331] = { n = "Lesser Cleric's Elixir", cat = "elixir", kind = "buff", side = "off", lv = 25, buff = 1250924, dur = 1800, t = { "healing" } },
  [250332] = { n = "Cleric's Elixir", cat = "elixir", kind = "buff", side = "off", lv = 45, buff = 1250925, dur = 1800, t = { "healing" } },
  [250333] = { n = "Greater Cleric's Elixir", cat = "elixir", kind = "buff", side = "off", lv = 55, buff = 1250926, dur = 1800, t = { "healing" } },
  [250334] = { n = "Elixir of Fortitude", cat = "elixir", kind = "buff", side = "def", lv = 45, buff = 1250928, dur = 1800, t = { "hp" } },
  [250335] = { n = "Elixir of Greater Fortitude", cat = "elixir", kind = "buff", side = "def", lv = 55, buff = 1250931, dur = 1800, t = { "hp" } },
  [250336] = { n = "Elixir of Wicked Regeneration", cat = "elixir", kind = "buff", side = "def", lv = 55, buff = 1250932, dur = 1800, t = { "hp5", "mp5" } },
  [250337] = { n = "Elixir of the Owl", cat = "elixir", kind = "buff", side = "off", lv = 55, buff = 1250940, dur = 1800, t = { "int", "crit" } },
  [250338] = { n = "Elixir of Sages", cat = "elixir", kind = "buff", side = "off", lv = 55, buff = 1250941, dur = 1800, t = { "spi", "crit" } },
  [250339] = { n = "Minor Mageblood Elixir", cat = "elixir", kind = "buff", side = "def", lv = 5, buff = 1250942, dur = 1800, t = { "mp5" } },
  [250340] = { n = "Lesser Mageblood Elixir", cat = "elixir", kind = "buff", side = "def", lv = 25, buff = 1250944, dur = 1800, t = { "mp5" } },
  [250341] = { n = "Greater Mageblood Elixir", cat = "elixir", kind = "buff", side = "def", lv = 55, buff = 1250948, dur = 1800, t = { "mp5" } },
  [250342] = { n = "Lesser Arcane Elixir", cat = "elixir", kind = "buff", side = "off", lv = 25, buff = 1250971, dur = 1800, t = { "spell" } },
  [250343] = { n = "Elixir of Nature Power", cat = "elixir", kind = "buff", side = "off", lv = 55, buff = 1250972, dur = 1800, t = { "nature" } },
  [250344] = { n = "Elixir of Minor Spirit", cat = "elixir", kind = "buff", side = "off", lv = 5, buff = 1250974, dur = 1800, t = { "spi" } },
  [250345] = { n = "Elixir of Lesser Spirit", cat = "elixir", kind = "buff", side = "off", lv = 25, buff = 1250976, dur = 1800, t = { "spi" } },
  [250346] = { n = "Elixir of Spirit", cat = "elixir", kind = "buff", side = "off", lv = 45, buff = 1250978, dur = 1800, t = { "spi" } },
  [250347] = { n = "Elixir of Greater Spirit", cat = "elixir", kind = "buff", side = "off", lv = 55, buff = 1250979, dur = 1800, t = { "spi" } },
  [250348] = { n = "Elixir of the Whale", cat = "elixir", kind = "buff", side = "off", lv = 55, buff = 1250981, dur = 1800, t = { "spi", "crit" } },
  [250349] = { n = "Elixir of Strength", cat = "elixir", kind = "buff", side = "off", lv = 45, buff = 1250984, dur = 1800, t = { "str" } },
  [250350] = { n = "Elixir of Ferocity", cat = "elixir", kind = "buff", side = "off", lv = 55, buff = 1250985, dur = 1800, t = { "str", "agi" } },
  [250351] = { n = "Elixir of the Grizzly", cat = "elixir", kind = "buff", side = "off", lv = 55, buff = 1250986, dur = 1800, t = { "str", "crit" } },
  [250353] = { n = "Elixir of Lesser Intellect", cat = "elixir", kind = "buff", side = "off", lv = 25, buff = 1250988, dur = 1800, t = { "int" } },
  [250354] = { n = "Elixir of Intellect", cat = "elixir", kind = "buff", side = "off", lv = 45, buff = 1250989, dur = 1800, t = { "int" } },
  [250932] = { n = "Minor Spellblasting Potion", cat = "potion", kind = "combat", side = "off", lv = 5, buff = 1251919, dur = 30, t = { "spell" } },
  [250933] = { n = "Lesser Spellblasting Potion", cat = "potion", kind = "combat", side = "off", lv = 15, buff = 1251922, dur = 30, t = { "spell" } },
  [250934] = { n = "Spellblasting Potion", cat = "potion", kind = "combat", side = "off", lv = 25, buff = 1251923, dur = 30, t = { "spell" } },
  [250935] = { n = "Greater Spellblasting Potion", cat = "potion", kind = "combat", side = "off", lv = 35, buff = 1251924, dur = 30, t = { "spell" } },
  [250936] = { n = "Superior Spellblasting Potion", cat = "potion", kind = "combat", side = "off", lv = 45, buff = 1251931, dur = 30, t = { "spell" } },
  [250937] = { n = "Major Spellblasting Potion", cat = "potion", kind = "combat", side = "off", lv = 55, buff = 1251932, dur = 30, t = { "spell" } },
  [250938] = { n = "Minor Frenzy Potion", cat = "potion", kind = "combat", side = "off", lv = 5, buff = 1251933, dur = 30, t = { "ap" } },
  [250939] = { n = "Lesser Frenzy Potion", cat = "potion", kind = "combat", side = "off", lv = 15, buff = 1251935, dur = 30, t = { "ap" } },
  [250940] = { n = "Frenzy Potion", cat = "potion", kind = "combat", side = "off", lv = 25, buff = 1251936, dur = 30, t = { "ap" } },
  [250941] = { n = "Greater Frenzy Potion", cat = "potion", kind = "combat", side = "off", lv = 35, buff = 1251937, dur = 30, t = { "ap" } },
  [250942] = { n = "Superior Frenzy Potion", cat = "potion", kind = "combat", side = "off", lv = 45, buff = 1251938, dur = 30, t = { "ap" } },
  [250943] = { n = "Major Frenzy Potion", cat = "potion", kind = "combat", side = "off", lv = 55, buff = 1251940, dur = 30, t = { "ap" } },
  [250944] = { n = "Minor Mender's Potion", cat = "potion", kind = "combat", side = "off", lv = 5, buff = 1251942, dur = 30, t = { "healing" } },
  [250945] = { n = "Lesser Mender's Potion", cat = "potion", kind = "combat", side = "off", lv = 15, buff = 1251944, dur = 30, t = { "healing" } },
  [250946] = { n = "Mender's Potion", cat = "potion", kind = "combat", side = "off", lv = 25, buff = 1251945, dur = 30, t = { "healing" } },
  [250947] = { n = "Greater Mender's Potion", cat = "potion", kind = "combat", side = "off", lv = 35, buff = 1251946, dur = 30, t = { "healing" } },
  [250948] = { n = "Superior Mender's Potion", cat = "potion", kind = "combat", side = "off", lv = 45, buff = 1251947, dur = 30, t = { "healing" } },
  [250949] = { n = "Major Mender's Potion", cat = "potion", kind = "combat", side = "off", lv = 55, buff = 1251948, dur = 30, t = { "healing" } },
  [250950] = { n = "Potion of Venomous Blood", cat = "potion", kind = "combat", side = "off", lv = 30, buff = 1251986, dur = 20, t = { "damage" } },
  [250951] = { n = "Caustic Smog Potion", cat = "potion", kind = "combat", side = "off", lv = 45, buff = 1252525, dur = 12, t = { "damage" } },
  [250953] = { n = "Dragonfire Potion", cat = "potion", kind = "combat", side = "off", lv = 35, buff = 1252554, dur = 0, t = { "damage" } },
  [250954] = { n = "Potion of Elemental Purging", cat = "potion", kind = "combat", side = "off", lv = 40, buff = 1252558, dur = 300, t = { "slaying" } },
  [250955] = { n = "Potion of Beast Slaying", cat = "potion", kind = "combat", side = "off", lv = 40, buff = 1252559, dur = 300, t = { "slaying" } },
  -- Hyjal flasks: Wowhead lists no duration. Natural Accuracy's tooltip says +60 Stamina but its item data says 30.
  [274273] = { n = "Flask of Natural Accuracy", cat = "flask", kind = "buff", side = "off", lv = 55, buff = 1293740, dur = 0, grp = "flask", t = { "sta", "hyjal", "hit" } },
  [274274] = { n = "Flask of Natural Aggression", cat = "flask", kind = "buff", side = "off", lv = 55, buff = 1293741, dur = 0, grp = "flask", t = { "sta", "hyjal", "crit" } },
  [274275] = { n = "Flask of Natural Precision", cat = "flask", kind = "buff", side = "def", lv = 55, buff = 1293742, dur = 0, grp = "flask", t = { "sta", "hyjal" } },
  [274276] = { n = "Flask of Natural Swiftness", cat = "flask", kind = "buff", side = "off", lv = 55, buff = 1293743, dur = 0, grp = "flask", t = { "sta", "hyjal", "haste" } },
  [274935] = { n = "Tessa's Tonic", cat = "potion", kind = "restore", lv = 35, buff = 1295688, dur = 0, t = { "restore_hp", "restore_mana" } },
  [281234] = { n = "Potion of Winterspring Shrouding", cat = "potion", kind = "utility", side = "util", lv = 1, buff = 1310655, dur = 600, t = { "stealth_detect" } },
  -- Second copies of early potions with no level requirement (likely starter / vendor versions).
  -- Count them together with the originals in prep (same buff spell).
  [287966] = { n = "Minor Healing Potion", cat = "potion", kind = "restore", lv = 1, buff = 439, dur = 0, same = 118, t = { "restore_hp" } },
  [287967] = { n = "Lesser Healing Potion", cat = "potion", kind = "restore", lv = 1, buff = 440, dur = 0, same = 858, t = { "restore_hp" } },
  [287968] = { n = "Minor Mana Potion", cat = "potion", kind = "restore", lv = 1, buff = 437, dur = 0, same = 2455, t = { "restore_mana" } },
  [287969] = { n = "Lesser Mana Potion", cat = "potion", kind = "restore", lv = 1, buff = 438, dur = 0, same = 3385, t = { "restore_mana" } },
  [287975] = { n = "Swiftness Potion", cat = "potion", kind = "combat", side = "util", lv = 1, buff = 2379, dur = 15, same = 2459, t = { "movement" } },
  [287976] = { n = "Free Action Potion", cat = "potion", kind = "combat", side = "def", lv = 1, buff = 6615, dur = 30, same = 5634, t = { "defensive", "cleanse" } },
  [287977] = { n = "Greater Healing Potion", cat = "potion", kind = "restore", lv = 1, buff = 2024, dur = 0, same = 1710, t = { "restore_hp" } },
}

-- Gear with a Use: buff. Not used up: one carried or equipped is enough, and
-- the buff counts whoever put it on you (a party member's works too). All in
-- the Other type (Core's SectionOf, cat "gear"). It has to be equipped to use:
-- clicking it in your bags equips it, and the next click uses it.
-- Source: nether.wowhead.com/forever/tooltip/item/13937 and spell/18264, pulled 2026-12-05.
ns.Gear = {
  -- Headmaster's Charge (Darkmaster Gandling, Scholomance): +20 Intellect to
  -- party members within 30 yards for 15 min; 10 min cooldown.
  [13937] = { n = "Headmaster's Charge", cat = "gear", kind = "buff", lv = 57, buff = 18264, dur = 900, sub = "headmaster", t = { "int" } },
}

-- Filter vocabulary, grouped the way the sets page shows it.
ns.TagGroups = {
  { name = "Physical", tags = { "str", "agi", "ap", "rage" } },
  { name = "Shared",   tags = { "crit", "haste", "hit" } },  -- used by spells and attacks alike in Forever
  { name = "Spell",    tags = { "spell", "shadow", "fire", "frost", "nature", "holy", "int", "mana", "mp5" } },
  { name = "Healing",  tags = { "healing", "spi" } },
  { name = "Survival", tags = { "sta", "hp", "hp5", "armor", "resist", "absorb_fire", "absorb_frost",
                                "absorb_nature", "absorb_shadow", "absorb_holy", "absorb_arcane", "defensive" } },
  { name = "Recovery", tags = { "restore_hp", "restore_mana", "cleanse" } },
  { name = "Utility",  tags = { "movement", "stealth_detect", "slaying", "damage", "hyjal", "fishing", "herbalism", "comprehension" } },
}

ns.TagNames = {
  str = "Strength", agi = "Agility", ap = "Attack power", rage = "Rage",
  crit = "Crit", haste = "Haste", hit = "Hit",
  spell = "Spell damage", shadow = "Shadow damage", fire = "Fire damage", frost = "Frost damage",
  nature = "Nature damage", holy = "Holy damage", int = "Intellect", mana = "Max mana", mp5 = "Mana regen",
  healing = "Healing", spi = "Spirit",
  sta = "Stamina", hp = "Max health", hp5 = "Health regen", armor = "Armor", resist = "Resistance",
  absorb_fire = "Fire absorb", absorb_frost = "Frost absorb", absorb_nature = "Nature absorb",
  absorb_shadow = "Shadow absorb", absorb_holy = "Holy absorb", absorb_arcane = "Arcane absorb",
  defensive = "Immunity", restore_hp = "Healing potions", restore_mana = "Mana potions", cleanse = "Cleanse",
  movement = "Movespeed", stealth_detect = "Stealth & detection", slaying = "Slaying", damage = "Damage potions",
  hyjal = "Hyjal flasks", fishing = "Fishing skill", herbalism = "Herbalism skill",
  comprehension = "Comprehension skill",
}

-- Starting filter per class (tags to include). Shared, Survival, Recovery and Utility are on for everyone.
local everyone = { "crit", "haste", "hit", "hp", "sta", "armor", "hp5", "resist", "absorb_fire", "absorb_frost", "absorb_nature",
  "absorb_shadow", "absorb_holy", "absorb_arcane", "defensive", "restore_hp", "cleanse", "movement",
  "stealth_detect", "slaying", "damage", "hyjal" }
ns.ClassTags = {
  WARRIOR = { "str", "agi", "ap", "rage" },
  ROGUE   = { "agi", "str", "ap" },
  HUNTER  = { "agi", "ap", "int", "mp5", "restore_mana" },
  PALADIN = { "str", "ap", "int", "mp5", "mana", "healing", "spi", "holy", "spell", "restore_mana" },
  SHAMAN  = { "str", "agi", "ap", "int", "mp5", "mana", "healing", "spi", "nature", "spell", "restore_mana" },
  DRUID   = { "str", "agi", "ap", "int", "mp5", "mana", "healing", "spi", "nature", "spell", "restore_mana" },
  MAGE    = { "int", "spell", "fire", "frost", "mp5", "mana", "spi", "restore_mana", "comprehension" },
  WARLOCK = { "int", "spell", "shadow", "fire", "mp5", "mana", "restore_mana" },
  PRIEST  = { "int", "spell", "shadow", "holy", "mp5", "mana", "healing", "spi", "restore_mana" },
}
-- What a class wants most, first: the order a filled set picks in (Core's
-- B.FillItems). Hybrids lean to what they're most often asked to bring; a
-- player who plays the other way changes the set, not this.
-- Never put in a filled set: things you can't just buy or make (quest and
-- reputation rewards, battleground-only draughts, the Discolored potions).
-- They can still be picked by hand. The Zanza elixirs are left out by group.
ns.NoFill = {
  [8410] = true, [8411] = true, [8412] = true, [8423] = true, [8424] = true, -- Blasted Lands quest rewards (Lung Juice Cocktail and the rest)
  [13810] = true,                                  -- Blessed Sunfruit (Argent Dawn reputation)
  [13937] = true,                                  -- Headmaster's Charge (a Scholomance drop)
  [17348] = true, [17349] = true, [17351] = true, [17352] = true, -- healing and mana draughts
  [4596] = true, [241650] = true, [247239] = true, [247240] = true, [247241] = true, [247242] = true, -- Discolored potions
}

-- Stat buffs: keep-up buffs that aren't elixirs, flasks or Well Fed food, and
-- stack with all of them. (The firewaters stay with the offensive elixirs:
-- alchemists make Distilled Firewater, and Winterfall's is the same buff.) The sets panel, the kit and Shop & Prep give them a
-- type of their own (Core's SectionOf), whatever their Wowhead category.
ns.StatBuffs = {
  [8410] = true, [8411] = true, [8412] = true, [8423] = true, [8424] = true, -- Blasted Lands: R.O.I.D.S., Lung Juice Cocktail, Ground Scorpok Assay, Cerebral Cortex Compound, Gizzard Gum
  [20079] = true, [20080] = true, [20081] = true,  -- Spirit, Sheen and Swiftness of Zanza (one at a time: grp "zanza")
  [20709] = true, [287972] = true, [21151] = true, -- Rumsey Rum Light, Dark and Black Label (Food.lua)
  [13810] = true,                                  -- Blessed Sunfruit (Food.lua; not Well Fed)
}

ns.ClassFill = {
  WARRIOR = { "str", "ap", "agi", "crit" },
  ROGUE   = { "agi", "ap", "crit", "str" },
  HUNTER  = { "agi", "ap", "crit", "int" },
  PALADIN = { "healing", "int", "mp5", "str", "ap" },
  SHAMAN  = { "healing", "nature", "spell", "int", "mp5" },
  DRUID   = { "healing", "nature", "spell", "int", "agi", "str" },
  MAGE    = { "spell", "fire", "frost", "int" },
  WARLOCK = { "shadow", "spell", "fire", "int" },
  PRIEST  = { "healing", "spell", "shadow", "int", "spi" },
}

-- The three specs of each class, in the game's order, and what each wants
-- most, first: a new character gets a raid set for each (Core's B.InitSets).
-- Checked against the Forever "Enchants & Consumables" guides (Nov 2026)
-- where marked (*): Wowhead's, and Method's for Elemental and Enhancement.
-- Those guides are mostly for leveling so far. The rest follow the spec's
-- stats and want the same check. Forever twists worth knowing: Retribution wants spell power
-- (its guide's flask is Supreme Power), and Enhancement mixes strength
-- elixirs with caster picks (Intellect gives it attack power).
ns.SpecFill = {
  WARRIOR = {
    { name = "Arms",          tags = { "str", "ap", "agi", "crit" } },           -- *
    { name = "Fury",          tags = { "str", "ap", "agi", "crit" } },           -- *
    { name = "Protection",    tags = { "hp", "armor", "sta", "str", "agi" } },   -- *
  },
  ROGUE = {
    { name = "Assassination", tags = { "agi", "ap", "str", "crit" } },
    { name = "Combat",        tags = { "agi", "ap", "str", "crit" } },           -- *
    { name = "Subtlety",      tags = { "agi", "ap", "str", "crit" } },
  },
  HUNTER = {
    { name = "Beast Mastery", tags = { "agi", "ap", "crit" } },
    { name = "Marksmanship",  tags = { "agi", "ap", "crit" } },
    { name = "Survival",      tags = { "agi", "ap", "crit" } },
  },
  PALADIN = {
    { name = "Holy",          tags = { "healing", "int", "mp5", "spi" } },
    { name = "Protection",    tags = { "hp", "armor", "sta", "str", "spell" } },
    { name = "Retribution",   tags = { "spell", "str", "ap", "crit", "holy" } }, -- *
  },
  SHAMAN = {
    { name = "Elemental",     tags = { "spell", "nature", "int", "mp5" } },      -- *
    { name = "Enhancement",   tags = { "str", "agi", "ap", "spell", "int" } },   -- *
    { name = "Restoration",   tags = { "healing", "int", "mp5", "spi" } },       -- *
  },
  DRUID = {
    { name = "Balance",       tags = { "spell", "nature", "int", "mp5" } },
    { name = "Feral",         tags = { "str", "agi", "ap", "hp", "armor" } },
    { name = "Restoration",   tags = { "healing", "int", "mp5", "spi" } },
  },
  MAGE = {
    { name = "Arcane",        tags = { "spell", "int", "mp5" } },                -- *
    { name = "Fire",          tags = { "spell", "fire", "int" } },
    { name = "Frost",         tags = { "spell", "frost", "int" } },
  },
  WARLOCK = {
    { name = "Affliction",    tags = { "shadow", "spell", "int" } },
    { name = "Demonology",    tags = { "shadow", "spell", "fire", "int" } },
    { name = "Destruction",   tags = { "shadow", "spell", "fire", "int" } },
  },
  PRIEST = {
    { name = "Discipline",    tags = { "healing", "int", "mp5", "spi" } },
    { name = "Holy",          tags = { "healing", "int", "spi", "mp5" } },
    { name = "Shadow",        tags = { "shadow", "spell", "int", "mp5" } },
  },
}

for _, tags in pairs(ns.ClassTags) do
  for _, t in ipairs(everyone) do tags[#tags + 1] = t end
end
