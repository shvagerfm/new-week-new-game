extends Node
## Deck the Tree: screens and flow. The level itself is Game (game.gd).
##   title -> level map -> play (HUD) -> win / fail panel -> next level
## All UI is built in code with one shared Theme. Skins come from art/ui/*.png
## (see art/UI-PROMPTS.md); a missing file falls back to flat colours.

const TEXT_DROP := 0.2  # how far a button label drops, as a share of its font size (see _center_text)
const INTROS := {0: "tap_to_throw", 4: "intro_candies", 20: "intro_ice", 30: "intro_stars",
	31: "intro_move", 40: "intro_pulse"}

var save := Save.new()
var game: Game
var sfx: Sfx
var ui: CanvasLayer
var theme_ui: Theme
var title_font: Font
var current := 0
var screen := ""

# screens
var title_screen: Control
var map_screen: Control
var hud: Control
var panel_layer: Control
# hud parts
var hud_level: Label
var hud_time: Label
var hud_boss: BossBar
var hud_boss_name: Label
var hud_quiver: Control
var pause_btn: Button
var booster_btns := {}
var popup_label: Label
var intro_label: Label
var hand: TextureRect
var preview: Tree3D
var map_grid: VBoxContainer
var _last_reward := ""
var _popup_tw: Tween
var _popup_y := NAN
var _blur: Shader
var _last_started := -1  # a retry of the same level skips the intro


func _ready() -> void:
	save.load_file()
	if save.lang == "":
		save.lang = "uk" if OS.get_locale_language() in ["uk", "ru", "be"] else "en"
	Loc.lang = save.lang
	sfx = Sfx.new()
	add_child(sfx)
	sfx.muted = save.muted
	game = Game.new()
	add_child(game)
	game.won.connect(_on_won)
	game.failed.connect(_on_failed)
	game.changed.connect(_refresh_hud)
	game.popup.connect(_popup)
	game.tier_finished.connect(func(_i):
		# golden motes fly from the tier into the corner first, then it appears on the 3D tree
		get_tree().create_timer(0.7).timeout.connect(_update_preview))
	game.sound.connect(func(n): sfx.play(n))
	ui = CanvasLayer.new()
	add_child(ui)
	theme_ui = _make_theme()
	Ads.availability_changed.connect(func(_r): _refresh_hud())
	_build_all()
	_show_title()


func _build_all() -> void:
	for c in ui.get_children():
		c.queue_free()
	title_screen = _build_title()
	map_screen = _build_map()
	hud = _build_hud()
	panel_layer = _full_control()
	panel_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in [title_screen, map_screen, hud, panel_layer]:
		ui.add_child(c)


# ------------------------------------------------------------------ input

func _unhandled_input(event: InputEvent) -> void:
	if screen != "play":
		return
	if event is InputEventScreenTouch and event.pressed:
		if not panel_layer.get_children().is_empty() or _on_button(event.position):
			return
		_throw()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE, KEY_UP, KEY_W:
				if panel_layer.get_children().is_empty():
					_throw()
			KEY_ESCAPE, KEY_P:
				_toggle_pause()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				var k: String = Save.BOOSTERS[event.keycode - KEY_1]
				_on_booster(k)


func _throw() -> void:
	if game.state != Game.INTRO:
		hand.hide()
	game.throw()


func _on_button(pos: Vector2) -> bool:
	var btns: Array = booster_btns.values() + [pause_btn]
	for b in btns:
		if b.is_visible_in_tree() and b.get_global_rect().grow(6).has_point(pos):
			return true
	return false


# ------------------------------------------------------------------ title

func _build_title() -> Control:
	var root := _full_control()
	if _ui("bg_menu"):
		root.add_child(_bg("bg_menu"))
		var tree := _tex_rect("menu_tree")
		tree.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tree.offset_top = 300
		tree.offset_bottom = -440
		root.add_child(tree)
		var elf := TextureRect.new()
		elf.texture = Art.tex("elf")
		elf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		elf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		elf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		elf.position = Vector2(500, 600)
		elf.size = Vector2(160, 240)
		root.add_child(elf)
	else:
		var tree_view := TreeView.new()
		tree_view.set_anchors_preset(Control.PRESET_FULL_RECT)
		tree_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tree_view.title_mode = true
		root.add_child(tree_view)
	# the logo: a snowy plate with the name on it
	var logo := Control.new()
	logo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	logo.offset_top = 46
	logo.offset_bottom = 336
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)
	if _ui("logo_plate"):
		var plate := _tex_rect("logo_plate")
		plate.set_anchors_preset(Control.PRESET_FULL_RECT)
		logo.add_child(plate)
	var title := _label(Loc.t("title"), 64)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.offset_top = 92
	title.offset_bottom = -64
	title.offset_left = 110
	title.offset_right = -110
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	if title_font:
		title.add_theme_font_override("font", title_font)
	title.add_theme_color_override("font_color", Color("fff4dc"))
	title.add_theme_color_override("font_outline_color", Color("6e0f16"))
	title.add_theme_constant_override("outline_size", 14)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	title.add_theme_constant_override("shadow_offset_y", 5)
	logo.add_child(title)
	# buttons on the snow
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation", 20)
	box.alignment = BoxContainer.ALIGNMENT_END
	box.offset_bottom = -70
	box.offset_left = 110
	box.offset_right = -110
	root.add_child(box)
	var play := _button(Loc.t("play"), 52, "", "icon_play")
	play.custom_minimum_size.y = 124
	play.pressed.connect(func(): _start_level(mini(save.unlocked - 1, Levels.COUNT - 1)))
	box.add_child(play)
	var lv := _button(Loc.t("levels"), 38, "Green")
	lv.custom_minimum_size.y = 100
	lv.pressed.connect(_show_map)
	box.add_child(lv)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var snd := _round_button("icon_sound_off" if save.muted else "icon_sound_on", 100)
	snd.pressed.connect(func():
		_set_muted(not save.muted)
		snd.icon = _ui("icon_sound_off" if save.muted else "icon_sound_on"))
	row.add_child(snd)
	var lang := _button(Loc.t("lang"), 34, "Green", "icon_lang")
	lang.custom_minimum_size.y = 100
	lang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang.pressed.connect(func():
		save.lang = "en" if save.lang == "uk" else "uk"
		Loc.lang = save.lang
		save.save_file()
		_build_all()
		_show_title())
	row.add_child(lang)
	return root


