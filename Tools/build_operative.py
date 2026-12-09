"""Builds the STRIKELINE operative mesh (PRD section 7.9) without any external asset.

Run headless from the repo root:
  blender -b --factory-startup --python Tools/build_operative.py -- [--render]

The reference is Characters/reference/front_team_a.png (CYAN) and front_team_b.png (AMBER):
black hard-surface armour with glowing team-coloured seams, angular helmet with a V visor,
3 swept fins + magazine pouches on the character's LEFT, quilted under-suit, chunky boots.

Conventions (PRD 7.9 item 7): front is +Y, up is +Z, the character's LEFT is -X. After the
glTF export Godot sees front -Z, up +Y, left -X, which matches Godot's forward.

Output: Characters/mesh/operative_source.blend, operative_source.glb, operative_source.fbx,
        Preview/validate_front.png, Preview/team_colors_front.png, Preview/team_colors_back.png
"""

from __future__ import annotations

import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MESH_DIR = os.path.join(ROOT, "Characters", "mesh")
PREVIEW_DIR = os.path.join(ROOT, "Preview")

HEIGHT = 1.75
TEAM_CYAN = (0.184, 0.816, 1.0)
TEAM_AMBER = (1.0, 0.690, 0.125)

PARTS: list[bpy.types.Object] = []


# --------------------------------------------------------------------------- helpers

def _clear_scene() -> None:
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.objects):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def _color_attribute(obj: bpy.types.Object) -> bpy.types.Attribute:
    mesh = obj.data
    attribute = mesh.color_attributes.get("Color")
    if attribute is None:
        attribute = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    return attribute


def _paint(obj: bpy.types.Object, glow: float, suit: float) -> None:
    attribute = _color_attribute(obj)
    color = (glow, suit, 0.0, 1.0)
    for index in range(len(obj.data.loops)):
        attribute.data[index].color = color


def _finish(obj: bpy.types.Object, name: str, bevel: float, glow: float, suit: float) -> bpy.types.Object:
    obj.name = name
    if bevel > 0.0:
        modifier = obj.modifiers.new("bevel", "BEVEL")
        modifier.width = bevel
        modifier.segments = 1
        modifier.limit_method = "ANGLE"
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    _paint(obj, glow, suit)
    PARTS.append(obj)
    return obj


def add_box(name: str, center: Vector, size: Vector, *, rot: Vector = Vector((0, 0, 0)),
            bevel: float = 0.008, glow: float = 0.0, suit: float = 0.0) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center, rotation=rot)
    obj = bpy.context.object
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish(obj, name, bevel, glow, suit)


def add_cyl(name: str, center: Vector, radius: float, depth: float, *, vertices: int = 10,
            rot: Vector = Vector((0, 0, 0)), bevel: float = 0.006,
            glow: float = 0.0, suit: float = 0.0) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth,
                                        location=center, rotation=rot)
    obj = bpy.context.object
    return _finish(obj, name, bevel, glow, suit)


def add_sphere(name: str, center: Vector, radius: float, *, segments: int = 12, rings: int = 6,
               scale: Vector = Vector((1, 1, 1)), bevel: float = 0.0,
               glow: float = 0.0, suit: float = 0.0) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius,
                                         location=center)
    obj = bpy.context.object
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish(obj, name, bevel, glow, suit)


def add_frustum(name: str, center: Vector, size: Vector, top: float, *, rot: Vector = Vector((0, 0, 0)),
                bevel: float = 0.008, glow: float = 0.0, suit: float = 0.0) -> bpy.types.Object:
    """A box whose top face is scaled by `top` (0..1.5), for tapered armour plates."""
    mesh = bpy.data.meshes.new(name)
    half_x, half_y, half_z = size.x * 0.5, size.y * 0.5, size.z * 0.5
    top_x, top_y = half_x * top, half_y * top
    verts = [
        (-half_x, -half_y, -half_z), (half_x, -half_y, -half_z),
        (half_x, half_y, -half_z), (-half_x, half_y, -half_z),
        (-top_x, -top_y, half_z), (top_x, -top_y, half_z),
        (top_x, top_y, half_z), (-top_x, top_y, half_z),
    ]
    faces = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = center
    obj.rotation_euler = Euler(rot, "XYZ")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.select_set(False)
    return _finish(obj, name, bevel, glow, suit)


