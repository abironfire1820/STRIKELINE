extends Node3D
class_name CharacterVisual

# PRD §8.4: AnimationTree wrapper and visual state controller.

@onready var animation_tree: AnimationTree = %AnimationTree

func set_move(local_dir: Vector2, speed: float) -> void:
	if animation_tree == null:
		return
	animation_tree.set("parameters/BlendSpace2D/blend_position", local_dir)

func set_stance(stance: StringName) -> void:
	if animation_tree == null:
		return
	animation_tree.set("parameters/StateMachine/current", str(stance))

func set_aim_pitch(deg: float) -> void:
	pass

func set_ads(on: bool) -> void:
	pass

func play_fire() -> void:
	pass

func play_reload(reload_time: float, weapon: StringName) -> void:
	pass

func cancel_reload() -> void:
	pass

func play_jump() -> void:
	pass

func play_death(hit_dir: Vector3, headshot: bool) -> void:
	pass

func set_expression(id: int) -> void:
	pass

func set_team_color(c: Color) -> void:
	pass

func set_weapon(id: StringName) -> void:
	pass