func _show_title() -> void:
	screen = "title"
	game.state = Game.READY
	game.level = Levels.get_level(mini(save.unlocked - 1, Levels.COUNT - 1))
	_clear_panels()
	title_screen.show()
	map_screen.hide()
	hud.hide()


# ------------------------------------------------------------------ map

func _build_map() -> Control:
	var root := _full_control()
	if _ui("bg_map"):
		root.add_child(_bg("bg_map"))
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.14, 0.25 if _ui("bg_map") else 0.82)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 36
	top.offset_bottom = 136
	top.offset_left = 26
	top.offset_right = -26
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)
	var back := _round_button("icon_back", 100)
	back.pressed.connect(_show_title)
	top.add_child(back)
	var t := _label(Loc.t("levels"), 52)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if title_font:
		t.add_theme_font_override("font", title_font)
	_outline(t, 12)
	top.add_child(t)
	var stars := HBoxContainer.new()
	stars.custom_minimum_size.x = 150
	stars.alignment = BoxContainer.ALIGNMENT_END
	stars.add_theme_constant_override("separation", 6)
	top.add_child(stars)
	var si := _tex_rect("star_small", Vector2(52, 52))
	si.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stars.add_child(si)
	var stars_lbl := _label("", 36)
	stars_lbl.name = "Stars"
	stars_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_outline(stars_lbl, 10)
	stars.add_child(stars_lbl)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 150
	scroll.offset_left = 24
	scroll.offset_right = -24
	scroll.offset_bottom = -20
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	map_grid = VBoxContainer.new()
	map_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_grid.add_theme_constant_override("separation", 10)
	scroll.add_child(map_grid)
	return root


func _fill_map() -> void:
	for c in map_grid.get_children():
		c.queue_free()
	(map_screen.find_child("Stars", true, false) as Label).text = "%d" % save.total_stars()
	for w in Levels.WORLDS.size():
		map_grid.add_child(_ribbon(Loc.t(Levels.WORLDS[w].key), 32, 120))
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 8)
		map_grid.add_child(grid)
		for k in 10:
			grid.add_child(_map_node(w * 10 + k))


func _map_node(i: int) -> Control:
	var open := i < save.unlocked
	var boss := Levels.is_boss(i)
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", -10)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(116, 116)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = not open
	b.add_theme_font_size_override("font_size", 36)
	_outline(b, 9)
	b.add_theme_color_override("font_disabled_color", Color.WHITE)
	var tex := "node_open"
	if not open:
		tex = "node_locked"
	elif boss:
		tex = "node_boss"
	elif i == save.unlocked - 1:
		tex = "node_current"
	if _ui(tex):
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb := _box_tex(tex, [0, 0, 0, 0], [30, 34, 30, 14],
				Color(0.85, 0.85, 0.85) if st == "pressed" else Color.WHITE)
			b.add_theme_stylebox_override(st, sb)
	if open:
		b.text = "%d" % (i + 1)
	else:
		b.icon = _ui("icon_lock")
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.modulate = Color(1, 1, 1, 0.85)
	b.pressed.connect(func(): sfx.play("click"))
	b.pressed.connect(_start_level.bind(i))
	_juice(b)
	cell.add_child(b)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", -4)
	row.custom_minimum_size.y = 36
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if open:
		var s: int = save.stars.get(i, 0)
		for k in 3:
			row.add_child(_tex_rect("star_small" if k < s else "star_small_empty", Vector2(36, 36)))
	cell.add_child(row)
	return cell


func _show_map() -> void:
	screen = "map"
	_clear_panels()
	_fill_map()
	title_screen.hide()
	hud.hide()
	map_screen.show()


# ------------------------------------------------------------------ hud