def add_bar(name: str, start: Vector, end: Vector, width: float, thickness: float, *,
            glow: float = 1.0, suit: float = 0.0, bevel: float = 0.0) -> bpy.types.Object:
    """A thin glowing strip between two points, used for the team-coloured seams."""
    direction = end - start
    length = direction.length
    center = (start + end) * 0.5
    quaternion = Vector((1, 0, 0)).rotation_difference(direction.normalized())
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center)
    obj = bpy.context.object
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = quaternion
    obj.scale = Vector((length, thickness, width))
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    return _finish(obj, name, bevel, glow, suit)


def mirror_x(obj: bpy.types.Object, name: str) -> bpy.types.Object:
    duplicate = obj.copy()
    duplicate.data = obj.data.copy()
    duplicate.name = name
    bpy.context.collection.objects.link(duplicate)
    duplicate.matrix_world = Matrix.Diagonal((-1, 1, 1, 1)) @ obj.matrix_world
    bpy.context.view_layer.objects.active = duplicate
    duplicate.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    duplicate.select_set(False)
    PARTS.append(duplicate)
    return duplicate


# --------------------------------------------------------------------------- body

def build_torso() -> None:
    # Pelvis and belt.
    add_box("pelvis", Vector((0, 0, 0.985)), Vector((0.30, 0.20, 0.14)), bevel=0.012)
    add_box("belt", Vector((0, 0, 1.065)), Vector((0.33, 0.225, 0.045)), bevel=0.006)
    add_cyl("belt_buckle", Vector((0, 0.118, 1.065)), 0.030, 0.020,
            rot=Vector((math.radians(90), 0, 0)), bevel=0.004)
    for side in (-1, 1):
        add_box("belt_pouch_%d" % side, Vector((0.125 * side, 0.108, 1.055)),
                Vector((0.055, 0.035, 0.045)), bevel=0.004)
    # Magazine pouches sit on the character's LEFT (PRD 7.9 item 7): -X.
    add_box("mag_pouch_a", Vector((-0.155, 0.105, 1.115)), Vector((0.055, 0.045, 0.075)), bevel=0.004)
    add_box("mag_pouch_b", Vector((-0.155, 0.062, 1.115)), Vector((0.055, 0.035, 0.070)), bevel=0.004)

    # Abdomen (quilted under-suit) and chest plates.
    add_frustum("abdomen", Vector((0, 0, 1.165)), Vector((0.315, 0.20, 0.16)), 1.22,
                bevel=0.010, suit=1.0)
    add_frustum("chest", Vector((0, -0.005, 1.332)), Vector((0.475, 0.250, 0.195)), 1.10,
                bevel=0.014)
    add_box("chest_ridge", Vector((0, 0.108, 1.335)), Vector((0.036, 0.030, 0.190)), bevel=0.005)
    add_frustum("hips", Vector((0, 0, 0.928)), Vector((0.33, 0.215, 0.115)), 1.14, bevel=0.010)
    add_box("chest_plate_r", Vector((-0.100, 0.112, 1.372)), Vector((0.195, 0.032, 0.150)),
            rot=Vector((0, 0, math.radians(-4))), bevel=0.008)
    add_box("chest_plate_l", Vector((0.100, 0.112, 1.372)), Vector((0.195, 0.032, 0.150)),
            rot=Vector((0, 0, math.radians(4))), bevel=0.008)
    add_box("ab_plate", Vector((0, 0.098, 1.185)), Vector((0.200, 0.028, 0.115)), bevel=0.006)
    for side in (-1, 1):
        add_box("flank_plate_%d" % side, Vector((0.145 * side, 0.045, 1.160)),
                Vector((0.040, 0.120, 0.130)), bevel=0.006)
    # Back: spine plate and a left magazine pouch (reference back view).
    add_box("back_plate", Vector((0, -0.122, 1.335)), Vector((0.36, 0.030, 0.165)), bevel=0.008)
    add_box("back_pouch", Vector((-0.145, -0.128, 1.175)), Vector((0.075, 0.040, 0.085)), bevel=0.004)

    # Glowing chest seams (reference: a V from each shoulder to the sternum and down the abdomen).
    add_bar("glow_chest_r", Vector((-0.20, 0.115, 1.425)), Vector((-0.015, 0.118, 1.320)), 0.010, 0.006)
    add_bar("glow_chest_l", Vector((0.20, 0.115, 1.425)), Vector((0.015, 0.118, 1.320)), 0.010, 0.006)
    add_bar("glow_abdomen_r", Vector((-0.10, 0.100, 1.220)), Vector((-0.055, 0.100, 1.120)), 0.008, 0.005)
    add_bar("glow_abdomen_l", Vector((0.10, 0.100, 1.220)), Vector((0.055, 0.100, 1.120)), 0.008, 0.005)
    add_bar("glow_waist", Vector((-0.16, 0.098, 1.055)), Vector((0.16, 0.098, 1.055)), 0.007, 0.005)
    add_bar("glow_back_r", Vector((-0.17, -0.122, 1.400)), Vector((-0.035, -0.122, 1.245)), 0.009, 0.005)
    add_bar("glow_back_l", Vector((0.17, -0.122, 1.400)), Vector((0.035, -0.122, 1.245)), 0.009, 0.005)

    # Collar.
    add_cyl("collar", Vector((0, 0, 1.455)), 0.105, 0.075, vertices=12, bevel=0.006)


