extends CharacterBody2D

# node references go here
@onready var sensor_a = $ground_sensors/sensor_a
@onready var sensor_b = $ground_sensors/sensor_b
@onready var sensor_f = $wall_sensors/sensor_f
@onready var sensor_e = $wall_sensors/sensor_e
@onready var sensor_c = $ceiling_sensors/sensor_c
@onready var sensor_d = $ceiling_sensors/sensor_d
@onready var animated_sprite_2d = $AnimatedSprite2D
@onready var ground_sensors = $ground_sensors
@onready var wall_sensors = $wall_sensors
@onready var ceiling_sensors = $ceiling_sensors
@onready var feet_pos = $ground_sensors/feet_pos

@onready var ground_angle_label = $debug/ground_angle_label
@onready var ground_speed_label = $debug/ground_speed_label
@onready var collision_mode_label = $debug/collision_mode_label

# player vars go here
@export var show_debug: bool = false
var collision_mode: String = "floor"
var x_speed: float = 0
var y_speed: float = 0
@export var max_ground_speed: float = 1.5
@export var max_air_speed: float = 2
@export var max_spin_dash_speed: float = 9
var current_spin_dash_speed: float = 2
var ground_speed: float = 0
var air_speed: float = 0
@export var acc: float = 0.723
@export var air_acc: float = 0.43
@export var air_decc: float = 0.63
@export var drag: float = 0.9
@export var decc: float = 0.643
@export var grav: float = 6 
@export var foot_offset: float = 12.0 # Distance from global_position to bottom of feet
@export var jump_height: float = 1
var can_jump: bool = true
var looking_down: bool = false
var looking_up: bool = false
var is_rolling: bool = false
var charging_spin_dash: bool = false
var grounded: bool = false
var direction: int = 0
var last_direction: int = 0

@export var slope_factor_normal: float = 1.4
@export var slope_factor_up_hill: float = 1.1
@export var slope_factor_down_hill: float = 1.8
var slope_factor: float = slope_factor_normal

var airborne = false;

## in degrees - Angle of the ground Sonic stands on + 90
var ground_angle: float = 0


func _ready():
	animated_sprite_2d.play("idle")
	if show_debug:
		$debug.show()
	else:
		$debug.hide()


func _process(delta):
	ground_angle_label.text = "Ground Angle: " + str(ground_angle)
	ground_speed_label.text = "Ground Speed: " + str(ground_speed)
	collision_mode_label.text = "Collision Mode: " + collision_mode + "."
	
	## LOOK DOWN
	if Input.is_action_pressed("down") and grounded and ground_speed == 0:
		can_jump = false
		looking_down = true
		
		## SPIN DASH ACTION
		if Input.is_action_just_pressed("jump"):
			charging_spin_dash = true
	else:
		looking_down = false
		can_jump = true

	## LOOK DOWN
	if Input.is_action_pressed("up") and grounded and ground_speed == 0:
		looking_up = true
	else:
		looking_up = false

	## CHARGING AND RELEASING SPINDASH
	if charging_spin_dash:
		# spin dash released, now SKADOOOOOOSH
		if Input.is_action_just_released("down"):
			charging_spin_dash = false
			
			# apply force in the direction the player is facing
			if not animated_sprite_2d.flip_h:
				ground_speed = current_spin_dash_speed
			else:
				ground_speed = -current_spin_dash_speed
				
			# reset the spin dash speed
			current_spin_dash_speed = 2
			animated_sprite_2d.speed_scale = 1
			
			# move to the rolling state
			is_rolling = true
		
		# spin dash is being charged
		else:
			if Input.is_action_just_pressed("jump") and current_spin_dash_speed < max_spin_dash_speed:
				current_spin_dash_speed += 1
	
	## ROLLING
	if Input.is_action_just_pressed("down") and grounded and ground_speed != 0: 
		is_rolling = true
		
	default_move(delta) # DEBUG
	handle_jump()

	## WHEN SONIC IS GROUNDED
	#elif grounded:
	if grounded:
		animated_sprite_2d.rotation_degrees = ground_angle
		
		x_speed = ground_speed * -sin(deg_to_rad(ground_angle - 90))
		y_speed = ground_speed * cos(deg_to_rad(ground_angle - 90))
	
	## WHEN SONIC IS AIRBORNE
	else:
		animated_sprite_2d.rotation_degrees = 0
		x_speed += air_speed
		y_speed += grav * delta
	
	handle_animations()
	
	position.x += x_speed
	position.y += y_speed


