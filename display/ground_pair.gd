class_name GroundPair
extends Resource
## One ground drawn inside another: "dirt in grass", "water in grass". Each
## pair needs one sheet of 15 tiles, laid out as `DualGrid.LAYOUT` says
## (5 columns by 3 rows).

## The ground this pair draws (`Block.GROUNDS`: `dirt`, `water`).
@export var inside: StringName = &""
## The ground around it. In this example always the base ground.
@export var outside: StringName = &"grass"
## Your 15-tile sheet. Leave empty to get flat placeholder tiles.
@export var texture: Texture2D
## Where the 5 x 3 layout starts on the sheet, in tiles from its top-left.
@export var origin: Vector2i = Vector2i.ZERO
## The placeholder colour of the inside ground.
@export var color: Color = Color.WHITE
