extends CharacterBody2D

@export var mining_damage: int = 2

@export_group("Basic Movement")
@export var acceleration: float = 420.0
@export var friction: float = 700.0
@export var max_speed: float = 125.0
@export var jump_velocity: float = -220.0

@export_group("Wall Jump")
@export var wall_slide_speed: float = 65.0
@export var wall_jump_horizontal_speed: float = 190.0
@export var wall_jump_vertical_velocity: float = -175.0
@export var wall_control_lock_time: float = 0.14

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _mining_component: MiningComponent = $MiningComponent

var _wall_lock_timer: float = 0.0

func _physics_process(delta: float) -> void:
	_wall_lock_timer = maxf(_wall_lock_timer - delta, 0.0)

	# Gravidade e Wall Slide
	if is_on_wall_only() and velocity.y > 0.0:
		velocity.y = minf(velocity.y + get_gravity().y * delta, wall_slide_speed)
	elif not is_on_floor():
		velocity += get_gravity() * delta

	# Pulo e Wall Jump
	if Input.is_action_just_pressed("ui_accept"):
		if is_on_floor():
			velocity.y = jump_velocity
		elif is_on_wall_only():
			var wall_normal := get_wall_normal()
			velocity.x = wall_normal.x * wall_jump_horizontal_speed
			velocity.y = wall_jump_vertical_velocity
			_wall_lock_timer = wall_control_lock_time
			_sprite.flip_h = wall_normal.x < 0.0

	# Caminhada
	var direction := Input.get_axis("ui_left", "ui_right")
	if direction:
		velocity.x += direction * delta * acceleration
		velocity.x = clampf(velocity.x, -max_speed, max_speed)
		if direction < 0.0:
			_sprite.flip_h = true
		elif direction > 0.0:
			_sprite.flip_h = false
	else:
		velocity.x = move_toward(velocity.x, 0, delta * friction)

	move_and_slide()
	
	# Mineração
	var is_mining := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_mining_component.process_mining(delta, is_mining, mining_damage)
