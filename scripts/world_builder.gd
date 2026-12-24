extends Node3D
## Procedural 3D open-world valley with asphalt highway loop, city blocks,
## stunt ramps, hillsides, trees, perimeter walls, and collectible boost rings.

signal ring_collected(total_score: int, rings_collected: int)

@export var world_half_size: float = 420.0
@export var ring_count: int = 24

var score: int = 0
var rings_collected: int = 0

var _rng := RandomNumberGenerator.new()
var _rings: Array[Area3D] = []

var _mat_grass: StandardMaterial3D
var _mat_road: StandardMaterial3D
var _mat_stripe: StandardMaterial3D
var _mat_ramp: StandardMaterial3D
var _mat_wall: StandardMaterial3D
var _mat_trunk: StandardMaterial3D
var _mat_leaves: StandardMaterial3D
var _mat_ring: StandardMaterial3D
var _building_mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	_rng.seed = 4208
	_create_materials()
	_build_ground_and_roads()
	_build_perimeter_walls()
	_build_city_blocks()
	_build_stunt_park()
	_build_hills_and_trees()
	_spawn_rings()


func _process(delta: float) -> void:
	for ring in _rings:
		if is_instance_valid(ring) and ring.visible:
			ring.rotate_y(1.8 * delta)


func _create_materials() -> void:
	_mat_grass = StandardMaterial3D.new()
	_mat_grass.albedo_color = Color(0.22, 0.48, 0.24)
	_mat_grass.roughness = 0.95

	_mat_road = StandardMaterial3D.new()
	_mat_road.albedo_color = Color(0.16, 0.17, 0.2)
	_mat_road.roughness = 0.85

	_mat_stripe = StandardMaterial3D.new()
	_mat_stripe.albedo_color = Color(0.95, 0.82, 0.25)
	_mat_stripe.roughness = 0.6

	_mat_ramp = StandardMaterial3D.new()
	_mat_ramp.albedo_color = Color(0.92, 0.42, 0.14)
	_mat_ramp.roughness = 0.55

	_mat_wall = StandardMaterial3D.new()
	_mat_wall.albedo_color = Color(0.45, 0.48, 0.54)
	_mat_wall.roughness = 0.8

	_mat_trunk = StandardMaterial3D.new()
	_mat_trunk.albedo_color = Color(0.36, 0.24, 0.14)
	_mat_trunk.roughness = 0.9

	_mat_leaves = StandardMaterial3D.new()
	_mat_leaves.albedo_color = Color(0.14, 0.38, 0.18)
	_mat_leaves.roughness = 0.85

	_mat_ring = StandardMaterial3D.new()
	_mat_ring.albedo_color = Color(1.0, 0.8, 0.15)
	_mat_ring.emission_enabled = true
	_mat_ring.emission = Color(1.0, 0.72, 0.1)
	_mat_ring.emission_energy_multiplier = 1.6
	_mat_ring.roughness = 0.25

	var palette: Array[Color] = [
		Color(0.68, 0.72, 0.78),
		Color(0.46, 0.54, 0.64),
		Color(0.76, 0.64, 0.52),
		Color(0.36, 0.42, 0.50),
		Color(0.58, 0.66, 0.70),
	]
	for col in palette:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.75
		_building_mats.append(m)


func _add_static_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot_deg
	body.collision_layer = 1
	body.collision_mask = 0

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_inst.mesh = box_mesh
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body


func _build_ground_and_roads() -> void:
	var terrain := Node3D.new()
	terrain.name = "Terrain"
	add_child(terrain)

	# Main grass ground plane
	var full_w := world_half_size * 2.0
	_add_static_box(terrain, Vector3(0.0, -0.5, 0.0), Vector3(full_w, 1.0, full_w), _mat_grass)

	# Outer highway loop (square ring at +/- 220m, 22m wide)
	var loop_r := 220.0
	var road_w := 22.0
	var seg_len := loop_r * 2.0 + road_w
	_add_static_box(terrain, Vector3(0.0, 0.02, -loop_r), Vector3(seg_len, 0.05, road_w), _mat_road)
	_add_static_box(terrain, Vector3(0.0, 0.02, loop_r), Vector3(seg_len, 0.05, road_w), _mat_road)
	_add_static_box(terrain, Vector3(-loop_r, 0.02, 0.0), Vector3(road_w, 0.05, seg_len), _mat_road)
	_add_static_box(terrain, Vector3(loop_r, 0.02, 0.0), Vector3(road_w, 0.05, seg_len), _mat_road)

	# Cross avenues through central plaza
	_add_static_box(terrain, Vector3(0.0, 0.025, 0.0), Vector3(loop_r * 2.0, 0.05, 18.0), _mat_road)
	_add_static_box(terrain, Vector3(0.0, 0.025, 0.0), Vector3(18.0, 0.05, loop_r * 2.0), _mat_road)

	# Dashed yellow centerlines along main avenues
	for i in range(-18, 19):
		if abs(i) < 2:
			continue
		var d := float(i) * 11.0
		_add_static_box(terrain, Vector3(d, 0.055, 0.0), Vector3(4.5, 0.02, 0.4), _mat_stripe)
		_add_static_box(terrain, Vector3(0.0, 0.055, d), Vector3(0.4, 0.02, 4.5), _mat_stripe)


