class_name ThemeRecipe
extends Resource
## What one kind of district is made of. One `.tres` per theme in
## `content/themes/`. Adding a district type means adding a file here, not
## changing the generator.

## The name the map and the pieces use for this theme (`forest`).
@export var id: StringName = &""
## The colour of this theme's blocks on the world map.
@export var map_color: Color = Color.WHITE
## How often a district draws this theme, against the other themes.
@export var map_weight: float = 1.0
## The prop a closed side of this theme's blocks is built from
## (`TilesetConfig.props`: `wall_rock`, `wall_trees`, ...).
@export var wall: StringName = &"wall_rock"
## How much of the block's noise field turns to water, 0 to 1.
@export_range(0.0, 1.0, 0.01) var pond_share: float = 0.0
## How much of a second noise field turns to rock outcrops, 0 to 1. These are
## dropped without looking, so they are what makes a block fail now and then.
@export_range(0.0, 1.0, 0.01) var outcrop_share: float = 0.0
## Piece id to its weight when the generator picks a hand-made piece.
@export var pieces: Dictionary = {}
## The fewest and the most pieces a block holds, landmark not counted.
@export var piece_count: Vector2i = Vector2i(2, 4)
## Plant prop id (`tree`, `rock`, `bush`) to the share of free tiles it takes.
@export var plants: Dictionary = {}
## The share of tiles inside a grass patch that hold a tuft.
@export_range(0.0, 1.0, 0.01) var grass_share: float = 0.0
