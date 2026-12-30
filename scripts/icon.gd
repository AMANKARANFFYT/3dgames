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
	"fire": '<g transform="rotate(45 24 24)"><path class="f" stroke-width="1" d="M24 1c6 5 9 10 9 17v18H15V18c0-7 3-12 9-17z"/><path class="f" stroke-width="1" d="M13 39h22v7H13z"/><path d="M15 21h18" stroke="#3a2a05" stroke-width="2"/></g>',
	"jump": '<circle class="f" cx="24" cy="11" r="5"/><path stroke-width="5" d="M11 7l5 12h16l5-12"/><path stroke-width="7" d="M24 19v9"/><path stroke-width="5" d="M24 28l-10 4 2 9M24 28l10 4-2 9"/><path stroke-width="2" d="M15 47h18"/>',
	"sit": '<circle class="f" cx="29" cy="11" r="5"/><path stroke-width="7" d="M26 19l-8 12"/><path stroke-width="5" d="M26 21l8 7 9-1M18 31l13 2v10M18 31l-7 11H4"/><path stroke-width="2" d="M4 47h40"/>',
	"khade": '<circle class="f" cx="24" cy="8" r="5"/><path d="M24 16v14l-6 14M24 30l6 14M24 18l-10 10M24 18l10 10" stroke-width="5"/>',
	"run": '<circle class="f" cx="31" cy="8" r="5"/><path stroke-width="7" d="M28 15L22 27"/><path stroke-width="5" d="M27 17l9 6 8-4M26 16l-10 1-4 8M22 27l10 6-3 11M21 27l-7 9H5"/><path stroke-width="2" d="M3 8h11M2 15h8"/>',
	"andar": '<path d="M28 8h10a3 3 0 0 1 3 3v26a3 3 0 0 1-3 3H28M6 24h24M21 15l9 9-9 9"/>',
	"bahar": '<path d="M20 8H10a3 3 0 0 0-3 3v26a3 3 0 0 0 3 3h10M32 15l9 9-9 9M41 24H18"/>',
	"goli": '<path class="f" stroke-width="1" d="M10 5c4 4 5 8 5 12v19h-10V17c0-4 1-8 5-12z"/><path class="f" stroke-width="1" d="M4 39h12v5h-12z"/><path d="M6 19h8" stroke="#3a2a05" stroke-width="1.6"/><path class="f" stroke-width="1" d="M24 5c4 4 5 8 5 12v19h-10V17c0-4 1-8 5-12z"/><path class="f" stroke-width="1" d="M18 39h12v5h-12z"/><path d="M20 19h8" stroke="#3a2a05" stroke-width="1.6"/><path class="f" stroke-width="1" d="M38 5c4 4 5 8 5 12v19h-10V17c0-4 1-8 5-12z"/><path class="f" stroke-width="1" d="M32 39h12v5h-12z"/><path d="M34 19h8" stroke="#3a2a05" stroke-width="1.6"/>',
	"scope": '<circle cx="24" cy="24" r="17"/><circle cx="24" cy="24" r="6"/><path d="M24 3v9M24 36v9M3 24h9M36 24h9"/>',
	"reload": '<path d="M39 17a17 17 0 1 0 2 11" stroke-width="4.5"/><path d="M41 7v11H30"/><path class="f" d="M21 22c0-4 2-7 3-8 1 1 3 4 3 8v10h-6z"/>',
	"car": '<path d="M7 33V25l4-10c1-2 3-3 5-3h16c2 0 4 1 5 3l4 10v8z"/><path d="M8 25h32M12 33v5M36 33v5"/><circle class="f" cx="14" cy="29" r="2.5"/><circle class="f" cx="34" cy="29" r="2.5"/>',
	"utro": '<path class="f" stroke-width="1" d="M3 35l4-9c1-2 2-3 5-3h12c3 0 4 1 5 3l4 9v8H3z"/><circle cx="11" cy="37" r="2.5" fill="#3a2a05" stroke="#3a2a05"/><circle cx="26" cy="37" r="2.5" fill="#3a2a05" stroke="#3a2a05"/><path d="M9 30h18" stroke="#3a2a05" stroke-width="2"/><path stroke-width="4" d="M37 24V7M30 13l7-7 7 7"/>',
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
	"gun": '<g transform="translate(8 10) scale(0.67)"><path class="f" stroke-width="1" d="M5 12h38v9H33v4H23l-1 1-4 15H7l4-17-6-3z"/><path stroke-width="2" d="M22 26c0 8 12 8 12-1"/><path d="M9 14v5M13 14v5M17 14v5M30 16h9" stroke="#3a2a05" stroke-width="1.6"/></g><path stroke-width="3" d="M12 8h24M31 3l5 5-5 5M36 40H12M17 35l-5 5 5 5"/>',
	"haath": '<path d="M13 22v-7a3.5 3.5 0 0 1 7 0v-2a3.5 3.5 0 0 1 7 0v2a3.5 3.5 0 0 1 7 0v3a3.5 3.5 0 0 1 7 0v9c0 9-6 15-14 15s-12-4-15-10l-4-8a3.5 3.5 0 0 1 5-4z"/>',
	"pistol": '<path class="f" stroke-width="1" d="M5 12h38v9H33v4H23l-1 1-4 15H7l4-17-6-3z"/><path stroke-width="2" d="M22 26c0 8 12 8 12-1"/><path d="M9 14v5M13 14v5M17 14v5M30 16h9" stroke="#3a2a05" stroke-width="1.6"/>',
	"rifle": '<g transform="rotate(-28 24 24)"><path class="f" stroke-width="1" d="M1 20l11-2v8L3 32H1zM12 18h18v8H12zM30 19h9v6h-9zM39 20h9v3h-9zM42 15h3v5h-3zM15 14h7v4h-7z"/><path class="f" stroke-width="1" d="M22 26h7c0 6 2 9 5 12l-6 4c-4-4-6-9-6-16zM13 26h6l-3 11h-6z"/><path d="M15 22h12M32 22h5" stroke="#3a2a05" stroke-width="1.6"/></g>',
	"sniper": '<g transform="rotate(-28 24 24)"><path class="f" stroke-width="1" d="M0 22l12-3h4v7h-5l-4 6H0zM16 19h15v6H16zM31 20.500h14v3H31zM44 18.500h4v7h-4z"/><path class="f" stroke-width="1" d="M14 10h18v5H14zM11 8.500h4v8h-4zM31 8.500h4v8h-4zM19 15h3v4h-3zM26 15h3v4h-3zM22 25h5v7h-5zM15 25h5l-3 9h-4z"/><path stroke-width="2" d="M37 24l-4 10M37 24l5 10"/></g>',
	"deewar": '<path class="f" stroke-width="1" d="M4 9h40v32H4z"/><path d="M4 20h40M4 30h40M18 9v11M32 9v11M11 20v10M25 20v10M38 20v10M18 30v11M32 30v11" stroke="#3a2a05" stroke-width="2.4"/>',
	"nishan": '<path d="M24 43S10 29 10 18a14 14 0 0 1 28 0c0 11-14 25-14 25z" stroke-width="4"/><circle class="f" cx="24" cy="18" r="5"/>',
	"lete": '<circle class="f" cx="39" cy="24" r="5"/><path d="M5 34h9l7-6h13M20 29l8 8h11" stroke-width="5"/><path d="M4 41h40"/>',
	"bag": '<path stroke-width="3" d="M18 10V7c0-5 12-5 12 0v3"/><path class="f" stroke-width="1" d="M11 15c0-7 26-7 26 0l1 27c0 4-28 4-28 0zM4 24h6v15H4zM38 24h6v15h-6z"/><path d="M11 21c8 5 18 5 26 0M16 29h16v10H16zM24 21v6" stroke="#3a2a05" stroke-width="2"/>',
	"bolo": '<path class="f" d="M6 9h36v24H22L11 42v-9H6z"/>',
	"nade": '<ellipse class="f" cx="21" cy="30" rx="14" ry="15"/><path class="f" stroke-width="1" d="M15 9h12v7H15z"/><path stroke-width="4" d="M26 8c10 0 14 7 13 20"/><circle cx="10" cy="9" r="5" stroke-width="2.500"/><path d="M8 25h26M8 35h26M16 17v26M26 17v26" stroke="#3a2a05" stroke-width="2"/>',
	"shotgun": '<g transform="rotate(-28 24 24)"><path class="f" stroke-width="1" d="M1 24l11-6h4v8l-9 8H1zM16 17h11v10H16zM27 17h20v4H27zM27 23h15v3H27z"/><path class="f" stroke-width="1" d="M31 22h10v8H31z"/><path stroke-width="2" d="M16 27c0 6 8 6 9 0"/><path d="M34 24v4M37 24v4" stroke="#3a2a05" stroke-width="1.6"/></g>',
}
const ALIAS := {"fire": "fire"}

