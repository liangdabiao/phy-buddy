extends Control

# App shell: top chrome + menu of the five experiments + lab screen routing.
# All UI is code-generated on a 640x480 canvas (buddy-series pattern).

const MENU_ITEMS := [
	{
		"title": "示例一 · 水果炮手",
		"sub": "抛体运动：X = v0²·sin2θ/g ｜ 必修2 曲线运动",
		"script": "res://scripts/exps/Exp1Projectile.gd",
	},
	{
		"title": "示例二 · 摆钟实验室",
		"sub": "单摆周期：T = 2π√(L/g)，与质量无关 ｜ 选必1 机械振动",
		"script": "res://scripts/exps/Exp2Pendulum.gd",
	},
	{
		"title": "示例三 · 台球验算师",
		"sub": "动量守恒：m1v1 + m2v2 = 定值 ｜ 选必1 动量",
		"script": "res://scripts/exps/Exp3Collision.gd",
	},
	{
		"title": "示例四 · 弹簧振子",
		"sub": "胡克定律：F = -kx，T = 2π√(m/k) ｜ 选必1 振动",
		"script": "res://scripts/exps/Exp4Spring.gd",
	},
	{
		"title": "示例五 · 迷你太阳系",
		"sub": "万有引力：v = √(GM/r)，T² ∝ r³ ｜ 必修2 天体运动",
		"script": "res://scripts/exps/Exp5Solar.gd",
	},
]

var ui: UIKit
var state := "menu"
var menu_index := 0
var menu_panels: Array = []
var exp: LabScene = null
var card_visible := false
var card_layer: CanvasLayer = null
var adjust_cooldown := 0.0

var screen_title: Label
var footer_label: Label


func _ready() -> void:
	ui = UIKit.new()
	_register_actions()
	_build_chrome()
	_show_menu()


func _register_actions() -> void:
	_add_key("nav_up", KEY_UP)
	_add_key("nav_up", KEY_W)
	_add_key("nav_down", KEY_DOWN)
	_add_key("nav_down", KEY_S)
	_add_key("nav_left", KEY_LEFT)
	_add_key("nav_left", KEY_A)
	_add_key("nav_right", KEY_RIGHT)
	_add_key("nav_right", KEY_D)
	_add_key("accept", KEY_SPACE)
	_add_key("accept", KEY_ENTER)
	_add_key("back", KEY_ESCAPE)
	_add_key("restart", KEY_R)
	_add_key("card", KEY_H)
	_add_key("export_csv", KEY_C)


