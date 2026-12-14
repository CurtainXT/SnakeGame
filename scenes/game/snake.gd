extends Node2D
## 蛇的渲染层：只负责把逻辑层给的 body 数组画出来（圆角分段 + 渐变 + 头部眼睛）。

const Grid := preload("res://scripts/grid_defs.gd")

const HEAD_COLOR := Color(0.360784, 0.964706, 0.596078)
const TAIL_COLOR := Color(0.129412, 0.560784, 0.352941)
const EYE_COLOR := Color(0.0431373, 0.0705882, 0.0941176)

var body: Array[Vector2i] = []
var direction := Vector2i.RIGHT
var flash := 0.0            # 吃到食物时 0→1 的白闪，由 game.gd 设置

var _seg_style := StyleBoxFlat.new()


func _ready() -> void:
	_seg_style.anti_aliasing = true
	_seg_style.corner_radius_top_left = 11
	_seg_style.corner_radius_top_right = 11
	_seg_style.corner_radius_bottom_left = 11
	_seg_style.corner_radius_bottom_right = 11
	set_process(false)


func sync(new_body: Array, dir: Vector2i) -> void:
	body.clear()
	for cell in new_body:
		body.append(cell)
	direction = dir
	queue_redraw()


func set_flash(value: float) -> void:
	flash = clampf(value, 0.0, 1.0)
	set_process(flash > 0.0)
	queue_redraw()


func _process(delta: float) -> void:
	if flash <= 0.0:
		set_process(false)
		return
	flash = maxf(0.0, flash - delta * 4.5)
	queue_redraw()


func _draw() -> void:
	var count := body.size()
	if count == 0:
		return

	# 从尾往头画，蛇头压在最上层
	for i in range(count - 1, -1, -1):
		var t := float(i) / float(maxi(1, count - 1))
		var color: Color = HEAD_COLOR.lerp(TAIL_COLOR, t)
		if flash > 0.0:
			color = color.lerp(Color(1, 1, 1), flash * 0.75)
		var inset := 2.5 if i == 0 else 3.5
		_seg_style.bg_color = color
		draw_style_box(_seg_style, Grid.cell_rect(body[i]).grow(-inset))

	_draw_head_details()


func _draw_head_details() -> void:
	var center := Grid.cell_center(body[0])
	var forward := Vector2(direction)
	var side := Vector2(-forward.y, forward.x)
	for sign_value in [-1.0, 1.0]:
		# 显式标类型：sign_value 来自无类型数组，推断不出 Vector2
		var eye: Vector2 = center + forward * 5.0 + side * (6.0 * float(sign_value))
		draw_circle(eye, 3.8, EYE_COLOR)
		draw_circle(eye + forward * 0.8, 1.5, Color(1, 1, 1, 0.85))