static func texture(name: String, pixels := 96, white := false) -> Texture2D:
	var key := "%s%d%s" % [name, pixels, white]
	if not cache.has(key):
		if not SHAPES.has(name): return null
		var body: String = SHAPES[name].replace('class="f"', 'fill="url(#g)"')
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48" fill="none" stroke-linecap="round" stroke-linejoin="round"><defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="48"><stop offset="0" stop-color="#ffffff"/><stop offset="0.3" stop-color="#ffe9a3"/><stop offset="0.55" stop-color="#f0ad1f"/><stop offset="0.72" stop-color="#fff0b8"/><stop offset="1" stop-color="#b97208"/></linearGradient></defs><g stroke="#2a1600" stroke-width="6">%s</g><g stroke="url(#g)" stroke-width="3.2">%s</g></svg>' % [SHAPES[name].replace('class="f"', 'fill="#2a1600"').replace('stroke-width="1"', 'stroke-width="3.8"').replace('stroke-width="5"', 'stroke-width="7.8"').replace('stroke-width="7"', 'stroke-width="9.8"'), body]
		if white:  # match ke button: safed aur saaf
			for pair in [["#ffe9a3", "#ffffff"], ["#f0ad1f", "#e6edf8"], ["#fff0b8", "#ffffff"], ["#b97208", "#c3cfe2"], ["#2a1600", "#0a1020"], ["#3a2a05", "#1a2440"]]:
				svg = svg.replace(pair[0], pair[1])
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
		# naya premium frame: chamak, sone ka dhaancha, ratna jaisa rang
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#fffbe6"/><stop offset="0.25" stop-color="#ffcf4a"/><stop offset="0.5" stop-color="#8a5200"/><stop offset="0.72" stop-color="#ffeaa3"/><stop offset="1" stop-color="#a86a08"/></linearGradient><radialGradient id="f" cx="0.5" cy="0.3" r="0.8"><stop offset="0" stop-color="#LIGHT"/><stop offset="0.5" stop-color="#MID"/><stop offset="1" stop-color="#DARK"/></radialGradient></defs><circle cx="24" cy="24" r="23.8" fill="#MID" fill-opacity="0.28"/><path d="M24 1L44 12.6V35.4L24 47L4 35.4V12.6Z" fill="url(#g)"/><path d="M24 5L40.5 14.5V33.5L24 43L7.5 33.5V14.5Z" fill="#12091f"/><path d="M24 6.8L39 15.4V32.6L24 41.2L9 32.6V15.4Z" fill="url(#f)"/><path d="M24 6.8L39 15.4V19C30 17 18 20 9 27V15.4Z" fill="#ffffff" fill-opacity="0.25"/><circle cx="24" cy="3.4" r="1.1" fill="#fff6cf"/><circle cx="41.8" cy="13.8" r="1.1" fill="#fff6cf"/><circle cx="41.8" cy="34.2" r="1.1" fill="#fff6cf"/><circle cx="24" cy="44.6" r="1.1" fill="#fff6cf"/><circle cx="6.2" cy="34.2" r="1.1" fill="#fff6cf"/><circle cx="6.2" cy="13.8" r="1.1" fill="#fff6cf"/><g fill="none" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"><g transform="translate(11.5 13.2) scale(0.52)" stroke="#000000" stroke-opacity="0.4">SHADOW</g><g transform="translate(11.5 11.5) scale(0.52)" stroke="#ffffff">ART</g></g><path d="M37 3l1.4 4.6L43 9l-4.600 1.400L37 15l-1.400-4.600L31 9l4.600-1.400Z" fill="#ffffff"/></svg>'
		svg = svg.replace("#LIGHT", "#" + tone.lightened(0.45).to_html(false)).replace("#MID", "#" + tone.to_html(false)).replace("#DARK", "#" + tone.darkened(0.65).to_html(false))
		svg = svg.replace("SHADOW", body.replace('fill="#ffffff"', 'fill="#000000" fill-opacity="0.4"')).replace("ART", body)
		var img := Image.new()
		img.load_svg_from_string(svg, pixels / 48.0)
		img.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(img)
	return cache[key]

