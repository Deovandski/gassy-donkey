extends Screen
## The finished game's main menu, laid out like the 2016 one (and the 2016 sketch: logo, Select World,
## Character, Achievements, Credits), over the same sky, with Deo's "experimental stuff" banner at the bottom (#16).


func _ready() -> void:
	back_to = ""
	add_backdrop()
	Audio.menu_music()
	var v := column(26, 10)

	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 18)
	var logo := TextureRect.new()
	logo.texture = load("res://art/legacy/logo.png")
	logo.custom_minimum_size = Vector2(170, 170)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(logo)
	var name_label := UiTheme.title(GameData.credits.get("name", "Gassy Donkey"), 104)
	# The game's name keeps its Comic Relief look in every language (Vietnamese text uses Noto Sans, #10).
	name_label.add_theme_font_override("font", UiTheme.FONT_BOLD)
	head.add_child(name_label)
	v.add_child(head)

	var level := SaveManager.level()
	var bar := Progression.level_progress(int(SaveManager.data["xp"]), SaveManager.xp_table())
	var level_text := tr("Level %d") % level
	level_text += "   ·   " + (tr("%d / %d XP") % [bar.x, bar.y] if bar.y > 0 else tr("max level"))
	var lvl := UiTheme.label(level_text, 28, UiTheme.CYAN, true)
	lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(lvl)
	var points := SaveManager.free_points()
	if points > 0:
		var p := UiTheme.label(tr("1 stat point to spend in Character!") if points == 1 else tr("%d stat points to spend in Character!") % points, 24, UiTheme.PEACH)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(p)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16 if points > 0 else 44)
	v.add_child(spacer)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 18)
	var play := UiTheme.button(tr("Select World"), func() -> void: Router.go("world_select"), 300)
	grid.add_child(play)
	grid.add_child(UiTheme.button(tr("Character"), func() -> void: Router.go("character"), 300))
	grid.add_child(UiTheme.button(tr("Achievements"), func() -> void: Router.go("achievements"), 300))
	grid.add_child(UiTheme.button(tr("Credits"), func() -> void: Router.go("credits"), 300))
	v.add_child(Screen.centered(grid))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 28)
	var settings := UiTheme.button(tr("Settings"), func() -> void: Router.go("settings"), 300)
	settings.add_theme_font_size_override("font_size", 22)
	row.add_child(settings)
	var old := UiTheme.button(tr("Play the 2016 original"), func() -> void: Router.go("original_2016"), 300)
	old.add_theme_font_size_override("font_size", 22)
	row.add_child(old)
	v.add_child(row)
	_add_banner()
	play.grab_focus.call_deferred()


## A warning banner along the bottom (#16): this is Deo's game dev learning, archived in public.
func _add_banner() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0, 0, 0, 0.78)
	box.border_color = UiTheme.ORANGE
	box.set_border_width_all(3)
	box.set_corner_radius_all(14)
	box.set_content_margin_all(12)
	box.content_margin_left = 22
	box.content_margin_right = 22
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -18
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 2)
	var head := UiTheme.label(tr("Experimental stuff!"), 26, UiTheme.ORANGE, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(head)
	var line := UiTheme.label(tr("Deo is archiving his game dev learning in public: humble, failure-driven, and kept for good."), 20, UiTheme.CREAM)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(900, 0)
	words.add_child(line)
	panel.add_child(words)
	add_child(panel)
