class_name PropArt
extends Resource
## The picture of one thing that stands on a tile: a plant, a wall segment.

## The name the generator uses (`tree`, `rock`, `bush`, `grass`, `wall_rock`...).
@export var id: StringName = &""
## Your sprite sheet. Leave empty to get a placeholder shape.
@export var texture: Texture2D
## The sprite's rectangle on the sheet, in pixels. It may be taller than one
## tile: it is drawn with its bottom edge on the tile's bottom edge, centred.
@export var region: Rect2i = Rect2i()
## The placeholder colour.
@export var color: Color = Color.WHITE
## The placeholder shape: `block`, `round`, `tuft` or `tall`.
@export var shape: StringName = &"block"
