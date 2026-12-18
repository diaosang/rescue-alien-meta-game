extends Control

const W := 1280.0
const H := 720.0
const C_BG := Color("#101b2d")
const C_INK := Color("#1a2c42")
const C_CREAM := Color("#f9f1dc")
const C_PAPER := Color("#fffaf0")
const C_ORANGE := Color("#d5653a")
const C_TEAL := Color("#287681")
const C_MINT := Color("#b8d9ca")
const C_BLUE := Color("#3e6581")
const C_GOLD := Color("#f4c96b")

var font: Font
var data := {}
var actions: Array = []
var orders: Array = []
var lines: Dictionary = {}
var ui_text: Dictionary = {}
var day := 1
var turn := 0
var age := 8
var credits := 60
var mood := 7
var stamina := 10
var paused := true
var speed := 1.0
var slot_actions: Array[String] = []
var log_lines: Array[String] = []
var note_back := "纸条：今天也要照顾好自己。"
var rng := RandomNumberGenerator.new()
var turn_timer := 0.0
var toast := ""
var toast_time := 0.0
var slot_buttons: Array[Button] = []
var run_btn: Button
var speed_btn: Button
var status_label: Label
var log_label: Label
var credits_label: Label
var day_label: Label
var order_box: VBoxContainer
var diary_label: Label
var title_overlay: ColorRect
var note_panel: Panel
var planet_tex: Texture2D
var house_tex: Texture2D
var child_tex: Texture2D
var alien_tex: Texture2D
var fog_tex: Texture2D
var terminal_tex: Texture2D
var note_tape_tex: Texture2D
var note_tex: Texture2D
var pixel_font: Font
var pixel_font_zh: Font
var title_tex: Texture2D
var world_tex: Texture2D
var oc_atlas: Texture2D
var active_tab: PanelContainer
var game_state: Dictionary = {}
var growth = null
var economy = null
var narrative = null

func _font() -> Font:
	return pixel_font_zh if pixel_font_zh else font

func _ready() -> void:
	load_data()
	font = load("res://assets/NotoSansSC-VF.ttf")
	pixel_font_zh = load("res://assets/pixel.ttf")
	pixel_font = pixel_font_zh
	planet_tex = load("res://assets/planet_backdrop.png")
	house_tex = load("res://assets/lighthouse_house.png")
	child_tex = load("res://assets/child_pixel.png")
	alien_tex = load("res://assets/alien_observer.png")
	fog_tex = load("res://assets/fogwall.svg")
	terminal_tex = load("res://assets/terminal_panel.png")
	note_tape_tex = load("res://assets/note_tape.svg")
	note_tex = load("res://assets/note_paper.png")
	title_tex = load("res://art/title.png")
	world_tex = load("res://art/view0.png")
	oc_atlas = load("res://art/oc1.png")
	rng.seed = 731208
	setup_systems()
	for i in range(10):
		slot_actions.append(["家务", "画画", "上学", "上学", "集市", "集市", "自由", "做饭", "发呆", "休息"][i])
	log_lines = ["终端：欢迎回到糖罐星 HX-07。", "格鲁普主管：把孩子养好，订单别迟到。", "纸条已贴好。冰箱的灯在闪。"]
	consume_narrative_queue()
	setup_ui()
	queue_redraw()

func setup_systems() -> void:
	game_state = {
		"day": 1, "turn": 0, "stage": "Child", "age": 8, "oc_name": "TA", "pronoun": "TA", "you": "纸条",
		"money": 60, "mood": 7, "stamina": 10, "max_stamina": 10, "trust": 50, "close": 50, "cog": 0,
		"fame": 0, "miracle": 0, "rep": 3, "stats": {"BOD": 40, "INT": 40, "TAL": 40, "CHA": 40, "WIL": 40},
		"skills": {"PAINT": 0, "MUSIC": 0, "ACTING": 0, "CRAFT": 0, "WRITING": 0, "COOKING": 0},
		"likes": ["art", "quiet"], "talents": [], "personality": {}, "anchors": [], "fear": "", "flags": {},
		"bag": [], "relations": {}, "gone": [], "plan": [], "target": "", "loc": "LOC_HOME", "observations": [],
		"history": [], "log": [], "done": [], "ps": "", "lethal": false, "queue": [], "ending": "", "board": [], "held": {}
	}
	growth = load("res://growth.gd").new()
	growth.s = game_state
	growth.d = data
	growth.d["by"] = {}
	index_defs()
	growth.d = data
	growth.rng = rng
	growth.init_state()
	economy = load("res://economy.gd").new()
	economy.s = game_state
	economy.d = data
	economy.rng = rng
	economy.init_state()
	narrative = load("res://narrative.gd").new()
	narrative.s = game_state
	narrative.d = data
	narrative.rng = rng
	narrative.economy = economy
	narrative.backup = save_game
	narrative.init_state()
	economy.narrative = narrative
	growth.morning()
	economy.morning()
	narrative.morning()

func index_defs() -> void:
	for key in ["actions", "orders", "buyers", "residents", "events", "items", "shop", "sky", "locations"]:
		var value = data.get(key, [])
		if value is Array:
			for row in value:
				if row is Dictionary and row.has("id"):
					data.by[str(row.id)] = row

