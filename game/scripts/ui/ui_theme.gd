class_name UiTheme
## The finished game's look: Comic Relief, the 2016 title orange and planet-name cyan, the 2016 parchment
## panel (art/legacy/menu/text_background.png), and big touch-friendly buttons.

const FONT := preload("res://fonts/ComicRelief-Regular.ttf")
const FONT_BOLD := preload("res://fonts/ComicRelief-Bold.ttf")
## Fonts for the other languages (#10), cut down by tools/make_game_fonts.py to the letters the game uses.
const I18N_FONTS := "res://fonts/i18n/"
## Comic Relief has no Vietnamese letters, so Vietnamese uses Noto Sans for whole words instead of mixing fonts.
const OWN_LATIN := {"vi": "NotoSans"}
## Chinese, Japanese and Korean share characters but draw them differently: the player's own comes first.
const CJK := {"zh": "NotoSansCJKsc", "ja": "NotoSansCJKjp", "ko": "NotoSansCJKkr"}
const OTHER_SCRIPTS := ["NotoSansArabic", "NotoSansThai", "NotoSansDevanagari", "NotoSans", "NotoSansSymbols2"]
## The 2016 colours: "Gassy Donkey" title orange and "Planet" name cyan (MainGame.unity).
const ORANGE := Color(1, 0.651927, 0.0294118)
const CYAN := Color(0.2119377, 0.7476077, 0.8235294)
const PEACH := Color(1, 0.769574, 0.4779412)
const INK := Color(0.16, 0.1, 0.05)
const CREAM := Color(1.0, 0.95, 0.82)

