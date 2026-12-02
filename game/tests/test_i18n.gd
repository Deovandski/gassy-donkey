extends TestSuite
## The game's translations (#10): every language loads, picks the right language, keeps every %d/%s, and every
## letter it shows has a font. A string with no translation shows in English, so missing ones aren't failures here
## (`python3 tools/game_i18n.py status` lists them).

const PLACEHOLDER := "%[ds]"


func _catalogue() -> Array:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://i18n/_strings.json"))
	return parsed["strings"] if typeof(parsed) == TYPE_DICTIONARY else []


func _language_file(code: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://i18n/%s.json" % code))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _placeholders(s: String) -> Array:
	var re := RegEx.create_from_string(PLACEHOLDER)
	return re.search_all(s).map(func(m: RegExMatch) -> String: return m.get_string())


func test_every_language_loads() -> void:
	check(Lang.names.has("en"), "English is always there")
	for code in ["zh", "ja", "pt", "es", "ar", "ko", "ms", "th", "de", "vi", "it", "fr", "hi", "id"]:
		check(Lang.names.has(code), "%s is loaded" % code)
	check(not _catalogue().is_empty(), "_strings.json lists the game's English")


func test_picks_the_language() -> void:
	check_eq(Lang.match_code("pt-BR"), "pt", "pt-BR")
	check_eq(Lang.match_code("zh_TW"), "zh", "zh_TW")
	check_eq(Lang.match_code("en-GB"), "en", "en-GB")
	check_eq(Lang.match_code("AR"), "ar", "upper case")
	check_eq(Lang.match_code("xx-YY"), "", "a language the game doesn't have")
	check_eq(Lang.match_code(""), "", "nothing")


func test_translates() -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("ja")
	check_eq(TranslationServer.translate("Settings").replace(Lang.ZWSP, ""), "設定", "ja Settings")
	TranslationServer.set_locale("de")
	check_eq(TranslationServer.translate("Level %d") % 3, "Level 3", "de Level %d")
	check_eq(TranslationServer.translate("Select World"), "Welt wählen", "de Select World")
	TranslationServer.set_locale("en")
	check_eq(TranslationServer.translate("Settings"), "Settings", "English is the key")
	TranslationServer.set_locale(before)


## Chinese and Japanese get invisible break points, so long lines wrap on the web (no line-breaking data there).
func test_chinese_and_japanese_can_break_lines() -> void:
	check_eq(Lang.breakable("設定"), "設" + Lang.ZWSP + "定", "between two kanji")
	check_eq(Lang.breakable("ありがとう！"), "あ\u200bり\u200bが\u200bと\u200bう！", "never before ！")
	check_eq(Lang.breakable("「実績」"), "「実\u200b績」", "never after 「 or before 」")
	check_eq(Lang.breakable("レベル 3"), "レ\u200bベ\u200bル 3", "ー and spaces kept")
	check_eq(Lang.breakable("Gassy Donkey"), "Gassy Donkey", "Latin text untouched")


func test_placeholders_match() -> void:
	for code in Lang.names:
		if code == "en":
			continue
		var strings: Dictionary = _language_file(code).get("strings", {})
		for en in strings:
			if str(strings[en]) != "":
				check_eq(_placeholders(strings[en]), _placeholders(en), "%s placeholders in %s" % [code, en])


## Every letter of every translation (and every language's own name) is in the font chain for that language.
func test_every_letter_has_a_font() -> void:
	var names_text := "".join(Lang.names.values())
	for code in Lang.names:
		UiTheme.set_language(code)
		var text := names_text
		if code != "en":
			text += "".join(_language_file(code).get("strings", {}).values())
		var missing := {}
		for i in text.length():
			var c := text.unicode_at(i)
			if c <= 32 or missing.has(c):
				continue
			if not _has_char(UiTheme.font, c) or not _has_char(UiTheme.font_bold, c):
				missing[c] = String.chr(c)
		check(missing.is_empty(), "%s: no font for %s" % [code, "".join(missing.values())])
	UiTheme.set_language(Lang.code)


func _has_char(font: Font, c: int) -> bool:
	if font.has_char(c):
		return true
	for f in font.fallbacks:
		if f.has_char(c):
			return true
	return false


func test_the_2016_port_stays_in_english() -> void:
	var port: Node = load("res://original_2016/original_2016.tscn").instantiate()
	tree.root.add_child(port)
	check_eq(port.auto_translate_mode, Node.AUTO_TRANSLATE_MODE_DISABLED, "2016 text isn't translated")
	port.queue_free()