func load_data() -> void:
	for path in ["constants", "actions", "orders", "lines", "ui", "buyers", "residents", "events", "items", "shop", "sky", "locations", "story", "systems", "endings", "order_followups", "resident_lines", "scenes"]:
		var f := FileAccess.open("res://data/%s.json" % path, FileAccess.READ)
		if f:
			var parsed = JSON.parse_string(f.get_as_text())
			data[path] = parsed
	if data.has("actions"):
		actions = data.actions
	if data.has("orders"):
		orders = data.orders
	if data.has("lines"):
		lines = data.lines
	if data.has("ui"):
		ui_text = data.ui

func make_label(text: String, size: int, color: Color = C_INK) -> Label:
	var l := Label.new()
	l.text = text
	if font:
		l.add_theme_font_override("font", font)
	if pixel_font_zh and text.find("[") < 0:
		l.add_theme_font_override("font", pixel_font_zh)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func style_button(b: Button, fill := C_PAPER, ink := C_INK, size := 17) -> void:
	if font:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", C_ORANGE)
	b.add_theme_stylebox_override("normal", box(fill, Color("#c6bba4"), 2, 8))
	b.add_theme_stylebox_override("hover", box(Color("#fff1c5"), C_ORANGE, 2, 8))
	b.add_theme_stylebox_override("pressed", box(Color("#ead9b0"), C_ORANGE, 3, 8))
	b.add_theme_stylebox_override("focus", box(fill, C_ORANGE, 2, 8))

func box(fill: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func panel_style(fill: Color, border := Color("#c6bba4"), width := 2) -> StyleBoxFlat:
	return box(fill, border, width, 14)

func setup_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var top := PanelContainer.new()
	top.custom_minimum_size = Vector2(0, 66)
	top.add_theme_stylebox_override("panel", box(Color("#172941"), Color("#304862"), 0, 0))
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 18)
	top_row.add_theme_constant_override("margin_left", 24)
	top.add_child(top_row)
	var brand := make_label("ALIEN  人类培育计划", 24, C_CREAM)
	brand.custom_minimum_size.x = 292
	top_row.add_child(brand)
	var sub := make_label("糖罐星 HX-07  ·  新鲜，从摇篮开始", 14, Color("#a8c2cc"))
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(sub)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	day_label = make_label("", 18, C_CREAM)
	top_row.add_child(day_label)
	credits_label = make_label("", 18, C_GOLD)
	top_row.add_child(credits_label)
	var gear := Button.new()
	gear.text = "⚙"
	gear.custom_minimum_size = Vector2(42, 42)
	style_button(gear, Color("#223b54"), C_CREAM, 20)
	gear.pressed.connect(func(): show_toast("设置已打开：致死订单 当前关闭"))
	top_row.add_child(gear)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	body.add_theme_constant_override("margin_left", 20)
	body.add_theme_constant_override("margin_right", 20)
	body.add_theme_constant_override("margin_top", 16)
	body.add_theme_constant_override("margin_bottom", 14)
	root.add_child(body)
	var world := PanelContainer.new()
	world.custom_minimum_size = Vector2(300, 0)
	world.size_flags_vertical = Control.SIZE_EXPAND_FILL
	world.add_theme_stylebox_override("panel", panel_style(Color("#c6d8ce"), Color("#87a9a0"), 2))
	body.add_child(world)
	var world_box := VBoxContainer.new()
	world_box.add_theme_constant_override("separation", 7)
	world.add_child(world_box)
	var world_title := make_label("观察窗 · 灯塔小屋", 19, C_INK)
	world_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_box.add_child(world_title)
	var scene := Control.new()
	scene.custom_minimum_size = Vector2(0, 290)
	scene.draw.connect(func(): draw_scene(scene))
	world_box.add_child(scene)
	var scene_hint := make_label("玻璃罩外，雾墙像一圈慢慢呼吸的海。", 13, Color("#46666d"))
	scene_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scene_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_box.add_child(scene_hint)
	status_label = make_label("", 15, C_TEAL)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	world_box.add_child(status_label)
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 10)
	body.add_child(center)
	var note_head := HBoxContainer.new()
	center.add_child(note_head)
	var note_title := make_label("纸条  /  NOTE", 22, C_CREAM)
	note_head.add_child(note_title)
	var note_spacer := Control.new()
	note_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_head.add_child(note_spacer)
	var back_btn := Button.new()
	back_btn.text = "查看背面"
	style_button(back_btn, Color("#e3d7ba"), C_INK, 14)
	back_btn.pressed.connect(func(): show_toast(note_back))
	note_head.add_child(back_btn)
	note_panel = Panel.new()
	note_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note_panel.add_theme_stylebox_override("panel", panel_style(C_PAPER, Color("#d5c8ad"), 2))
	center.add_child(note_panel)
	if note_tex:
		var paper_art := TextureRect.new()
		paper_art.texture = note_tex
		paper_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		paper_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paper_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		paper_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		note_panel.add_child(paper_art)
	var note_box := VBoxContainer.new()
	note_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	note_box.add_theme_constant_override("separation", 8)
	note_panel.add_child(note_box)
	var note_meta := HBoxContainer.new()
	note_box.add_child(note_meta)
	var ntitle := make_label("第三天，秋天。今天：", 21, C_INK)
	note_meta.add_child(ntitle)
	var signature := make_label("★  你的签名", 15, Color("#76818a"))
	signature.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	signature.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note_meta.add_child(signature)
	var periods := HBoxContainer.new()
	note_box.add_child(periods)
	for p in ["清晨  1–2", "上午  3–4", "午后  5–6", "傍晚  7–8", "夜晚  9–10"]:
		var pl := make_label(p, 13, C_TEAL)
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		periods.add_child(pl)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	note_box.add_child(grid)
	for i in range(10):
		var b := Button.new()
		b.custom_minimum_size = Vector2(132, 76)
		b.text = "%02d\n%s" % [i + 1, slot_actions[i]]
		b.tooltip_text = "点击更换行动"
		style_button(b, Color("#fffaf0"), C_INK, 18)
		b.pressed.connect(func(idx=i): cycle_slot(idx))
		grid.add_child(b)
		slot_buttons.append(b)
	var post := make_label("附言：下午记得戴围巾。", 16, Color("#67727b"))
	note_box.add_child(post)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	center.add_child(bottom)
	run_btn = Button.new()
	run_btn.text = "▶ 继续"
	run_btn.custom_minimum_size = Vector2(110, 40)
	style_button(run_btn, C_TEAL, Color.WHITE, 17)
	run_btn.pressed.connect(toggle_run)
	bottom.add_child(run_btn)
	var step := Button.new()
	step.text = "单步"
	step.custom_minimum_size = Vector2(82, 40)
	style_button(step, Color("#d2dde0"), C_INK, 16)
	step.pressed.connect(func(): advance_turn())
	bottom.add_child(step)
	speed_btn = Button.new()
	speed_btn.text = "1×"
	speed_btn.custom_minimum_size = Vector2(70, 40)
	style_button(speed_btn, Color("#203850"), C_CREAM, 16)
	speed_btn.pressed.connect(toggle_speed)
	bottom.add_child(speed_btn)
	var save := Button.new()
	save.text = "保存"
	save.custom_minimum_size = Vector2(70, 40)
	style_button(save, Color("#d2dde0"), C_INK, 16)
	save.pressed.connect(save_game)
	bottom.add_child(save)
	var load := Button.new()
	load.text = "读档"
	load.custom_minimum_size = Vector2(70, 40)
	style_button(load, Color("#d2dde0"), C_INK, 16)
	load.pressed.connect(load_game)
	bottom.add_child(load)
	var hint := make_label("两回合之间：查订单、写日记、看天象都不花时间", 13, Color("#88969b"))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(hint)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(292, 0)
	right.add_theme_constant_override("separation", 10)
	body.add_child(right)
	var order_panel := PanelContainer.new()
	order_panel.custom_minimum_size = Vector2(0, 238)
	order_panel.add_theme_stylebox_override("panel", panel_style(Color("#e7d4ad"), Color("#b79562"), 2))
	right.add_child(order_panel)
	var order_inner := VBoxContainer.new()
	order_inner.add_theme_constant_override("separation", 6)
	order_panel.add_child(order_inner)
	if terminal_tex:
		var terminal_art := TextureRect.new()
		terminal_art.texture = terminal_tex
		terminal_art.custom_minimum_size = Vector2(0, 54)
		terminal_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		terminal_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		terminal_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		order_inner.add_child(terminal_art)
	var order_title := make_label("订单板  /  TERMINAL", 18, C_INK)
	order_inner.add_child(order_title)
	order_box = order_inner
	build_orders()
	var diary_panel := PanelContainer.new()
	diary_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diary_panel.add_theme_stylebox_override("panel", panel_style(Color("#e9eef0"), Color("#9ab1b5"), 2))
	right.add_child(diary_panel)
	var diary_inner := VBoxContainer.new()
	diary_panel.add_child(diary_inner)
	diary_inner.add_child(make_label("记事本  /  NOTEBOOK", 18, C_INK))
	diary_label = make_label("", 14, Color("#385361"))
	diary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diary_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diary_inner.add_child(diary_label)
	var tabs := HBoxContainer.new()
	diary_inner.add_child(tabs)
	for t in ["档案", "地图", "商店", "天象"]:
		var tb := Button.new()
		tb.text = t
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		style_button(tb, Color("#d7e2e4"), C_INK, 13)
		tb.pressed.connect(func(name=t): show_tab(name))
		tabs.add_child(tb)
	update_ui()
	show_title_overlay()

