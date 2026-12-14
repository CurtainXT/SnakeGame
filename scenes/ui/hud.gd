extends Control
## 游戏内 HUD：分数 / 最高分 / 速度等级

@onready var _score: Label = $Score
@onready var _high: Label = $High
@onready var _speed: Label = $Speed
@onready var _mute: Label = $Mute


func _ready() -> void:
	GameState.high_score_changed.connect(_on_high_score_changed)
	refresh_high_score()
	set_muted(GameState.muted)


func reset() -> void:
	_score.text = "分数   0"
	_speed.text = "速度   x1"
	refresh_high_score()


func set_score(value: int, level: int) -> void:
	_score.text = "分数   %d" % value
	_speed.text = "速度   x%d" % level
	_pop()


func refresh_high_score() -> void:
	_high.text = "最高分   %d" % GameState.high_score


func _on_high_score_changed(value: int) -> void:
	_high.text = "最高分   %d" % value


func set_muted(muted: bool) -> void:
	_mute.visible = muted


func _pop() -> void:
	_score.modulate = Color(1.7, 1.7, 1.7, 1.0)
	var tween := create_tween()
	tween.tween_property(_score, "modulate", Color.WHITE, 0.28)
