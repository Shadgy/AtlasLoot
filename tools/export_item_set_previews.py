#!/usr/bin/env python3
"""Export tooltip membership and bonuses for AtlasLoot items in a Tortoise-WoW snapshot."""

import argparse
from collections import Counter, defaultdict
from functools import lru_cache
import hashlib
import json
from pathlib import Path
import re
import sqlite3

from export_item_stat_previews import (
    ADDON, CATALOG_LUA_LOADER, normalize_name, run_catalog, spell_description,
)


CATALOG_LUA = CATALOG_LUA_LOADER + r'''
local items = {}
local function record(id, name)
    if type(id) ~= "number" or id <= 0 then return end
    items[id] = items[id] or {}
    if type(name) == "string" then
        name = string.gsub(name, "=q%d+=", "")
        name = string.gsub(name, "=ds=", "")
        name = string.gsub(name, "[\r\n\t]", " ")
        if name ~= "" then items[id][name] = true end
    end
end

local crafts = GetSpellInfoAtlasLootDB.craftspells
for _, category in pairs(AtlasLoot_Data) do
    if type(category) == "table" then
        for _, rows in pairs(category) do
            if type(rows) == "table" then
                for _, row in ipairs(rows) do
                    if type(row) == "number" then
                        record(row)
                    elseif type(row) == "table" then
                        record(row[2], row[4])
                        if type(row[2]) == "string" and crafts then
                            local _, _, spell = string.find(row[2], "^s(%d+)$")
                            local craft = crafts[tonumber(spell)]
                            if craft then record(tonumber(craft.craftItem), craft.name) end
                        end
                        if type(row[8]) == "table" then
                            for _, group in ipairs(row[8]) do
                                if type(group) == "table" then
                                    for _, id in ipairs(group) do record(id) end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

for id, info in pairs(AtlasLoot.SetItemNames or {}) do
    if items[id] then record(id, info[1]) end
end
for id, names in pairs(items) do
    if not next(names) then names[""] = true end
    for name in pairs(names) do io.write(id, "\t", name, "\n") end
end
'''

UNAVAILABLE_BONUS = "Set bonus details are unavailable in the archive."
UNAVAILABLE_OCTO_BONUS = "Set bonus details are unavailable."
MALFORMED_PUBLIC_TEXT = re.compile(
    r"\b0(?:\.0+)?% chance\b|\b(?:0|\d{3,}) (?:stacks|times)\b|"
    r"\bstacks up to 0\b|\bfor -?0(?:\.0+)? sec\b", re.IGNORECASE,
)


def indexed_items(lua):
    found = defaultdict(set)
    for line in run_catalog(lua, CATALOG_LUA).splitlines():
        item, name = line.split("\t", 1)
        found[int(item)].add(normalize_name(name))
    return found


def filtered_members(db, indexed):
    visible_by_set = defaultdict(list)
    included = {}
    unmatched = []
    for item, title, set_id in db.execute(
        "SELECT entry, name, set_id FROM items WHERE set_id > 0 AND COALESCE(hidden, 0) = 0 ORDER BY entry"
    ):
        visible_by_set[set_id].append(item)
        if item not in indexed:
            continue
        names = indexed[item]
        if normalize_name(title) in names:
            included[item] = set_id
        else:
            unmatched.append((item, title, set_id, sorted(names)))
    return visible_by_set, included, unmatched


def read_sets(path):
    if not path:
        return {}
    data = json.loads(path.read_text(encoding="utf-8"))
    for row in data["sets"].values():
        row["items"] = tuple(sorted(set(row.get("items", row.get("pieces", []))) - {0}))
    return {int(set_id): row for set_id, row in data["sets"].items()}


def merge_membership(indexed, archive_members, archive_matches, client, official):
    # Public OctoWoW lists the exact member IDs even for items that are
    # currently phase locked. The client can supply memberships absent there.
    membership = {set_id: client[set_id]["items"] for set_id in client}
    membership.update((set_id, row["items"]) for set_id, row in official.items())
    if not membership:
        return archive_members, archive_matches, []

    sources = defaultdict(set)
    for set_id, items in membership.items():
        for item in items:
            if item in indexed:
                sources[item].add(set_id)
    included = {item: next(iter(sets)) for item, sets in sources.items() if len(sets) == 1}
    conflicts = [(item, sorted(sets)) for item, sets in sources.items() if len(sets) != 1]
    return membership, included, conflicts


