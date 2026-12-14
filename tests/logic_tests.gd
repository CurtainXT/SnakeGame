extends RefCounted
## SnakeLogic 的无头测试套件（不涉及节点、渲染、输入）。

const SnakeLogic := preload("res://scripts/snake_logic.gd")
const Grid := preload("res://scripts/grid_defs.gd")

var passed := 0
var failed := 0


func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("  [PASS] ", label)
	else:
		failed += 1
		printerr("  [FAIL] ", label)


func eq(actual, expected, label: String) -> void:
	check(actual == expected, "%s (got %s, want %s)" % [label, str(actual), str(expected)])


func run() -> void:
	test_initial_state()
	test_forward_step()
	test_eat_grows_and_scores()
	test_wall_collision()
	test_self_collision()
	test_tail_cell_is_enterable()
	test_reversal_rejected()
	test_two_turns_in_one_tick()
	test_food_never_on_body()
	test_win_when_board_full()
	test_speed_formula()
	test_highscore_roundtrip()


func test_initial_state() -> void:
	print("[CASE] 初始状态")
	var s := SnakeLogic.new()
	s.setup(12345)
	eq(s.length(), 3, "初始长度 3")
	eq(s.head(), Grid.START_CELL, "蛇头在起始格")
	eq(s.direction, Vector2i.RIGHT, "初始朝向朝右")
	eq(s.score, 0, "初始分数 0")
	check(s.alive and not s.won, "初始 alive=true / won=false")
	check(not s.body.has(s.food), "初始食物不与蛇重叠")
	eq(s.body[1], Grid.START_CELL - Vector2i.RIGHT, "第二节在头后方")


func test_forward_step() -> void:
	print("[CASE] 前进一格，身体跟随")
	var s := SnakeLogic.new()
	s.setup(42)
	s.food = Vector2i(0, 0)   # 挪远，保证本步吃不到
	var before := s.head()
	var ev := s.step()
	check(ev["moved"] and not ev["ate"] and not ev["died"], "返回 moved 事件")
	eq(s.head(), before + Vector2i.RIGHT, "蛇头前进一步")
	eq(s.length(), 3, "未吃食物长度不变")
	var ev2 := s.step()
	check(ev2["moved"], "可以连续前进")
	eq(s.head(), before + Vector2i(2, 0), "连续两步位移正确")


func test_eat_grows_and_scores() -> void:
	print("[CASE] 吃食物：+10 分、长一节")
	var s := SnakeLogic.new()
	s.setup(7)
	s.food = s.head() + s.direction
	var ev := s.step()
	check(ev["ate"], "返回 ate 事件")
	eq(ev["ate_cell"], s.head(), "event 里带被吃格子")
	eq(s.score, 10, "分数 +10")
	eq(s.length(), 4, "身体长一节")
	check(s.foods_eaten == 1, "foods_eaten 计数 +1")
	check(not s.body.has(s.food) or s.food == Vector2i(-1, -1), "新食物不压在蛇身上")


func test_wall_collision() -> void:
	print("[CASE] 四面撞墙都结束游戏")
	var cases := [
		{"name": "左墙", "head": Vector2i(0, 5), "tail": Vector2i(1, 5), "dir": Vector2i.LEFT},
		{"name": "右墙", "head": Vector2i(Grid.COLS - 1, 5), "tail": Vector2i(Grid.COLS - 2, 5), "dir": Vector2i.RIGHT},
		{"name": "上墙", "head": Vector2i(5, 0), "tail": Vector2i(5, 1), "dir": Vector2i.UP},
		{"name": "下墙", "head": Vector2i(5, Grid.ROWS - 1), "tail": Vector2i(5, Grid.ROWS - 2), "dir": Vector2i.DOWN},
	]
	for c in cases:
		var s := SnakeLogic.new()
		s.setup(9)
		s.food = Vector2i(-1, -1)
		s.body_from([c["head"], c["tail"], c["tail"] + c["tail"] - c["head"]])
		s.direction = c["dir"]
		s.turn_queue.clear()
		var ev := s.step()
		check(ev["died"] and not s.alive, "%s 撞墙判定结束" % c["name"])


func test_self_collision() -> void:
	print("[CASE] 撞到自己结束游戏")
	var s := SnakeLogic.new()
	s.setup(3)
	# 头 (5,5) 向下撞到身体第 4 节 (5,6)
	s.body_from([Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(5, 6), Vector2i(5, 7)])
	s.direction = Vector2i.DOWN
	s.turn_queue.clear()
	s.food = Vector2i(-1, -1)
	var ev := s.step()
	check(ev["died"] and not s.alive, "撞到身体判定结束")


