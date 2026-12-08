extends Control

# Main menu screen: placeholder until M12 menus are implemented.

@onready var fps_label: Label = %FPSLabel


func _ready() -> void:
	# Ensure label exists
	if fps_label == null:
		fps_label = get_node_or_null("FPSLabel")


func _process(_delta: float) -> void:
	var fps: int = Engine.get_frames_per_second()
	if fps == 0:
		# Fallback: calculate from delta time
		fps = int(1.0 / _delta) if _delta > 0 else 0
	fps_label.text = "FPS: %d" % fps