# one day i'll figure out how to push this mf out of the ground
# I can't access any size properties because Godot keeps that hidden.
# So how do I push the player out from whatever point they first collided in?
func _physics_process(delta):
	## PHYSICS CALC - SENSORS
	if airborne: toggle_sensors()
	else: enable_all_sensors()
	
	check_ground_sensors()
	check_ceiling_sensors()
	handle_collision_mode()
	check_wall_sensors()


## Renables all sensors
func enable_all_sensors():
	sensor_a.enabled = true
	sensor_b.enabled = true
	sensor_c.enabled = true
	sensor_d.enabled = true
	sensor_f.enabled = true
	sensor_e.enabled = true


## Determines which sensors should be active based on x and y speed
func toggle_sensors():
	var speed_vec: Vector2 = Vector2(x_speed, y_speed)
	var angle = proper_angle(round(rad_to_deg(speed_vec.angle())))
	
	## RIGHT DIRECTION
	if deg_to_rad(angle) > deg_to_rad(316) and deg_to_rad(angle) <= deg_to_rad(360) or deg_to_rad(angle) <= deg_to_rad(45) and deg_to_rad(angle) >= 0.0:
		sensor_a.enabled = true
		sensor_b.enabled = true
		sensor_c.enabled = true
		sensor_d.enabled = true
		sensor_f.enabled = true
		sensor_e.enabled = false
		
	## DOWN DIRECTION
	elif deg_to_rad(angle) > deg_to_rad(45) and deg_to_rad(angle) <= deg_to_rad(90) or deg_to_rad(angle) <= deg_to_rad(135) and deg_to_rad(angle) > deg_to_rad(90):
		sensor_a.enabled = true
		sensor_b.enabled = true
		sensor_c.enabled = false
		sensor_d.enabled = false
		sensor_f.enabled = true
		sensor_e.enabled = true
		
	## LEFT DIRECTION
	elif deg_to_rad(angle) > deg_to_rad(135) and deg_to_rad(angle) <= deg_to_rad(180) or deg_to_rad(angle) <= deg_to_rad(225) and deg_to_rad(angle) > deg_to_rad(180):
		sensor_a.enabled = true
		sensor_b.enabled = true
		sensor_c.enabled = true
		sensor_d.enabled = true
		sensor_f.enabled = false
		sensor_e.enabled = true
		
	## UP DIRECTION
	elif deg_to_rad(angle) > deg_to_rad(225) and deg_to_rad(angle) <= deg_to_rad(270) or deg_to_rad(angle) <= deg_to_rad(313) and deg_to_rad(angle) > deg_to_rad(270):
		sensor_a.enabled = false
		sensor_b.enabled = false
		sensor_c.enabled = true
		sensor_d.enabled = true
		sensor_f.enabled = true
		sensor_e.enabled = true


## Pushes sonic out of the ground and aligns him along the ground normal
func push_out_of_ground(sensor, collision_point, ground_normal):
	# Where global_position should be if feet touch collision_point
	var target_pos: Vector2 = collision_point + ground_normal * (foot_offset)
	
	# Signed distance along the normal: negative means we sank into the ground
	#var normal_delta: float = (target_pos - to_global(sensor.target_position)).dot(ground_normal)
	var normal_delta: float = (target_pos - global_position).dot(ground_normal)
	
	# Push outward if we penetrated (or snap if you want strict ground lock)
	if normal_delta > 0.0:
		global_position += ground_normal * normal_delta


