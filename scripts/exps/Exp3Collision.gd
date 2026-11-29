class_name Exp3Collision
extends LabScene

# 手册示例三：台球验算师（碰撞与动量守恒）
# 俯视无重力桌面：gravity_scale=0、无摩擦，A 球正撞 B 球（一维）。
# Godot 的 bounce 合并规则是相乘，所以两球各设 √e，合成后正好是 e。
# 碰前动量在发射时记录；碰后用 body_entered 信号 + 数帧延时快照。

const TABLE := Rect2(40, 200, 560, 220)
const WALL := 12.0
const BALL_R := 14.0
const V0 := 300.0
const POS_A := Vector2(150, 310)
const POS_B := Vector2(450, 310)
const MASSES := [1.0, 2.0, 3.0, 5.0]  # B 球质量档（选项条显示用字符串，数值取这里）

var body_a: RigidBody2D
var body_b: RigidBody2D

var state := "ready"  # ready / flying / captured
var p_before := 0.0
var contact_wait := 0
var v1_after := 0.0
var v2_after := 0.0
var ek_before := 0.0
var ek_after := 0.0


func _build_world() -> void:
	title = "台球验算师"
	add_param("B球质量", 2.0, 0.0, 3.0, 1.0, "", ["1 kg", "2 kg", "3 kg", "5 kg"],
			func() -> void: _apply_params())
	add_param("反弹 e", 0.0, 0.0, 3.0, 1.0, "", ["1.0 弹性", "0.8", "0.5", "0.0 非弹性"],
			func() -> void: _apply_params())
	add_param("阻尼", 0.0, 0.0, 1.0, 1.0, "", ["关(理想)", "开(默认)"],
			func() -> void: _apply_params())

	# 四条桌边（StaticBody2D，视觉在 _draw 里画）
	static_box(Vector2(TABLE.position.x + TABLE.size.x / 2.0, TABLE.position.y - WALL / 2.0),
			Vector2(TABLE.size.x, WALL))
	static_box(Vector2(TABLE.position.x + TABLE.size.x / 2.0, TABLE.end.y + WALL / 2.0),
			Vector2(TABLE.size.x, WALL))
	static_box(Vector2(TABLE.position.x - WALL / 2.0, TABLE.position.y + TABLE.size.y / 2.0),
			Vector2(WALL, TABLE.size.y))
	static_box(Vector2(TABLE.end.x + WALL / 2.0, TABLE.position.y + TABLE.size.y / 2.0),
			Vector2(WALL, TABLE.size.y))

	body_a = solid_ball(POS_A, BALL_R, 1.0, Color("e88b8b"))
	body_a.gravity_scale = 0.0
	body_a.contact_monitor = true
	body_a.max_contacts_reported = 4
	body_a.body_entered.connect(func(_b: Node) -> void:
		if state == "flying" and contact_wait == 0:
			contact_wait = 3)

	body_b = solid_ball(POS_B, BALL_R, MASSES[int(param_value(0))], Color("8ab8f0"))
	body_b.gravity_scale = 0.0

	_apply_params()
	reset()


func _apply_params() -> void:
	var e: float = [1.0, 0.8, 0.5, 0.0][int(param_value(1))]
	var mat_bounce := sqrt(e)  # 两球材质相乘 = e
	var damp_on := int(param_value(2)) == 1
	for body: RigidBody2D in [body_a, body_b]:
		body.physics_material_override.bounce = mat_bounce
		body.physics_material_override.friction = 0.0
		body.linear_damp = 0.3 if damp_on else 0.0
	if state != "ready":
		reset()


func primary_action() -> void:
	reset()
	# 空格发射 A 球，正撞 B 球中心
	p_before = body_a.mass * V0 + body_b.mass * 0.0
	ek_before = 0.5 * body_a.mass * (V0 / PPM) * (V0 / PPM)
	v1_after = 0.0
	v2_after = 0.0
	ek_after = 0.0
	body_a.freeze = false
	body_a.linear_velocity = Vector2(V0, 0)
	state = "flying"


