class_name TilesetConfig
extends Resource
## How the generator's plain arrays become pictures. This is the only place
## art is named; the generator never sees it. `content/tileset.tres` is the
## example, with no textures set, so everything is drawn as flat placeholders.

## Pixels along one side of a tile.
@export var tile_size: int = 16
## The base ground's full tile: a picture of one tile (or several side by
## side, one picked per cell). Leave empty for the placeholder colour.
@export var base_texture: Texture2D
@export var base_color: Color = Color(0.45, 0.62, 0.36)
## The other grounds, each against the base, drawn in this order.
@export var pairs: Array[GroundPair] = []
@export var props: Array[PropArt] = []


func prop(id: StringName) -> PropArt:
	for art in props:
		if art.id == id:
			return art
	return null
