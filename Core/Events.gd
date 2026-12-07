extends Node

# Provides a typed project-wide signal for cross-system events.

signal event_published(event_name: StringName, payload: Dictionary)


func publish(event_name: StringName, payload: Dictionary = {}) -> void:
	if event_name.is_empty():
		push_error("Events.publish: event_name must not be empty")
		return
	event_published.emit(event_name, payload)
