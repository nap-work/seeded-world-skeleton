class_name WorldMap
extends RefCounted
## Layer one: the small map that only makes promises.
##
## It holds no tiles. For every block it knows the district, which sides are
## open, where each exit sits, how dangerous the block is and whether a
## landmark stands there. That is enough for any block to be built later, on
## its own, in any order, and still fit its neighbours.
##
## Each part of the map has its own stream ("map/coast", "map/districts", ...),
## so changing how landmarks are picked does not move a district.

enum Side { NORTH, EAST, SOUTH, WEST }

const SIDES: Array[int] = [Side.NORTH, Side.EAST, Side.SOUTH, Side.WEST]
const STEP: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## An exit sits in one of the inner slots along a border, never in a corner.
const EXIT_SLOTS: int = 8
const NO_EXIT := Vector2i(-1, -1)

var world_seed: int = 0
## Blocks along one side of the square map.
var size: int = 0
## Cells in one block.
var block_size := Vector2i.ZERO
## The side of the world that is sea.
var coast_side: int = Side.NORTH
## District id per block (`y * size + x`).
var district_of := PackedInt32Array()
## Theme id per district.
var district_theme: Array[StringName] = []
## The border between block (x, y) and (x + 1, y): 0 closed, else its exit slot.
var edge_east := PackedByteArray()
## The border between block (x, y) and (x, y + 1): 0 closed, else its exit slot.
var edge_south := PackedByteArray()
## The block the player wakes up in.
var spawn := Vector2i.ZERO
## Danger tier per block, 0 at the spawn and higher further away.
var danger := PackedInt32Array()
## Block coordinate to the id of the landmark piece standing there.
var landmarks: Dictionary = {}


static func generate(seed_in: int, content: Content, size_in: int = 9,
		block_size_in: Vector2i = Vector2i(48, 32)) -> WorldMap:
	var map := WorldMap.new()
	map.world_seed = seed_in
	map.size = size_in
	map.block_size = block_size_in
	map.coast_side = Streams.rng(seed_in, "map/coast").randi_range(0, 3)
	map._grow_districts(content)
	map._open_edges()
	map._pick_spawn()
	map._rate_danger()
	map._place_landmarks(content)
	return map


func in_bounds(coord: Vector2i) -> bool:
	return coord.x >= 0 and coord.y >= 0 and coord.x < size and coord.y < size


func index(coord: Vector2i) -> int:
	return coord.y * size + coord.x


func theme_of(coord: Vector2i) -> StringName:
	return district_theme[district_of[index(coord)]]


## The exit slot of `coord`'s `side`, 0 when that side is closed. Both blocks
## of a border read the same stored value, which is the whole trick: my east
## exit is my neighbour's west exit.
func edge_slot(coord: Vector2i, side: int) -> int:
	var other := coord + STEP[side]
	if not in_bounds(other):
		return 0
	match side:
		Side.EAST:
			return edge_east[index(coord)]
		Side.WEST:
			return edge_east[index(other)]
		Side.SOUTH:
			return edge_south[index(coord)]
	return edge_south[index(other)]


## The cell of `coord`'s exit on `side`, or `NO_EXIT`. Each block maps the
## shared slot onto its own side length, so the two cells line up.
func exit_cell(coord: Vector2i, side: int) -> Vector2i:
	var slot := edge_slot(coord, side)
	if slot == 0:
		return NO_EXIT
	var along_x := side == Side.NORTH or side == Side.SOUTH
	var length := block_size.x if along_x else block_size.y
	var at := ((2 * slot + 1) * length) / (2 * EXIT_SLOTS)
	match side:
		Side.NORTH:
			return Vector2i(at, 0)
		Side.SOUTH:
			return Vector2i(at, block_size.y - 1)
		Side.WEST:
			return Vector2i(0, at)
	return Vector2i(block_size.x - 1, at)


## True when `coord` is on the coast and `side` faces the sea.
func is_sea(coord: Vector2i, side: int) -> bool:
	return side == coast_side and not in_bounds(coord + STEP[side])


