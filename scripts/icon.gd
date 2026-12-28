extends Control
# Naye zamane ke icons: gol kinare wali saaf lakeerein (SVG, code ke andar hi)
var kind := ""
var label: Label
var art: Texture2D
static var cache := {}

# 48x48 ki jagah mein. class="f" = bhara hua
const SHAPES := {
	"punch": '<path d="M13 22v-7a3.5 3.5 0 0 1 7 0v-2a3.5 3.5 0 0 1 7 0v2a3.5 3.5 0 0 1 7 0v3a3.5 3.5 0 0 1 7 0v9c0 9-6 15-14 15s-12-4-15-10l-4-8a3.5 3.5 0 0 1 5-4l0 0z"/><path d="M20 15v9M27 15v9M34 18v7"/>',
	"fire": '<circle cx="24" cy="24" r="15"/><path d="M24 4v10M24 34v10M4 24h10M34 24h10"/><circle class="f" cx="24" cy="24" r="4"/>',
	"jump": '<path d="M24 30V6M13 17L24 6l11 11M10 41h28" stroke-width="4.5"/>',
	"sit": '<path d="M12 14l12 11 12-11M12 27l12 11 12-11"/>',
	"khade": '<path d="M12 21l12-11 12 11M12 34l12-11 12 11"/>',
	"run": '<circle class="f" cx="33" cy="8" r="4.5"/><path d="M19 18l9-4 6 9 8 1M28 14l-5 15 9 6-4 10M23 29l-5 8h-7M3 17h10M2 25h11M4 33h6"/>',
	"andar": '<path d="M28 8h10a3 3 0 0 1 3 3v26a3 3 0 0 1-3 3H28M6 24h24M21 15l9 9-9 9"/>',
	"bahar": '<path d="M20 8H10a3 3 0 0 0-3 3v26a3 3 0 0 0 3 3h10M32 15l9 9-9 9M41 24H18"/>',
	"goli": '<path class="f" d="M10 20c0-7 4-12 6-13 2 1 6 6 6 13v3H10zM26 20c0-7 4-12 6-13 2 1 6 6 6 13v3H26z"/><path d="M11 28v13h10V28zM27 28v13h10V28z"/>',
	"scope": '<circle cx="24" cy="24" r="17"/><circle cx="24" cy="24" r="6"/><path d="M24 3v9M24 36v9M3 24h9M36 24h9"/>',
	"reload": '<path d="M39 17a17 17 0 1 0 2 11"/><path d="M41 8v11H30"/>',
	"car": '<path d="M7 33V25l4-10c1-2 3-3 5-3h16c2 0 4 1 5 3l4 10v8z"/><path d="M8 25h32M12 33v5M36 33v5"/><circle class="f" cx="14" cy="29" r="2.5"/><circle class="f" cx="34" cy="29" r="2.5"/>',
	"utro": '<path d="M20 8H10a3 3 0 0 0-3 3v26a3 3 0 0 0 3 3h10M32 15l9 9-9 9M41 24H18"/>',
	"medkit": '<rect x="6" y="13" width="36" height="28" rx="6"/><path d="M17 13V9a3 3 0 0 1 3-3h8a3 3 0 0 1 3 3v4M24 20v14M17 27h14"/>',
	"brake": '<circle cx="24" cy="24" r="13"/><path d="M24 18v7M24 31v.1M7 11a22 22 0 0 0 0 26M41 11a22 22 0 0 1 0 26"/>',
	"nitro": '<path class="f" d="M27 3L9 28h12l-3 17 21-27H26z"/>',
	"siren": '<path d="M13 37V26a11 11 0 0 1 22 0v11M8 42h32M24 4v5M7 12l4 4M41 12l-4 4M24 23a4 4 0 0 0-4 4"/>',
	"left": '<path d="M30 8L14 24l16 16" stroke-width="7"/>',
	"right": '<path d="M18 8l16 16-16 16" stroke-width="7"/>',
	"race": '<path d="M15 6h18l4 36H11z"/><path d="M16 15h16M15 24h18M14 33h20"/>',
	"horn": '<path d="M7 19h8l13-10v30L15 29H7z"/><path d="M34 17a10 10 0 0 1 0 14M39 11a18 18 0 0 1 0 26"/>',
	"view": '<rect x="5" y="14" width="27" height="21" rx="5"/><path d="M32 22l11-7v19l-11-7z"/>',
	"bulao": '<path d="M24 4C15 4 9 11 9 19c0 10 15 25 15 25s15-15 15-25c0-8-6-15-15-15z"/><path d="M16 23v-4l3-6h10l3 6v4zM19 23v2M29 23v2"/>',
	"mic on": '<rect x="17" y="5" width="14" height="24" rx="7"/><path d="M10 23a14 14 0 0 0 28 0M24 37v7M16 44h16"/>',
	"mic off": '<rect x="17" y="5" width="14" height="24" rx="7"/><path d="M10 23a14 14 0 0 0 28 0M24 37v7M16 44h16"/><path d="M7 6l34 36" stroke="#ff5a4d" stroke-width="4.5"/>',
	"suno": '<path d="M8 30v-6a16 16 0 0 1 32 0v6"/><rect x="6" y="28" width="9" height="13" rx="4"/><rect x="33" y="28" width="9" height="13" rx="4"/>',
	"chup": '<path d="M8 30v-6a16 16 0 0 1 32 0v6"/><rect x="6" y="28" width="9" height="13" rx="4"/><rect x="33" y="28" width="9" height="13" rx="4"/><path d="M7 6l34 36" stroke="#ff5a4d" stroke-width="4.5"/>',
	"lift": '<rect x="8" y="5" width="32" height="38" rx="5"/><path d="M15 22l5-6 5 6M25 28l5 6 5-6"/>',
	"baat": '<path d="M8 10h32a3 3 0 0 1 3 3v19a3 3 0 0 1-3 3H22l-11 8v-8H8a3 3 0 0 1-3-3V13a3 3 0 0 1 3-3z"/><path d="M15 22v.1M24 22v.1M33 22v.1" stroke-width="5"/>',
	"character": '<circle cx="24" cy="15" r="9"/><path d="M7 43c1-11 8-16 17-16s16 5 17 16"/>',
	"garage": '<path d="M5 20L24 7l19 13v23M5 20v23"/><path d="M13 43V28h22v15M13 35h22"/>',
	"maps": '<path d="M5 12l12-5 14 5 12-5v29l-12 5-14-5-12 5zM17 7v29M31 12v29"/>',
	"room": '<circle cx="17" cy="16" r="7"/><circle cx="34" cy="19" r="5"/><path d="M4 40c1-9 6-13 13-13s12 4 13 13M31 29c7-1 12 3 13 10"/>',
	"guide": '<circle cx="24" cy="24" r="19"/><path d="M18 19a6 6 0 1 1 8 6c-2 1-2 2-2 5M24 36v.1"/>',
	"settings": '<circle cx="24" cy="24" r="7"/><path d="M21 5h6l1 6 4 2 5-3 4 5-4 4 1 5 6 2-2 6-6-1-3 4 1 6-6 3-3-5h-4l-3 5-6-3 1-6-3-4-6 1-2-6 6-2 1-5-4-4 4-5 5 3 4-2z"/>',
	"gun": '<path class="f" d="M6 14h36v9H24l-4 17h-9l3-17H6z"/>',
	"haath": '<path d="M13 22v-7a3.5 3.5 0 0 1 7 0v-2a3.5 3.5 0 0 1 7 0v2a3.5 3.5 0 0 1 7 0v3a3.5 3.5 0 0 1 7 0v9c0 9-6 15-14 15s-12-4-15-10l-4-8a3.5 3.5 0 0 1 5-4z"/>',
	"pistol": '<path class="f" d="M7 13h35v9H25l-1 3h-5l-3 14H8l4-17H7z"/><path d="M24 24c0 5-2 6-6 6"/>',
	"rifle": '<path class="f" d="M2 22l10-4h24v3h10v3H34l-2 4h-5l1 10h-6l-2-10h-6l-4 7H4l3-9H2z"/>',
	"shotgun": '<path class="f" d="M2 27l12-9h32v4H30v5h-9l-5 9H7l3-8z"/><path d="M27 27h15" stroke-width="5"/>',
}
const ALIAS := {"fire": "fire"}

