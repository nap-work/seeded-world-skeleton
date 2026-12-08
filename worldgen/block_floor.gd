class_name BlockFloor
extends RefCounted
## The plain fallback, for a block whose every try failed: straight walls,
## bare ground, a straight path from each exit to the middle. Nothing here is
## random, so it cannot fail. It is not pretty, but the game never refuses to
## let the player in.

static func build(frame: BlockFrame, notes: Array[String]) -> Block:
	var block := Block.create(frame)
	block.fallback = true
	block.notes = notes
	KeepExits.run(block)
	for side in WorldMap.SIDES:
		for i in (block.w if side % 2 == 0 else block.h):
			for d in ShapeWalls.DEPTH:
				var x := i if side % 2 == 0 else (d if side == WorldMap.Side.WEST else block.w - 1 - d)
				var y := (d if side == WorldMap.Side.NORTH else block.h - 1 - d) if side % 2 == 0 else i
				ShapeWalls._wall(block, x, y, side)
	var middle := Vector2i(block.w / 2, block.h / 2)
	for exit in block.targets:
		var corner := Vector2i(exit.x, middle.y) if exit.y == 0 or exit.y == block.h - 1 else Vector2i(middle.x, exit.y)
		_path(block, exit, corner)
		_path(block, corner, middle)
	return block


static func _path(block: Block, from: Vector2i, to: Vector2i) -> void:
	var step := (to - from).sign()
	var at := from
	while true:
		block.ground[at.y * block.w + at.x] = Block.DIRT
		block.solid[at.y * block.w + at.x] = 0
		block.props[at.y * block.w + at.x] = 0
		if at == to:
			break
		at += step
