extends SceneTree
## 无头测试入口：
##   Godot_v4.8-stable_win64_console.exe --headless --path "<项目>" -s res://tests/run_tests.gd
## 退出码：0 = 全绿，1 = 有失败。

const Suite := preload("res://tests/logic_tests.gd")


func _initialize() -> void:
	print("========== 贪吃蛇逻辑测试 ==========")
	var suite := Suite.new()
	suite.run()
	print("========== 通过 %d / 失败 %d ==========" % [suite.passed, suite.failed])
	if suite.failed > 0:
		printerr("TESTS FAILED")
		quit(1)
	else:
		print("ALL TESTS PASSED")
		quit(0)
