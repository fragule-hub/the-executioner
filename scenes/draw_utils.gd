class_name DrawUtils
extends RefCounted
## 绘制工具（对应原型 `render.js` / `sprites.js` 的 `drawText / drawUI / drawUI9`）。
## 像素字体按原生点阵绘制，大字号经整数倍放大；UI 图集支持九宫格拉伸。

const DEFAULT_STROKE_COLOR := Color("160c12")


## 文本绘制：`size` 对应原型的逻辑字号（<=12 缝合像素 12；<=20 凤凰点阵 16；>20 粗柳坊新 24 ×倍率）。
## opts：align（left/center/right）、alpha、shadow（默认 true）、shadowX/shadowY（默认 2）、
##       stroke、strokeWidth（默认 3，最终像素）、strokeColor、latin（西文副标字体）。
static func draw_text(ci: CanvasItem, fonts: Dictionary, text: String, x: float, y: float, size: float, color: Color, opts: Dictionary = {}) -> void:
	if text.is_empty():
		return
	var spec: Array = _font_and_size(fonts, size, bool(opts.get("latin", false)))
	var font: Font = spec[0] as Font
	if font == null:
		return
	var font_size: int = int(spec[1])
	var alpha: float = clampf(float(opts.get("alpha", 1.0)), 0.0, 1.0)
	if alpha <= 0.0:
		return
	var align: String = String(opts.get("align", "left"))
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var ox: float = x
	if align == "center":
		ox = x - width * 0.5
	elif align == "right":
		ox = x - width
	var pos := Vector2(ox, y)
	var fill := Color(color.r, color.g, color.b, color.a * alpha)
	if bool(opts.get("stroke", false)):
		var stroke_w: int = maxi(1, roundi(float(opts.get("strokeWidth", 3.0))))
		var stroke_col: Color = opts.get("strokeColor", DEFAULT_STROKE_COLOR)
		stroke_col.a *= alpha
		ci.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, stroke_w, stroke_col)
	if bool(opts.get("shadow", true)):
		var sx: float = float(opts.get("shadowX", 2))
		var sy: float = float(opts.get("shadowY", 2))
		ci.draw_string(font, pos + Vector2(sx, sy), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.0, 0.0, 0.0, 0.75 * alpha))
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, fill)


## 文本像素宽度（与 `draw_text` 同一套字体 / 字号解析；空文本为 0），供下划线、热区与居中对齐取真实字宽。
static func text_width(fonts: Dictionary, text: String, size: float, latin: bool = false) -> float:
	if text.is_empty():
		return 0.0
	var spec: Array = _font_and_size(fonts, size, latin)
	var font: Font = spec[0] as Font
	if font == null:
		return 0.0
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(spec[1])).x


## 逻辑字号 → [Font, 像素字号]：<=12 缝合像素 12；<=20 凤凰点阵 16；>20 粗柳坊新 24（按 2× / 3× 放大）；`latin` 用西文副标字体 16。
static func _font_and_size(fonts: Dictionary, size: float, latin: bool) -> Array:
	var font_key: StringName = &"small"
	var native: int = 12
	var scale_i: int = 1
	if latin:
		font_key = &"latin"
		native = 16
	elif size <= 12.0:
		font_key = &"small"
		native = 12
	elif size <= 20.0:
		font_key = &"body"
		native = 16
	else:
		font_key = &"title"
		native = 24
		if size <= 27.0:
			scale_i = 1
		elif size <= 46.0:
			scale_i = 2
		else:
			scale_i = 3
	return [fonts.get(font_key) as Font, native * scale_i]


## 从 UI 图集绘制一个元素（`rect` 为图集内像素矩形）。
static func draw_ui(ci: CanvasItem, ui_tex: Texture2D, rect: Rect2i, x: float, y: float, w: float = -1.0, h: float = -1.0, alpha: float = 1.0) -> void:
	if ui_tex == null:
		return
	var dw: float = float(rect.size.x) if w < 0.0 else float(roundi(w))
	var dh: float = float(rect.size.y) if h < 0.0 else float(roundi(h))
	var region := Rect2(float(rect.position.x), float(rect.position.y), float(rect.size.x), float(rect.size.y))
	var dest := Rect2(roundf(x), roundf(y), dw, dh)
	ci.draw_texture_rect_region(ui_tex, dest, region, Color(1.0, 1.0, 1.0, alpha))


