extends Control

# Main menu screen: placeholder until M12 menus are implemented.

@onready var fps_label: Label = %FPSLabel


func _process(_delta: float) -> void:
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
