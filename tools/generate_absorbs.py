import argparse
import csv
import json
import struct
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
RULES = Path(__file__).with_name("absorbs.json")
OUTPUT = ROOT / "Details" / "functions" / "absorbs.lua"
CLASSES = {3, 4, 5, 6, 7, 8, 9, 10, 11, 15}
ABSORB = {69, 97}


def records(path, layout):
    data = path.read_bytes()
    magic, count, fields, size, strings = struct.unpack_from("<4s4I", data)
    end = 20 + count * size
    if (magic != b"WDBC" or fields * 4 != size or size != struct.calcsize(layout)
            or not count or len(data) != end + strings):
        raise ValueError(f"Unexpected DBC layout or truncated file: {path.name}")
    return struct.iter_unpack(layout, memoryview(data)[20:end]), data[end:]


def rules_by_id(rules):
    result = {}
    for kind in ("include", "exclude", "suppress", "scripted"):
        groups = rules[kind]
        if kind == "suppress":
            groups = {"encounter": groups}
        elif kind == "scripted":
            groups = {"override": [int(key) for key in groups]}
        for reason, ids in groups.items():
            for spell in ids:
                if type(spell) is not int or spell <= 0 or spell in result:
                    raise ValueError(f"Invalid or duplicate rule: {spell}")
                result[spell] = kind, reason
    return result


def classify(row, slots, duration, rule):
    if rule:
        kind, reason = rule
        if kind not in ("exclude", "scripted") and not slots:
            raise ValueError(f"{row[0]} no longer has a shield effect")
        return kind, reason
    if not duration or row[4] & 0x40:
        return "review", "passive_or_infinite"
    if not all(row[71+i] == 6 and row[80+i] < 2**31 for i in slots):
        return "review", "indirect_or_scripted"
    if row[208] == 13 and all(row[86+i] == 1 for i in slots):
        return "auto", "consumable"
    if (row[0] >= 300000 and row[208] in CLASSES and duration <= 60000
            and all(row[86+i] in (1, 21, 22, 63) for i in slots)):
        return "auto", "sirus_class"
    return "review", "unclassified"


def generate(directory, rules):
    spells, strings = records(directory / "Spell.dbc", "<234I")
    times, _ = records(directory / "SpellDuration.dbc", "<Iiii")
    durations = {index: ms for index, ms, _, _ in times}
    decisions = rules_by_id(rules)
    seen, report = set(), []
    shields, schools, suppressed = {}, {}, {}
    candidates = 0
    for row in spells:
        spell = row[0]
        if spell in seen:
            raise ValueError(f"Duplicate spell: {spell}")
        seen.add(spell)
        slots = [i for i in range(3) if row[95+i] in ABSORB]
        if not slots and spell not in decisions:
            continue
        candidates += bool(slots)
        millis = durations.get(row[40], 0)
        kind, reason = classify(row, slots, max(0, millis), decisions.get(spell))
        mask = 0
        for i in slots:
            mask |= row[110+i] & 127
        if kind == "scripted":
            override = rules["scripted"][str(spell)]
            mask, millis = override["mask"], override["seconds"] * 1000
        if kind in ("include", "auto", "scripted", "suppress"):
            if not (1 <= mask <= 127 and (millis > 0 or millis == -1)):
                raise ValueError(f"Check school mask and duration for {spell}")
            if kind == "suppress":
                suppressed[spell] = mask
            else:
                shields[spell] = 86400 if millis == -1 else millis / 1000
                if mask != 127:
                    schools[spell] = mask
        offset = row[144] or row[136]
        name = strings[offset:strings.index(0, offset)].decode("utf-8", "replace")
        report.append((spell, " ".join(name.split()), kind, reason, row[208], mask, millis,
                       ",".join(str(row[95+i]) for i in slots)))
    for spell in sorted(decisions.keys() - seen):
        if decisions[spell][0] != "exclude":
            raise ValueError(f"Missing spell: {spell}")
        report.append((spell, "", "exclude", "absent", "", "", "", ""))
    lines = ["local Details = _G._detalhes"]
    for field, values in (("AbsorbSpells", shields), ("AbsorbSchools", schools),
                          ("SuppressedAbsorbs", suppressed)):
        lines.extend(("", f"Details.{field} = {{"))
        lines.extend(f"\t[{key}] = {values[key]:g}," for key in sorted(values))
        lines.append("}")
    print(f"{len(seen)} spells, max ID {max(seen)}, {candidates} candidates, "
          f"{len(shields)} shields, {len(suppressed)} suppressed, "
          f"{sum(row[2] == 'review' for row in report)} pending review")
    return ("\r\n".join(lines) + "\r\n").encode("ascii"), sorted(report)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("directory", type=Path)
    parser.add_argument("--report", type=Path)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    data, report = generate(args.directory, json.loads(RULES.read_text(encoding="utf-8")))
    if args.report:
        with args.report.open("w", encoding="utf-8-sig", newline="") as stream:
            writer = csv.writer(stream, delimiter="\t")
            writer.writerow(("id", "name", "action", "reason", "family", "mask", "ms", "aura"))
            writer.writerows(report)
    if args.check:
        if not OUTPUT.exists() or OUTPUT.read_bytes() != data:
            raise SystemExit("Absorb table is out of date")
    else:
        OUTPUT.write_bytes(data)


if __name__ == "__main__":
    main()