func _build_hud() -> Control:
	var root := _full_control()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_btn = _round_button("icon_pause", 96)
	pause_btn.position = Vector2(22, 36)
	pause_btn.size = Vector2(96, 96)
	pause_btn.pressed.connect(_toggle_pause)
	root.add_child(pause_btn)
	if _ui("hud_plate"):
		var plate := NinePatchRect.new()
		plate.texture = _ui("hud_plate")
		plate.patch_margin_left = 30
		plate.patch_margin_right = 30
		plate.patch_margin_top = 22
		plate.patch_margin_bottom = 12
		plate.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		plate.offset_left = -215
		plate.offset_right = 215
		plate.offset_top = 38
		plate.offset_bottom = 104
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(plate)
	hud_level = _label("", 32)
	hud_level.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud_level.offset_top = 46
	hud_level.offset_bottom = 100
	_outline(hud_level, 6)
	root.add_child(hud_level)
	hud_time = _label("", 26)
	hud_time.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud_time.offset_top = 104
	hud_time.offset_bottom = 140
	hud_time.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_outline(hud_time, 6)
	root.add_child(hud_time)
	hud_boss_name = _label("", 26)
	hud_boss_name.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hud_boss_name.offset_top = 140
	hud_boss_name.offset_bottom = 174
	hud_boss_name.add_theme_color_override("font_color", Color("ffd25e"))
	_outline(hud_boss_name, 7)
	root.add_child(hud_boss_name)
	hud_boss = BossBar.new()
	hud_boss.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud_boss.offset_left = -220
	hud_boss.offset_right = 220
	hud_boss.offset_top = 170
	hud_boss.offset_bottom = 252
	hud_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud_boss)
	if Art.tex("tree_needles"):
		preview = Tree3D.new()
		preview.spin_speed = 0.5
		preview.show_lights = false
		preview.position = Vector2(4, 140)
		preview.size = Vector2(140, 220)
		root.add_child(preview)
		game.preview_3d = true
	hud_quiver = QuiverView.new()
	hud_quiver.game = game
	hud_quiver.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_quiver.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud_quiver)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -132
	bar.offset_bottom = -14
	bar.offset_left = 14
	bar.offset_right = -14
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 16)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar)
	for k in Save.BOOSTERS:
		var b := _booster_button(k)
		b.pressed.connect(_on_booster.bind(k))
		bar.add_child(b)
		booster_btns[k] = b
	popup_label = _label("", 64)
	popup_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	popup_label.custom_minimum_size = Vector2(700, 120)
	popup_label.position = Vector2(-350, -360)
	popup_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	popup_label.add_theme_constant_override("outline_size", 12)
	popup_label.modulate.a = 0.0
	root.add_child(popup_label)
	intro_label = _label("", 34)
	intro_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	intro_label.offset_top = -440
	intro_label.offset_bottom = -350
	intro_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	intro_label.add_theme_constant_override("outline_size", 10)
	intro_label.modulate.a = 0.0
	root.add_child(intro_label)
	# the tutorial hand on level 1, until the first throw
	hand = _tex_rect("hand", Vector2(150, 142))
	hand.position = Vector2(400, 700)
	hand.size = Vector2(150, 142)
	hand.hide()
	root.add_child(hand)
	var tw := hand.create_tween().set_loops()
	tw.tween_property(hand, "position", Vector2(390, 720), 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(hand, "scale", Vector2(0.9, 0.9), 0.12)
	tw.tween_property(hand, "scale", Vector2.ONE, 0.12)
	tw.tween_property(hand, "position", Vector2(400, 700), 0.4).set_trans(Tween.TRANS_SINE)
	return root


func _booster_button(k: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.theme_type_variation = "Slot"
	b.custom_minimum_size = Vector2(118, 118)
	b.icon = _ui("booster_" + k)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = Loc.t("tip_" + k)
	if b.icon == null:
		b.text = Loc.t(k)
		b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(func(): sfx.play("click"))
	_juice(b)
	var badge := _label("", 22)
	badge.name = "Badge"
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color("d4282f")
	bs.set_corner_radius_all(18)
	bs.border_color = Color("ffd25e")
	bs.set_border_width_all(3)
	bs.content_margin_left = 9
	bs.content_margin_right = 9
	badge.add_theme_stylebox_override("normal", bs)
	badge.autowrap_mode = TextServer.AUTOWRAP_OFF
	badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.offset_left = -40
	badge.offset_top = -38
	badge.offset_right = 2
	badge.offset_bottom = 0
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	b.add_child(badge)
	var ad := _tex_rect("icon_ad", Vector2(44, 44))
	ad.name = "Ad"
	ad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	ad.offset_left = -46
	ad.offset_top = -40
	ad.offset_right = 2
	ad.offset_bottom = 2
	b.add_child(ad)
	return b


func _process(delta: float) -> void:
	if screen == "play" and hud_time:
		hud_time.text = Loc.t("time") % game.elapsed
		# the HUD stays hidden through the level-start intro, then fades in
		hud.modulate.a = move_toward(hud.modulate.a, 0.0 if game.state == Game.INTRO else 1.0, delta * 3.0)


func _refresh_hud() -> void:
	if screen != "play" or game.level.is_empty():
		return
	var lv: Dictionary = game.level
	var txt := Loc.t("level_n") % (lv.index + 1)
	if lv.tiers.size() > 1:
		txt += "  ·  " + Loc.t("tier") % [mini(game.tier_index + 1, lv.tiers.size()), lv.tiers.size()]
	hud_level.text = txt
	var boss := game.is_boss_tier()
	hud_boss.visible = boss
	hud_boss_name.visible = boss
	if boss:
		hud_boss_name.text = Loc.t("boss") + " · " + Loc.t(lv.boss_name)
		hud_boss.max_value = game.hp_max
		hud_boss.value = game.left
	for k in Save.BOOSTERS:
		var b: Button = booster_btns[k]
		var count: int = save.boosters.get(k, 0)
		var used: bool = game.used_boosters.has(k)
		var active: bool = (k == "shield" and game.shield) or (k == "fire" and game.fire_next) \
			or (k == "slow" and game.slow_t > 0.0) or (k == "aim" and game.aim_t > 0.0)
		var badge: Label = b.get_node("Badge")
		var ad: Control = b.get_node("Ad")
		var by_ad := count <= 0 and not active and not used
		badge.text = "✓" if active or used else "%d" % count
		badge.visible = not by_ad
		ad.visible = by_ad
		b.disabled = used or game.state != Game.PLAYING or (count <= 0 and not Ads.is_rewarded_ready())
		if active:
			b.modulate = Color(0.75, 1.0, 0.75)
		elif b.disabled:
			b.modulate = Color(1, 1, 1, 0.5)
		else:
			b.modulate = Color.WHITE
	hud_quiver.queue_redraw()


func _on_booster(k: String) -> void:
	if screen != "play" or game.state != Game.PLAYING or game.used_boosters.has(k):
		return
	if save.boosters.get(k, 0) > 0:
		if game.use_booster(k):
			save.boosters[k] -= 1
			save.save_file()
			_popup(Loc.t(k) + "!", Color("bfe8ff"))
	elif Ads.is_rewarded_ready():
		if await Ads.show_rewarded("booster_" + k):
			if game.use_booster(k):
				_popup(Loc.t(k) + "!", Color("bfe8ff"))
	_refresh_hud()


func _popup(text: String, color: Color) -> void:
	popup_label.text = text
	popup_label.add_theme_color_override("font_color", color)
	if is_nan(_popup_y):
		_popup_y = popup_label.position.y
	popup_label.position.y = _popup_y
	popup_label.modulate.a = 1.0
	popup_label.scale = Vector2.ONE * 0.3
	popup_label.rotation = -0.08
	popup_label.pivot_offset = popup_label.size * 0.5
	if _popup_tw:
		_popup_tw.kill()
	var tw := create_tween()
	_popup_tw = tw
	tw.tween_property(popup_label, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(popup_label, "rotation", 0.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.45)
	tw.tween_property(popup_label, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(popup_label, "position:y", _popup_y - 40.0, 0.3)


# ------------------------------------------------------------------ flow

func _start_level(i: int) -> void:
	current = i
	screen = "play"
	_clear_panels()
	title_screen.hide()
	map_screen.hide()
	hud.show()
	game.start(i, i != _last_started)
	_last_started = i
	var wait := Game.INTRO_LEN if game.state == Game.INTRO else 0.0
	hud.modulate.a = 0.0 if wait > 0.0 else 1.0
	_update_preview()
	_refresh_hud()
	hand.visible = i == 0
	var intro := ""
	if INTROS.has(i):
		intro = Loc.t(INTROS[i])
	if Levels.is_boss(i):
		if wait > 0.0:
			get_tree().create_timer(wait).timeout.connect(_popup.bind(Loc.t("boss") + "!", Color("ff7a6e")))
		else:
			_popup(Loc.t("boss") + "!", Color("ff7a6e"))
	if intro != "":
		intro_label.text = intro
		intro_label.modulate.a = 1.0
		var tw := create_tween()
		tw.tween_interval(2.6 + wait)
		tw.tween_property(intro_label, "modulate:a", 0.0, 0.6)


func _update_preview() -> void:
	if preview and not game.level.is_empty():
		preview.show_tree(game.level, game.done_tiers, game.done_tiers.size() >= game.level.tiers.size())


func _on_won(time: float, all_candies: bool) -> void:
	var i := current
	var par: float = Levels.total_ornaments(i) * 0.9 + game.level.tiers.size() * 1.5 + 2.0
	if Levels.is_boss(i):
		par *= 1.2
	var s := 1 + int(all_candies) + int(time <= par)
	var first := i >= save.unlocked - 1 and not save.stars.has(i)
	save.stars[i] = maxi(save.stars.get(i, 0), s)
	var prev_best: float = save.best.get(i, 1e9)
	save.best[i] = minf(prev_best, time)
	save.unlocked = clampi(maxi(save.unlocked, i + 2), 1, Levels.COUNT)
	_last_reward = ""
	if first:
		_last_reward = Save.BOOSTERS[randi() % Save.BOOSTERS.size()]
		save.boosters[_last_reward] += 2 if Levels.is_boss(i) else 1
	save.save_file()
	_show_win(s, time, prev_best)


func _show_win(s: int, time: float, prev_best: float) -> void:
	var p := _panel(Loc.t("win"))
	var box: VBoxContainer = p.get_meta("box")
	# the finished tree, with a slow golden burst behind it
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 340)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(holder)
	if _ui("win_burst"):
		var burst := _tex_rect("win_burst")
		burst.size = Vector2(440, 440)
		burst.pivot_offset = Vector2(220, 220)
		burst.modulate.a = 0.85
		holder.add_child(burst)
		holder.resized.connect(func(): burst.position = holder.size * 0.5 - burst.size * 0.5)
		var spin := burst.create_tween().set_loops()
		spin.tween_property(burst, "rotation", TAU, 14.0).from(0.0)
	if Art.tex("tree_needles"):
		var t3 := Tree3D.new()
		t3.set_anchors_preset(Control.PRESET_FULL_RECT)
		t3.spin_speed = 0.9
		holder.add_child(t3)
		t3.show_tree(game.level, game.done_tiers, true)
	else:
		var tv := TreeView.new()
		tv.set_anchors_preset(Control.PRESET_FULL_RECT)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.level = game.level
		tv.done = game.done_tiers
		holder.add_child(tv)
	# three stars that pop in one by one
	var row_s := HBoxContainer.new()
	row_s.alignment = BoxContainer.ALIGNMENT_CENTER
	row_s.add_theme_constant_override("separation", 4)
	box.add_child(row_s)
	for k in 3:
		var big := 124.0 if k == 1 else 104.0
		var st := _tex_rect("star_big" if k < s else "star_big_empty", Vector2(big, big))
		st.pivot_offset = Vector2(big, big) * 0.5
		st.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if k == 1 else Control.SIZE_SHRINK_END
		row_s.add_child(st)
		if k < s:
			st.scale = Vector2.ZERO
			var tw := st.create_tween()
			tw.tween_interval(0.25 + 0.3 * k)
			tw.tween_property(st, "scale", Vector2.ONE * 1.25, 0.16).set_trans(Tween.TRANS_BACK)
			tw.tween_property(st, "scale", Vector2.ONE, 0.12)
			tw.tween_callback(func(): sfx.play("click"))
	var tl := Loc.t("time") % time
	if prev_best < 1e8:
		tl += "   " + Loc.t("best") % minf(prev_best, time)
	box.add_child(_label(tl, 28))
	if _last_reward != "":
		var amount := 2 if Levels.is_boss(current) else 1
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		var rt := _label(Loc.t("reward"), 28)
		rt.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(rt)
		row.add_child(_tex_rect("booster_" + _last_reward, Vector2(64, 64)))
		var rl := _label("+%d" % amount, 32)
		rl.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(rl)
		if Ads.is_rewarded_ready():
			var dbl := _button(Loc.t("double_ad"), 30, "Gold", "icon_ad")
			dbl.custom_minimum_size = Vector2(170, 84)
			dbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var reward := _last_reward
			dbl.pressed.connect(func():
				dbl.disabled = true
				if await Ads.show_rewarded("double_reward"):
					save.boosters[reward] += amount
					save.save_file()
					rl.text = "+%d" % (amount * 2)
					dbl.queue_free()
				else:
					dbl.disabled = false)
			row.add_child(dbl)
		box.add_child(row)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 14)
	box.add_child(row2)
	var menu := _button(Loc.t("menu"), 30, "Green", "icon_home")
	menu.pressed.connect(_show_map)
	var retry := _button(Loc.t("retry"), 30, "Green", "icon_retry")
	retry.pressed.connect(_start_level.bind(current))
	for b in [menu, retry]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(b)
	if current + 1 < Levels.COUNT:
		var nxt := _button(Loc.t("next"), 42, "", "icon_next")
		nxt.custom_minimum_size.y = 108
		_icon_right(nxt)
		nxt.pressed.connect(_start_level.bind(current + 1))
		box.add_child(nxt)
	var conf := Confetti.new()
	conf.set_anchors_preset(Control.PRESET_FULL_RECT)
	conf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(conf)
	_refresh_hud()


func _on_failed(reason: String) -> void:
	var p := _panel(Loc.t("level_n") % (current + 1))
	var box: VBoxContainer = p.get_meta("box")
	var key := "fail"
	if reason == "ice":
		key = "fail_ice"
	elif reason == "stars":
		key = "fail_stars"
	if Art.tex("elf_cry"):
		box.add_child(_crying_elf())
	elif _ui("fail_ornament"):
		var broken := _tex_rect("fail_ornament", Vector2(0, 190))
		broken.resized.connect(func(): broken.pivot_offset = broken.size * 0.5)
		box.add_child(broken)
		broken.rotation = -0.12
		var tw := broken.create_tween().set_loops(3)
		tw.tween_property(broken, "rotation", 0.12, 0.09)
		tw.tween_property(broken, "rotation", -0.12, 0.09)
	var fl := _label(Loc.t(key), 38)
	fl.add_theme_color_override("font_color", Color("ffb3ad"))
	box.add_child(fl)
	box.add_child(_label(Loc.t("tier") % [game.tier_index + 1, game.level.tiers.size()], 28))
	if not game.continued and Ads.is_rewarded_ready():
		var cont := _button(Loc.t("continue_ad"), 40, "Gold", "icon_ad")
		cont.custom_minimum_size.y = 108
		cont.pressed.connect(func():
			cont.disabled = true
			if await Ads.show_rewarded("continue"):
				_clear_panels()
				game.continue_after_fail()
			else:
				cont.disabled = false)
		box.add_child(cont)
	var retry := _button(Loc.t("retry"), 36, "", "icon_retry")
	retry.custom_minimum_size.y = 100
	retry.pressed.connect(_start_level.bind(current))
	box.add_child(retry)
	var menu := _button(Loc.t("menu"), 30, "Green", "icon_home")
	menu.pressed.connect(_show_map)
	box.add_child(menu)


func _toggle_pause() -> void:
	if screen != "play":
		return
	if get_tree().paused:
		_clear_panels()
		get_tree().paused = false
		return
	if not panel_layer.get_children().is_empty() or game.state != Game.PLAYING:
		return
	get_tree().paused = true
	var p := _panel(Loc.t("paused"))
	var box: VBoxContainer = p.get_meta("box")
	var resume := _button(Loc.t("resume"), 40, "", "icon_play")
	resume.custom_minimum_size.y = 108
	resume.pressed.connect(_toggle_pause)
	box.add_child(resume)
	var retry := _button(Loc.t("retry"), 32, "Green", "icon_retry")
	retry.pressed.connect(func():
		get_tree().paused = false
		_start_level(current))
	box.add_child(retry)
	var snd := _button(Loc.t("sound_off") if save.muted else Loc.t("sound_on"), 30, "Green",
		"icon_sound_off" if save.muted else "icon_sound_on")
	snd.pressed.connect(func():
		_set_muted(not save.muted)
		snd.text = Loc.t("sound_off") if save.muted else Loc.t("sound_on")
		_set_icon(snd, "icon_sound_off" if save.muted else "icon_sound_on"))
	box.add_child(snd)
	var menu := _button(Loc.t("menu"), 32, "Green", "icon_home")
	menu.pressed.connect(func():
		get_tree().paused = false
		_show_map())
	box.add_child(menu)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == "play" and not get_tree().paused \
			and not Ads.showing:
		_toggle_pause()


func _set_muted(m: bool) -> void:
	save.muted = m
	sfx.muted = m
	save.save_file()
	sfx.play("click")


# ------------------------------------------------------------------ helpers

func _panel(title := "") -> Control:
	_clear_panels()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	# the game behind the panel blurs and darkens
	var mat := ShaderMaterial.new()
	mat.shader = _blur_shader()
	mat.set_shader_parameter("amount", 0.0)
	dim.material = mat
	dim.create_tween().tween_method(func(v: float): mat.set_shader_parameter("amount", v), 0.0, 1.0, 0.25)
	panel_layer.add_child(dim)
	# The panel is built from separate pieces so nothing distorts at any height:
	# a plain 9-slice frame (the theme's PanelContainer skin), and on top of it
	# the snow cap and the holly corner, each kept at its own aspect ratio.
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(holder)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(620, 0)
	holder.add_child(pc)
	var snow := _tex_rect("panel_snow")
	var holly := _tex_rect("panel_holly")
	for d in [holly, snow]:
		if d.texture:
			d.stretch_mode = TextureRect.STRETCH_SCALE
			holder.add_child(d)
	var place := func():
		holder.size = pc.size
		holder.position = (dim.size - pc.size) * 0.5
		holder.pivot_offset = pc.size * 0.5
		# sizes follow the panel's width, so any resolution of the pieces fits
		var w := pc.size.x
		if snow.texture:
			var ts := snow.texture.get_size()
			snow.size = Vector2(w * 0.914, w * 0.914 * ts.y / ts.x)
			# the cap sits on the frame's top edge, icicles hanging over it
			snow.position = Vector2(w * 0.059, 2.0 - snow.size.y * 0.57)
		if holly.texture:
			var th := holly.texture.get_size()
			holly.size = Vector2(w * 0.257, w * 0.257 * th.y / th.x)
			holly.position = Vector2(-w * 0.011, 2.0 - holly.size.y * 0.0625)
	pc.resized.connect(place)
	dim.resized.connect(place)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	pc.add_child(box)
	if title != "":
		box.add_child(_ribbon(title, 38, 128))
	dim.set_meta("box", box)
	holder.scale = Vector2.ONE * 0.9
	holder.modulate.a = 0.0
	var tw := dim.create_tween()
	tw.tween_property(holder, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(holder, "scale", Vector2.ONE, 0.18)
	return dim


## The crying elf on the fail panel: sobs, shakes its head, tears drip.
func _crying_elf() -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 250)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.clip_contents = true
	var elf := TextureRect.new()
	elf.texture = Art.tex("elf_cry")
	elf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	elf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	elf.size = Vector2(260, 260)
	elf.pivot_offset = Vector2(130, 260)
	elf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(elf)
	var tears := Tears.new()
	tears.elf = elf
	tears.set_anchors_preset(Control.PRESET_FULL_RECT)
	tears.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tears)
	holder.resized.connect(func(): elf.position = Vector2((holder.size.x - 260) * 0.5, holder.size.y - 250))
	var sob := elf.create_tween().set_loops()
	sob.tween_property(elf, "scale", Vector2(1.03, 0.96), 0.16).set_trans(Tween.TRANS_SINE)
	sob.parallel().tween_property(elf, "rotation", -0.03, 0.16)
	sob.tween_property(elf, "scale", Vector2(0.98, 1.03), 0.2).set_trans(Tween.TRANS_SINE)
	sob.parallel().tween_property(elf, "rotation", 0.03, 0.2)
	return holder


## A red ribbon with a title on it (panel headers, world names on the map).
func _ribbon(text: String, size: int, height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _ui("ribbon"):
		var r := _tex_rect("ribbon")
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.add_child(r)
	var l := _label(text, size)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	# the ribbon's front band sits a bit below the middle, under the snow
	l.offset_top = height * 0.2
	l.offset_bottom = -height * 0.1
	l.add_theme_color_override("font_outline_color", Color("6e0f16"))
	l.add_theme_constant_override("outline_size", 9)
	c.add_child(l)
	# long titles shrink to stay on the band, clear of the holly at both ends
	c.resized.connect(func():
		var fs := size
		var font := l.get_theme_font("font")
		while fs > 22 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > c.size.x * 0.6:
			fs -= 2
		l.add_theme_font_size_override("font_size", fs))
	return c


func _blur_shader() -> Shader:
	if _blur == null:
		_blur = Shader.new()
		_blur.code = """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount = 1.0;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 3.0 * amount;
	vec3 c = vec3(0.0);
	for (int x = -2; x <= 2; x++) {
		for (int y = -2; y <= 2; y++) {
			c += texture(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * px).rgb;
		}
	}
	c /= 25.0;
	COLOR = vec4(c * mix(1.0, 0.5, amount), 1.0);
}
"""
	return _blur


## Buttons sink a little while pressed.
func _juice(b: Button) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE * 0.93, 0.06))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


