#!/usr/bin/env python3
"""Fonts for the game's other languages (#10): Noto Sans cut down to the letters the game shows.

  python3 tools/make_game_fonts.py      # after changing game/i18n/*.json (or the game's English)

Comic Relief (the game's font) only has Latin letters, and a whole CJK font is about 16 MB, too big for a web game.
So this keeps, from each Noto font, only the characters in the translations that need it (plus every language's
own name, for the Language list), and writes small .ttf files to game/fonts/i18n/. UiTheme.set_language() puts
them behind Comic Relief as fallbacks, the player's own Chinese/Japanese/Korean font first.

Sources (all SIL Open Font License 1.1, like the output):
- Noto Sans CJK SC/JP/KR: the system's fonts-noto-cjk package (/usr/share/fonts/opentype/noto/NotoSansCJK-*.ttc).
- Noto Sans Arabic, Thai, Devanagari, Noto Sans (Latin + Vietnamese) and Noto Sans Symbols 2: the @fontsource
  npm packages. Install them outside the repo, then point FONTSOURCE at them:
    mkdir -p /tmp/fs && cd /tmp/fs && npm i @fontsource/noto-sans-arabic @fontsource/noto-sans-thai \\
      @fontsource/noto-sans-devanagari @fontsource/noto-sans @fontsource/noto-sans-symbols-2
    FONTSOURCE=/tmp/fs/node_modules/@fontsource python3 tools/make_game_fonts.py
Needs fonttools and brotli (pip install fonttools brotli).
"""
from __future__ import annotations

import json
import os
import sys
from pathlib import Path

from fontTools import subset
from fontTools.merge import Merger
from fontTools.ttLib import TTCollection, TTFont

ROOT = Path(__file__).resolve().parent.parent
I18N = ROOT / "game" / "i18n"
OUT = ROOT / "game" / "fonts" / "i18n"
CJK_DIR = Path(os.environ.get("NOTO_CJK", "/usr/share/fonts/opentype/noto"))
FONTSOURCE = Path(os.environ.get("FONTSOURCE", "/tmp/fs/node_modules/@fontsource"))
WEIGHTS = {"Regular": ("Regular", "400"), "Bold": ("Bold", "700")}

# family -> (which languages' text it must cover, where it comes from)
CJK = {"NotoSansCJKsc": ("zh", "Noto Sans CJK SC"), "NotoSansCJKjp": ("ja", "Noto Sans CJK JP"), "NotoSansCJKkr": ("ko", "Noto Sans CJK KR")}
FONTSOURCE_FAMILIES = {
    "NotoSansArabic": ("ar", "noto-sans-arabic", ["arabic"]),
    "NotoSansThai": ("th", "noto-sans-thai", ["thai"]),
    "NotoSansDevanagari": ("hi", "noto-sans-devanagari", ["devanagari"]),
    # Vietnamese's own font (Comic Relief has no Vietnamese letters): Latin + Vietnamese, merged.
    "NotoSans": ("vi", "noto-sans", ["latin", "latin-ext", "vietnamese"]),
}
# Symbols the game draws in every language (stage cards, results) that Comic Relief lacks.
SYMBOLS = "★✓"


def texts() -> dict[str, str]:
    """All the text per language code, plus "names": every language's own name."""
    out: dict[str, str] = {}
    names = ["English"]
    for p in sorted(I18N.glob("*.json")):
        if p.name.startswith("_"):
            continue
        data = json.loads(p.read_text(encoding="utf-8"))
        out[p.stem] = "".join(data.get("strings", {}).values())
        names.append(data.get("_meta", {}).get("name", ""))
    out["names"] = "".join(names)
    return out


