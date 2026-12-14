extends Node
## autoload: AudioManager —— 背景音乐 + 音效池，统一音量与静音开关。
## 音频文件由 tools/generate_audio.py 生成（程序合成，无第三方素材）。

const SFX_PATHS := {
	"eat": "res://assets/audio/eat.wav",
	"die": "res://assets/audio/die.wav",
	"click": "res://assets/audio/click.wav",
	"start": "res://assets/audio/start.wav",
}
const BGM_PATH := "res://assets/audio/bgm.wav"

const MUSIC_DB := -13.0
const MUSIC_DUCK_DB := -26.0
const SFX_DB := -6.0
const SFX_POOL := 4

var _music: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_streams := {}
var _sfx_cursor := 0
var _muted := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_music.volume_db = MUSIC_DB
	add_child(_music)

	for i in range(SFX_POOL):
		var p := AudioStreamPlayer.new()
		p.name = "Sfx%d" % i
		p.volume_db = SFX_DB
		add_child(p)
		_sfx_pool.append(p)

	_load_streams()
	if GameState != null:
		_muted = GameState.muted
		GameState.mute_changed.connect(_on_mute_changed)
	_apply_mute()


func _load_streams() -> void:
	for key in SFX_PATHS:
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path)
	if ResourceLoader.exists(BGM_PATH):
		var bgm := load(BGM_PATH)
		if bgm is AudioStreamWAV:
			# 循环播放：整段循环，退出时淡出
			bgm.loop_mode = AudioStreamWAV.LOOP_FORWARD
			bgm.loop_begin = 0
			bgm.loop_end = int(bgm.get_length() * bgm.mix_rate)
		_music.stream = bgm


func play_sfx(key: String) -> void:
	if _muted or not _sfx_streams.has(key):
		return
	var p := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	p.stream = _sfx_streams[key]
	p.play()


func play_bgm() -> void:
	if _music.stream == null:
		return
	_music.volume_db = MUSIC_DB
	if not _music.playing:
		_music.play()


func stop_bgm(fade := 0.35) -> void:
	if _music == null or not _music.playing:
		return
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", -60.0, fade)
	tw.tween_callback(_music.stop)


func duck_bgm(ducked: bool) -> void:
	if _music != null:
		_music.volume_db = MUSIC_DUCK_DB if ducked else MUSIC_DB


func toggle_mute() -> void:
	if GameState != null:
		GameState.set_muted(not _muted)
	else:
		_muted = not _muted
		_apply_mute()


func is_muted() -> bool:
	return _muted


func _on_mute_changed(value: bool) -> void:
	_muted = value
	_apply_mute()


func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, _muted)
