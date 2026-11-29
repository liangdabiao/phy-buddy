class_name Exp1Projectile
extends LabScene

# 手册示例一：水果炮手（抛体运动模拟器）
# 世界节点对应手册 tscn 图：Ground(StaticBody2D) / Target(Area2D) /
# Ball(RigidBody2D) / Trail(Line2D)。口径 100px = 1m。

const GROUND_Y := 435.0  # 底部 450..480 是提示栏，地面上移避开
const LAUNCH_POS := Vector2(64, GROUND_Y - 12.0)
const BALL_R := 10.0
const TARGET_X := 480.0

var ball: RigidBody2D
var target: Area2D
var trail: Line2D

var launching := false
var flight_t := 0.0
var range_px := -1.0
var height_px := 0.0
var hit := false
var csv_samples: Array = []


func _build_world() -> void:
	title = "水果炮手"
	# ===== 拧一拧：这三个数就是课本里的已知条件 =====
	add_param("角度 θ", 45.0, 10.0, 80.0, 1.0, "%d°")
	add_param("初速 v0", 600.0, 300.0, 900.0, 10.0, "%dpx/s")
	add_param("星球重力", 0.0, 0.0, 3.0, 1.0, "",
			["地球 9.8", "月球 1.62", "火星 3.71", "木星 24.8"], func() -> void: reset())

	static_box(Vector2(320, GROUND_Y + 8), Vector2(640, 16))

	ball = solid_ball(LAUNCH_POS, BALL_R, 1.0, Color("e88b8b"))
	ball.freeze = true
	ball.physics_material_override.bounce = 0.0
	ball.physics_material_override.friction = 0.0

	# 果筐：只检测不碰撞（Area2D = 光电门）
	target = Area2D.new()
	target.position = Vector2(TARGET_X, GROUND_Y - 24)
	var tshape := CollisionShape2D.new()
	var tcircle := CircleShape2D.new()
	tcircle.radius = 22
	tshape.shape = tcircle
	target.add_child(tshape)
	add_child(target)
	target.body_entered.connect(func(_b: Node) -> void: hit = true)

	trail = Line2D.new()
	trail.width = 2.0
	trail.default_color = UIKit.GOLD
	add_child(trail)


func _speed() -> float:
	return param_value(1)


func _gravity() -> float:
	return [980.0, 162.0, 371.0, 2480.0][int(param_value(2))]


func primary_action() -> void:
	if launching:
		return
	var rad_angle := deg_to_rad(param_value(0))
	ball.freeze = false
	ball.gravity_scale = _gravity() / 980.0
	# ★核心一行：把 v0 拆成 vx、vy 两个分量——这就是"运动的分解"
	# 屏幕 y 轴向下，向上飞必须是负数
	ball.linear_velocity = Vector2(cos(rad_angle), -sin(rad_angle)) * _speed()
	launching = true
	flight_t = 0.0
	height_px = 0.0
	range_px = -1.0
	hit = false
	csv_samples.clear()
	trail.clear_points()


func step(delta: float) -> void:
	if not launching:
		return
	flight_t += delta
	trail.add_point(ball.position)
	csv_samples.append([flight_t, ball.position.x, ball.position.y])
	# 高度以发射点为基准（与课本公式同口径）
	height_px = maxf(height_px, LAUNCH_POS.y - ball.position.y)
	if ball.position.y >= GROUND_Y - BALL_R:
		launching = false
		range_px = ball.position.x - LAUNCH_POS.x
		ball.freeze = true


func reset() -> void:
	super()
	launching = false
	hit = false
	range_px = -1.0
	height_px = 0.0
	flight_t = 0.0
	ball.freeze = true
	ball.linear_velocity = Vector2.ZERO
	ball.position = LAUNCH_POS
	ball.rotation = 0.0
	trail.clear_points()
	csv_samples.clear()


func get_readout() -> String:
	var theory_range := _speed() * _speed() * sin(2.0 * deg_to_rad(param_value(0))) / _gravity()
	var vy0 := _speed() * sin(deg_to_rad(param_value(0)))
	var theory_height := vy0 * vy0 / (2.0 * _gravity())
	var lines := PackedStringArray()
	if hit:
		lines.append("命中果筐!")
	elif launching:
		lines.append("飞行中 t=%.2fs" % flight_t)
	elif range_px >= 0:
		lines.append("已落地（R 重来）")
	else:
		lines.append("待发射")
	if launching or range_px >= 0:
		lines.append("v  = %5.2f m/s" % (ball.linear_velocity.length() / PPM))
		lines.append("高度 %5.2f m" % (height_px / PPM))
	if range_px >= 0:
		lines.append("实测射程 %5.2f m" % (range_px / PPM))
		lines.append("飞行   %5.2f s" % flight_t)
	lines.append("----------")
	lines.append("理论射程 %5.2f m" % (theory_range / PPM))
	lines.append("理论最高 %5.2f m" % (theory_height / PPM))
	return "\n".join(lines)


func hint_primary() -> String:
	return "空格 发射"


# L4 彩蛋：按 C 导出轨迹 CSV，用 GeoGebra 拟合抛物线
func export_csv() -> void:
	var f := FileAccess.open("user://trajectory.csv", FileAccess.WRITE)
	if f == null:
		return
	f.store_line("t_s,x_m,y_m")
	for s in csv_samples:
		f.store_line("%.4f,%.3f,%.3f" % [s[0], s[1] / PPM, (GROUND_Y - s[2]) / PPM])
	f.close()


func _draw() -> void:
	# 地面
	draw_rect(Rect2(0, GROUND_Y, 640, 10), Color("223044"))
	draw_line(Vector2(0, GROUND_Y), Vector2(640, GROUND_Y), UIKit.LINE, 2.0)
	# 刻度：每 100px = 1m
	for m in range(1, 5):
		var x := LAUNCH_POS.x + m * PPM
		draw_line(Vector2(x, GROUND_Y), Vector2(x, GROUND_Y - 8), UIKit.MUTED, 1.0)
		draw_string(ui.font(11), Vector2(x - 8, GROUND_Y - 12), "%dm" % m,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UIKit.MUTED)
	# 炮管（随角度参数转动）
	var rad_angle := deg_to_rad(param_value(0))
	var dir := Vector2(cos(rad_angle), -sin(rad_angle))
	draw_line(LAUNCH_POS, LAUNCH_POS + dir * 28.0, UIKit.GOLD, 5.0)
	draw_circle(LAUNCH_POS, 7.0, UIKit.PANEL_LIGHT)
	# 果筐
	var bx := TARGET_X
	draw_line(Vector2(bx - 22, GROUND_Y - 44), Vector2(bx - 22, GROUND_Y), UIKit.BLUE, 3.0)
	draw_line(Vector2(bx - 22, GROUND_Y), Vector2(bx + 22, GROUND_Y), UIKit.BLUE, 3.0)
	draw_line(Vector2(bx + 22, GROUND_Y), Vector2(bx + 22, GROUND_Y - 44), UIKit.BLUE, 3.0)
	if hit:
		draw_string(ui.font(13), Vector2(bx - 24, GROUND_Y - 52), "命中!",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.GOLD)
