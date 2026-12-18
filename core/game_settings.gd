class_name GameSettings
extends RefCounted
## 设置值对象（纯数据，不碰文件与引擎）：字段与 `SettingsDefs.items()` 的 key 一一对应。
## 数值项 0–100；开关项用 bool 字段，`get_value / set_value` 以 0/1 读写。

var master: float = 100.0
var music: float = 100.0
var sfx: float = 100.0
var muted: bool = false
var fullscreen: bool = false
## CRT 全屏后处理：默认开、强度 30%（0–100%，步长 10；0 等效关闭）。
var crt_enabled: bool = true
var crt_intensity: float = 30.0
var shake: float = 100.0
var flash: float = 100.0
## 界面语言（`LocaleDefs.LOCALES` 成员）；默认中文，真实启动首帧由 `SettingsStore` 按系统语言确定。
var language: StringName = LocaleDefs.FALLBACK
var auto_pause: bool = true
## 隐藏项「作弊模式」：设置「体验」页右下角小星星揭示后可切换；开启后对局中 1 / 2 生效。
## 非持久化（`Item.persistent = false`）：只在本次运行内记住，不写入设置存档，每次启动默认关。
var cheat_mode: bool = false


## 全部恢复默认值（以 `SettingsDefs` 的 default_value 为准）。
func reset_defaults() -> void:
	for it: SettingsDefs.Item in SettingsDefs.items():
		set_value(it.key, it.default_value)


## 按 key 读取当前值（开关为 1.0 / 0.0）。
func get_value(key: StringName) -> float:
	match key:
		SettingsDefs.KEY_MASTER:
			return master
		SettingsDefs.KEY_MUSIC:
			return music
		SettingsDefs.KEY_SFX:
			return sfx
		SettingsDefs.KEY_MUTED:
			return 1.0 if muted else 0.0
		SettingsDefs.KEY_FULLSCREEN:
			return 1.0 if fullscreen else 0.0
		SettingsDefs.KEY_CRT_ENABLED:
			return 1.0 if crt_enabled else 0.0
		SettingsDefs.KEY_CRT_INTENSITY:
			return crt_intensity
		SettingsDefs.KEY_SHAKE:
			return shake
		SettingsDefs.KEY_FLASH:
			return flash
		SettingsDefs.KEY_LANGUAGE:
			return float(LocaleDefs.index_of(language))
		SettingsDefs.KEY_AUTO_PAUSE:
			return 1.0 if auto_pause else 0.0
		SettingsDefs.KEY_CHEAT_MODE:
			return 1.0 if cheat_mode else 0.0
	return 0.0


## 按 key 写入（未知 key 忽略）；自动夹范围、对齐步长、开关取 0/1。
func set_value(key: StringName, raw: float) -> void:
	var it: SettingsDefs.Item = SettingsDefs.item(key)
	if it == null:
		return
	var v: float = _sanitize(it, raw)
	match key:
		SettingsDefs.KEY_MASTER:
			master = v
		SettingsDefs.KEY_MUSIC:
			music = v
		SettingsDefs.KEY_SFX:
			sfx = v
		SettingsDefs.KEY_MUTED:
			muted = v >= 0.5
		SettingsDefs.KEY_FULLSCREEN:
			fullscreen = v >= 0.5
		SettingsDefs.KEY_CRT_ENABLED:
			crt_enabled = v >= 0.5
		SettingsDefs.KEY_CRT_INTENSITY:
			crt_intensity = v
		SettingsDefs.KEY_SHAKE:
			shake = v
		SettingsDefs.KEY_FLASH:
			flash = v
		SettingsDefs.KEY_LANGUAGE:
			language = LocaleDefs.locale_at(int(round(v)))
		SettingsDefs.KEY_AUTO_PAUSE:
			auto_pause = v >= 0.5
		SettingsDefs.KEY_CHEAT_MODE:
			cheat_mode = v >= 0.5


## 导出为 key → 数值（开关为 0/1），供持久化。
func to_dict() -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for it: SettingsDefs.Item in SettingsDefs.items():
		out[it.key] = get_value(it.key)
	return out


## 从字典恢复：缺省 key 保持默认；类型不符（开关非 bool/数值、滑条非数值）忽略；越界 / 非步长值夹齐。
func from_dict(data: Dictionary) -> void:
	reset_defaults()
	for it: SettingsDefs.Item in SettingsDefs.items():
		if not data.has(it.key):
			continue
		var raw: Variant = data[it.key]
		if it.kind == SettingsDefs.Kind.TOGGLE and raw is bool:
			set_value(it.key, 1.0 if bool(raw) else 0.0)
		elif raw is int or raw is float:
			set_value(it.key, float(raw))
		# 其余类型忽略，保持默认


static func _sanitize(it: SettingsDefs.Item, raw: float) -> float:
	var v: float = it.default_value if (is_nan(raw) or is_inf(raw)) else raw
	v = clampf(v, it.min_value, it.max_value)
	if it.kind == SettingsDefs.Kind.TOGGLE:
		return 1.0 if v >= 0.5 else 0.0
	if it.step > 0.0:
		v = it.min_value + roundf((v - it.min_value) / it.step) * it.step
		v = clampf(v, it.min_value, it.max_value)
	return v
