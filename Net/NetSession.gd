extends Node
class_name NetSession

# PRD §14: ENet LAN networking.

var peer: ENetMultiplayerPeer = null

func host_room(name: String) -> void:
	pass

func join_room(address: String) -> void:
	pass
