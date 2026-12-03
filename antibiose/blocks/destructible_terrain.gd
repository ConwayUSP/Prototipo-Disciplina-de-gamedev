class_name DestructibleTerrain
extends TileMapLayer

const CRACK_SOURCE_ID := 1

@export var crack_stages: int = 4
@export var break_particles_scene: PackedScene
@onready var crack_layer: TileMapLayer = $CrackLayer

var _damaged_tiles: Dictionary = {}
var _highlighted_cell: Vector2i = Vector2i(999999, 999999)


func set_highlight(global_hit_pos: Vector2) -> bool:
	var cell := local_to_map(to_local(global_hit_pos))
	var tile_data := get_cell_tile_data(cell)
	if tile_data == null or tile_data.get_custom_data("max_health") <= 0:
		clear_highlight()
		return false

	if cell == _highlighted_cell:
		return true

	_highlighted_cell = cell
	var half_size := Vector2(tile_set.tile_size) * global_scale.abs() * 0.5
	var center_global := to_global(map_to_local(cell))

	var mat := material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("has_highlight", true)
		mat.set_shader_parameter("highlight_min", center_global - half_size)
		mat.set_shader_parameter("highlight_max", center_global + half_size)

	return true


func clear_highlight() -> void:
	if _highlighted_cell == Vector2i(999999, 999999):
		return

	_highlighted_cell = Vector2i(999999, 999999)
	var mat := material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("has_highlight", false)


func can_mine_at(origin_global_pos: Vector2, target_global_pos: Vector2) -> bool:
	var start_cell := local_to_map(to_local(origin_global_pos))
	var target_cell := local_to_map(to_local(target_global_pos))
	var diff := target_cell - start_cell

	if absi(diff.x) > 1 or absi(diff.y) > 1:
		return false

	if diff.x != 0 and diff.y != 0:
		var cover_h := start_cell + Vector2i(diff.x, 0)
		var cover_v := start_cell + Vector2i(0, diff.y)
		if _is_cell_solid(cover_h) and _is_cell_solid(cover_v):
			return false

	return true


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
		_spawn_break_particles(cell)
		_damaged_tiles.erase(cell)
		crack_layer.erase_cell(cell)
		if cell == _highlighted_cell:
			clear_highlight()
		set_cells_terrain_connect([cell], 0, -1)
	else:
		var hp_ratio := float(current_hp) / float(max_hp)
		var stage := clampi(int((1.0 - hp_ratio) * crack_stages), 0, crack_stages - 1)
		crack_layer.set_cell(cell, CRACK_SOURCE_ID, Vector2i(stage, 0))

	return true


func _spawn_break_particles(cell: Vector2i) -> void:
	if break_particles_scene == null:
		return

	var particles := break_particles_scene.instantiate() as CPUParticles2D
	particles.global_position = to_global(map_to_local(cell))

	get_parent().add_child(particles)


func _is_cell_solid(cell: Vector2i) -> bool:
	var data := get_cell_tile_data(cell)
	if data == null:
		return false
	return data.get_collision_polygons_count(0) > 0
