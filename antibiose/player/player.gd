extends CharacterBody2D

const MAX_SPEED = 125.0
const JUMP_VELOCITY = -220.0

@export var acceleration = 420.0
@export var friction = 700.0
@export var mining_damage: int = 2
@onready var _mining_component: MiningComponent = $MiningComponent

var facing_direction: Vector2 = Vector2.RIGHT

func _physics_process(delta: float) -> void:
	# gravidade
	if not is_on_floor():
		velocity += get_gravity() * delta

	# pulo
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# caminhada
	var direction := Input.get_axis("ui_left", "ui_right")
	if direction:
		velocity.x += direction * delta * acceleration
		velocity.x = clampf(velocity.x, -MAX_SPEED, MAX_SPEED)
		facing_direction = direction * Vector2.RIGHT
	else:
		velocity.x = move_toward(velocity.x, 0, delta * friction)

	move_and_slide()
	
	var is_mining := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_mining_component.process_mining(delta, is_mining, mining_damage)
