extends CharacterBody2D


const SPEED = 200.0
const JUMP_VELOCITY = -200.0

@onready var sensor = $sensor

func _physics_process(delta):
	# Add the gravityvelocity.y = JUMP_VELOCITY
	
	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var hdirection = Input.get_axis("left", "right")
	var vdirection = Input.get_axis("up", "down")
	
	if hdirection:
		velocity.x = hdirection * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		
	if vdirection:
		velocity.y = vdirection * SPEED
	else:
		velocity.y = move_toward(velocity.y, 0, SPEED)
	
	position += velocity * delta
	
	#print(sensor.get_distance())
	var d = sensor.get_distance()
	
	# offset the d by the negative distance between the ground
	#if d != INF and d < 0: 
		#if sensor.get_angle() == 0 or sensor.get_angle() == 360: position.y += d
		#elif sensor.get_angle() == 180: position.y -= d
		#elif sensor.get_angle() == 270: position.x += d
		#else: position.x -= d
