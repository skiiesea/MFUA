extends Area3D

var display_name: String = "CAMPFIRE"


func _ready() -> void:
	add_to_group("campfires")


func interact(player: Node) -> void:
	if player.has_method("show_notification"):
		player.show_notification("CAMPFIRE IS READY")
