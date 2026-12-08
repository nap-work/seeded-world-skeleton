class_name Block
extends RefCounted
## One block's tiles: what the generator writes and the game reads. Plain
## arrays, one entry per cell (`y * w + x`), so it can be saved, hashed and
## compared.

## Ground ids. `GROUNDS[id]` is the name the tileset uses.
const GRASS: int = 0
const DIRT: int = 1
const WATER: int = 2
const GROUNDS: Array[StringName] = [&"grass", &"dirt", &"water"]

var frame: BlockFrame
var w: int = 0
var h: int = 0
## The ground under each cell.
var ground := PackedByteArray()
## 1 where the cell cannot be walked through (wall, piece, tree, rock).
var solid := PackedByteArray()
## 1 where the generator promised to keep the cell open (exits, piece
## clearings, the trail): no water, no plants.
var keep := PackedByteArray()
## What stands on each cell: 0 nothing, else an index into `prop_names`.
var props := PackedByteArray()
var prop_names: Array[StringName] = [&""]
## The placed hand-made pieces: `{id: StringName, at: Vector2i}`.
var pieces: Array[Dictionary] = []
## The cells that must all be reachable: every exit, every piece's door.
var targets: Array[Vector2i] = []
var plant_count: int = 0
## Which try produced this block (0 is the first).
var tries: int = 0
## True when every try failed and this is the plain fallback.
var fallback: bool = false
## How long the build took, in microseconds.
var build_usec: int = 0
## What happened along the way, as sentences.
var notes: Array[String] = []


static func create(frame_in: BlockFrame) -> Block:
	var block := Block.new()
	block.frame = frame_in
	block.w = frame_in.size.x
	block.h = frame_in.size.y
	for cells: PackedByteArray in [block.ground, block.solid, block.keep, block.props]:
		cells.resize(block.w * block.h)
	return block


func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h


func walkable(x: int, y: int) -> bool:
	return inside(x, y) and solid[y * w + x] == 0 and ground[y * w + x] != WATER


func set_prop(x: int, y: int, prop: StringName) -> void:
	var at := prop_names.find(prop)
	if at < 0:
		at = prop_names.size()
		prop_names.append(prop)
	props[y * w + x] = at


func prop_at(x: int, y: int) -> StringName:
	return prop_names[props[y * w + x]]


## A copy of the cell arrays, to put back before another try.
func snapshot() -> Array:
	return [ground.duplicate(), solid.duplicate(), keep.duplicate(), props.duplicate(),
			prop_names.duplicate(), targets.duplicate(), plant_count]


func restore(saved: Array) -> void:
	ground = (saved[0] as PackedByteArray).duplicate()
	solid = (saved[1] as PackedByteArray).duplicate()
	keep = (saved[2] as PackedByteArray).duplicate()
	props = (saved[3] as PackedByteArray).duplicate()
	prop_names = (saved[4] as Array[StringName]).duplicate()
	targets = (saved[5] as Array[Vector2i]).duplicate()
	plant_count = saved[6]


## One number for the whole block: equal blocks have equal fingerprints.
func fingerprint() -> int:
	return hash([ground, solid, props, prop_names, pieces, tries, fallback])
