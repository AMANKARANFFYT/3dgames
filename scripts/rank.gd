extends RefCounted
# BR Ranked: points jagah aur kill se milte hain, haarne par ghat-te bhi hain
const TIERS := [[0, "BRONZE", "38c8ff", 0], [300, "SILVER", "3df09a", 10], [800, "GOLD", "ffc83d", 20],
	[1600, "DIAMOND", "b57cff", 30], [3000, "MYTHIC GRANDMASTER", "ff7a2f", 40]]

# Naam ke saath division I, II, III (sabse upar wale rank mein division nahi)
static func full(points: int) -> String:
	var i := TIERS.find(tier(points))
	if i == TIERS.size() - 1: return TIERS[i][1]
	var step: float = (TIERS[i + 1][0] - TIERS[i][0]) / 3.0
	return "%s %s" % [TIERS[i][1], ["I", "II", "III"][clampi(int((points - TIERS[i][0]) / step), 0, 2)]]

static func tier(points: int) -> Array:
	var found: Array = TIERS[0]
	for t in TIERS:
		if points >= t[0]: found = t
	return found

static func gain(points: int, place: int, kills: int) -> int:
	var bonus := 100 if place == 1 else (60 if place <= 5 else (35 if place <= 12 else (15 if place <= 25 else 0)))
	return bonus + mini(kills, 12) * 12 - int(tier(points)[3])

# Skin: rang rank points se khulte hain [naam, rang, points]
const SKINS := [["Sona Aag", "ffd94a", 0], ["Barf", "4fd8ff", 100], ["Zehar", "7cff4a", 300], ["Gulabi", "ff4fc3", 800], ["Laava", "ff4a22", 1600]]

static func skin(game) -> Color:
	return Color(SKINS[int(game.pref("settings", "skin", 0)) % SKINS.size()][1])
