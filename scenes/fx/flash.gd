extends ColorRect
## 全屏闪色层：死亡时闪红、通关时闪绿。

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color(1, 1, 1, 0.0)


func play(duration := 0.5, strength := 0.55, tint := Color(0.92, 0.18, 0.24)) -> void:
	color = Color(tint.r, tint.g, tint.b, strength)
	var tween := create_tween()
	tween.tween_property(self, "color:a", 0.0, duration)