func _clear_panels() -> void:
	for c in panel_layer.get_children():
		panel_layer.remove_child(c)
		c.queue_free()


func _full_control() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.theme = theme_ui
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	return c


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _outline(c: Control, size: int) -> void:
	c.add_theme_color_override("font_outline_color", Color("0b1730"))
	c.add_theme_constant_override("outline_size", size)


## variant: "" (red), "Green", "Gold". icon: a file in art/ui without .png.
func _button(text: String, size: int, variant := "", icon := "") -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variant
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 88)
	b.focus_mode = Control.FOCUS_NONE
	_center_text(b, size, variant)
	if icon != "" and _ui(icon):
		# The icon is a child at the edge, not Button.icon: Godot centres the text
		# in the space left beside an icon, which pushed labels off the middle.
		var side := int(size * 1.15)
		var ic := _tex_rect(icon)
		ic.name = "Icon"
		ic.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		# on the middle of the pill face, level with the label (see _center_text)
		ic.offset_top = -side * 0.5 + 1
		ic.offset_bottom = side * 0.5 + 1
		ic.offset_left = 30
		ic.offset_right = 30 + side
		if variant == "Gold":
			ic.self_modulate = Color("5a2a00")
		b.add_child(ic)
		b.button_down.connect(func(): ic.position.y += 3)
		b.button_up.connect(func(): ic.position.y -= 3)
	b.pressed.connect(func(): sfx.play("click"))
	_juice(b)
	return b


