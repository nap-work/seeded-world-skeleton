extends Node2D
## Walk around a seeded world. The map on the left is made at once; a block
## is only built when you walk (or click) into it, and lights up on the map.
##
##   arrows / WASD  walk          click the map  jump to a block
##   R  next seed                 B  build every block and count
##   F  force failures: off, one failed try, every try (the fallback)

const MAP_AT := Vector2(24, 96)
const MAP_CELL := 26.0
const BLOCK_AT := Vector2(292, 34)
const BLOCK_SCALE := 1.25
const STEP_SECONDS := 0.07
const CREAM := Color(0.97, 0.93, 0.82)
const AMBER := Color(0.95, 0.71, 0.35)
const NIGHT := Color(0.07, 0.063, 0.11)

var _content: Content
var _painter: BlockPainter
var _world: World
var _seed := 7
var _at := Vector2i.ZERO
var _block: Block
var _player := Vector2i.ZERO
var _fail_mode := 0
var _wait := 0.0
var _summary := ""
var _sprite := Sprite2D.new()
var _label := Label.new()


func _ready() -> void:
	_content = Content.load_from()
	for problem in _content.problems():
		push_error(problem)
	_painter = BlockPainter.new(_content)
	_sprite.centered = false
	_sprite.show_behind_parent = true
	_sprite.scale = Vector2.ONE * BLOCK_SCALE
	_sprite.position = BLOCK_AT - Vector2.ONE * _content.tileset.tile_size * 0.5 * BLOCK_SCALE
	add_child(_sprite)
	_label.position = Vector2(24, 350)
	_label.size = Vector2(250, 360)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", CREAM)
	add_child(_label)
	_new_world()


func _new_world() -> void:
	_world = World.create(_seed, _content)
	_world.hooks = {BlockGenerator.HOOK_FAIL_TRIES: [0, 1, 99][_fail_mode]}
	_summary = ""
	_enter(_world.map.spawn, Vector2i(-1, -1))


# Walks into the block at `coord`: this is the moment it gets built.
func _enter(coord: Vector2i, player: Vector2i) -> void:
	_at = coord
	_block = _world.block_at(coord)
	_player = player if player.x >= 0 else _block.targets[0] if not _block.targets.is_empty() \
			else Vector2i(_block.w / 2, _block.h / 2)
	_sprite.texture = ImageTexture.create_from_image(_painter.paint(_block))
	_describe()
	queue_redraw()


func _describe() -> void:
	var how := "the plain fallback" if _block.fallback else "try %d" % (_block.tries + 1)
	var lines := [
		"Seed %d" % _seed,
		"Block %d, %d   %s" % [_at.x, _at.y, _block.frame.theme],
		"Danger %d%s" % [_block.frame.danger, "   landmark: %s" % _block.frame.landmark if _block.frame.landmark != &"" else ""],
		"Built on %s in %.0f ms" % [how, _block.build_usec / 1000.0],
		"%d pieces, %d plants" % [_block.pieces.size(), _block.plant_count],
		"Forced failures: %s" % ["off", "first try", "every try"][_fail_mode],
	]
	lines.append_array(_block.notes)
	if _summary != "":
		lines.append(_summary)
	lines.append("")
	lines.append("Arrows or WASD walk. Click the map to jump. R next seed. F force failures. B build all.")
	_label.text = "\n".join(lines)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var step := Vector2i.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		step.x = -1
	elif Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		step.x = 1
	elif Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		step.y = -1
	elif Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		step.y = 1
	if step == Vector2i.ZERO:
		return
	_wait = STEP_SECONDS
	var next := _player + step
	if _block.inside(next.x, next.y):
		if _block.walkable(next.x, next.y):
			_player = next
			queue_redraw()
		return
	# Off the edge: only possible through an exit gap. The neighbour's exit is
	# at the same place on its opposite side, because both read one promise.
	var side := WorldMap.STEP.find(step)
	if _block.frame.exits[side] == WorldMap.NO_EXIT:
		return
	_enter(_at + step, Vector2i(posmod(next.x, _block.w), posmod(next.y, _block.h)))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				_seed += 1
				_new_world()
			KEY_F:
				_fail_mode = (_fail_mode + 1) % 3
				_world.hooks = {BlockGenerator.HOOK_FAIL_TRIES: [0, 1, 99][_fail_mode]}
				_world.forget(_at)
				_enter(_at, _player)
			KEY_B:
				_build_all()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var cell := Vector2i(((event.position - MAP_AT) / MAP_CELL).floor())
		if _world.map.in_bounds(cell):
			_enter(cell, Vector2i(-1, -1))


