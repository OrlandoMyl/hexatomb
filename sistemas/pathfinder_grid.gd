class_name PathfinderGrid
extends RefCounted

const ASTAR_TIEBREAK_CROSS := 0.001

class MinHeap:
	var _data: Array = []
	func push(item: Array) -> void:
		_data.append(item)
		_bubble_up(_data.size() - 1)
	func pop() -> Array:
		if _data.is_empty(): return []
		if _data.size() == 1: return _data.pop_back()
		var root: Array = _data[0]
		_data[0] = _data.pop_back()
		_sink_down(0)
		return root
	func is_empty() -> bool: return _data.is_empty()
	func _bubble_up(idx: int) -> void:
		while idx > 0:
			var parent := (idx - 1) / 2
			if _data[idx][0] >= _data[parent][0]: break
			var tmp = _data[idx]
			_data[idx] = _data[parent]
			_data[parent] = tmp
			idx = parent
	func _sink_down(idx: int) -> void:
		var size := _data.size()
		while true:
			var smallest := idx
			var left := 2 * idx + 1
			var right := 2 * idx + 2
			if left < size and _data[left][0] < _data[smallest][0]: smallest = left
			if right < size and _data[right][0] < _data[smallest][0]: smallest = right
			if smallest == idx: break
			var tmp = _data[idx]
			_data[idx] = _data[smallest]
			_data[smallest] = tmp
			idx = smallest

class SearchConfig:
	var neighbor_filter: Callable
	var on_better_path: Callable
	var should_exit: Callable
	var priority_fn: Callable
	var max_cost: float = INF
	var cost_fn: Callable = Callable()

static func _search(start: Vector2i, _grid, cfg: SearchConfig) -> Dictionary:
	var _resolve_cost: Callable
	if cfg.cost_fn.is_valid():
		_resolve_cost = cfg.cost_fn
	else:
		_resolve_cost = func(_from: Vector2i, _to: Vector2i) -> float:
			return 1.0

	var cost_so_far: Dictionary = {}
	var queue := MinHeap.new()
	cost_so_far[start] = 0.0
	cfg.on_better_path.call(start, start, 0.0)
	queue.push([cfg.priority_fn.call(start, 0.0), start])

	while not queue.is_empty():
		var current: Array = queue.pop()
		var coord: Vector2i = current[1]

		if cfg.should_exit.call(coord): break
		if current[0] > cfg.priority_fn.call(coord, cost_so_far.get(coord, INF)): continue

		for neighbor: Vector2i in _get_neighbors(coord):
			if not cfg.neighbor_filter.call(coord, neighbor): continue
			var new_cost: float = cost_so_far[coord] + _resolve_cost.call(coord, neighbor)
			if new_cost > cfg.max_cost: continue
			if not cost_so_far.has(neighbor) or new_cost < cost_so_far[neighbor]:
				cost_so_far[neighbor] = new_cost
				cfg.on_better_path.call(neighbor, coord, new_cost)
				queue.push([cfg.priority_fn.call(neighbor, new_cost), neighbor])

	return cost_so_far

static func _get_neighbors(coord: Vector2i) -> Array[Vector2i]:
	return [
		coord + Vector2i(1, 0), 
		coord + Vector2i(-1, 0), 
		coord + Vector2i(0, 1), 
		coord + Vector2i(0, -1)
	]

static func find_path_astar(from: Vector2i, to: Vector2i, grid) -> Array[Vector2i]:
	if grid == null or not grid.is_passable(to) or from == to: return []

	var came_from: Dictionary = {}
	var cfg := SearchConfig.new()
	
	cfg.neighbor_filter = func(_c: Vector2i, n: Vector2i) -> bool:
		return grid.is_passable(n)
		
	cfg.on_better_path = func(n: Vector2i, c: Vector2i, _cost: float) -> void: 
		came_from[n] = c
		
	cfg.should_exit = func(c: Vector2i) -> bool: 
		return c == to
		
	var dx_sg := from.x - to.x
	var dy_sg := from.y - to.y
	
	cfg.priority_fn = func(c: Vector2i, g: float) -> float:
		var h := float(abs(c.x - to.x) + abs(c.y - to.y))
		var dx_cg := c.x - to.x
		var dy_cg := c.y - to.y
		var cross: float = absf(float(dx_cg) * dy_sg - dx_sg * float(dy_cg))
		return g + h + (cross * ASTAR_TIEBREAK_CROSS)

	_search(from, grid, cfg)
	return _reconstruct_path(came_from, from, to)

static func _reconstruct_path(came_from: Dictionary, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not came_from.has(to): return []
	var path: Array[Vector2i] = []
	var step := to
	while step != from:
		path.append(step)
		step = came_from[step]
	path.reverse()
	return path
