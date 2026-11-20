#!/usr/bin/env python3
"""Build English item previews for phased AtlasLoot gear from Tortoise-WoW SQLite."""

import argparse
from collections import Counter, defaultdict
from functools import lru_cache
import hashlib
import json
from pathlib import Path
import re
import sqlite3
import subprocess
import tempfile
import unicodedata


ADDON = Path(__file__).resolve().parents[1]
CATALOG_LUA_LOADER = r'''
AtlasLoot = {L = setmetatable({}, {__index = function(_, key) return key end})}
AtlasLoot_Data = {}
RED_FONT_COLOR_CODE = "|cffff2020"
GREEN_FONT_COLOR_CODE = "|cff00ff00"
format = string.format
ITEM_SPELL_CHARGES_P1 = "%d Charges"
ITEM_RANDOM_ENCHANT = "Random Enchantment"

for line in io.lines("AtlasLoot.toc") do
    local path = string.gsub(line, "%s+$", "")
    if string.find(path, "^Database\\.*%.lua$")
        and path ~= "Database\\OctoItemStatPreviews.lua" and path ~= "Database\\OctoItemSetPreviews.lua" then
        path = string.gsub(path, "\\", "/")
        local file = assert(io.open(path, "rb"))
        local source = file:read("*a")
        file:close()
        if string.sub(source, 1, 3) == "\239\187\191" then source = string.sub(source, 4) end
        assert(loadstring(source, "@"..path))()
    end
end
'''

CATALOG_LUA = CATALOG_LUA_LOADER + r'''
local phased, allNames, phaseNames = {}, {}, {}
local function rememberName(names, id, text)
    if type(text) ~= "string" then return end
    local name = string.gsub(text, "^=q%d+=", "")
    if name == "" then return end
    names[id] = names[id] or {}
    names[id][name] = true
end

local function visit(page, id, text)
    if type(id) ~= "number" or id <= 0 then return end
    rememberName(allNames, id, text)
    local phase = AtlasLoot.GetOctoLootPhase(page, id)
    if not phase then return end
    phased[id] = phased[id] or {}
    phased[id][phase] = true
    rememberName(phaseNames, id, text)
end

for _, category in pairs(AtlasLoot_Data) do
    for page, rows in pairs(category) do
        if type(rows) == "table" then
            for _, row in ipairs(rows) do
                if type(row) == "number" then
                    visit(page, row)
                elseif type(row) == "table" then
                    visit(page, row[2], row[4])
                    if type(row[8]) == "table" then
                        for _, group in ipairs(row[8]) do
                            for _, id in ipairs(group) do visit(page, id) end
                        end
                    end
                end
            end
        end
    end
end

for id, metadata in pairs(AtlasLoot.SetItemNames or {}) do
    rememberName(allNames, id, metadata[1])
end
for id, phases in pairs(phased) do
    for phase in pairs(phases) do
        for name in pairs(phaseNames[id] or allNames[id] or {[""] = true}) do
            local cleanName = string.gsub(name, "[\r\n\t]", " ")
            io.write(id, "\t", phase, "\t", cleanName, "\n")
        end
    end
end
'''

NORMAL, EFFECT, FLAVOR = 1, 2, 3
BINDING = {1: "Binds when picked up", 2: "Binds when equipped", 3: "Binds when used"}
ITEM_STATS = {0: "Mana", 1: "Health", 3: "Agility", 4: "Strength", 5: "Intellect", 6: "Spirit", 7: "Stamina"}
SCHOOLS = ("Physical", "Holy", "Fire", "Nature", "Frost", "Shadow", "Arcane")
RESISTANCES = dict(zip(("holy_res", "fire_res", "nature_res", "frost_res", "shadow_res", "arcane_res"), SCHOOLS[1:]))
CLASS_NAMES = {1: "Warrior", 2: "Paladin", 4: "Hunter", 8: "Rogue", 16: "Priest", 64: "Shaman", 128: "Mage", 256: "Warlock", 1024: "Druid"}
SKILL_NAMES = {164: "Blacksmithing", 165: "Leatherworking", 171: "Alchemy", 185: "Cooking", 197: "Tailoring", 202: "Engineering", 333: "Enchanting", 356: "Fishing", 755: "Jewelcrafting"}
REPUTATION = ("Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted")
TRIGGER_NAMES = {0: "Use", 1: "Equip", 2: "Chance on hit"}
SPELL_TOKEN = re.compile(r"\$(?:(?P<operator>[*/])(?P<scale>\d+);)?(?P<ref>\d+)?(?P<type>[sSmMatod])(?P<effect>[123])?(?![a-zA-Z0-9])")


