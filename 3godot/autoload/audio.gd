extends Node
## 把音效放到 res://assets/audio/<名字>.ogg 或 .wav，然后 Audio.play(&"swing")。

var _cache: Dictionary = {}
var _music: AudioStreamPlayer
var _music_base_db := 0.0


func play(id: StringName, pitch := 1.0, volume_db := 0.0) -> void:
	var stream := _load_stream(id)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db + _gain_db(SettingsStore.effects)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _load_stream(id: StringName) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	for ext in ["ogg", "wav", "mp3"]:
		var path := "res://assets/audio/%s.%s" % [id, ext]
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			_cache[id] = stream
			return stream
	_cache[id] = null
	return null


func play_music(id: StringName, volume_db := 0.0) -> void:
	var stream := _load_stream(id)
	if stream == null:
		return
	if _music == null:
		_music = AudioStreamPlayer.new()
		add_child(_music)
		_music.finished.connect(_on_music_finished)
	_music_base_db = volume_db
	_music.stream = stream
	_music.volume_db = _music_base_db + _gain_db(SettingsStore.music)
	_music.play()


func stop_music() -> void:
	if _music != null:
		_music.stop()


func apply_volumes() -> void:
	if _music != null:
		_music.volume_db = _music_base_db + _gain_db(SettingsStore.music)


func _gain_db(value: float) -> float:
	return -80.0 if value <= 0.001 else linear_to_db(clampf(value, 0.0, 1.0))


func _on_music_finished() -> void:
	if _music != null and _music.stream != null:
		_music.play()
