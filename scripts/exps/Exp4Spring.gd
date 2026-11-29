class_name Exp4Spring
extends LabScene

# 手册示例四：弹簧振子（胡克定律与简谐运动）
# 引擎没有原生弹簧力，手写 F = -k·x（x 为离开弹簧原长的位移，像素）。
# 单位说明：引擎力按像素计，F_px = m·a_px，a_px = 100·a_m = 100·k·x_m/m
# = k·x_px/m，即 F_px = k·x_px——课本的 k 直接可用，无需换算系数。

const ANCHOR_X := 280.0  # 参数面板(x≤216)与读数面板(x≥424)之间
const CEIL_Y := 60.0
const REST_Y := 240.0          # 弹簧原长时方块中心的 y
const DROP := 100.0            # 释放时的初始拉伸量
const BLOCK_HALF := 13.0
const PLOT := Rect2(330, 320, 280, 110)

var block: RigidBody2D
var t := 0.0
var plot_line: Line2D
var measured_t := 0.0
var half_count := 0
var last_vy_sign := 0.0


func _build_world() -> void:
	title = "弹簧振子"
	add_param("劲度 k", 1.0, 0.0, 2.0, 1.0, "", ["50 N/m", "100 N/m", "200 N/m"],
			func() -> void: reset())
	add_param("质量 m", 0.0, 0.0, 2.0, 1.0, "", ["1 kg", "2 kg", "4 kg"],
			func() -> void: reset())
	add_param("重力", 0.0, 0.0, 1.0, 1.0, "", ["开", "关"], func() -> void: reset())

	block = RigidBody2D.new()
	block.position = Vector2(ANCHOR_X, REST_Y + DROP)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(BLOCK_HALF * 2, BLOCK_HALF * 2)
	shape.shape = rect
	block.add_child(shape)
	var look := make_rect(Vector2(BLOCK_HALF * 2, BLOCK_HALF * 2), UIKit.GOLD)
	look.position = Vector2(-BLOCK_HALF, -BLOCK_HALF)
	block.add_child(look)
	block.physics_material_override = PhysicsMaterial.new()
	block.linear_damp = 0.0
	add_child(block)

	plot_line = Line2D.new()
	plot_line.width = 1.5
	plot_line.default_color = UIKit.GREEN
	add_child(plot_line)

	accept_toggles_pause = true
	reset()


func _k() -> float:
	return [50.0, 100.0, 200.0][int(param_value(0))]


func _m() -> float:
	return [1.0, 2.0, 4.0][int(param_value(1))]


func _gravity_on() -> bool:
	return int(param_value(2)) == 0


func reset() -> void:
	super()
	t = 0.0
	measured_t = 0.0
	half_count = 0
	last_vy_sign = 0.0
	if block == null:
		return
	block.mass = _m()
	block.gravity_scale = 1.0 if _gravity_on() else 0.0
	block.freeze = true
	block.position = Vector2(ANCHOR_X, REST_Y + DROP)
	block.linear_velocity = Vector2.ZERO
	block.rotation = 0.0
	block.freeze = false
	plot_line.clear_points()


func step(delta: float) -> void:
	t += delta
	var x := block.position.y - REST_Y
	# ★核心一行：弹力方向与位移相反，这就是那个负号
	block.apply_central_force(Vector2(0, -_k() * x))
	# x-t 曲线（40px/s 匀速向右滚动，超出右缘自动清屏）
	var px := PLOT.position.x + t * 40.0
	if px > PLOT.end.x:
		plot_line.clear_points()
		plot_line.add_point(Vector2(PLOT.position.x,
				PLOT.position.y + PLOT.size.y / 2.0 + clampf(x, -110, 110) * 0.4))
	else:
		plot_line.add_point(Vector2(px,
				PLOT.position.y + PLOT.size.y / 2.0 + clampf(x, -110, 110) * 0.4))
	# 周期计数：vy 换号 = 到达端点 = 半个周期。
	# 弹簧在端点加速度最大（k·x/m），vy 一帧内大幅跨零，
	# 所以 vy 翻转 + 幅度门限在这里可靠（摆锤场景不适用，见 Exp2 注释）。
	var vy := block.linear_velocity.y
	var s := signf(vy)
	if last_vy_sign != 0.0 and s != last_vy_sign and absf(vy) > 4.0:
		half_count += 1
		if half_count >= 4:
			measured_t = t * 2.0 / half_count
	last_vy_sign = s


