class_name World
extends RefCounted
## A world: the map, made at once, and its blocks, each made the first time
## someone asks for it. A nine by nine world is built one block at a time, and
## most of it may never be built at all.

var world_seed: int = 0
var content: Content
var map: WorldMap
var hooks: Dictionary = {}
var _blocks: Dictionary = {}


static func create(seed_in: int, content_in: Content, size: int = 9,
		block_size: Vector2i = Vector2i(48, 32)) -> World:
	var world := World.new()
	world.world_seed = seed_in
	world.content = content_in
	world.map = WorldMap.generate(seed_in, content_in, size, block_size)
	return world


func is_built(coord: Vector2i) -> bool:
	return _blocks.has(coord)


## The block at `coord`, built now if this is the first visit.
func block_at(coord: Vector2i) -> Block:
	if not _blocks.has(coord):
		_blocks[coord] = BlockGenerator.generate(BlockFrame.from_map(map, content, coord), content, world_seed, hooks)
	return _blocks[coord]


## Throws a built block away, so the next visit builds it again.
func forget(coord: Vector2i) -> void:
	_blocks.erase(coord)
