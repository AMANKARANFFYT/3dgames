extends Control
# Naye zamane ke icons: gol kinare wali saaf lakeerein (SVG, code ke andar hi)
var kind := ""
var label: Label
var art: Texture2D
static var cache := {}

# 48x48 ki jagah mein. class="f" = bhara hua
const SHAPES := {
	"chute": '<path class="f" d="M4 21C6 9 14 4 24 4s18 5 20 17c-5-4-9-4-13 0-4-4-10-4-14 0-4-4-8-4-13 0z"/><path d="M5 22l16 17M43 22L27 39M17 22l5 17M31 22l-5 17"/><rect class="f" x="19" y="37" width="10" height="9" rx="2"/>',
	"mail": '<rect x="6" y="11" width="36" height="27" rx="4"/><path d="M8 14l16 14 16-14"/>',
	"guild": '<path d="M24 4l17 6v13c0 11-8 18-17 21C15 41 7 34 7 23V10z"/><path class="f" d="M15 29l-2-13 6 5 5-8 5 8 6-5-2 13z"/>',
	"news": '<path class="f" d="M8 20h8l18-10v28L16 28H8z"/><path d="M15 29l3 12h6M40 19v10"/>',
	"vault": '<rect x="5" y="9" width="38" height="31" rx="5"/><circle cx="24" cy="24" r="8"/><path d="M24 16v16M16 24h16M11 40v4M37 40v4"/>',
	"mission": '<rect x="10" y="7" width="28" height="36" rx="4"/><path d="M18 7v-3h12v3M16 19l3 3 5-6M16 31l3 3 5-6M28 21h5M28 33h5"/>',
	"store": '<path d="M9 17h30l-3 26H12zM17 17v-4a7 7 0 0 1 14 0v4"/>',
	"spin": '<circle cx="24" cy="24" r="19"/><path d="M24 5v38M5 24h38M11 11l26 26M37 11L11 37"/><circle class="f" cx="24" cy="24" r="6"/>',
	"event": '<path class="f" d="M24 4l6 13 14 2-10 10 3 14-13-7-13 7 3-14L4 19l14-2z"/>',
	"pass": '<path d="M5 13h38v7a5 5 0 0 0 0 10v7H5v-7a5 5 0 0 0 0-10z"/><path class="f" d="M24 17l3 5 6 1-4 4 1 6-6-3-6 3 1-6-4-4 6-1z"/>',
	"coin": '<circle cx="24" cy="24" r="18"/><path d="M16 14h16M16 21h16M18 14c14 0 14 15 0 15l12 10"/>',
	"heart": '<path class="f" d="M24 42C10 32 5 25 5 17c0-12 15-13 19-4 4-9 19-8 19 4 0 8-5 15-19 25z"/>',
	"punch": '<path d="M13 22v-7a3.5 3.5 0 0 1 7 0v-2a3.5 3.5 0 0 1 7 0v2a3.5 3.5 0 0 1 7 0v3a3.5 3.5 0 0 1 7 0v9c0 9-6 15-14 15s-12-4-15-10l-4-8a3.5 3.5 0 0 1 5-4l0 0z"/><path d="M20 15v9M27 15v9M34 18v7"/>',
	"fire": '<g transform="rotate(45 24 24)"><path class="f" d="M17 22c0-9 4-15 7-17 3 2 7 8 7 17v13H17zM17 40h14v3H17z"/></g>',
	"jump": '<circle class="f" cx="29" cy="8" r="4.5"/><path d="M26 16l-6 12 10 5-3 10M20 28l-11 5M26 17l-12-2M27 18l12 5" stroke-width="4.8"/>',
	"sit": '<circle class="f" cx="30" cy="11" r="5"/><path d="M26 19l-9 10 14 3-2 11M17 29l-2 11-8 3M26 20l11 8" stroke-width="5"/>',
	"khade": '<circle class="f" cx="24" cy="8" r="5"/><path d="M24 16v14l-6 14M24 30l6 14M24 18l-10 10M24 18l10 10" stroke-width="5"/>',
	"run": '<circle class="f" cx="33" cy="8" r="4.5"/><path d="M19 18l9-4 6 9 8 1M28 14l-5 15 9 6-4 10M23 29l-5 8h-7M3 17h10M2 25h11M4 33h6"/>',
	"andar": '<path d="M28 8h10a3 3 0 0 1 3 3v26a3 3 0 0 1-3 3H28M6 24h24M21 15l9 9-9 9"/>',
	"bahar": '<path d="M20 8H10a3 3 0 0 0-3 3v26a3 3 0 0 0 3 3h10M32 15l9 9-9 9M41 24H18"/>',
	"goli": '<path class="f" d="M10 20c0-7 4-12 6-13 2 1 6 6 6 13v3H10zM26 20c0-7 4-12 6-13 2 1 6 6 6 13v3H26z"/><path d="M11 28v13h10V28zM27 28v13h10V28z"/>',
	"scope": '<circle cx="24" cy="24" r="17"/><circle cx="24" cy="24" r="6"/><path d="M24 3v9M24 36v9M3 24h9M36 24h9"/>',
	"reload": '<path d="M39 17a17 17 0 1 0 2 11" stroke-width="4.5"/><path d="M41 7v11H30"/><path class="f" d="M21 22c0-4 2-7 3-8 1 1 3 4 3 8v10h-6z"/>',
	"car": '<path d="M7 33V25l4-10c1-2 3-3 5-3h16c2 0 4 1 5 3l4 10v8z"/><path d="M8 25h32M12 33v5M36 33v5"/><circle class="f" cx="14" cy="29" r="2.5"/><circle class="f" cx="34" cy="29" r="2.5"/>',
	"utro": '<path d="M20 8H10a3 3 0 0 0-3 3v26a3 3 0 0 0 3 3h10M32 15l9 9-9 9M41 24H18"/>',
	"medkit": '<path d="M17 13V9a3 3 0 0 1 3-3h8a3 3 0 0 1 3 3v4"/><rect class="f" x="6" y="13" width="36" height="29" rx="7"/><path d="M24 19v17M15.5 27.5h17" stroke="#e0342b" stroke-width="6.5"/>',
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
	"pistol": '<path class="f" d="M5 13h37l2 3v6H27l-2 4h-6l-4 15H6l4-17-4-2z"/><path d="M26 26c0 5-3 6-7 6"/><path d="M11 18h27" stroke="#3a2a05" stroke-width="2"/>',
	"rifle": '<path class="f" d="M2 19l11-2 3-3h17l2 3h11v3H35v4H25l4 13-6 1-5-13-4 1-3 8H5l3-10-6 2zM20 8h9v3h-9z"/><path d="M15 20h18" stroke="#3a2a05" stroke-width="2"/>',
	"sniper": '<path class="f" d="M2 25l9-5h22v3h13v3H29l-3 5h-5l-2-3h-6l-5 7H3l3-8H2zM14 10h16v6H14zM18 16h3v4h-3zM25 16h3v4h-3z"/>',
	"deewar": '<path class="f" d="M6 40V22l6-8 6 8v18zM18 40V15l7-9 7 9v25zM32 40V24l5-7 5 7v16z"/><path d="M4 42h40"/>',
	"nishan": '<path d="M24 43S10 29 10 18a14 14 0 0 1 28 0c0 11-14 25-14 25z" stroke-width="4"/><circle class="f" cx="24" cy="18" r="5"/>',
	"lete": '<circle class="f" cx="39" cy="24" r="5"/><path d="M5 34h9l7-6h13M20 29l8 8h11" stroke-width="5"/><path d="M4 41h40"/>',
	"bag": '<path class="f" d="M11 18c0-6 5-9 13-9s13 3 13 9v23H11z"/><path d="M19 10V5h10v5"/>',
	"bolo": '<path class="f" d="M6 9h36v24H22L11 42v-9H6z"/>',
	"nade": '<path class="f" d="M23 16c9 0 13 7 13 14s-4 14-13 14-13-7-13-14 4-14 13-14zM18 9h10v6H18z"/><path d="M28 10h6l5 13"/><path d="M11 30h24M23 18v24" stroke="#3a2a05" stroke-width="2"/>',
	"shotgun": '<path class="f" d="M2 27l12-9h32v4H30v5h-9l-5 9H7l3-8z"/><path d="M27 27h15" stroke-width="5"/>',
}
const ALIAS := {"fire": "fire"}