func _build_perimeter_walls() -> void:
	var walls := Node3D.new()
	walls.name = "PerimeterWalls"
	add_child(walls)
	var edge := world_half_size - 2.0
	var length := world_half_size * 2.0
	_add_static_box(walls, Vector3(0.0, 4.0, -edge), Vector3(length, 8.0, 4.0), _mat_wall)
	_add_static_box(walls, Vector3(0.0, 4.0, edge), Vector3(length, 8.0, 4.0), _mat_wall)
	_add_static_box(walls, Vector3(-edge, 4.0, 0.0), Vector3(4.0, 8.0, length), _mat_wall)
	_add_static_box(walls, Vector3(edge, 4.0, 0.0), Vector3(4.0, 8.0, length), _mat_wall)


func _build_city_blocks() -> void:
	var city := Node3D.new()
	city.name = "CityDistrict"
	add_child(city)

	# Place buildings in quadrants around the central intersection, leaving roads clear
	var quadrants: Array[Vector2] = [
		Vector2(-1.0, -1.0),
		Vector2(1.0, -1.0),
		Vector2(-1.0, 1.0),
		Vector2(1.0, 1.0),
	]
	for q in quadrants:
		# Skip SE quadrant slightly for the Stunt Park
		for gx in range(1, 4):
			for gz in range(1, 4):
				if q.x > 0 and q.y > 0 and gx <= 2 and gz <= 2:
					continue
				var bx := q.x * (36.0 + float(gx) * 34.0)
				var bz := q.y * (36.0 + float(gz) * 34.0)
				var w := _rng.randf_range(14.0, 22.0)
				var d := _rng.randf_range(14.0, 22.0)
				var h := _rng.randf_range(16.0, 56.0)
				var mat := _building_mats[_rng.randi() % _building_mats.size()]
				_add_static_box(city, Vector3(bx, h * 0.5, bz), Vector3(w, h, d), mat)


func _build_stunt_park() -> void:
	var stunts := Node3D.new()
	stunts.name = "StuntPark"
	add_child(stunts)

	# Launch ramps in SE quadrant + along highway
	var ramp_configs: Array[Dictionary] = [
		{"pos": Vector3(65.0, 1.2, 65.0), "size": Vector3(12.0, 1.0, 18.0), "rot": Vector3(16.0, 0.0, 0.0)},
		{"pos": Vector3(95.0, 1.8, 95.0), "size": Vector3(14.0, 1.0, 22.0), "rot": Vector3(20.0, -45.0, 0.0)},
		{"pos": Vector3(65.0, 1.2, 130.0), "size": Vector3(12.0, 1.0, 18.0), "rot": Vector3(-16.0, 90.0, 0.0)},
		{"pos": Vector3(0.0, 1.4, -220.0), "size": Vector3(14.0, 1.0, 18.0), "rot": Vector3(15.0, 90.0, 0.0)},
		{"pos": Vector3(-220.0, 1.4, 40.0), "size": Vector3(14.0, 1.0, 18.0), "rot": Vector3(15.0, 0.0, 0.0)},
	]
	for cfg in ramp_configs:
		_add_static_box(stunts, cfg["pos"], cfg["size"], _mat_ramp, cfg["rot"])

	# Raised stunt platform
	_add_static_box(stunts, Vector3(65.0, 2.5, 95.0), Vector3(24.0, 5.0, 24.0), _mat_wall)


