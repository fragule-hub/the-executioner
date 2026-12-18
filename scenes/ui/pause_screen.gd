class_name PauseScreen
extends UiScreen
## 暂停模态屏：压在对局之上，世界冻结；列表「继续 / 设置 / 教程 / 记录 / 返回主界面」。

## 行文案 key（顺序即焦点顺序）：继续 / 设置 / 教程 / 记录 / 返回主界面。
const ROW_KEYS: Array[StringName] = [
	&"pause.row_continue", &"pause.row_settings", &"pause.row_tutorial", &"pause.row_records", &"pause.row_menu",
]
const TITLE_KEY: StringName = &"pause.title"
const FOOTER_KEY: StringName = &"pause.footer"

var _list: UiList = UiList.new()
var _age: float = 0.0


func _init() -> void:
	screen_id = FlowDefs.SCREEN_PAUSE
	modal = true
	freezes_gameplay = true


func enter(context: UiContext) -> void:
	super.enter(context)
	_list.set_count(ROW_KEYS.size())
	_list.index = 0
	_age = 0.0


func update(dt: float) -> void:
	_age += dt


func draw(canvas: CanvasItem, context: UiContext) -> void:
	var e: float = clampf(_age / UiDefs.PANEL_FADE_IN, 0.0, 1.0) if UiDefs.PANEL_FADE_IN > 0.0 else 1.0
	e = UiKit.ease_out_cubic(e)
	UiKit.draw_scrim(canvas, FlowDefs.PAUSE_DIM * e)
	var dy: float = -(1.0 - e) * UiDefs.PANEL_FLOAT
	var panel: Rect2 = UiDefs.PAUSE_PANEL
	UiKit.draw_panel(canvas, context, Rect2(panel.position.x, panel.position.y + dy, panel.size.x, panel.size.y), 0.97 * e)
	UiKit.draw_text(canvas, context, Loc.t(TITLE_KEY), 320.0, UiDefs.PAUSE_TITLE_Y + dy, UiDefs.PAUSE_TITLE_SIZE, Palette.GOLD,
		{"align": "center", "stroke": true, "strokeWidth": 4.0, "alpha": e})
	DrawUtils.draw_ui(canvas, context.ui_tex, SpriteDefs.UI_RECTS[&"flourish"],
		320.0 - 19.0, UiDefs.PAUSE_FLOURISH_Y + dy, 38.0, 21.0, 0.9 * e)
	for i: int in range(ROW_KEYS.size()):
		var rect: Rect2 = UiDefs.pause_row_rect(i)
		var shifted := Rect2(rect.position.x, rect.position.y + dy, rect.size.x, rect.size.y)
		var focused: bool = _list.index == i
		if focused:
			UiKit.draw_focus(canvas, shifted, e)
			UiKit.draw_focus_triangle(canvas, shifted.position.x + 7.0, shifted.position.y + shifted.size.y * 0.5, e)
		UiKit.draw_text(canvas, context, Loc.t(ROW_KEYS[i]), 320.0, UiDefs.pause_row_y(i) + dy, UiDefs.PAUSE_ROW_SIZE,
			Palette.GOLD if focused else Palette.UI_TEXT_BODY, {"align": "center", "alpha": e, "shadow": focused})
	UiKit.draw_text(canvas, context, Loc.t(FOOTER_KEY), 320.0, UiDefs.PAUSE_FOOTER_Y + dy, UiDefs.PAUSE_FOOTER_SIZE, Palette.UI_TEXT_DIM,
		{"align": "center", "shadow": false, "alpha": e})


func handle_key(event: InputEventKey) -> bool:
	if ctx == null:
		return false
	if event.is_action_pressed(InputDefs.ACTION_UP):
		if _list.move(-1):
			_tick()
		return true
	if event.is_action_pressed(InputDefs.ACTION_DOWN):
		if _list.move(1):
			_tick()
		return true
	if event.is_action_pressed(InputDefs.ACTION_ACCEPT):
		_activate(_list.index)
		return true
	if event.is_action_pressed(InputDefs.ACTION_CANCEL):
		ctx.game.resume()
		return true
	return false


func pointer_move(pos: Vector2) -> void:
	for i: int in range(ROW_KEYS.size()):
		if UiKit.hit(pos, UiDefs.pause_row_rect(i)):
			_list.select(i)
			return


func pointer_down(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> bool:
	if not InputDefs.is_pointer_button(button):
		return true
	for i: int in range(ROW_KEYS.size()):
		if UiKit.hit(pos, UiDefs.pause_row_rect(i)):
			_list.select(i)
			_activate(i)
			return true
	return true


func _activate(index: int) -> void:
	match index:
		0:
			ctx.game.resume()
		1:
			ctx.game.open_settings()
		2:
			ctx.game.open_tutorial()
		3:
			ctx.game.open_records()
		4:
			ctx.game.return_to_menu()


func _tick() -> void:
	ctx.game.ui_sound(&"tick", 0.85, 1.0)