## Steps over open borders from `from` to every block, -1 where unreachable.
func distances_from(from: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(size * size)
	out.fill(-1)
	out[index(from)] = 0
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		for side in SIDES:
			var next := at + STEP[side]
			if edge_slot(at, side) > 0 and out[index(next)] < 0:
				out[index(next)] = out[index(at)] + 1
				queue.append(next)
	return out


# Districts grow from a few starting blocks, one random frontier block at a
# time, until the map is full. Each district then draws its theme.
func _grow_districts(content: Content) -> void:
	var rng := Streams.rng(world_seed, "map/districts")
	district_of.resize(size * size)
	district_of.fill(-1)
	var count := rng.randi_range(size, size + 2)
	var frontier: Array[Vector2i] = []
	while district_theme.size() < count:
		var start := Vector2i(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1))
		if district_of[index(start)] >= 0:
			continue
		district_of[index(start)] = district_theme.size()
		district_theme.append(StringName(Streams.pick_weighted(rng, content.theme_weights())))
		frontier.append(start)
	while not frontier.is_empty():
		var pick := rng.randi_range(0, frontier.size() - 1)
		var at := frontier[pick]
		var grew := false
		for side in SIDES:
			var next := at + STEP[side]
			if in_bounds(next) and district_of[index(next)] < 0:
				district_of[index(next)] = district_of[index(at)]
				frontier.append(next)
				grew = true
				break
		if not grew:
			frontier.remove_at(pick)


# Borders: first a random spanning tree, so every block can be reached, then
# some extra openings so there is more than one way round. The exit slot of a
# border is a per-border hash, not the next draw of a sequence, so opening one
# more border never moves another border's exit.
func _open_edges() -> void:
	var rng := Streams.rng(world_seed, "map/edges")
	var slots := Streams.seed_for(world_seed, "map/exits")
	edge_east.resize(size * size)
	edge_south.resize(size * size)
	var borders: Array = []
	for y in size:
		for x in size:
			if x < size - 1:
				borders.append([Vector2i(x, y), Side.EAST])
			if y < size - 1:
				borders.append([Vector2i(x, y), Side.SOUTH])
	Streams.shuffle(rng, borders)
	var group := PackedInt32Array()
	group.resize(size * size)
	for i in group.size():
		group[i] = i
	for border: Array in borders:
		var at: Vector2i = border[0]
		var side: int = border[1]
		var a := _root(group, index(at))
		var b := _root(group, index(at + STEP[side]))
		var open := rng.randf() < 0.3
		if a != b:
			group[a] = b
			open = true
		if not open:
			continue
		var slot := 1 + Streams.cell_hash(slots, at.x, at.y, side) % (EXIT_SLOTS - 2)
		if side == Side.EAST:
			edge_east[index(at)] = slot
		else:
			edge_south[index(at)] = slot


func _pick_spawn() -> void:
	var rng := Streams.rng(world_seed, "map/spawn")
	spawn = Vector2i(rng.randi_range(1, size - 2), rng.randi_range(1, size - 2))


# Safe where you wake up, worse the further you have to walk.
func _rate_danger() -> void:
	danger = distances_from(spawn)
	for i in danger.size():
		danger[i] = mini(3, danger[i] / 2)


# Landmarks: a few blocks away from the spawn each get one landmark piece.
func _place_landmarks(content: Content) -> void:
	var rng := Streams.rng(world_seed, "map/landmarks")
	var kinds := content.landmark_ids()
	if kinds.is_empty():
		return
	var far: Array = []
	var walk := distances_from(spawn)
	for y in size:
		for x in size:
			if walk[index(Vector2i(x, y))] >= 2:
				far.append(Vector2i(x, y))
	Streams.shuffle(rng, far)
	for i in mini(far.size(), size / 2 + 1):
		landmarks[far[i]] = kinds[rng.randi_range(0, kinds.size() - 1)]


static func _root(group: PackedInt32Array, i: int) -> int:
	while group[i] != i:
		group[i] = group[group[i]]
		i = group[i]
	return i
