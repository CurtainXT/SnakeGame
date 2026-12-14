extends RefCounted
## 贪吃蛇核心规则 —— 纯数据逻辑，不依赖任何节点/场景/输入，
## 因此可以在 --headless 下被 tests/logic_tests.gd 完整覆盖。
##
## 约定：
##   body[0] 是蛇头，body[-1] 是尾巴。
##   当回合要生长时尾巴不腾出，因此自撞判定范围不同（见 step()）。

const Grid := preload("res://scripts/grid_defs.gd")

const BASE_INTERVAL := 0.20      # 初始每步 200ms
const SPEEDUP := 0.94            # 每吃一个食物，节拍缩短 6%
const MIN_INTERVAL := 0.075      # 最快 75ms
const SCORE_PER_FOOD := 10
const START_LENGTH := 3
const MAX_QUEUED_TURNS := 2      # 一个 tick 内最多缓存两次转向

var body: Array[Vector2i] = []
var direction := Vector2i.RIGHT
var turn_queue: Array[Vector2i] = []
var grow_pending := 0
var food := Vector2i.ZERO
var score := 0
var foods_eaten := 0
var alive := true
var won := false
var last_ate_cell := Vector2i(-1, -1)
var rng := RandomNumberGenerator.new()


func setup(seed_value: int = 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.seed = int(Time.get_ticks_usec())
	direction = Vector2i.RIGHT
	turn_queue.clear()
	body.clear()
	var start: Vector2i = Grid.START_CELL
	for i in range(START_LENGTH):
		body.append(start - direction * i)
	grow_pending = 0
	score = 0
	foods_eaten = 0
	alive = true
	won = false
	last_ate_cell = Vector2i(-1, -1)
	spawn_food()


## 测试辅助：直接构造蛇身
func body_from(cells: Array) -> void:
	body.clear()
	for c in cells:
		body.append(c)


func head() -> Vector2i:
	return body[0] if not body.is_empty() else Vector2i.ZERO


func length() -> int:
	return body.size()


## 当前每步耗时（秒）。分数越高越快，触底后不再加快。
func interval() -> float:
	return clampf(BASE_INTERVAL * pow(SPEEDUP, float(foods_eaten)), MIN_INTERVAL, BASE_INTERVAL)


## 速度等级，仅用于 HUD 展示
func level() -> int:
	return 1 + int(score / 50)


## 申请转向：过滤静止/反向/同向输入，队列最多 MAX_QUEUED_TURNS 个。
func request_turn(dir: Vector2i) -> bool:
	if dir == Vector2i.ZERO or not alive or won:
		return false
	var last: Vector2i = turn_queue[turn_queue.size() - 1] if not turn_queue.is_empty() else direction
	if dir == last or dir == -last:
		return false
	if turn_queue.size() >= MAX_QUEUED_TURNS:
		return false
	turn_queue.append(dir)
	return true


## 前进一步。返回事件字典，供表现层（音效/粒子/UI）消费。
func step() -> Dictionary:
	var events := {
		"moved": false,
		"ate": false,
		"died": false,
		"won": false,
		"ate_cell": last_ate_cell,
	}
	if not alive or won or body.is_empty():
		return events

	if not turn_queue.is_empty():
		var next_dir: Vector2i = turn_queue.pop_front()
		direction = next_dir

	var new_head: Vector2i = body[0] + direction

	# 1) 撞墙
	if not Grid.in_bounds(new_head):
		alive = false
		events["died"] = true
		return events

	# 2) 撞自己：尾巴在本回合是否腾出取决于是否要生长
	var growing_now := grow_pending > 0
	var check_count := body.size() if growing_now else body.size() - 1
	for i in range(check_count):
		if body[i] == new_head:
			alive = false
			events["died"] = true
			return events

	# 3) 移动
	body.push_front(new_head)
	events["moved"] = true

	if new_head == food:
		score += SCORE_PER_FOOD
		foods_eaten += 1
		grow_pending += 1
		last_ate_cell = food
		events["ate"] = true
		events["ate_cell"] = food

	if grow_pending > 0:
		grow_pending -= 1
	else:
		body.pop_back()

	# 4) 吃完后补食物；棋盘被填满即通关
	if events["ate"] and not spawn_food():
		won = true
		events["won"] = true

	return events


## 在所有空格子中随机放一个食物。返回 false 表示已无处可放（满盘）。
func spawn_food() -> bool:
	var occupied := {}
	for c in body:
		occupied[c] = true
	var free_cells: Array[Vector2i] = []
	for y in range(Grid.ROWS):
		for x in range(Grid.COLS):
			var c := Vector2i(x, y)
			if not occupied.has(c):
				free_cells.append(c)
	if free_cells.is_empty():
		return false
	food = free_cells[rng.randi_range(0, free_cells.size() - 1)]
	return true
