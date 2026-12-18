class_name SpriteDefs
extends RefCounted
## 切图元数据、序列帧表、UI 图集切片与贴图加载（对应原型 `sprites.js` 的 `SHEET_META` / `UI` / `ASSET_IMAGES`）。

## 序列帧表尺寸：Vector3i(每帧宽, 每帧高, 帧数)。
const SHEET_META: Dictionary[StringName, Vector3i] = {
	&"prisoner0": Vector3i(30, 45, 5),
	&"prisoner1": Vector3i(18, 46, 4),
	&"prisoner2": Vector3i(31, 42, 8),
	&"prisoner3": Vector3i(25, 41, 7),
	&"noble0": Vector3i(48, 48, 3),
	&"noble1": Vector3i(48, 48, 3),
	&"armored_knight3_0": Vector3i(66, 55, 12),
	&"armored_knight3_1": Vector3i(66, 55, 12),
	&"armored_knight2_0": Vector3i(44, 45, 12),
	&"armored_knight2_1": Vector3i(44, 45, 12),
	&"armored_knight4_0": Vector3i(65, 80, 12),
	&"armored_knight4_1": Vector3i(65, 80, 12),
	&"armored_knight4_2": Vector3i(65, 80, 12),
	&"king": Vector3i(48, 48, 6),
	&"exec": Vector3i(184, 96, 9),
}

## 序列帧特效表：Vector3i(每帧宽, 每帧高, 帧数)；贴图路径 `res://assets/fx/<kind>.png`。
const FX_META: Dictionary[StringName, Vector3i] = {
	&"splatter": Vector3i(64, 64, 8),
	&"burst_red": Vector3i(64, 64, 10),
	&"burst_violet": Vector3i(64, 64, 10),
	&"impact_white": Vector3i(64, 64, 7),
	&"impact_yellow": Vector3i(64, 64, 9),
	&"fire": Vector3i(32, 32, 12),
}

## 常规贴图路径（不含特效：特效走 `fx_texture_path`）。
const IMAGE_PATHS: Dictionary[StringName, String] = {
	&"bg": "res://assets/bg/bg.png",
	&"frame": "res://assets/bg/frame.png",
	&"ui": "res://assets/ui/ui.png",
	&"crown": "res://assets/chars/crown.png",
	&"prisoner0": "res://assets/chars/prisoner0.png",
	&"prisoner1": "res://assets/chars/prisoner1.png",
	&"prisoner2": "res://assets/chars/prisoner2.png",
	&"prisoner3": "res://assets/chars/prisoner3.png",
	&"noble0": "res://assets/chars/noble0.png",
	&"noble1": "res://assets/chars/noble1.png",
	&"armored_knight3_0": "res://assets/chars/armored_knight3_0.png",
	&"armored_knight3_1": "res://assets/chars/armored_knight3_1.png",
	&"armored_knight2_0": "res://assets/chars/armored_knight2_0.png",
	&"armored_knight2_1": "res://assets/chars/armored_knight2_1.png",
	&"armored_knight4_0": "res://assets/chars/armored_knight4_0.png",
	&"armored_knight4_1": "res://assets/chars/armored_knight4_1.png",
	&"armored_knight4_2": "res://assets/chars/armored_knight4_2.png",
	&"king": "res://assets/chars/king.png",
	&"exec": "res://assets/chars/exec.png",
}

