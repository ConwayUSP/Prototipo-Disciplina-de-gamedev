class_name MiningComponent
extends Node2D
## Nó abstrato que cuida da lógica interna de mineração
## Responsabilidade: abstrair detalhes da quebra de blocos da caverna

@export var max_reach: float = 48.0
@export var mining_cooldown: float = 0.25
@export_flags_2d_physics var collision_mask: int = 1

var _mining_cooldown_timer: float = 0.0
var _current_target_block: Object = null
var _current_hit_point: Vector2 = Vector2.ZERO
var _excluded_rids: Array[RID] = []


func _ready() -> void:
	if get_parent() is CollisionObject2D:
		_excluded_rids.append(get_parent().get_rid())


func process_mining(delta: float, is_mining: bool, mining_damage: int) -> void:
	_mining_cooldown_timer = maxf(_mining_cooldown_timer - delta, 0.0)
	_update_target()

	if is_mining and _current_target_block != null and _mining_cooldown_timer <= 0.0:
		_current_target_block.damage_at(_current_hit_point, mining_damage)
		_mining_cooldown_timer = mining_cooldown


func _update_target() -> void:
	var mouse_pos := get_global_mouse_position()
	if mouse_pos.distance_to(global_position) > max_reach:
		_clear_target()
		return

	var query := PhysicsPointQueryParameters2D.new()
	query.position = mouse_pos
	query.collision_mask = collision_mask
	query.exclude = _excluded_rids

	var hits := get_world_2d().direct_space_state.intersect_point(query, 1)
	if hits.is_empty():
		_clear_target()
		return

	var collider: Object = hits[0].collider
	if not collider.has_method("damage_at"):
		_clear_target()
		return

	if collider.has_method("can_mine_at") and not collider.can_mine_at(global_position, mouse_pos):
		_clear_target()
		return

	if _current_target_block != null and _current_target_block != collider and _current_target_block.has_method("clear_highlight"):
		_current_target_block.clear_highlight()

	if collider.has_method("set_highlight") and not collider.set_highlight(mouse_pos):
		_clear_target()
		return

	_current_target_block = collider
	_current_hit_point = mouse_pos


func _clear_target() -> void:
	if _current_target_block != null and _current_target_block.has_method("clear_highlight"):
		_current_target_block.clear_highlight()
	_current_target_block = null
