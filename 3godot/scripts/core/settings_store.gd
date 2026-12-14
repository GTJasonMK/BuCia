class_name SettingsStore
extends Object
## 标题和暂停共用的全局设置。不跟某一个存档走。

const PATH := "user://settings.cfg"

static var master := 0.8
static var music := 0.72
static var effects := 0.82
static var fullscreen := false
static var shake := true
static var subtitles := true
static var language := "简体中文"
static var _loaded := false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		master = clampf(float(cfg.get_value("audio", "master", master)), 0.0, 1.0)
		music = clampf(float(cfg.get_value("audio", "music", music)), 0.0, 1.0)
		effects = clampf(float(cfg.get_value("audio", "effects", effects)), 0.0, 1.0)
		fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))
		shake = bool(cfg.get_value("display", "shake", shake))
		subtitles = bool(cfg.get_value("subtitle", "enabled", subtitles))
		language = str(cfg.get_value("language", "current", language))
	apply(false)


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "effects", effects)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "shake", shake)
	cfg.set_value("subtitle", "enabled", subtitles)
	cfg.set_value("language", "current", language)
	cfg.save(PATH)


static func apply(force_window := false) -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		var volume := -80.0 if master <= 0.001 else linear_to_db(clampf(master, 0.0, 1.0))
		AudioServer.set_bus_volume_db(bus, volume)
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen:
		if not is_full:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif force_window and is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


static func volume_label(value: float) -> String:
	return "%d" % int(round(clampf(value, 0.0, 1.0) * 100.0))


static func step_volume(value: float, direction: int) -> float:
	return clampf(snappedf(value + float(direction) * 0.1, 0.1), 0.0, 1.0)
