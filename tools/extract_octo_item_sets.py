"""Read installed Octo client DBCs and export named set membership and bonus text."""
import argparse
import hashlib
import json
import re
from pathlib import Path
import struct
import sys

import mpyq

sys.dont_write_bytecode = True
from export_item_stat_previews import spell_description

def select_archives(directory):
    files = {path.name.casefold(): path for path in directory.iterdir() if path.is_file()}
    base = [files[name] for name in ("base.mpq", "dbc.mpq", "patch.mpq") if name in files]
    patches = [files[name] for name in sorted(files) if re.fullmatch(r"patch-[a-z0-9]\.mpq", name)]
    return base + patches


def read_dbc(archives, name):
    for archive in reversed(archives):
        with archive.open("rb") as handle:
            blob = mpyq.MPQArchive(handle, listfile=False).read_file(f"DBFilesClient\\{name}.dbc")
        if not blob:
            continue
        if blob[:4] != b"WDBC":
            raise ValueError(f"Unexpected DBC header for {name}")
        count, fields, stride, string_size = struct.unpack_from("<IIII", blob, 4)
        if stride != fields * 4 or len(blob) != 20 + count * stride + string_size:
            raise ValueError(f"Invalid size for {name}")
        records = {}
        for row in struct.iter_unpack("<" + "I" * fields, blob[20:20 + count * stride]):
            if row[0] in records:
                raise ValueError(f"Duplicate {name} row {row[0]}")
            records[row[0]] = row
        return records, blob[20 + count * stride:], (archive.name, hashlib.sha256(blob).hexdigest())
    raise ValueError(f"Missing {name}.dbc")

def read_string(strings, offset):
    if offset >= len(strings):
        raise ValueError(f"Invalid string offset {offset}")
    return strings[offset:strings.index(b"\0", offset)].decode("utf-8")

def sign(n):
    return n - 2**32 if n >= 2**31 else n

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    archives = select_archives(args.data)
    sets, set_strings, set_origin = read_dbc(archives, "ItemSet")
    spells, spell_strings, spell_origin = read_dbc(archives, "Spell")
    durations, _, duration_origin = read_dbc(archives, "SpellDuration")
    radii, _, radius_origin = read_dbc(archives, "SpellRadius")
    converted = {}
    special_token = re.compile(r"\$(?P<ref>\d+)?(?P<code>h1|[bnus])(?P<effect>[123])?(?![A-Za-z0-9])")

    def expand_special_tokens(template, current):
        def resolve(match):
            code = match["code"]
            ref = spells.get(int(match["ref"])) if match["ref"] else current
            if ref is None:
                return match[0]
            if code == "b" and match["effect"]:
                value = struct.unpack("<f", struct.pack("<I", ref[111 + int(match["effect"])]))[0]
                return f"{value:g}"
            if code == "h1" and 0 < ref[25] <= 100:
                return str(ref[25])
            if code == "n":
                return str(ref[26])
            if code == "u":
                return str(ref[43])
            if code == "s" and not match["effect"]:
                return "$" + (match["ref"] or "") + "s1"
            return match[0]
        return special_token.sub(resolve, template)

    def expand_plural_tokens(template):
        def resolve(match):
            prefix = template[:match.start()].rstrip()
            counts = re.findall(r"[-+]?\b\d+(?:\.\d+)?\b", prefix)
            if not counts:
                return match[0]
            return match[1] if abs(float(counts[-1])) == 1 else match[2]
        return re.sub(r"\$l([^:;]+):([^;]+);", resolve, template)

    def lookup_spell(id):
        row = spells.get(id)
        if not row:
            return None
        if id in converted:
            return converted[id]
        description = read_string(spell_strings, row[138])
        # The Hippogryph tooltip points at the guardian's permanent blessing.
        # Its lifetime is defined by the summon spell triggered by this bonus.
        if id == 58153 and row[109] == 58154:
            description = description.replace("$58155d", "$58154d")
        record = {
            "description": expand_special_tokens(description, row),
            "auraDescription": expand_special_tokens(read_string(spell_strings, row[147]), row),
            "proc_chance": row[25],
            "duration_ms": sign(durations[row[30]][1]) if row[30] in durations else 0,
        }
        effects = []
        for index in range(3):
            # DBC arrays in Spell.dbc, and Vanilla's BasePoints + BaseDice minimum.
            effect = index + 1
            record[f"s{effect}"] = sign(row[76 + index]) + sign(row[67 + index])
            record[f"d{effect}"] = sign(row[64 + index])
            radius = radii.get(row[88 + index])
            effects.append({"i": effect, "radius": struct.unpack("<f", struct.pack("<I", radius[1]))[0] if radius else None,
                            "period": row[94 + index]})
        record["effects"] = json.dumps(effects)
        converted[id] = record
        return record

    data = {}
    for id, row in sorted(sets.items()):
        if len(row) != 45:
            raise ValueError("Expected 1.12 ItemSet.dbc with 45 fields")
        bonuses = []
        for spell_id, threshold in zip(row[27:35], row[35:43]):
            if spell_id and threshold:
                spell = lookup_spell(spell_id)
                if spell:
                    # Hold the plural markers across the basic resolver, which rejects raw $ tokens.
                    text = {key: value.replace("$l", "\x01l") if key in ("description", "auraDescription") else value
                            for key, value in spell.items()}
                    description = spell_description(text, lookup_spell)
                    if description and "\x01l" in description:
                        description = expand_plural_tokens(description.replace("\x01l", "$l"))
                        if "$" in description:
                            description = None
                else:
                    description = None
                bonuses.append([threshold, spell_id, description])
        data[id] = {
            "name": read_string(set_strings, row[1]),
            "items": [item for item in row[10:27] if item],
            "bonuses": sorted(bonuses, key=lambda bonus: (bonus[0], bonus[1])),
        }
    value = {
        "source": "OctoWoW client DBC (Octo-clean)",
        "archives": {"ItemSet": set_origin, "Spell": spell_origin, "SpellDuration": duration_origin, "SpellRadius": radius_origin},
        "sets": data,
    }
    args.output.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    descriptions = [description for row in data.values() for _, _, description in row["bonuses"]]
    print(len(data), "sets;", len(descriptions), "bonuses;", len([line for line in descriptions if line]), "resolved descriptions")
    print(value["archives"])

if __name__ == "__main__":
    main()