def set_previews(db, visible_by_set, included, client, official, official_details):
    wanted = set(included.values())
    archive_names = dict(db.execute("SELECT id, name FROM item_sets WHERE name <> ''"))
    archive_bonuses = defaultdict(list)
    omitted = []

    @lru_cache(maxsize=None)
    def lookup_spell(spell_id):
        return db.execute("SELECT * FROM spells WHERE entry = ?", (spell_id,)).fetchone()

    for set_id, threshold, spell_id in db.execute(
        "SELECT DISTINCT setid, threshold, spell FROM item_set_bonus ORDER BY setid, threshold, spell"
    ):
        if set_id in wanted and threshold and threshold > 0:
            archive_bonuses[set_id].append((threshold, spell_id, None))

    sets = {}
    for set_id in sorted(wanted):
        members = tuple(visible_by_set[set_id])
        public = official_details.get(set_id, {})
        native = client.get(set_id, {})
        public_list = official.get(set_id, {})
        name = public_list.get("name") or native.get("name") or archive_names.get(set_id)
        if not name:
            continue
        if public.get("items") == members and public.get("bonuses"):
            raw_bonuses = public["bonuses"]
            source = "octo"
        elif native.get("bonuses"):
            raw_bonuses = native["bonuses"]
            source = "client"
        else:
            raw_bonuses = archive_bonuses[set_id]
            source = "archive"
        bonuses = []
        complete = True
        native_text = {(threshold, spell_id): text for threshold, spell_id, text in native.get("bonuses", [])}
        for threshold, spell_id, details in sorted(raw_bonuses, key=lambda row: (row[0], row[1])):
            if not threshold or threshold < 1:
                continue
            if source == "octo" and (not details or "$" in details or MALFORMED_PUBLIC_TEXT.search(details)):
                details = native_text.get((threshold, spell_id))
            if not details and source == "archive":
                spell = lookup_spell(spell_id)
                details = spell_description(spell, lookup_spell) if spell else None
            if not details or "$" in details:
                omitted.append((set_id, threshold, spell_id))
                complete = False
                details = UNAVAILABLE_BONUS if source == "archive" else UNAVAILABLE_OCTO_BONUS
            if (threshold, details) not in bonuses:
                bonuses.append((threshold, details))
        if bonuses:
            sets[set_id] = (name, len(members), bonuses, source, complete and source != "archive")
    return sets, omitted


def lua_string(text):
    return json.dumps(text, ensure_ascii=False)


def write_previews(output, snapshot, sets, included):
    with output.open("w", encoding="utf-8", newline="\n") as out:
        out.write("-- Generated by tools/export_item_set_previews.py.\n")
        out.write("-- OctoWoW set sources: https://octowow.st/db/?itemsets and installed client data.\n")
        out.write(f"-- Reference Tortoise-WoW SQLite SHA-256: {snapshot}\n")
        out.write("-- Bonus rows hold a piece threshold and description.\n")
        out.write("AtlasLoot.ItemSetPreviews = {\n")
        for set_id, (name, size, bonuses, source, verified) in sets.items():
            confirmation = ", verified = true" if verified else ""
            source_link = f" -- https://octowow.st/db/?itemset={set_id}" if source == "octo" else ""
            out.write(f"    [{set_id}] = {{ name = {lua_string(name)}, size = {size}, source = {lua_string(source)}"
                      f"{confirmation}, bonuses = {{{source_link}\n")
            for threshold, description in bonuses:
                out.write(f"        {{ {threshold}, {lua_string(description)} }},\n")
            out.write("    } },\n")
        out.write("}\n\nAtlasLoot.ItemToPreviewSet = {\n")
        indexes = [f"[{item}] = {set_id}" for item, set_id in included.items() if set_id in sets]
        for start in range(0, len(indexes), 6):
            out.write("    " + ", ".join(indexes[start:start + 6]) + ",\n")
        out.write("}\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path, help="Local Tortoise-WoW SQLite snapshot")
    parser.add_argument("--lua", default="lua", help="Path to Lua 5.0 executable")
    parser.add_argument("--output", type=Path, default=ADDON / "Database" / "OctoItemSetPreviews.lua")
    parser.add_argument("--audit", type=Path, help="Optional file for unmatched items and unresolved effects")
    parser.add_argument("--client-sets", type=Path, help="Extracted OctoWoW set IDs, pieces, and bonus data")
    parser.add_argument("--official-membership", type=Path, help="Parsed public OctoWoW itemsets list")
    parser.add_argument("--official-details", type=Path, action="append", default=[],
                        help="Parsed public OctoWoW itemset pages with bonus descriptions (repeatable)")
    args = parser.parse_args()
    indexed = indexed_items(args.lua)
    client = read_sets(args.client_sets)
    official = read_sets(args.official_membership)
    official_details = {}
    for path in args.official_details:
        official_details.update(read_sets(path))
    with sqlite3.connect(args.database.resolve().as_uri() + "?mode=ro", uri=True) as db:
        db.row_factory = sqlite3.Row
        archive_members, archive_matches, unmatched = filtered_members(db, indexed)
        all_members, included, conflicts = merge_membership(indexed, archive_members, archive_matches, client, official)
        sets, unparsed = set_previews(db, all_members, included, client, official, official_details)
    snapshot = hashlib.sha256()
    with args.database.open("rb") as file:
        for block in iter(lambda: file.read(1024 * 1024), b""):
            snapshot.update(block)
    write_previews(args.output, snapshot.hexdigest(), sets, included)
    mapping_count = sum(set_id in sets for set_id in included.values())
    print(f"Indexed {len(indexed)} AtlasLoot items. Exported {mapping_count} items in {len(sets)} sets.")
    print(f"{len(unmatched)} set items lack a matching catalog name. {len(unparsed)} bonus descriptions are unresolved.")
    print(f"Set sources: {dict(Counter(entry[3] for entry in sets.values()))}. Verified: {sum(entry[4] for entry in sets.values())}.")
    if args.audit:
        audit = {
            "nameIssues": unmatched,
            "membershipConflicts": conflicts,
            "noBonuses": sorted(set(included.values()) - sets.keys()),
            "unresolvedBonuses": unparsed,
        }
        args.audit.write_text(json.dumps(audit, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