func get_readout() -> String:
	var k := _k()
	var m := _m()
	var x := block.position.y - REST_Y
	var v_ms := block.linear_velocity.y / PPM
	var a_ms := -k * x / (PPM * m)  # a_px = -k·x/m，除以 100 转 m/s²
	var x_eq := m * 980.0 * (1.0 if _gravity_on() else 0.0) / k
	var x_eff_m := (x - x_eq) / PPM
	var energy := 0.5 * m * v_ms * v_ms + 0.5 * k * x_eff_m * x_eff_m
	var theory := TAU * sqrt(m / k)
	var lines := PackedStringArray()
	if paused:
		lines.append("已暂停（空格 继续）")
	lines.append("x   = %+6.1f px" % x)
	lines.append("v   = %+6.2f m/s" % v_ms)
	lines.append("a   = %+6.1f m/s²" % a_ms)
	lines.append("T理 = %.2fs  T测 = %s" % [theory,
			"--" if measured_t <= 0.0 else "%.2fs" % measured_t])
	lines.append("Ek+Ep = %.3f J" % energy)
	lines.append("----------")
	lines.append("平衡点低 mg/k = %.1fpx" % (m * 980.0 * (1.0 if _gravity_on() else 0.0) / k))
	lines.append("振幅不影响 T，拖深拖浅试试")
	return "\n".join(lines)


func _draw() -> void:
	# 天花板
	draw_line(Vector2(ANCHOR_X - 60, CEIL_Y), Vector2(ANCHOR_X + 60, CEIL_Y), UIKit.LINE, 4.0)
	for i in range(6):
		var hx := ANCHOR_X - 50 + i * 20
		draw_line(Vector2(hx, CEIL_Y - 8), Vector2(hx + 8, CEIL_Y), UIKit.LINE, 2.0)
	# 锯齿弹簧：按当前长度自动生成折线
	var top := Vector2(ANCHOR_X, CEIL_Y)
	var bot := Vector2(block.position.x, block.position.y - BLOCK_HALF)
	var n := 10
	var pts := PackedVector2Array([top])
	for i in range(1, n + 1):
		var f := float(i) / n
		pts.append(Vector2(top.x + (14.0 if i % 2 == 1 else -14.0),
				lerpf(top.y, bot.y, f)))
	pts.append(bot)
	draw_polyline(pts, Color("8fa0b8"), 2.0)
	# 绿线 = 平衡位置（弹簧原长处）
	draw_line(Vector2(ANCHOR_X - 80, REST_Y), Vector2(ANCHOR_X + 80, REST_Y), UIKit.GREEN, 1.0)
	draw_string(ui.font(11), Vector2(ANCHOR_X + 84, REST_Y + 4), "原长",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UIKit.GREEN)
	# x-t 图框
	draw_rect(PLOT, Color("0b111c"))
	draw_rect(PLOT, UIKit.LINE, false, 1.0)
	draw_line(Vector2(PLOT.position.x, PLOT.position.y + PLOT.size.y / 2.0),
			Vector2(PLOT.end.x, PLOT.position.y + PLOT.size.y / 2.0), Color("223044"), 1.0)
	draw_string(ui.font(11), Vector2(PLOT.position.x + 4, PLOT.position.y + 14),
			"x-t 位移图（纵轴 ±110px）", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UIKit.MUTED)