## takes degrees - return the proper angle from 0 - 360
func proper_angle(angle) -> float:
	if sign(angle) == -1:
		return round(360 + angle)
	return round(angle)


## takes degrees - return if angle is on the floor or not
func on_floor(angle) -> bool:
	# between 315 and 360 or between 45 and 
	if deg_to_rad(angle) >= deg_to_rad(314) and deg_to_rad(angle) <= deg_to_rad(360) or deg_to_rad(angle) <= deg_to_rad(45) and deg_to_rad(angle) >= 0.0:
		return true
	else: 
		return false


## changes the collision mode (ceiling, left wall, right wall, floor)
func handle_collision_mode():
	var angle = ground_angle
	
	if not grounded:
		ground_sensors.rotation_degrees = 0
		wall_sensors.rotation_degrees = 0
		ceiling_sensors.rotation_degrees = 0
	else:
		## FLOOR MODE
		if deg_to_rad(angle) > deg_to_rad(314) and deg_to_rad(angle) <= deg_to_rad(360) or deg_to_rad(angle) <= deg_to_rad(45) and deg_to_rad(angle) > 0.0:
			collision_mode = "floor"
			ground_sensors.rotation_degrees = 0
			wall_sensors.rotation_degrees = 0
			ceiling_sensors.rotation_degrees = 0
		
		## LEFT WALL MODE
		elif deg_to_rad(angle) > deg_to_rad(45) and deg_to_rad(angle) <= deg_to_rad(90) or deg_to_rad(angle) <= deg_to_rad(135) and deg_to_rad(angle) > deg_to_rad(90):
			collision_mode = "left wall"
			ground_sensors.rotation_degrees = 90
			wall_sensors.rotation_degrees = 90
			ceiling_sensors.rotation_degrees = 90
		
		## CEILING MODE
		elif deg_to_rad(angle) > deg_to_rad(135) and deg_to_rad(angle) <= deg_to_rad(180) or deg_to_rad(angle) <= deg_to_rad(225) and deg_to_rad(angle) > deg_to_rad(180):
			collision_mode = "ceiling"
			ground_sensors.rotation_degrees = 180
			wall_sensors.rotation_degrees = 180
			ceiling_sensors.rotation_degrees = 180
		
		## RIGHT WALL MODE
		elif deg_to_rad(angle) > deg_to_rad(225) and deg_to_rad(angle) <= deg_to_rad(270) or deg_to_rad(angle) <= deg_to_rad(313) and deg_to_rad(angle) > deg_to_rad(270):
			collision_mode = "right wall"
			ground_sensors.rotation_degrees = 270
			wall_sensors.rotation_degrees = 270
			ceiling_sensors.rotation_degrees = 270


