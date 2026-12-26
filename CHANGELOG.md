# Changelog

## OctoWoW Forever adaptation (2026-12-26)

- Added `Octo.lua` with OctoWoW / Turtle items missing from the original, first 48 from Consumes Manager 2.2.0 (Horyoshi).
- Added the three concoctions: Emerald Mongoose, Arcane Giant, Dreamwater.
- Added more from the OctoWoW database: Greater Frost Power, Bloodkelp Elixir of Dodging, water breathing and water walking elixirs, Rapid Growth, Noggenfogger, Fluidity, the Warsong potions and the healthstones.
- Items that only exist in Forever (item ID 200000 and up, mage scrolls included) are left out.
- `Core.lua`: loads the OctoWoW items and reads missing buff spells from the client.
- Not tested in game yet.

## Original releases (Doug Mansell)

### Consumables Manager 1.4.1

- Clicking a missing group buff now really asks your party or raid for it. In 1.4.0 the click got as far as "You asked a moment ago" but no line went out (out of combat).

### Consumables Manager 1.4.0

**Group buffs**
- In a party or raid, the buffs other players cast on you show when they're missing or running low, but only when someone in the group can cast them. No priest in the raid, no Fortitude. You count too, so a mage sees their own Arcane Intellect.
- **Paladin blessings in your order.** Each paladin gives you one blessing, so with two paladins you look for the first two blessings you've ticked. Put Kings, Wisdom and Might in the order you want with the arrows; unticked ones drop to the bottom and never show.
- **Pick what you want:** Power Word: Fortitude, Divine Spirit, Shadow Protection, Mark of the Wild, Thorns, Arcane Intellect, Amplify Magic, Dampen Magic. Shadow Protection, Thorns, Amplify and Dampen start unticked. Prayer of Fortitude, Gift of the Wild, Arcane Brilliance and the Greater Blessings count for the plain ones.
- Divine Spirit is a talent, so it only shows once a priest in your group has cast it on someone.
- **Click one to ask for it.** Clicking a missing group buff asks your party or raid in chat for every group buff you're missing ("Could I get Mark of the Wild and Arcane Intellect, please?"). The button sends it the way a macro of your own would. After a click it waits 20 seconds before it asks again (in a fight it can't, so each click asks). You can turn it off.
- **Only count people in your zone** (on to start): a priest still in Orgrimmar doesn't make Fortitude show. Offline players never count.
- They're on the elixirs and buffs bar after your items (or in the reminder panel with it), or on a bar of their own. **Move** under **Show them on** puts the bars where you want. With the kit button they sit by the kit, over the items' buttons. The minimap icon's count includes them.
- Their settings are for every set and character, on a page of their own in the settings window: **Group buffs**, under GROUP in the list. Also `/cm group`. The page shows who's in your group right now and what you'd see.
- `/cm check` lists the group buffs it's looking for and who it counted.

### Consumables Manager 1.3.0

