extends CharacterBody2D
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var jump_sound: AudioStreamPlayer2D = $JumpSound
@onready var death_sound: AudioStreamPlayer2D = $DeathSound
@onready var dashtimer: Timer = $dashtimer
@onready var tiles: TileMapLayer = $"../TileMapLayer"
signal player_died(body)

var SPEED = 400.0

#dash
const DASHSPEED = 800
const DASHDECAY = 3200
var dash_velocity = 0
const JUMP_VELOCITY = -900.0
var dash_time = 0.18
var dash_lock = 0
var dash_cd = 0
var dash_cooldown = 0.36 
const DASHCOST = 25
var has_dash = true
#walljump
const WALL_SLIDE_SPEED = 180.0       # max fall speed while sliding
const WALL_JUMP_PUSH_FORCE = 350.0   # horizontal kick away from the wall
const WALL_COYOTE_TIME = 0.15        # grace time after leaving the wall
const WALL_JUMP_LOCK_TIME = 0.15     # input ignored after a wall jump
var wall_last = null
var wall_coyote = 0.0
var wall_jump_lock = 0.0
var wall_normal_x = 0.0
#mana
var mana = 100

var alive = true
var can_move = true 
var death_started = false

var took_damage = false

	
func _physics_process(delta: float) -> void:
	if !alive or !can_move:
		return
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_axis("left", "right")
	
	# timers
	if wall_jump_lock > 0.0:
		wall_jump_lock -= delta
	if dash_lock > 0.0:
		dash_lock -= delta
	if dash_cd > 0.0:
		dash_cd -= delta
	if not is_on_floor() and dash_lock <= 0:
		velocity += get_gravity() * delta
		
	#wall slide
	
	var wall_sliding := false
	if is_on_floor():
		wall_coyote = 0.0
		wall_last = null
		has_dash = true
	elif is_on_wall_only():
		wall_normal_x = get_wall_normal().x
		wall_coyote = WALL_COYOTE_TIME
		# sliding only if pushing toward the wall and falling
		if direction != 0.0 and sign(direction) == -sign(wall_normal_x) and velocity.y > 0.0:
			wall_sliding = true
			velocity.y = min(velocity.y, WALL_SLIDE_SPEED)
	else:
		wall_coyote -= delta
	
	#spike collision
	for i in get_slide_collision_count():
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		
		if collider and collider.name == "SpikeMap":
			if alive:
				alive = false
				player_died.emit(self)

				
	#jump
	if Input.is_action_just_pressed("jump"):
		if is_on_floor():
			velocity.y = JUMP_VELOCITY
			jump_sound.play()		
	#wall jump
		var wall_current = get_wall_id()
		if wall_coyote > 0 and wall_current != wall_last:
			velocity.y = JUMP_VELOCITY
			velocity.x = wall_normal_x * WALL_JUMP_PUSH_FORCE
			wall_jump_lock = WALL_JUMP_LOCK_TIME
			wall_coyote = 0
			dash_velocity = 0.0
			jump_sound.play()
			has_dash = true
		wall_last = wall_current
		
	#jumpheight variable
	if wall_jump_lock <= 0.0 and !Input.is_action_pressed("jump") and velocity.y < 0.0:
		velocity.y = 0.0
		
	#horizontal movement
	if wall_jump_lock <= 0.0:
		if Input.is_action_just_pressed("dash") and direction != 0.0 and has_dash == true and Globals.mana >= DASHCOST and  dash_cd <= 0.0:
			Globals._spend_mana(DASHCOST)
			has_dash = false
			dash_velocity = direction * DASHSPEED
			velocity.y = 0.0
			dash_lock = dash_time
			dash_cd = dash_cooldown
		dash_velocity = move_toward(dash_velocity, 0.0, DASHDECAY * delta)
 
		if direction:
			velocity.x = direction * SPEED + dash_velocity
		else:
			velocity.x = move_toward(velocity.x, 0.0, SPEED)
 
	move_and_slide()
	_update_animation(direction, wall_sliding)
	
func get_wall_id():
		for i in get_slide_collision_count():
			var collision = get_slide_collision(i)
			if absf(collision.get_normal().x) > 0.9:
				var collider = collision.get_collider()
				var side = Vector2i(int(signf(collision.get_normal().x)), 0)
				if collider == tiles:
					var point = collision.get_position() - collision.get_normal() * 1.0
					var cell = tiles.local_to_map(tiles.to_local(point))
					while is_wall_face(cell + Vector2i(0,-1), side):
						cell.y -= 1
					return [cell, side.x]
				else:
					return [collider, side.x]
		return null	
# er denne tile en solid væg der vender mod "side" der er luft
func is_wall_face(cell: Vector2i, side: Vector2i)-> bool:
	return tiles.get_cell_source_id(cell) != -1 \
		and tiles.get_cell_source_id(cell + side) == -1
	
				
func _update_animation(direction: float, wall_sliding: bool) -> void:
	if !alive:
		return
#sprite facing
	if wall_jump_lock > 0.0:
		animated_sprite_2d.flip_h = wall_normal_x < 0.0
	elif direction == 1.0:
		animated_sprite_2d.flip_h = false
	elif direction == -1.0:
		animated_sprite_2d.flip_h = true
		
	#animation
	if wall_sliding:
		animated_sprite_2d.animation = "jump" #!!!!skal ændres til wallslide animation
	elif !is_on_floor():
		animated_sprite_2d.animation = "jump"
	elif velocity.x > 1 or velocity.x < -1:
		animated_sprite_2d.animation = "run"
	else:
		animated_sprite_2d.animation = "idle"
func die() -> void:
	if !alive:
		return
	
	
	alive = false
	can_move = false
	death_sound.play()
	animated_sprite_2d.play("dying")
	await animated_sprite_2d.animation_finished
	velocity = Vector2.ZERO
	has_dash = true
	
	
	#Reset position
	self.global_position = Vector2(88.0, 338.0)
	#Reset Mana
	Globals.mana = Globals.MAX_MANA
	
	
	can_move = true
	alive = true
