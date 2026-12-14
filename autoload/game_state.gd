extends Node
## autoload: GameState —— 跨场景的分数/最高分/设置，负责持久化。
## 存档优先 user://，不可写时退到可执行文件同目录（便携模式），都失败则仅内存保存。

const SAVE_FILE := "snake_save.cfg"
const PROBE_FILE := ".snake_write_probe"

signal high_score_changed(high_score: int)
signal mute_changed(muted: bool)

var high_score := 0
var last_score := 0
var is_new_record := false
var muted := false

var _save_path := ""


func _ready() -> void:
	_save_path = _resolve_save_path()
	load_data()


## 结算：更新最高分并返回是否刷新了纪录
func submit_score(value: int) -> bool:
	last_score = value
	is_new_record = value > high_score
	if is_new_record:
		high_score = value
		save_data()
		high_score_changed.emit(high_score)
	return is_new_record


func load_data() -> void:
	if _save_path.is_empty():
		print_verbose("[GameState] 无可写目录，跳过读取")
		return
	_strip_bom()
	var cfg := ConfigFile.new()
	if cfg.load(_save_path) != OK:
		print_verbose("[GameState] 读不到存档（首次运行）: ", _save_path)
		return
	high_score = maxi(0, int(cfg.get_value("record", "high_score", 0)))
	muted = bool(cfg.get_value("settings", "muted", false))
	print("[GameState] 已载入最高分 = ", high_score)


## 存档若被人用记事本等工具编辑过可能带上 UTF-8 BOM；ConfigFile 会把 BOM 和第一个节名
## 粘成一个空名节，导致读不到 record 段，这里原地去掉 BOM。
func _strip_bom() -> void:
	var file := FileAccess.open(_save_path, FileAccess.READ)
	if file == null:
		return
	var head := file.get_buffer(3)
	var has_bom := head.size() == 3 and head[0] == 0xEF and head[1] == 0xBB and head[2] == 0xBF
	file.close()
	if not has_bom:
		return
	var raw := FileAccess.get_file_as_bytes(_save_path)
	var writer := FileAccess.open(_save_path, FileAccess.WRITE)
	if writer == null:
		return
	writer.store_buffer(raw.slice(3))
	writer.close()
	print("[GameState] 存档带 BOM，已自动修正: ", _save_path)


func save_data() -> void:
	if _save_path.is_empty():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("record", "high_score", high_score)
	cfg.set_value("settings", "muted", muted)
	var err := cfg.save(_save_path)
	if err != OK:
		printerr("[GameState] 存档写入失败 err=", err, " path=", _save_path)


func set_muted(value: bool) -> void:
	muted = value
	save_data()
	mute_changed.emit(muted)


func reset_record() -> void:
	high_score = 0
	save_data()
	high_score_changed.emit(high_score)


## 找一个真正可写的目录：user:// → 可执行文件目录 → 空（仅内存）
func _resolve_save_path() -> String:
	var candidates: Array[String] = ["user://"]
	var exe_dir := OS.get_executable_path().get_base_dir()
	if not exe_dir.is_empty():
		candidates.append(exe_dir)
	for base in candidates:
		if _is_writable(base):
			var path := base.path_join(SAVE_FILE)
			if base.begins_with("user://") or base == "user://":
				path = "user://" + SAVE_FILE
			print("[GameState] 存档路径: ", path)
			return path
	printerr("[GameState] 没有可写目录，最高分仅保存在内存中")
	return ""


func _is_writable(base: String) -> bool:
	var probe_path := base.path_join(PROBE_FILE) if not base.begins_with("user://") else "user://" + PROBE_FILE
	var file := FileAccess.open(probe_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string("ok")
	file.close()
	var dir := DirAccess.open(base)
	if dir != null:
		dir.remove(PROBE_FILE)
	return true