func _add_key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _build_chrome() -> void:
	var bg := ColorRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(640, 480)
	bg.color = UIKit.BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	ui.panel(self, Rect2(0, 0, 640, 42), Color("0b101a"), Color(0, 0, 0, 0), 0)
	ui.label(self, "Godot 物理实验室", Rect2(16, 0, 190, 42), 17, UIKit.GOLD)
	screen_title = ui.label(self, "选择实验", Rect2(206, 0, 240, 42), 14, UIKit.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	ui.label(self, "100px=1m · g=9.8m/s²", Rect2(446, 0, 178, 42), 12, UIKit.MUTED, HORIZONTAL_ALIGNMENT_RIGHT)

	ui.panel(self, Rect2(0, 450, 640, 30), Color("0b101a"), Color(0, 0, 0, 0), 0)
	footer_label = ui.label(self, "", Rect2(8, 450, 624, 30), 12, UIKit.MUTED, HORIZONTAL_ALIGNMENT_CENTER)


func _show_menu() -> void:
	state = "menu"
	screen_title.text = "选择实验"
	footer_label.text = "↑↓ 选择 · A/空格 进入实验 · 进入后先看知识卡（任意键关闭）"
	_clear_menu()
	for i in range(MENU_ITEMS.size()):
		var y := 66 + i * 76
		var item: Dictionary = MENU_ITEMS[i]
		var panel := ui.panel(self, Rect2(30, y, 580, 66), UIKit.PANEL, UIKit.LINE)
		panel.set_meta("menu_body", true)
		ui.label(panel, String(item["title"]), Rect2(18, 8, 544, 26), 17, UIKit.TEXT)
		ui.label(panel, String(item["sub"]), Rect2(18, 36, 544, 22), 12, UIKit.MUTED)
		menu_panels.append(panel)
	_refresh_menu()


func _refresh_menu() -> void:
	for i in range(menu_panels.size()):
		var picked := i == menu_index
		ui.restyle_panel(menu_panels[i], UIKit.PANEL_LIGHT if picked else UIKit.PANEL,
				UIKit.GOLD if picked else UIKit.LINE, 2 if picked else 1)
		var labels := (menu_panels[i] as Panel).get_children()
		(labels[0] as Label).add_theme_color_override("font_color", UIKit.GOLD if picked else UIKit.TEXT)


# ----- experiment lifecycle --------------------------------------------------

func _clear_menu() -> void:
	for child in get_children():
		if child.has_meta("menu_body"):
			child.queue_free()
	menu_panels.clear()


func _open_experiment(index: int) -> void:
	_clear_menu()
	for child in get_children():
		if child is LabScene:
			child.queue_free()
	exp = null
	var script: GDScript = load(String(MENU_ITEMS[index]["script"]))
	exp = script.new()
	exp.setup_experiment(self, ui)
	exp.title = String(MENU_ITEMS[index]["title"])
	add_child(exp)
	state = "lab"
	menu_index = index
	screen_title.text = exp.title
	_refresh_menu()
	_update_footer()
	_open_card()


func _close_experiment() -> void:
	if exp != null:
		exp.queue_free()
		exp = null
	_close_card()
	_show_menu()


func _update_footer() -> void:
	if state == "lab" and exp != null:
		var pause_note := "（暂停中）" if exp.paused else ""
		footer_label.text = "%s%s · ←→调参 ↑↓选择 · R重来 · H知识卡 · Esc菜单" % [exp.hint_primary(), pause_note]
	else:
		footer_label.text = "↑↓ 选择 · A/空格 进入 · 100px = 1m 口径见各实验知识卡"


# ----- card overlay ----------------------------------------------------------

func _open_card() -> void:
	if exp == null:
		return
	_close_card()
	card_visible = true
	card_layer = CanvasLayer.new()
	add_child(card_layer)
	var dim := ColorRect.new()
	dim.position = Vector2.ZERO
	dim.size = Vector2(640, 480)
	dim.color = Color(0, 0, 0, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_layer.add_child(dim)
	var card: Dictionary = CardData.card_for(exp.get_script().resource_path.get_file())
	var panel := ui.panel(card_layer, Rect2(28, 24, 584, 432), Color("101826"), UIKit.GOLD, 12, 2)
	var rich := RichTextLabel.new()
	rich.bbcode_enabled = true
	rich.position = Vector2(16, 12)
	rich.size = Vector2(552, 408)
	rich.add_theme_font_override("normal_font", ui.font(13))
	rich.add_theme_font_size_override("normal_font_size", 13)
	rich.add_theme_font_override("bold_font", ui.font(13))
	rich.add_theme_font_size_override("bold_font_size", 13)
	rich.add_theme_color_override("default_color", UIKit.TEXT)
	rich.text = CardData.to_bbcode(card)
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(rich)
	# 提示语借底部栏显示，避免与栏内文字重叠
	footer_label.text = "任意键关闭知识卡 · 实验中按 H 重开"


func _close_card() -> void:
	card_visible = false
	if card_layer != null:
		card_layer.queue_free()
		card_layer = null
	_update_footer()


# ----- input -----------------------------------------------------------------

func _process(delta: float) -> void:
	adjust_cooldown = maxf(0.0, adjust_cooldown - delta)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.is_pressed():
		return
	for action in ["nav_up", "nav_down", "nav_left", "nav_right", "accept", "back", "restart", "card", "export_csv"]:
		# 左右长按连续调参：放行按键重复事件，速率由 adjust_cooldown 闸门控制
		if event.is_action_pressed(action, action == "nav_left" or action == "nav_right"):
			_handle_action(action, event)
			return


func _handle_action(action: String, event: InputEvent) -> void:
	if card_visible:
		_close_card()
		return
	if state == "menu":
		match action:
			"nav_up":
				menu_index = posmod(menu_index - 1, MENU_ITEMS.size())
				_refresh_menu()
			"nav_down":
				menu_index = posmod(menu_index + 1, MENU_ITEMS.size())
				_refresh_menu()
			"accept":
				_open_experiment(menu_index)
		return
	# state == "lab"
	match action:
		"back":
			_close_experiment()
		"restart":
			if exp != null:
				exp.reset()
				_update_footer()
		"card":
			_open_card()
		"nav_up":
			if exp != null:
				exp.move_selection(-1)
		"nav_down":
			if exp != null:
				exp.move_selection(1)
		"nav_left":
			if adjust_cooldown <= 0.0 and exp != null:
				exp.adjust_selection(-1)
				adjust_cooldown = 0.09
		"nav_right":
			if adjust_cooldown <= 0.0 and exp != null:
				exp.adjust_selection(1)
				adjust_cooldown = 0.09
		"accept":
			if exp != null:
				if exp.accept_toggles_pause:
					exp.paused = not exp.paused
				else:
					exp.primary_action()
				_update_footer()
		"export_csv":
			if exp != null and exp.has_method("export_csv"):
				exp.export_csv()
				_update_footer()