## Check the sensors for collision with ground.
func check_ground_sensors():
	var sensor_a_distance = INF
	var sensor_b_distance = INF
	var a_collided_angle: float = 0.0
	var b_collided_angle: float = 0.0
	var saved_y_speed: float = y_speed
	
	sensor_a.force_raycast_update()
	sensor_b.force_raycast_update()
	
	## CHECK SENSORS FOR COLLISION
	if sensor_a.is_colliding() or sensor_b.is_colliding():
		## SENSOR A COLLISION DATA
		var a_ground_normal: Vector2 = sensor_a.get_collision_normal()
		a_collided_angle = proper_angle(rad_to_deg(a_ground_normal.angle()) + 90)
		if sensor_a.is_colliding(): sensor_a_distance = sensor_a.get_collision_point().distance_to(global_position)
		
		## SENSOR B COLLISION DATA
		var b_ground_normal: Vector2 = sensor_b.get_collision_normal()
		b_collided_angle = proper_angle(rad_to_deg(b_ground_normal.angle()) + 90)
		if sensor_b.is_colliding(): sensor_b_distance = sensor_b.get_collision_point().distance_to(global_position)
		
		## SENSOR B IS CLOSER TO THE GROUND
		if (sensor_b_distance < sensor_a_distance and sensor_b_distance != INF): 
			y_speed = 0
			var distance = sensor_b.get_collision_point() - feet_pos.global_position
				
			if collision_mode == "floor" or collision_mode == "ceiling": position.y += distance.y
			else: position.x += distance.x
			
			grounded = true
			air_speed = 0
			ground_angle = b_collided_angle
		
		## DEFAULT TO SENSOR A
		else: 
			if (sensor_a_distance != INF):
				y_speed = 0
				var distance = sensor_a.get_collision_point() - feet_pos.global_position
				
				if collision_mode == "floor" or collision_mode == "ceiling": position.y += distance.y
				else: position.x += distance.x
				
				
				grounded = true
				air_speed = 0
				ground_angle = a_collided_angle

		## WHEN SONIC LANDS
		if airborne:
			## LANDING ON FLAT GROUND
			if deg_to_rad(ground_angle) >= deg_to_rad(339) and deg_to_rad(ground_angle) <= deg_to_rad(360) or  deg_to_rad(ground_angle) > 0.0 and deg_to_rad(ground_angle) <= deg_to_rad(23):
				if is_rolling: is_rolling = false
				ground_speed = x_speed
			## LANDING ON SLOPED GROUND
			elif deg_to_rad(ground_angle) >= deg_to_rad(316) and deg_to_rad(ground_angle) <= deg_to_rad(360) or  deg_to_rad(ground_angle) > 0.0 and deg_to_rad(ground_angle) <= deg_to_rad(45):
				ground_speed = saved_y_speed * 0.5 * -sign(-cos(deg_to_rad(ground_angle - 90)))
			## LANDING ON STEEP-SLOPED GROUND
			else:
				ground_speed = saved_y_speed * -sign(-cos(deg_to_rad(ground_angle - 90)))
		
		airborne = false
		air_speed = 0
	
	## NO SENSOR COLLIDED
	else:
		grounded = false
		airborne = true


## Check the sensors for collision with walls.
func check_wall_sensors():
	sensor_e.force_raycast_update()
	sensor_f.force_raycast_update()
	
	var primary_sensor: RayCast2D = null
	
	# sensors move 3 pixels down when the ground angle is 0
	if (ground_angle == 0 or ground_angle == 360) and grounded:
		wall_sensors.position = Vector2(0, 3)
	else:
		wall_sensors.position = Vector2.ZERO
	
	# check wall collisions with the left sensor
	### WHEN GROUNDED
	if grounded:
		if ground_speed > 0: 
			primary_sensor = sensor_f
		elif ground_speed < 0: 
			primary_sensor = sensor_e
		else:
			# when the ground speed is 0, neither sensor is checked.
			primary_sensor = null
	
	### WHEN AIRBORNE
	else:
		if x_speed > 0:
			primary_sensor = sensor_f
		elif x_speed < 0:
			primary_sensor = sensor_e
		else:
			if not animated_sprite_2d.flip_h: 
				primary_sensor = sensor_f
			else: 
				primary_sensor = sensor_e
		
	if primary_sensor != null and primary_sensor.is_colliding():
		var distance = primary_sensor.target_position - primary_sensor.to_local(primary_sensor.get_collision_point())
		
		ground_speed = 0
		air_speed = 0
		x_speed = 0
		
		if grounded:
			if collision_mode == "floor": 			position.x -= distance.x
			elif collision_mode == "ceiling": 		position.x += distance.x
			elif collision_mode == "right wall":	position.y += distance.x
			else: 									position.y -= distance.x
		else:
			position.x -= distance.x