## 九宫格绘制：把 UI 图集中 rect 的四边中段拉伸到 w×h，边角保持 b 像素。
static func draw_ui9(ci: CanvasItem, ui_tex: Texture2D, rect: Rect2i, x: float, y: float, w: float, h: float, b: int, alpha: float = 1.0) -> void:
	if ui_tex == null:
		return
	var sx: float = float(rect.position.x)
	var sy: float = float(rect.position.y)
	var sw: float = float(rect.size.x)
	var sh: float = float(rect.size.y)
	var bf: float = float(b)
	var iw: float = sw - bf * 2.0
	var ih: float = sh - bf * 2.0
	var dw: float = w - bf * 2.0
	var dh: float = h - bf * 2.0
	x = roundf(x)
	y = roundf(y)
	var mod := Color(1.0, 1.0, 1.0, alpha)
	# 四角
	ci.draw_texture_rect_region(ui_tex, Rect2(x, y, bf, bf), Rect2(sx, sy, bf, bf), mod)
	ci.draw_texture_rect_region(ui_tex, Rect2(x + w - bf, y, bf, bf), Rect2(sx + sw - bf, sy, bf, bf), mod)
	ci.draw_texture_rect_region(ui_tex, Rect2(x, y + h - bf, bf, bf), Rect2(sx, sy + sh - bf, bf, bf), mod)
	ci.draw_texture_rect_region(ui_tex, Rect2(x + w - bf, y + h - bf, bf, bf), Rect2(sx + sw - bf, sy + sh - bf, bf, bf), mod)
	# 四边
	if dw > 0.0:
		ci.draw_texture_rect_region(ui_tex, Rect2(x + bf, y, dw, bf), Rect2(sx + bf, sy, iw, bf), mod)
		ci.draw_texture_rect_region(ui_tex, Rect2(x + bf, y + h - bf, dw, bf), Rect2(sx + bf, sy + sh - bf, iw, bf), mod)
	if dh > 0.0:
		ci.draw_texture_rect_region(ui_tex, Rect2(x, y + bf, bf, dh), Rect2(sx, sy + bf, bf, ih), mod)
		ci.draw_texture_rect_region(ui_tex, Rect2(x + w - bf, y + bf, bf, dh), Rect2(sx + sw - bf, sy + bf, bf, ih), mod)
	if dw > 0.0 and dh > 0.0:
		ci.draw_texture_rect_region(ui_tex, Rect2(x + bf, y + bf, dw, dh), Rect2(sx + bf, sy + bf, iw, ih), mod)


## 贵族头顶小金冠标记（对局与教程共用）：`(bx, by)` 为 12×8 基准框左上角，`scale` 等比放大。
static func draw_noble_crown(ci: CanvasItem, bx: float, by: float, alpha: float = 1.0, scale: float = 1.0) -> void:
	var gold: Color = Palette.GOLD_BRIGHT
	gold.a *= alpha
	var back: Color = Palette.NOBLE_CROWN_BACK
	back.a *= alpha
	var red: Color = Palette.NOBLE_CROWN_RED
	red.a *= alpha
	ci.draw_rect(Rect2(roundf(bx - scale), roundf(by - scale), roundf(12.0 * scale), roundf(8.0 * scale)), back, true)
	ci.draw_rect(Rect2(roundf(bx), roundf(by + 3.0 * scale), roundf(10.0 * scale), roundf(2.0 * scale)), gold, true)
	ci.draw_rect(Rect2(roundf(bx), roundf(by), roundf(2.0 * scale), roundf(3.0 * scale)), gold, true)
	ci.draw_rect(Rect2(roundf(bx + 4.0 * scale), roundf(by - scale), roundf(2.0 * scale), roundf(4.0 * scale)), gold, true)
	ci.draw_rect(Rect2(roundf(bx + 8.0 * scale), roundf(by), roundf(2.0 * scale), roundf(3.0 * scale)), gold, true)
	ci.draw_rect(Rect2(roundf(bx + 4.0 * scale), roundf(by + 3.0 * scale), roundf(2.0 * scale), roundf(scale)), red, true)


## 面板：`hud=true` → 半透明暗底 + 暗红花纹描边（HUD）；否则 → 暗红花纹黑底大框（九宫格）。
static func draw_panel(ci: CanvasItem, ui_tex: Texture2D, x: float, y: float, w: float, h: float, bg: Color, alpha: float = 0.96, hud: bool = false) -> void:
	if hud:
		var bg_col := Color(bg.r, bg.g, bg.b, alpha * 0.84)
		ci.draw_rect(Rect2(x + 6.0, y + 6.0, w - 12.0, h - 12.0), bg_col, true)
		draw_ui9(ci, ui_tex, SpriteDefs.UI_RECTS[&"frameLight"], x, y, w, h, 16, 0.95)
	else:
		draw_ui9(ci, ui_tex, SpriteDefs.UI_RECTS[&"frameDark"], x, y, w, h, 16, alpha)


## 时间文本 mm:ss（对应原型 `fmtTime`）。
static func fmt_time(sec_value: float) -> String:
	var total: int = int(floorf(sec_value))
	var m: int = int(float(total) / 60.0)
	var s: int = total % 60
	var ms: String = ("%02d" % m)
	var ss: String = ("%02d" % s)
	return ms + ":" + ss


## 径向渐变贴图（中心 → 边缘，`diameter × diameter`），用于暗角、血怒红晕、烛光与预警光团。
static func radial_gradient(diameter: int, offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.gradient = _gradient(offsets, colors)
	t.width = diameter
	t.height = diameter
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


## 竖向渐变贴图（8×128，顶部 → 底部），用于主界面上下渐暗与看台背板。
static func vertical_gradient(offsets: PackedFloat32Array, colors: PackedColorArray) -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.gradient = _gradient(offsets, colors)
	t.width = 8
	t.height = 128
	t.fill = GradientTexture2D.FILL_LINEAR
	t.fill_from = Vector2(0.0, 0.0)
	t.fill_to = Vector2(0.0, 1.0)
	return t


## 按偏移 / 颜色表构造 `Gradient`（首末点直接赋值，中间点追加）。
static func _gradient(offsets: PackedFloat32Array, colors: PackedColorArray) -> Gradient:
	var g := Gradient.new()
	g.set_offset(0, offsets[0])
	g.set_color(0, colors[0])
	g.set_offset(1, offsets[offsets.size() - 1])
	g.set_color(1, colors[colors.size() - 1])
	for i: int in range(1, offsets.size() - 1):
		g.add_point(offsets[i], colors[i])
	return g
