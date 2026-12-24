extends Camera3D
## Smooth chase camera with speed-based FOV and multiple view presets.

enum ViewMode { CHASE, FAR, HOOD }

@export var target_path: NodePath
@export var follow_lerp: float = 8.5
@export var rotation_lerp: float = 7.0
@export var base_fov: float = 68.0
@export var max_fov: float = 84.0

var mode: ViewMode = ViewMode.CHASE
var _target: Node3D = null

const OFFSETS := {
	ViewMode.CHASE: Vector3(0.0, 3.2, 6.8),
	ViewMode.FAR: Vector3(0.0, 5.2, 10.5),
	ViewMode.HOOD: Vector3(0.0, 1.55, -0.6),
}

const LOOK_AHEAD := {
	ViewMode.CHASE: Vector3(0.0, 1.2, -5.0),
	ViewMode.FAR: Vector3(0.0, 1.4, -6.0),
	ViewMode.HOOD: Vector3(0.0, 1.3, -18.0),
}


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
	current = true


func cycle_mode() -> void:
	mode = ((mode + 1) % ViewMode.size()) as ViewMode


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("camera_toggle"):
		cycle_mode()

	if _target == null or not is_instance_valid(_target):
		return

	var target_xform := _target.global_transform
	# Keep camera level with horizon so car roll doesn't disorient the player
	var flat_forward := -target_xform.basis.z
	flat_forward.y = 0.0
	if flat_forward.length_squared() < 0.001:
		flat_forward = Vector3.FORWARD
	flat_forward = flat_forward.normalized()
	var flat_right := flat_forward.cross(Vector3.UP).normalized()
	var flat_basis := Basis(flat_right, Vector3.UP, -flat_forward)

	var local_offset: Vector3 = OFFSETS[mode]
	var desired_pos := _target.global_position + flat_basis * local_offset
	if mode == ViewMode.HOOD:
		global_position = desired_pos
	else:
		global_position = global_position.lerp(desired_pos, clampf(follow_lerp * delta, 0.0, 1.0))
		global_position.y = maxf(global_position.y, 0.8)

	var look_target := _target.global_position + flat_basis * LOOK_AHEAD[mode]
	if global_position.distance_squared_to(look_target) > 0.01:
		var desired_xform := global_transform.looking_at(look_target, Vector3.UP)
		global_transform.basis = global_transform.basis.orthonormalized().slerp(
			desired_xform.basis.orthonormalized(),
			clampf((16.0 if mode == ViewMode.HOOD else rotation_lerp) * delta, 0.0, 1.0)
		)

	# Speed-based FOV kick
	if _target is RigidBody3D:
		var speed_kmh: float = (_target as RigidBody3D).linear_velocity.length() * 3.6
		var t := clampf(speed_kmh / 190.0, 0.0, 1.0)
		fov = lerpf(fov, lerpf(base_fov, max_fov, t), 6.0 * delta)
