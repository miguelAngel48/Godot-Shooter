# ProtoController v1.0 by Brackeys
# CC0 License
# Intended for rapid prototyping of first-person games.
# Happy prototyping!

extends CharacterBody3D

## Can we move around?
@export var can_move : bool = true
## Are we affected by gravity?
@export var has_gravity : bool = true
## Can we press to jump?
@export var can_jump : bool = true
## Can we hold to run?
@export var can_sprint : bool = false
## Can we press to enter freefly mode (noclip)?
@export var can_freefly : bool = false
@export var game_over_screen : Control = $"../CanvasLayer/Control2/GameOverScreen"
@export_group("Speeds")
## Look around rotation speed.
@export var look_speed : float = 0.002
## Normal speed.
@export var base_speed : float = 7.0
## Speed of jump.
@export var jump_velocity : float = 4.5
## How fast do we run?
@export var sprint_speed : float = 10.0
## How fast do we freefly?
@export var freefly_speed : float = 25.0

@export_group("Stats & UI")

@export var health_label : Label
var max_health : int = 100
@export var damage_overlay : ColorRect
var current_health : int

@export_group("Input Actions")
## Name of Input Action to move Left.
@export var input_left : String = "ui_left"
## Name of Input Action to move Right.
@export var input_right : String = "ui_right"
## Name of Input Action to move Forward.
@export var input_forward : String = "ui_up"
## Name of Input Action to move Backward.
@export var input_back : String = "ui_down"
## Name of Input Action to Jump.
@export var input_jump : String = "ui_accept"
## Name of Input Action to Sprint.
@export var input_sprint : String = "sprint"
## Name of Input Action to toggle freefly mode.
@export var input_freefly : String = "freefly"

@export var input_drop : String = "drop"
var mouse_captured : bool = false
var look_rotation : Vector2
var move_speed : float = 0.0
var freeflying : bool = false

## IMPORTANT REFERENCES
@onready var head: Node3D = $Head
@onready var collider: CollisionShape3D = $Collider
@onready var hand : Node3D = find_child("hand", true, false)
@onready var cach_weapons =$Head/Camera3D/RayCastCacher
@onready var interact_label: Label = $"../CanvasLayer/Control2/InteractLabel"
var current_weapon_index: int = 0
func _ready() -> void:
	current_health = max_health
	if health_label != null:
		health_label.text = str(current_health)
		
	if damage_overlay != null:
		damage_overlay.modulate.a = 0.0	
	check_input_mappings()
	look_rotation.y = rotation.y
	look_rotation.x = head.rotation.x
	switch_weapon(0)
func shoot():
	var ray = $Head/Camera3D/RayCast3D
	
	if ray.is_colliding():
		var collider = ray.get_collider()
		
		var damage_amount = 0

		if hand.get_child_count() > 0:
			var current_weapon = hand.get_child(current_weapon_index)
			var weapon_damage = current_weapon.get("damage")
			if weapon_damage != null:
				damage_amount = weapon_damage
	
		if collider.has_method("hit"):
			collider.hit(damage_amount)
			print("¡Pium! Enemigo golpeado directo. Daño causado: ", damage_amount)
			
		elif collider.get_parent().has_method("hit"):
			collider.get_parent().hit(damage_amount)
			print("¡Pium! Enemigo golpeado en el padre. Daño causado: ", damage_amount)

func _input(event: InputEvent) -> void:
	# Captura del ratón con botón derecho
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			capture_mouse()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			shoot() 
	if event.is_action_pressed("interact"):
		check_pickup()
	
	# Movimiento del ratón
	elif event is InputEventMouseMotion and mouse_captured:
		rotate_look(event.relative)

	# Toggle freefly mode con action
	if can_freefly and Input.is_action_just_pressed(input_freefly):
		if not freeflying:
			enable_freefly()
		else:
			disable_freefly()
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_1:
			switch_weapon(0) 
		elif event.keycode == KEY_2:
			switch_weapon(1) 
		elif event.keycode == KEY_3:
			switch_weapon(2) 
	if Input.is_action_just_pressed(input_drop):
		drop_weapon()
		
