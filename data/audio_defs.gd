class_name AudioDefs
extends RefCounted
## 音效池与 BGM 轨道定义（对应原型 `core.js` 的 `Sound.DEFS` / `BGM_TRACKS`）。

const SFX_DIR := "res://assets/sfx/"
const BGM_DIR := "res://assets/music/"
## 线性总音量（对应原型 `sfxVolume` / `bgmVolume`）。
const SFX_VOLUME := 0.62
const BGM_VOLUME := 0.34
## BGM 淡入 / 淡出速率（原型：淡入每 40ms +0.06，淡出每 30ms -0.16）。
const BGM_FADE_IN_RATE := 1.5
const BGM_FADE_OUT_RATE := 5.3333

## BGM：情绪键（`Simulation.mood()`）→ 曲目名。文件为 `BGM_DIR + 曲目名 + ".wav"`；
## 曲目名沿用源曲包《Mini 8-Bit Fantasy Music Pack》的命名，便于对照 `docs/VERSION.md` 溯源。
## 调整某个情绪放哪首曲只改这张表（例如 menu / battle 互换），不替换文件、不触碰导入缓存。
const BGM_TRACKS: Dictionary[StringName, String] = {
	&"menu": "04_Steam_Castle_LOOP",
	&"battle": "05_Spooky_Dungeon_LOOP",
	&"rage": "03_Heroes_Fighting_LOOP",
	&"ending": "01_Active_Town_LOOP",
}


## 一个音效组的定义：变体文件、音量、音高速率范围、并发池大小。
class SfxDef:
	extends RefCounted
	var files: PackedStringArray = PackedStringArray()
	var volume: float = 0.5
	var rate_min: float = 1.0
	var rate_max: float = 1.0
	var pool: int = 1

	func _init(p_files: Array[String], p_volume: float, p_rate_min: float, p_rate_max: float, p_pool: int) -> void:
		files = PackedStringArray(p_files)
		volume = p_volume
		rate_min = p_rate_min
		rate_max = p_rate_max
		pool = p_pool


## 第 `play_index` 次播放选用的变体下标：顺序循环覆盖 `files` 的全部文件。
## 变体选择与并发池大小解耦（池只决定同时发声数，不限制可播放的变体）。
static func variant_index(def: SfxDef, play_index: int) -> int:
	var n: int = def.files.size()
	if n <= 0:
		return 0
	return posmod(play_index, n)


## 全部音效组（15 组、引用 29 个 WAV 文件，按原型 `Sound.DEFS`；文件清单与定义一一对应）。
static func sfx_defs() -> Dictionary[StringName, SfxDef]:
	var defs: Dictionary[StringName, SfxDef] = {}
	defs[&"slash"] = SfxDef.new(["slash_1", "slash_2", "slash_3", "slash_4"], 0.46, 0.94, 1.08, 3)
	defs[&"hit"] = SfxDef.new(["gore_1", "gore_2", "splat_quick", "crunch_splat", "splat_double_quick", "squelching_1"], 0.62, 0.92, 1.08, 4)
	defs[&"clang"] = SfxDef.new(["parry_1", "parry_2", "parry_3"], 0.52, 0.94, 1.06, 3)
	defs[&"kingHit"] = SfxDef.new(["deflect_1", "deflect_2"], 0.58, 0.95, 1.05, 2)
	defs[&"critical"] = SfxDef.new(["critical_1", "critical_2"], 0.5, 0.96, 1.05, 2)
	defs[&"noble"] = SfxDef.new(["harpsi_neg"], 0.5, 1.0, 1.0, 1)
	defs[&"miss"] = SfxDef.new(["neg_quick", "whoosh_2"], 0.5, 0.9, 1.0, 2)
	defs[&"laugh"] = SfxDef.new(["harpsi_neg_quick"], 0.42, 0.78, 0.9, 2)
	defs[&"horn"] = SfxDef.new(["brass_start"], 0.56, 1.0, 1.0, 1)
	defs[&"rage"] = SfxDef.new(["brass_negative_long", "horror_sting"], 0.56, 1.0, 1.0, 2)
	defs[&"tick"] = SfxDef.new(["tick"], 0.22, 0.9, 1.1, 2)
	defs[&"death"] = SfxDef.new(["bit_defeated", "horror_sting"], 0.58, 1.0, 1.0, 2)
	defs[&"ending"] = SfxDef.new(["brass_complete"], 0.62, 1.0, 1.0, 1)
	defs[&"start"] = SfxDef.new(["bit_start"], 0.46, 1.0, 1.0, 1)
	defs[&"tierUp"] = SfxDef.new(["chime_pos"], 0.46, 1.0, 1.0, 1)
	return defs
