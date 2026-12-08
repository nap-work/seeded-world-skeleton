class_name Content
extends RefCounted
## Everything the generator reads that a person made: themes, pieces and the
## tileset. Loaded once, then passed to the generator as a plain value, so the
## generator itself never touches the disk.

var themes: Dictionary = {}
var pieces: Dictionary = {}
var tileset: TilesetConfig
## How many times a block is built again with new dice before the fallback.
var retry_max: int = 3


## Reads every `.tres` in `dir/themes` and `dir/pieces`, and `dir/tileset.tres`.
static func load_from(dir: String = "res://content") -> Content:
	var content := Content.new()
	for path in _resources_in(dir + "/themes"):
		var theme := load(path) as ThemeRecipe
		if theme != null:
			content.themes[theme.id] = theme
	for path in _resources_in(dir + "/pieces"):
		var piece := load(path) as PieceDef
		if piece != null:
			content.pieces[piece.id] = piece
	content.tileset = load(dir + "/tileset.tres") as TilesetConfig
	if content.tileset == null:
		content.tileset = TilesetConfig.new()
	return content


## Theme id to its map weight.
func theme_weights() -> Dictionary:
	var out: Dictionary = {}
	for id: StringName in themes:
		out[String(id)] = (themes[id] as ThemeRecipe).map_weight
	return out


## The ids of the landmark pieces, sorted.
func landmark_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in pieces:
		if (pieces[id] as PieceDef).landmark:
			out.append(id)
	out.sort()
	return out


## Content mistakes, as sentences. Check once at start-up: a generator that
## meets a broken piece half way through a block has nothing good to do.
func problems() -> Array[String]:
	var out: Array[String] = []
	if themes.is_empty():
		out.append("no themes found")
	for id: StringName in pieces:
		out.append_array((pieces[id] as PieceDef).problems())
	for id: StringName in themes:
		var theme := themes[id] as ThemeRecipe
		for piece_id: Variant in theme.pieces:
			if not pieces.has(StringName(piece_id)):
				out.append("theme '%s' names the unknown piece '%s'" % [id, piece_id])
			elif (pieces[StringName(piece_id)] as PieceDef).landmark:
				out.append("theme '%s' lists the landmark '%s'; the map places landmarks" % [id, piece_id])
		if theme.piece_count.x > theme.piece_count.y:
			out.append("theme '%s' asks for more pieces at least than at most" % id)
	return out


static func _resources_in(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file in ResourceLoader.list_directory(dir):
		if file.ends_with(".tres"):
			out.append(dir + "/" + file)
	out.sort()
	return out
