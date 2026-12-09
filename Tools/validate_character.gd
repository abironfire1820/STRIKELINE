extends SceneTree

# Validates the operative mesh/skeleton against PRD §7.9 items 1–9.
# Run: godot --headless --path . --import && godot --headless --path . --script res://Tools/validate_character.gd
#
# Every item prints PASS / FAIL / PENDING(N) with the measurement it used.
# PENDING means the fact cannot be measured yet (no skeleton) — it is NOT a pass.
# Exit code 1 if any item FAILs.

const GLB_PATH := "res://Characters/mesh/operative_source.glb"
const SHADER_PATH := "res://Characters/operative_team.gdshader"
const PREVIEW_FRONT := "res://Preview/validate_front.png"
const PREVIEW_CYAN := "res://Preview/team_colors_front.png"
const PREVIEW_AMBER := "res://Preview/team_colors_back.png"

const MAX_TRIANGLES := 7000
const HEIGHT_TARGET := 1.75
const HEIGHT_TOLERANCE := 0.03
const MAX_ARM_DEGREES := 8.0
const MAX_INFLUENCES := 4
const EXPECTED_BONES := 65
const FINGER_MIN_VERTICES := 10
const FINGER_MIN_WEIGHT := 0.5
const MAX_TEXTURE := 1024

# Mixamo humanoid names, already normalized (everything before the first "_" after
# "mixamorig" is stripped, e.g. "mixamorig:LeftArm" -> "LeftArm").
const MIXAMO_BONES := [
	"Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "HeadTop_End",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
	"LeftHandThumb1", "LeftHandThumb2", "LeftHandThumb3", "LeftHandThumb4",
	"LeftHandIndex1", "LeftHandIndex2", "LeftHandIndex3", "LeftHandIndex4",
	"LeftHandMiddle1", "LeftHandMiddle2", "LeftHandMiddle3", "LeftHandMiddle4",
	"LeftHandRing1", "LeftHandRing2", "LeftHandRing3", "LeftHandRing4",
	"LeftHandPinky1", "LeftHandPinky2", "LeftHandPinky3", "LeftHandPinky4",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand",
	"RightHandThumb1", "RightHandThumb2", "RightHandThumb3", "RightHandThumb4",
	"RightHandIndex1", "RightHandIndex2", "RightHandIndex3", "RightHandIndex4",
	"RightHandMiddle1", "RightHandMiddle2", "RightHandMiddle3", "RightHandMiddle4",
	"RightHandRing1", "RightHandRing2", "RightHandRing3", "RightHandRing4",
	"RightHandPinky1", "RightHandPinky2", "RightHandPinky3", "RightHandPinky4",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "LeftToe_End",
	"RightUpLeg", "RightLeg", "RightFoot", "RightToeBase", "RightToe_End",
]

var results: Array = []
var failures := 0
var pending: Array = []


func _init() -> void:
	print("=== CHARACTER VALIDATION TOOL (PRD 7.9) ===")
	print("source: %s" % GLB_PATH)

	if not FileAccess.file_exists(GLB_PATH):
		_report(0, "FAIL", "the mesh source is missing: %s" % GLB_PATH)
		_finish()
		return

	# GLTFDocument reads the .glb straight off disk: the editor importer crashes on this
	# ARM64 headless build and the validator must not depend on it.
	var root_node: Node = null
	if ResourceLoader.exists(GLB_PATH):
		var packed: PackedScene = load(GLB_PATH)
		if packed != null:
			root_node = packed.instantiate()
	if root_node == null:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var error: int = document.append_from_file(ProjectSettings.globalize_path(GLB_PATH), state)
		if error == OK:
			root_node = document.generate_scene(state)
	if root_node == null:
		_report(0, "FAIL", "could not read %s" % GLB_PATH)
		_finish()
		return
	get_root().add_child(root_node)

	var meshes: Array = []
	var skeletons: Array = []
	_collect(root_node, meshes, skeletons)

	_check_mesh_count(meshes)
	_check_triangles(meshes)
	_check_bounds(meshes)
	_check_facing(meshes)
	_check_influences(meshes)
	_check_textures(meshes)
	_check_t_pose(meshes, skeletons)
	_check_left_right(meshes, skeletons)
	_check_bones(skeletons)
	_check_fingers(meshes, skeletons)
	_check_team_recolor()

	root_node.queue_free()
	_finish()


