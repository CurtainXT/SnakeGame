extends Control
## 结束界面（失败 / 通关共用）

signal restart_pressed
signal menu_pressed

@onready var _title: Label = $Card/Center/Title
@onready var _score: Label = $Card/Center/Score
@onready var _high: Label = $Card/Center/High
@onready var _record: Label = $Card/Center/Record
@onready var _restart: Button = $Card/Center/RestartButton
@onready var _menu: Button = $Card/Center/MenuButton


func _ready() -> void:
	_restart.pressed.connect(_on_restart)
	_menu.pressed.connect(_on_menu)


## victory=true 表示吃满全屏通关
func show_result(score: int, high: int, is_record: bool, victory := false) -> void:
	_title.text = "完美通关！" if victory else "游戏结束"
	_score.text = "本局得分   %d" % score
	_high.text = "历史最高   %d" % high
	_record.visible = is_record
	visible = true
	_restart.grab_focus()


func _on_restart() -> void:
	AudioManager.play_sfx("click")
	restart_pressed.emit()


func _on_menu() -> void:
	AudioManager.play_sfx("click")
	menu_pressed.emit()
