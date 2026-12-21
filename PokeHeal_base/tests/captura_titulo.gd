extends Node
func _ready() -> void:
	var p: Node = load("res://escenas/principal.tscn").instantiate()
	add_child(p)
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/shots/titulo.png")
	get_tree().quit()