static func texture(name: String, pixels := 96) -> Texture2D:
	var key := "%s%d" % [name, pixels]
	if not cache.has(key):
		if not SHAPES.has(name): return null
		var body: String = SHAPES[name].replace('class="f"', 'fill="url(#g)"')
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48" fill="none" stroke="url(#g)" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"><defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="48"><stop offset="0" stop-color="#ffffff"/><stop offset="0.55" stop-color="#ffffff"/><stop offset="1" stop-color="#cfd8e3"/></linearGradient></defs>%s</svg>' % body
		var img := Image.new()
		img.load_svg_from_string(svg, pixels / 48.0)
		img.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(img)
	return cache[key]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _process(_delta: float) -> void:
	if label and label.text.to_lower() != kind:
		kind = label.text.to_lower()
		art = texture(kind, 128)
		queue_redraw()

func _draw() -> void:
	if art == null: return
	# Saaf safed icon, narm parchhai ke saath
	var side := size.x * 0.46
	var at := size / 2.0 - Vector2(side, side) / 2.0 - Vector2(0, size.x * 0.08)
	var rect := Rect2(at, Vector2(side, side))
	draw_texture_rect(art, Rect2(at + Vector2(0.0, 2.0), rect.size), false, Color(0.0, 0.0, 0.0, 0.6))
	draw_texture_rect(art, rect, false, Color.WHITE)