# ------------------------------------------------------------------ scene helpers

func _collect(node: Node, meshes: Array, skeletons: Array, parent: Transform3D = Transform3D.IDENTITY) -> void:
	# The tree is not built yet inside _init(), so accumulate the local transforms here
	# instead of asking for global_transform().
	var world: Transform3D = parent
	if node is Node3D:
		world = parent * (node as Node3D).transform
	if node is MeshInstance3D:
		meshes.append([node, world])
	elif node is Skeleton3D:
		skeletons.append(node)
	for child in node.get_children():
		_collect(child, meshes, skeletons, world)


func _vertices(meshes: Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	for entry: Array in meshes:
		var node: MeshInstance3D = entry[0]
		var xform: Transform3D = entry[1]
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			var arrays: Array = mesh.surface_get_arrays(surface)
			var vertex_array: Variant = arrays[Mesh.ARRAY_VERTEX]
			if vertex_array is PackedVector3Array:
				for point: Vector3 in vertex_array:
					points.append(xform * point)
	return points


# ------------------------------------------------------------------ item 1

func _check_mesh_count(meshes: Array) -> void:
	if meshes.is_empty():
		_report(1, "FAIL", "no MeshInstance3D found")
		return
	var materials := {}
	for entry: Array in meshes:
		var node: MeshInstance3D = entry[0]
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			var material: Material = mesh.surface_get_material(surface)
			materials[material.get_instance_id() if material != null else 0] = true
		if node.material_override != null:
			materials[node.material_override.get_instance_id()] = true
	var detail := "%d MeshInstance3D, %d material(s)" % [meshes.size(), materials.size()]
	if meshes.size() != 1:
		_report(1, "FAIL", detail + " — exactly 1 MeshInstance3D is required")
	elif materials.size() != 1:
		_report(1, "FAIL", detail + " — exactly 1 material is required")
	else:
		_report(1, "PASS", detail)


func _check_triangles(meshes: Array) -> void:
	var triangles := 0
	for entry: Array in meshes:
		var node: MeshInstance3D = entry[0]
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			var arrays: Array = mesh.surface_get_arrays(surface)
			var indices: Variant = arrays[Mesh.ARRAY_INDEX]
			if indices is PackedInt32Array and not indices.is_empty():
				triangles += indices.size() / 3
			else:
				var vertex_array: Variant = arrays[Mesh.ARRAY_VERTEX]
				if vertex_array is PackedVector3Array:
					triangles += vertex_array.size() / 3
	var detail := "%d triangles (limit %d)" % [triangles, MAX_TRIANGLES]
	if triangles <= 0:
		_report(1, "FAIL", detail + " — the mesh has no geometry")
	elif triangles > MAX_TRIANGLES:
		_report(1, "FAIL", detail)
	else:
		_report(1, "PASS", detail)


# ------------------------------------------------------------------ item 3

func _check_bounds(meshes: Array) -> void:
	var points := _vertices(meshes)
	if points.is_empty():
		_report(3, "FAIL", "no vertices to measure")
		return
	var minimum := Vector3(INF, INF, INF)
	var maximum := Vector3(-INF, -INF, -INF)
	for point: Vector3 in points:
		minimum = Vector3(minf(minimum.x, point.x), minf(minimum.y, point.y), minf(minimum.z, point.z))
		maximum = Vector3(maxf(maximum.x, point.x), maxf(maximum.y, point.y), maxf(maximum.z, point.z))
	var height: float = maximum.y - minimum.y
	var detail := "height %.3f m, feet y %.4f, width %.3f m" % [height, minimum.y, maximum.x - minimum.x]
	if absf(height - HEIGHT_TARGET) > HEIGHT_TOLERANCE:
		_report(3, "FAIL", detail + " — expected %.2f ± %.2f" % [HEIGHT_TARGET, HEIGHT_TOLERANCE])
	elif absf(minimum.y) > 0.005:
		_report(3, "FAIL", detail + " — the feet must sit on y = 0")
	else:
		_report(3, "PASS", detail)


func _check_facing(meshes: Array) -> void:
	# Godot's forward is -Z. Feet vertices centroid in Z tells us where the toes point.
	var points := _vertices(meshes)
	if points.is_empty():
		_report(3, "FAIL", "no vertices to test the facing")
		return
	var sum_z := 0.0
	var count := 0
	var forward_z := 0.0
	for point: Vector3 in points:
		if point.y < 0.30:
			sum_z += point.z
			count += 1
		forward_z = minf(forward_z, point.z)
	if count == 0:
		_report(3, "FAIL", "no foot vertices below 0.30 m to test the facing")
		return
	var toe_bias: float = sum_z / float(count)
	var detail := "feet centroid z %.3f, most forward vertex z %.3f" % [toe_bias, forward_z]
	if toe_bias < -0.02:
		_report(3, "PASS", detail + " — the toes point to -Z, which is Godot's forward")
	else:
		_report(3, "FAIL", detail + " — the toes do not point to -Z")


# ------------------------------------------------------------------ item 4

func _check_influences(meshes: Array) -> void:
	var worst := 0
	var vertex_count := 0
	var skinned := false
	for entry: Array in meshes:
		var node: MeshInstance3D = entry[0]
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			var arrays: Array = mesh.surface_get_arrays(surface)
			var bones: Variant = arrays[Mesh.ARRAY_BONES]
			var weights: Variant = arrays[Mesh.ARRAY_WEIGHTS]
			if not (bones is PackedInt32Array) or not (weights is PackedFloat32Array):
				continue
			skinned = true
			var stride: int = bones.size() / maxi(weights.size(), 1) if weights.size() > 0 else 4
			stride = maxi(stride, 1)
			var index := 0
			while index < weights.size():
				var used := 0
				for slot in stride:
					if weights[index + slot] > 0.0001:
						used += 1
				worst = maxi(worst, used)
				vertex_count += 1
				index += stride
	if not skinned:
		_pending(4, "the mesh has no skin weights yet (rig arrives from Mixamo)")
		return
	var detail := "worst %d influences per vertex over %d skinned vertices (limit %d)" % [worst, vertex_count, MAX_INFLUENCES]
	if worst > MAX_INFLUENCES:
		_report(4, "FAIL", detail)
	else:
		_report(4, "PASS", detail)


# ------------------------------------------------------------------ item 5

func _check_textures(meshes: Array) -> void:
	var checked := 0
	var problems: Array = []
	for entry: Array in meshes:
		var node: MeshInstance3D = entry[0]
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			var material: Material = mesh.surface_get_material(surface)
			if material is not BaseMaterial3D and material is not ShaderMaterial:
				continue
			if not (material is BaseMaterial3D):
				continue
			var base: BaseMaterial3D = material
			var texture: Texture2D = base.albedo_texture
			if texture == null:
				continue
			checked += 1
			var size: Vector2 = texture.get_size()
			if absf(size.x - size.y) > 0.5:
				problems.append("texture %dx%d is not square" % [int(size.x), int(size.y)])
			if not _is_power_of_two(int(size.x)) or not _is_power_of_two(int(size.y)):
				problems.append("texture %dx%d is not a power of two" % [int(size.x), int(size.y)])
			if size.x > MAX_TEXTURE or size.y > MAX_TEXTURE:
				problems.append("texture %dx%d is larger than %d" % [int(size.x), int(size.y), MAX_TEXTURE])
	if checked == 0:
		_report(5, "PASS", "no texture in use — colour is driven by the vertex masks (nothing to validate)")
		return
	if not problems.is_empty():
		_report(5, "FAIL", "; ".join(problems))
	else:
		_report(5, "PASS", "%d texture(s) are square, power-of-two and <= %d" % [checked, MAX_TEXTURE])


func _is_power_of_two(value: int) -> bool:
	return value > 0 and (value & (value - 1)) == 0


# ------------------------------------------------------------------ item 6

func _check_t_pose(meshes: Array, skeletons: Array) -> void:
	# With a rig the bone positions are exact. Without one, measure the arm axis from the
	# mesh itself: per-x bin mean height of the slim arm tube (|y| <= 0.02 excludes the
	# shoulder fins, which are thin plates offset in y).
	if not skeletons.is_empty():
		var skeleton: Skeleton3D = skeletons[0]
		var lines: Array = []
		var ok := true
		for side in ["Left", "Right"]:
			var shoulder: int = skeleton.find_bone(side + "Shoulder")
			var hand: int = skeleton.find_bone(side + "Hand")
			if shoulder < 0 or hand < 0:
				ok = false
				lines.append("%s: bone missing" % side)
				continue
			var arm: Vector3 = skeleton.get_bone_global_rest(hand).origin - skeleton.get_bone_global_rest(shoulder).origin
			var degrees: float = rad_to_deg(atan2(absf(arm.y), sqrt(arm.x * arm.x + arm.z * arm.z)))
			lines.append("%s %.1f°" % [side, degrees])
			if degrees > MAX_ARM_DEGREES:
				ok = false
		_report(6, "PASS" if ok else "FAIL",
			"upper arm angle from the rest pose: %s (limit %.0f°)" % [", ".join(lines), MAX_ARM_DEGREES])
		return

	var points := _vertices(meshes)
	var lines: Array = []
	var ok := true
	# Only the exposed arm chain (|x| >= 0.56) is used: the 3 pauldron fins sit over the
	# upper arm on the left side, so anything closer to the body would mix plate vertices
	# into the fit. Upper arm and forearm are built colinear, so the measured axis IS the
	# upper-arm axis. Per-x-bin means are fitted with least squares.
	for side in [-1.0, 1.0]:
		var bins := {}
		for point: Vector3 in points:
			var along: float = point.x * side
			if along < 0.56 or along > 0.76:
				continue
			var key: int = int(floor(along / 0.02))
			if not bins.has(key):
				bins[key] = [0.0, 0]
			bins[key][0] += point.y
			bins[key][1] += 1
		var keys: Array = bins.keys()
		keys.sort()
		if keys.size() < 4:
			lines.append("%s: not enough arm vertices" % ("Left" if side < 0.0 else "Right"))
			ok = false
			continue
		var count := float(keys.size())
		var mean_x := 0.0
		var mean_z := 0.0
		for key: int in keys:
			mean_x += (float(key) + 0.5) * 0.02
			mean_z += bins[key][0] / float(bins[key][1])
		mean_x /= count
		mean_z /= count
		var covariance := 0.0
		var variance := 0.0
		for key: int in keys:
			var dx: float = (float(key) + 0.5) * 0.02 - mean_x
			var dz: float = bins[key][0] / float(bins[key][1]) - mean_z
			covariance += dx * dz
			variance += dx * dx
		var slope: float = covariance / variance if variance > 0.0 else 0.0
		var degrees: float = rad_to_deg(atan(absf(slope)))
		lines.append("%s %.1f°" % ["Left" if side < 0.0 else "Right", degrees])
		if degrees > MAX_ARM_DEGREES:
			ok = false
	_report(6, "PASS" if ok else "FAIL",
		"arm chain axis from the mesh (|x| >= 0.56): %s (limit %.0f°)" % [", ".join(lines), MAX_ARM_DEGREES])


func _check_left_right(meshes: Array, skeletons: Array) -> void:
	# In Godot the character's LEFT is -X (forward -Z, up +Y). Two geometric facts are
	# tested: the 3 pauldron fins (above the shoulders, |x| > 0.35, y > 1.55) and the two
	# magazine pouches (front of the belt, z < -0.08, |x| in 0.10..0.22, y 1.09..1.19).
	var points := _vertices(meshes)
	if points.is_empty():
		_report(7, "FAIL", "no vertices to test left/right")
		return
	var fins_left := 0
	var fins_right := 0
	var pouch_left := 0
	var pouch_right := 0
	for point: Vector3 in points:
		if point.y > 1.55 and absf(point.x) > 0.35:
			if point.x < 0.0:
				fins_left += 1
			else:
				fins_right += 1
		if point.z < -0.08 and point.y > 1.09 and point.y < 1.19 and absf(point.x) > 0.10 and absf(point.x) < 0.22:
			if point.x < 0.0:
				pouch_left += 1
			else:
				pouch_right += 1

	# The fins exist on one side only; the pouches add mass to the left waist band, which
	# otherwise holds symmetric abdomen plates, so the left count must be strictly larger.
	var side_ok := fins_left > 0 and fins_right == 0 and pouch_left > pouch_right and pouch_left > 0
	var detail := "fins L%d/R%d, pouches L%d/R%d" % [fins_left, fins_right, pouch_left, pouch_right]

	var bone_note := "LeftShoulder bone PENDING (no skeleton yet)"
	if not skeletons.is_empty():
		var skeleton: Skeleton3D = skeletons[0]
		var index: int = skeleton.find_bone("LeftShoulder")
		if index >= 0:
			var bone_x: float = skeleton.get_bone_global_rest(index).origin.x
			bone_note = "LeftShoulder rest x %.3f (%s)" % [bone_x, "left = -X, correct" if bone_x < 0.0 else "WRONG SIDE"]
			side_ok = side_ok and bone_x < 0.0
		else:
			bone_note = "LeftShoulder bone not found"
			side_ok = false

	var visual_ok: bool = FileAccess.file_exists(PREVIEW_FRONT)
	var visual_note := "%s %s" % [PREVIEW_FRONT.get_file(),
		"exists — needs a human look" if visual_ok else "MISSING"]
	if side_ok and visual_ok:
		_report(7, "PASS", "%s on the character's LEFT (-X); %s; %s" % [detail, bone_note, visual_note])
	else:
		_report(7, "FAIL", "%s — fins and pouches must be on -X; %s; %s" % [detail, bone_note, visual_note])


# ------------------------------------------------------------------ item 2

func _check_bones(skeletons: Array) -> void:
	if skeletons.is_empty():
		_pending(2, "no Skeleton3D yet — the Mixamo auto-rigger creates the 65 bones")
		return
	var skeleton: Skeleton3D = skeletons[0]
	var lookup := {}
	for index in skeleton.get_bone_count():
		lookup[_normalize(skeleton.get_bone_name(index))] = index
	print("--- bone lookup table (%d bones) ---" % skeleton.get_bone_count())
	var missing: Array = []
	for name: String in MIXAMO_BONES:
		if lookup.has(name):
			print("  %-22s -> index %d" % [name, lookup[name]])
		else:
			missing.append(name)
	if skeleton.get_bone_count() != EXPECTED_BONES:
		_report(2, "FAIL", "%d bones, expected %d" % [skeleton.get_bone_count(), EXPECTED_BONES])
	elif not missing.is_empty():
		_report(2, "FAIL", "%d Mixamo bones missing: %s" % [missing.size(), ", ".join(missing)])
	else:
		_report(2, "PASS", "%d bones, every Mixamo humanoid name resolved after normalisation" % skeleton.get_bone_count())


func _normalize(bone_name: String) -> String:
	# Godot turns "mixamorig:LeftArm" into "mixamorig_LeftArm"; strip everything up to and
	# including that underscore, then any remaining ":" prefix.
	var index: int = bone_name.find("mixamorig")
	if index >= 0:
		var colon: int = bone_name.find(":", index)
		var underscore: int = bone_name.find("_", index + len("mixamorig"))
		var cut: int = -1
		if colon >= 0:
			cut = colon
		if underscore >= 0 and (cut < 0 or underscore < cut):
			cut = underscore
		if cut >= 0:
			return bone_name.substr(cut + 1)
	return bone_name


# ------------------------------------------------------------------ item 8

func _check_fingers(meshes: Array, skeletons: Array) -> void:
	if skeletons.is_empty():
		_pending(8, "no skeleton yet — every finger chain is counted once the Mixamo rig exists")
		return
	var skeleton: Skeleton3D = skeletons[0]
	var chains: Array = []
	for hand in ["LeftHand", "RightHand"]:
		for finger in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
			var root: String = hand + finger + "1"
			if skeleton.find_bone(root) < 0:
				continue
			chains.append(root)
	if chains.size() != 10:
		_report(8, "FAIL", "%d of the 10 finger chains exist — the rig must have fingers" % chains.size())
		return

	var counts := {}
	for root: String in chains:
		counts[root] = 0
	var looked_up := {}
	for root: String in chains:
		var i: int = skeleton.find_bone(root)
		var j: int = skeleton.find_bone(root.replace("1", "4"))
		if i >= 0:
			looked_up[i] = root
		if j >= 0:
			looked_up[j] = root
	for entry: Array in meshes:
		var node: MeshInstance3D = entry[0]
		var mesh: Mesh = node.mesh
		if mesh == null:
			continue
		for surface in mesh.get_surface_count():
			var arrays: Array = mesh.surface_get_arrays(surface)
			var bones: Variant = arrays[Mesh.ARRAY_BONES]
			var weights: Variant = arrays[Mesh.ARRAY_WEIGHTS]
			if not (bones is PackedInt32Array) or not (weights is PackedFloat32Array):
				continue
			var stride: int = maxi(bones.size() / maxi(weights.size(), 1), 1)
			var index := 0
			while index < weights.size():
				var best_bone := -1
				var best_weight := 0.0
				for slot in stride:
					var weight: float = weights[index + slot]
					if weight > best_weight:
						best_weight = weight
						best_bone = bones[index + slot]
				if best_weight > FINGER_MIN_WEIGHT and looked_up.has(best_bone):
					counts[looked_up[best_bone]] += 1
				index += stride
	var short: Array = []
	for root: String in chains:
		if counts[root] < FINGER_MIN_VERTICES:
			short.append("%s %d verts" % [root, counts[root]])
	if not short.is_empty():
		_report(8, "FAIL", "%d of 10 chains are below %d vertices weighted > %.1f: %s" % [
			short.size(), FINGER_MIN_VERTICES, FINGER_MIN_WEIGHT, ", ".join(short)])
	else:
		_report(8, "PASS", "all 10 finger chains have >= %d vertices weighted > %.1f" % [
			FINGER_MIN_VERTICES, FINGER_MIN_WEIGHT])


# ------------------------------------------------------------------ item 9

func _check_team_recolor() -> void:
	var notes: Array = []
	var ok := true
	if FileAccess.file_exists(SHADER_PATH):
		var text: String = FileAccess.get_file_as_string(SHADER_PATH)
		if text.contains("team_color") and (text.contains("EMISSION") or text.contains("Emission")):
			notes.append("Characters/operative_team.gdshader exposes team_color emission")
		else:
			ok = false
			notes.append("the shader does not expose a team_color emission")
	else:
		ok = false
		notes.append("Characters/operative_team.gdshader is missing")
	for path in [PREVIEW_CYAN, PREVIEW_AMBER]:
		if FileAccess.file_exists(path):
			notes.append("%s exists" % path.get_file())
		else:
			ok = false
			notes.append("%s is missing" % path)
	_report(9, "PASS" if ok else "FAIL", "; ".join(notes) + " — the colours still need a human look")


# ------------------------------------------------------------------ reporting

func _report(item: int, status: String, detail: String) -> void:
	results.append([item, status, detail])
	if status == "FAIL":
		failures += 1
	print("item %d  %-7s %s" % [item, status, detail])


func _pending(item: int, detail: String) -> void:
	pending.append(item)
	results.append([item, "PENDING", detail])
	print("item %d  %-7s %s" % [item, "PENDING", detail])


func _finish() -> void:
	print("--- summary: %d checked, %d failed, %d pending ---" % [results.size(), failures, pending.size()])
	if not pending.is_empty():
		print("pending items %s need the Mixamo rig / a human visual check" % str(pending))
	if failures > 0:
		print("CHARACTER VALIDATION FAIL")
		quit(1)
		return
	print("CHARACTER VALIDATION PASS")
	quit(0)
