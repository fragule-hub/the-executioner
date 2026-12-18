class_name FontDefs
extends RefCounted
## 四套像素字体的路径与加载（对应原型 `render.js` 的 `FONT_BODY / FONT_SMALL / FONT_TITLE / FONT_LATIN`）。
## 字体随包加载：关闭系统回退、关闭抗锯齿/微调/亚像素定位，保持硬像素边。

const BODY_PATH := "res://assets/fonts/VonwaonBitmap-16px.ttf"
const SMALL_PATH := "res://assets/fonts/fusion-pixel-12px-monospaced-zh_hans.ttf"
## 粗柳坊新 24 / 16 Bold 由原型 woff2 用 fontTools 转为 TTF（引擎 4.8 不支持 woff2 导入）。
const TITLE_PATH := "res://assets/fonts/c24xcn.ttf"
const LATIN_PATH := "res://assets/fonts/c16xcnb.ttf"

const PATHS: Dictionary[StringName, String] = {
	&"body": BODY_PATH,
	&"small": SMALL_PATH,
	&"title": TITLE_PATH,
	&"latin": LATIN_PATH,
}


## 加载全部字体并套用像素渲染参数；缺失或导入失败的条目不会出现在返回字典里。
## 正文/标题/西文字体缺 “·” “—” 等标点，统一回退到缝合像素 12（显式 fallback，不依赖系统字体）。
static func load_all() -> Dictionary[StringName, FontFile]:
	var fonts: Dictionary[StringName, FontFile] = {}
	for key: StringName in PATHS:
		var font: FontFile = load(PATHS[key]) as FontFile
		if font == null:
			continue
		configure_pixel(font)
		fonts[key] = font
	var fallback: FontFile = fonts.get(&"small")
	if fallback != null:
		var chain: Array[Font] = [fallback]
		for key: StringName in fonts:
			if key != &"small":
				fonts[key].fallbacks = chain
	return fonts


## 逐项设置像素字体的渲染参数（可重复调用）。
static func configure_pixel(font: FontFile) -> void:
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.allow_system_fallback = false