func icon_for_action(action_name: String) -> Texture2D:
	var map := {"读书":"ACT_READ", "画画":"ACT_DRAW", "唱歌练琴":"ACT_MUSIC", "做手工":"ACT_CRAFT", "写东西":"ACT_WRITE", "做饭":"ACT_COOK", "家务":"ACT_CHORE", "发呆":"ACT_IDLE", "陪苏婆婆":"ACT_SU", "休息":"ACT_REST", "上学":"ACT_SCHOOL", "去集市":"ACT_MARKET", "去剧场":"ACT_THEATER", "去镜湖":"ACT_LAKE", "去诊所帮忙":"ACT_CLINIC", "帮工":"ACT_HELP", "兼职":"ACT_JOB", "森林探险":"ACT_EXPLORE", "找人玩":"ACT_VISIT", "夜游":"ACT_NIGHTWALK", "自习":"ACT_STUDY", "约会":"ACT_DATE", "订单工作":"ACT_ORDER", "自由":"ACT_FREE"}
	var id: String = map.get(action_name, "ACT_FREE")
	return load("res://art/%s.png" % id)

func setup_vertical_ui() -> void:
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var top := PanelContainer.new()
	top.custom_minimum_size = Vector2(0, 136)
	top.add_theme_stylebox_override("panel", box(Color("#172941"), Color("#304862"), 0, 0))
	root.add_child(top)
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 5)
	top_box.add_theme_constant_override("margin_left", 30)
	top_box.add_theme_constant_override("margin_right", 30)
	top_box.add_theme_constant_override("margin_top", 16)
	top.add_child(top_box)
	var top_row := HBoxContainer.new()
	top_box.add_child(top_row)
	var brand := make_label("ALIEN  人类培育计划", 30, C_CREAM)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(brand)
	day_label = make_label("", 21, C_CREAM)
	top_row.add_child(day_label)
	credits_label = make_label("", 21, C_GOLD)
	top_row.add_child(credits_label)
	var gear := Button.new()
	gear.text = "⚙"
	gear.custom_minimum_size = Vector2(48, 44)
	style_button(gear, Color("#223b54"), C_CREAM, 22)
	gear.pressed.connect(func(): show_toast("设置已打开 · 致死订单当前关闭"))
	top_row.add_child(gear)
	var sub := make_label("糖罐星 HX-07   ·   新鲜，从摇篮开始", 16, Color("#a8c2cc"))
	top_box.add_child(sub)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var main := VBoxContainer.new()
	main.custom_minimum_size.x = 1010
	main.add_theme_constant_override("separation", 14)
	main.add_theme_constant_override("margin_left", 30)
	main.add_theme_constant_override("margin_right", 30)
	main.add_theme_constant_override("margin_top", 18)
	main.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(main)
	var world := PanelContainer.new()
	world.custom_minimum_size = Vector2(0, 508)
	world.add_theme_stylebox_override("panel", panel_style(Color("#c6d8ce"), Color("#87a9a0"), 3))
	main.add_child(world)
	var world_box := VBoxContainer.new()
	world_box.add_theme_constant_override("separation", 7)
	world.add_child(world_box)
	var world_title := make_label("观察窗  ·  灯塔小屋", 24, C_INK)
	world_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_box.add_child(world_title)
	var scene := Control.new()
	scene.custom_minimum_size = Vector2(0, 360)
	scene.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene.draw.connect(func(): draw_scene(scene))
	world_box.add_child(scene)
	var scene_hint := make_label("玻璃罩外，雾墙像一圈慢慢呼吸的海。", 16, Color("#46666d"))
	scene_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_box.add_child(scene_hint)
	status_label = make_label("", 18, C_TEAL)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	world_box.add_child(status_label)
	var note_panel_v := PanelContainer.new()
	note_panel_v.custom_minimum_size = Vector2(0, 560)
	note_panel_v.add_theme_stylebox_override("panel", panel_style(C_PAPER, Color("#d5c8ad"), 3))
	main.add_child(note_panel_v)
	var note_box_v := VBoxContainer.new()
	note_box_v.add_theme_constant_override("separation", 10)
	note_panel_v.add_child(note_box_v)
	var note_header := HBoxContainer.new()
	note_box_v.add_child(note_header)
	var note_title_v := make_label("纸条  /  NOTE", 26, C_INK)
	note_title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_header.add_child(note_title_v)
	var back_btn_v := Button.new()
	back_btn_v.text = "查看背面"
	style_button(back_btn_v, Color("#e3d7ba"), C_INK, 16)
	back_btn_v.pressed.connect(func(): show_toast(note_back))
	note_header.add_child(back_btn_v)
	var meta_v := make_label("第三天，秋天。今天安排：", 21, C_INK)
	note_box_v.add_child(meta_v)
	var periods_v := HBoxContainer.new()
	note_box_v.add_child(periods_v)
	for p in ["清晨 1–2", "上午 3–4", "午后 5–6", "傍晚 7–8", "夜晚 9–10"]:
		var pl := make_label(p, 15, C_TEAL)
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		periods_v.add_child(pl)
	var grid_v := GridContainer.new()
	grid_v.columns = 5
	grid_v.add_theme_constant_override("h_separation", 10)
	grid_v.add_theme_constant_override("v_separation", 10)
	grid_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note_box_v.add_child(grid_v)
	for i in range(10):
		var b := Button.new()
		b.custom_minimum_size = Vector2(185, 112)
		b.text = "%02d\n%s" % [i + 1, slot_actions[i]]
		b.icon = icon_for_action(slot_actions[i])
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		style_button(b, Color("#fffaf0"), C_INK, 20)
		b.pressed.connect(func(idx=i): cycle_slot(idx))
		grid_v.add_child(b)
		slot_buttons.append(b)
	var post_v := make_label("附言：下午记得戴围巾。", 18, Color("#67727b"))
	note_box_v.add_child(post_v)
	var orders_v := PanelContainer.new()
	orders_v.custom_minimum_size = Vector2(0, 296)
	orders_v.add_theme_stylebox_override("panel", panel_style(Color("#e7d4ad"), Color("#b79562"), 3))
	main.add_child(orders_v)
	var order_inner_v := VBoxContainer.new()
	order_inner_v.add_theme_constant_override("separation", 8)
	orders_v.add_child(order_inner_v)
	var order_title_v := make_label("订单板  /  TERMINAL", 23, C_INK)
	order_inner_v.add_child(order_title_v)
	order_box = order_inner_v
	build_orders()
	var diary_panel_v := PanelContainer.new()
	diary_panel_v.custom_minimum_size = Vector2(0, 286)
	diary_panel_v.add_theme_stylebox_override("panel", panel_style(Color("#e9eef0"), Color("#9ab1b5"), 3))
	main.add_child(diary_panel_v)
	var diary_inner_v := VBoxContainer.new()
	diary_inner_v.add_theme_constant_override("separation", 8)
	diary_panel_v.add_child(diary_inner_v)
	diary_inner_v.add_child(make_label("记事本  /  NOTEBOOK", 23, C_INK))
	diary_label = make_label("", 16, Color("#385361"))
	diary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diary_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	diary_inner_v.add_child(diary_label)
	var tabs_v := HBoxContainer.new()
	diary_inner_v.add_child(tabs_v)
	for t in ["档案", "地图", "商店", "天象"]:
		var tb := Button.new()
		tb.text = t
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		style_button(tb, Color("#d7e2e4"), C_INK, 16)
		tb.pressed.connect(func(name=t): show_tab(name))
		tabs_v.add_child(tb)
	var bottom := PanelContainer.new()
	bottom.custom_minimum_size = Vector2(0, 110)
	bottom.add_theme_stylebox_override("panel", box(Color("#172941"), Color("#304862"), 0, 0))
	root.add_child(bottom)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	actions.add_theme_constant_override("margin_left", 30)
	actions.add_theme_constant_override("margin_right", 30)
	bottom.add_child(actions)
	run_btn = Button.new()
	run_btn.text = "▶ 继续"
	run_btn.custom_minimum_size = Vector2(190, 72)
	style_button(run_btn, C_TEAL, Color.WHITE, 24)
	run_btn.pressed.connect(toggle_run)
	actions.add_child(run_btn)
	var step_v := Button.new()
	step_v.text = "单步"
	step_v.custom_minimum_size = Vector2(150, 72)
	style_button(step_v, Color("#d2dde0"), C_INK, 22)
	step_v.pressed.connect(func(): advance_turn())
	actions.add_child(step_v)
	speed_btn = Button.new()
	speed_btn.text = "1×"
	speed_btn.custom_minimum_size = Vector2(125, 72)
	style_button(speed_btn, Color("#203850"), C_CREAM, 22)
	speed_btn.pressed.connect(toggle_speed)
	actions.add_child(speed_btn)
	var save_v := Button.new()
	save_v.text = "保存"
	save_v.custom_minimum_size = Vector2(125, 72)
	style_button(save_v, Color("#d2dde0"), C_INK, 22)
	save_v.pressed.connect(save_game)
	actions.add_child(save_v)
	var load_v := Button.new()
	load_v.text = "读档"
	load_v.custom_minimum_size = Vector2(125, 72)
	style_button(load_v, Color("#d2dde0"), C_INK, 22)
	load_v.pressed.connect(load_game)
	actions.add_child(load_v)
	var hint_v := make_label("纸条安排\n两回合之间自由查看", 15, Color("#a8c2cc"))
	hint_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	actions.add_child(hint_v)
	update_ui()