## Lowers a button's label onto the middle of the pill. Godot centres the whole
## line box, and Nunito's tall ascent leaves the letters sitting high, more so
## the bigger the font, so each button gets its own copy of the skins with the
## content margins shifted by a share of the font size.
func _center_text(b: Button, size: int, variant: String) -> void:
	var type := variant if variant != "" else "Button"
	var d := roundf(size * TEXT_DROP)
	for st in ["normal", "hover", "pressed", "disabled"]:
		if not theme_ui.has_stylebox(st, type):
			continue
		var sb: StyleBox = theme_ui.get_stylebox(st, type).duplicate()
		sb.content_margin_top += d
		sb.content_margin_bottom = maxf(sb.content_margin_bottom - d, 0.0)
		b.add_theme_stylebox_override(st, sb)


## Puts a _button's icon on the right edge (an arrow pointing on).
func _icon_right(b: Button) -> void:
	var ic: Control = b.get_node_or_null("Icon")
	if ic == null:
		return
	var w := ic.offset_right - ic.offset_left
	ic.anchor_left = 1.0
	ic.anchor_right = 1.0
	ic.offset_left = -30 - w
	ic.offset_right = -30


func _set_icon(b: Button, icon: String) -> void:
	var ic: TextureRect = b.get_node_or_null("Icon")
	if ic:
		ic.texture = _ui(icon)


