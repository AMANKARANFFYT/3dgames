extends RefCounted
# BR Ranked: points jagah aur kill se milte hain, haarne par ghat-te bhi hain
const TIERS := [[0, "KANSA", "d98a4e", 0], [300, "CHANDI", "cfd8ea", 10], [800, "SONA", "ffc83d", 20],
	[1600, "HEERA", "35e0d6", 30], [3000, "USTAD", "ff4b3e", 40]]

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
