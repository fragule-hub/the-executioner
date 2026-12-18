class_name SettingsStore
extends RefCounted
## 设置持久化（`ConfigFile` → `user://settings.cfg`）：读写 `[settings]` 段，key 与 `SettingsDefs` 一致。
## 文件缺失 / 损坏 / 越界都安全回默认；不抛异常，无头环境同样可调。

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "settings"


## 读取设置：文件缺失或解析失败 → 默认值；条目缺失取默认、越界夹齐、类型不符忽略。
## 非持久化项（`Item.persistent == false`，如作弊模式）不读存档，恒回默认值（只在本次运行内记住）。
## 语言：存档里没有该键（首次启动 / 旧存档）时按系统语言定一次并**当即写回**，之后只认存档。
static func load_settings(path: String = DEFAULT_PATH, system_locale: String = "") -> GameSettings:
	var settings := GameSettings.new()
	settings.reset_defaults()
	if path.is_empty():
		return settings
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		_apply_first_launch_locale(settings, path, system_locale)
		return settings
	var data: Dictionary = {}
	for it: SettingsDefs.Item in SettingsDefs.items():
		if not it.persistent:
			continue
		var raw: Variant = cf.get_value(SECTION, String(it.key), it.default_value)
		data[it.key] = raw
	settings.from_dict(data)
	if not cf.has_section_key(SECTION, String(SettingsDefs.KEY_LANGUAGE)):
		_apply_first_launch_locale(settings, path, system_locale)
	return settings


## 首次启动定语言：`system_locale` 为空时读本机 `OS.get_locale()`，定完立即落盘（只为以后跟随存档）。
static func _apply_first_launch_locale(settings: GameSettings, path: String, system_locale: String) -> void:
	var code: String = system_locale if system_locale != "" else OS.get_locale()
	settings.language = LocaleDefs.pick_locale(code)
	save_settings(settings, path)


## 写入设置；返回值 `ConfigFile.save` 的结果（`OK` 为成功）。
## 非持久化项不写入（旧存档残留的同名键也会随整文件重写被清掉）。
static func save_settings(settings: GameSettings, path: String = DEFAULT_PATH) -> int:
	if path.is_empty():
		return OK
	var cf := ConfigFile.new()
	for it: SettingsDefs.Item in SettingsDefs.items():
		if not it.persistent:
			continue
		cf.set_value(SECTION, String(it.key), settings.get_value(it.key))
	return cf.save(path)
