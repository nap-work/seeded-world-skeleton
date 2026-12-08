class_name BlockValidator
extends RefCounted
## The check every block passes before anyone sees it: starting from the
## first target, can you walk to every other exit and every piece's door?
##
## It knows nothing about how the block was made. It only reads the finished
## arrays, so it also catches mistakes in steps that do not exist yet.


## What is wrong with `block`, as one sentence; empty when it passes.
static func check(block: Block) -> String:
	if block.targets.is_empty():
		return ""
	var seen := Paths.reach(block, block.targets[0])
	for target in block.targets:
		if seen[target.y * block.w + target.x] == 0:
			return "(%d, %d) cannot be reached from (%d, %d)" \
					% [target.x, target.y, block.targets[0].x, block.targets[0].y]
	return ""
