extends Node
## `Audio` autoload：音效池 + BGM 淡入淡出（对应原型 `core.js` 的 `Sound`）。
## 只消费 `Game` 转来的音效名与情绪键；数据来自 `AudioDefs`。

## 静音开关（HUD 显示 M 音效 / M 已静音）；由 `apply_settings` 从 `GameSettings.muted` 同步。
var enabled: bool = true
## 设置分级增益（0–1）：总音量 / 音乐 / 音效；默认 1.0 保持原有听感。
var _master: float = 1.0
var _music: float = 1.0
var _sfx: float = 1.0
## 暂停压低 BGM 的独立乘数（1.0 = 正常，暂停时由 `Game` 设为 `FlowDefs.PAUSE_BGM_DUCK`）。
var _duck: float = 1.0
var _defs: Dictionary[StringName, AudioDefs.SfxDef] = {}
var _players: Dictionary = {}
var _cursors: Dictionary = {}
## 每个音效组的全部变体流（与 `SfxDef.files` 一一对应）与累计播放次数（用于循环选变体）。
var _group_streams: Dictionary = {}
var _plays: Dictionary = {}
## BGM 播放器按「曲目」建立（不是按情绪）；情绪到曲目由 `AudioDefs.BGM_TRACKS` 映射。
var _bgm_players: Dictionary = {}
var _player: AudioStreamPlayer = null
var _out_player: AudioStreamPlayer = null
var _mood: StringName = &""
var _track: String = ""
var _fade_in: float = 0.0
var _fade_out: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## 无头运行时没有音频混音，跳过播放器创建（状态字段照常更新）。
var _silent_host: bool = false
## 已执行关闭清理（避免关闭流程与 `_exit_tree` 重复处理）。
var _shutdown: bool = false


func _ready() -> void:
	_rng.randomize()
	_defs = AudioDefs.sfx_defs()
	_silent_host = DisplayServer.get_name() == "headless"
	if _silent_host:
		return
	for key: StringName in _defs:
		var d: AudioDefs.SfxDef = _defs[key]
		# 变体流按文件清单顺序预载；播放时按播放序号循环选取（池大小与变体数解耦）。
		var streams: Array = []
		for file_name: String in d.files:
			streams.append(load(AudioDefs.SFX_DIR + file_name + ".wav") as AudioStream)
		_group_streams[key] = streams
		var list: Array = []
		for i: int in range(d.pool):
			var p := AudioStreamPlayer.new()
			p.name = "%s_%d" % [String(key), i]
			p.volume_db = -80.0
			add_child(p)
			list.append(p)
		_players[key] = list
		_cursors[key] = 0
		_plays[key] = 0
	var seen_tracks: Dictionary = {}
	for mood_key: StringName in AudioDefs.BGM_TRACKS:
		var track_name: String = String(AudioDefs.BGM_TRACKS[mood_key])
		if seen_tracks.has(track_name):
			continue
		seen_tracks[track_name] = true
		var p := AudioStreamPlayer.new()
		p.name = "Bgm_" + track_name
		var path: String = AudioDefs.BGM_DIR + track_name + ".wav"
		var stream: AudioStreamWAV = load(path) as AudioStreamWAV
		if stream != null:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(round(stream.get_length() * float(stream.mix_rate)))
		p.stream = stream
		p.volume_db = -80.0
		add_child(p)
		_bgm_players[track_name] = p
		p.finished.connect(_on_bgm_finished.bind(track_name))


func _exit_tree() -> void:
	_shutdown = true
	_release_players()


## 优雅关闭：停掉所有播放器，等混音线程完成一次混音周期把播放实例归还，再由调用方退出。
func shutdown() -> void:
	if _shutdown:
		return
	_shutdown = true
	_release_players()
	if _silent_host:
		return
	for i: int in range(3):
		await get_tree().process_frame


func _release_players() -> void:
	_player = null
	_out_player = null
	_mood = &""
	_track = ""
	if _silent_host:
		return
	for key: Variant in _players:
		var list: Array = _players[key] as Array
		for item: Variant in list:
			var p: AudioStreamPlayer = item as AudioStreamPlayer
			if p != null:
				p.stop()
				p.stream = null
	for key: Variant in _bgm_players:
		var bp: AudioStreamPlayer = _bgm_players[key] as AudioStreamPlayer
		if bp != null:
			bp.stop()
			bp.stream = null
	_players.clear()
	_group_streams.clear()
	_plays.clear()
	_bgm_players.clear()


func _process(delta: float) -> void:
	if _out_player != null:
		_fade_out = maxf(0.0, _fade_out - AudioDefs.BGM_FADE_OUT_RATE * delta)
		_out_player.volume_db = _vol_db(_bgm_gain(_fade_out))
		if _fade_out <= 0.0:
			_out_player.stop()
			_out_player = null
	if _player != null:
		if _fade_in < 1.0:
			_fade_in = minf(1.0, _fade_in + AudioDefs.BGM_FADE_IN_RATE * delta)
		_player.volume_db = _vol_db(_bgm_gain(_fade_in))