def build_head() -> None:
    add_cyl("neck", Vector((0, 0, 1.455)), 0.060, 0.090, vertices=10, bevel=0.0, suit=1.0)
    # Angular helmet: a main dome plus a face plate and a chin guard.
    add_sphere("helmet", Vector((0, 0.005, 1.640)), 0.122, segments=12, rings=6,
               scale=Vector((1.0, 1.10, 1.18)), bevel=0.0)
    add_box("face_plate", Vector((0, 0.104, 1.615)), Vector((0.175, 0.048, 0.160)),
            rot=Vector((math.radians(-8), 0, 0)), bevel=0.006)
    add_box("chin_guard", Vector((0, 0.080, 1.515)), Vector((0.130, 0.065, 0.060)), bevel=0.005)
    add_box("helmet_crest", Vector((0, -0.010, 1.735)), Vector((0.040, 0.190, 0.035)), bevel=0.004)
    add_box("helmet_ear_r", Vector((-0.118, 0.005, 1.615)), Vector((0.024, 0.095, 0.080)), bevel=0.004)
    add_box("helmet_ear_l", Vector((0.118, 0.005, 1.615)), Vector((0.024, 0.095, 0.080)), bevel=0.004)
    # V visor (the only strongly emissive part of the head).
    add_bar("visor_r", Vector((-0.075, 0.125, 1.640)), Vector((0.0, 0.135, 1.585)), 0.020, 0.010)
    add_bar("visor_l", Vector((0.075, 0.125, 1.640)), Vector((0.0, 0.135, 1.585)), 0.020, 0.010)


def build_shoulders() -> None:
    # Left pauldron gets the reference's 3 swept fins (character's left = -X).
    add_frustum("pauldron_left", Vector((-0.272, 0.000, 1.432)), Vector((0.185, 0.225, 0.115)),
                0.72, rot=Vector((0, math.radians(-14), 0)), bevel=0.010)
    # 3 swept fins rooted on the pauldron top, reaching up and back (PRD 7.9 item 7: LEFT side).
    # Three separate blades that fan out so they read from the front view too.
    for index, (base, tip) in enumerate([
        (Vector((-0.300, 0.070, 1.470)), Vector((-0.435, 0.050, 1.700))),
        (Vector((-0.320, 0.000, 1.455)), Vector((-0.520, -0.020, 1.640))),
        (Vector((-0.310, -0.070, 1.470)), Vector((-0.470, -0.090, 1.575))),
    ]):
        add_bar("shoulder_fin_%d" % index, base, tip, 0.050, 0.016, glow=0.0)
    add_bar("glow_pauldron", Vector((-0.335, 0.108, 1.400)), Vector((-0.205, 0.108, 1.400)), 0.009, 0.005)

    add_frustum("pauldron_right", Vector((0.272, 0.000, 1.432)), Vector((0.185, 0.225, 0.115)),
                0.72, rot=Vector((0, math.radians(14), 0)), bevel=0.010)
    add_bar("glow_pauldron_r", Vector((0.205, 0.108, 1.400)), Vector((0.335, 0.108, 1.400)), 0.009, 0.005)


