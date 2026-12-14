extends Node2D
## 回合驱动 + 表现层调度。
## 规则全在 scripts/snake_logic.gd（纯数据），这里只做：节拍、同步视图、音效/粒子/震屏事件。

const SnakeLogic := preload("res://scripts/snake_logic.gd")
const Grid := preload("res://scripts/grid_defs.gd")
const EatBurstScene := preload("res://scenes/fx/eat_burst.tscn")

signal score_changed(score: int, level: int)
signal food_eaten(cell: Vector2i, score: int)
signal died(final_score: int)
signal won(final_score: int)

# Snake/Food 挂了脚本，故意不加类型注解（静态类型会看不到脚本里的 sync/set_cell）
@onready var _snake = $Snake
@onready var _food = $Food
@onready var _camera: Camera2D = $Camera2D
@onready var _fx_layer: Node2D = $FxLayer

var logic := SnakeLogic.new()
var is_running := false

var _accumulator := 0.0


func _ready() -> void:
	_camera.position = Grid.VIEWPORT_SIZE * 0.5
	_camera.offset = Vector2.ZERO
	set_process(false)


## 开一局。seed_value 传 0 表示随机种子；测试时可传固定值复现。
func start_round(seed_value: int = 0) -> void:
	logic.setup(seed_value)
	_accumulator = 0.0
	is_running = true
	_camera.offset = Vector2.ZERO
	_sync_views()
	score_changed.emit(logic.score, logic.level())
	set_process(true)


func stop_round() -> void:
	is_running = false
	set_process(false)


## 暂停后继续：不重置蛇和分数，只把节拍重新跑起来
func resume_round() -> void:
	if logic.alive and not logic.won:
		is_running = true
		_accumulator = 0.0
		set_process(true)


## 输入层调用：交给逻辑层过滤反向/重复输入
func request_direction(dir: Vector2i) -> void:
	if is_running:
		logic.request_turn(dir)


func _process(delta: float) -> void:
	if not is_running:
		return
	_accumulator += delta
	# 一帧内可能需要走多步（低帧率或后期高速时）
	var guard := 0
	while is_running and _accumulator >= logic.interval() and guard < 8:
		_accumulator -= logic.interval()
		guard += 1
		_tick()


func _tick() -> void:
	var events := logic.step()

	if events["ate"]:
		var cell: Vector2i = events["ate_cell"]
		_spawn_burst(cell)
		_snake.set_flash(1.0)
		food_eaten.emit(cell, logic.score)
		score_changed.emit(logic.score, logic.level())

	if events["died"]:
		_sync_views()
		is_running = false
		set_process(false)
		_shake(16.0, 0.5)
		died.emit(logic.score)
		return

	if events["won"]:
		_sync_views()
		is_running = false
		set_process(false)
		won.emit(logic.score)
		return

	_sync_views()


func _sync_views() -> void:
	_snake.sync(logic.body, logic.direction)
	_food.set_cell(logic.food)


func _spawn_burst(cell: Vector2i) -> void:
	var burst := EatBurstScene.instantiate()
	burst.position = Grid.cell_center(cell)
	_fx_layer.add_child(burst)
	burst.emitting = true
	# CPUParticles2D 在 one_shot 播放完后自动 stop；用定时器回收更稳
	await get_tree().create_timer(1.2).timeout
	if is_instance_valid(burst):
		burst.queue_free()


func _shake(strength: float, duration: float) -> void:
	var steps := 7
	var tween := create_tween()
	for i in range(steps):
		var offset := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) \
			* strength * (1.0 - float(i) / float(steps))
		tween.tween_property(_camera, "offset", offset, duration / float(steps + 1))
	tween.tween_property(_camera, "offset", Vector2.ZERO, duration / float(steps + 1))
