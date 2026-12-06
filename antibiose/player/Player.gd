extends CharacterBody2D

enum JumpType {
	GROUND_JUMP,
	WALL_JUMP,
	NONE,
}

@export var mining_damage: int = 2

@export_group("Basic Movement")
@export var acceleration: float = 420.0
@export var friction: float = 700.0
@export var max_speed: float = 125.0
@export var jump_velocity: float = -160.0
@export var low_jump_gravity_multiplier: float = 2.5
@export var fall_gravity_multiplier: float = 1.35
@export var jump_max_hold_time: float = 0.16

@export_group("Wall Jump")
@export var wall_slide_speed: float = 65.0
@export var wall_jump_horizontal_speed: float = 120.0
@export var wall_jump_vertical_velocity: float = -170.0
@export var wall_control_lock_time: float = 0.14
@export var wall_jump_max_hold_time: float = 0.08

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _mining_component: MiningComponent = $MiningComponent

var _wall_lock_timer: float = 0.0
var _jump_hold_time: float = 0.0
var _can_jump: bool = true
var _curr_jump_type: JumpType = JumpType.NONE
var _wall_jump_normal: Vector2 = Vector2(0, 0)

func _physics_process(delta: float) -> void:
	_wall_lock_timer = maxf(_wall_lock_timer - delta, 0.0)
	
	# Movimentação geral
	_apply_gravity(delta)
	_handle_jump(delta)
	_handle_walk(delta)
	move_and_slide()
	
	# Mineração
	var is_mining := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	_mining_component.process_mining(delta, is_mining, mining_damage)

## Faz o jogador cair ao ar livre ou deslizar mais lentamente numa parede 
func _apply_gravity(delta: float) -> void:
	if is_on_wall_only() and velocity.y > 0.0:
		velocity.y = minf(velocity.y + get_gravity().y * delta, wall_slide_speed)
	elif not is_on_floor():
		var gravity_mult := 1.0
		if velocity.y > 0.0:
			gravity_mult = fall_gravity_multiplier
		elif velocity.y < 0.0 and not Input.is_action_pressed("ui_accept"):
			gravity_mult = low_jump_gravity_multiplier
		
		velocity += get_gravity() * gravity_mult * delta


## Cuida de toda a complexidade da lógica de pulo/wall jump (com a barra de espaço)
func _handle_jump(delta: float) -> void:
	if Input.is_action_just_pressed("ui_accept") and _can_jump:
		_can_jump = false
		if is_on_floor():
			_curr_jump_type = JumpType.GROUND_JUMP
		elif is_on_wall_only():
			_wall_jump_normal = get_wall_normal()
			_curr_jump_type = JumpType.WALL_JUMP
	
	if Input.is_action_pressed("ui_accept"):
		_jump_hold_time += delta
		if _curr_jump_type == JumpType.GROUND_JUMP and _jump_hold_time <= jump_max_hold_time:
			velocity.y = jump_velocity
		elif _curr_jump_type == JumpType.WALL_JUMP and _jump_hold_time <= wall_jump_max_hold_time:
			velocity.x = _wall_jump_normal.x * wall_jump_horizontal_speed
			velocity.y = wall_jump_vertical_velocity
			_wall_lock_timer = wall_control_lock_time
			_sprite.flip_h = _wall_jump_normal.x < 0.0
		else:
			_curr_jump_type = JumpType.NONE
		
	if Input.is_action_just_released("ui_accept") or velocity.y > 0.0:
		_can_jump = true
		_jump_hold_time = 0.0
		_curr_jump_type = JumpType.NONE

## Cuida da movimentação básica na horizontal (com setinhas ou A-D)
func _handle_walk(delta: float) -> void:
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