def build_arm(side: int) -> None:
    """side = -1 is the character's LEFT (-X); +1 is the right."""
    x = lambda value: value * side  # noqa: E731
    add_box("shoulder_cap_%d" % side, Vector((x(0.315), 0.000, 1.462)),
            Vector((0.115, 0.190, 0.055)), bevel=0.008)
    add_cyl("upper_arm_%d" % side, Vector((x(0.360), 0, 1.432)), 0.072, 0.155,
            rot=Vector((0, math.radians(90), 0)), vertices=10, bevel=0.006, suit=1.0)
    add_box("elbow_%d" % side, Vector((x(0.445), 0, 1.432)), Vector((0.078, 0.108, 0.108)), bevel=0.008)
    add_cyl("forearm_%d" % side, Vector((x(0.535), 0, 1.432)), 0.066, 0.120,
            rot=Vector((0, math.radians(90), 0)), vertices=10, bevel=0.006)
    add_box("forearm_plate_%d" % side, Vector((x(0.545), 0.058, 1.432)),
            Vector((0.125, 0.030, 0.078)), bevel=0.005)
    add_cyl("wrist_%d" % side, Vector((x(0.605), 0, 1.432)), 0.056, 0.030,
            rot=Vector((0, math.radians(90), 0)), vertices=10, bevel=0.004)
    add_box("hand_%d" % side, Vector((x(0.650), 0, 1.428)), Vector((0.070, 0.100, 0.052)), bevel=0.006)
    # 5 fingers, short boxes, T-pose (spread along Y).
    for finger in range(5):
        add_box("finger_%d_%d" % (side, finger),
                Vector((x(0.700), 0.040 - finger * 0.020, 1.428)),
                Vector((0.052, 0.015, 0.023)), bevel=0.0, glow=0.0, suit=0.0)
    add_bar("glow_forearm_%d" % side, Vector((x(0.485), 0.062, 1.452)),
            Vector((x(0.600), 0.062, 1.452)), 0.008, 0.005)
    add_bar("glow_wrist_%d" % side, Vector((x(0.605), 0.056, 1.390)),
            Vector((x(0.605), 0.056, 1.470)), 0.007, 0.005)


def build_leg(side: int) -> None:
    x = lambda value: value * side  # noqa: E731
    add_frustum("thigh_%d" % side, Vector((x(0.110), 0, 0.790)), Vector((0.155, 0.170, 0.320)),
                1.10, bevel=0.010, suit=1.0)
    # Thigh guard on the outside, wrapping slightly to the front.
    add_box("thigh_guard_%d" % side, Vector((x(0.190), 0.030, 0.755)),
            Vector((0.045, 0.150, 0.300)), bevel=0.008)
    add_box("thigh_plate_%d" % side, Vector((x(0.120), 0.098, 0.770)),
            Vector((0.130, 0.030, 0.240)), bevel=0.008)
    add_box("knee_%d" % side, Vector((x(0.112), 0.060, 0.540)), Vector((0.130, 0.070, 0.120)),
            bevel=0.010)
    add_box("knee_plate_%d" % side, Vector((x(0.110), 0.100, 0.545)), Vector((0.085, 0.035, 0.080)),
            bevel=0.006)
    add_frustum("shin_%d" % side, Vector((x(0.108), 0.005, 0.350)), Vector((0.145, 0.160, 0.330)),
                0.78, bevel=0.010, suit=1.0)
    add_box("greave_%d" % side, Vector((x(0.108), 0.088, 0.355)), Vector((0.120, 0.032, 0.285)),
            bevel=0.008)
    add_box("boot_%d" % side, Vector((x(0.108), 0.040, 0.115)), Vector((0.150, 0.255, 0.125)),
            bevel=0.010)
    add_box("sole_%d" % side, Vector((x(0.108), 0.045, 0.026)), Vector((0.160, 0.270, 0.052)),
            bevel=0.006)
    add_box("ankle_%d" % side, Vector((x(0.108), 0.022, 0.192)), Vector((0.135, 0.160, 0.062)),
            bevel=0.006)
    # Glow seams: down the thigh guard, the shin and around the boot.
    add_bar("glow_thigh_%d" % side, Vector((x(0.190), 0.078, 0.880)),
            Vector((x(0.185), 0.078, 0.640)), 0.008, 0.005)
    add_bar("glow_knee_%d" % side, Vector((x(0.150), 0.100, 0.585)),
            Vector((x(0.070), 0.100, 0.585)), 0.007, 0.005)
    add_bar("glow_shin_%d" % side, Vector((x(0.150), 0.092, 0.430)),
            Vector((x(0.150), 0.092, 0.290)), 0.008, 0.005)
    add_bar("glow_ankle_%d" % side, Vector((x(0.045), 0.105, 0.190)),
            Vector((x(0.170), 0.105, 0.190)), 0.009, 0.005)