def run_catalog(lua, script):
    with tempfile.TemporaryDirectory() as directory:
        loader = Path(directory) / "read_catalog.lua"
        loader.write_text(script, encoding="utf-8")
        result = subprocess.run([lua, str(loader)], cwd=ADDON, capture_output=True, encoding="utf-8")
        if result.returncode:
            raise RuntimeError(result.stderr.strip())
    return result.stdout


def catalog_items(lua):
    names, phases = defaultdict(set), defaultdict(set)
    for line in run_catalog(lua, CATALOG_LUA).splitlines():
        item, phase, name = line.split("\t", 2)
        names[int(item)].add(normalize_name(name))
        phases[int(item)].add(int(phase))
    return names, phases


def normalize_name(value):
    value = unicodedata.normalize("NFKC", value).replace("’", "'")
    return " ".join(value.split()).casefold()


def text_block(value):
    return " ".join(value.split())


def number(value):
    return f"{value:g}"


def duration(seconds):
    minutes, seconds = divmod(seconds, 60)
    if minutes:
        return f"{minutes:g} min {seconds:g} sec" if seconds else f"{minutes:g} min"
    return f"{seconds:g} sec"


def spell_description(row, lookup_spell):
    template = row["description"] or row["auraDescription"]
    if not template:
        return None

    def resolve(match):
        spell = lookup_spell(int(match["ref"])) if match["ref"] else row
        if not spell:
            return match[0]
        effect = match["effect"]
        kind = match["type"]
        duration_ms = spell["duration_ms"] or 0
        if kind == "d" and not effect and duration_ms > 0:
            return duration(duration_ms / 1000)
        if not effect:
            return match[0]
        start, die = spell[f"s{effect}"], spell[f"d{effect}"]
        end = start + (die - 1) if die and die > 1 else start
        if kind in ("a", "t", "o"):
            effects = json.loads(spell["effects"] or "[]")
            data = next((record for record in effects if record.get("i") == int(effect)), {})
            radius, period = data.get("radius"), data.get("period")
            if kind == "a" and radius is not None:
                return number(radius)
            if kind == "t" and period:
                return number(period / 1000)
            if kind == "o" and period and duration_ms > 0 and duration_ms % period == 0:
                start, end = start * (duration_ms // period), end * (duration_ms // period)
            else:
                return match[0]
        if kind == "M":
            start = end
        elif kind == "m":
            end = start
        scale = int(match["scale"] or 1)
        if match["operator"] == "/" and scale:
            start, end = start / scale, end / scale
        elif match["operator"] == "*":
            start, end = start * scale, end * scale
        return number(start) if start == end else f"{number(start)} to {number(end)}"

    text = SPELL_TOKEN.sub(resolve, template)
    if row["proc_chance"] and 0 < row["proc_chance"] <= 100:
        text = re.sub(r"\$h(?![A-Za-z0-9])", str(row["proc_chance"]), text)
    text = re.sub(r"\|n", " ", text)
    return text_block(text) if "$" not in text else None


def item_lines(item, lookup_spell, lookup_faction, omitted):
    lines = []

    def add(text, style=NORMAL):
        if text and (style, text) not in lines:
            lines.append((style, text))

    add(BINDING.get(item["bonding"]))
    if item["max_count"] == 1:
        add("Unique")
    elif item["max_count"] > 1:
        add(f"Unique ({item['max_count']})")
    if item["armor"] > 0:
        add(f"{item['armor']} Armor")
    if item["block"] > 0:
        add(f"{item['block']} Block")

    if item["class"] == 2:
        speed = item["delay"] / 1000
        average_damage = 0
        for index in range(1, 6):
            low, high = item[f"dmg_min{index}"], item[f"dmg_max{index}"]
            if not high:
                continue
            school = item[f"dmg_type{index}"]
            detail = f"{number(low)} - {number(high)}"
            if school and school < len(SCHOOLS):
                detail += f" {SCHOOLS[school]}"
            detail += " Damage"
            if index == 1 and speed:
                detail += f"   Speed {speed:.2f}"
            add(detail)
            average_damage += (low + high) / 2
        if average_damage and speed:
            add(f"({average_damage / speed:.1f} damage per second)")

    for index in range(1, 11):
        stat = ITEM_STATS.get(item[f"stat_type{index}"])
        value = item[f"stat_value{index}"]
        if stat and value:
            add(f"{value:+d} {stat}")
    for field, school in RESISTANCES.items():
        if item[field]:
            add(f"{item[field]:+d} {school} Resistance")

    if item["max_durability"]:
        add(f"Durability {item['max_durability']} / {item['max_durability']}")
    allowed_classes = [name for mask, name in CLASS_NAMES.items() if item["allowable_class"] & mask]
    if allowed_classes and len(allowed_classes) < len(CLASS_NAMES):
        add("Classes: " + ", ".join(allowed_classes))
    if item["required_level"] > 0:
        add(f"Requires Level {item['required_level']}")
    skill = SKILL_NAMES.get(item["required_skill"])
    if skill:
        rank = item["required_skill_rank"]
        add(f"Requires {skill} ({rank})" if rank else f"Requires {skill}")
    if item["required_spell"]:
        spell = lookup_spell(item["required_spell"])
        if spell and spell["name"]:
            add(f"Requires {spell['name']}")
    reputation_rank = item["required_reputation_rank"]
    if item["required_reputation_faction"] and 0 <= reputation_rank < len(REPUTATION):
        faction = lookup_faction(item["required_reputation_faction"])
        if faction:
            add(f"Requires {faction} - {REPUTATION[reputation_rank]}")

    missing_effect = False
    for index in range(1, 6):
        spell_id = item[f"spellid_{index}"]
        trigger = TRIGGER_NAMES.get(item[f"spelltrigger_{index}"])
        if spell_id <= 0 or not trigger:
            continue
        spell = lookup_spell(spell_id)
        effect = spell_description(spell, lookup_spell) if spell else None
        if effect:
            cooldown = item[f"spellcooldown_{index}"]
            if cooldown == -1:
                cooldown = spell["cooldown_ms"] or 0
            if trigger == "Use" and cooldown > 0:
                effect += f" ({duration(cooldown / 1000)} Cooldown)"
            add(f"{trigger}: {effect}", EFFECT)
        else:
            omitted.add(spell_id)
            missing_effect = True
    if missing_effect:
        add("Some effect details are unavailable in the archive.")
    if item["description"]:
        add('"' + text_block(item["description"]) + '"', FLAVOR)
    return lines


def write_previews(database, output, lua):
    catalog, phases = catalog_items(lua)
    matched = Counter()
    skipped = Counter()
    omitted_spells = set()
    entries = []
    with sqlite3.connect(database.resolve().as_uri() + "?mode=ro", uri=True) as db:
        db.row_factory = sqlite3.Row

        @lru_cache(maxsize=None)
        def lookup_spell(spell_id):
            return db.execute("SELECT * FROM spells WHERE entry = ?", (spell_id,)).fetchone()

        @lru_cache(maxsize=None)
        def lookup_faction(faction_id):
            result = db.execute("SELECT name1 FROM faction_names WHERE id = ?", (faction_id,)).fetchone()
            return result[0] if result else None

        for item_id, names in sorted(catalog.items()):
            item = db.execute("SELECT * FROM items WHERE entry = ?", (item_id,)).fetchone()
            if not item or not names - {""}:
                skipped["missing data or known catalog name"] += 1
                continue
            if normalize_name(item["name"]) not in names:
                skipped["name differs"] += 1
                continue
            if item["class"] not in (2, 4) or not item["inventory_type"]:
                skipped["not equippable gear"] += 1
                continue
            lines = item_lines(item, lookup_spell, lookup_faction, omitted_spells)
            if not lines:
                skipped["no available preview fields"] += 1
                continue
            entries.append((item_id, item["name"], lines))
            matched.update(phases[item_id])

    digest = hashlib.sha256()
    with database.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    version = digest.hexdigest()[:12]
    with output.open("w", encoding="utf-8", newline="\n") as handle:
        handle.write(f"-- Generated by tools/export_item_stat_previews.py from Tortoise-WoW snapshot {version}.\n")
        handle.write("-- Preview data for exact item IDs/names used in phased raid tables.\n")
        handle.write("-- Source: https://github.com/Xian55/tortoise-db-viewer (Tortoise-WoW).\n")
        handle.write(f"-- SQLite SHA-256: {digest.hexdigest()}\n")
        handle.write("-- Each row contains a style and a line (1 normal, 2 effect, 3 flavor).\n")
        handle.write("AtlasLoot.ItemStatPreviews = {\n")
        for item_id, name, lines in entries:
            handle.write(f"    [{item_id}] = {{ -- {text_block(name)}\n")
            for style, line in lines:
                handle.write(f"        {{ {style}, {json.dumps(line, ensure_ascii=False)} }},\n")
            handle.write("    },\n")
        handle.write("}\n")
    print(f"Wrote {len(entries)} item previews to {output}; phase source counts {dict(sorted(matched.items()))}")
    print(f"Skipped {sum(skipped.values())} items ({dict(skipped)}); omitted {len(omitted_spells)} unresolved spell descriptions")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path, help="Local Tortoise-WoW SQLite snapshot")
    parser.add_argument("--lua", default="lua", help="Path to Lua 5.0 executable")
    parser.add_argument("--output", type=Path, default=ADDON / "Database" / "OctoItemStatPreviews.lua")
    args = parser.parse_args()
    write_previews(args.database, args.output, args.lua)


if __name__ == "__main__":
    main()
