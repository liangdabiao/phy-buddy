class_name Exp5Solar
extends LabScene

# 手册示例五：迷你太阳系（圆周运动与万有引力）
# 不用 Area2D 重力点，手写 F = GMm/r²——公式逐字翻译成代码。
# GM = 4e7 px³/s²（教学用放大版引力常数，非真实 G）。
# 半径档 80/140/200px 全部落在 640×480 屏内（手册原 400/800 超屏，已缩档，
# T²/r³ 比值 9.9e-7 不变）。

const GM_BASE := 4.0e7
const SUN_POS := Vector2(320, 240)
const SUN_R := 24.0
const PLANET_R := 8.0

var sun: RigidBody2D
var planet: RigidBody2D
var trail: Line2D

var t := 0.0
var lap_t := 0.0
var last_angle := 0.0
var measured_t := 0.0
var v0_px := 0.0


func _build_world() -> void:
	title = "迷你太阳系"
	add_param("轨道半径 r", 2.0, 0.0, 2.0, 1.0, "", ["80 px", "140 px", "200 px"],
			func() -> void: reset())
	add_param("初速倍率", 1.0, 0.5, 1.5, 0.1, "%.1f×", [], func() -> void: reset())
	add_param("GM 倍率", 1.0, 0.5, 2.0, 0.1, "%.1f×", [], func() -> void: reset())

	sun = solid_ball(SUN_POS, SUN_R, 1000.0, Color("f0a860"))
	sun.freeze = true

	planet = solid_ball(SUN_POS + Vector2(_r(), 0), PLANET_R, 1.0, Color("8ab8f0"))
	planet.gravity_scale = 0.0  # 关掉引擎默认重力：宇宙里没有"下"
	planet.linear_damp = 0.0

	trail = Line2D.new()
	trail.width = 2.0
	trail.default_color = UIKit.GOLD
	add_child(trail)

	accept_toggles_pause = true
	reset()


func _r() -> float:
	return [80.0, 140.0, 200.0][int(param_value(0))]


func reset() -> void:
	super()
	t = 0.0
	lap_t = 0.0
	measured_t = 0.0
	last_angle = 0.0
	if planet == null:
		return
	var gm := GM_BASE * param_value(2)
	var r := _r()
	v0_px = sqrt(gm / r) * param_value(1)
	planet.freeze = true
	planet.position = SUN_POS + Vector2(r, 0)
	planet.linear_velocity = Vector2.ZERO
	planet.freeze = false
	planet.linear_velocity = Vector2(0, -v0_px)  # 切向初速
	trail.clear_points()


func step(delta: float) -> void:
	t += delta
	lap_t += delta
	var d := SUN_POS - planet.position
	var r := d.length()
	# ★核心一行：F=GMm/r² 的方向就是单位向量 d.normalized()
	var a := GM_BASE * param_value(2) / (r * r)
	planet.apply_central_force(d.normalized() * a * planet.mass)
	trail.add_point(planet.position)
	if trail.get_point_count() > 600:
		trail.remove_point(0)
	# 圈数检测：方位角跨 ±π 跳变 = 绕行一圈
	var ang := (planet.position - SUN_POS).angle()
	if absf(ang - last_angle) > PI:
		measured_t = lap_t
		lap_t = 0.0
	last_angle = ang


func get_readout() -> String:
	var gm := GM_BASE * param_value(2)
	var r0 := _r()
	var v_circ := sqrt(gm / r0)
	var theory := TAU * sqrt(r0 * r0 * r0 / gm)
	var lines := PackedStringArray()
	if paused:
		lines.append("已暂停（空格 继续）")
	lines.append("r  = %3d px   r = %.2f m" % [int(r0), r0 / PPM])
	lines.append("v0 = %4.0f px/s（%.2fm/s）" % [v0_px, v0_px / PPM])
	lines.append("实时 v = %4.0f px/s" % planet.linear_velocity.length())
	lines.append("当前 r = %4.0f px" % planet.position.distance_to(SUN_POS))
	lines.append("理论 T = %.2f s" % theory)
	if measured_t > 0.0:
		lines.append("实测 T = %.2f s" % measured_t)
	lines.append("----------")
	# T²/r³ = 4π²/GM ≈ 9.9e-7；GDScript 不支持 %.2e，手动换算成 ×10^-7 显示
	lines.append("T²/r³ = %.2f×10^-7（应恒定）" % (theory * theory / (r0 * r0 * r0) * 1e7))
	return "\n".join(lines)


func _draw() -> void:
	# 轨道参考圆（虚线感：分段圆弧）
	var r := _r()
	var seg := 48
	for i in range(seg):
		if i % 2 == 0:
			continue
		var a0 := TAU * i / seg
		draw_arc(SUN_POS, r, a0, a0 + TAU / seg, 4, Color("223044"), 1.0)
	# 太阳光晕
	draw_circle(SUN_POS, SUN_R + 10.0, Color("f0a86033"))
	draw_circle(SUN_POS, SUN_R, Color("f0a860"))
	# 行星
	draw_circle(planet.position, PLANET_R, Color("8ab8f0"))
	# 速度向量箭头
	var v := planet.linear_velocity
	if v.length() > 20.0:
		var dir := v.normalized()
		var tip := planet.position + dir * 26.0
		draw_line(planet.position + dir * 10.0, tip, UIKit.GREEN, 1.5)
		var perp := dir.orthogonal() * 4.0
		draw_polygon(PackedVector2Array([tip + perp, tip - perp, tip + dir * 8.0]),
				PackedColorArray([UIKit.GREEN]))
	draw_string(ui.font(11), Vector2(20, 244), "GM = 4e7 px³/s²（教学值）",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UIKit.MUTED)
