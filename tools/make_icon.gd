extends SceneTree

# 鐢熸垚澶氬昂瀵稿浘鏍?PNG锛?6/32/48/256锛夛紝渚?make_ico.py 缁勮鎴?.ico
func _initialize() -> void:
	var src := Image.load_from_file("res://assets/textures/icon.png")
	if src == null:
		push_error("鏃犳硶璇诲彇 icon.png")
		quit(1)
		return
	for s in [16, 32, 48, 64, 128, 256]:
		var img := src.duplicate() as Image
		img.resize(s, s, Image.INTERPOLATE_LANCZOS)
		var path := "res://assets/textures/icon_%d.png" % s
		var err := img.save_png(path)
		print("icon %dx%d -> %s (err=%d)" % [s, s, path, err])
	quit(0)
