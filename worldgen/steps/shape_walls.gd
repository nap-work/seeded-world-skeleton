class_name ShapeWalls
extends RefCounted
## Step 3. Walls go up along every side, uneven so they do not look ruled,
## and never on a kept cell: that is the gap at each exit. A sea side is water
## instead of a wall.

const DEPTH: int = 2


static func run(block: Block, world_seed: int, stream: String) -> void:
	var noise_seed := Streams.seed_for(world_seed, stream)
	for side in WorldMap.SIDES:
		var inward := -WorldMap.STEP[side]
		var along_x := inward.x == 0
		var length := block.w if along_x else block.h
		for i in length:
			var depth := DEPTH
			if block.frame.sea[side]:
				depth += 1
			if Streams.noise(noise_seed, i, side * 97, 5) > 0.55:
				depth += 1
			for d in depth:
				var x := i if along_x else (d if inward.x > 0 else block.w - 1 - d)
				var y := (d if inward.y > 0 else block.h - 1 - d) if along_x else i
				_wall(block, x, y, side)


static func _wall(block: Block, x: int, y: int, side: int) -> void:
	var cell := y * block.w + x
	if block.keep[cell] == 1:
		return
	block.solid[cell] = 1
	if block.frame.sea[side]:
		block.ground[cell] = Block.WATER
		block.props[cell] = 0
	elif block.ground[cell] != Block.WATER:
		block.set_prop(x, y, block.frame.walls[side])
