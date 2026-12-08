extends SceneTree
## The claims the README makes, checked. Run from the project folder:
##   godot --headless --import
##   godot --headless -s tests/run_tests.gd

var _failed := 0


func _init() -> void:
	var content := Content.load_from()
	_check(content.problems().is_empty(), "the example content has no mistakes: %s" % [content.problems()])
	_same_seed_same_world(content)
	_every_block_can_be_reached(content)
	_neighbours_agree(content)
	_any_order(content)
	_every_block_passes(content)
	_retry_and_fallback(content)
	_own_dice(content)
	_all_masks_have_a_tile()
	print("FAILED: %d" % _failed if _failed > 0 else "ALL PASSED")
	quit(1 if _failed > 0 else 0)


func _same_seed_same_world(content: Content) -> void:
	var a := World.create(7, content)
	var b := World.create(7, content)
	var c := World.create(8, content)
	_check(_map_print(a.map) == _map_print(b.map), "the same seed gives the same map")
	_check(_map_print(a.map) != _map_print(c.map), "another seed gives another map")
	var at := a.map.spawn
	_check(a.block_at(at).fingerprint() == b.block_at(at).fingerprint(), "the same seed gives the same block")


func _every_block_can_be_reached(content: Content) -> void:
	for world_seed in range(1, 21):
		var map := WorldMap.generate(world_seed, content)
		_check(not map.distances_from(map.spawn).has(-1), "seed %d: every block can be walked to" % world_seed, true)
	print("ok   20 maps: every block can be walked to from the spawn")


func _neighbours_agree(content: Content) -> void:
	var map := WorldMap.generate(7, content)
	var open := 0
	for y in map.size:
		for x in map.size:
			var at := Vector2i(x, y)
			for side: int in [WorldMap.Side.EAST, WorldMap.Side.SOUTH]:
				var other := at + WorldMap.STEP[side]
				if not map.in_bounds(other):
					continue
				var mine := map.exit_cell(at, side)
				var theirs := map.exit_cell(other, (side + 2) % 4)
				if mine == WorldMap.NO_EXIT:
					_check(theirs == WorldMap.NO_EXIT, "a closed border is closed on both sides", true)
					continue
				open += 1
				var lined_up := mine.y == theirs.y if side == WorldMap.Side.EAST else mine.x == theirs.x
				_check(lined_up, "exit %s of %s lines up with its neighbour's" % [mine, at], true)
				var a := BlockFrame.from_map(map, content, at)
				var b := BlockFrame.from_map(map, content, other)
				_check(a.walls[side] == b.walls[(side + 2) % 4], "both blocks show the same wall on a shared border", true)
	print("ok   %d open borders line up on both sides" % open)


func _any_order(content: Content) -> void:
	var alone := World.create(7, content)
	var after := World.create(7, content)
	var target := Vector2i(4, 4)
	for y in after.map.size:
		for x in after.map.size:
			after.block_at(Vector2i(after.map.size - 1 - x, after.map.size - 1 - y))
	_check(alone.block_at(target).fingerprint() == after.block_at(target).fingerprint(),
			"a block built alone equals the same block built last")


func _every_block_passes(content: Content) -> void:
	var blocks := 0
	var retried := 0
	var floored := 0
	var plants := 0
	var usec := 0
	for world_seed in range(1, 6):
		var world := World.create(world_seed, content)
		for y in world.map.size:
			for x in world.map.size:
				var block := world.block_at(Vector2i(x, y))
				blocks += 1
				plants += block.plant_count
				usec += block.build_usec
				retried += 1 if block.tries > 0 and not block.fallback else 0
				floored += 1 if block.fallback else 0
				_check(BlockValidator.check(block).is_empty(), "seed %d block %s passes the check" % [world_seed, Vector2i(x, y)], true)
				for target in block.targets:
					_check(block.walkable(target.x, target.y), "a target is walkable", true)
	print("ok   %d blocks pass; %d needed another try, %d took the fallback; %d plants; %.1f ms a block"
			% [blocks, retried, floored, plants, usec / 1000.0 / blocks])


func _retry_and_fallback(content: Content) -> void:
	var map := WorldMap.generate(7, content)
	var frame := BlockFrame.from_map(map, content, map.spawn)
	var first := BlockGenerator.generate(frame, content, 7)
	var second := BlockGenerator.generate(frame, content, 7, {BlockGenerator.HOOK_FAIL_TRIES: 1})
	var none := BlockGenerator.generate(frame, content, 7, {BlockGenerator.HOOK_FAIL_TRIES: 99})
	_check(second.tries == first.tries + 1 or second.fallback, "a failed try is built again")
	_check(second.pieces == first.pieces, "a retry keeps the pieces where they were")
	_check(second.fingerprint() != first.fingerprint(), "a retry rolls new dice")
	_check(none.fallback and BlockValidator.check(none).is_empty(), "when every try fails, the fallback still lets you through")


func _own_dice(content: Content) -> void:
	var map := WorldMap.generate(7, content)
	var frame := BlockFrame.from_map(map, content, map.spawn)
	var before := BlockGenerator.generate(frame, content, 7)
	var theme := content.themes[frame.theme] as ThemeRecipe
	var kept := theme.plants
	theme.plants = {"bush": 0.2}
	var after := BlockGenerator.generate(frame, content, 7)
	theme.plants = kept
	_check(before.plant_count != after.plant_count, "changing the plants changes the plants")
	_check(before.ground == after.ground and before.pieces == after.pieces,
			"changing the plants does not move the ground, the trail or a piece")


func _all_masks_have_a_tile() -> void:
	var missing := 0
	for mask in range(1, 16):
		missing += 0 if DualGrid.LAYOUT.has(mask) else 1
	_check(missing == 0 and DualGrid.LAYOUT.size() == 15, "all 15 ground cases have a tile")


func _map_print(map: WorldMap) -> int:
	return hash([map.coast_side, map.district_of, map.district_theme, map.edge_east, map.edge_south,
			map.spawn, map.danger, map.landmarks])


func _check(ok: bool, what: String, quiet: bool = false) -> void:
	if not ok:
		_failed += 1
		print("FAIL " + what)
	elif not quiet:
		print("ok   " + what)
