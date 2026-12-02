# Fonts

| File | Used for | License |
|---|---|---|
| `LiberationSans-Regular.ttf` | The 2016 port (`original_2016/`): it has the same letter widths as Arial, Unity 5's default font. | SIL Open Font License 1.1, see `LiberationSans-OFL.txt` |
| `ComicRelief-Regular.ttf`, `ComicRelief-Bold.ttf` | The finished game's menus and HUD. | SIL Open Font License 1.1, see `ComicRelief-OFL.txt` |

| `i18n/*.ttf` | The finished game's other languages (#10): Chinese, Japanese and Korean (Noto Sans CJK SC/JP/KR), Arabic, Thai, Hindi (Noto Sans Arabic/Thai/Devanagari), Vietnamese (Noto Sans) and ★ ✓ (Noto Sans Symbols 2). Fallbacks behind Comic Relief (`UiTheme.set_language`); Vietnamese uses Noto Sans for whole words. | SIL Open Font License 1.1, see `i18n/NotoSans-OFL.txt` |

Comic Relief and Liberation Sans are included unaltered. The Noto fonts are cut down to the letters in `game/i18n/*.json` by `tools/make_game_fonts.py` (a whole Chinese font is about 16 MB; these are about 1 MB together) and given Comic Relief's line height; re-run it after changing a translation. The OFL allows that, and they keep their names and license.
