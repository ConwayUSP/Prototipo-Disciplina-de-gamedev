class_name DestructibleTerrain
extends TileMapLayer

signal resource_dropped(item: ResourceItem, global_pos: Vector2, ammount: int)

@export var crack_stages: int = 4
@export var break_particles_scene: PackedScene

@export_group("Resource Overlays")
@export var seiva_overlay: TileMapLayer
@export var raiz_overlay: TileMapLayer
@export var musgo_overlay: TileMapLayer
@export var reveal_on_diagonals: bool = false

@export_group("Resource Drops")
@export var seiva_item: ResourceItem
@export var raiz_item: ResourceItem
@export var musgo_item: ResourceItem

const CRACK_SOURCE_ID := 1
const CARDINAL_DIRS: Array[Vector2i] = [
	Vector2i.UP,
	Vector2i.DOWN,
	Vector2i.LEFT,
	Vector2i.RIGHT,
]
const DIAGONAL_DIRS: Array[Vector2i] = [
	Vector2i(-1, -1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(1, 1),
]

@onready var crack_layer: TileMapLayer = $CrackLayer

var _damaged_tiles: Dictionary = {}
var _highlighted_cell: Vector2i = Vector2i(999999, 999999)

# Mapa lógico dos recursos { Vector2i: ResourceItem.Type }
var _deposits: Dictionary = {}
# Quais depósitos já tiveram seu overlay revelado { Vector2i: bool }
var _revealed_deposits: Dictionary = {}

var _overlay_layers: Dictionary = {}
var _resource_items: Dictionary = {}


func _ready() -> void:
	_overlay_layers = {
		ResourceItem.Type.SEIVA: seiva_overlay,
		ResourceItem.Type.RAIZ: raiz_overlay,
		ResourceItem.Type.MUSGO: musgo_overlay,
	}
	_resource_items = {
		ResourceItem.Type.SEIVA: seiva_item,
		ResourceItem.Type.RAIZ: raiz_item,
		ResourceItem.Type.MUSGO: musgo_item,
	}

	_absorb_editor_overlays()


## Lê os tiles pintados manualmente no editor, oculta os soterrados e revela os expostos
func _absorb_editor_overlays() -> void:
	for type: ResourceItem.Type in _overlay_layers:
		var layer: TileMapLayer = _overlay_layers[type]
		if layer == null:
			continue

		var painted_cells := layer.get_used_cells()
		layer.clear()

		for cell in painted_cells:
			# Só registra se houver de fato um bloco sólido de rocha nessa posição
			if get_cell_source_id(cell) != -1:
				set_cell_resource(cell, type)


## API pública: define que uma célula contém um recurso (usável tanto no setup quanto na geração procedural)
func set_cell_resource(cell: Vector2i, type: ResourceItem.Type) -> void:
	_deposits[cell] = type
	_revealed_deposits.erase(cell)
	_try_reveal_deposit(cell)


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
		_break_cell(cell, tile_data)
	else:
		var hp_ratio := float(current_hp) / float(max_hp)
		var stage := clampi(int((1.0 - hp_ratio) * crack_stages), 0, crack_stages - 1)
		crack_layer.set_cell(cell, CRACK_SOURCE_ID, Vector2i(stage, 0))

	return true


func _break_cell(cell: Vector2i, tile_data: TileData) -> void:
	_spawn_break_particles(cell, tile_data)
	_damaged_tiles.erase(cell)
	crack_layer.erase_cell(cell)

	if cell == _highlighted_cell:
		clear_highlight()

	# Dropa o recurso correspondente e limpa seu overlay, caso exista
	if _deposits.has(cell):
		var type: ResourceItem.Type = _deposits[cell]
		_deposits.erase(cell)
		_revealed_deposits.erase(cell)

		var overlay: TileMapLayer = _overlay_layers.get(type)
		if overlay != null:
			overlay.erase_cell(cell)

		var item: ResourceItem = _resource_items.get(type)
		if item != null:
			var n := randf_range(1, 3)
			resource_dropped.emit(item, to_global(map_to_local(cell)), n)

	# Remove a rocha e atualiza o autotile
	set_cells_terrain_connect([cell], 0, -1)

	# Revela depósitos vizinhos que acabaram de ficar expostos ao ar
	for neighbor in _get_neighbor_cells(cell):
		_try_reveal_deposit(neighbor)


func _try_reveal_deposit(cell: Vector2i) -> void:
	if not _deposits.has(cell) or _revealed_deposits.has(cell):
		return

	if not _is_cell_exposed(cell):
		return

	_revealed_deposits[cell] = true
	var type: ResourceItem.Type = _deposits[cell]
	var layer: TileMapLayer = _overlay_layers.get(type)
	if layer == null or layer.tile_set == null:
		return

	var chosen := _pick_random_atlas_tile(layer.tile_set)
	if not chosen.is_empty():
		layer.set_cell(cell, chosen.source_id, chosen.coords)


func _is_cell_exposed(cell: Vector2i) -> bool:
	for neighbor in _get_neighbor_cells(cell):
		if get_cell_source_id(neighbor) == -1:
			return true
	return false


func _get_neighbor_cells(cell: Vector2i) -> Array[Vector2i]:
	var neighbors: Array[Vector2i] = []
	for dir in CARDINAL_DIRS:
		neighbors.append(cell + dir)
	if reveal_on_diagonals:
		for dir in DIAGONAL_DIRS:
			neighbors.append(cell + dir)
	return neighbors


func _pick_random_atlas_tile(ts: TileSet) -> Dictionary:
	if ts.get_source_count() == 0:
		return {}
	var source_id := ts.get_source_id(0)
	var atlas := ts.get_source(source_id) as TileSetAtlasSource
	if atlas == null or atlas.get_tiles_count() == 0:
		return {}
	var random_index := randi() % atlas.get_tiles_count()
	return {
		"source_id": source_id,
		"coords": atlas.get_tile_id(random_index),
	}


func _spawn_break_particles(cell: Vector2i, tile_data: TileData) -> void:
	if break_particles_scene == null:
		return

	var particles := break_particles_scene.instantiate() as CPUParticles2D
	particles.global_position = to_global(map_to_local(cell))

	if tile_set.has_custom_data_layer_by_name("break_color"):
		var custom_color: Color = tile_data.get_custom_data("break_color")
		if custom_color.a > 0.0:
			particles.color = custom_color

	get_parent().add_child(particles)


func _is_cell_solid(cell: Vector2i) -> bool:
	var data := get_cell_tile_data(cell)
	if data == null:
		return false
	return data.get_collision_polygons_count(0) > 0
