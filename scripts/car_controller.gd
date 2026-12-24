extends VehicleBody3D
## Arcade-tuned 3D open-world car controller using Godot's VehicleBody3D.

signal speed_changed(kmh: float)
signal boost_changed(amount: float)

@export var max_engine_force: float = 2600.0
@export var max_reverse_force: float = 1600.0
@export var max_brake_force: float = 65.0
@export var max_steer_angle: float = 0.48
@export var steer_speed: float = 5.5
@export var boost_force: float = 3400.0
@export var boost_drain_rate: float = 28.0
@export var boost_regen_rate: float = 8.0
@export var max_speed_kmh: float = 210.0

var boost_amount: float = 100.0
var is_boosting: bool = false
var _last_safe_transform: Transform3D
var _safe_timer: float = 0.0

@onready var rear_left: VehicleWheel3D = $RearLeft
@onready var rear_right: VehicleWheel3D = $RearRight
@onready var brake_light_left: MeshInstance3D = $BodyMesh/BrakeLightLeft
@onready var brake_light_right: MeshInstance3D = $BodyMesh/BrakeLightRight
@onready var boost_flame_left: MeshInstance3D = $BodyMesh/BoostFlameLeft
@onready var boost_flame_right: MeshInstance3D = $BodyMesh/BoostFlameRight


func _ready() -> void:
	_last_safe_transform = global_transform
	boost_changed.emit(boost_amount)


func _physics_process(delta: float) -> void:
	var steer_input := Input.get_axis("steer_right", "steer_left")
	var throttle_input := Input.get_action_strength("accelerate")
	var brake_input := Input.get_action_strength("brake")
	var handbrake_pressed := Input.is_action_pressed("handbrake")
	var boost_pressed := Input.is_action_pressed("boost")

	if Input.is_action_just_pressed("reset_car"):
		reset_upright()

	var speed_mps := linear_velocity.length()
	var speed_kmh := speed_mps * 3.6
	speed_changed.emit(speed_kmh)

	# Speed-sensitive steering: tighter at low speed, stable at high speed
	var speed_factor := clampf(1.0 - (speed_kmh / max_speed_kmh) * 0.55, 0.35, 1.0)
	var target_steer := steer_input * max_steer_angle * speed_factor
	steering = move_toward(steering, target_steer, steer_speed * delta)

	# Forward velocity along car's -Z axis
	var forward_dir := -global_transform.basis.z
	var forward_speed := linear_velocity.dot(forward_dir)

	# Boost handling
	is_boosting = boost_pressed and boost_amount > 1.0 and throttle_input > 0.1
	if is_boosting:
		boost_amount = maxf(0.0, boost_amount - boost_drain_rate * delta)
		apply_central_force(forward_dir * boost_force)
	else:
		boost_amount = minf(100.0, boost_amount + boost_regen_rate * delta)
	boost_changed.emit(boost_amount)

	# Engine & Brake
	var target_engine := 0.0
	var target_brake := 0.0

	if throttle_input > 0.05:
		if speed_kmh < max_speed_kmh or is_boosting:
			target_engine = throttle_input * max_engine_force
	elif brake_input > 0.05:
		if forward_speed > 2.0:
			target_brake = brake_input * max_brake_force
		else:
			target_engine = -brake_input * max_reverse_force

	# Handbrake drift: lock rear brake & lower rear wheel grip
	if handbrake_pressed:
		target_brake = max_brake_force * 0.85
		rear_left.wheel_friction_slip = 1.15
		rear_right.wheel_friction_slip = 1.15
	else:
		rear_left.wheel_friction_slip = 2.6
		rear_right.wheel_friction_slip = 2.6

	engine_force = target_engine
	brake = target_brake

	# Visual feedback for brake lights & boost flames
	var braking := brake_input > 0.05 or handbrake_pressed
	brake_light_left.visible = braking
	brake_light_right.visible = braking
	boost_flame_left.visible = is_boosting
	boost_flame_right.visible = is_boosting

	# Track last upright grounded position for quick recovery
	if global_transform.basis.y.y > 0.7 and speed_kmh < 180.0:
		_safe_timer += delta
		if _safe_timer >= 1.0:
			_safe_timer = 0.0
			_last_safe_transform = global_transform

	# Auto-recover if fallen out of bounds
	if global_position.y < -15.0:
		reset_upright()


func add_boost(amount: float) -> void:
	boost_amount = minf(100.0, boost_amount + amount)
	boost_changed.emit(boost_amount)


func reset_upright() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	var yaw := global_transform.basis.get_euler().y
	var safe_pos := global_position + Vector3(0.0, 2.0, 0.0)
	if global_position.y < -10.0:
		safe_pos = _last_safe_transform.origin + Vector3(0.0, 2.0, 0.0)
	global_transform = Transform3D(Basis(Vector3.UP, yaw), safe_pos)
