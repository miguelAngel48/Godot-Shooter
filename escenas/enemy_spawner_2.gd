extends Node3D

@export var enemy : PackedScene

func _ready() -> void:
	for marker in get_children():
		spawn_enemy(marker)
func spawn_enemy(m):
			var e=enemy.instantiate()
			add_child(e)
			e.global_position =m.global_position
		
