class_name UiKit
extends RefCounted
## 界面通用绘制与命中工具：沿用 `DrawUtils` 像素字 + `Palette` 语义色，不引入 Control 主题。


static func draw_text(canvas: CanvasItem, ctx: UiContext, text: String, x: float, y: float, size: float, color: Color, opts: Dictionary = {}) -> void:
	DrawUtils.draw_text(canvas, ctx.fonts, text, x, y, size, color, opts)


## 文本实际像素宽度（与 `draw_text` 同一字体 / 字号解析）。
static func text_width(ctx: UiContext, text: String, size: float, latin: bool = false) -> float:
	return DrawUtils.text_width(ctx.fonts, text, size, latin)


static func draw_panel(canvas: CanvasItem, ctx: UiContext, rect: Rect2, alpha: float = 1.0) -> void:
	DrawUtils.draw_panel(canvas, ctx.ui_tex, rect.position.x, rect.position.y, rect.size.x, rect.size.y, Color("100c14"), alpha, false)


static func draw_scrim(canvas: CanvasItem, alpha: float) -> void:
	if alpha <= 0.0:
		return
	canvas.draw_rect(Rect2(0.0, 0.0, GameMath.W, GameMath.H), Color(Palette.UI_SCRIM.r, Palette.UI_SCRIM.g, Palette.UI_SCRIM.b, alpha), true)


static func with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * clampf(alpha, 0.0, 1.0))


## 焦点行底条（金色半透明填充）。
static func draw_focus(canvas: CanvasItem, rect: Rect2, alpha: float = 1.0) -> void:
	var c: Color = Palette.UI_FOCUS_FILL
	canvas.draw_rect(rect, Color(c.r, c.g, c.b, c.a * clampf(alpha, 0.0, 1.0)), true)


## 焦点行左侧小三角（指向右）。
static func draw_focus_triangle(canvas: CanvasItem, x: float, center_y: float, alpha: float = 1.0) -> void:
	var c: Color = with_alpha(Palette.UI_FOCUS_TRIANGLE, alpha)
	var pts := PackedVector2Array([Vector2(x, center_y - 4.0), Vector2(x + 4.0, center_y), Vector2(x, center_y + 4.0)])
	canvas.draw_colored_polygon(pts, c)


## 居中按钮：聚焦时底条 + 金文字，未聚焦为暗色字；`rect` 同时是点击热区。
static func draw_button(canvas: CanvasItem, ctx: UiContext, rect: Rect2, label: String, focused: bool, alpha: float = 1.0) -> void:
	if focused:
		draw_focus(canvas, rect, alpha)
		draw_focus_triangle(canvas, rect.position.x + 7.0, rect.position.y + rect.size.y * 0.5, alpha)
	var color: Color = Palette.GOLD if focused else Palette.UI_BUTTON_IDLE
	draw_text(canvas, ctx, label, rect.position.x + rect.size.x * 0.5, UiDefs.result_button_text_y(rect),
		UiDefs.RESULT_BTN_FONT, color, {"align": "center", "alpha": alpha, "shadow": focused})


## 页签：居中文字 + 选中时底部 2px 下划线（设置 / 记录共用）；`tab_y` / `underline_y` 已含入场位移。
static func draw_tab(canvas: CanvasItem, ctx: UiContext, label: String, x: float, tab_y: float, size: float,
		active: bool, color: Color, underline_y: float, underline_w: float, alpha: float,
		underline_color: Color = Palette.GOLD) -> void:
	draw_text(canvas, ctx, label, x, tab_y, size, color, {"align": "center", "shadow": false, "alpha": alpha})
	if active:
		canvas.draw_rect(Rect2(x - underline_w * 0.5, underline_y, underline_w, 2.0), with_alpha(underline_color, alpha), true)


## 滑条：暗槽 + 金色填充 + 深色描边滑块（`x` 为轨道左端，`center_y` 为轨道中心）。
static func draw_slider(canvas: CanvasItem, x: float, center_y: float, frac: float, focused: bool, alpha: float = 1.0) -> void:
	var w: float = UiDefs.SETTINGS_SLIDER_W
	var h: float = UiDefs.SETTINGS_SLIDER_H
	var f: float = clampf(frac, 0.0, 1.0)
	var track := Rect2(x, center_y - h * 0.5, w, h)
	canvas.draw_rect(track, with_alpha(Palette.UI_SLIDER_TRACK, alpha), true)
	var fill_w: float = roundf(w * f)
	if fill_w > 0.0:
		canvas.draw_rect(Rect2(x, track.position.y, fill_w, h), with_alpha(Palette.UI_SLIDER_FILL, alpha), true)
	var knob_w: float = UiDefs.SETTINGS_KNOB_W
	var knob_h: float = UiDefs.SETTINGS_KNOB_H
	var kx: float = roundf(x + (w - knob_w) * f)
	var ky: float = roundf(center_y - knob_h * 0.5)
	canvas.draw_rect(Rect2(kx - 1.0, ky - 1.0, knob_w + 2.0, knob_h + 2.0), with_alpha(Color("1a141c"), alpha), true)
	var knob_col: Color = Palette.GOLD_BRIGHT if focused else Palette.GOLD
	canvas.draw_rect(Rect2(kx, ky, knob_w, knob_h), with_alpha(knob_col, alpha), true)


## 开关：34×16 胶囊 + 12×12 滑块（开=金底滑块靠右，关=灰底滑块靠左）。
static func draw_toggle(canvas: CanvasItem, center_x: float, center_y: float, on: bool, alpha: float = 1.0) -> void:
	var w: float = UiDefs.SETTINGS_TOGGLE_W
	var h: float = UiDefs.SETTINGS_TOGGLE_H
	var x: float = roundf(center_x - w * 0.5)
	var y: float = roundf(center_y - h * 0.5)
	var bg: Color = Palette.UI_TOGGLE_ON if on else Palette.UI_TOGGLE_OFF
	canvas.draw_rect(Rect2(x, y, w, h), with_alpha(bg, alpha), true)
	var knob: float = UiDefs.SETTINGS_TOGGLE_KNOB
	var kx: float = roundf(x + (w - knob - 2.0) if on else x + 2.0)
	var ky: float = roundf(center_y - knob * 0.5)
	canvas.draw_rect(Rect2(kx, ky, knob, knob), with_alpha(Palette.UI_TOGGLE_KNOB, alpha), true)


static func hit(pos: Vector2, rect: Rect2) -> bool:
	return rect.has_point(pos)


## 竖向渐变贴图（顶部 → 底部），用于主界面上下渐暗。
static func vertical_gradient(top: Color, bottom: Color) -> GradientTexture2D:
	return DrawUtils.vertical_gradient(PackedFloat32Array([0.0, 1.0]), PackedColorArray([top, bottom]))


static func ease_out_cubic(p: float) -> float:
	var c: float = clampf(p, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)
