class_name BlockPainter
extends RefCounted
## Turns a block's arrays into one picture. It is the only code that knows
## about art, and it only reads the block.
##
## For a real game you would feed the same choices into TileMapLayers instead
## of one image: the base ground on one layer, each `GroundPair` on a layer of
## its own shifted half a tile, the props on a y-sorted layer.

var _tileset: TilesetConfig
var _content: Content
var _base: Image
var _pairs: Array[Image] = []
var _props: Dictionary = {}


func _init(content: Content) -> void:
	_content = content
	_tileset = content.tileset
	var tile := _tileset.tile_size
	if _tileset.base_texture != null:
		_base = _rgba(_tileset.base_texture.get_image())
	for pair in _tileset.pairs:
		_pairs.append(_rgba(pair.texture.get_image()) if pair.texture != null
				else PlaceholderArt.pair_sheet(pair.color, tile))


## The picture of `block`, `(w + 1) x (h + 1)` tiles big: the ground is drawn
## on the shifted grid, so the logic cell (0, 0) starts half a tile in.
## Show it at `-tile_size / 2` and it lines up with the logic grid.
func paint(block: Block) -> Image:
	var tile := _tileset.tile_size
	var image := Image.create_empty((block.w + 1) * tile, (block.h + 1) * tile, false, Image.FORMAT_RGBA8)
	_paint_base(image, block, tile)
	for i in _tileset.pairs.size():
		var pair := _tileset.pairs[i]
		var ground_id := Block.GROUNDS.find(pair.inside)
		for cy in block.h + 1:
			for cx in block.w + 1:
				var mask := DualGrid.mask_at(block.ground, block.w, block.h, cx, cy, ground_id)
				if mask == 0:
					continue
				var cell: Vector2i = (pair.origin + DualGrid.LAYOUT[mask]) * tile
				image.blend_rect(_pairs[i], Rect2i(cell, Vector2i(tile, tile)), Vector2i(cx, cy) * tile)
	var half := Vector2i(tile, tile) / 2
	# Top to bottom, so a tall sprite overlaps the row above it.
	for y in block.h:
		for x in block.w:
			var id := block.prop_at(x, y)
			if id == &"" or _piece_has_texture(id):
				continue
			var sprite := _prop_image(id)
			var at := Vector2i(x, y) * tile + half + Vector2i((tile - sprite.get_width()) / 2, tile - sprite.get_height())
			image.blend_rect(sprite, Rect2i(Vector2i.ZERO, sprite.get_size()), at)
	for placed in block.pieces:
		var piece := _content.pieces[placed["id"]] as PieceDef
		if piece.texture != null:
			var sprite := _rgba(piece.texture.get_image())
			image.blend_rect(sprite, Rect2i(Vector2i.ZERO, sprite.get_size()), (placed["at"] as Vector2i) * tile + half)
	return image


func _paint_base(image: Image, block: Block, tile: int) -> void:
	if _base == null:
		image.fill(_tileset.base_color)
		return
	var variants := maxi(1, _base.get_width() / tile)
	for cy in block.h + 1:
		for cx in block.w + 1:
			var pick := Streams.cell_hash(block.frame.coord.x * 1000 + block.frame.coord.y, cx, cy) % variants
			image.blit_rect(_base, Rect2i(pick * tile, 0, tile, tile), Vector2i(cx, cy) * tile)


func _piece_has_texture(id: StringName) -> bool:
	return _content.pieces.has(id) and (_content.pieces[id] as PieceDef).texture != null


func _prop_image(id: StringName) -> Image:
	if _props.has(id):
		return _props[id]
	var tile := _tileset.tile_size
	var art := _tileset.prop(id)
	var image: Image
	if art != null and art.texture != null:
		var sheet := _rgba(art.texture.get_image())
		image = sheet.get_region(art.region) if art.region.has_area() else sheet
	elif art != null:
		image = PlaceholderArt.prop(art.color, art.shape, tile)
	elif _content.pieces.has(id):
		image = PlaceholderArt.prop((_content.pieces[id] as PieceDef).color, &"block", tile)
	else:
		image = PlaceholderArt.prop(Color.MAGENTA, &"block", tile)
	_props[id] = image
	return image


static func _rgba(image: Image) -> Image:
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	return image