func _build_all() -> void:
	var retried := 0
	var floored := 0
	var usec := 0
	for y in _world.map.size:
		for x in _world.map.size:
			var block := _world.block_at(Vector2i(x, y))
			usec += block.build_usec
			floored += 1 if block.fallback else 0
			retried += 1 if block.tries > 0 and not block.fallback else 0
	_summary = "All %d blocks: %d retried, %d fallback, %.0f ms in total" \
			% [_world.map.size * _world.map.size, retried, floored, usec / 1000.0]
	_describe()
	queue_redraw()


func _draw() -> void:
	_draw_map()
	var tile := _content.tileset.tile_size * BLOCK_SCALE
	var at := BLOCK_AT + Vector2(_player) * tile
	draw_rect(Rect2(at + Vector2.ONE * 2, Vector2.ONE * (tile - 4)), NIGHT)
	draw_rect(Rect2(at + Vector2.ONE * 4, Vector2.ONE * (tile - 8)), AMBER)


func _draw_map() -> void:
	var map := _world.map
	draw_string(ThemeDB.fallback_font, Vector2(24, 44), "A seeded world in two layers", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CREAM)
	draw_string(ThemeDB.fallback_font, Vector2(24, 68), "bright = built, dim = only promised", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CREAM.darkened(0.3))
	# The sea, along the coast side.
	var sea := Rect2(MAP_AT, Vector2.ONE * MAP_CELL * map.size).grow(6)
	var strip := sea
	match map.coast_side:
		WorldMap.Side.NORTH: strip.size.y = 6
		WorldMap.Side.SOUTH: strip = Rect2(sea.position.x, sea.end.y - 6, sea.size.x, 6)
		WorldMap.Side.WEST: strip.size.x = 6
		WorldMap.Side.EAST: strip = Rect2(sea.end.x - 6, sea.position.y, 6, sea.size.y)
	draw_rect(strip, Color(0.29, 0.5, 0.68))
	for y in map.size:
		for x in map.size:
			var coord := Vector2i(x, y)
			var rect := Rect2(MAP_AT + Vector2(coord) * MAP_CELL, Vector2.ONE * MAP_CELL)
			var color := (_content.themes[map.theme_of(coord)] as ThemeRecipe).map_color
			draw_rect(rect, color if _world.is_built(coord) else color.darkened(0.3).lerp(NIGHT, 0.2))
			# A closed border is a dark line; an open one is left clear.
			if x < map.size - 1 and map.edge_slot(coord, WorldMap.Side.EAST) == 0:
				draw_line(rect.position + Vector2(MAP_CELL, 0), rect.end, NIGHT, 3.0)
			if y < map.size - 1 and map.edge_slot(coord, WorldMap.Side.SOUTH) == 0:
				draw_line(rect.position + Vector2(0, MAP_CELL), rect.end, NIGHT, 3.0)
			if map.landmarks.has(coord):
				draw_rect(Rect2(rect.get_center() - Vector2.ONE * 3, Vector2.ONE * 6), CREAM)
			if coord == map.spawn:
				draw_circle(rect.get_center(), 4.0, NIGHT)
	draw_rect(Rect2(MAP_AT + Vector2(_at) * MAP_CELL, Vector2.ONE * MAP_CELL).grow(-1), AMBER, false, 2.0)