func show_title_overlay() -> void:
	title_overlay = ColorRect.new()
	title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_overlay.color = Color(0.04, 0.09, 0.16, 0.93)
	add_child(title_overlay)
	if title_tex:
		var title_art := TextureRect.new()
		title_art.texture = title_tex
		title_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		title_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		title_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		title_art.modulate = Color(0.82, 0.88, 0.96, 1.0)
		title_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_overlay.add_child(title_art)
	var boxp := VBoxContainer.new()
	if get_viewport_rect().size.y > get_viewport_rect().size.x:
		boxp.position = Vector2(70, 560)
		boxp.size = Vector2(940, 760)
	else:
		boxp.position = Vector2(180, 120)
		boxp.size = Vector2(920, 480)
	boxp.add_theme_constant_override("separation", 12)
	title_overlay.add_child(boxp)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 12 if get_viewport_rect().size.y > get_viewport_rect().size.x else 28
	boxp.add_child(spacer)
	var logo := make_label("ALIEN", 82 if get_viewport_rect().size.y > get_viewport_rect().size.x else 64, C_GOLD)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boxp.add_child(logo)
	var title := make_label("人类培育计划", 50 if get_viewport_rect().size.y > get_viewport_rect().size.x else 38, C_CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boxp.add_child(title)
	var quote := make_label("“你是外星人。上司交给你一颗叫糖罐星的人类培育星球。”", 22 if get_viewport_rect().size.y > get_viewport_rect().size.x else 18, Color("#abc4cf"))
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boxp.add_child(quote)
	var art := Control.new()
	art.custom_minimum_size.y = 250 if get_viewport_rect().size.y > get_viewport_rect().size.x else 150
	art.draw.connect(func(): draw_title_art(art))
	boxp.add_child(art)
	var start := Button.new()
	start.text = "开始工作"
	start.custom_minimum_size = Vector2(330, 74) if get_viewport_rect().size.y > get_viewport_rect().size.x else Vector2(260, 58)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	style_button(start, C_ORANGE, Color.WHITE, 28 if get_viewport_rect().size.y > get_viewport_rect().size.x else 22)
	start.pressed.connect(func():
		title_overlay.queue_free()
		title_overlay = null
		update_ui()
	)
	boxp.add_child(start)
	var small := make_label("M1 原型  ·  10 回合 / 日  ·  日结自动存档", 14, Color("#718b98"))
	small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boxp.add_child(small)

func draw_title_art(c: Control) -> void:
	if alien_tex:
		c.draw_texture_rect(alien_tex, Rect2(396, 8, 128, 128), false)
		return
	c.draw_circle(Vector2(460, 75), 58, Color("#3c6b7b"))
	c.draw_circle(Vector2(460, 75), 44, Color("#274b61"))
	c.draw_circle(Vector2(440, 60), 8, C_GOLD)
	c.draw_circle(Vector2(480, 60), 8, C_GOLD)
	c.draw_line(Vector2(447, 89), Vector2(473, 89), C_MINT, 4)
	c.draw_line(Vector2(460, 16), Vector2(460, 0), C_GOLD, 3)
	c.draw_line(Vector2(420, 25), Vector2(406, 8), C_GOLD, 3)
	c.draw_line(Vector2(500, 25), Vector2(514, 8), C_GOLD, 3)

func draw_scene(c: Control) -> void:
	var s := c.size
	if world_tex:
		c.draw_texture_rect(world_tex, Rect2(Vector2.ZERO, s), false)
		if oc_atlas:
			c.draw_texture_rect_region(oc_atlas, Rect2(s.x * 0.47, s.y * 0.47, 38, 44), Rect2(0, 0, 32, 36))
		return
	if planet_tex:
		c.draw_texture_rect(planet_tex, Rect2(Vector2.ZERO, s), false)
		if house_tex:
			c.draw_texture_rect(house_tex, Rect2(s.x * 0.18, s.y * 0.31, s.x * 0.54, s.y * 0.55), false)
		if child_tex:
			c.draw_texture_rect(child_tex, Rect2(s.x * 0.44, s.y * 0.39, s.x * 0.14, s.y * 0.36), false)
		if alien_tex:
			c.draw_texture_rect(alien_tex, Rect2(s.x * 0.76, s.y * 0.10, s.x * 0.20, s.x * 0.20), false)
		return
	c.draw_rect(Rect2(Vector2.ZERO, s), Color("#7ab1b4"))
	c.draw_rect(Rect2(0, s.y * 0.58, s.x, s.y * 0.42), Color("#9fc8ad"))
	for i in range(9):
		var x = 12 + i * 39
		c.draw_circle(Vector2(x, 55 + (i % 3) * 20), 22, Color(0.9, 0.96, 0.88, 0.18))
	for i in range(7):
		var x = 15 + i * 50
		c.draw_line(Vector2(x, s.y * 0.58), Vector2(x + 20, s.y * 0.42), Color("#73a48d"), 3)
	# lighthouse cottage
	var house := Rect2(s.x * 0.28, s.y * 0.33, s.x * 0.44, s.y * 0.40)
	c.draw_rect(house, Color("#e9d8ac"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(house.position.x - 14, house.position.y), Vector2(house.position.x + house.size.x * 0.5, house.position.y - 55), Vector2(house.end.x + 14, house.position.y)]), Color("#c16d4b"))
	c.draw_rect(Rect2(house.position + Vector2(22, 40), Vector2(38, 42)), Color("#4f7480"))
	c.draw_rect(Rect2(house.position + Vector2(house.size.x - 55, 55), Vector2(28, 60)), Color("#5c4750"))
	# window glow and child silhouette
	c.draw_rect(Rect2(house.position + Vector2(90, 35), Vector2(55, 50)), Color("#f4c96b"))
	c.draw_circle(house.position + Vector2(118, 50), 11, Color("#35546a"))
	c.draw_rect(Rect2(house.position + Vector2(108, 61), Vector2(20, 26)), Color("#35546a"))
	c.draw_line(house.position + Vector2(108, 74), house.position + Vector2(95, 88), Color("#35546a"), 5)
	c.draw_line(house.position + Vector2(128, 74), house.position + Vector2(141, 88), Color("#35546a"), 5)
	# alien watcher
	c.draw_circle(Vector2(s.x * 0.84, s.y * 0.25), 28, Color("#28596c"))
	c.draw_circle(Vector2(s.x * 0.81, s.y * 0.24), 5, C_GOLD)
	c.draw_circle(Vector2(s.x * 0.87, s.y * 0.24), 5, C_GOLD)
	c.draw_line(Vector2(s.x * 0.84, s.y * 0.02), Vector2(s.x * 0.84, s.y * 0.14), C_GOLD, 3)
	c.draw_line(Vector2(s.x * 0.81, s.y * 0.10), Vector2(s.x * 0.78, s.y * 0.03), C_GOLD, 3)
	c.draw_line(Vector2(s.x * 0.87, s.y * 0.10), Vector2(s.x * 0.90, s.y * 0.03), C_GOLD, 3)
	# stars
	for p in [Vector2(30,28),Vector2(180,65),Vector2(255,20),Vector2(650,45),Vector2(720,22)]:
		c.draw_circle(p, 2.5, C_CREAM)