# --------------------------------------------------------------------------- assembly

def build_character() -> bpy.types.Object:
    build_torso()
    build_head()
    build_shoulders()
    for side in (-1, 1):
        build_arm(side)
        build_leg(side)

    bpy.ops.object.select_all(action="DESELECT")
    for obj in PARTS:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]
    bpy.ops.object.join()
    body = bpy.context.object
    body.name = "operative_body"

    # One material for the whole mesh (PRD 7.9 item 1), driven by the two vertex-colour masks:
    # R = team-colour glow, G = quilted under-suit.
    material = bpy.data.materials.new("operative_team")
    material.use_nodes = True
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    nodes.clear()
    output = nodes.new("ShaderNodeOutputMaterial")
    shader = nodes.new("ShaderNodeBsdfPrincipled")
    shader.inputs["Metallic"].default_value = 0.55
    shader.inputs["Roughness"].default_value = 0.48
    color_attribute = nodes.new("ShaderNodeVertexColor")
    color_attribute.layer_name = "Color"
    separate = nodes.new("ShaderNodeSeparateRGB")
    armor_mix = nodes.new("ShaderNodeMixRGB")
    armor_mix.blend_type = "MIX"
    armor_mix.inputs["Color1"].default_value = (0.012, 0.013, 0.016, 1.0)
    armor_mix.inputs["Color2"].default_value = (0.030, 0.033, 0.038, 1.0)
    team = nodes.new("ShaderNodeRGB")
    team.name = "TeamColor"
    team.outputs["Color"].default_value = (*TEAM_CYAN, 1.0)
    strength = nodes.new("ShaderNodeMath")
    strength.operation = "MULTIPLY"
    strength.inputs[1].default_value = 7.0
    links.new(color_attribute.outputs["Color"], separate.inputs["Image"])
    links.new(separate.outputs["G"], armor_mix.inputs["Fac"])
    links.new(armor_mix.outputs["Color"], shader.inputs["Base Color"])
    links.new(separate.outputs["R"], strength.inputs[0])
    links.new(strength.outputs[0], shader.inputs["Emission Strength"])
    links.new(team.outputs["Color"], shader.inputs["Emission Color"])
    links.new(shader.outputs["BSDF"], output.inputs["Surface"])
    body.data.materials.append(material)

    # Normalise the transform and drop the mesh onto the floor (feet at z = 0).
    body.location = Vector((0, 0, 0))
    body.rotation_euler = Euler((0, 0, 0))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    floor = min(vertex.co.z for vertex in body.data.vertices)
    body.data.transform(Matrix.Translation(Vector((0.0, 0.0, -floor))))
    # PRD 7.9 item 3: the finished mesh is exactly 1.75 m tall.
    top = max(vertex.co.z for vertex in body.data.vertices)
    if top > 0.0:
        body.data.transform(Matrix.Diagonal(Vector((HEIGHT / top, HEIGHT / top, HEIGHT / top, 1.0))))
    bpy.ops.object.shade_flat()
    return body


def report(body: bpy.types.Object) -> dict:
    mesh = body.data
    triangle_count = sum(len(polygon.vertices) - 2 for polygon in mesh.polygons)
    minimum = Vector((1e9, 1e9, 1e9))
    maximum = Vector((-1e9, -1e9, -1e9))
    for vertex in mesh.vertices:
        for axis in range(3):
            minimum[axis] = min(minimum[axis], vertex.co[axis])
            maximum[axis] = max(maximum[axis], vertex.co[axis])
    return {
        "triangles": triangle_count,
        "height": maximum.z - minimum.z,
        "feet_z": minimum.z,
        "width": maximum.x - minimum.x,
        "materials": len(mesh.materials),
        "vertices": len(mesh.vertices),
    }


# --------------------------------------------------------------------------- render

