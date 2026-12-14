extends Control
## 开始菜单

signal play_pressed
signal quit_pressed

@onready var _play: Button = $Card/Center/PlayButton
@onready var _quit: Button = $Card/Center/QuitButton
@onready var _high: Label = $Card/Center/HighScore


func _ready() -> void:
	_play.pressed.connect(_on_play)
	_quit.pressed.connect(_on_quit)
	GameState.high_score_changed.connect(_on_high_score_changed)
	refresh_high_score()


func _on_play() -> void:
	AudioManager.play_sfx("click")
	play_pressed.emit()


func _on_quit() -> void:
	AudioManager.play_sfx("click")
	quit_pressed.emit()


func _on_high_score_changed(value: int) -> void:
	_high.text = "历史最高分   %d" % value


func refresh_high_score() -> void:
	_on_high_score_changed(GameState.high_score)


func focus_play() -> void:
	_play.grab_focus()
