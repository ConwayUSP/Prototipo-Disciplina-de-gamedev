class_name ResourceDrop
extends RigidBody2D

@export var item_data: ResourceItem
@export var pickup_delay: float = 0.2
@onready var _sprite: Sprite2D = $Sprite2D

var _can_pickup: bool = false


func _ready() -> void:
	_setup_visual()

	# Pequeno impulso para cima ao surgir no mundo
	linear_velocity = Vector2(randf_range(-50.0, 50.0), -125.0)
	angular_velocity = randf_range(-30.0, 30.0)

	# Evita coleta instantânea no exato frame em que o item é criado
	await get_tree().create_timer(pickup_delay).timeout
	_can_pickup = true


func can_be_collected() -> bool:
	return _can_pickup and item_data != null


func collect() -> ResourceItem:
	_can_pickup = false
	queue_free()
	return item_data


func _setup_visual() -> void:
	if item_data == null:
		return

	var chosen_texture := item_data.get_random_texture()
	if chosen_texture != null:
		_sprite.texture = chosen_texture
	else:
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(item_data.placeholder_color)
		_sprite.texture = ImageTexture.create_from_image(img)
