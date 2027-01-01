extends "res://scripts/ui/window.gd"
## The Tamer card: your character, progress and the eight crest slots.

const Appearance := preload("res://scripts/systems/appearance.gd")
const Aevon := preload("res://scripts/data/aevon.gd")
const Party := preload("res://scripts/data/party.gd")


func open() -> void:
	build("Tamer card", Vector2(320, 220))
	var portrait := AtlasTexture.new()
	portrait.atlas = load(Appearance.sheet_path(Appearance.load_character(), Appearance.load_outfit()))
	portrait.region = Rect2(Vector2.ZERO, Appearance.FRAME_SIZE)
	Style.panel(body, Rect2(12, 10, 96, 130), Style.TILE, 2)
	Style.picture(body, portrait, Rect2(12, 14, 96, 120))

	var caught := 0
	for key in Party.codex():
		if int(Party.codex()[key]) == 2:
			caught += 1
	var seconds := int(GameState.get_story_flag("play_seconds", 0.0))
	var team := Party.members()
	var partner := "None yet"
	if not team.is_empty():
		partner = "%s  Lv%d" % [Aevon.display_name(team[0]), int(team[0]["level"])]

	Style.label(body, "TAMER", Rect2(122, 10, 180, 22), 15)
	Style.panel(body, Rect2(122, 34, 186, 2), Style.BLUE)
	var lines: Array = [
		["Partner", partner],
		["Codex", "%d seen, %d caught" % [Party.codex().size(), caught]],
		["Aevons", str(team.size() + Party.box().size())],
		["Time played", "%d:%02d" % [seconds / 3600, seconds / 60 % 60]],
	]
	var y := 44.0
	for line in lines:
		Style.label(body, str(line[0]), Rect2(122, y, 80, 18), 8, Style.MUTED)
		Style.label(body, str(line[1]), Rect2(200, y, 112, 18), 8)
		y += 22.0

	Style.label(body, "CRESTS", Rect2(12, 146, 100, 14), 8, Style.MUTED)
	for i in 8:
		var slot := Style.panel(body, Rect2(12 + i * 37, 162, 32, 28), Style.TILE)
		Style.label(slot, str(i + 1), Rect2(0, 0, 32, 28), 9, Color(1, 1, 1, 0.2), HORIZONTAL_ALIGNMENT_CENTER)