func _round_button(icon: String, side: float) -> Button:
	var b := Button.new()
	b.theme_type_variation = "Round"
	b.custom_minimum_size = Vector2(side, side)
	b.focus_mode = Control.FOCUS_NONE
	b.icon = _ui(icon)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if b.icon == null:
		b.text = {"icon_back": "←", "icon_pause": "❚❚"}.get(icon, "•")
	b.pressed.connect(func(): sfx.play("click"))
	_juice(b)
	return b


func _ui(name: String) -> Texture2D:
	return Art.tex("ui/" + name)


func _tex_rect(name: String, min_size := Vector2.ZERO) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _ui(name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = min_size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _bg(name: String) -> TextureRect:
	var t := _tex_rect(name)
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return t


## A 9-slice skin from art/ui. m = texture margins, c = content margins (l, t, r, b).
func _box_tex(name: String, m: Array, c: Array, mod := Color.WHITE) -> StyleBoxTexture:
	var t := _ui(name)
	if t == null:
		return null
	var s := StyleBoxTexture.new()
	s.texture = t
	s.texture_margin_left = m[0]
	s.texture_margin_top = m[1]
	s.texture_margin_right = m[2]
	s.texture_margin_bottom = m[3]
	s.content_margin_left = c[0]
	s.content_margin_top = c[1]
	s.content_margin_right = c[2]
	s.content_margin_bottom = c[3]
	s.modulate_color = mod
	return s


func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 30
	var body: FontFile = load("res://fonts/Nunito-ExtraBold.ttf") if ResourceLoader.exists("res://fonts/Nunito-ExtraBold.ttf") else null
	if body:
		body.fallbacks = [ThemeDB.fallback_font]
		th.default_font = body
	title_font = load("res://fonts/Lobster-Regular.ttf") if ResourceLoader.exists("res://fonts/Lobster-Regular.ttf") else null
	if title_font:
		(title_font as FontFile).fallbacks = [body if body else ThemeDB.fallback_font]
	var mk := func(c: Color, border: Color) -> StyleBoxFlat:
		var s := StyleBoxFlat.new()
		s.bg_color = c
		s.set_corner_radius_all(22)
		s.border_color = border
		s.set_border_width_all(0)
		s.border_width_bottom = 6
		s.content_margin_left = 16
		s.content_margin_right = 16
		s.content_margin_top = 8
		s.content_margin_bottom = 8
		return s
	th.set_stylebox("normal", "Button", mk.call(Color("c8333a"), Color("8a1f25")))
	th.set_stylebox("hover", "Button", mk.call(Color("d9454b"), Color("8a1f25")))
	th.set_stylebox("pressed", "Button", mk.call(Color("a8262d"), Color("6d161b")))
	th.set_stylebox("disabled", "Button", mk.call(Color(0.35, 0.35, 0.4, 0.8), Color(0.2, 0.2, 0.25, 0.8)))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color("fff7ec"))
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.6))
	th.set_color("font_hover_color", "Button", Color("ffffff"))
	th.set_color("font_pressed_color", "Button", Color("ffe9c9"))
	th.set_color("font_outline_color", "Button", Color(0.25, 0.04, 0.06, 0.75))
	th.set_constant("outline_size", "Button", 7)
	th.set_constant("h_separation", "Button", 14)
	# textured skins: the pill buttons have snow on the left, so the left edge keeps more
	var skins := {"Button": "btn_red", "Green": "btn_green", "Gold": "btn_gold"}
	for type in skins:
		if type != "Button":
			th.set_type_variation(type, "Button")
		var m := [56, 40, 46, 40]
		var c := [30, 14, 30, 20]
		var n: StyleBox = _box_tex(skins[type], m, c)
		if n == null:
			continue
		th.set_stylebox("normal", type, n)
		th.set_stylebox("hover", type, _box_tex(skins[type], m, c, Color(1.08, 1.08, 1.08)))
		th.set_stylebox("pressed", type, _box_tex(skins[type], m, [30, 18, 30, 16], Color(0.82, 0.82, 0.82)))
		var dis: StyleBox = _box_tex("btn_disabled", m, c)
		if dis:
			th.set_stylebox("disabled", type, dis)
		th.set_stylebox("focus", type, StyleBoxEmpty.new())
	th.set_color("font_outline_color", "Green", Color(0.03, 0.2, 0.08, 0.8))
	th.set_color("font_color", "Gold", Color("5a2a00"))
	th.set_color("font_hover_color", "Gold", Color("5a2a00"))
	th.set_color("font_pressed_color", "Gold", Color("5a2a00"))
	th.set_color("font_outline_color", "Gold", Color(1, 0.95, 0.7, 0.6))
	th.set_color("icon_normal_color", "Gold", Color("5a2a00"))
	th.set_color("icon_hover_color", "Gold", Color("5a2a00"))
	th.set_color("icon_pressed_color", "Gold", Color("5a2a00"))
	# round icon buttons and booster slots: the whole picture, stretched
	for pair in [["Round", "btn_round", 24], ["Slot", "booster_slot", 18]]:
		th.set_type_variation(pair[0], "Button")
		var pad: int = pair[2]
		var n2: StyleBox = _box_tex(pair[1], [0, 0, 0, 0], [pad, pad + 4, pad, pad])
		if n2 == null:
			continue
		th.set_stylebox("normal", pair[0], n2)
		th.set_stylebox("hover", pair[0], _box_tex(pair[1], [0, 0, 0, 0], [pad, pad + 4, pad, pad], Color(1.08, 1.08, 1.08)))
		th.set_stylebox("pressed", pair[0], _box_tex(pair[1], [0, 0, 0, 0], [pad + 3, pad + 7, pad + 3, pad - 3], Color(0.82, 0.82, 0.82)))
		th.set_stylebox("disabled", pair[0], n2)
		th.set_stylebox("focus", pair[0], StyleBoxEmpty.new())
	# the plain frame only: the snow and holly on top are separate pieces (see _panel)
	var panel: StyleBox = _box_tex("panel_frame", [56, 56, 56, 56], [44, 58, 44, 44])
	if panel == null:
		panel = _box_tex("panel", [52, 78, 52, 52], [44, 70, 44, 44])
	if panel == null:
		var pf := StyleBoxFlat.new()
		pf.bg_color = Color("13263a")
		pf.set_corner_radius_all(30)
		pf.border_color = Color("ffd25e")
		pf.set_border_width_all(4)
		pf.content_margin_left = 34
		pf.content_margin_right = 34
		pf.content_margin_top = 30
		pf.content_margin_bottom = 30
		panel = pf
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_color("font_color", "Label", Color("fff7ec"))
	th.set_color("font_outline_color", "Label", Color("0b1730"))
	return th


