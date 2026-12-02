extends Node

func _ready() -> void:
	_generate_all_icons()

func _generate_all_icons() -> void:
	var size: int = 256
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2(size * 0.5, size * 0.5)

	for y in range(size):
		for x in range(size):
			var p: Vector2 = Vector2(x, y)
			var d: float = p.distance_to(center)
			if d > 122.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue

			# רקע כהה יוקרתי עם מסגרת זהב-תכלת
			var col: Color = Color("#070b16")
			if d > 113.0:
				col = Color("#facc15") if x < size * 0.5 else Color("#38bdf8")
			else:
				# מנסרה מרכזית (יהלום) חצויה לאש (שמאל) וקרח (ימין)
				var dx: float = absf(float(x) - center.x)
				var dy: float = absf(float(y) - center.y)
				if dx * 1.15 + dy * 0.85 < 78.0:
					if float(x) < center.x - 2.0:
						var t: float = clampf(1.0 - (dx + dy) / 95.0, 0.0, 1.0)
						col = Color("#ea580c").lerp(Color("#facc15"), t)
					elif float(x) > center.x + 2.0:
						var t: float = clampf(1.0 - (dx + dy) / 95.0, 0.0, 1.0)
						col = Color("#0284c7").lerp(Color("#e0f2fe"), t)
					else:
						col = Color("#ffffff") # קו השבר הקוטבי במרכז
			img.set_pixel(x, y, col)

	var png_abs: String = ProjectSettings.globalize_path("res://icon.png")
	var ico_abs: String = ProjectSettings.globalize_path("res://icon.ico")
	var fav_abs: String = ProjectSettings.globalize_path("res://favicon.ico")

	img.save_png(png_abs)
	_save_multi_res_ico(img, ico_abs)
	_save_multi_res_ico(img, fav_abs)
	print("✅ האייקונים נוצרו בהצלחה בתיקיית הפרויקט: icon.png, icon.ico, favicon.ico")

func _save_multi_res_ico(base_img: Image, out_path: String) -> void:
	var sizes: Array[int] = [16, 32, 48, 64, 128, 256]
	var png_blobs: Array[PackedByteArray] = []
	for s: int in sizes:
		var resized: Image = base_img.duplicate()
		resized.resize(s, s, Image.INTERPOLATE_LANCZOS)
		png_blobs.append(resized.save_png_to_buffer())

	var buf: StreamPeerBuffer = StreamPeerBuffer.new()
	buf.big_endian = false
	buf.put_u16(0) # Reserved
	buf.put_u16(1) # Type: 1 = ICO
	buf.put_u16(sizes.size())

	var offset: int = 6 + (sizes.size() * 16)
	for i in range(sizes.size()):
		var s: int = sizes[i]
		buf.put_u8(0 if s == 256 else s)
		buf.put_u8(0 if s == 256 else s)
		buf.put_u8(0)
		buf.put_u8(0)
		buf.put_u16(1)
		buf.put_u16(32)
		buf.put_u32(png_blobs[i].size())
		buf.put_u32(offset)
		offset += png_blobs[i].size()

	for blob in png_blobs:
		buf.put_data(blob)

	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if f:
		f.store_buffer(buf.data_array)
		f.close()
