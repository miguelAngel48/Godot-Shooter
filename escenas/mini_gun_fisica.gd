extends RigidBody3D
@export var weapon_name : String = "MiniGun"
@export var weapon_to_equip: PackedScene
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
func get_weapon_scene():
	return weapon_to_equip
