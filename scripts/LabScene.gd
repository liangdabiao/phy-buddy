class_name LabScene
extends Node2D

# Base class for the five physics experiments. Owns the shared UI skeleton
# from the handbook: parameter panel top-left, live readout top-right with
# the "100px = 1 m" scale badge, experiment world drawn underneath.

const PPM := 100.0  # 100 pixels = 1 meter (the handbook's fixed convention)

var app: Node = null
var ui: UIKit = null
var title := ""
var params: Array[Dictionary] = []
var selected := 0
var paused := false
var accept_toggles_pause := false

var ui_layer: CanvasLayer
var param_panels: Array[Panel] = []
var param_labels: Array[Label] = []
var readout_label: Label
var readout_panel: Panel


func setup_experiment(app_ref: Node, ui_ref: UIKit) -> void:
	app = app_ref
	ui = ui_ref


func _ready() -> void:
	_build_world()
	_build_ui()
	_refresh_param_rows()
	refresh_readout()


# ----- world (virtual) -------------------------------------------------------

func _build_world() -> void:
	pass


func step(_delta: float) -> void:
	pass


func get_readout() -> String:
	return ""


func primary_action() -> void:
	pass


func reset() -> void:
	paused = false


func hint_primary() -> String:
	return "空格 暂停" if accept_toggles_pause else "空格 开始"


# ----- params ----------------------------------------------------------------

# options given -> value is an index into options; otherwise min/max/step.
func add_param(label: String, value: float, minv: float, maxv: float, stepv: float, fmt: String, options: Array = [], on_change: Callable = Callable()) -> void:
	params.append({
		"label": label, "value": value, "min": minv, "max": maxv,
		"step": stepv, "fmt": fmt, "options": options, "on_change": on_change,
	})


func param_value(i: int) -> float:
	return params[i]["value"]


func param_option(i: int) -> Variant:
	var p: Dictionary = params[i]
	var opts: Array = p["options"]
	return opts[int(p["value"])] if not opts.is_empty() else p["value"]


func move_selection(dir: int) -> void:
	var n := params.size()
	if n == 0:
		return
	selected = posmod(selected + dir, n)
	_refresh_param_rows()


func adjust_selection(dir: int) -> void:
	if params.is_empty():
		return
	var p: Dictionary = params[selected]
	var opts: Array = p["options"]
	if not opts.is_empty():
		p["value"] = clampf(p["value"] + dir, 0, opts.size() - 1)
	else:
		p["value"] = clampf(p["value"] + dir * p["step"], p["min"], p["max"])
	_refresh_param_rows()
	if p["on_change"] is Callable and p["on_change"].is_valid():
		p["on_change"].call()


func _format_param(p: Dictionary) -> String:
	var opts: Array = p["options"]
	if not opts.is_empty():
		return String(opts[int(p["value"])])
	var raw: float = p["value"]
	# "%d" on a float works in GDScript, so pass value through directly.
	return String(p["fmt"]) % raw


func _refresh_param_rows() -> void:
	for i in range(param_labels.size()):
		var p: Dictionary = params[i]
		param_labels[i].text = "%s  %s" % [p["label"], _format_param(p)]
		var picked := i == selected
		ui.restyle_panel(param_panels[i], UIKit.PANEL_LIGHT if picked else UIKit.PANEL,
				UIKit.GOLD if picked else UIKit.LINE, 2 if picked else 1)
		param_labels[i].add_theme_color_override("font_color",
				UIKit.GOLD if picked else UIKit.TEXT)


# ----- shared UI -------------------------------------------------------------

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	if not params.is_empty():
		var panel_h := params.size() * 28 + 12
		ui.panel(ui_layer, Rect2(8, 48, 208, panel_h), UIKit.PANEL, UIKit.LINE)
		ui.label(ui_layer, "参数（←→ 调节）", Rect2(18, 52, 190, 18), 12, UIKit.MUTED)
		for i in range(params.size()):
			var row := ui.panel(ui_layer, Rect2(14, 72 + i * 28, 196, 24), UIKit.PANEL, UIKit.LINE, 6)
			ui.label(row, "", Rect2(8, 0, 182, 24), 13, UIKit.TEXT)
			param_panels.append(row)
			param_labels.append(row.get_child(0))

	ui.panel(ui_layer, Rect2(424, 48, 208, 200), UIKit.PANEL, UIKit.LINE)
	ui.label(ui_layer, "读数 · 100px = 1m", Rect2(434, 52, 190, 18), 12, UIKit.MUTED)
	readout_panel = ui.panel(ui_layer, Rect2(430, 72, 196, 170), UIKit.CODE_BG, Color(0, 0, 0, 0), 6)
	readout_label = ui.label(readout_panel, "", Rect2(8, 4, 182, 162), 12, UIKit.GREEN, HORIZONTAL_ALIGNMENT_LEFT, false, true)
	readout_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func refresh_readout() -> void:
	if readout_label != null:
		readout_label.text = get_readout()


func _physics_process(delta: float) -> void:
	if not paused:
		step(delta)
	refresh_readout()
	queue_redraw()


# ----- drawing helpers -------------------------------------------------------

func circle_points(radius: float, segments: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segments):
		var a := TAU * i / segments
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts


func make_circle(radius: float, color: Color, segments: int = 32) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = circle_points(radius, segments)
	poly.color = color
	return poly


func make_rect(size: Vector2, color: Color) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(size.x, 0), size, Vector2(0, size.y),
	])
	poly.color = color
	return poly


func static_box(center: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = center
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	add_child(body)
	return body


func solid_ball(pos: Vector2, radius: float, mass: float, color: Color) -> RigidBody2D:
	var body := RigidBody2D.new()
	body.position = pos
	body.mass = mass
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	body.add_child(shape)
	body.add_child(make_circle(radius, color))
	body.physics_material_override = PhysicsMaterial.new()
	add_child(body)
	return body
