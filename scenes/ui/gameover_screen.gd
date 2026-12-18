class_name GameoverScreen
extends ResultScreen
## 处刑结束（结算）基础屏：分数统计 + 共用两按钮；点击空白处默认重开，R 重开，Esc 回主界面。
## 左按钮默认「重新开始」；若本局是「已碎甲国王出界回座扣血至 0」导致的处刑结束，则改为「开始新游戏」。


func _init() -> void:
	screen_id = FlowDefs.SCREEN_GAMEOVER
	modal = false
	freezes_gameplay = false


func left_button_text() -> String:
	if ctx != null and ctx.sim != null and ctx.sim.king_escape_death:
		return Loc.t(NEW_GAME_KEY)
	return Loc.t(RESTART_KEY)


func draw(canvas: CanvasItem, context: UiContext) -> void:
	var sim: Simulation = context.sim
	canvas.draw_rect(Rect2(0.0, 0.0, GameMath.W, GameMath.H), Color(5.0 / 255.0, 3.0 / 255.0, 8.0 / 255.0, 0.84), true)
	var panel: Rect2 = UiDefs.GAMEOVER_PANEL
	UiKit.draw_panel(canvas, context, panel, 0.97)
	UiKit.draw_text(canvas, context, Loc.t(&"gameover.title"), 320.0, 100.0, 30.0, Palette.ALERT, {"align": "center", "stroke": true, "strokeWidth": 5.0})
	UiKit.draw_text(canvas, context, Loc.t(&"gameover.sub"), 320.0, 122.0, 12.0, Color("d8b8a8"), {"align": "center", "shadow": false})
	DrawUtils.draw_ui(canvas, context.ui_tex, SpriteDefs.UI_RECTS[&"flourish"], 320.0 - 19.0, 130.0, 38.0, 21.0, 0.85)
	UiKit.draw_text(canvas, context, Loc.t(&"gameover.score_label"), 320.0, 166.0, 12.0, Color("b8a890"), {"align": "center", "shadow": false})
	UiKit.draw_text(canvas, context, str(sim.score).lpad(6, "0"), 320.0, 208.0, 30.0, Palette.GOLD,
		{"align": "center", "stroke": true, "strokeWidth": 4.0})
	UiKit.draw_text(canvas, context, Loc.tf(&"gameover.stats", [sim.max_combo, sim.kills, DrawUtils.fmt_time(sim.elapsed)]),
		320.0, 232.0, 11.0, Color("e8d8c8"), {"align": "center", "shadow": false})
	UiKit.draw_text(canvas, context, Loc.t(&"gameover.next"), 320.0, 254.0, 11.0, Color("d9a94a"), {"align": "center", "shadow": false})
	_draw_buttons(canvas, context)