func build_orders() -> void:
	for child in order_box.get_children().slice(1):
		child.queue_free()
	var sample := [
		["ORD_C01", "给孩子们讲一个睡前故事", 18, "公开单"],
		["ORD_C04", "一幅像样的画（质量≥40）", 32, "公开单"],
		["ORD_T01", "在集市唱一首歌", 46, "插单 · 还剩 2 回合"]
	]
	for item in sample:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", box(Color("#f6e9c8"), Color("#c8a875"), 1, 8))
		order_box.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)
		var text := make_label("%s\n%s\n%s" % [item[0], item[1], item[3]], 12, C_INK)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var price := VBoxContainer.new()
		row.add_child(price)
		var p := make_label("+%d" % item[2], 16, C_ORANGE)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		price.add_child(p)
		var take := Button.new()
		take.text = "接单"
		style_button(take, C_ORANGE, Color.WHITE, 12)
		take.pressed.connect(func(id=item[0], reward=item[2]): accept_order(id, reward))
		price.add_child(take)

func accept_order(id: String, reward: int) -> void:
	credits += reward
	game_state.money = credits
	log_lines.push_front("订单 %s 已交付，入账 %d 星币。" % [id, reward])
	show_toast("订单完成  +%d 星币" % reward)
	update_ui()

func cycle_slot(i: int) -> void:
	var choices := ["自由", "家务", "画画", "读书", "上学", "集市", "做饭", "休息", "陪苏婆婆", "森林探险"]
	var idx := choices.find(slot_actions[i])
	slot_actions[i] = choices[(idx + 1) % choices.size()]
	slot_buttons[i].text = "%02d\n%s" % [i + 1, slot_actions[i]]
	show_toast("第 %d 格：%s" % [i + 1, slot_actions[i]])

