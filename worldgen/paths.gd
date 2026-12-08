class_name Paths
extends RefCounted
## Grid searches on a block: the cheapest path the trail follows, and the
## flood fill the validator walks.

const _NEAR: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


## The cheapest path from `from` to the nearest cell where `goal` is 1, as
## cells from `from` to the goal; empty when there is none. Solid cells are
## closed. Every cell has a small cost of its own from `cost_seed`, which is
## what makes a trail wander instead of running straight; water costs a lot,
## so the trail goes round a pond unless it has to cross.
static func to_nearest(block: Block, from: Vector2i, goal: PackedByteArray, cost_seed: int) -> Array[Vector2i]:
	var w := block.w
	var best := PackedInt32Array()
	best.resize(w * block.h)
	best.fill(-1)
	var came := PackedInt32Array()
	came.resize(w * block.h)
	var heap := PackedInt64Array()
	var start := from.y * w + from.x
	best[start] = 0
	_push(heap, start)
	while not heap.is_empty():
		var top := _pop(heap)
		var cost := top >> 20
		var at := top & 0xfffff
		if cost > best[at]:
			continue
		if goal[at] == 1:
			var path: Array[Vector2i] = []
			while at != start:
				path.append(Vector2i(at % w, at / w))
				at = came[at]
			path.append(from)
			path.reverse()
			return path
		for step in _NEAR:
			var x := at % w + step.x
			var y := at / w + step.y
			if not block.inside(x, y) or block.solid[y * w + x] == 1:
				continue
			var next := y * w + x
			var price := cost + 10 + Streams.cell_hash(cost_seed, x, y) % 30
			if block.ground[next] == Block.WATER:
				price += 80
			if best[next] < 0 or price < best[next]:
				best[next] = price
				came[next] = at
				_push(heap, (price << 20) | next)
	return []


## 1 for every cell that can be walked to from `from`.
static func reach(block: Block, from: Vector2i) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(block.w * block.h)
	if not block.walkable(from.x, from.y):
		return seen
	seen[from.y * block.w + from.x] = 1
	var queue := PackedInt32Array([from.y * block.w + from.x])
	var head := 0
	while head < queue.size():
		var at := queue[head]
		head += 1
		for step in _NEAR:
			var x := at % block.w + step.x
			var y := at / block.w + step.y
			if block.walkable(x, y) and seen[y * block.w + x] == 0:
				seen[y * block.w + x] = 1
				queue.append(y * block.w + x)
	return seen


# A small binary heap of `(cost << 20) | cell`, smallest first.
static func _push(heap: PackedInt64Array, item: int) -> void:
	heap.append(item)
	var i := heap.size() - 1
	while i > 0:
		var parent := (i - 1) / 2
		if heap[parent] <= heap[i]:
			break
		var kept := heap[parent]
		heap[parent] = heap[i]
		heap[i] = kept
		i = parent


static func _pop(heap: PackedInt64Array) -> int:
	var top := heap[0]
	var last := heap[heap.size() - 1]
	heap.resize(heap.size() - 1)
	if heap.is_empty():
		return top
	heap[0] = last
	var i := 0
	while true:
		var small := i
		for child: int in [2 * i + 1, 2 * i + 2]:
			if child < heap.size() and heap[child] < heap[small]:
				small = child
		if small == i:
			break
		var kept := heap[small]
		heap[small] = heap[i]
		heap[i] = kept
		i = small
	return top
