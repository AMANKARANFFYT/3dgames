extends RefCounted
# Premium button/panel: gradient, gol kinare, sunehri border, upar chamak. Sab code se banta hai.
const PAD := 7     # parchhai ke liye jagah
const SIZE := 72
static var cache := {}

static func box(fill: Color, edge: Color, corner := 12, width := 1, accent := Color(0, 0, 0, 0)) -> StyleBoxTexture:
	corner = mini(corner, 20)
	var key := "%s|%s|%d|%d|%s" % [fill, edge, corner, width, accent]
	if not cache.has(key):
		var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var half := Vector2.ONE * (SIZE / 2.0 - PAD)
		var mid := Vector2.ONE * (SIZE / 2.0)
		for y in SIZE:
			for x in SIZE:
				var p := Vector2(x + 0.5, y + 0.5) - mid
				var d := _round(p, half, corner)
				var s := _round(p - Vector2(0, 3), half, corner)
				var out := Color(0, 0, 0, 0.45 * clampf(1.0 - s / PAD, 0.0, 1.0))
				var t := clampf((y - PAD) / float(SIZE - PAD * 2), 0.0, 1.0)
				var c := fill.lightened(0.16).lerp(fill.darkened(0.3), t)
				c.a = fill.a
				if t < 0.45: c = c.lerp(Color(1, 1, 1, c.a), 0.07 * (1.0 - t / 0.45))
				if accent.a > 0.0 and x < PAD + 6: c = accent
				# andar ki chamakti bevel lakeer
				if absf(d + width + 1.5) < 0.8: c = c.lerp(Color(1, 1, 1, c.a), 0.30 * (1.0 - t))
				if t > 0.82: c = c.darkened((t - 0.82) * 1.2)
				var line := clampf(d + width + 0.5, 0.0, 1.0)
				c = c.lerp(Color(edge.r, edge.g, edge.b, maxf(edge.a, c.a)), line * edge.a * (1.15 - 0.45 * t))
				img.set_pixel(x, y, out.blend(Color(c.r, c.g, c.b, c.a * clampf(0.5 - d, 0.0, 1.0))))
		cache[key] = ImageTexture.create_from_image(img)
	var st := StyleBoxTexture.new()
	st.texture = cache[key]
	st.set_texture_margin_all(PAD + corner)
	st.set_expand_margin_all(PAD)
	st.set_content_margin_all(8)
	return st

static func _round(p: Vector2, half: Vector2, r: float) -> float:
	var q := p.abs() - half + Vector2.ONE * r
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - r

# har likhawat mote aur saaf akshar mein
static func theme() -> Theme:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.55
	font.spacing_glyph = 1
	var t := Theme.new()
	t.default_font = font
	return t
