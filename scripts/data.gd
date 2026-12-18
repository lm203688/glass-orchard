extends RefCounted
## Static content for Hidden Ones: The Glass Orchard.
## Pure data only: no nodes, no file access.

const BOARD_W := 8
const BOARD_H := 8
const CELL_COUNT := 64
const LEVELS_PER_CHAPTER := 5

const TILE_ORDER := ["glass", "leaf", "berry", "dew", "bloom", "bark"]
const TILES := {
	"glass": {"name": "Glass Pear", "short": "PEAR", "color": Color(0.48, 0.82, 0.74), "dark": Color(0.16, 0.42, 0.38)},
	"leaf": {"name": "Mint Leaf", "short": "LEAF", "color": Color(0.50, 0.72, 0.44), "dark": Color(0.18, 0.38, 0.20)},
	"berry": {"name": "Amber Berry", "short": "BERRY", "color": Color(0.88, 0.55, 0.35), "dark": Color(0.48, 0.24, 0.16)},
	"dew": {"name": "Dew Drop", "short": "DEW", "color": Color(0.48, 0.74, 0.88), "dark": Color(0.16, 0.34, 0.50)},
	"bloom": {"name": "White Bloom", "short": "BLOOM", "color": Color(0.90, 0.84, 0.72), "dark": Color(0.48, 0.40, 0.30)},
	"bark": {"name": "Bark Knot", "short": "BARK", "color": Color(0.68, 0.52, 0.38), "dark": Color(0.36, 0.24, 0.16)},
}

const CHARACTERS := {
	"mara": {
		"name": "MARA FINCH", "role": "Botanical illustrator",
		"coat": Color(0.34, 0.48, 0.36), "skin": Color(0.88, 0.72, 0.58),
		"hair": Color(0.24, 0.16, 0.11), "accent": Color(0.66, 0.84, 0.62),
	},
	"nell": {
		"name": "NELL VOSS", "role": "Owner of Hollowmere",
		"coat": Color(0.38, 0.22, 0.32), "skin": Color(0.86, 0.71, 0.60),
		"hair": Color(0.78, 0.78, 0.74), "accent": Color(0.88, 0.72, 0.36),
	},
	"tomas": {
		"name": "TOMAS ROOK", "role": "Groundskeeper",
		"coat": Color(0.30, 0.36, 0.24), "skin": Color(0.67, 0.49, 0.35),
		"hair": Color(0.16, 0.13, 0.10), "accent": Color(0.78, 0.66, 0.42),
	},
	"elias": {
		"name": "ELIAS FINCH", "role": "Missing, eight years",
		"coat": Color(0.26, 0.36, 0.44), "skin": Color(0.86, 0.72, 0.58),
		"hair": Color(0.44, 0.34, 0.24), "accent": Color(0.72, 0.86, 0.90),
	},
}

const ENDINGS := {
	"open": {
		"title": "THE ORCHARD OPENS",
		"sub": "The whole town breathes the glass dust at dawn.",
		"body": "Mara opens every pane. The glass orchard wakes together, row after row, and the memory it kept gives itself back to the valley. Elias is not returned to her — but his last ledger is read aloud in the square, and the families he shielded finally learn what the fire bought. Hollowmere plants new trees in the oldest beds.",
	},
	"sealed": {
		"title": "THE ORCHARD SLEEPS",
		"sub": "Some truths are tended best behind glass.",
		"body": "Mara closes the last latch and lets the house keep its secret. The orchard grows quietly under one roof, tended by Tomas and watched by Nell. She leaves her brother's final page in the seed archive for whoever comes next — and tells the town only that the fire is out. Some mornings, a little breath of green still crosses the cliff road.",
	},
}

