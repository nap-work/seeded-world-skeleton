class_name ScatterPlants
extends RefCounted
## Step 5. Every free tile rolls the dice. Trees, rocks and bushes are spread
## evenly by share; grass grows in patches. Nothing grows on a kept cell, so
## the trail stays open.
##
## Each tile's roll is a hash of its own position (`Streams.cell_unit`), not
## the next number of a sequence, so the tiles can be visited in any order.

## The plant props that block walking.
const BLOCKING: Array[StringName] = [&"tree", &"rock"]


static func run(block: Block, content: Content, world_seed: int, stream: String) -> void:
	var roll_seed := Streams.seed_for(world_seed, stream)
	var theme := content.themes[block.frame.theme] as ThemeRecipe
	var kinds := theme.plants.keys()
	kinds.sort()
	for y in block.h:
		for x in block.w:
			var cell := y * block.w + x
			if block.keep[cell] == 1 or block.solid[cell] == 1 or block.ground[cell] == Block.WATER:
				continue
			var roll := Streams.cell_unit(roll_seed, x, y)
			var planted := false
			for kind: Variant in kinds:
				roll -= float(theme.plants[kind])
				if roll < 0.0:
					block.set_prop(x, y, StringName(kind))
					if BLOCKING.has(StringName(kind)):
						block.solid[cell] = 1
					planted = true
					break
			if not planted and Streams.noise(roll_seed, x, y, 5, 1) > 0.5 \
					and Streams.cell_unit(roll_seed, x, y, 2) < theme.grass_share:
				block.set_prop(x, y, &"grass")
				planted = true
			if planted:
				block.plant_count += 1
