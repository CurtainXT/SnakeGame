extends SceneTree

# 生成 Windows 可用的 .ico：每个尺寸一个 32 位 BGRA 的 BMP(DIB) 条目。
# Godot 的 ImageLoaderICO 只认 BMP 负载（不认 PNG 压缩条目），所以必须手写 DIB。

const SIZES := [16, 32, 48, 64, 128, 256]
const OUT_PATH := "res://assets/textures/icon.ico"

func _initialize() -> void:
	var src := Image.load_from_file("res://assets/textures/icon.png")
	if src == null:
		push_error("无法读取 icon.png")
		quit(1)
		return

	var images: Array = []
	for s in SIZES:
		var img := src.duplicate() as Image
		img.resize(s, s, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGBA8)
		images.append(img)

	# 条目数据长度：BITMAPINFOHEADER(40) + 像素(s*s*4) + AND 掩码(每行 4 字节对齐)
	var dib_sizes: Array = []
	var offset := 6 + 16 * SIZES.size()
	for s in SIZES:
		var mask_row := int(ceil(float(s) / 32.0)) * 4
		var dib: int = 40 + s * s * 4 + mask_row * s
		dib_sizes.append(dib)
		offset += dib

	var f := FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if f == null:
		push_error("无法写入 icon.ico")
		quit(1)
		return

	# ICONDIR
	f.store_16(0)
	f.store_16(1)
	f.store_16(SIZES.size())

	# ICONDIRENTRY
	var cur := 6 + 16 * SIZES.size()
	for i in SIZES.size():
		var s: int = SIZES[i]
		f.store_8(0 if s >= 256 else s)
		f.store_8(0 if s >= 256 else s)
		f.store_8(0)
		f.store_8(0)
		f.store_16(1)
		f.store_16(32)
		f.store_32(dib_sizes[i])
		f.store_32(cur)
		cur += dib_sizes[i]

	# 各尺寸的 BMP 数据
	for i in SIZES.size():
		var s: int = SIZES[i]
		var img: Image = images[i]
		f.store_32(40)
		f.store_32(s)
		f.store_32(s * 2)
		f.store_16(1)
		f.store_16(32)
		f.store_32(0)
		f.store_32(s * s * 4)
		f.store_32(0)
		f.store_32(0)
		f.store_32(0)
		f.store_32(0)
		for y in range(s - 1, -1, -1):
			for x in s:
				var c := img.get_pixel(x, y)
				f.store_8(int(round(c.b * 255.0)))
				f.store_8(int(round(c.g * 255.0)))
				f.store_8(int(round(c.r * 255.0)))
				f.store_8(int(round(c.a * 255.0)))
		var mask_row := int(ceil(float(s) / 32.0)) * 4
		for y in s:
			for b in mask_row:
				f.store_8(0)

	f.close()
	print("ICO 已生成：%d 个尺寸 %s，%d 字节" % [SIZES.size(), str(SIZES), FileAccess.get_file_as_bytes(OUT_PATH).size()])
	quit(0)
