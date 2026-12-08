# Seeded World Skeleton

A small Godot 4 example of a seeded world built in two layers: a map that only
makes promises, and blocks that are built one at a time and still fit their
neighbours.

It is the structure behind the world generator of
[Junkstead](https://www.youtube.com/watch?v=Lug7xj2EAn8), rewritten from scratch as a teaching example.
The video explains the idea; this is the part you can take.

![The demo: the world map on the left, one built block on the right](docs/demo.png)

**What this is not.** It is not Junkstead's generator and holds none of its
art, content or balance. It is not a library and is not maintained as one.
Read it, copy what helps, and change it to fit your game.

## Run it

Godot 4.4 or newer (written on 4.6). No add-ons, no art files.

    godot --path . --import      # once, so Godot learns the class names
    godot --path .               # the demo

| Key | Does |
|---|---|
| Arrows, WASD | Walk. Leave through a gap in the wall and the next block is built |
| Click the map | Jump to a block |
| R | Next seed |
| F | Force failures: off, one failed try, every try (shows the fallback) |
| B | Build every block and count the retries |

The tests check every claim made below:

    godot --headless -s tests/run_tests.gd

## The idea

**1. A small map that only makes promises** (`worldgen/world_map.gd`)

One number draws a map of 9 x 9 blocks: the coast, districts, which borders
are open, where each exit sits, how dangerous each block is, where the
landmarks are. It holds no tiles at all.

A border's exit is stored once, on the border. Both blocks read the same
value, so my east exit is my neighbour's west exit.

**2. Each block built alone** (`worldgen/block_frame.gd`, `block_generator.gd`)

A `BlockFrame` copies one block's contract out of the map: its theme, its
exits, the wall on each side. The generator gets the frame and nothing else.
It never looks at the map or at another block, so blocks can be built in any
order, on any thread, the moment the player walks in (`worldgen/world.gd`).

The build order is fixed, and it matters:

| Step | File | Does |
|---|---|---|
| 1 | `steps/keep_exits.gd` | Reserves what the map promised, before anything is drawn |
| 2 | `steps/place_pieces.gd` | Chooses hand-made pieces and where they stand |
| 3 | `steps/shape_walls.gd` | Walls round the edge, a gap at every exit |
| 4 | `steps/shape_ground.gd` | Ponds, rock outcrops, and a trail joining every exit and door |
| 5 | `steps/scatter_plants.gd` | Every free tile rolls the dice; nothing grows on the trail |

**3. Hand-made content as data** (`content/`)

A piece is a few rows of text in a `.tres` file. A district type is a recipe
in another. The generator arranges; you design. Adding a district means
adding a file, not changing the generator.

**4. Check, retry, fall back** (`block_validator.gd`, `block_floor.gd`)

Random things go wrong. Every finished block is checked: from the first exit,
can you walk to every other exit and every piece's door? If not, steps 3 to 5
run again with new dice. If every try fails, the block becomes a plain
fallback with straight walls and bare ground, which cannot fail.

In the example content the rock outcrops are dropped without looking, so a
real failure does happen: across five worlds (405 blocks), 9 blocks needed a
second try and none needed the fallback.

**5. Every step has its own dice** (`worldgen/streams.gd`)

A random stream is a name, such as `block/3,4/try/0/plants`. Its seed is a
hash of the world seed and that name. Changing how plants are scattered does
not move a wall, because the wall never shared dice with the plants. The
tests change a theme's plants and confirm the ground, trail and pieces stay
exactly where they were.

## Bring your own tileset

The generator writes plain arrays: a ground name per cell, what stands on it,
whether it blocks. `display/` turns those into pictures, and
`content/tileset.tres` is the only place art is named. With no textures set,
everything is drawn as flat placeholders, which is what you see in the demo.

**Tile size.** `tile_size`, 16 by default.

**Ground: 15 tiles per pair.** The ground is drawn on a grid shifted half a
tile from the logic grid (a "dual grid"), so each drawn tile sits where four
cells meet and only has to show which of its four corners are the inside
ground. One ground against another therefore needs one sheet of 15 tiles,
5 columns by 3 rows:

| | col 0 | col 1 | col 2 | col 3 | col 4 |
|---|---|---|---|---|---|
| row 0 | patch, top-left | patch, top | patch, top-right | inner corner | inner corner |
| row 1 | patch, left | **full inside tile** | patch, right | inner corner | inner corner |
| row 2 | patch, bottom-left | patch, bottom | patch, bottom-right | diagonal | diagonal |

Columns 0 to 2 are a 3 x 3 patch of the inside ground with the outside ground
all round it. Columns 3 and 4 are the inside ground with one corner (or two
opposite corners) of outside.

For each pair add a `GroundPair` to `tileset.tres`:

| Field | Meaning |
|---|---|
| `inside` | The ground it draws: `dirt` or `water` |
| `outside` | The ground around it: `grass` |
| `texture` | Your 15-tile sheet |
| `origin` | Where the layout starts on the sheet, in tiles |

If your sheets are arranged another way, change the one table
`DualGrid.LAYOUT` (mask to tile position). The generator keeps a strip of
grass between dirt and water, so you need "dirt in grass" and "water in
grass" but never "dirt in water".

**Base ground.** `base_texture`: one grass tile, or several side by side, one
picked per cell.

**Things on tiles.** For each plant and wall add a `PropArt`: its `id`
(`tree`, `rock`, `bush`, `grass`, `wall_rock`, `wall_trees`, `wall_reeds`),
your `texture`, and its `region` on the sheet in pixels. A sprite may be
taller than a tile; it stands on the tile's bottom edge.

**Hand-made pieces.** Set `texture` on a `PieceDef` and the whole piece is
drawn from it at the piece's top-left cell. The text rows still say which
cells block and where the door is.

**In a real game** you would not bake one image per block as the demo does.
Feed the same choices into TileMapLayers: the base ground on one, each pair
on its own layer shifted half a tile, props on a y-sorted layer.

## Add content

A piece, `content/pieces/wreck.tres`:

    rows = PackedStringArray(".....", ".###.", ".###.", "..D..")

`#` blocks, `.` is ground the piece keeps clear, `D` is the door the trail
must reach (exactly one), a space is not part of the piece. Set
`landmark = true` and the world map places it instead of a theme.

A district type, `content/themes/forest.tres`: its map colour and weight, the
wall its closed sides show, how much pond and outcrop, which pieces with what
weights, how many, and the share of tiles each plant takes.

`Content.problems()` lists mistakes (a piece with no door, a theme naming a
piece that does not exist) at start-up, before any block is built.

## What is left out

Saving, block sizes that differ, roads and buildings, more than one ground
layer, animated tiles, loading on a thread, and everything that makes a game
a game. The numbers in the example content are placeholders chosen to make
the demo readable, not tuned values from any game.

## Licence

MIT. See `LICENSE`.