## Check the sensors for collision with the ceiling.
func check_ceiling_sensors():
	var sensor_c_distance = INF
	var sensor_d_distance = INF
	var c_collided_angle: float = 0.0
	var d_collided_angle: float = 0.0
	
	sensor_c.force_raycast_update()
	sensor_d.force_raycast_update()
	
	## CHECK SENSORS FOR COLLISION
	if sensor_c.is_colliding() or sensor_d.is_colliding():
		## SENSOR A COLLISION DATA
		var c_ground_normal: Vector2 = sensor_c.get_collision_normal()
		c_collided_angle = proper_angle(rad_to_deg(c_ground_normal.angle()) + 90)
		if sensor_c.is_colliding(): sensor_c_distance = sensor_c.get_collision_point().distance_to(global_position)
		
		## SENSOR B COLLISION DATA
		var d_ground_normal: Vector2 = sensor_d.get_collision_normal()
		d_collided_angle = proper_angle(rad_to_deg(d_ground_normal.angle()) + 90)
		if sensor_d.is_colliding(): sensor_d_distance = sensor_b.get_collision_point().distance_to(global_position)
		
		## SENSOR B IS CLOSER TO THE GROUND
		if (sensor_d_distance < sensor_c_distance and sensor_d_distance != INF): 
			var point = sensor_d.get_collision_point()
			var global_target_pos = to_global(sensor_d.target_position)
			var distance = global_target_pos - point

			if grounded and distance.y < 0:
				can_jump = false
			
			## collided with a steep ceiling slope
			elif deg_to_rad(d_collided_angle) > deg_to_rad(225) and deg_to_rad(d_collided_angle) <= deg_to_rad(360) or  deg_to_rad(d_collided_angle) >= 0.0 and deg_to_rad(d_collided_angle) < deg_to_rad(136):
				position.y += distance.y
				ground_speed = y_speed * -sign(sin(deg_to_rad(d_collided_angle - 90)))
				ground_angle = d_collided_angle
				grounded = true
			
			## angle of collision is within the flat range
			else: 
				can_jump = true
				y_speed = 0
				position.y += distance.y

		## DEFAULT TO SENSOR C
		else: 
			if (sensor_c_distance != INF):
				var point = sensor_c.get_collision_point()
				var global_target_pos = to_global(sensor_c.target_position)
				var distance = global_target_pos - point
				
				if grounded and distance.y < 0:
					can_jump = false
				
				## collided with a steep ceiling slope
				elif deg_to_rad(c_collided_angle) > deg_to_rad(225) and deg_to_rad(c_collided_angle) <= deg_to_rad(360) or  deg_to_rad(c_collided_angle) >= 0.0 and deg_to_rad(c_collided_angle) < deg_to_rad(136):
					print("steep, lets do it to it.")
					position.y += distance.y
					
					# negative because the left sensor always detects the "lesser" angles in Godot
					ground_speed = -y_speed * -sign(sin(deg_to_rad(d_collided_angle - 90)))
					ground_angle = c_collided_angle
					grounded = true
			
				## angle of collision is within the flat range
				else: 
					can_jump = true
					y_speed = 0
					position.y += distance.y
	## NO SENSOR COLLIDED
	else:
		pass


