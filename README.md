<!-- export-addons-octowow -->
# Consumables Manager — OctoWoW Forever

Consumables Manager keeps track of your elixirs, flasks, food and weapon buffs: what is up, what is running low, what has run out, and what to buy or take from the bank.

Target client: OctoWoW Forever (interface 16001).

> **Private repository, personal use.** The addon is by Doug Mansell (Shuklock, CurseForge project 1797669) and is **All Rights Reserved** (see `LICENSE`). Do not redistribute it or make this repository public without the author's permission.

## How it works

1. You build **sets** of consumables (per spec, raid or situation). The addon can switch set depending on where you are.
2. It watches your buffs and weapon enchants and shows what is missing or running low, on a minimap icon or a kit button.
3. Clicking a missing entry uses the item. Combat potions sit on their own bar and are only counted.
4. **Shop & Prep** lists what to bring, from your bank or the auction house (Auctionator optional).
5. In a group, it can show the group buffs you are missing and ask for them in chat.

While the client hides your buffs (in a fight, a dungeon or a raid), it goes by what it last saw and what it sees you use.

## OctoWoW changes

- `Octo.lua` adds OctoWoW / Turtle items: elixirs, concoctions, jujus, potions, healthstones, explosives, food, drinks and rogue poisons.
- Items that only exist in Blizzard's Forever data (item ID 200000 and up, mage scrolls included) are ignored. The test is in `AddItem` in `Core.lua`.
- When `Octo.lua` gives no buff spell ID, the client is asked for the item's Use spell.
- Item lists come from Consumes Manager 2.2.0 by Horyoshi and from the OctoWoW and Turtle WoW databases. Required levels are approximate.

**Not tested in game yet:** buff detection for the added items.

## Commands

`/cm` (also `/consumables`, `/bk`)

| Command | Effect |
|---|---|
| `/cm sets` | Your sets, in the settings window |
| `/cm group` | Which group buffs to look for |
| `/cm prep` or `/cm shop` | Shop & Prep |
| `/cm set <name>` | Switch to a set |
| `/cm check` | Show what the addon sees on you |

## Installation

1. On GitHub, use **Code → Download ZIP** and unzip it.
2. Copy `ConsumablesManager` into `_forever_\Interface\AddOns` inside your game folder.
3. Restart the game completely (a `/reload` is not enough for new files).