# ------------------------------------------------------------------ small views

## The boss health bar: a framed slot that empties as ornaments land.
class BossBar extends Control:
	var max_value := 1.0:
		set(v):
			max_value = v
			queue_redraw()
	var value := 1.0:
		set(v):
			value = v
			queue_redraw()

	func _draw() -> void:
		var k := clampf(value / maxf(max_value, 1.0), 0.0, 1.0)
		var fr := Art.tex("ui/boss_bar_frame")
		var fl := Art.tex("ui/boss_bar_fill")
		if fr == null or fl == null:
			draw_rect(Rect2(0, size.y * 0.4, size.x, size.y * 0.3), Color(0, 0, 0, 0.45))
			draw_rect(Rect2(0, size.y * 0.4, size.x * k, size.y * 0.3), Color("ff5a4e"))
			return
		var sc := size.x / fr.get_width()
		draw_texture_rect(fr, Rect2(Vector2.ZERO, fr.get_size() * sc), false)
		# the empty slot inside the frame picture
		var slot := Rect2(Vector2(80, 35) * sc, Vector2(399, 37) * sc)
		if k > 0.0:
			draw_texture_rect_region(fl, Rect2(slot.position, Vector2(slot.size.x * k, slot.size.y)),
				Rect2(0, 0, fl.get_width() * k, fl.get_height()))


