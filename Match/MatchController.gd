extends Node
class_name MatchController

# PRD §13: Match offline rules, teams, spawn manager, score.

var score_team_a: int = 0
var score_team_b: int = 0
var match_time_remaining: float = 600.0 # 10 minutes

func _ready() -> void:
	pass