static func texture(name: String, pixels := 96) -> Texture2D:
	var key := "%s%d" % [name, pixels]
	if not cache.has(key):
		if not SHAPES.has(name): return null
		var body: String = SHAPES[name].replace('class="f"', 'fill="url(#g)"')
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48" fill="none" stroke="url(#g)" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"><defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="48"><stop offset="0" stop-color="#ffffff"/><stop offset="0.5" stop-color="#fff6d0"/><stop offset="1" stop-color="#f2b632"/></linearGradient></defs>%s</svg>' % body
		var img := Image.new()
		img.load_svg_from_string(svg, pixels / 48.0)
		img.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(img)
	return cache[key]

# premium badge: sunehra kinara, rang wali chamak, beech mein safed icon
static func badge(name: String, tone: Color, pixels := 96) -> Texture2D:
	var key := "badge%s%s%d" % [name, tone.to_html(), pixels]
	if not cache.has(key):
		if not SHAPES.has(name): return null
		var body: String = SHAPES[name].replace('class="f"', 'fill="#ffffff"')
		var hex := "M24 2L43 13V35L24 46L5 35V13Z"
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48"><defs><linearGradient id="rim" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fffbe0"/><stop offset="0.3" stop-color="#f4bd2f"/><stop offset="0.55" stop-color="#9a6406"/><stop offset="0.8" stop-color="#ffe485"/><stop offset="1" stop-color="#a86f0a"/></linearGradient><radialGradient id="face" cx="0.5" cy="0.3" r="0.75"><stop offset="0" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></radialGradient></defs><path d="%s" transform="translate(0 2)" fill="#000000" fill-opacity="0.45"/><path d="%s" fill="url(#rim)"/><path d="M24 5.5L40 14.7V33.3L24 42.5L8 33.3V14.7Z" fill="#3a2500"/><path d="M24 7L38.700 15.500V32.500L24 41L9.300 32.500V15.500Z" fill="url(#face)"/><path d="M24 7L38.700 15.500V20C30 18 19 20 9.300 27V15.500Z" fill="#ffffff" fill-opacity="0.26"/><g fill="none" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"><g transform="translate(12 13) scale(0.5)" stroke="#000000" stroke-opacity="0.35">%s</g><g transform="translate(12 11.5) scale(0.5)" stroke="#ffffff">%s</g></g><path d="M38 4l1.400 4.600L44 10l-4.600 1.400L38 16l-1.400-4.600L32 10l4.600-1.400Z" fill="#ffffff"/></svg>' % [tone.lightened(0.35).to_html(false), tone.darkened(0.6).to_html(false), hex, hex, body.replace('fill="#ffffff"', 'fill="#000000" fill-opacity="0.35"'), body]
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
	# gehri outline ke saath safed-sunehra icon
	var side := size.x * 0.52
	var rect := Rect2(size / 2.0 - Vector2(side, side) / 2.0 - Vector2(0, size.x * 0.08), Vector2(side, side))
	for off in [Vector2(-1.5, 0), Vector2(1.5, 0), Vector2(0, -1.5), Vector2(0, 3)]:
		draw_texture_rect(art, Rect2(rect.position + off, rect.size), false, Color(0, 0, 0, 0.55))
	draw_texture_rect(art, rect, false, Color.WHITE)