static var _theme: Theme
## The fonts for the current language (set_language); Comic Relief unless the language needs another.
static var font: Font = FONT
static var font_bold: Font = FONT_BOLD


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 26
	t.set_color("font_color", "Label", Color.WHITE)
	t.set_constant("outline_size", "Label", 0)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box := _button_box(state)
		t.set_stylebox(state, "Button", box)
		t.set_stylebox(state, "OptionButton", box)
		# Right-to-left languages draw buttons with the "_mirrored" styles (#10).
		if state != "focus":
			t.set_stylebox(state + "_mirrored", "Button", box)
			t.set_stylebox(state + "_mirrored", "OptionButton", box)
	t.set_stylebox("hover_pressed_mirrored", "Button", _button_box("pressed"))
	t.set_font("font", "OptionButton", font)
	t.set_color("font_color", "OptionButton", INK)
	t.set_color("font_hover_color", "OptionButton", INK)
	t.set_color("font_pressed_color", "OptionButton", INK)
	t.set_color("font_focus_color", "OptionButton", INK)
	t.set_font("font", "Button", font_bold)
	t.set_font_size("font_size", "Button", 28)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_focus_color", "Button", INK)
	t.set_color("font_hover_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.35, 0.3, 0.25))
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_stylebox("panel", "Panel", panel_box())
	t.set_color("font_color", "CheckButton", INK)
	t.set_font_size("font_size", "CheckButton", 26)
	_theme = t
	return t


## Sets the fonts for a language (Lang.apply): its own Latin font if it needs one, and fallbacks for every
## other script, so the Language list (日本語, العربية, ไทย, हिन्दी…) shows in any language.
static func set_language(code: String) -> void:
	var order: Array = []
	if CJK.has(code):
		order.append(CJK[code])
	for c in ["zh", "ja", "ko"]:
		if not order.has(CJK[c]):
			order.append(CJK[c])
	order.append_array(OTHER_SCRIPTS)
	var regular: Array[Font] = []
	var bold: Array[Font] = []
	for family in order:
		var r := _i18n_font(family, "Regular")
		if r:
			regular.append(r)
			var b := _i18n_font(family, "Bold")
			bold.append(b if b else r)
	font = FONT
	font_bold = FONT_BOLD
	if OWN_LATIN.has(code):
		var r := _i18n_font(OWN_LATIN[code], "Regular")
		var b := _i18n_font(OWN_LATIN[code], "Bold")
		if r and b:
			font = r
			font_bold = b
	for f: Font in [FONT, font]:
		f.fallbacks = _without(regular, f)
	for f: Font in [FONT_BOLD, font_bold]:
		f.fallbacks = _without(bold, f)
	if _theme:
		_theme.default_font = font
		_theme.set_font("font", "Button", font_bold)


## For right-to-left languages: the children of each panel or column on a screen follow the language's direction
## (rows mirror, paragraphs align right), while the panels and columns themselves stay where they were placed.
static func mirror_contents(root: Control) -> void:
	if not is_instance_valid(root):
		return
	for child in root.get_children():
		if child is Container:
			for inner in child.get_children():
				if inner is Control:
					inner.layout_direction = Control.LAYOUT_DIRECTION_LOCALE


static func _without(fonts: Array[Font], skip: Font) -> Array[Font]:
	var out: Array[Font] = []
	for f in fonts:
		if f != skip:
			out.append(f)
	return out


static func _i18n_font(family: String, weight: String) -> FontFile:
	var path := "%s%s-%s.ttf" % [I18N_FONTS, family, weight]
	return load(path) if ResourceLoader.exists(path) else null


static func _button_box(state: String) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = {
		"normal": ORANGE, "hover": ORANGE.lightened(0.15), "pressed": ORANGE.darkened(0.15),
		"disabled": Color(0.6, 0.55, 0.5), "focus": ORANGE.lightened(0.1)}[state]
	b.set_corner_radius_all(18)
	b.set_border_width_all(4)
	b.border_color = INK if state != "focus" else Color.WHITE
	b.content_margin_left = 22
	b.content_margin_right = 22
	b.content_margin_top = 8
	b.content_margin_bottom = 10
	b.shadow_color = Color(0, 0, 0, 0.35)
	b.shadow_size = 0 if state == "pressed" else 4
	b.shadow_offset = Vector2(0, 4)
	b.anti_aliasing = true
	return b


## The 2016 parchment panel ("Menu Scene Text background"), stretched with its border kept.
static func panel_box() -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://art/legacy/menu/text_background.png")
	s.region_rect = Rect2(89, 19, 331, 411)
	s.set_texture_margin_all(10)
	s.set_content_margin_all(24)
	return s


static func label(text: String, size := 26, color := Color.WHITE, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.text_direction = Control.TEXT_DIRECTION_AUTO  # Arabic reads right to left wherever the label sits
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font_bold)
	if color == Color.WHITE or color == ORANGE or color == CYAN or color == PEACH:
		l.add_theme_constant_override("outline_size", maxi(4, size / 7))
		l.add_theme_color_override("font_outline_color", INK)
	return l


static func button(text: String, on_press: Callable, min_width := 260) -> Button:
	var b := Button.new()
	b.text = text
	b.text_direction = Control.TEXT_DIRECTION_AUTO
	b.custom_minimum_size = Vector2(min_width, 64)
	b.pressed.connect(func() -> void:
		Audio.play("click")
		on_press.call())
	return b


## A small round icon button (pause, back).
static func icon_button(texture: Texture2D, on_press: Callable, size := 72) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = texture
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(size, size)
	b.pressed.connect(func() -> void:
		Audio.play("click")
		on_press.call())
	return b


## Deo's warning banner (#16): "Experimental stuff!", his game dev learning archived in public. One source for
## the finished game's main menu and the 2016 port's (a Port extra there). The caller places it. The words go
## through TranslationServer, since a static function has no tr() of its own.
static func experimental_banner(font: Font = null) -> PanelContainer:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.78)
	box.border_color = ORANGE
	box.set_border_width_all(3)
	box.set_corner_radius_all(14)
	box.set_content_margin_all(12)
	box.content_margin_left = 22
	box.content_margin_right = 22
	var panel := PanelContainer.new()
	panel.name = "Experimental banner"
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 2)
	var head := label(TranslationServer.tr("Experimental stuff!"), 26, ORANGE, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(head)
	var line := label(TranslationServer.tr("Deo is archiving his game dev learning in public: humble, failure-driven, and kept for good."), 20, CREAM)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(900, 0)
	words.add_child(line)
	if font != null:
		head.add_theme_font_override("font", font)
		line.add_theme_font_override("font", font)
	panel.add_child(words)
	return panel


## A screen title in the 2016 orange.
static func title(text: String, size := 64) -> Label:
	var l := label(text, size, ORANGE, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
