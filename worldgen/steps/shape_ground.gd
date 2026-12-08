class_name ShapeGround
extends RefCounted
## Step 4. The ground: ponds, rock outcrops, then a trail that joins every
## exit to every piece's door.
##
## The outcrops are the honest source of failure in this example: they are
## scattered without looking, so now and then one seals a door. The trail then
## finds no way, the validator says so, and the block is built again with new
## dice.

static func run(block: Block, content: Content, world_seed: int, stream: String) -> void:
	var noise_seed := Streams.seed_for(world_seed, stream)
	var theme := content.themes[block.frame.theme] as ThemeRecipe
	for y in block.h:
		for x in block.w:
			var cell := y * block.w + x
			if block.keep[cell] == 1 or block.solid[cell] == 1:
				continue
			if Streams.noise(noise_seed, x, y, 7, 1) > 1.0 - theme.pond_share:
				block.ground[cell] = Block.WATER
			elif Streams.noise(noise_seed, x, y, 4, 2) > 1.0 - theme.outcrop_share:
				block.solid[cell] = 1
				block.set_prop(x, y, &"wall_rock")
	_lay_trail(block, noise_seed)
	_dry_the_banks(block)


# Grows one trail network: the first target is the start, and every other
# target walks to the nearest cell already on the trail.
static func _lay_trail(block: Block, cost_seed: int) -> void:
	if block.targets.is_empty():
		return
	var trail := PackedByteArray()
	trail.resize(block.w * block.h)
	_tread(block, trail, block.targets[0])
	for i in range(1, block.targets.size()):
		var path := Paths.to_nearest(block, block.targets[i], trail, cost_seed)
		if path.is_empty():
			block.notes.append("no trail could reach (%d, %d)" % [block.targets[i].x, block.targets[i].y])
		for cell in path:
			_tread(block, trail, cell)


# One trail cell: dirt, kept open, two cells wide where there is room.
static func _tread(block: Block, trail: PackedByteArray, at: Vector2i) -> void:
	trail[at.y * block.w + at.x] = 1
	for cell: Vector2i in [at, at + Vector2i(1, 0), at + Vector2i(0, 1)]:
		if block.inside(cell.x, cell.y) and block.solid[cell.y * block.w + cell.x] == 0:
			block.ground[cell.y * block.w + cell.x] = Block.DIRT
			block.keep[cell.y * block.w + cell.x] = 1


# Dirt and water never touch: a strip of grass is left between them, so the
# tileset only needs "dirt in grass" and "water in grass", not every pair.
static func _dry_the_banks(block: Block) -> void:
	for y in block.h:
		for x in block.w:
			if block.ground[y * block.w + x] != Block.DIRT:
				continue
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var nx: int = x + dx
					var ny: int = y + dy
					if block.inside(nx, ny) and block.ground[ny * block.w + nx] == Block.WATER \
							and block.solid[ny * block.w + nx] == 0:
						block.ground[ny * block.w + nx] = Block.GRASS