**Just a minimap icon, if you like**
- A new setting, **Show as** (on the settings' General page): **Minimap icon** or **Kit button**. New installs start with the minimap icon. If you already had the addon, you keep the kit button until you change it.
- With the minimap icon there's no button to find room for and no status pips. The icon shows how many buffs are missing or running low. Left-click it for the settings, right-click for the menu.
- The minimap icon has the usual gold ring, like other addons' icons.
- What needs using shows on a bar of its own, and it's gone when there's nothing to do. Or put it in the reminder panel with your kits' reminders.
- Your set's combat potions have their own bar, which you can turn off.
- **Move the bars**, in the icon's menu, puts them where you want, as rows or columns.

**Sets are in the settings window now**
- One window for setting things up: your sets and **When sets are used** are at the top of the settings window's list, over the kit's own settings. The kit's Sets button, the right-click menu and /cm sets open it at the set you're using.
- Shop & Prep is still a window of its own, so it fits beside the bank or the auction house. It has an **Edit set** button, and each set's page has a **Shop & Prep** button.
- Rename, Duplicate and Delete are under **More...** on a set's page.
- In the kit's right-click menu, **Sets...** is next to Settings, under the line. Keep status pips out is gone from the menu: it's in the settings, under Reminders, and the gold stud by the pips still does it.
- **Switch sets by where you are** is with the rules, under When sets are used.

**Fixed**
- **Shop & Prep: Bring stays at what you set.** The list re-sorted as you clicked + or -: once an item's Bring passed what's in your bags or bank, its row jumped away, and your next clicks changed a different item. Rows now stay put until you reopen the window, pick another set or filter, or open or close the bank or auction house.
- Shop & Prep stays on the set it opened with, even if the kit switches sets while it's open (flagging for PvP, say).
- Shop & Prep's footer now shows just the cost to buy what you're short of.
- **The kit no longer gets stuck to your mouse when a fight starts.** If you were dragging the kit just as combat began, it stayed attached to the mouse and took every click, so you couldn't click your spells or anything else until you reloaded. Now the kit drops where it is as the fight starts. The same goes for the pin that holds several kits together.
- The level-up notice no longer counts another class's items (a mage at 28 was told about the Lesser Firestone).
- A weapon buff no longer shows as up because its enchant has the same icon as another kind's (several imbue scrolls share icons): those go by the enchant alone.

**Reminders**
- **Mute reminders in inns/cities**, as the other kits have: a new setting under Reminders, off to start. With it on, nothing pops out or glows on the closed kit, and the missing count goes away, while you're resting. It all comes back as you leave. Open the kit and everything is there as usual, and status pips you keep out stay out.
- Snoozing reminders now hides the "more waiting" line by the closed kit too.

**Weapon buffs**
- Oils are used from the one with the fewest charges left. With a 4-charge and a 5-charge Wizard Oil in your bags, the 4-charge one goes first, so you don't end up with a bag full of 1- and 2-charge oils. Oils with the same charges, and stones, still go in bag order.
- When an oil runs out, the button moves on to the next one (after the fight, if you're in one).

**Mage scrolls** (mages only), under **Other**: the deciphered scrolls from Comprehension, Forever's new mage skill.
- **Familiars**: Rat, Frog and Cat, an hour of Intellect each. One at a time, so any familiar you have out counts.
- **Staff Imbues** (Lesser Flame, Flame and Greater Flame; Frost and Greater Frost; Baleflame, Balefrost, Striking, Accuracy, Quickening and Precision), **Dagger Imbues** (Chillknife, Iceknife, Manablade) and **Sword Imbues** (Spark). They go on a weapon like an oil: click for your main hand, right-click for your off hand. A higher rank of the same imbue counts for a lower one.
- **Scrolls of Comprehension**: +15 Comprehension for an hour, for reading harder scrolls. It has a buff type of its own, Comprehension skill, on for mages.
- **Used when needed**, kept under the kit like combat potions and counted in Shop & Prep: **Minor Evocation**, **Cryoblast Scrolls** (Cryoblast and Greater Cryoblast), **Confuse Beast**, **Rebuke Elemental** and **Khadgar's Unlocking**.
- Left out: Scroll of the Saber, of the Blade and of Wit (each turns a weapon into another, once), and Scroll of Imbue Spellbreak, which has no data of its own yet.
- A set never gets scrolls when it's filled for you: tick the ones you want.

**Headmaster's Charge**, under **Other**: the Scholomance staff's +20 Intellect for your party, 15 minutes. It gets a pip and a reminder like any buff, and it's up whoever used theirs on you.
- It counts while you're wearing it as well as in your bags, and Shop & Prep wants just one.
- It has to be equipped to use: clicking it in your bags equips it, and the next click uses it.
- No auction house search for it (it's bind on pickup), and a filled set doesn't take it.

**From the shared kit code** (now Kit Core v45 and Kit Dock v30, were v35 and v28)
- The kit remembers whether you left it open: open when you log out or reload, it opens again when you're back. It's saved per character.
- A kit in a tuck box opens and closes in combat too, where it sits in the box.
- A kit's buttons keep the same order in a tuck box's row every time.
- **Close the kit by itself** (off to start), on the settings' General page: the open kit closes a set time after the mouse leaves it.
- The settings pages are regrouped.
