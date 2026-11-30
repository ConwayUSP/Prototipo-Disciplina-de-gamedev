extends CharacterBody2D

const MAX_SPEED = 125.0
const JUMP_VELOCITY = -220.0

@export var acceleration = 420.0
@export var friction = 700.0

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
	else:
		velocity.x = move_toward(velocity.x, 0, delta * friction)

	move_and_slide()
