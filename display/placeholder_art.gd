class_name PlaceholderArt
extends RefCounted
## Flat stand-in pictures, drawn in code, so the example runs with no art
## files at all. Replace them by setting textures in `content/tileset.tres`.


## A 15-tile pair sheet in `DualGrid.LAYOUT`: every tile's four quarters are
## coloured `inside` or left clear, by the tile's mask.
static func pair_sheet(inside: Color, tile: int) -> Image:
	var sheet := Image.create_empty(DualGrid.SHEET_TILES.x * tile, DualGrid.SHEET_TILES.y * tile, false, Image.FORMAT_RGBA8)
	var half := tile / 2
	var shade := inside.darkened(0.08)
	for mask: int in DualGrid.LAYOUT:
		var at: Vector2i = DualGrid.LAYOUT[mask] * tile
		for corner in 4:
			if mask & (1 << corner) == 0:
				continue
			var quarter := Rect2i(at + Vector2i((corner % 2) * half, (corner / 2) * half), Vector2i(half, half))
			sheet.fill_rect(quarter, inside)
			# A darker speck, so a flat field is not one flat colour.
			sheet.set_pixelv(quarter.position + Vector2i(half / 2, half / 2), shade)
	return sheet


## One prop's placeholder: a simple shape on a clear tile.
static func prop(art_color: Color, shape: StringName, tile: int) -> Image:
	var image := Image.create_empty(tile, tile * 2 if shape == &"tall" else tile, false, Image.FORMAT_RGBA8)
	var size := image.get_size()
	match shape:
		&"round":
			_disc(image, Vector2(size.x / 2.0, size.y / 2.0), size.x * 0.42, art_color)
		&"tuft":
			for x: int in [3, 7, 11]:
				image.fill_rect(Rect2i(x * tile / 16, size.y - tile * 6 / 16, maxi(1, tile / 8), tile * 5 / 16), art_color)
		&"tall":
			image.fill_rect(Rect2i(size.x * 3 / 8, size.y * 5 / 8, size.x / 4, size.y * 3 / 8), art_color.darkened(0.45))
			_disc(image, Vector2(size.x / 2.0, size.y * 0.36), size.x * 0.48, art_color)
		_:
			image.fill_rect(Rect2i(0, 0, size.x, size.y), art_color)
			image.fill_rect(Rect2i(0, size.y - maxi(1, tile / 8), size.x, maxi(1, tile / 8)), art_color.darkened(0.25))
	return image


static func _disc(image: Image, centre: Vector2, radius: float, fill: Color) -> void:
	for y in image.get_height():
		for x in image.get_width():
			if Vector2(x + 0.5, y + 0.5).distance_to(centre) <= radius:
				image.set_pixel(x, y, fill)
