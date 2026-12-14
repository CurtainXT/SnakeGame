# 贪吃蛇 · Snake (Godot 4.8)

一个用 **Godot 4.8** 制作的完整贪吃蛇小游戏：开始菜单 / 游戏 / 暂停 / 结束四个界面，
分数与速度随进食提升、最高分存档、音效 + 循环 BGM + 粒子/闪光/震屏特效。

---

## 快速开始

| 方式 | 操作 |
| --- | --- |
| 直接玩 | 双击 `build/SnakeGame.exe`（单文件，已内嵌资源包） |
| 编辑器打开 | Godot 4.8 打开本目录，F5 运行 |
| 导出 EXE | 见下方「重新导出」 |

## 界面预览

| 开始菜单 | 游戏中 |
| --- | --- |
| ![开始菜单](docs/screenshots/01-menu.png) | ![游戏中](docs/screenshots/02-gameplay.png) |

| 暂停 | 结算（新纪录） |
| --- | --- |
| ![暂停](docs/screenshots/03-pause.png) | ![结算](docs/screenshots/04-game-over.png) |

---

## 操作

| 按键 | 作用 |
| --- | --- |
| 方向键 / WASD | 控制方向（已过滤 180° 反向） |
| Esc | 暂停 / 继续 |
| M | 静音开关（存档保留） |
| Enter / 空格 | 菜单里确认当前焦点按钮 |

---

## 游戏规则与数值

| 项目 | 规则 |
| --- | --- |
| 棋盘 | 24 × 16 格，格宽 40 px |
| 初始长度 | 3 节，初始朝右 |
| 食物 | 随机落在空格上（吃满全盘触发「通关」） |
| 撞墙 / 撞自己 | 游戏结束 |
| 得分 | 每个食物 +10 |
| 速度 | 每吃一个食物，节拍 ×0.94（初始 200 ms/格，最快 75 ms/格）；`速度 xN` 表示等级 |
| 转向缓冲 | 一次节拍内最多缓存 2 次转向，快速连按不丢输入 |
| 尾格 | 本回合不增长时，蛇头可以进入即将空出的尾格（经典规则） |
| 最高分 | 破纪录时写入存档，并在结束界面显示 `★ 新纪录 ★` |

速度公式（`scripts/snake_logic.gd`）：

```
interval = max(0.075, 0.20 * pow(0.94, foods_eaten))
level    = 1 + foods_eaten / 5
```

## 存档

* 优先写 `user://snake_save.cfg`（Windows：`%APPDATA%\Godot\app_userdata\贪吃蛇\`）。
* 若该目录不可写（受限环境、只读介质），自动退到 **可执行文件同目录** 的 `snake_save.cfg`（便携模式）；
  两者都不可写时最高分仅在本次运行内有效，不会报错中断游戏。
* 内容：`[record] high_score`、`[settings] muted`。
* **存档格式容错**：读取时若发现文件开头有 UTF-8 BOM（用记事本改过存档就会这样），会先剔除 BOM 再解析，
  并把修正写回文件；解析一律用 `ConfigFile.load(path)` 而不是 `ConfigFile.parse(text)` —— 后者在
  导出的 release 包里会把第一个节名吃掉（实测 `sections=["", "settings"]`），编辑器内却正常，属于隐蔽坑。
* 游戏进行中每 30 秒自动存一次档，异常退出也不至于丢纪录。

---

## 项目结构

```
SnakeGame/
├─ project.godot            项目配置（输入映射、自动加载、窗口/拉伸、主题色）
├─ export_presets.cfg       Windows 导出预设（内嵌 pck、图标、版本信息）
├─ autoload/
│   ├─ game_state.gd        最高分/静音/存档读写（跨场景单例）
│   └─ audio_manager.gd     BGM 循环、音效池（4 路）、暂停时压低 BGM
├─ scripts/
│   ├─ grid_defs.gd         棋盘常量与 格↔像素 换算（纯静态工具）
│   └─ snake_logic.gd       ★ 纯逻辑（不碰节点）：移动/转向队列/吃/死/胜利/随机食物/速度
├─ scenes/
│   ├─ main.tscn / main.gd  顶层状态机 MENU→PLAYING→PAUSED→GAME_OVER，装配 UI 与游戏
│   ├─ game/
│   │   ├─ game.tscn/.gd    每回合的控制器：驱动 logic 节拍、同步视图、发信号、粒子/震屏
│   │   ├─ board.tscn/.gd   棋盘背景（_draw 绘制）
│   │   ├─ snake.tscn/.gd   蛇的渲染（_draw 圆角节 + 头部眼睛 + 死亡闪红）
│   │   └─ food.tscn/.gd    食物（呼吸缩放、阴影、叶子）
│   ├─ fx/
│   │   ├─ eat_burst.tscn   吃到食物的 CPUParticles2D 一次性爆发
│   │   └─ flash.gd          全屏闪白/闪红遮罩（tween）
│   └─ ui/
│       ├─ main_menu.tscn/.gd   开始菜单 + 历史最高分
│       ├─ hud.tscn/.gd         分数 / 最高分 / 速度 / 静音标记
│       ├─ pause_menu.tscn/.gd  继续 / 重新开始 / 返回主菜单
│       └─ game_over.tscn/.gd   结算、新纪录、再来一局 / 返回主菜单
├─ assets/
│   ├─ audio/               由 tools/generate_audio.py 合成（WAV, 44.1kHz）
│   ├─ fonts/               Noto Sans SC 变量字体（SIL OFL 1.1）
│   ├─ textures/            icon.png / icon.ico / particle.png（tools/make_icons.py）
│   └─ theme/snake_theme.tres  全局 Theme（字体、按钮 StyleBox、面板卡片）
├─ tests/
│   ├─ run_tests.gd         `--headless -s` 入口，失败返回非零退出码
│   └─ logic_tests.gd       52 条断言：撞墙/自撞/进尾格/反向过滤/双转向/食物不重叠/满盘/速度曲线/存档
└─ tools/                   资源生成脚本（Python 标准库 + Godot 脚本，无第三方依赖）
    ├─ generate_audio.py   合成 5 个 WAV：eat/click/die/start 音效 + 16 秒可循环 BGM
    ├─ make_icons.py       画 particle.png（径向粒子贴图）与 icon.png（128×128 蛇形图标）
    ├─ make_icon.gd        把 icon.png 缩放出 16/32/48/64/128/256 六张 PNG
    └─ make_ico.gd         把六张 PNG 打包成 icon.ico（BMP 负载）供 EXE 内嵌
