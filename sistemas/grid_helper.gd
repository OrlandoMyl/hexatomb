class_name GridHelper
extends RefCounted

var tilemaps: Array[TileMapLayer] = []
var mapa_referencia: TileMapLayer = null

func _init(region: Node2D):
	for child in region.get_children():
		if child is TileMapLayer:
			tilemaps.append(child)
			if mapa_referencia == null or child.name == "chao":
				mapa_referencia = child 

func is_valid(coord: Vector2i) -> bool:
	for map in tilemaps:
		if map.get_cell_source_id(coord) != -1:
			return true
	return false

func is_passable(coord: Vector2i) -> bool:
	var tem_tile = false
	for map in tilemaps:
		if map.get_cell_source_id(coord) != -1:
			tem_tile = true
			var data = map.get_cell_tile_data(coord)
			if data != null and data.get_collision_polygons_count(0) > 0:
				# Se for uma parede, bloqueia o caminho
				return false
	return tem_tile

func get_closest_passable_tile(coord: Vector2i) -> Vector2i:
	if is_passable(coord):
		return coord
	for raio in range(1, 5):
		for x in range(-raio, raio + 1):
			for y in range(-raio, raio + 1):
				var check = coord + Vector2i(x, y)
				if is_passable(check):
					return check
	return coord