## UI 图集（500×234）元素矩形（对应原型 `UI`）。
const UI_RECTS: Dictionary[StringName, Rect2i] = {
	&"frameDark": Rect2i(2, 4, 100, 100),
	&"frameLight": Rect2i(2, 116, 100, 100),
	&"btnDark": Rect2i(114, 4, 52, 52),
	&"btnRed": Rect2i(178, 4, 52, 52),
	&"btnDark2": Rect2i(242, 6, 52, 50),
	&"pillDark": Rect2i(114, 68, 52, 20),
	&"pillRed": Rect2i(178, 68, 52, 20),
	&"pillDark2": Rect2i(242, 70, 52, 18),
	&"heartFull": Rect2i(263, 107, 26, 23),
	&"heartHalf": Rect2i(295, 107, 26, 23),
	&"heartEmpty": Rect2i(327, 107, 26, 23),
	&"barDark": Rect2i(130, 120, 52, 11),
	&"barRed": Rect2i(132, 138, 48, 7),
	&"barOrnate": Rect2i(130, 197, 100, 18),
	&"barLong": Rect2i(114, 152, 68, 12),
	&"flourish": Rect2i(297, 143, 38, 21),
	&"filigree": Rect2i(258, 148, 113, 59),
}

const PRISONER_SHEETS: Array[StringName] = [&"prisoner0", &"prisoner1", &"prisoner2", &"prisoner3"]
const NOBLE_SHEETS: Array[StringName] = [&"noble0", &"noble1"]
const KING_SHEET: StringName = &"king"
const KING_FRAME_IDLE_0: int = 0
const KING_FRAME_IDLE_1: int = 1
const KING_FRAME_LAUGH: int = 2
const KING_FRAME_ANGRY: int = 3
const KING_FRAME_WATCH: int = 4
const KING_FRAME_PANIC: int = 5
const EXEC_SHEET: StringName = &"exec"
const EXEC_IDLE_FRAMES: Array[int] = [0, 1, 2, 3]
## 挥砍 5 帧：起手 `[4,5,6]`（举刀 / 挥出 / 命中定格）；收招直接逆转起手 `[5,4]`（从命中定格收回举刀，再回待机）。
## 原 7、8 两帧与命中定格几乎同姿（随势余帧），不再入表、留作备用。
const EXEC_ATK_START_FRAMES: Array[int] = [4, 5, 6]
const EXEC_ATK_STRIKE_FRAME: int = 6
const EXEC_ATK_END_FRAMES: Array[int] = [5, 4]
const EXEC_IDLE_FPS: float = 5.0
const EXEC_W: int = 184
const EXEC_H: int = 96
const CROWN_SHEET: StringName = &"crown"
const CROWN_W: int = 30
const CROWN_H: int = 12
const KING_IDLE_FPS: float = 2.2
const FIRE_FPS: float = 13.0
const FIRE_FRAMES: int = 12


## 查表尺寸；未知键返回零向量。
static func sheet_meta(key: StringName) -> Vector3i:
	return SHEET_META.get(key, Vector3i.ZERO)


## 特效贴图路径。
static func fx_texture_path(kind: StringName) -> String:
	return "res://assets/fx/%s.png" % String(kind)


## 加载全部常规贴图（不含特效）。
static func load_textures() -> Dictionary[StringName, Texture2D]:
	var out: Dictionary[StringName, Texture2D] = {}
	for key: StringName in IMAGE_PATHS:
		var tex: Texture2D = load(IMAGE_PATHS[key]) as Texture2D
		if tex != null:
			out[key] = tex
	return out


## 加载全部序列帧特效贴图。
static func load_fx_textures() -> Dictionary[StringName, Texture2D]:
	var out: Dictionary[StringName, Texture2D] = {}
	for kind: StringName in FX_META:
		var tex: Texture2D = load(fx_texture_path(kind)) as Texture2D
		if tex != null:
			out[kind] = tex
	return out


## 序列帧特效当前帧的源区域（按进度 `t / dur` 取帧）；未知 kind 或 `dur <= 0` 返回空矩形。
static func fx_frame_region(kind: StringName, t: float, dur: float) -> Rect2:
	var meta: Vector3i = FX_META.get(kind, Vector3i.ZERO)
	if meta.z <= 0 or dur <= 0.0:
		return Rect2()
	var idx: int = clampi(int(floorf(t / dur * float(meta.z))), 0, meta.z - 1)
	return Rect2(float(idx * meta.x), 0.0, float(meta.x), float(meta.y))
