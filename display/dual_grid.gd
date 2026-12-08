class_name DualGrid
extends RefCounted
## Picks ground tiles the "dual grid" way: the picture grid is shifted half a
## tile from the logic grid, so each drawn tile sits on the corner where four
## logic cells meet. A tile then only has to show which of its four corners
## are the inside ground: 16 cases, of which "none" and "all" are full tiles.
## That is why one pair of grounds needs only 15 tiles instead of 47.

## Corner bits of a mask.
const TOP_LEFT: int = 1
const TOP_RIGHT: int = 2
const BOTTOM_LEFT: int = 4
const BOTTOM_RIGHT: int = 8

## Where each mask's tile sits on a pair's sheet, in tiles. The sheet is
## 5 columns by 3 rows:
##   columns 0-2: a 3 x 3 patch of the inside ground, outside all round
##                (its centre, mask 15, is the full inside tile)
##   columns 3-4, rows 0-1: the four inner corners (inside all round, one
##                corner outside)
##   columns 3-4, row 2: the two diagonals
## Change this table if your sheets are arranged another way.
const LAYOUT: Dictionary = {
	8: Vector2i(0, 0), 12: Vector2i(1, 0), 4: Vector2i(2, 0),
	10: Vector2i(0, 1), 15: Vector2i(1, 1), 5: Vector2i(2, 1),
	2: Vector2i(0, 2), 3: Vector2i(1, 2), 1: Vector2i(2, 2),
	7: Vector2i(3, 0), 11: Vector2i(4, 0), 13: Vector2i(3, 1), 14: Vector2i(4, 1),
	6: Vector2i(3, 2), 9: Vector2i(4, 2),
}
const SHEET_TILES := Vector2i(5, 3)


## The mask of the drawn tile at corner `(cx, cy)`: the corner shared by the
## logic cells `(cx - 1, cy - 1)`, `(cx, cy - 1)`, `(cx - 1, cy)`, `(cx, cy)`.
## Cells past the edge copy the edge cell. A bit is set where the cell's
## ground is `ground_id`.
static func mask_at(ground: PackedByteArray, w: int, h: int, cx: int, cy: int, ground_id: int) -> int:
	var x0 := clampi(cx - 1, 0, w - 1)
	var x1 := clampi(cx, 0, w - 1)
	var y0 := clampi(cy - 1, 0, h - 1) * w
	var y1 := clampi(cy, 0, h - 1) * w
	var mask := 0
	if ground[y0 + x0] == ground_id:
		mask |= TOP_LEFT
	if ground[y0 + x1] == ground_id:
		mask |= TOP_RIGHT
	if ground[y1 + x0] == ground_id:
		mask |= BOTTOM_LEFT
	if ground[y1 + x1] == ground_id:
		mask |= BOTTOM_RIGHT
	return mask
