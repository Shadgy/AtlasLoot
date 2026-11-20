# AtlasLoot OctoWoW Edition

This fork targets the OctoWoW 1.12 client. Version 4.2.8 is based on [AtlasLoot TW
4.2.0](https://github.com/Otari98/AtlasLoot/tree/841b232c56d92bc45c600b1e57c508d47066b28a).

Extract the `AtlasLoot` folder into `Interface/AddOns`. If AtlasLoot is already
installed, back up its folder and use this version in its place. The addon keeps
the same folder name, settings and bookmarks.

To add the fork in OctoLauncher, use the repository URL
<https://github.com/Shadgy/AtlasLoot>.

## Item variants in 4.2.8

Search groups verified same-stat variants under one result. Click the result to
choose the exact item and open its loot or set page. Each variant retains its
own ID, set bonuses, and source, including in saved wish lists and build codes.

## Set bonuses in 4.2.7

AtlasLoot fills in missing set bonus sections in item tooltips. Each supplement
identifies its source. Item IDs distinguish variants such as the tank and healer
sets from Ahn'Qiraj. When the game supplies its own set bonus section, it takes
precedence.

To rebuild the set preview data, use `mpyq` to read the OctoWoW client archives.
The set exporter also accepts parsed OctoWoW database records for membership and
bonus descriptions.

```text
python tools/extract_octo_item_sets.py PATH_TO_CLIENT_DATA PATH_TO_CLIENT_SETS_JSON
python tools/export_item_set_previews.py PATH_TO_SQLITE --lua PATH_TO_LUA_5_0 --client-sets PATH_TO_CLIENT_SETS_JSON
```

## Item previews in 4.2.6

When the game client has no item tooltip, AtlasLoot can show its catalog name,
slot, source and recorded drop rate. Phase labels refer to the selected raid
source on the [OctoWoW roadmap](https://octowow.st/roadmap). The native tooltip
shows the item's stats once the client returns them. When there are no client
stats, matching equipment from phased raids can show a stat preview from the
Tortoise-WoW snapshot used by AshenBuilds. The tooltip labels these figures as
archived and unverified for OctoWoW.

To regenerate the preview table from the recorded SQLite snapshot, run
`python tools/export_item_stat_previews.py PATH_TO_SQLITE --lua PATH_TO_LUA_5_0`.

## OctoWoW data in 4.2.4

- Added audited loot from raids, dungeon bosses, chests and regular enemies.
  **Hexxer's Ward** (`83005`) is listed under Jin'do as a quest objective.
- Expanded the **OctoWoW** menu with quest and challenge rewards, recipe and
  vendor sources, seasonal rewards and world drops.
- Global Search includes individual pieces inside set menus. Selecting a result
  from a set opens its source menu and expands the matching set.

## Blackwing Lair in 4.2.3

- Broodlord Lashlayer drops Elementium Sharpening Stone and Chromaggus drops
  Pristine Chromatic Scale, each at 25%. [Broodlord](https://octowow.st/db/?npc=12017)
  · [Chromaggus](https://octowow.st/db/?npc=14020).
- Nefarian's **Additional Loot** page lists five gem sacks at 20% each and
  three conditional drops. [Nefarian](https://octowow.st/db/?npc=11583)
  · [Nefarius's Corruption](https://octowow.st/db/?quest=8730)
  · [Scythe of the Goddess](https://octowow.st/db/?quest=41067).

## OctoWoW data in 4.2.2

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

- **OctoWoW → Capy DB References** lists Field Medic's Band, which can also be
  found with Search. Its tooltip marks Skirmisher's Cache as a Capy-only
  acquisition lead with no confirmed OctoWoW source. The note stays visible
  when source tooltips are turned off. [Capy item page](https://database.capycraft.io/item/33218)
  · [OctoWoW item page](https://octowow.st/db/?item=33218).

The catalog uses the AshenBuilds Octo item audit and the server's quest reward
records. The Capy reference is kept on its own page outside the verified loot
tables.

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
