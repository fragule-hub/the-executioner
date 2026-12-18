class_name CrtLayer
extends CanvasLayer
## 全屏 CRT 后处理层：最上层 `CanvasLayer` + 一块 640×360 的 `ColorRect` + 读屏着色器
## （`res://scenes/shaders/crt.gdshader`）。只负责把设置里的开关 / 强度映射到着色器参数：
## 关闭或强度 0 时整层 `visible = false`，不绘制、不触发 backbuffer 拷贝，零额外开销。
## 不拦截输入（`mouse_filter = IGNORE`），不影响 640×360 逻辑坐标下的指针事件。

const SHADER_PATH := "res://scenes/shaders/crt.gdshader"

var _rect: ColorRect
var _mat: ShaderMaterial
var _on: bool = true
var _strength: float = -1.0


func _init() -> void:
	name = "CrtLayer"
	layer = 100
	var shader: Shader = load(SHADER_PATH) as Shader
	_mat = ShaderMaterial.new()
	if shader != null:
		_mat.shader = shader
	_rect = ColorRect.new()
	_rect.name = "CrtRect"
	_rect.position = Vector2.ZERO
	_rect.size = Vector2(GameMath.W, GameMath.H)
	_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _mat
	add_child(_rect)
	_mat.set_shader_parameter("resolution", Vector2(GameMath.W, GameMath.H))
	_mat.set_shader_parameter("strength", 0.6)


## 按设置同步：`enabled` 为开且强度 > 0 才绘制；强度按 0–100 → 0–1 映射。
## 只在开关 / 强度真正变化时写参数，避免每帧重复设置。
func apply(enabled: bool, intensity: float) -> void:
	var s: float = clampf(intensity / 100.0, 0.0, 1.0)
	var on: bool = enabled and s > 0.0
	if on != _on:
		_on = on
		visible = on
	if not on:
		return
	if not is_equal_approx(s, _strength):
		_strength = s
		_mat.set_shader_parameter("strength", s)


## 当前是否在绘制（测试与调试用）。
func is_effect_on() -> bool:
	return _on and visible


## 当前强度（0–1，测试用）。
func current_strength() -> float:
	return _strength if _strength >= 0.0 else float(_mat.get_shader_parameter("strength"))