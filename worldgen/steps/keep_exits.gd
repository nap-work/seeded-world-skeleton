class_name KeepExits
extends RefCounted
## Step 1. The map promised exits, so their ground is reserved before anything
## else is drawn. No later step may put a wall, water or a plant on a kept
## cell, which is why a promise made by the map cannot be broken by a tree.

## How far the reserved gap reaches into the block. Deeper than any wall.
const DEPTH: int = 4


static func run(block: Block) -> void:
	for side in WorldMap.SIDES:
		var exit := block.frame.exits[side]
		if exit == WorldMap.NO_EXIT:
			continue
		block.targets.append(exit)
		var inward := -WorldMap.STEP[side]
		var across := Vector2i(absi(inward.y), absi(inward.x))
		for depth in DEPTH:
			for off in [-1, 0, 1]:
				var cell: Vector2i = exit + inward * depth + across * off
				if block.inside(cell.x, cell.y):
					block.keep[cell.y * block.w + cell.x] = 1
