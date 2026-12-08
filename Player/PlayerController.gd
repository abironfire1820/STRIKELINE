extends CharacterBody3D
class_name PlayerController

# PRD §9.1: Base movement and physics from controls.json

const GameConfigScript = preload("res://Core/GameConfig.gd")

var walk_speed: float = 2.4
var jog_speed: float = 4.2
var sprint_speed: float = 6.4
var gravity: float = 20.0
var jump_velocity: float = 6.0

func _ready() -> void:
	var controls: Dictionary = GameConfigScript.get_data("controls")
	walk_speed = float(controls.get("walk_speed", 2.4))
	jog_speed = float(controls.get("jog_speed", 4.2))
	sprint_speed = float(controls.get("sprint_speed", 6.4))
	gravity = float(controls.get("gravity", 20.0))
	jump_velocity = float(controls.get("jump_velocity", 6.0))

func _physics_process(delta: float) -> void:
	# Add gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	move_and_slide()
