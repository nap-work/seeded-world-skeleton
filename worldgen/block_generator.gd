class_name BlockGenerator
extends RefCounted
## Layer two: builds one block from its contract.
##
## The order is fixed and it matters:
##   1. KeepExits     reserve what the map promised
##   2. PlacePieces   choose hand-made pieces and where they stand
##   3. ShapeWalls    walls round the edge, a gap at every exit
##   4. ShapeGround   ponds, outcrops, and a trail joining everything
##   5. ScatterPlants every free tile rolls the dice
##   then BlockValidator checks the result.
##
## Steps 1 and 2 run once. Steps 3 to 5 are a "try": if the check fails, the
## block goes back to how step 2 left it and they run again on the next try's
## streams. When every try has failed the block takes the plain fallback.
##
## `generate` reads only its arguments. It keeps no state and touches no
## scene, so it can run on any thread, and the same arguments always give the
## same block.

## Test hook: fail the check on this many tries, to watch a retry or the
## fallback happen.
const HOOK_FAIL_TRIES: String = "fail_tries"


static func generate(frame: BlockFrame, content: Content, world_seed: int, hooks: Dictionary = {}) -> Block:
	var started := Time.get_ticks_usec()
	var name := "block/%d,%d" % [frame.coord.x, frame.coord.y]
	var block := Block.create(frame)
	KeepExits.run(block)
	PlacePieces.run(block, content, world_seed, name + "/pieces")
	var saved := block.snapshot()
	for n in content.retry_max + 1:
		if n > 0:
			block.restore(saved)
		block.tries = n
		var stream := "%s/try/%d" % [name, n]
		ShapeWalls.run(block, world_seed, stream + "/walls")
		ShapeGround.run(block, content, world_seed, stream + "/ground")
		ScatterPlants.run(block, content, world_seed, stream + "/plants")
		var wrong := BlockValidator.check(block)
		if n < int(hooks.get(HOOK_FAIL_TRIES, 0)):
			wrong = "forced to fail by the test hook"
		if wrong.is_empty():
			block.build_usec = Time.get_ticks_usec() - started
			return block
		block.notes.append("try %d failed: %s" % [n + 1, wrong])
	block = BlockFloor.build(frame, block.notes)
	block.tries = content.retry_max
	assert(BlockValidator.check(block).is_empty(), "the fallback block must always pass")
	block.build_usec = Time.get_ticks_usec() - started
	return block
