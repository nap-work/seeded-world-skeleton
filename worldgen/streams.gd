class_name Streams
extends RefCounted
## Every random choice in the generator comes from here.
##
## A stream is a name ("map/districts", "block/3,4/try/0/plants"). Its seed is
## a hash of the world seed and that name, so each step has its own dice:
## changing how plants are scattered cannot move a wall, because the wall never
## shared a stream with the plants.
##
## Two ways to draw:
##  - `rng(seed, name)`: a fresh sequence, for choices made in order.
##  - `cell_unit(stream_seed, x, y)`: one value per cell, in any order. Use it
##    where the answer for a cell must not depend on which cells were asked
##    first.
##
## Only integer hashing and + - * / are used (no sin, no engine noise), so a
## world is the same on every machine.

# 64-bit constants are built from two halves: GDScript refuses a hex literal
# above 0x7fffffffffffffff.
const _FNV_OFFSET: int = (0xcbf29ce4 << 32) | 0x84222325
const _FNV_PRIME: int = 0x100000001b3
const _MIX_A: int = (0xbf58476d << 32) | 0x1ce4e5b9
const _MIX_B: int = (0x94d049bb << 32) | 0x133111eb
const _GOLD: int = (0x9e3779b9 << 32) | 0x7f4a7c15


## The seed of the stream `stream_name` in the world `world_seed` (FNV-1a over
## the text "seed<U+0001>name"; the separator stops seed 12 + "3x" from
## colliding with seed 1 + "23x").
static func seed_for(world_seed: int, stream_name: String) -> int:
	var h: int = _FNV_OFFSET
	for b in (str(world_seed) + "\u0001" + stream_name).to_utf8_buffer():
		h = (h ^ b) * _FNV_PRIME
	return h


## A fresh generator for one step. Never keep it past the step.
static func rng(world_seed: int, stream_name: String) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = seed_for(world_seed, stream_name)
	return out


## A non-negative 32-bit hash of one cell of a stream.
static func cell_hash(stream_seed: int, x: int, y: int, salt: int = 0) -> int:
	var h: int = stream_seed ^ (x * _GOLD) ^ (y * _MIX_A) ^ (salt * _MIX_B)
	h = (h ^ _ushr(h, 30)) * _MIX_A
	h = (h ^ _ushr(h, 27)) * _MIX_B
	h = h ^ _ushr(h, 31)
	return h & 0xffffffff


## A float in [0, 1) for one cell of a stream.
static func cell_unit(stream_seed: int, x: int, y: int, salt: int = 0) -> float:
	return float(cell_hash(stream_seed, x, y, salt) & 0xffffff) / 16777216.0


## Smooth value noise in [0, 1): `cell_unit` on a coarse lattice of `scale`
## cells, blended between lattice points. Good for patches (ponds, grass).
static func noise(stream_seed: int, x: int, y: int, scale: int, salt: int = 0) -> float:
	var gx := floori(float(x) / scale)
	var gy := floori(float(y) / scale)
	var fx := _smooth(float(x) / scale - gx)
	var fy := _smooth(float(y) / scale - gy)
	var top := lerpf(cell_unit(stream_seed, gx, gy, salt), cell_unit(stream_seed, gx + 1, gy, salt), fx)
	var bottom := lerpf(cell_unit(stream_seed, gx, gy + 1, salt), cell_unit(stream_seed, gx + 1, gy + 1, salt), fx)
	return lerpf(top, bottom, fy)


## Picks a key of `weights` (key to weight) with `rng`. Keys are visited in
## sorted order, so the pick does not depend on the dictionary's order.
static func pick_weighted(rng_in: RandomNumberGenerator, weights: Dictionary) -> Variant:
	var keys := weights.keys()
	keys.sort()
	var total := 0.0
	for key: Variant in keys:
		total += maxf(0.0, float(weights[key]))
	if total <= 0.0:
		return null
	var roll := rng_in.randf() * total
	for key: Variant in keys:
		roll -= maxf(0.0, float(weights[key]))
		if roll < 0.0:
			return key
	return keys[keys.size() - 1]


## Shuffles `items` in place with `rng_in` (Array.shuffle uses the global
## generator, which is not seeded by the world).
static func shuffle(rng_in: RandomNumberGenerator, items: Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng_in.randi_range(0, i)
		var kept: Variant = items[i]
		items[i] = items[j]
		items[j] = kept


static func _ushr(value: int, bits: int) -> int:
	return (value >> bits) & ((1 << (64 - bits)) - 1)


static func _smooth(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)