const HUD := {
	"punch": '<path class="f" d="M9 20a4 4 0 0 1 8 0v-4a4 4 0 0 1 8 0v0a4 4 0 0 1 8 0v2a4 4 0 0 1 8 1v12c0 7-6 12-14 12h-4c-9 0-14-6-14-13z"/><path class="h" d="M17 19v8M25 18v9M33 20v7M11 30h16c3 0 5 2 5 5" stroke-width="2.2"/>',
	"fire": '<g transform="rotate(45 24 24)"><path class="f" d="M24 2c7 6 10 12 10 19v15H14V21c0-7 3-13 10-19zM14 39h20v7H14z"/></g>',
	"jump": '<circle class="f" cx="29" cy="7" r="5"/><path d="M26 16L22 27" stroke-width="8"/><path d="M26 17l10 1 6-7M25 17l-10-2-4 7" stroke-width="4.5"/><path d="M22 27l12 3-3 10M21 28l-6 7-10-1" stroke-width="5.5"/><path d="M16 45h22" stroke-width="2.5"/>',
	"sit": '<circle class="f" cx="22" cy="8" r="5"/><path d="M20 18l-4 14" stroke-width="9"/><path d="M16 32l15-2 1 13M16 33l-2 10H6" stroke-width="6"/><path d="M20 19l8 6 8-2" stroke-width="4"/><g transform="translate(19 20)"><path class="f" d="M0 3h7v-2h9v2h9v-2h3v2h4v2h-13l-2 7h-4l1-7h-3l-3 5h-4l1-5h-5z"/></g>',
	"khade": '<circle class="f" cx="20" cy="7" r="5"/><path d="M20 16v13" stroke-width="9"/><path d="M20 29l-5 15M21 29l7 15" stroke-width="6"/><path d="M20 18l7 7 8-3" stroke-width="4"/><g transform="translate(17 19)"><path class="f" d="M0 3h7v-2h9v2h9v-2h3v2h4v2h-13l-2 7h-4l1-7h-3l-3 5h-4l1-5h-5z"/></g>',
	"lete": '<circle class="f" cx="36" cy="25" r="5"/><path d="M29 31L15 35" stroke-width="8"/><path d="M15 35L3 39M16 36l-6 5" stroke-width="5"/><path d="M29 32l6 8h6" stroke-width="4"/><g transform="translate(17 31) scale(0.95)"><path class="f" d="M0 3h7v-2h9v2h9v-2h3v2h4v2h-13l-2 7h-4l1-7h-3l-3 5h-4l1-5h-5z"/></g><path d="M3 45h42" stroke-width="2.5"/>',
	"run": '<circle class="f" cx="31" cy="7" r="5"/><path d="M27 16l-6 12" stroke-width="8"/><path d="M27 17l9 8 8-3M25 16l-11 1-4 8" stroke-width="4.5"/><path d="M21 28l10 6-2 11M20 28l-7 9H4" stroke-width="5.5"/><path d="M3 9h11M2 16h8" stroke-width="2.5"/>',
	"scope": '<circle cx="24" cy="24" r="15" stroke-width="4"/><path d="M24 3v13M24 32v13M3 24h13M32 24h13" stroke-width="3.5"/><circle class="f" cx="24" cy="24" r="2.5"/>',
	"reload": '<path d="M10 20a15 15 0 0 1 27-4M38 28a15 15 0 0 1-27 4" stroke-width="4.5"/><path class="f" d="M42 9v13H30zM6 39V26h12z"/><path class="f" d="M24 14c3 2 4 5 4 7v11h-8V21c0-2 1-5 4-7z"/>',
	"nade": '<path class="f" d="M22 16c9 0 14 6 14 15s-6 15-14 15S8 40 8 31s5-15 14-15zM16 8h12v7H16z"/><path d="M27 9c8 0 11 6 11 18" stroke-width="4"/><circle cx="11" cy="9" r="5" stroke-width="3"/><path class="h" d="M9 27h26M9 36h26M18 18v26M27 18v26" stroke-width="2"/>',
	"medkit": '<path d="M17 12V8h14v4" stroke-width="4"/><rect class="f" x="5" y="12" width="38" height="31" rx="6"/><path class="h" d="M24 18v19M14.5 27.5h19" stroke-width="7"/>',
	"deewar": '<path class="f" d="M5 14l9-6 9 6v28H5zM25 10l9-6 9 6v32H25z"/><path class="h" d="M5 27h18M25 24h18M14 15v12M34 11v13" stroke-width="2"/>',
	"nishan": '<path class="f" d="M24 3c-9 0-15 7-15 15 0 11 15 27 15 27s15-16 15-27c0-8-6-15-15-15zM24 11a7 7 0 1 1 0 14 7 7 0 0 1 0-14z"/>',
	"bolo": '<path class="f" d="M9 7h30a5 5 0 0 1 5 5v18a5 5 0 0 1-5 5H24l-12 9v-9H9a5 5 0 0 1-5-5V12a5 5 0 0 1 5-5z"/><path class="h" d="M14 21h.1M24 21h.1M34 21h.1" stroke-width="5.5"/>',
	"emote": '<circle class="f" cx="24" cy="24" r="20"/><path class="h" d="M17 18v4M31 18v4M14 29c4 10 16 10 20 0" stroke-width="4"/>',
	"bag": '<path d="M18 11V8c0-6 12-6 12 0v3" stroke-width="3.5"/><path class="f" d="M11 17c0-9 26-9 26 0v24a4 4 0 0 1-4 4H15a4 4 0 0 1-4-4zM4 25h5v15H6a2 2 0 0 1-2-2zM39 25h5v13a2 2 0 0 1-2 2h-3z"/><path class="h" d="M12 22c8 4 16 4 24 0M17 31h14v9H17z" stroke-width="2.2"/>',
	"car": '<path class="f" d="M5 26l6-13c1-2 3-3 5-3h16c2 0 4 1 5 3l6 13v12H5zM8 38h8v5H8zM32 38h8v5h-8z"/><path class="h" d="M11 24l4-9h18l4 9z M11 31h5M32 31h5" stroke-width="3"/>',
	"utro": '<path class="f" d="M2 29l4-9c1-2 2-3 4-3h10c2 0 3 1 4 3l4 9v10H2zM4 39h6v4H4zM22 39h6v4h-6z"/><path class="h" d="M7 33h4M19 33h4" stroke-width="3.5"/><path d="M39 33V9M32 16l7-8 7 8" stroke-width="4.5"/>',
	"andar": '<path d="M27 6h11a3 3 0 0 1 3 3v30a3 3 0 0 1-3 3H27M4 24h25M20 14l10 10-10 10" stroke-width="4.5"/>',
	"bahar": '<path d="M21 6H10a3 3 0 0 0-3 3v30a3 3 0 0 0 3 3h11M17 24h26M33 14l10 10-10 10" stroke-width="4.5"/>',
	"goli": '<path class="f" d="M10 10c4 3 5 7 5 11v13h-10V21c0-4 1-8 5-11zM5 36h10v5h-10z"/><path class="f" d="M24 10c4 3 5 7 5 11v13h-10V21c0-4 1-8 5-11zM19 36h10v5h-10z"/><path class="f" d="M38 10c4 3 5 7 5 11v13h-10V21c0-4 1-8 5-11zM33 36h10v5h-10z"/>',
	"lift": '<rect x="7" y="4" width="34" height="40" rx="5" stroke-width="3.5"/><path class="f" d="M13 21l7-9 7 9zM22 28h14l-7 9z"/>',
	"baat": '<path class="f" d="M4 8h27a4 4 0 0 1 4 4v12a4 4 0 0 1-4 4H16l-9 7v-7H4a2 2 0 0 1-2-2V10a2 2 0 0 1 2-2zM39 18h4a3 3 0 0 1 3 3v12a3 3 0 0 1-3 3h-2v7l-9-7H21l3-4h11a4 4 0 0 0 4-4z"/>',
	"bulao": '<path class="f" d="M24 2C14 2 8 9 8 18c0 11 16 28 16 28s16-17 16-28c0-9-6-16-16-16z"/><path class="h" d="M16 23v-5l3-6h10l3 6v5zM18 24v2M30 24v2" stroke-width="2.6"/>',
	"siren": '<path class="f" d="M12 37V25a12 12 0 0 1 24 0v12zM7 39h34v6H7z"/><path d="M24 3v5M6 11l5 4M42 11l-5 4" stroke-width="4"/><path class="h" d="M19 27a6 6 0 0 1 5-7" stroke-width="3"/>',
	"brake": '<circle cx="24" cy="24" r="13" stroke-width="4.5"/><path d="M24 17v9M24 32v.1M7 11a22 22 0 0 0 0 26M41 11a22 22 0 0 1 0 26" stroke-width="4.5"/>',
	"nitro": '<path class="f" d="M28 2L9 28h12l-4 18 22-28H26z"/>',
	"mic on": '<rect class="f" x="17" y="4" width="14" height="25" rx="7"/><path d="M10 22a14 14 0 0 0 28 0M24 36v7M16 44h16" stroke-width="4"/>',
	"mic off": '<rect class="f" x="17" y="4" width="14" height="25" rx="7"/><path d="M10 22a14 14 0 0 0 28 0M24 36v7M16 44h16" stroke-width="4"/><path d="M8 6l33 37" stroke="#ff5a4d" stroke-width="4.5" fill="none"/>',
	"suno": '<path d="M9 29v-6a15 15 0 0 1 30 0v6" stroke-width="4.5"/><rect class="f" x="5" y="27" width="11" height="15" rx="5"/><rect class="f" x="32" y="27" width="11" height="15" rx="5"/>',
	"chup": '<path d="M9 29v-6a15 15 0 0 1 30 0v6" stroke-width="4.5"/><rect class="f" x="5" y="27" width="11" height="15" rx="5"/><rect class="f" x="32" y="27" width="11" height="15" rx="5"/><path d="M8 6l33 37" stroke="#ff5a4d" stroke-width="4.5" fill="none"/>',
}

