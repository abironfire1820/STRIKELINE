extends Node3D
class_name WeaponView

# PRD §8.6 / §11: Weapon attachment, grip sockets, fire, ADS, spread, recoil, reload.

@export var weapon_id: String = "KESTREL_AR"

var grip_offset: Vector3 = Vector3.ZERO
var grip_rot: Vector3 = Vector3.ZERO

func setup(id: String) -> void:
	weapon_id = id

func fire() -> bool:
	return true

func reload() -> void:
	pass
