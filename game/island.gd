class_name Island
extends Node3D
## The island: terrain, rocks, cone trees and distant ridges, all built from one seeded height function when the scene
## loads (the same island every time). Other nodes ask it for the ground height and for beach spots.

const SIZE := 112.0          ## metres covered by the terrain grid
const GRID := 120            ## cells per side
const COAST := 43.0          ## mean coast radius, metres
const CAMP_RADIUS := 9.0     ## the flat clearing around the campfire
const CAMP_HEIGHT := 2.2

@export var seed_value := 7
@export var grass_material: ShaderMaterial
@export var rock_material: ShaderMaterial
@export var leaf_material: ShaderMaterial
@export var trunk_material: ShaderMaterial
@export var ridge_material: ShaderMaterial

var _hills := FastNoiseLite.new()
var _coast := FastNoiseLite.new()
## Spots on the beach where driftwood can wash up, filled by build().
var beach_spots: Array[Vector3] = []
## Where rocks and trees stand, so pickups and creatures can keep clear of them.
var obstacles: Array[Vector4] = []


func _ready() -> void:
	build()


func build() -> void:
	_hills.seed = seed_value
	_hills.frequency = 0.035
	_hills.fractal_octaves = 3
	_coast.seed = seed_value + 11
	_coast.frequency = 0.9
	_build_terrain()
	_build_rocks()
	_build_trees()
	_build_ridges()
	_find_beach_spots()


## Ground height in metres at world (x, z): the island's surface, below 0 out at sea.
func height_at(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var a := atan2(z, x)
	var coast := COAST + _coast.get_noise_1d(a * 3.0) * 5.0
	var t := r / coast
	var land := clampf(smoothstep(1.06, 0.80, t), 0.0, 1.0)
	var hills := (_hills.get_noise_2d(x, z) * 0.5 + 0.5) * 7.0
	var h := -2.0 + land * (2.4 + hills * land * land)
	# The ledge: a raised shelf on the north-west side with a steep face and one ramp up.
	var la := _angle_diff(a, 2.35)
	if absf(la) < 0.75 and r > 16.0 and r < 31.0:
		var face := smoothstep(16.0, 17.2, r) * smoothstep(31.0, 28.0, r)
		var ramp := smoothstep(0.75, 0.15, absf(la))
		var side := smoothstep(0.75, 0.55, absf(la))
		# Near la = +0.6 the face becomes a gentle ramp.
		var gentle := smoothstep(0.35, 0.65, la)
		face = lerpf(face, smoothstep(14.0, 24.0, r) * smoothstep(31.0, 28.0, r), gentle)
		h += 3.2 * face * side * maxf(ramp, 0.4)
	# The camp clearing: flattened around the fire.
	var camp := smoothstep(CAMP_RADIUS + 5.0, CAMP_RADIUS, r)
	h = lerpf(h, CAMP_HEIGHT + _hills.get_noise_2d(x * 3.0, z * 3.0) * 0.15, camp)
	return h


func ground_at(x: float, z: float) -> Vector3:
	return Vector3(x, height_at(x, z), z)


func is_land(x: float, z: float) -> bool:
	return height_at(x, z) > 0.15


func _angle_diff(a: float, b: float) -> float:
	return wrapf(a - b, -PI, PI)


func _build_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := SIZE / GRID
	var half := SIZE * 0.5
	var heights := PackedFloat32Array()
	heights.resize((GRID + 1) * (GRID + 1))
	for j in GRID + 1:
		for i in GRID + 1:
			heights[j * (GRID + 1) + i] = height_at(-half + i * step, -half + j * step)
	for j in GRID:
		for i in GRID:
			var x0 := -half + i * step
			var z0 := -half + j * step
			var p00 := Vector3(x0, heights[j * (GRID + 1) + i], z0)
			var p10 := Vector3(x0 + step, heights[j * (GRID + 1) + i + 1], z0)
			var p01 := Vector3(x0, heights[(j + 1) * (GRID + 1) + i], z0 + step)
			var p11 := Vector3(x0 + step, heights[(j + 1) * (GRID + 1) + i + 1], z0 + step)
			if p00.y < -1.9 and p10.y < -1.9 and p01.y < -1.9 and p11.y < -1.9:
				continue
			# Clockwise seen from above (Godot's front faces).
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p01)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = mesh
	mi.material_override = grass_material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)


## A faceted boulder: a low sphere pushed in and out by noise, flat-shaded.
func _rock_mesh(rng: RandomNumberGenerator, size: Vector3) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 7
	sphere.rings = 4
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var bumps := {}
	for k in verts.size():
		var key := Vector3i(roundi(verts[k].x * 100), roundi(verts[k].y * 100), roundi(verts[k].z * 100))
		if not bumps.has(key):
			bumps[key] = rng.randf_range(0.78, 1.18)
		verts[k] = verts[k] * bumps[key] * size
		verts[k].y = maxf(verts[k].y, -size.y * 0.35)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k in idx:
		st.add_vertex(verts[k])
	st.generate_normals()
	return st.commit()


