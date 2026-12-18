class_name ResultScreen
extends UiScreen
## 结算 / 结局基础屏共用基类：两按钮（左「开始新游戏」/ 右「返回主界面」）焦点、键鼠交互与按钮绘制。
## 子类只负责自己的 `screen_id`、`draw()`、可选的 `left_button_text()` 与 `_ready_to_act()` 放行条件。

## 结局与「碎甲国王归位致死」结算的左按钮文案：脱离上一周期、开启新的一局。
const NEW_GAME_KEY: StringName = &"result.new_game"
## 普通处刑结束的左按钮文案：本周期内重来。
const RESTART_KEY: StringName = &"result.restart"
const RIGHT_BUTTON_KEY: StringName = &"result.back_to_menu"

var _list: UiList = UiList.new()


func enter(context: UiContext) -> void:
	super.enter(context)
	_list.set_count(2)
	_list.index = 0


## 左按钮文案；子类按本局结局改写（默认「开始新游戏」）。
func left_button_text() -> String:
	return Loc.t(NEW_GAME_KEY)


## 是否已接受操作（结局屏在卡片淡入后才放行；结算屏恒为真）。
func _ready_to_act() -> bool:
	return true


## 画两枚结果按钮（`alpha` 为整屏淡入系数）。
func _draw_buttons(canvas: CanvasItem, context: UiContext, alpha: float = 1.0) -> void:
	UiKit.draw_button(canvas, context, UiDefs.RESULT_BTN_LEFT, left_button_text(), _list.index == 0, alpha)
	UiKit.draw_button(canvas, context, UiDefs.RESULT_BTN_RIGHT, Loc.t(RIGHT_BUTTON_KEY), _list.index == 1, alpha)


func _restart() -> void:
	ctx.game.restart_run()


func _menu() -> void:
	ctx.game.return_to_menu()


func _tick() -> void:
	ctx.game.ui_sound(&"tick", 0.85, 1.0)


func handle_key(event: InputEventKey) -> bool:
	if ctx == null:
		return false
	if event.is_action_pressed(InputDefs.ACTION_LEFT):
		if _list.select(0):
			_tick()
		return true
	if event.is_action_pressed(InputDefs.ACTION_RIGHT):
		if _list.select(1):
			_tick()
		return true
	if event.is_action_pressed(InputDefs.ACTION_ACCEPT):
		if _ready_to_act():
			if _list.index == 1:
				_menu()
			else:
				_restart()
		return true
	if event.is_action_pressed(InputDefs.ACTION_RESTART):
		if _ready_to_act():
			_restart()
		return true
	if event.is_action_pressed(InputDefs.ACTION_CANCEL):
		if _ready_to_act():
			_menu()
		return true
	return false


func pointer_move(pos: Vector2) -> void:
	if UiKit.hit(pos, UiDefs.RESULT_BTN_LEFT):
		_list.select(0)
	elif UiKit.hit(pos, UiDefs.RESULT_BTN_RIGHT):
		_list.select(1)


func pointer_down(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> bool:
	if ctx == null:
		return false
	if InputDefs.is_pointer_button(button) and _ready_to_act():
		if UiKit.hit(pos, UiDefs.RESULT_BTN_RIGHT):
			_list.select(1)
			_menu()
		elif UiKit.hit(pos, UiDefs.RESULT_BTN_LEFT):
			_list.select(0)
			_restart()
		else:
			_restart()
	return true
