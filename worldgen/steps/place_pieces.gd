class_name PlacePieces
extends RefCounted
## Step 2. Chooses hand-made pieces and where they stand. A person designed
## every piece; the generator only decides which, and where. Runs once per
## block: a retry keeps the pieces and rolls only the shape around them.

## Pieces stay this far from the block's edge, clear of walls and exits.
const MARGIN: int = 6
const PLACE_TRIES: int = 40


static func run(block: Block, content: Content, world_seed: int, stream: String) -> void:
	var rng := Streams.rng(world_seed, stream)
	var theme := content.themes[block.frame.theme] as ThemeRecipe
	var wanted: Array[StringName] = []
	if block.frame.landmark != &"":
		wanted.append(block.frame.landmark)
	if not theme.pieces.is_empty():
		for i in rng.randi_range(theme.piece_count.x, theme.piece_count.y):
			wanted.append(StringName(Streams.pick_weighted(rng, theme.pieces)))
	for id in wanted:
		var piece := content.pieces.get(id) as PieceDef
		if piece == null or not _place(block, piece, rng):
			block.notes.append("no room for the piece '%s'" % id)


static func _place(block: Block, piece: PieceDef, rng: RandomNumberGenerator) -> bool:
	var size := piece.size()
	var room := Vector2i(block.w, block.h) - size - Vector2i(MARGIN, MARGIN) * 2
	if room.x < 0 or room.y < 0:
		return false
	for attempt in PLACE_TRIES:
		var at := Vector2i(MARGIN + rng.randi_range(0, room.x), MARGIN + rng.randi_range(0, room.y))
		if _free(block, Rect2i(at, size).grow(1)):
			_stamp(block, piece, at)
			return true
	return false


static func _free(block: Block, rect: Rect2i) -> bool:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if block.keep[y * block.w + x] == 1:
				return false
	return true


static func _stamp(block: Block, piece: PieceDef, at: Vector2i) -> void:
	for y in piece.rows.size():
		for x in piece.rows[y].length():
			var ch := piece.rows[y][x]
			if ch == " ":
				continue
			var cell := (at.y + y) * block.w + at.x + x
			block.keep[cell] = 1
			if ch == "#":
				block.solid[cell] = 1
				block.set_prop(at.x + x, at.y + y, piece.id)
			elif ch == "D":
				block.targets.append(at + Vector2i(x, y))
	block.pieces.append({"id": piece.id, "at": at})
