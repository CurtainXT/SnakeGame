extends Node2D
## 棋盘背景：格子底纹 + 边框，全部用 _draw 画，不依赖任何贴图。

const Grid := preload("res://scripts/grid_defs.gd")

const CELL_A := Color(0.0745098, 0.0941176, 0.12549)
const CELL_B := Color(0.0901961, 0.113725, 0.14902)
const FRAME_COLOR := Color(0.0980392, 0.121569, 0.156863)
const BORDER_COLOR := Color(0.243137, 0.847059, 0.545098, 0.55)


func _draw() -> void:
	# 外框（比棋盘大一圈，形成凹槽感）
	var frame := Rect2(Grid.BOARD_ORIGIN - Vector2(10, 10), Grid.BOARD_SIZE + Vector2(20, 20))
	draw_rect(frame, FRAME_COLOR, true)

	# 棋盘格底纹
	for y in range(Grid.ROWS):
		for x in range(Grid.COLS):
			var color := CELL_A if (x + y) % 2 == 0 else CELL_B
			draw_rect(Grid.cell_rect(Vector2i(x, y)), color, true)

	# 发光细边
	draw_rect(Rect2(Grid.BOARD_ORIGIN, Grid.BOARD_SIZE), BORDER_COLOR, false, 2.0)

	# 四角装饰
	var accent := Color(0.243137, 0.847059, 0.545098, 0.9)
	var o := Grid.BOARD_ORIGIN
	var w := Grid.BOARD_SIZE.x
	var h := Grid.BOARD_SIZE.y
	for corner in [
		Vector2(o.x, o.y), Vector2(o.x + w, o.y),
		Vector2(o.x, o.y + h), Vector2(o.x + w, o.y + h),
	]:
		draw_rect(Rect2(corner - Vector2(4, 4), Vector2(8, 8)), accent, true)
