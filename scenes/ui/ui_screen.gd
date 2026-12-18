class_name UiScreen
extends RefCounted
## 界面屏基类：只读 `UiContext`、画到传入的 `CanvasItem`、把输入翻成 `Game` 命令。
## 基础屏（menu / hanging / gameover / ending）由 `Simulation.state` 决定；模态屏（pause / settings）在 `GameFlow.stack` 里。

var screen_id: StringName = &""
## 为真且压栈时世界在 `playing` → 本帧冻结模拟（暂停 / 从暂停打开的设置）。
var freezes_gameplay: bool = false
## 模态屏独占输入；基础屏只在无模态时收输入。
var modal: bool = false
var ctx: UiContext = null


func enter(context: UiContext) -> void:
	ctx = context


func exit() -> void:
	pass


func update(_dt: float) -> void:
	pass


func draw(_canvas: CanvasItem, _context: UiContext) -> void:
	pass


func handle_key(_event: InputEventKey) -> bool:
	return false


func pointer_move(_pos: Vector2) -> void:
	pass


func pointer_down(_pos: Vector2, _button: int = MOUSE_BUTTON_LEFT) -> bool:
	return false


func pointer_up(_pos: Vector2) -> void:
	pass
