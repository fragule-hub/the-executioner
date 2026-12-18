extends Node2D
## 主场景：组装竞技场视图（`ArenaView`）、界面根（`UiRoot`）、CRT 后处理层（`CrtLayer`）与调试接口（`DebugApi`），
## 驱动主循环（`Game.update` + `UiRoot.update`），并把原始鼠标 / 触摸 / 键盘事件交给 `UiRoot` 路由；
## 未被界面消费的指针事件落到划痕玩法。

const GameScript := preload("res://game/game.gd")
const AudioScript := preload("res://game/audio.gd")

var _game: GameScript
var _sim: Simulation
var _arena: ArenaView
var _ui: UiRoot
var _crt: CrtLayer
var _quitting: bool = false
## 当前划痕的输入来源：0 无 / 1 鼠标 / 2 触摸（用于区分「鼠标抬起事件丢失」与触摸拖动）。
const STROKE_NONE := 0
const STROKE_MOUSE := 1
const STROKE_TOUCH := 2
var _stroke_source: int = STROKE_NONE


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_game = get_node("/root/Game") as GameScript
	_sim = _game.sim
	var api := DebugApi.new()
	api.name = "DebugApi"
	add_child(api)
	_arena = ArenaView.new()
	_arena.name = "ArenaView"
	add_child(_arena)
	_ui = UiRoot.new()
	_ui.name = "UiRoot"
	add_child(_ui)
	# CRT 后处理在最上层（layer 100），只读设置、不拦截输入
	_crt = CrtLayer.new()
	add_child(_crt)
	_sync_crt()
	# 画布光标：十字准星（对应原型 canvas { cursor: crosshair }）
	Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	# 窗口关闭走优雅退出：先停音频并让混音线程归还播放实例，再退出
	get_tree().auto_accept_quit = false
	# 自动演示：`-- --autoplay`（无头冒烟 / 截图）
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--autoplay":
			_sim.autoplay = true
			_game.start_run()
			break


func _process(delta: float) -> void:
	if _game == null:
		return
	var dt: float = minf(delta, 0.05)
	if dt > 0.0:
		_game.update(dt)
	if _arena != null:
		_arena.request_redraw()
	if _ui != null:
		_ui.update(dt)
	_sync_crt()


## CRT 层只读状态：开关 / 强度来自 `Game.flow.settings`，界面只负责显示。
func _sync_crt() -> void:
	if _crt == null or _game == null:
		return
	_crt.apply(_game.flow.settings.crt_enabled, _game.flow.settings.crt_intensity)


func _unhandled_input(event: InputEvent) -> void:
	if _game == null or _sim == null:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.is_action_pressed(InputDefs.ACTION_STROKE):
			if not _ui.handle_pointer_down(mb.position, mb.button_index):
				_press(mb.position, STROKE_MOUSE)
		elif mb.is_action_released(InputDefs.ACTION_STROKE):
			_ui.handle_pointer_up(mb.position)
			_release()
		elif mb.pressed:
			# 非主操作鼠标键仍交给界面层（主界面「鼠标任意键」开始、其他屏幕忽略）
			_ui.handle_pointer_down(mb.position, mb.button_index)
		else:
			_ui.handle_pointer_up(mb.position)
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_ui.handle_pointer_move(mm.position)
		if _sim.stroke != null and _stroke_source == STROKE_MOUSE:
			if (mm.button_mask & InputDefs.stroke_button_mask()) != 0:
				# 按住期间指针拖出窗口再回来仍算同一笔，划痕照常推进
				_game.move_stroke(mm.position.x, mm.position.y)
			else:
				# 移动事件不带主操作按键：抬起发生在窗口外（事件丢失），此处补结束划痕
				_release()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			if not _ui.handle_pointer_down(st.position, MOUSE_BUTTON_LEFT):
				_press(st.position, STROKE_TOUCH)
		else:
			_ui.handle_pointer_up(st.position)
			_release()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		_ui.handle_pointer_move(sd.position)
		if _sim.stroke != null:
			_game.move_stroke(sd.position.x, sd.position.y)
	elif event is InputEventKey:
		_ui.handle_key(event as InputEventKey)


## `PLAYING` 或走入 `INTRO` 且无模态时由 `UiRoot.handle_pointer_down` 放行到此处起笔（左键点主界面开局当次按下即起笔）。
func _press(pos: Vector2, source: int = STROKE_MOUSE) -> void:
	if _sim.state != Simulation.State.PLAYING and _sim.state != Simulation.State.INTRO:
		return
	_stroke_source = source
	_game.start_stroke(pos.x, pos.y)


func _release() -> void:
	_stroke_source = STROKE_NONE
	_game.end_stroke()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_gracefully()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		# 只认窗口失焦（切走 / Alt-Tab）：指针滑出窗口边缘不算抬手，按住拖回仍续同一笔
		if _game != null and _sim != null:
			_release()
			if _ui != null:
				_ui.on_focus_lost()


func _quit_gracefully() -> void:
	if _quitting:
		return
	_quitting = true
	var audio: AudioScript = get_node_or_null("/root/Audio") as AudioScript
	if audio != null:
		await audio.shutdown()
	get_tree().quit()
