extends Control
## 暂停界面

signal resume_pressed
signal restart_pressed
signal menu_pressed

@onready var _resume: Button = $Card/Center/ResumeButton
@onready var _restart: Button = $Card/Center/RestartButton
@onready var _menu: Button = $Card/Center/MenuButton


func _ready() -> void:
	_resume.pressed.connect(_emit_sfx.bind(_on_resume))
	_restart.pressed.connect(_emit_sfx.bind(_on_restart))
	_menu.pressed.connect(_emit_sfx.bind(_on_menu))


func _emit_sfx(callback: Callable) -> void:
	AudioManager.play_sfx("click")
	callback.call()


func _on_resume() -> void:
	resume_pressed.emit()


func _on_restart() -> void:
	restart_pressed.emit()


func _on_menu() -> void:
	menu_pressed.emit()


func focus_resume() -> void:
	_resume.grab_focus()
