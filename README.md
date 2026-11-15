# AtlasLoot OctoWoW Edition

This fork targets the OctoWoW 1.12 client. Version 4.2.1 is based on [AtlasLoot TW
4.2.0](https://github.com/Otari98/AtlasLoot/tree/841b232c56d92bc45c600b1e57c508d47066b28a).

Extract the `AtlasLoot` folder into `Interface/AddOns`. If AtlasLoot is already
installed, back up its folder and use this version in its place. The addon keeps
the same folder name, settings and bookmarks.

## OctoWoW data in 4.2.1

- **Dungeons & Raids → Quest Rewards** lists 79 pieces of equipment across
  Frostmane Hollow, Blackfathom Deeps, Windhorn Canyon, Dragonmaw Retreat,
  The Crescent Grove, Stormwrought Ruins, Hateforge Quarry and Stormwind Vault.
  Select the dungeon, then open **Quest Rewards** in its loot-page dropdown.
  The page includes faction, class where applicable, minimum quest level and
  reward choices. Quest IDs in `Database/OctoQuestRewards.lua` refer to the
  [OctoWoW database](https://octowow.st/db/).
- **OctoWoW → Challenge Rewards** lists Bokken and both Ring of Friendship
  variants. The ring cooldown and upgrade are documented in the [OctoWoW
  challenge guide](https://octowow.st/index.php/challenges). The level-60 item
  ID comes from the Octo client cache. The Bokken starting route is based on
  [Octo player reports](https://octowow.st/forum/viewtopic.php?p=8002).
- **OctoWoW → Vendor Items** lists Simple Katana and three example vendors.
  Source tooltips also identify the vendors for the two Shen'dralar recipes
  and nine existing reputation items. [Simple Katana](https://octowow.st/db/?item=90053)
  · [Shen'dralar Provisioner](https://octowow.st/db/?npc=14371)
  · [Elisandra Spellbinder](https://octowow.st/db/?npc=80945).

The catalog uses the AshenBuilds Octo item audit and the server's quest reward
records. Items with an unresolved Octo acquisition route remain outside this
update.

Run the offline integration checks from the source checkout with Lua 5.0.3.

```text
lua tests/octowow.lua
```

## Upstream overview
AtlasLoot Turtle WoW Edition allows you to view loot from bosses/ enchants/ crafted items/ reputation rewards/ PvP rewards in game!
## Features of this fork
 - Option to show source and drop rate on item tooltips.
 - All professions sorted by slot/purpose.
 - New menus for dungeons/raids and world bosses.
 - Reworked menus for crafting/reputations/collections/pvp.
 - Reworked dropdown menus.
 - Keybinds, and many bugfixes.

## Recommended addons to use with AtlasLoot
  - [Atlas](https://github.com/Otari98/Atlas)
  - [AtlasQuest](https://github.com/Otari98/AtlasQuest)

## Preview
![123](https://github.com/user-attachments/assets/69f48fbf-c9a0-42d6-a907-24b7f2f1d81c)




![2222](https://github.com/user-attachments/assets/a7d86059-0b1d-461a-aab1-e0aef0863cad)




![333](https://github.com/user-attachments/assets/1d3164bf-438a-4268-85c4-35782e59ec46)
# Thanks to original author and all contributors
 - Daviesh (original author)
 - Pompa (Turtle WoW World Bosses)
 - Xerron (Turtle WoW World Bosses)
 - Gurky (Turtle WoW 1.16/1.16.1 Dungeons)
 - Shagu (pfUI update code)
 - Lexie (Turtle WoW fixes/updates)
 - Otari (overhaul/revamp, menu changes, bugfixes/updates)