## Tears dripping from the crying elf's eyes.
class Tears extends Control:
	var elf: TextureRect
	var drops := []
	var t := 0.0
	var next := 0.0

	func _process(delta: float) -> void:
		t += delta
		next -= delta
		var tex := Art.tex("tear")
		if next <= 0.0 and elf:
			next = randf_range(0.08, 0.18)
			# eye corners in the 512 px picture, then into this control
			for e in [[Vector2(112, 300), -1.0], [Vector2(326, 306), 1.0]]:
				if randf() < 0.7:
					var p: Vector2 = elf.position + elf.size * (e[0] / 512.0)
					drops.append({p = p, v = Vector2(e[1] * randf_range(40, 140), randf_range(-160, -40)), life = 1.2})
		for d in drops:
			d.v.y += 900.0 * delta
			d.p += d.v * delta
			d.life -= delta
		drops = drops.filter(func(d): return d.life > 0.0 and d.p.y < size.y + 20)
		queue_redraw()

	func _draw() -> void:
		var tex := Art.tex("tear")
		for d in drops:
			var a := clampf(d.life * 2.0, 0.0, 1.0)
			if tex:
				draw_set_transform(d.p, d.v.angle() + PI * 0.5 + PI, Vector2.ONE * 0.22)
				draw_texture(tex, -tex.get_size() * 0.5, Color(1, 1, 1, a))
			else:
				draw_circle(d.p, 5.0, Color(0.6, 0.85, 1.0, a))
		draw_set_transform(Vector2.ZERO)


## Paper confetti falling over the win panel for a few seconds.
class Confetti extends Control:
	var parts := []
	var texs := []
	var t := 0.0

	func _ready() -> void:
		for i in 8:
			var tx := Art.tex("ui/conf_%d" % i)
			if tx:
				texs.append(tx)
		var w := get_viewport_rect().size.x
		for i in 45:
			parts.append({p = Vector2(randf() * w, -40.0 - randf() * 700.0),
				v = Vector2(randf_range(-60, 60), randf_range(220, 420)),
				r = randf() * TAU, w = randf_range(-5.0, 5.0), k = i, s = randf_range(0.6, 1.0)})

	func _process(delta: float) -> void:
		t += delta
		for q in parts:
			q.p += q.v * delta
			q.p.x += sin(t * 3.0 + q.k) * 40.0 * delta
			q.r += q.w * delta
		queue_redraw()
		if t > 4.5:
			queue_free()

	func _draw() -> void:
		var cols := [Color("ff5a4e"), Color("ffd84a"), Color("4fc36b"), Color("4aa3ff"), Color.WHITE]
		for q in parts:
			draw_set_transform(q.p, q.r, Vector2.ONE * q.s)
			if texs.is_empty():
				draw_rect(Rect2(-6, -3, 12, 6), cols[q.k % cols.size()])
			else:
				var tx: Texture2D = texs[q.k % texs.size()]
				draw_texture(tx, -tx.get_size() * 0.5)
		draw_set_transform(Vector2.ZERO)
