class_name LootSpawner
extends Node2D

@export var drop_scene: PackedScene
@export var resource_pool: Array[ResourceItem] = []


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		spawn_random_at(get_global_mouse_position())


func spawn_random_at(global_spawn_pos: Vector2) -> void:
	if resource_pool.is_empty():
		return
	var chosen_item: ResourceItem = resource_pool.pick_random()
	spawn_resource_at(chosen_item, global_spawn_pos, 1)


func spawn_resource_at(item: ResourceItem, global_spawn_pos: Vector2, ammount: int) -> void:
	if drop_scene == null or item == null:
		return
	
	for i in ammount:
		var drop := drop_scene.instantiate() as ResourceDrop
		drop.item_data = item
		drop.global_position = global_spawn_pos
		add_child(drop)