# match ke button: ek rang ka bhara safed icon
static func hud(name: String, pixels := 128) -> Texture2D:
	if not HUD.has(name): return texture(name, pixels)
	var key := "hud%s%d" % [name, pixels]
	if not cache.has(key):
		var shape: String = HUD[name].replace('class="f"', 'fill="url(#g)" stroke="none"').replace('class="h"', 'stroke="#1b2130"')
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48"><defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="0" y2="48"><stop offset="0" stop-color="#ffffff"/><stop offset="0.45" stop-color="#ffe08a"/><stop offset="1" stop-color="#e59b14"/></linearGradient></defs><g fill="none" stroke="url(#g)" stroke-width="3" stroke-linecap="round" stroke-linejoin="round">%s</g></svg>' % shape
		var img := Image.new()
		img.load_svg_from_string(svg, pixels / 48.0)
		img.generate_mipmaps()
		cache[key] = ImageTexture.create_from_image(img)
	return cache[key]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

var count := Callable()  # nade / medkit ki ginti
var shown := -1

func _process(_delta: float) -> void:
	if label and label.text.to_lower() != kind:
		kind = label.text.to_lower()
		art = hud(kind)
		queue_redraw()
	if count.is_valid() and count.call() != shown:
		shown = count.call()
		queue_redraw()

func _draw() -> void:
	if art == null: return
	var side := size.x * 0.60
	var rect := Rect2((size - Vector2(side, side)) / 2.0, Vector2(side, side))
	draw_texture_rect(art, Rect2(rect.position + Vector2(0, 2), rect.size), false, Color(0, 0, 0, 0.45))
	draw_texture_rect(art, rect, false, Color(1, 1, 1, 0.95))
	if count.is_valid():
		var at := Vector2(size.x * 0.66, size.y * 0.90)
		draw_string_outline(ThemeDB.fallback_font, at, str(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color(0, 0, 0, 0.8))
		draw_string(ThemeDB.fallback_font, at, str(shown), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