def subset_font(font: TTFont, chars: str, dest: Path) -> int:
    opts = subset.Options()
    opts.layout_features = ["*"]       # keep Arabic joining, Indic and Thai shaping, kerning
    opts.name_IDs = ["*"]
    opts.name_languages = ["*"]
    opts.notdef_outline = True
    opts.glyph_names = False
    opts.hinting = False                # smaller; Godot draws its own antialiasing
    opts.flavor = None
    sub = subset.Subsetter(opts)
    sub.populate(text=chars + " ")
    sub.subset(font)
    _match_line_height(font)
    dest.parent.mkdir(parents=True, exist_ok=True)
    font.save(dest)
    return dest.stat().st_size


def _match_line_height(font: TTFont) -> None:
    """Gives a fallback font Comic Relief's line height, so a line with Japanese or Arabic in it isn't taller
    than the same line in English (Noto Arabic's line is 2.1 × its size, Comic Relief's 1.4)."""
    upm = font["head"].unitsPerEm
    ascent, descent = round(COMIC_ASCENT * upm), round(COMIC_DESCENT * upm)
    hhea, os2 = font["hhea"], font["OS/2"]
    hhea.ascent, hhea.descent, hhea.lineGap = ascent, -descent, 0
    os2.sTypoAscender, os2.sTypoDescender, os2.sTypoLineGap = ascent, -descent, 0
    os2.usWinAscent, os2.usWinDescent = ascent, descent


def _comic_metrics() -> tuple[float, float]:
    f = TTFont(ROOT / "game" / "fonts" / "ComicRelief-Regular.ttf")
    upm = f["head"].unitsPerEm
    return f["hhea"].ascent / upm, -f["hhea"].descent / upm


COMIC_ASCENT, COMIC_DESCENT = _comic_metrics()


def cjk_font(face_name: str, weight: str) -> TTFont:
    ttc = TTCollection(CJK_DIR / f"NotoSansCJK-{weight}.ttc")
    for f in ttc.fonts:
        if f["name"].getDebugName(4) == (face_name if weight == "Regular" else f"{face_name} {weight}"):
            return f
    raise SystemExit(f"{face_name} {weight} not found in {CJK_DIR}")


def fontsource_font(package: str, subsets: list[str], weight: str) -> TTFont:
    files = [FONTSOURCE / package / "files" / f"{package}-{s}-{weight}-normal.woff2" for s in subsets]
    for f in files:
        if not f.exists():
            raise SystemExit(f"missing {f}: see the top of this file for how to install the @fontsource packages")
    if len(files) == 1:
        return TTFont(files[0])
    # Several unicode-range pieces of one font: merge them back into one.
    tmp = []
    for i, f in enumerate(files):
        t = TTFont(f)
        t.flavor = None
        path = Path(f"/tmp/_fontpiece_{os.getpid()}_{i}.ttf")
        t.save(path)
        tmp.append(str(path))
    merged = Merger().merge(tmp)
    for p in tmp:
        Path(p).unlink()
    return merged


def main() -> int:
    t = texts()
    sizes = {}
    for family, (lang, face) in CJK.items():
        chars = t.get(lang, "") + t["names"]
        for weight in WEIGHTS:
            sizes[f"{family}-{weight}"] = subset_font(cjk_font(face, weight), chars, OUT / f"{family}-{weight}.ttf")
    for family, (lang, package, subsets) in FONTSOURCE_FAMILIES.items():
        chars = t.get(lang, "") + t["names"]
        for weight, (_, number) in WEIGHTS.items():
            font = fontsource_font(package, subsets, number)
            font.flavor = None
            sizes[f"{family}-{weight}"] = subset_font(font, chars, OUT / f"{family}-{weight}.ttf")
    sym = fontsource_font("noto-sans-symbols-2", ["symbols"], "400")
    sym.flavor = None
    sizes["NotoSansSymbols2-Regular"] = subset_font(sym, SYMBOLS, OUT / "NotoSansSymbols2-Regular.ttf")
    total = sum(sizes.values())
    for name, size in sizes.items():
        print(f"  {name}.ttf  {size / 1024:.0f} KB")
    print(f"{len(sizes)} fonts, {total / 1024:.0f} KB -> {OUT.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