func _build_hills_and_trees() -> void:
	var nature := Node3D.new()
	nature.name = "Nature"
	add_child(nature)

	# Outer rolling hill plateaus outside the highway loop
	var hill_spots: Array[Vector3] = [
		Vector3(-310.0, 4.0, -310.0),
		Vector3(310.0, 5.0, -310.0),
		Vector3(-310.0, 4.5, 310.0),
		Vector3(310.0, 6.0, 310.0),
		Vector3(0.0, 3.5, -330.0),
		Vector3(0.0, 3.5, 330.0),
	]
	for hpos in hill_spots:
		_add_static_box(nature, hpos, Vector3(95.0, hpos.y * 2.0, 95.0), _mat_grass)

	# Scatter simple stylized trees outside roads
	for _i in range(60):
		var tx := _rng.randf_range(-370.0, 370.0)
		var tz := _rng.randf_range(-370.0, 370.0)
		# Keep off main avenues and highway loop
		if absf(tx) < 22.0 or absf(tz) < 22.0:
			continue
		if absf(absf(tx) - 220.0) < 22.0 or absf(absf(tz) - 220.0) < 22.0:
			continue
		if absf(tx) < 160.0 and absf(tz) < 160.0:
			continue
		_spawn_tree(nature, Vector3(tx, 0.0, tz))


func _spawn_tree(parent: Node3D, pos: Vector3) -> void:
	var tree := StaticBody3D.new()
	tree.position = pos
	tree.collision_layer = 1
	tree.collision_mask = 0

	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.45
	trunk_mesh.bottom_radius = 0.65
	trunk_mesh.height = 4.0
	trunk.mesh = trunk_mesh
	trunk.position = Vector3(0.0, 2.0, 0.0)
	trunk.material_override = _mat_trunk
	tree.add_child(trunk)

	var canopy := MeshInstance3D.new()
	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 2.8
	canopy_mesh.height = 5.0
	canopy.mesh = canopy_mesh
	canopy.position = Vector3(0.0, 5.5, 0.0)
	canopy.material_override = _mat_leaves
	tree.add_child(canopy)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.6
	shape.height = 4.0
	col.shape = shape
	col.position = Vector3(0.0, 2.0, 0.0)
	tree.add_child(col)

	parent.add_child(tree)


func _spawn_rings() -> void:
	var rings_root := Node3D.new()
	rings_root.name = "Rings"
	add_child(rings_root)

	var ring_positions: Array[Vector3] = [
		Vector3(0.0, 2.2, -55.0),
		Vector3(0.0, 2.2, -135.0),
		Vector3(0.0, 2.2, -220.0),
		Vector3(110.0, 2.2, -220.0),
		Vector3(220.0, 2.2, -220.0),
		Vector3(220.0, 2.2, -110.0),
		Vector3(220.0, 2.2, 0.0),
		Vector3(220.0, 2.2, 110.0),
		Vector3(220.0, 2.2, 220.0),
		Vector3(110.0, 2.2, 220.0),
		Vector3(0.0, 2.2, 220.0),
		Vector3(-110.0, 2.2, 220.0),
		Vector3(-220.0, 2.2, 220.0),
		Vector3(-220.0, 2.2, 110.0),
		Vector3(-220.0, 2.2, 0.0),
		Vector3(-220.0, 2.2, -110.0),
		Vector3(-220.0, 2.2, -220.0),
		Vector3(-110.0, 2.2, -220.0),
		Vector3(65.0, 6.8, 95.0),
		Vector3(95.0, 5.8, 75.0),
		Vector3(55.0, 2.2, 0.0),
		Vector3(-55.0, 2.2, 0.0),
		Vector3(0.0, 2.2, 55.0),
		Vector3(0.0, 2.2, 135.0),
	]

	for i in mini(ring_count, ring_positions.size()):
		var area := Area3D.new()
		area.position = ring_positions[i]
		area.collision_layer = 4
		area.collision_mask = 2

		var mesh_inst := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 2.0
		torus.outer_radius = 2.5
		mesh_inst.mesh = torus
		mesh_inst.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		mesh_inst.material_override = _mat_ring
		area.add_child(mesh_inst)

		var col := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 3.0
		col.shape = sphere
		area.add_child(col)

		area.body_entered.connect(_on_ring_body_entered.bind(area))
		rings_root.add_child(area)
		_rings.append(area)


func _on_ring_body_entered(body: Node3D, area: Area3D) -> void:
	if not area.visible:
		return
	if body.has_method("add_boost"):
		body.call("add_boost", 35.0)
		area.visible = false
		area.set_deferred("monitoring", false)
		rings_collected += 1
		score += 100
		ring_collected.emit(score, rings_collected)
		# Respawn ring after 15 seconds so open-world play continues endlessly
		get_tree().create_timer(15.0).timeout.connect(func() -> void:
			if is_instance_valid(area):
				area.visible = true
				area.monitoring = true
		)
