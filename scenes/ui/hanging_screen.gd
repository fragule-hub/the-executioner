class_name HangingScreen
extends UiScreen
## 吊死小剧场基础屏：沿用原 `OverlayView` 的画法与跳过规则（点击 / 空格 / 回车，超过 `hang_skip_delay` 后生效）。


func _init() -> void:
	screen_id = FlowDefs.SCREEN_HANGING
	modal = false
	freezes_gameplay = false


func draw(canvas: CanvasItem, context: UiContext) -> void:
	var sim: Simulation = context.sim
	var t_hang: float = sim.hang_t
	var a: float = clampf(t_hang / 0.35, 0.0, 0.84)
	canvas.draw_rect(Rect2(0.0, 0.0, GameMath.W, GameMath.H), Color(5.0 / 255.0, 3.0 / 255.0, 8.0 / 255.0, a), true)
	# 绞刑架
	canvas.draw_rect(Rect2(262.0, 62.0, 9.0, 262.0), Color("1c1214"), true)
	canvas.draw_rect(Rect2(369.0, 62.0, 9.0, 262.0), Color("1c1214"), true)
	canvas.draw_rect(Rect2(254.0, 62.0, 132.0, 9.0), Color("1c1214"), true)
	canvas.draw_rect(Rect2(262.0, 62.0, 2.0, 262.0), Color("3e2a22"), true)
	canvas.draw_rect(Rect2(369.0, 62.0, 2.0, 262.0), Color("3e2a22"), true)
	canvas.draw_rect(Rect2(254.0, 62.0, 132.0, 2.0), Color("3e2a22"), true)
	canvas.draw_rect(Rect2(258.0, 50.0, 124.0, 12.0), Color("2a1a18"), true)
	canvas.draw_rect(Rect2(258.0, 50.0, 124.0, 2.0), Color("4a3228"), true)
	# 绳
	canvas.draw_rect(Rect2(319.0, 71.0, 3.0, 82.0), Color("b09a6a"), true)
	var y: float = 74.0
	while y < 150.0:
		canvas.draw_rect(Rect2(319.0, y, 3.0, 2.0), Color("8a744e"), true)
		y += 7.0
	canvas.draw_arc(Vector2(320.0, 150.0), 9.0, 0.0, TAU, 32, Color("b09a6a"), 3.0, true)
	# 摇晃的刽子手：旋转 180° 并压暗
	if context.exec_tex != null:
		var sway: float = sin(t_hang * 2.4) * 0.05
		var lx: float = -33.0
		var ly: float = 46.0
		var cs: float = cos(sway)
		var sn: float = sin(sway)
		var center := Vector2(320.0 + cs * lx - sn * ly, 150.0 + sn * lx + cs * ly)
		canvas.draw_set_transform(center, sway + PI, Vector2.ONE)
		canvas.draw_texture_rect_region(context.exec_tex, Rect2(-92.0, -48.0, 184.0, 96.0), Rect2(0.0, 0.0, 184.0, 96.0), Color(0.45, 0.42, 0.46, 1.0))
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	UiKit.draw_text(canvas, context, Loc.t(&"hanging.title"), 320.0, 288.0, 21.0, Palette.ALERT, {"align": "center", "stroke": true, "strokeWidth": 4.0})
	UiKit.draw_text(canvas, context, Loc.t(&"hanging.sub"), 320.0, 308.0, 11.0, Color("d8b8a8"), {"align": "center", "stroke": true, "strokeWidth": 2.0, "shadow": false})
	var blink: float = clampf(0.55 + 0.45 * sin(sim.time * 5.0), 0.3, 1.0)
	UiKit.draw_text(canvas, context, Loc.t(&"hanging.skip"), 320.0, 338.0, 11.0, Color("c8b8a8"), {"align": "center", "shadow": false, "alpha": blink})


func handle_key(event: InputEventKey) -> bool:
	if ctx == null:
		return false
	if event.is_action_pressed(InputDefs.ACTION_ACCEPT):
		ctx.game.handle_action()
		return true
	return false


func pointer_down(_pos: Vector2, _button: int = MOUSE_BUTTON_LEFT) -> bool:
	if ctx != null:
		ctx.game.handle_action()
	return true
