extends Node2D
## 食物：呼吸缩放 + 高光 + 生成时的弹跳动画。

const Grid := preload("res://scripts/grid_defs.gd")

const BODY_COLOR := Color(0.945098, 0.294118, 0.294118)
const SHINE_COLOR := Color(1, 0.65, 0.62, 0.95)
const LEAF_COLOR := Color(0.352941, 0.74902, 0.384314)

var cell := Vector2i(-1, -1)
var _time := 0.0
var _spawn_scale := 1.0


func set_cell(value: Vector2i) -> void:
	if value != cell:
		cell = value
		_spawn_scale = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_spawn_scale = minf(1.0, _spawn_scale + delta * 5.0)
	queue_redraw()


func _draw() -> void:
	if cell.x < 0:
		return
	var center := Grid.cell_center(cell)
	var pulse := 1.0 + sin(_time * 5.0) * 0.06
	var radius := 14.0 * pulse * (0.6 + 0.4 * _spawn_scale)

	# 阴影
	draw_circle(center + Vector2(0, 3), radius + 2.0, Color(0, 0, 0, 0.28))
	# 果身
	draw_circle(center, radius, BODY_COLOR)
	# 高光
	draw_circle(center + Vector2(-radius * 0.32, -radius * 0.34), radius * 0.3, SHINE_COLOR)
	# 叶子
	var leaf := center + Vector2(radius * 0.25, -radius - 3.0)
	draw_line(center + Vector2(0, -radius + 1), leaf, LEAF_COLOR, 3.0)
	draw_circle(leaf, 3.2, LEAF_COLOR)
