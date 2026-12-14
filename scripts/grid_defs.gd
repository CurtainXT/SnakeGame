extends RefCounted
## 网格与坐标系常量：逻辑层与渲染层共用同一份数据，避免两处各写一遍。

const COLS := 24
const ROWS := 16
const CELL := 40

const BOARD_SIZE := Vector2(COLS * CELL, ROWS * CELL)      # 960 x 640 像素
const BOARD_ORIGIN := Vector2(32, 96)                      # 棋盘左上角（视口坐标）
const VIEWPORT_SIZE := Vector2(1024, 768)

const START_CELL := Vector2i(COLS / 2 - 1, ROWS / 2 - 1)   # (11, 7)

## 格子是否在棋盘内（撞墙判定）
static func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLS and cell.y >= 0 and cell.y < ROWS

## 格子中心点的视口坐标
static func cell_center(cell: Vector2i) -> Vector2:
	return BOARD_ORIGIN + Vector2(cell) * float(CELL) + Vector2(CELL, CELL) * 0.5

## 格子的矩形区域
static func cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(BOARD_ORIGIN + Vector2(cell) * float(CELL), Vector2(CELL, CELL))