const CHAPTERS := [
	{
		"num": "I", "title": "The Locked Pane", "room": "West Glasshouse · Rain",
		"sky_top": Color(0.045, 0.075, 0.095), "sky_bot": Color(0.10, 0.16, 0.18),
		"accent": Color(0.86, 0.72, 0.42), "tint": Color(0.52, 0.74, 0.70),
		"intro": [
			["mara", "Hollowmere still smells of wet ash and lemon leaves. Eight years, and the gate remembers my hand."],
			["nell", "The west glasshouse has been sealed since the fire. Restore it by Friday and the orchard is yours to keep open."],
			["mara", "And if I ask what happened to my brother inside these walls?"],
			["nell", "Then you had better clear enough glass to let the light in."],
		],
		"levels": [
			{"name": "A Latch Under Rain", "moves": 22, "goals": {"glass": 6, "leaf": 6}, "line": ["mara", "The first latch is buried under glass pears and mint. Clear a path along the frame."]},
			{"name": "The West Bed", "moves": 22, "goals": {"leaf": 8, "berry": 6}, "line": ["tomas", "That bed was Elias's favourite. He grafted every mint leaf himself."]},
			{"name": "Cracked Ribs", "moves": 22, "goals": {"glass": 8, "berry": 6}, "line": ["mara", "Four ribs split in the storm. The rain has been feeding the glass ever since."]},
			{"name": "The Dew Line", "moves": 23, "goals": {"dew": 8, "leaf": 6}, "line": ["nell", "Careful with the dew line. The whole east wall drains through it."]},
			{"name": "The First Pane", "moves": 24, "goals": {"glass": 8, "dew": 8}, "line": ["mara", "One clean pane. Under the grime, someone scratched a date — the night of the fire."]},
		],
		"choice": {
			"prompt": "A brass key sits on Nell's ring. The pane's old lock has been forced once already.",
			"left": {"id": "open", "label": "PRY THE PANE", "desc": "Use the blade. You will see what Nell keeps behind it."},
			"right": {"id": "seal", "label": "USE HER KEY", "desc": "Keep her trust, and the door stays closed a little longer."},
		},
		"outro": {
			"open": [["mara", "The lock gives. Behind the pane: a row of seed jars, every label in Elias's hand."], ["nell", "You are your brother's sister, then. He always did pick locks with a blade."]],
			"seal": [["mara", "The key turns. The glass stays shut, but the latch leaves a stain of oil on my thumb."], ["nell", "Good. Some things in this house are safer when they stay behind glass."]],
		},
	},
	{
		"num": "II", "title": "The Root Cellar", "room": "Below the Beds · Warm Earth",
		"sky_top": Color(0.07, 0.06, 0.045), "sky_bot": Color(0.16, 0.12, 0.08),
		"accent": Color(0.92, 0.68, 0.34), "tint": Color(0.66, 0.52, 0.34),
		"intro": [
			["tomas", "Mind the steps. The boiler still feeds warm air up through the orchard roots."],
			["mara", "Who kept it burning after the fire?"],
			["tomas", "Miss Nell says a glass orchard dies the night its roots go cold. So I keep it burning."],
		],
		"levels": [
			{"name": "Under the Steps", "moves": 22, "goals": {"bark": 6, "berry": 6}, "line": ["tomas", "The root grates are choked with bark knots. Pull them free."]},
			{"name": "The Warm Pipe", "moves": 22, "goals": {"bark": 8, "leaf": 6}, "line": ["mara", "This pipe runs toward the seed archive. It is warm enough to hatch eggs."]},
			{"name": "Berry Clusters", "moves": 22, "goals": {"berry": 8, "dew": 6}, "line": ["tomas", "Amber berries grow down here out of season. They were not here before the fire."]},
			{"name": "The Root Knot", "moves": 24, "goals": {"leaf": 8, "bark": 8}, "line": ["mara", "The old root has grown through a brick arch. Someone cut these bricks loose by hand."]},
			{"name": "The Boiler Door", "moves": 24, "goals": {"berry": 8, "bloom": 8}, "line": ["tomas", "Behind the boiler there is a second door. I have never had a key."]},
		],
		"choice": {
			"prompt": "The warm pipe bends toward a narrow passage. Tomas waits at the top of the stairs.",
			"left": {"id": "open", "label": "FOLLOW THE WARM PIPE", "desc": "See where the heat goes, even if it leads below the house."},
			"right": {"id": "seal", "label": "KEEP TO THE PATH", "desc": "Stay on the main stair and leave the boiler's secret alone."},
		},
		"outro": {
			"open": [["mara", "The passage ends at a bricked-up window. Through a crack: a room full of glass jars, breathing."], ["tomas", "I never saw it before. I swear to you. I only ever followed the pipe to the boiler."]],
			"seal": [["mara", "I leave the pipe alone. At the top step, a wave of warm air follows me like a hand on the back."], ["tomas", "Best not to wake what the boiler keeps alive, miss."]],
		},
	},
	{
		"num": "III", "title": "The Seed Archive", "room": "Index Room · Dust and Ledger",
		"sky_top": Color(0.055, 0.075, 0.07), "sky_bot": Color(0.12, 0.16, 0.14),
		"accent": Color(0.62, 0.84, 0.66), "tint": Color(0.46, 0.68, 0.56),
		"intro": [
			["mara", "Every drawer is indexed by hand. Elias built this catalogue in a single winter."],
			["nell", "He was thorough. Too thorough. Some drawers in this room should never be opened."],
			["mara", "Then you should not have given me the key to the room."],
		],
		"levels": [
			{"name": "The Loose Index", "moves": 22, "goals": {"bloom": 6, "dew": 6}, "line": ["mara", "White blooms pressed between the index cards. Every card is dated."]},
			{"name": "Drawers Three to Nine", "moves": 22, "goals": {"leaf": 8, "bloom": 6}, "line": ["nell", "Only the empty drawers, please. Leave the sealed ones where they are."]},
			{"name": "The Rain Cards", "moves": 22, "goals": {"glass": 8, "dew": 6}, "line": ["mara", "This card says the orchard was designed to store rain — and something else."]},
			{"name": "Elias's Hand", "moves": 24, "goals": {"bloom": 8, "bark": 8}, "line": ["mara", "The ink is his. The last line reads: 'They asked me to make the roots remember.'"]},
			{"name": "The Sealed Drawer", "moves": 24, "goals": {"dew": 8, "glass": 8}, "line": ["mara", "One drawer is sealed with green wax — the same seal Nell wears at her throat."]},
		],
		"choice": {
			"prompt": "Elias's index lies open. The last page names a room that appears on no plan of the house.",
			"left": {"id": "open", "label": "READ HIS INDEX", "desc": "Turn the page. Elias left this for someone who would follow him."},
			"right": {"id": "seal", "label": "CLOSE THE DRAWER", "desc": "Put the index back. Nell is still standing in the doorway."},
		},
		"outro": {
			"open": [["mara", "The index ends with a note: 'If the bell rings twice, the orchard is awake.'"], ["nell", "He wrote that for you. I hoped he had burned it."]],
			"seal": [["mara", "The drawer slides shut. A pressed white bloom drifts out and lands on my shoe."], ["nell", "Thank you. There are still some promises in this house worth keeping."]],
		},
	},
	{
		"num": "IV", "title": "The Rain Gallery", "room": "North Walk · Etched Glass",
		"sky_top": Color(0.04, 0.07, 0.10), "sky_bot": Color(0.11, 0.17, 0.21),
		"accent": Color(0.62, 0.82, 0.90), "tint": Color(0.46, 0.66, 0.78),
		"intro": [
			["mara", "Every pane on this walk has a name scratched into the corner."],
			["tomas", "The names are the families who left Hollowmere after the fire. Miss Nell had them etched."],
			["mara", "Then why is my brother's name on the last pane twice?"],
		],
		"levels": [
			{"name": "Rainsheet", "moves": 22, "goals": {"dew": 6, "glass": 6}, "line": ["mara", "Rain runs down the inside as well as the outside here. The panes are breathing."]},
			{"name": "The First Names", "moves": 22, "goals": {"glass": 8, "berry": 6}, "line": ["tomas", "These are the orchard families. Twenty-two panes, twenty-two names."]},
			{"name": "White Reflections", "moves": 22, "goals": {"bloom": 8, "glass": 6}, "line": ["mara", "A white bloom grows behind the glass, with no soil. It turns toward my lantern."]},
			{"name": "The Cold Frame", "moves": 24, "goals": {"leaf": 8, "dew": 8}, "line": ["mara", "The vents are nailed shut. If the gallery cannot breathe, the whole house turns to steam."]},
			{"name": "The Twice-Written Name", "moves": 24, "goals": {"berry": 8, "dew": 8}, "line": ["mara", "Elias Finch, carved twice. One line fresh. Someone has opened this pane since the fire."]},
		],
		"choice": {
			"prompt": "The gallery vents are swollen shut with rain. Behind them, the etched names are beginning to cloud.",
			"left": {"id": "open", "label": "OPEN THE VENTS", "desc": "Let the rain out. The names will clear, and everyone will see them."},
			"right": {"id": "seal", "label": "SEAL THE RAIN IN", "desc": "Close the gallery. The names stay hidden behind mist."},
		},
		"outro": {
			"open": [["mara", "The vents swing wide. The mist clears from twenty-two panes — and from a twenty-third pane hidden behind them."], ["tomas", "There's another name there. Yours, miss."]],
			"seal": [["mara", "The vents stay shut. Mist crawls back over the etched names until the glass looks blank."], ["tomas", "No one will read them now. Not until someone opens this room again."]],
		},
	},
	{
		"num": "V", "title": "The Bellows Room", "room": "Furnace Hall · Ember Light",
		"sky_top": Color(0.085, 0.055, 0.04), "sky_bot": Color(0.20, 0.11, 0.06),
		"accent": Color(0.96, 0.60, 0.30), "tint": Color(0.78, 0.46, 0.28),
		"intro": [
			["mara", "This is where the fire began."],
			["tomas", "No. This is where it stopped. The bellows room was the only part of the house that burned."],
			["nell", "And the only room your brother was ever seen entering that night."],
		],
		"levels": [
			{"name": "Ash and Berry", "moves": 22, "goals": {"bark": 6, "berry": 6}, "line": ["mara", "The floor is scorched in a perfect circle. A fire that started at a single point."]},
			{"name": "The Cold Bellows", "moves": 22, "goals": {"berry": 8, "bloom": 6}, "line": ["tomas", "The bellows were cut. Someone wanted the furnace to fail."]},
			{"name": "A Box of Matches", "moves": 22, "goals": {"bark": 8, "leaf": 6}, "line": ["mara", "One matchbox, still full. Elias did not drop it."]},
			{"name": "The Iron Shutter", "moves": 24, "goals": {"bloom": 8, "dew": 8}, "line": ["mara", "Behind the shutter: a narrow stair climbing up inside the chimney wall."]},
			{"name": "What the Fire Kept", "moves": 24, "goals": {"bark": 8, "glass": 8}, "line": ["mara", "At the top: a small glass door. Warm air pushes through its seams."]},
		],
		"choice": {
			"prompt": "The town bell hangs at the mouth of the chimney stair. If it rings, the whole valley will come to look.",
			"left": {"id": "open", "label": "SOUND THE BELL", "desc": "Call the town. Let them see what Hollowmere has kept."},
			"right": {"id": "seal", "label": "KEEP IT SILENT", "desc": "Climb alone. The truth stays in the family's hands."},
		},
		"outro": {
			"open": [["mara", "The bell strikes once, then twice. Below us, windows begin to open along the cliff road."], ["tomas", "They're coming. Half the valley is coming up the hill."]],
			"seal": [["mara", "I catch the clapper before it sounds. The stair swallows the noise of my boots."], ["nell", "Quietly, then. It was always going to be quietly."]],
		},
	},
	{
		"num": "VI", "title": "The Glass Crown", "room": "The Orchard Roof · First Light",
		"sky_top": Color(0.10, 0.085, 0.12), "sky_bot": Color(0.24, 0.18, 0.22),
		"accent": Color(0.96, 0.76, 0.52), "tint": Color(0.76, 0.64, 0.58),
		"intro": [
			["mara", "The glass crown. The whole orchard is visible from here — every tree, every pane, every buried root."],
			["elias", "You took your time, Mara."],
			["mara", "You're alive."],
			["elias", "I am the thing the glass remembers. I stayed to keep the orchard from waking the whole valley."],
		],
		"levels": [
			{"name": "The Crown Walk", "moves": 23, "goals": {"glass": 7, "leaf": 6, "dew": 6}, "line": ["elias", "The crown has not been opened since the night I came up here. Be careful with the dew."]},
			{"name": "Rootlight", "moves": 24, "goals": {"leaf": 7, "berry": 7, "dew": 6}, "line": ["elias", "Every root carries a little light from the fire. When they surface, the glass learns it."]},
			{"name": "The Ledger of Names", "moves": 24, "goals": {"bloom": 7, "bark": 7, "glass": 6}, "line": ["mara", "Twenty-two families. You kept them alive by feeding the glass a memory of them."]},
			{"name": "The Last Pane", "moves": 25, "goals": {"glass": 8, "bloom": 7, "dew": 7}, "line": ["elias", "One pane left. Whatever you choose, I will finish the ledger with you."]},
			{"name": "First Light", "moves": 26, "goals": {"glass": 8, "leaf": 8, "berry": 8}, "line": ["mara", "The sun is rising. Every pane is clear. Now we decide what the orchard is for."]},
		],
		"choice": {
			"prompt": "The last pane is clear. Below, the glass orchard holds its breath.",
			"left": {"id": "open", "label": "OPEN THE ORCHARD", "desc": "Give the glass back to the valley, and the town its memories."},
			"right": {"id": "seal", "label": "SEAL IT AGAIN", "desc": "Keep the orchard asleep, and Elias's vigil unbroken."},
		},
		"outro": {
			"open": [["mara", "I lift the final latch. Light floods every pane at once."], ["elias", "Then let them remember. We were never meant to carry it alone."]],
			"seal": [["mara", "I close the latch. The orchard settles softly under the glass."], ["elias", "Then we keep it safe. Ordinary mornings are a kind of mercy too."]],
		},
	},
]

const STORE_COPY := {
	"title": "Hidden Ones: The Glass Orchard",
	"subtitle": "A greenhouse match-3 mystery",
	"tagline": "Every pane remembers who looked through it.",
}


static func chapter_count() -> int:
	return CHAPTERS.size()


static func chapter(index: int) -> Dictionary:
	return CHAPTERS[clampi(index, 0, CHAPTERS.size() - 1)]


static func level(chapter_index: int, level_index: int) -> Dictionary:
	var ch: Dictionary = chapter(chapter_index)
	var levels: Array = ch["levels"]
	return levels[clampi(level_index, 0, levels.size() - 1)]


static func speaker_name(id: String) -> String:
	if CHARACTERS.has(id):
		return CHARACTERS[id]["name"]
	return str(id).to_upper()


static func speaker_color(id: String) -> Color:
	if CHARACTERS.has(id):
		return CHARACTERS[id]["accent"]
	return Color(0.86, 0.72, 0.42)


static func tile_color(kind: String) -> Color:
	if TILES.has(kind):
		return TILES[kind]["color"]
	return Color(0.8, 0.8, 0.8)


static func tile_name(kind: String) -> String:
	if TILES.has(kind):
		return TILES[kind]["name"]
	return kind.capitalize()