func _build_rocks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 101
	var rocks := Node3D.new()
	rocks.name = "Rocks"
	add_child(rocks)
	var placed := 0
	var tries := 0
	while placed < 34 and tries < 600:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(CAMP_RADIUS + 4.0, COAST - 2.0)
		var x := cos(a) * r
		var z := sin(a) * r
		if not is_land(x, z) or _near_obstacle(x, z, 3.5):
			continue
		var big := placed < 10
		var size := Vector3(rng.randf_range(1.0, 1.8), rng.randf_range(0.8, 1.6), rng.randf_range(1.0, 1.8))
		if big:
			size *= rng.randf_range(1.6, 2.4)
		var mesh := _rock_mesh(rng, size)
		var body := StaticBody3D.new()
		body.name = "Rock%d" % placed
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = Vector3(x, height_at(x, z) - 0.15, z)
		body.rotation.y = rng.randf() * TAU
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = rock_material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_convex_shape()
		body.add_child(cs)
		rocks.add_child(body)
		obstacles.append(Vector4(x, 0.0, z, maxf(size.x, size.z)))
		placed += 1


func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 977
	var spots: Array[Transform3D] = []
	var tries := 0
	while spots.size() < 70 and tries < 900:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(CAMP_RADIUS + 6.0, COAST - 7.0)
		var x := cos(a) * r
		var z := sin(a) * r
		var h := height_at(x, z)
		if h < 1.0 or _near_obstacle(x, z, 2.6):
			continue
		var s := rng.randf_range(0.8, 1.35)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.25), s))
		spots.append(Transform3D(basis, Vector3(x, h - 0.1, z)))
		obstacles.append(Vector4(x, 0.0, z, 0.6))
	# Leaves: three stacked cones in one mesh; trunks: one short cylinder. Two draws for every tree.
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 1.5 - k * 0.38
		cone.height = 2.2 - k * 0.3
		cone.radial_segments = 7
		cone.rings = 0
		cone.cap_bottom = true
		leaves.append_from(cone, 0, Transform3D(Basis(), Vector3(0, 2.4 + k * 1.15, 0)))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.24
	trunk.height = 1.8
	trunk.radial_segments = 6
	trunk.rings = 0
	var leaf_mm := _multimesh(leaves.commit(), spots)
	var trunk_mm := _multimesh(trunk, spots, Vector3(0, 0.9, 0))
	var leaf_mi := MultiMeshInstance3D.new()
	leaf_mi.name = "TreeLeaves"
	leaf_mi.multimesh = leaf_mm
	leaf_mi.material_override = leaf_material
	leaf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(leaf_mi)
	var trunk_mi := MultiMeshInstance3D.new()
	trunk_mi.name = "TreeTrunks"
	trunk_mi.multimesh = trunk_mm
	trunk_mi.material_override = trunk_material
	trunk_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trunk_mi)
	var body := StaticBody3D.new()
	body.name = "TreeBodies"
	body.collision_layer = 1
	body.collision_mask = 0
	for t in spots:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.35
		cyl.height = 3.0
		cs.shape = cyl
		cs.position = t.origin + Vector3(0, 1.5, 0)
		body.add_child(cs)
	add_child(body)


func _multimesh(mesh: Mesh, spots: Array[Transform3D], offset := Vector3.ZERO) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for k in spots.size():
		var t := spots[k]
		mm.set_instance_transform(k, Transform3D(t.basis, t.origin + t.basis * offset))
	return mm


## Far ridges and islets on the horizon: flat silhouettes that the depth ramp turns into layers.
func _build_ridges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 31
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var a := k * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
		var dist := rng.randf_range(150.0, 230.0)
		var cone := CylinderMesh.new()
		cone.top_radius = rng.randf_range(2.0, 10.0)
		cone.bottom_radius = rng.randf_range(30.0, 55.0)
		cone.height = rng.randf_range(14.0, 34.0)
		cone.radial_segments = 6
		cone.rings = 0
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.0, 1.0, rng.randf_range(0.5, 0.9)))
		st.append_from(cone, 0, Transform3D(basis, Vector3(cos(a) * dist, cone.height * 0.5 - 4.0, sin(a) * dist)))
	var mi := MeshInstance3D.new()
	mi.name = "Ridges"
	mi.mesh = st.commit()
	mi.material_override = ridge_material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _find_beach_spots() -> void:
	beach_spots.clear()
	for k in 28:
		var a := k * TAU / 28.0
		var r := COAST + 6.0
		# Walk inward from the sea to the first dry sand.
		while r > 20.0:
			var h := height_at(cos(a) * r, sin(a) * r)
			if h > 0.35:
				break
			r -= 0.5
		var x := cos(a) * (r - 1.0)
		var z := sin(a) * (r - 1.0)
		if height_at(x, z) < 1.4 and not _near_obstacle(x, z, 2.0):
			beach_spots.append(ground_at(x, z))


func _near_obstacle(x: float, z: float, gap: float) -> bool:
	for o in obstacles:
		if Vector2(o.x - x, o.z - z).length() < o.w + gap:
			return true
	return false


## True when a spot is clear of rocks and trees by `gap` metres.
func is_clear(x: float, z: float, gap: float) -> bool:
	return not _near_obstacle(x, z, gap)
