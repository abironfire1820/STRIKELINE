extends Node
class_name SpawnManager

# PRD §13.4: Spawn selection and protection.

func get_spawn_point(team_id: String) -> Vector3:
	return Vector3(0, 0.05, 0)
