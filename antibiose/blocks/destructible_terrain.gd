class_name DestructibleTerrain
extends TileMapLayer

const CRACK_SOURCE_ID := 1

@export var crack_stages: int = 4
@onready var crack_layer: TileMapLayer = $CrackLayer

var _damaged_tiles: Dictionary = {}

func can_mine_at(origin_global_pos: Vector2, target_global_pos: Vector2) -> bool:
	var start_cell := local_to_map(to_local(origin_global_pos))
	var target_cell := local_to_map(to_local(target_global_pos))
	var diff := target_cell - start_cell

	# Garante que o alvo seja no máximo um vizinho imediato (lateral, vertical ou diagonal)
	if absi(diff.x) > 1 or absi(diff.y) > 1:
		return false

	# Se for diagonal, bloqueia caso os dois vizinhos ortogonais estejam fechados
	if diff.x != 0 and diff.y != 0:
		var cover_h := start_cell + Vector2i(diff.x, 0)
		var cover_v := start_cell + Vector2i(0, diff.y)
		if _is_cell_solid(cover_h) and _is_cell_solid(cover_v):
			return false

	return true


func _is_cell_solid(cell: Vector2i) -> bool:
	var data := get_cell_tile_data(cell)
	if data == null:
		return false
	return data.get_collision_polygons_count(0) > 0


func get_highlight_rect(global_hit_pos: Vector2) -> Rect2:
	var cell := local_to_map(to_local(global_hit_pos))
	var tile_data := get_cell_tile_data(cell)
	if tile_data == null or tile_data.get_custom_data("max_health") <= 0:
		return Rect2()

	var size := Vector2(tile_set.tile_size) * global_scale
	var center := to_global(map_to_local(cell))
	return Rect2(center - size * 0.5, size)


func damage_at(global_hit_pos: Vector2, damage: int = 1) -> bool:
	var cell := local_to_map(to_local(global_hit_pos))
	var tile_data := get_cell_tile_data(cell)
	if tile_data == null:
		return false

	var max_hp: int = tile_data.get_custom_data("max_health")
	if max_hp <= 0:
		return false

	if not _damaged_tiles.has(cell):
		_damaged_tiles[cell] = max_hp

	_damaged_tiles[cell] -= damage
	var current_hp: int = _damaged_tiles[cell]

	if current_hp <= 0:
		_damaged_tiles.erase(cell)
		crack_layer.erase_cell(cell)
		set_cells_terrain_connect([cell], 0, -1)
	else:
		var hp_ratio := float(current_hp) / float(max_hp)
		var stage := clampi(int((1.0 - hp_ratio) * crack_stages), 0, crack_stages - 1)
		crack_layer.set_cell(cell, CRACK_SOURCE_ID, Vector2i(stage, 0))

	return true