func test_tail_cell_is_enterable() -> void:
	print("[CASE] 尾巴当回合腾出，可以进入尾格")
	var s := SnakeLogic.new()
	s.setup(3)
	s.body_from([Vector2i(5, 5), Vector2i(6, 5), Vector2i(6, 6), Vector2i(5, 6)])
	s.direction = Vector2i.DOWN
	s.turn_queue.clear()
	s.grow_pending = 0
	s.food = Vector2i(-1, -1)
	var ev := s.step()
	check(not ev["died"] and s.alive, "进入尾格不算自撞")
	eq(s.head(), Vector2i(5, 6), "蛇头到达原尾格")
	eq(s.length(), 4, "长度不变")


func test_reversal_rejected() -> void:
	print("[CASE] 反向输入被丢弃")
	var s := SnakeLogic.new()
	s.setup(3)
	check(not s.request_turn(Vector2i.ZERO), "零向量被拒绝")
	check(not s.request_turn(Vector2i.LEFT), "向右时不能直接向左")
	check(not s.request_turn(Vector2i.RIGHT), "同向输入被忽略")
	check(s.request_turn(Vector2i.UP), "垂直转向被接受")
	check(s.turn_queue.size() == 1, "队列长度 1")


func test_two_turns_in_one_tick() -> void:
	print("[CASE] 一个 tick 内缓冲两次转向")
	var s := SnakeLogic.new()
	s.setup(3)
	check(s.request_turn(Vector2i.UP), "第一次转向 UP")
	check(s.request_turn(Vector2i.RIGHT), "第二次转向 RIGHT 入队")
	check(not s.request_turn(Vector2i.LEFT), "队满后拒绝第三个（且 LEFT 与 RIGHT 反向）")
	eq(s.turn_queue.size(), 2, "队列长度 2")
	s.step()
	eq(s.direction, Vector2i.UP, "第一步消费 UP")
	s.step()
	eq(s.direction, Vector2i.RIGHT, "第二步消费 RIGHT")


func test_food_never_on_body() -> void:
	print("[CASE] 食物只出现在空格子（200 次随机）")
	var bad := 0
	for seed in range(1, 201):
		var s := SnakeLogic.new()
		s.setup(seed)
		if s.body.has(s.food):
			bad += 1
		# 吃几口，让身体变长后再验证
		for k in range(6):
			s.food = s.head() + s.direction
			s.step()
			if s.body.has(s.food):
				bad += 1
	eq(bad, 0, "食物从未落在蛇身上")


func test_win_when_board_full() -> void:
	print("[CASE] 棋盘填满判定通关")
	var s := SnakeLogic.new()
	s.setup(11)
	# 除 (0,0) 与蛇头 (1,0) 之外全部占满 -> 383 节；向左吃 (0,0) 后正好满盘
	var cells: Array = [Vector2i(1, 0)]
	for y in range(Grid.ROWS):
		for x in range(Grid.COLS):
			var c := Vector2i(x, y)
			if c == Vector2i(1, 0) or c == Vector2i(0, 0):
				continue
			cells.append(c)
	s.body_from(cells)
	eq(s.length(), 383, "构造出 383 节蛇身")
	s.direction = Vector2i.LEFT
	s.turn_queue.clear()
	s.grow_pending = 0
	s.food = Vector2i(0, 0)
	s.alive = true
	s.won = false
	var ev := s.step()
	check(ev["ate"], "吃到最后一格")
	check(ev["won"] and s.won, "满盘判定通关")
	eq(s.length(), Grid.COLS * Grid.ROWS, "蛇身占满整张棋盘")


func test_speed_formula() -> void:
	print("[CASE] 速度公式：单调加速并触底")
	var s := SnakeLogic.new()
	s.setup(5)
	check(is_equal_approx(s.interval(), SnakeLogic.BASE_INTERVAL), "0 个食物时等于基础节拍")
	var prev := 100.0
	var monotonic := true
	for n in range(0, 61, 5):
		s.foods_eaten = n
		var v: float = s.interval()
		if v > prev + 0.0001:
			monotonic = false
		prev = v
	check(monotonic, "食物越多次节拍越短（单调不增）")
	s.foods_eaten = 10
	check(s.interval() < SnakeLogic.BASE_INTERVAL, "10 个食物后明显变快")
	s.foods_eaten = 500
	check(is_equal_approx(s.interval(), SnakeLogic.MIN_INTERVAL), "加速到下限后不再变快")
	s.score = 0
	eq(s.level(), 1, "0 分速度等级 1")
	s.score = 50
	eq(s.level(), 2, "50 分速度等级 2")
	s.score = 100
	eq(s.level(), 3, "100 分速度等级 3")


func test_highscore_roundtrip() -> void:
	print("[CASE] 最高分存盘/读盘往返")
	var path := "user://snake_test_save.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("record", "high_score", 1234)
	eq(cfg.save(path), OK, "写盘成功")
	var back := ConfigFile.new()
	eq(back.load(path), OK, "读盘成功")
	eq(back.get_value("record", "high_score", 0), 1234, "最高分往返一致")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
