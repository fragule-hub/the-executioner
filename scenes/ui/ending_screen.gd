class_name EndingScreen
extends ResultScreen
## 弑君结局基础屏：卡片淡入 + 最终得分 + 共用两按钮（左「开始新游戏」）；到达 `ending_restart_delay` 后才接受操作。


func _init() -> void:
	screen_id = FlowDefs.SCREEN_ENDING
	modal = false
	freezes_gameplay = false


func _ready_to_act() -> bool:
	return ctx != null and ctx.sim.ending_t > ctx.sim.balance.ending_restart_delay


func _card_alpha() -> float:
	var sim: Simulation = ctx.sim
	var b: BalanceConfig = sim.balance
	if sim.ending_t < b.ending_card_fade_start:
		return 0.0
	return clampf((sim.ending_t - b.ending_card_fade_start) / maxf(0.001, b.ending_card_fade_duration), 0.0, 1.0)


func draw(canvas: CanvasItem, context: UiContext) -> void:
	var sim: Simulation = context.sim
	var a: float = _card_alpha()
	if a <= 0.0:
		return
	canvas.draw_rect(Rect2(0.0, 0.0, GameMath.W, GameMath.H), Color(5.0 / 255.0, 3.0 / 255.0, 8.0 / 255.0, 0.84 * a), true)
	var panel: Rect2 = UiDefs.ENDING_PANEL
	UiKit.draw_panel(canvas, context, panel, 0.97 * a)
	if context.crown_tex != null:
		canvas.draw_texture_rect_region(context.crown_tex, Rect2(290.0, 48.0, 60.0, 24.0),
			Rect2(0.0, 0.0, float(SpriteDefs.CROWN_W), float(SpriteDefs.CROWN_H)), Color(1.0, 1.0, 1.0, a))
	UiKit.draw_text(canvas, context, Loc.t(&"ending.title"), 320.0, 118.0, 30.0, Palette.GOLD, {"align": "center", "stroke": true, "strokeWidth": 5.0, "alpha": a})
	UiKit.draw_text(canvas, context, "R E G I C I D E", 320.0, 134.0, 10.0, Color("c0503a"), {"align": "center", "latin": true, "shadow": false, "alpha": a})
	UiKit.draw_text(canvas, context, Loc.t(&"ending.line1"), 320.0, 167.0, 13.0, Color("e8d8c8"), {"align": "center", "shadow": false, "alpha": a})
	UiKit.draw_text(canvas, context, Loc.t(&"ending.line2"), 320.0, 187.0, 13.0, Color("e8d8c8"), {"align": "center", "shadow": false, "alpha": a})
	UiKit.draw_text(canvas, context, Loc.t(&"ending.line3"), 320.0, 207.0, 13.0, Color("e8d8c8"), {"align": "center", "shadow": false, "alpha": a})
	UiKit.draw_text(canvas, context, Loc.t(&"ending.score_label"), 320.0, 245.0, 11.0, Color("b8a890"), {"align": "center", "shadow": false, "alpha": a})
	UiKit.draw_text(canvas, context, str(sim.score).lpad(6, "0"), 320.0, 283.0, 28.0, Palette.GOLD, {"align": "center", "stroke": true, "strokeWidth": 4.0, "alpha": a})
	_draw_buttons(canvas, context, a)