func toggle_run() -> void:
	paused = not paused
	update_ui()

func toggle_speed() -> void:
	speed = 3.0 if speed == 1.0 else 1.0
	speed_btn.text = "3×" if speed == 3.0 else "1×"
	show_toast("时间流速：%s" % speed_btn.text)

func advance_turn() -> void:
	if day > 41:
		return
	if turn >= 10:
		end_day()
		return
	turn += 1
	var action := slot_actions[turn - 1]
	var action_id := action_to_id(action)
	# Keep the shared narrative state aligned with the visible paper strip.
	# narrative.tick() advances s.turn itself, so provide the previous turn.
	game_state.day = day
	game_state.turn = turn - 1
	game_state.age = age
	game_state.stage = "Child" if day <= 16 else ("Teen" if day <= 28 else ("Youth" if day <= 40 else "Adult"))
	game_state.done = [action_id]
	game_state.plan = slot_actions.map(func(slot): return action_to_id(slot))
	game_state.loc = action_to_location(action)
	game_state.money = credits
	game_state.mood = mood
	game_state.stamina = stamina
	var gain := 1 + (1 if action in ["画画", "读书", "上学", "森林探险"] else 0)
	if growth:
		var prep: Dictionary = growth.prepare(action_id)
		var result: Dictionary = growth.execute(prep, 0, "")
		if result.has("line") and str(result.line) != "":
			log_lines.push_front("TA：%s" % str(result.line))
		if result.has("gain") and str(result.gain) != "":
			log_lines.push_front("成长：%s" % str(result.gain))
	if economy:
		economy.tick()
		credits = int(game_state.get("money", credits))
	if narrative:
		narrative.tick()
		consume_narrative_queue()
		credits = int(game_state.get("money", credits))
	stamina = maxi(0, stamina - (0 if action in ["自由", "发呆"] else 1))
	mood = clampi(mood + (1 if action in ["休息", "自由", "陪苏婆婆"] else 0) - (1 if stamina <= 2 else 0), 0, 10)
	credits += 2 if action == "集市" else 0
	var lines_pool := ["今天的风从湖面吹过来。", "我把画藏在床底，等它自己长大。", "纸条，你看见了吗？", "苏婆婆说，慢一点也没关系。", "集市上的灯比昨天亮。"]
	var line: String = lines_pool[rng.randi_range(0, lines_pool.size() - 1)]
	log_lines.push_front("回合 %d · %s：%s" % [turn, action, line])
	if turn == 10:
		paused = true
		show_toast("10 回合完成。按继续进行日结。")
	update_ui()

