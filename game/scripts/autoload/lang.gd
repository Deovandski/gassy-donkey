extends Node
## The game's language (#10). English is written in the scripts and data; every other language is a file in
## res://i18n/<code>.json, keyed by the English text, loaded here into Godot's TranslationServer, so tr("Settings")
## and every Label/Button show the player's language.
##
## Which language: the "language" setting ("auto" or a code). Auto follows, in order: the website's own Language
## setting (localStorage "gassy-donkey-site", on the web), the browser's or phone's languages, then English.
## A string with no translation shows in English. The 2016 port (original_2016/) keeps its 2016 English.

signal changed(code: String)

const DIR := "res://i18n/"
const SITE_STORAGE_KEY := "gassy-donkey-site"  # STORAGE_KEY in src/lib/site.ts: change both

## Chinese and Japanese don't put spaces between words. The web build leaves out Godot's line-breaking data
## (about 5 MB), so without help a long line could only break at a space; breakable() adds invisible break points.
const NO_SPACES := ["zh", "ja"]
const ZWSP := "\u200b"
## No break before these (closing marks, small kana, the long-vowel mark) or after the opening marks.
const NO_BREAK_BEFORE := "、。，．・：；！？）」』】〉》ー…ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮヵヶ%"
const NO_BREAK_AFTER := "（「『【〈《"

## Language code -> its own name ("ja" -> "日本語"), English first, then the files in code order.
var names: Dictionary = {"en": "English"}
var code := "en"


func _ready() -> void:
	load_translations()
	apply()


func load_translations() -> void:
	for file in _files():
		var c := file.get_basename()
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DIR + file))
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("Lang: can't read %s" % file)
			continue
		var t := Translation.new()
		t.locale = c
		var strings: Dictionary = parsed.get("strings", {})
		for en in strings:
			if str(strings[en]) != "":
				t.add_message(en, breakable(str(strings[en])) if c in NO_SPACES else str(strings[en]))
		TranslationServer.add_translation(t)
		names[c] = str(parsed.get("_meta", {}).get("name", c))


func _files() -> PackedStringArray:
	var out := PackedStringArray()
	# Exported games list imported files with a .remap/.import suffix; plain .json files are kept as they are.
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".json") and not f.begins_with("_"):
			out.append(f)
	out.sort()
	return out


## The setting ("auto" or a code) turned into a language this game has. A dev run can force one with
## `-- --lang=ja` (screenshots and tests), without touching the save.
func wanted() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--lang=") and names.has(arg.trim_prefix("--lang=")):
			return arg.trim_prefix("--lang=")
	var setting := str(SaveManager.setting("language"))
	if setting != "auto" and names.has(setting):
		return setting
	return auto_code()


func apply() -> void:
	code = wanted()
	TranslationServer.set_locale(code)
	UiTheme.set_language(code)
	changed.emit(code)


## Picks the language when the setting is "auto".
func auto_code() -> String:
	for candidate in preferred():
		var c := match_code(candidate)
		if c != "":
			return c
	return "en"


## What the player has asked for, best first: the website's choice, then the browser's or system's languages.
func preferred() -> PackedStringArray:
	var out := PackedStringArray()
	if OS.has_feature("web"):
		var site = JavaScriptBridge.eval(
			"(function(){try{var s=JSON.parse(localStorage.getItem('%s')||'{}');return typeof s.lang==='string'?(s.lang||'en'):''}catch(e){return ''}})()" % SITE_STORAGE_KEY, true)
		if str(site) != "":
			out.append(str(site))
		var langs = JavaScriptBridge.eval("(navigator.languages||[navigator.language||'']).join(',')", true)
		for l in str(langs).split(",", false):
			out.append(l)
	out.append(OS.get_locale())
	return out


## "pt-BR" -> "pt", "zh_TW" -> "zh", "en-GB" -> "en"; "" when the game doesn't have it.
func match_code(locale: String) -> String:
	var base := locale.strip_edges().to_lower().replace("_", "-").get_slice("-", 0)
	if base == "":
		return ""
	return base if names.has(base) else ""


func set_language(setting: String) -> void:
	SaveManager.set_setting("language", setting)
	apply()


## Adds a zero-width space between two Chinese/Japanese characters where a line may break.
static func breakable(text: String) -> String:
	var out := ""
	for i in text.length():
		var ch := text[i]
		out += ch
		if i + 1 < text.length() and _is_cjk(ch.unicode_at(0)) and _is_cjk(text.unicode_at(i + 1)) \
				and not NO_BREAK_BEFORE.contains(text[i + 1]) and not NO_BREAK_AFTER.contains(ch):
			out += ZWSP
	return out


static func _is_cjk(c: int) -> bool:
	return (c >= 0x3000 and c <= 0x30FF) or (c >= 0x3400 and c <= 0x9FFF) or (c >= 0xFF00 and c <= 0xFFEF)