## Handles the characters basic movement
func default_move(delta):
	if not is_rolling: direction = Input.get_axis("left", "right")
	else: direction = last_direction
	
	if direction != 0: last_direction = direction

	## apply slope factor
	if grounded and ground_speed != 0:
		if ground_angle == 360:
			slope_factor = slope_factor_normal
		elif sign(ground_speed) == sign(-cos(deg_to_rad(ground_angle - 90))):
			slope_factor = slope_factor_up_hill
		elif sign(ground_speed) != sign(-cos(deg_to_rad(ground_angle - 90))):
			slope_factor = slope_factor_down_hill
		
		ground_speed -= slope_factor * -cos(deg_to_rad(ground_angle - 90)) * delta

	if is_rolling:
		if abs(ground_speed) > 0: ground_speed -= decc * 0.5 * last_direction * delta
		if -0.02 < ground_speed and ground_speed < 0.02 and grounded:
				ground_speed = 0
				is_rolling = false

	# ground movement
	if grounded and not is_rolling:
		if direction < 0:
			# apply a stronger decc when trying to change direction
			if ground_speed > 0: 
				ground_speed -= decc * delta
			if ground_speed > -max_ground_speed:
				ground_speed -= acc * delta
			else:
				ground_speed = -max_ground_speed
		if direction > 0:
			if ground_speed < 0:
				ground_speed += decc * delta
			if ground_speed < max_ground_speed:
				ground_speed += acc * delta
			else:
				ground_speed = max_ground_speed
		if direction == 0:
			if ground_speed < 0:
				ground_speed += acc * delta
			elif ground_speed > 0:
				ground_speed -= acc * delta
		
			if -0.02 < ground_speed and ground_speed < 0.02:
				ground_speed = 0
	# air movement
	else:
		direction = Input.get_axis("left", "right") # allows the ability to move in the air while rolling
		if direction != 0:
			if direction > 0 and x_speed < 0:
				air_speed = air_decc * delta
			elif direction < 0 and x_speed > 0: 
				air_speed = -air_decc * delta
			if abs(x_speed) < abs(max_air_speed):
				air_speed = air_acc * direction * delta 
		else:
			if -0.02 < ground_speed and ground_speed < 0.02:
				air_speed = 0
			else:
				air_speed = drag * -direction * delta


func handle_jump():
	if can_jump:
		#if grounded and Input.is_key_pressed(KEY_SPACE):
		if grounded and Input.is_action_just_pressed("jump"):
			is_rolling = false
			grounded = false
			airborne = true
			x_speed += -jump_height * -cos(deg_to_rad(ground_angle - 90)) 
			y_speed += -jump_height * -sin(deg_to_rad(ground_angle - 90))
			animated_sprite_2d.play("ball")
			animated_sprite_2d.speed_scale = 1


func handle_animations():
	## ACTION ANIMATIONS
	if is_rolling:
		animated_sprite_2d.play("roll")
		if abs(ground_speed) != 0: animated_sprite_2d.speed_scale = abs(ground_speed)
	elif looking_up and grounded:
		animated_sprite_2d.play("look_up")
		animated_sprite_2d.speed_scale = 1
	elif looking_down and not charging_spin_dash:
		animated_sprite_2d.play("look_down")
		animated_sprite_2d.speed_scale = 1
	elif charging_spin_dash:
		animated_sprite_2d.play("spin_dash")

		# add some kick to telegraph he's gaining speed
		if Input.is_action_just_released("jump") and current_spin_dash_speed < max_spin_dash_speed:
			animated_sprite_2d.frame = 0
			animated_sprite_2d.speed_scale += 0.5
		#animated_sprite_2d.speed_scale = spin_dash_rate
	elif grounded:
		if ground_speed == 0:
			animated_sprite_2d.play("idle")
		elif abs(ground_speed) < 3.2:
			animated_sprite_2d.play("run")
			animated_sprite_2d.speed_scale = abs(ground_speed)
		else:
			animated_sprite_2d.play("full_run")
			animated_sprite_2d.speed_scale = abs(ground_speed)
	
	## FLIP SPRITE
	if grounded:
		if ground_speed > 0:
			animated_sprite_2d.flip_h = false
		elif ground_speed < 0:
			animated_sprite_2d.flip_h = true
		else:
			animated_sprite_2d.flip_h = animated_sprite_2d.flip_h
	else:
		if air_speed > 0:
			animated_sprite_2d.flip_h = false
		elif air_speed < 0:
			animated_sprite_2d.flip_h = true
		else:
			animated_sprite_2d.flip_h = animated_sprite_2d.flip_h