func action_to_id(action_name: String) -> String:
	var map := {"读书":"ACT_READ", "画画":"ACT_DRAW", "唱歌练琴":"ACT_MUSIC", "做手工":"ACT_CRAFT", "写东西":"ACT_WRITE", "做饭":"ACT_COOK", "家务":"ACT_CHORE", "发呆":"ACT_IDLE", "陪苏婆婆":"ACT_SU", "休息":"ACT_REST", "上学":"ACT_SCHOOL", "集市":"ACT_MARKET", "去集市":"ACT_MARKET", "去剧场":"ACT_THEATER", "去镜湖":"ACT_LAKE", "去诊所帮忙":"ACT_CLINIC", "帮工":"ACT_HELP", "兼职":"ACT_JOB", "森林探险":"ACT_EXPLORE", "找人玩":"ACT_VISIT", "夜游":"ACT_NIGHTWALK", "自习":"ACT_STUDY", "约会":"ACT_DATE", "订单工作":"ACT_ORDER", "自由":"ACT_FREE"}
	return str(map.get(action_name, "ACT_FREE"))

func action_to_location(action_name: String) -> String:
	var map := {"集市":"LOC_MARKET", "去集市":"LOC_MARKET", "去剧场":"LOC_THEATER", "去镜湖":"LOC_LAKE", "森林探险":"LOC_FOREST", "去诊所帮忙":"LOC_CLINIC", "帮工":"LOC_TOWN", "兼职":"LOC_TOWN", "找人玩":"LOC_HOME", "夜游":"LOC_TOWN", "上学":"LOC_SCHOOL", "订单工作":"LOC_TOWN"}
	return str(map.get(action_name, "LOC_HOME"))

func end_day() -> void:
	day += 1
	turn = 0
	age = 8 + int((day - 1) / 4)
	stamina = 10 if age < 15 else 12
	mood = clampi(mood + 1, 0, 10)
	game_state.day = day
	game_state.turn = 0
	game_state.age = age
	game_state.money = credits
	game_state.mood = mood
	game_state.stamina = stamina
	if narrative:
		narrative.morning()
		consume_narrative_queue()
	credits = int(game_state.get("money", credits))
	paused = true
	log_lines.push_front("第 %d 天日结完成。" % [day - 1])
	save_game()
	show_toast("日结完成 · 新的一天开始")
	update_ui()

