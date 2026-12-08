class_name PieceDef
extends Resource
## One hand-made piece: a small arrangement you designed, which the generator
## only chooses and places. One `.tres` per piece in `content/pieces/`.
##
## `rows` is the piece drawn in text, one string per row, all the same length:
##   `#`  a solid cell of the piece (blocks walking)
##   `.`  ground the piece keeps clear (no plants, no water)
##   `D`  the door: the cell the trail must reach. Exactly one.
##   ` `  not part of the piece
##
## In a real game the body would be a sprite or a scene. Set `texture` and it
## is drawn once at the piece's top-left cell instead of the placeholder cells.

@export var id: StringName = &""
@export var rows: PackedStringArray = PackedStringArray()
## A landmark is never drawn by a theme: the world map places it.
@export var landmark: bool = false
## The placeholder colour of the piece's solid cells.
@export var color: Color = Color(0.6, 0.6, 0.6)
## Optional art for the whole piece.
@export var texture: Texture2D


func size() -> Vector2i:
	return Vector2i(rows[0].length() if not rows.is_empty() else 0, rows.size())


## The door's cell inside the piece, or (-1, -1).
func door() -> Vector2i:
	for y in rows.size():
		var x := rows[y].find("D")
		if x >= 0:
			return Vector2i(x, y)
	return Vector2i(-1, -1)


## What is wrong with this piece, as sentences; empty when it is fine.
func problems() -> Array[String]:
	var out: Array[String] = []
	if rows.is_empty():
		return ["piece '%s' has no rows" % id]
	var doors := 0
	for row in rows:
		if row.length() != rows[0].length():
			out.append("piece '%s' has rows of different lengths" % id)
		doors += row.count("D")
		for ch in row:
			if not ch in "#.D ":
				out.append("piece '%s' uses the unknown cell '%s'" % [id, ch])
	if doors != 1:
		out.append("piece '%s' needs exactly one door (D), it has %d" % [id, doors])
	return out
