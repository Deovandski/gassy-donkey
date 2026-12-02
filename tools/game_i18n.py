#!/usr/bin/env python3
"""The game's translations (#10), the way tools/i18n.ts does the website's: English is the key.

  python3 tools/game_i18n.py extract            # list every English string the game shows -> game/i18n/_strings.json
  python3 tools/game_i18n.py status             # what each language has, is missing, or has left over
  python3 tools/game_i18n.py todo --lang ja     # the missing strings, as JSON to fill in ("t")
  python3 tools/game_i18n.py apply work.json    # put filled-in strings into game/i18n/<lang>.json
  python3 tools/game_i18n.py prune              # drop translations whose English is gone
  python3 tools/game_i18n.py check              # CI: _strings.json is current and every %d/%s matches

Where the strings come from: every tr("...") in game/scripts/ and game/original_2016/ (the 2016 port's own text
isn't wrapped, so it stays English), plus the fields of game/data/*.json that the game shows (FIELDS below).
A string with no translation shows in English, so a missing one never breaks the game; `check` only fails on
a stale list or on placeholders that don't match (those would crash or garble the text).
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
I18N = GAME / "i18n"
CATALOGUE = I18N / "_strings.json"
SCRIPT_DIRS = [GAME / "scripts", GAME / "original_2016"]
TR = re.compile(r'\btr\("((?:[^"\\]|\\.)*)"\)')
PLACEHOLDER = re.compile(r"%[ds]")

# The data the game shows: file -> how to walk to each string.
FIELDS = {
    "worlds.json": [("worlds", "*", "name"), ("worlds", "*", "gas_item_name"), ("worlds", "*", "stages", "*", "name"),
                    ("coming_soon", "*", "name")],
    "achievements.json": [("*", "name"), ("*", "about")],
    "progression.json": [("stats", "**", "name"), ("stats", "**", "about")],
    "credits.json": [("thanks",), ("history",), ("support",), ("credits", "*", "role"), ("credits", "*", "who")],
}


def _walk(node, path):
    if not path:
        if isinstance(node, str) and node:
            yield node
        return
    key, rest = path[0], path[1:]
    if key == "*" and isinstance(node, list):
        for item in node:
            yield from _walk(item, rest)
    elif key == "**" and isinstance(node, dict):
        for k, item in node.items():
            if not k.startswith("_"):
                yield from _walk(item, rest)
    elif isinstance(node, dict) and key in node:
        yield from _walk(node[key], rest)


def extract() -> list[dict]:
    seen: dict[str, dict] = {}
    for d in SCRIPT_DIRS:
        for f in sorted(d.rglob("*.gd")):
            for m in TR.finditer(f.read_text(encoding="utf-8")):
                en = m.group(1).replace('\\"', '"').replace("\\\\", "\\")
                seen.setdefault(en, {"en": en, "where": []})["where"].append(str(f.relative_to(GAME)))
    for name, paths in FIELDS.items():
        data = json.loads((GAME / "data" / name).read_text(encoding="utf-8"))
        if name == "achievements.json" and isinstance(data, dict):
            data = data.get("achievements", [])
        for p in paths:
            for en in _walk(data, p):
                seen.setdefault(en, {"en": en, "where": []})["where"].append(f"data/{name}")
    out = []
    for item in seen.values():
        item["where"] = sorted(set(item["where"]))
        out.append(item)
    return out


def write_catalogue(items: list[dict]) -> None:
    CATALOGUE.write_text(json.dumps({
        "_about": "Every English string the game shows, written by `python3 tools/game_i18n.py extract`. Don't edit by hand. "
                  "Each language's file (<code>.json) translates these, keyed by the English.",
        "strings": items,
    }, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def languages() -> list[Path]:
    return sorted(p for p in I18N.glob("*.json") if not p.name.startswith("_"))


def load(p: Path) -> dict:
    return json.loads(p.read_text(encoding="utf-8"))


def save(p: Path, data: dict, order: list[str]) -> None:
    strings = data.get("strings", {})
    ordered = {en: strings[en] for en in order if en in strings}
    ordered.update({en: t for en, t in strings.items() if en not in ordered})
    data["strings"] = ordered
    p.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def placeholders_match(en: str, t: str) -> bool:
    return PLACEHOLDER.findall(en) == PLACEHOLDER.findall(t)


def main(argv: list[str]) -> int:
    cmd = argv[1] if len(argv) > 1 else "status"
    items = extract()
    order = [i["en"] for i in items]
    if cmd == "extract":
        write_catalogue(items)
        print(f"{len(items)} strings -> {CATALOGUE.relative_to(ROOT)}")
        return 0
    if cmd == "status":
        for p in languages():
            s = load(p).get("strings", {})
            done = sum(1 for en in order if s.get(en))
            extra = sum(1 for en in s if en not in order)
            print(f"{p.stem}: {done}/{len(order)} ({100 * done // max(1, len(order))}%)" + (f", {extra} left over (prune)" if extra else ""))
        return 0
    if cmd == "todo":
        lang = argv[argv.index("--lang") + 1]
        s = load(I18N / f"{lang}.json").get("strings", {}) if (I18N / f"{lang}.json").exists() else {}
        print(json.dumps({"lang": lang, "items": [{"en": en, "t": ""} for en in order if not s.get(en)]}, ensure_ascii=False, indent=1))
        return 0
    if cmd == "apply":
        work = json.loads(Path(argv[2]).read_text(encoding="utf-8"))
        p = I18N / f"{work['lang']}.json"
        data = load(p) if p.exists() else {"_meta": {"name": work["lang"]}, "strings": {}}
        bad = 0
        for it in work["items"]:
            if not it.get("t"):
                continue
            if not placeholders_match(it["en"], it["t"]):
                print(f"  placeholders differ, skipped: {it['en']!r}")
                bad += 1
                continue
            data.setdefault("strings", {})[it["en"]] = it["t"]
        save(p, data, order)
        print(f"{work['lang']}: applied" + (f", {bad} skipped" if bad else ""))
        return 0
    if cmd == "prune":
        for p in languages():
            data = load(p)
            before = len(data.get("strings", {}))
            data["strings"] = {en: t for en, t in data.get("strings", {}).items() if en in order}
            save(p, data, order)
            print(f"{p.stem}: dropped {before - len(data['strings'])}")
        return 0
    if cmd == "check":
        ok = True
        current = json.loads(CATALOGUE.read_text(encoding="utf-8"))["strings"] if CATALOGUE.exists() else []
        if [i["en"] for i in current] != order:
            print("game/i18n/_strings.json is out of date: run `python3 tools/game_i18n.py extract`")
            ok = False
        for p in languages():
            for en, t in load(p).get("strings", {}).items():
                if t and not placeholders_match(en, t):
                    print(f"{p.name}: placeholders differ: {en!r} -> {t!r}")
                    ok = False
        for p in languages():
            s = load(p).get("strings", {})
            missing = sum(1 for en in order if not s.get(en))
            if missing:
                print(f"note: {p.stem} is missing {missing} string(s); they show in English")
        return 0 if ok else 1
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