def _add_camera(name: str, location: Vector, look_at: Vector) -> bpy.types.Object:
    camera_data = bpy.data.cameras.new(name)
    camera_data.lens = 50
    camera = bpy.data.objects.new(name, camera_data)
    bpy.context.collection.objects.link(camera)
    camera.location = location
    direction = look_at - location
    camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    return camera


def _setup_lighting() -> None:
    for name, location, energy, size in [
        ("key", Vector((2.4, 3.0, 3.2)), 500.0, 2.5),
        ("fill", Vector((-3.0, 2.4, 1.8)), 220.0, 2.5),
        ("rim", Vector((0.4, -3.4, 3.0)), 380.0, 2.0),
    ]:
        light_data = bpy.data.lights.new(name, "AREA")
        light_data.energy = energy
        light_data.size = size
        light = bpy.data.objects.new(name, light_data)
        bpy.context.collection.objects.link(light)
        light.location = location
        light.rotation_euler = (Vector((0, 0, 1.0)) - location).to_track_quat("-Z", "Y").to_euler()

    world = bpy.data.worlds.new("preview_world")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.62, 0.63, 0.65, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    bpy.context.scene.world = world


def _label(text: str, location: Vector, rotation: Vector) -> None:
    font_curve = bpy.data.curves.new("label", "FONT")
    font_curve.body = text
    font_curve.size = 0.12
    label = bpy.data.objects.new("label_" + text, font_curve)
    bpy.context.collection.objects.link(label)
    label.location = location
    label.rotation_euler = rotation


def render_previews(body_name: str) -> list[str]:
    _setup_lighting()
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 640
    scene.render.resolution_y = 960
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = "PNG"

    _label("LEFT", Vector((-0.52, 1.30, 1.980)), Vector((math.radians(90), 0, math.radians(180))))
    _label("RIGHT", Vector((0.60, 1.30, 1.980)), Vector((math.radians(90), 0, math.radians(180))))

    written: list[str] = []
    material = bpy.data.materials["operative_team"]
    for team_name, color, views in [
        ("cyan", TEAM_CYAN, [("validate_front", 2.9), ("team_colors_back", -2.9)]),
        ("amber", TEAM_AMBER, [("team_colors_front", 2.9)]),
    ]:
        material.node_tree.nodes["TeamColor"].outputs["Color"].default_value = (*color, 1.0)
        for view_name, y in views:
            camera = _add_camera("camera_" + view_name + "_" + team_name,
                                 Vector((0.0, y * 1.6, 0.95)), Vector((0.0, 0.0, 0.92)))
            scene.camera = camera
            path = os.path.join(PREVIEW_DIR, view_name + ".png") if team_name == "cyan" \
                else os.path.join(PREVIEW_DIR, view_name + ".png")
            if team_name == "cyan" and view_name == "validate_front":
                path = os.path.join(PREVIEW_DIR, "validate_front.png")
            elif team_name == "cyan":
                path = os.path.join(PREVIEW_DIR, "team_colors_back.png")
            else:
                path = os.path.join(PREVIEW_DIR, "team_colors_front.png")
            scene.render.filepath = path
            bpy.ops.render.render(write_still=True)
            written.append(path)
            bpy.data.objects.remove(camera, do_unlink=True)
    for name in ("label_LEFT", "label_RIGHT"):
        object_to_remove = bpy.data.objects.get(name)
        if object_to_remove is not None:
            bpy.data.objects.remove(object_to_remove, do_unlink=True)
    return written


# --------------------------------------------------------------------------- main

def main() -> None:
    arguments = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    do_render = "--render" in arguments

    _clear_scene()
    os.makedirs(MESH_DIR, exist_ok=True)
    os.makedirs(PREVIEW_DIR, exist_ok=True)

    body = build_character()
    stats = report(body)
    print("OPERATIVE_STATS", stats)

    blend_path = os.path.join(MESH_DIR, "operative_source.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)

    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.export_scene.gltf(filepath=os.path.join(MESH_DIR, "operative_source.glb"),
                              export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(MESH_DIR, "operative_source.fbx"),
                             use_selection=True, apply_scale_options="FBX_SCALE_ALL",
                             object_types={"MESH"})

    if do_render:
        for path in render_previews(body.name):
            print("PREVIEW", path)


main()
