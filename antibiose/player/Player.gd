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
@export var wall_jump_horizontal_speed: float = 90.0
@export var wall_jump_vertical_velocity: float = -185.0
@export var wall_control_lock_time: float = 0.14
@export var wall_jump_max_hold_time: float = 0.08

@export_group("Jump Forgiveness")
@export var coyote_time: float = 0.08
@export var wall_coyote_time: float = 0.08
@export var jump_buffer_time: float = 0.1

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _mining_component: MiningComponent = $MiningComponent

var _wall_lock_timer: float = 0.0
var _coyote_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0

var _jump_hold_time: float = 0.0
var _can_jump: bool = true
var _curr_jump_type: JumpType = JumpType.NONE
var _wall_jump_normal: Vector2 = Vector2.ZERO
var _last_wall_normal: Vector2 = Vector2.ZERO


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_handle_jump(delta)
	_handle_walk(delta)
	move_and_slide()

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


## Cuida de toda a lógica de pulo, wall jump, coyote time e jump buffer
func _handle_jump(delta: float) -> void:
	_tick_jump_forgiveness(delta)

	if _jump_buffer_timer > 0.0 and _can_jump:
		if _coyote_timer > 0.0:
			_start_jump(JumpType.GROUND_JUMP)
		elif _wall_coyote_timer > 0.0:
			_start_jump(JumpType.WALL_JUMP)

	if Input.is_action_pressed("ui_accept") and _curr_jump_type != JumpType.NONE:
		_jump_hold_time += delta
		var max_hold := jump_max_hold_time if _curr_jump_type == JumpType.GROUND_JUMP else wall_jump_max_hold_time
		if _jump_hold_time <= max_hold:
			_apply_jump_impulse()
		else:
			_curr_jump_type = JumpType.NONE

	if Input.is_action_just_released("ui_accept") or velocity.y > 0.0:
		_can_jump = true
		_jump_hold_time = 0.0
		_curr_jump_type = JumpType.NONE


func _tick_jump_forgiveness(delta: float) -> void:
	_coyote_timer = coyote_time if is_on_floor() else maxf(_coyote_timer - delta, 0.0)
	_jump_buffer_timer = jump_buffer_time if Input.is_action_just_pressed("ui_accept") else maxf(_jump_buffer_timer - delta, 0.0)

	if is_on_wall_only():
		_wall_coyote_timer = wall_coyote_time
		_last_wall_normal = get_wall_normal()
	else:
		_wall_coyote_timer = maxf(_wall_coyote_timer - delta, 0.0)


func _start_jump(type: JumpType) -> void:
	_curr_jump_type = type
	_can_jump = false
	_jump_hold_time = 0.0
	_coyote_timer = 0.0
	_wall_coyote_timer = 0.0
	_jump_buffer_timer = 0.0

	if type == JumpType.WALL_JUMP:
		_wall_jump_normal = _last_wall_normal

	_apply_jump_impulse()


func _apply_jump_impulse() -> void:
	match _curr_jump_type:
		JumpType.GROUND_JUMP:
			velocity.y = jump_velocity
		JumpType.WALL_JUMP:
			velocity.x = _wall_jump_normal.x * wall_jump_horizontal_speed
			velocity.y = wall_jump_vertical_velocity
			_wall_lock_timer = wall_control_lock_time
			_sprite.flip_h = _wall_jump_normal.x < 0.0


## Cuida da movimentação básica na horizontal (com setinhas ou A-D)
func _handle_walk(delta: float) -> void:
	if _wall_lock_timer > 0.0:
		_wall_lock_timer = maxf(_wall_lock_timer - delta, 0.0)
		return

	var direction := Input.get_axis("ui_left", "ui_right")
	if direction:
		velocity.x = clampf(velocity.x + direction * delta * acceleration, -max_speed, max_speed)
		_sprite.flip_h = direction < 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * friction)