## 播放一个音效组（`name` 见 `AudioDefs.sfx_defs`）；`vol_mul` 为额外音量倍率，`pitch_mul` 为音高倍率。
func play(sfx_name: StringName, vol_mul: float = 1.0, pitch_mul: float = 1.0) -> void:
	if _silent_host or _shutdown or not enabled:
		return
	var d: AudioDefs.SfxDef = _defs.get(sfx_name)
	if d == null:
		return
	var list_v: Variant = _players.get(sfx_name)
	if list_v == null:
		return
	var list: Array = list_v as Array
	if list.is_empty():
		return
	var streams: Array = _group_streams.get(sfx_name, []) as Array
	if streams.is_empty():
		return
	var play_index: int = int(_plays.get(sfx_name, 0))
	_plays[sfx_name] = play_index + 1
	var stream: AudioStream = streams[AudioDefs.variant_index(d, play_index)] as AudioStream
	if stream == null:
		return
	var cur: int = (int(_cursors.get(sfx_name, 0)) + 1) % list.size()
	_cursors[sfx_name] = cur
	var p: AudioStreamPlayer = list[cur] as AudioStreamPlayer
	if p == null:
		return
	p.stop()
	p.stream = stream
	p.volume_db = _vol_db(clampf(d.volume * AudioDefs.SFX_VOLUME * vol_mul * _master * _sfx, 0.0, 1.0))
	p.pitch_scale = clampf(_rng.randf_range(d.rate_min, d.rate_max) * pitch_mul, 0.25, 4.0)
	p.play(0.0)


## 切换 BGM 场景：`menu / battle / rage / ending / none`。旧曲淡出、新曲淡入。
## 情绪只决定映射到哪首曲目；若新旧情绪映射同一曲目则不重播。
func set_mood(mood: StringName) -> void:
	if _shutdown or mood == _mood:
		return
	_mood = mood
	var next_track: String = ""
	if mood != &"" and mood != &"none":
		next_track = String(AudioDefs.BGM_TRACKS.get(mood, ""))
	if next_track == _track:
		return
	_track = next_track
	if next_track.is_empty():
		if _player != null:
			_player.stop()
			_player.volume_db = -80.0
		if _out_player != null:
			_out_player.stop()
			_out_player.volume_db = -80.0
		_out_player = null
		_player = null
		_fade_in = 0.0
		_fade_out = 0.0
		return
	var next: AudioStreamPlayer = _bgm_players.get(next_track) as AudioStreamPlayer
	if _out_player != null:
		_out_player.stop()
		_out_player = null
		_fade_out = 0.0
	if _player != null:
		if _player.playing:
			_out_player = _player
			_fade_out = _fade_in
		else:
			_player.stop()
		_player = null
	if next == null:
		return
	next.stop()
	next.volume_db = -80.0
	_fade_in = 0.0
	next.play(0.0)
	_player = next


## 当前 BGM 场景（调试/测试用）。
func current_mood() -> StringName:
	return _mood


## 当前 BGM 曲目名（`AudioDefs.BGM_TRACKS` 的值；无 BGM 时为空串；调试/测试用）。
func current_track() -> String:
	return _track


func set_enabled(on: bool) -> void:
	enabled = on
	_apply_enabled_volume()


func _apply_enabled_volume() -> void:
	if _player != null:
		_player.volume_db = _vol_db(_bgm_gain(_fade_in))
	if _out_player != null:
		_out_player.volume_db = _vol_db(_bgm_gain(_fade_out))


## 应用设置对象：分级音量、静音与当前播放音量即时生效。
func apply_settings(settings: GameSettings) -> void:
	if settings == null:
		return
	_master = clampf(settings.master / 100.0, 0.0, 1.0)
	_music = clampf(settings.music / 100.0, 0.0, 1.0)
	_sfx = clampf(settings.sfx / 100.0, 0.0, 1.0)
	enabled = not settings.muted
	_apply_enabled_volume()


## 暂停时压低 BGM（不写入设置）；`k=1.0` 恢复正常。
func set_duck(k: float) -> void:
	var next: float = clampf(k, 0.0, 1.0)
	if is_equal_approx(next, _duck):
		return
	_duck = next
	_apply_enabled_volume()


func current_duck() -> float:
	return _duck


func _bgm_gain(fade: float) -> float:
	if not enabled:
		return 0.0
	return AudioDefs.BGM_VOLUME * fade * _master * _music * _duck


func _on_bgm_finished(track_key: String) -> void:
	# 兜底循环：若流未按预期循环，播完自动从头重播。
	var p: AudioStreamPlayer = _bgm_players.get(track_key) as AudioStreamPlayer
	if p != null and p == _player and _track == track_key and enabled:
		p.play(0.0)


func _vol_db(linear: float) -> float:
	if linear <= 0.0001:
		return -80.0
	return linear_to_db(linear)
