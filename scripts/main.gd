extends Node3D
## Root scene wiring the open world, player car, chase camera, and mobile HUD.

@onready var car: VehicleBody3D = $Car
@onready var camera: Camera3D = $ChaseCamera
@onready var world: Node3D = $World
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	car.speed_changed.connect(hud.update_speed)
	car.boost_changed.connect(hud.update_boost)
	world.ring_collected.connect(hud.update_score)
	hud.reset_requested.connect(car.reset_upright)
	hud.camera_requested.connect(camera.cycle_mode)
