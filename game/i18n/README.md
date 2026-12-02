# The game's translations

One file per language, keyed by the English the game shows (#10). `_strings.json` lists every English string; it's written by `python3 tools/game_i18n.py extract`, so don't edit it by hand.

To add or update a translation: `python3 tools/game_i18n.py todo --lang ja > work.json`, fill in each `"t"`, `python3 tools/game_i18n.py apply work.json`, then run `tools/make_game_fonts.py` so every new letter has a font, and the game's tests. Names follow `content/i18n/<code>/glossary.json`. See "Game translations" in CLAUDE.md.