```

**分层原则**：`snake_logic.gd` 只有数据与规则，可以在无场景的 headless 下被单元测试驱动；
`game.gd` 把「逻辑节拍」翻译成「视图 + 音效 + 特效」；`main.gd` 只负责状态机与面板切换，
所有面板可见性都由 `state` 推导，避免多处手写 `visible` 造成状态不一致。

## 测试

```powershell
# 逻辑单元测试（无窗口，52 条断言）
& .\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/run_tests.gd
```

## 重新导出 EXE

1. 安装导出模板：编辑器 `编辑器 → 管理导出模板 → 下载并安装`（或把
   `Godot_v4.8-stable_export_templates.tpz` 解到 `%APPDATA%\Godot\export_templates\4.8.stable\`）。
2. 命令行导出（`export_presets.cfg` 已配置好）：

```powershell
& "<Godot 目录>\Godot_v4.8-stable_win64_console.exe" --headless --path . `
  --export-release "Windows Desktop" build\SnakeGame.exe
```

产物 `build/SnakeGame.exe` 为**单文件**（`binary_format/embed_pck=true`），可直接分发。

## 验收记录

| 项 | 方式 | 结果 |
| --- | --- | --- |
| 逻辑规则 | `--headless -s res://tests/run_tests.gd` | **52 / 52 通过**（撞墙、自撞、进尾格、反向过滤、双转向、食物不重叠、满盘通关、速度曲线、存档） |
| 四界面流转 | 编辑器实时通道点按钮 + 截图 | 菜单 → 游戏 → 暂停（Esc）→ 恢复 → 撞墙结算 → 再来一局 → 返回菜单，全部通过 |
| 吃食物 | 直接把食物挪到蛇头前一格后步进 | `分数 0→10→20…`，长度 `3→4→5…`，HUD 同步；吃到时粒子爆发 + 得分弹跳 |
| 加速 | 连续吃 5 个 | 节拍 `0.200s → 0.147s`，HUD `速度 x1 → x2` |
| 最高分 | 破纪录 → 退出到菜单 → 重开程序 | 50 写入 `snake_save.cfg`，重启后菜单显示 50，存档文件内 `high_score=50` |
| 导出 EXE | `--export-release "Windows Desktop"` | exit 0，`build/SnakeGame.exe` 约 113 MB（内嵌资源包） |
| EXE 运行 | 双击运行 + 截图 | 窗口标题「贪吃蛇」+ 自定义蛇形图标，Vulkan 渲染正常，日志 `[GameState] 已载入最高分 = 50` |

## 已知说明

* 窗口基准分辨率 1024×768（`canvas_items` 拉伸，可自由缩放/最大化，比例为 `keep` 不变形）；高 DPI 屏幕由系统缩放。
* EXE 未做代码签名，首次运行 Windows SmartScreen 可能提示「未知发布者」→ 更多信息 → 仍要运行。
* 首次运行会在 `user://` 生成存档；删除该文件即清空最高分（或调用 `GameState.reset_record()`）。
* 若希望在别的机器上保留最高分，把 `snake_save.cfg` 与本 EXE 放在同一目录即可（便携模式）。

## 素材许可

* 字体：Noto Sans SC（SIL Open Font License 1.1，可随程序分发）。
* 音效 / 音乐 / 图标 / 粒子贴图：由本仓库 `tools/` 下的脚本程序化生成，无第三方素材。