func consume_narrative_queue() -> void:
	if not game_state or not game_state.has("queue"):
		return
	while not game_state.queue.is_empty():
		var row = game_state.queue.pop_front()
		if row is Array and row.size() >= 2:
			log_lines.push_front("%s：%s" % [str(row[0]), str(row[1])])

func _process(delta: float) -> void:
	if not paused and not is_instance_valid(title_overlay):
		turn_timer += delta
		if turn_timer > (4.0 if speed == 1.0 else 1.3):
			turn_timer = 0.0
			advance_turn()
	if toast_time > 0:
		toast_time -= delta
		if toast_time <= 0:
			toast = ""
			queue_redraw()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_pause"):
		toggle_run()
	if event.is_action_pressed("step_turn"):
		advance_turn()

func show_toast(message: String) -> void:
	toast = message
	toast_time = 2.8
	queue_redraw()

func show_tab(name: String) -> void:
	if active_tab and is_instance_valid(active_tab):
		active_tab.queue_free()
	var overlay := PanelContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	overlay.position = Vector2(-340, -250)
	overlay.size = Vector2(680, 500)
	overlay.add_theme_stylebox_override("panel", panel_style(C_PAPER, C_ORANGE, 3))
	add_child(overlay)
	active_tab = overlay
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	overlay.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var h := make_label(name, 25, C_INK)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(h)
	var close := Button.new()
	close.text = "×"
	close.custom_minimum_size = Vector2(44, 38)
	style_button(close, C_ORANGE, Color.WHITE, 22)
	close.pressed.connect(func(): overlay.queue_free(); active_tab = null)
	head.add_child(close)
	var body := make_label("", 17, C_INK)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	if name == "档案":
		body.text = "主培育个体 · TA\n年龄 %d 岁  ·  心情 %d/10\n\n体能  42     智力  38     才华  51\n魅力  46     心性  44\n\n专长：绘画 Lv.2  ·  写作 Lv.1\n\n信任 ███████░░░ 50\n亲近 ███████░░░ 50\n认知 0  ·  估价 1,280 星币" % [age, mood]
	elif name == "地图":
		body.text = "糖罐镇 · 玻璃罩内\n\n⌂ 灯塔小屋       学校 · 集市广场\n◌ 镜湖            小剧场 · 诊所\n♧ 后山森林        镇长家 · 雾墙边缘\n\n居民气泡：青绿色=平静  橙色=心事  粉色=想念"
	elif name == "商店":
		body.text = "罗太太的杂货铺\n\n雨伞             8 星币\n糖               2 星币\n小礼物           5 星币\n好一点的颜料    30 星币\n旧口琴          25 星币\n\n点击商品即可购买。今天换一批免费。"
	elif name == "天象":
		body.text = "外星干预终端\n\n下雨             10 星币   神迹 +0\n放晴             10 星币   神迹 +0\n空投             物品价+5  神迹 +3\n托梦             30 星币   神迹 +2\n熄灯             20 星币   神迹 +2\n\n“别让他们看见你的手。”"
	show_toast(name + "已打开")

func update_ui() -> void:
	if not is_instance_valid(day_label):
		return
	day_label.text = "第 %02d 天  ·  %s岁  ·  %s" % [day, age, "暂停" if paused else "执行中"]
	credits_label.text = "✦ %d" % credits
	status_label.text = "TA  ·  心情 %d/10   体力 %d/%d\n当前回合 %d/10  ·  意愿正在结算\n信任 50   亲近 50   认知 0" % [mood, stamina, 10 if age < 15 else 12, turn]
	run_btn.text = "▶ 继续" if paused else "Ⅱ 暂停"
	diary_label.text = "今天的工作记录\n\n" + "\n".join(log_lines.slice(0, 7)) + "\n\n提示：低心情会让成长减半。\n日结会自动保存当前回合与随机种子。"
	for i in range(slot_buttons.size()):
		slot_buttons[i].text = "%02d\n%s" % [i + 1, slot_actions[i]]
	
func save_game() -> void:
	var state := {"day": day, "turn": turn, "age": age, "credits": credits, "mood": mood, "stamina": stamina, "slots": slot_actions, "rng_state": str(rng.state)}
	var f := FileAccess.open("user://slot_1.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(state))
	show_toast("已保存 · slot_1")

func load_game() -> void:
	var f := FileAccess.open("user://slot_1.json", FileAccess.READ)
	if not f:
		show_toast("还没有存档")
		return
	var state = JSON.parse_string(f.get_as_text())
	day = state.day
	turn = state.turn
	age = state.age
	credits = state.credits
	mood = state.mood
	stamina = state.stamina
	slot_actions.assign(state.slots)
	rng.state = int(state.rng_state)
	paused = true
	show_toast("已读档 · 后续随机结果将保持一致")
	update_ui()

func draw_title_overlay() -> void:
	pass

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), C_BG)
	if toast != "":
		var tw: float = min(520.0, size.x - 40.0)
		var r := Rect2(Vector2((size.x - tw) * 0.5, size.y - 64), Vector2(tw, 42))
		draw_style_box(box(Color("#203850"), C_GOLD, 2, 10), r)
		if font:
			draw_string(font, r.position + Vector2(18, 27), toast, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, C_CREAM)
