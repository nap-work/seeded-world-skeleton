class_name BlockFrame
extends RefCounted
## One block's contract, copied out of the world map: everything the block
## generator is allowed to know. After this is made the generator never looks
## at the map again, which is why a block can be built alone.

var coord := Vector2i.ZERO
var size := Vector2i.ZERO
var theme: StringName = &""
## Per side (`WorldMap.SIDES` order): the exit's cell, `WorldMap.NO_EXIT` when closed.
var exits: Array[Vector2i] = []
## Per side: the wall prop that side shows. On a shared border the block to
## the north or west decides for both, so the two agree on what stands
## between them.
var walls: Array[StringName] = []
## Per side: true when the side is the sea.
var sea: Array[bool] = []
## The landmark piece standing in this block, or empty.
var landmark: StringName = &""
var danger: int = 0
var is_spawn: bool = false


static func from_map(map: WorldMap, content: Content, at: Vector2i) -> BlockFrame:
	var frame := BlockFrame.new()
	frame.coord = at
	frame.size = map.block_size
	frame.theme = map.theme_of(at)
	frame.landmark = map.landmarks.get(at, &"")
	frame.danger = map.danger[map.index(at)]
	frame.is_spawn = map.spawn == at
	for side in WorldMap.SIDES:
		frame.exits.append(map.exit_cell(at, side))
		frame.sea.append(map.is_sea(at, side))
		var across := at + WorldMap.STEP[side]
		var theirs := side == WorldMap.Side.NORTH or side == WorldMap.Side.WEST
		var decides := across if theirs and map.in_bounds(across) else at
		frame.walls.append((content.themes[map.theme_of(decides)] as ThemeRecipe).wall)
	return frame


## The exits that are open, in side order.
func open_exits() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in exits:
		if cell != WorldMap.NO_EXIT:
			out.append(cell)
	return out
