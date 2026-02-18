extends Node3D

@onready var anim = $AnimationLibrary_Godot_Standard/AnimationPlayer

var dir : Vector3
var player : Node3D
enum State {IDLE, CHASING, DEAD, ATTACK}

var state = State.IDLE
var attack_distance = 1.5
var max_health: int = 100
var current_health: int

func _ready() -> void:
	current_health = max_health
	anim.play("Idle")
	
func _process(delta: float) -> void:

	if state == State.CHASING and player != null: 
		var distance_to_player = global_position.distance_to(player.global_position)
		if distance_to_player <= attack_distance:
			state = State.ATTACK
			anim.play("Punch_Cross")
		else:
			dir = player.global_position - global_position
			dir.y = 0 
			dir = dir.normalized()
			global_position += dir * 0.02
		
			var look_target = Vector3(player.global_position.x, global_position.y, player.global_position.z)
			if global_position.distance_squared_to(look_target) > 0.01:
				look_at(look_target, Vector3.UP)
	
func hit(damage: int):
	if state == State.DEAD:
		return

	current_health -= damage
	print("Enemigo recibió ", damage, " de daño. Vida restante: ", current_health)
	
	if current_health <= 0:
		current_health = 0
		state = State.DEAD
		print("¡El enemigo ha muerto!")
		anim.play("Death01")

func _on_sphere_entered(body: Node3D) -> void:
	if state == State.DEAD:
		return
		

	if body.has_method("take_damage"):
		state = State.CHASING
		anim.play("Walk")
		player = body

func _on_area_3d_body_entered(body: Node3D) -> void:
	if state == State.DEAD:
		return
		

	if body.has_method("take_damage"):
		anim.play("Walk")
		state = State.CHASING
		player = body

func _on_area_3d_body_exited(body: Node3D) -> void:
	if state == State.DEAD:
		return
		

	if body == player:
		anim.play("Idle")
		state = State.IDLE
		player = null


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "Punch_Cross" and state == State.ATTACK:
		
	
		if player != null:
			var distance_to_player = global_position.distance_to(player.global_position)
			if distance_to_player <= attack_distance + 0.5:
				
				if player.has_method("take_damage"):
					player.take_damage(20)
					
		state = State.CHASING
		anim.play("Walk")
