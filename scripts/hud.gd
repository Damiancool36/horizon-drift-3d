extends CanvasLayer
## Responsive mobile & desktop HUD with touch driving controls, speedometer,
## nitro boost meter, and ring score counter.

signal reset_requested
signal camera_requested

@onready var speed_label: Label = %SpeedLabel
@onready var score_label: Label = %ScoreLabel
@onready var boost_bar: ProgressBar = %BoostBar

@onready var left_btn: Button = %LeftButton
@onready var right_btn: Button = %RightButton
@onready var gas_btn: Button = %GasButton
@onready var brake_btn: Button = %BrakeButton
@onready var drift_btn: Button = %DriftButton
@onready var boost_btn: Button = %BoostButton
@onready var reset_btn: Button = %ResetButton
@onready var cam_btn: Button = %CameraButton


func _ready() -> void:
	_bind_hold_action(left_btn, "steer_left")
	_bind_hold_action(right_btn, "steer_right")
	_bind_hold_action(gas_btn, "accelerate")
	_bind_hold_action(brake_btn, "brake")
	_bind_hold_action(drift_btn, "handbrake")
	_bind_hold_action(boost_btn, "boost")

	reset_btn.pressed.connect(func() -> void: reset_requested.emit())
	cam_btn.pressed.connect(func() -> void: camera_requested.emit())


func _bind_hold_action(btn: Button, action_name: StringName) -> void:
	btn.button_down.connect(func() -> void:
		Input.action_press(action_name)
	)
	btn.button_up.connect(func() -> void:
		Input.action_release(action_name)
	)
	btn.focus_exited.connect(func() -> void:
		if Input.is_action_pressed(action_name):
			Input.action_release(action_name)
	)


func update_speed(kmh: float) -> void:
	speed_label.text = "%d KM/H" % int(roundf(kmh))


func update_boost(amount: float) -> void:
	boost_bar.value = amount


func update_score(total_score: int, rings_collected: int) -> void:
	score_label.text = "SCORE: %d  |  RINGS: %d" % [total_score, rings_collected]