func reset() -> void:
	super()
	state = "ready"
	contact_wait = 0
	p_before = 0.0
	v1_after = 0.0
	v2_after = 0.0
	ek_before = 0.0
	ek_after = 0.0
	if body_a == null:
		return
	body_b.mass = MASSES[int(param_value(0))]
	for body: RigidBody2D in [body_a, body_b]:
		body.freeze = true
		body.linear_velocity = Vector2.ZERO
	body_a.position = POS_A
	body_b.position = POS_B
	body_a.rotation = 0.0
	body_b.rotation = 0.0
	body_a.freeze = false
	body_b.freeze = false


func step(_delta: float) -> void:
	if contact_wait > 0:
		contact_wait -= 1
		if contact_wait == 0 and state == "flying":
			# 碰撞完成后快照（延时数帧等求解器收敛）
			v1_after = body_a.linear_velocity.x
			v2_after = body_b.linear_velocity.x
			var p_after := body_a.mass * v1_after + body_b.mass * v2_after
			var loss := 0.0
			if absf(p_before) > 0.001:
				loss = (p_after - p_before) / p_before * 100.0
			ek_after = 0.5 * body_a.mass * pow(v1_after / PPM, 2) \
					+ 0.5 * body_b.mass * pow(v2_after / PPM, 2)
			state = "captured"


func get_readout() -> String:
	var m_b: float = MASSES[int(param_value(0))]
	var theory_v1: float = (1.0 - m_b) * V0 / (1.0 + m_b)
	var theory_v2: float = 2.0 * V0 / (1.0 + m_b)
	var lines := PackedStringArray()
	if paused:
		lines.append("已暂停（空格 继续）")
	match state:
		"ready":
			lines.append("空格 发射（A → B）")
		"flying":
			lines.append("飞行中...")
		"captured":
			var p_after: float = body_a.mass * v1_after + body_b.mass * v2_after
			var loss: float = (p_after - p_before) / p_before * 100.0 if absf(p_before) > 0.001 else 0.0
			lines.append("碰前 p = %5.0f" % p_before)
			lines.append("碰后 p = %5.0f" % p_after)
			lines.append("偏差   = %+5.2f%%" % loss)
			lines.append("----------")
			lines.append("v1' = %+6.2f m/s" % (v1_after / PPM))
			lines.append("v2' = %+6.2f m/s" % (v2_after / PPM))
			lines.append("Ek前 = %5.2f J" % ek_before)
			lines.append("Ek后 = %5.2f J" % ek_after)
	lines.append("----------")
	lines.append("理论 v1' = %+5.2f m/s" % (theory_v1 / PPM))
	lines.append("理论 v2' = %+5.2f m/s" % (theory_v2 / PPM))
	return "\n".join(lines)


func hint_primary() -> String:
	return "空格 发射"


func _draw() -> void:
	# 台面
	draw_rect(TABLE, Color("14231c"))
	draw_rect(TABLE, UIKit.LINE, false, 2.0)
	# 中线与中心点（球桌装饰）
	draw_line(Vector2(320, TABLE.position.y + 6), Vector2(320, TABLE.end.y - 6),
			Color("223044"), 1.0)
	draw_circle(Vector2(320, 310), 3.0, Color("223044"))
	# 球
	draw_circle(body_a.position, BALL_R, Color("e88b8b"))
	draw_circle(body_a.position, BALL_R * 0.4, Color("f3c3c3"))
	draw_circle(body_b.position, BALL_R, Color("8ab8f0"))
	draw_circle(body_b.position, BALL_R * 0.4, Color("c3daf3"))
	# 出射箭头提示
	if state == "ready":
		draw_line(Vector2(POS_A.x + 20, 310), Vector2(POS_A.x + 44, 310), UIKit.GOLD, 2.0)
		draw_polygon(PackedVector2Array([Vector2(POS_A.x + 44, 306),
				Vector2(POS_A.x + 44, 314), Vector2(POS_A.x + 52, 310)]),
				PackedColorArray([UIKit.GOLD]))
