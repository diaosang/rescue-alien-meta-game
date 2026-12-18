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

func _ready() -> void:
	load_data()
	font = load("res://assets/NotoSansSC-VF.ttf")
	pixel_font = load("res://assets/fusion-pixel-font-12px-proportional-latin.ttf")
	pixel_font_zh = load("res://assets/fusion-pixel-font-12px-proportional-zh_hans.ttf")
	planet_tex = load("res://assets/planet_backdrop.png")
	house_tex = load("res://assets/lighthouse_house.png")
	child_tex = load("res://assets/child_pixel.png")
	alien_tex = load("res://assets/alien_observer.png")
	fog_tex = load("res://assets/fogwall.svg")
	terminal_tex = load("res://assets/terminal_panel.png")
	note_tape_tex = load("res://assets/note_tape.svg")
	note_tex = load("res://assets/note_paper.png")
	rng.seed = 731208
	for i in range(10):
		slot_actions.append(["家务", "画画", "上学", "上学", "集市", "集市", "自由", "做饭", "发呆", "休息"][i])
	log_lines = ["终端：欢迎回到糖罐星 HX-07。", "格鲁普主管：把孩子养好，订单别迟到。", "纸条已贴好。冰箱的灯在闪。"]
	setup_ui()
	queue_redraw()

func load_data() -> void:
	for path in ["constants", "actions", "orders", "lines", "ui"]:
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
	l.add_theme_font_override("font", font)
	if pixel_font_zh and text.find("[") < 0:
		l.add_theme_font_override("font", pixel_font_zh)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func style_button(b: Button, fill := C_PAPER, ink := C_INK, size := 17) -> void:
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
		tb.pressed.connect(func(name=t): show_toast(name + "面板将在下一阶段开放"))
		tabs.add_child(tb)
	update_ui()
	show_title_overlay()

func show_title_overlay() -> void:
	title_overlay = ColorRect.new()
	title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_overlay.color = Color(0.04, 0.09, 0.16, 0.93)
	add_child(title_overlay)
	var boxp := VBoxContainer.new()
	boxp.position = Vector2(180, 120)
	boxp.size = Vector2(920, 480)
	boxp.add_theme_constant_override("separation", 12)
	title_overlay.add_child(boxp)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 28
	boxp.add_child(spacer)
	var logo := make_label("ALIEN", 64, C_GOLD)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boxp.add_child(logo)
	var title := make_label("人类培育计划", 38, C_CREAM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boxp.add_child(title)
	var quote := make_label("“你是外星人。上司交给你一颗叫糖罐星的人类培育星球。”", 18, Color("#abc4cf"))
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boxp.add_child(quote)
	var art := Control.new()
	art.custom_minimum_size.y = 150
	art.draw.connect(func(): draw_title_art(art))
	boxp.add_child(art)
	var start := Button.new()
	start.text = "开始工作"
	start.custom_minimum_size = Vector2(260, 58)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	style_button(start, C_ORANGE, Color.WHITE, 22)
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
	var gain := 1 + (1 if action in ["画画", "读书", "上学", "森林探险"] else 0)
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

func end_day() -> void:
	credits -= 8
	var rent_text := ""
	if day % 4 == 0:
		var rent := 60 + int(day / 4 - 1) * 20
		credits -= rent
		rent_text = " 年租 -%d。" % rent
	day += 1
	turn = 0
	age = 8 + int((day - 1) / 4)
	stamina = 10 if age < 15 else 12
	mood = clampi(mood + 1, 0, 10)
	paused = true
	log_lines.push_front("第 %d 天日结：维生费 -8。%s" % [day - 1, rent_text])
	save_game()
	show_toast("日结完成 · 新的一天开始")
	update_ui()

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