func _physics_process(delta: float) -> void:
	# If freeflying, handle freefly and nothing else
	if can_freefly and freeflying:
		var input_dir := Input.get_vector(input_left, input_right, input_forward, input_back)
		var motion := (head.global_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		motion *= freefly_speed * delta
		move_and_collide(motion)
	
	# Apply gravity to velocity
	if has_gravity:
		if not is_on_floor():
			velocity += get_gravity() * delta

	# Apply jumping
	if can_jump:
		if Input.is_action_just_pressed(input_jump) and is_on_floor():
			velocity.y = jump_velocity

	# Modify speed based on sprinting
	if can_sprint and Input.is_action_pressed(input_sprint):
			move_speed = sprint_speed
	else:
		move_speed = base_speed

	# Apply desired movement to velocity
	if can_move:
		var input_dir := Input.get_vector(input_left, input_right, input_forward, input_back)
		var move_dir := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
		if move_dir:
			velocity.x = move_dir.x * move_speed
			velocity.z = move_dir.z * move_speed
		else:
			velocity.x = move_toward(velocity.x, 0, move_speed)
			velocity.z = move_toward(velocity.z, 0, move_speed)
	else:
		velocity.x = 0
		velocity.y = 0
	
	# Use velocity to actually move
	move_and_slide()
	if cach_weapons.is_colliding():
		var obj = cach_weapons.get_collider()
		
		
		if is_instance_valid(obj): 
			if obj.has_method("get_weapon_scene"):
				
				var w_name = obj.get("weapon_name")
				if w_name == null: w_name = "Arma"
				
				interact_label.text = "Presiona T para recoger " + str(w_name)
				interact_label.visible = true
			else:
				interact_label.visible = false
		else:
			interact_label.visible = false
	else:
		if interact_label != null:
			interact_label.visible = false

	
func check_pickup():
	if cach_weapons.is_colliding():
		var obj = cach_weapons.get_collider()
		if obj.has_method("get_weapon_scene"):
			var scene = obj.get_weapon_scene()
			pick_up_weapon(scene)
			obj.queue_free()
			
func pick_up_weapon(weapon_scene: PackedScene) -> void:
	if hand == null or weapon_scene == null: return
	var temp_weapon = weapon_scene.instantiate()
	var weapon_name = temp_weapon.name
	var existing_weapon = hand.find_child(weapon_name, true, false)
	if existing_weapon:
		existing_weapon.is_unlocked = true
		existing_weapon.visible = true
		temp_weapon.queue_free()
		current_weapon_index = existing_weapon.get_index()
	else:
			hand.add_child(temp_weapon)
			temp_weapon.position = Vector3(0.3, -0.3, -0.5)
			temp_weapon.rotation_degrees = Vector3(0, 90, 0)
			if "is_unlocked" in temp_weapon:
				temp_weapon.is_unlocked = true
				current_weapon_index = temp_weapon.get_index()
	switch_weapon(current_weapon_index)
		
			
		
		
		
		
			
		
		

	
	
	
## Rotate us to look around.
## Base of controller rotates around y (left/right). Head rotates around x (up/down).
## Modifies look_rotation based on rot_input, then resets basis and rotates by look_rotation.
func rotate_look(rot_input : Vector2):
	look_rotation.x -= rot_input.y * look_speed
	look_rotation.x = clamp(look_rotation.x, deg_to_rad(-85), deg_to_rad(85))
	look_rotation.y -= rot_input.x * look_speed
	transform.basis = Basis()
	rotate_y(look_rotation.y)
	head.transform.basis = Basis()
	head.rotate_x(look_rotation.x)


func enable_freefly():
	collider.disabled = true
	freeflying = true
	velocity = Vector3.ZERO

func disable_freefly():
	collider.disabled = false
	freeflying = false


func capture_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	mouse_captured = true


func release_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	mouse_captured = false
	
func take_damage(amount: int) -> void:
	current_health -= amount
	if current_health < 0:
		current_health = 0
		
	if health_label != null:
		health_label.text = str(current_health)
		
	if damage_overlay != null:
		var tween = get_tree().create_tween()
		tween.tween_property(damage_overlay, "modulate:a", 0.3, 0.1)
		tween.tween_property(damage_overlay, "modulate:a", 0.0, 0.3)
		
	print("¡El jugador recibió ", amount, " de daño! Vida restante: ", current_health)
	
	if current_health <= 0:
		die()
		
func die():
	print("El jugador ha muerto.")
	can_move = false 
	release_mouse() 
	
	if game_over_screen != null:
		game_over_screen.visible = true
	
	
	await get_tree().create_timer(3.0).timeout
	
	
	get_tree().reload_current_scene()

func switch_weapon(index: int) -> void:
	if index >= hand.get_child_count(): return
	var weapon_to_check = hand.get_child(index)
	
	if weapon_to_check.get("is_unlocked") == false:
		print("No tienes esta arma en tu inventario.")
		return
	current_weapon_index = index
	for i in range(hand.get_child_count()):
		var w = hand.get_child(i)
		if i == index:
			w.visible = true
		else:
			w.visible = false
		

func auto_switch_to_next_available():
	for i in range(hand.get_child_count()):
		if hand.get_child(i).is_unlocked:
			switch_weapon(i)
			return
	

## Checks if some Input Actions haven't been created.
## Disables functionality accordingly.
func check_input_mappings():
	if can_move and not InputMap.has_action(input_left):
		push_error("Movement disabled. No InputAction found for input_left: " + input_left)
		can_move = false
	if can_move and not InputMap.has_action(input_right):
		push_error("Movement disabled. No InputAction found for input_right: " + input_right)
		can_move = false
	if can_move and not InputMap.has_action(input_forward):
		push_error("Movement disabled. No InputAction found for input_forward: " + input_forward)
		can_move = false
	if can_move and not InputMap.has_action(input_back):
		push_error("Movement disabled. No InputAction found for input_back: " + input_back)
		can_move = false
	if can_jump and not InputMap.has_action(input_jump):
		push_error("Jumping disabled. No InputAction found for input_jump: " + input_jump)
		can_jump = false
	if can_sprint and not InputMap.has_action(input_sprint):
		push_error("Sprinting disabled. No InputAction found for input_sprint: " + input_sprint)
		can_sprint = false
	if can_freefly and not InputMap.has_action(input_freefly):
		push_error("Freefly disabled. No InputAction found for input_freefly: " + input_freefly)
		can_freefly = false

func drop_weapon() -> void:
	if hand.get_child_count() == 0: return
	var current_weapon = hand.get_child(current_weapon_index)
	var drop_scene_pack = current_weapon.get("drop_scene")
	if drop_scene_pack != null:
		var dropped_item = drop_scene_pack.instantiate()
		get_tree().root.add_child(dropped_item)
		dropped_item.global_position = head.global_position - head.global_basis.z * 1.5
		if dropped_item is RigidBody3D:
			dropped_item.apply_impulse(-head.global_basis.z * 5.0)
		current_weapon.queue_free()
		await get_tree().process_frame
		if hand.get_child_count() > 0:
				current_weapon_index = clampi(current_weapon_index - 1, 0, hand.get_child_count() - 1)
				var next_weapon = hand.get_child(current_weapon_index)
				next_weapon.is_unlocked = true
				switch_weapon(current_weapon_index)
		else:
			current_weapon_index = 0
			
		
	
		
