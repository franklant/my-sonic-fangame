extends RayCast2D
class_name sonic_sensor

@export var ray_length = 10
var colliding: bool = false
var current_collision_point: Vector2 = Vector2.INF
var original_target_position = Vector2.ZERO
var distance_from_collision_x = INF
var distance_from_collision_y = INF

# Called when the node enters the scene tree for the first time.
func _ready():
	target_position = Vector2(0, ray_length)
	original_target_position = target_position


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta):
	print("target_position: " + str(target_position))
	
	# the initial collision with an object
	if is_colliding():
		# set the current collision point of the sensor
		var point = get_collision_point()
		#if current_collision_point != point: 
		current_collision_point = point
		colliding = true
	
	# set the target position to that of the 
	if colliding: target_position.y = to_local(get_collision_point()).y


## Get the current angle the sensor is facing
func get_angle() -> int:
	var sensor_group = get_parent()
	var current_angle = null
	
	if sensor_group != null and sensor_group.is_in_group("sensor_group"): return sensor_group.roation_degrees
	return rotation_degrees


## Get the horizontal direction of the ray
func is_horizontal() -> bool:
	var sensor_group = get_parent()
	var current_angle = null
	
	if sensor_group != null and sensor_group.is_in_group("sensor_group"): current_angle = sensor_group.roation_degrees
	else: current_angle = rotation_degrees
	
	if current_angle == 270 or current_angle == 90:
		return true
	return false


## Get the horizontal direction of the ray
func is_vertical() -> bool:
	var sensor_group = get_parent()
	var current_angle = null
	
	if sensor_group != null and sensor_group.is_in_group("sensor_group"): current_angle = sensor_group.roation_degrees
	else: current_angle = rotation_degrees
	
	if current_angle == 360 or current_angle == 180 or current_angle == 0:
		return true
	return false


## Get the distance between the collision_point of the ground and the base of the raycast.
func get_distance() -> float:
	if colliding: 
		return target_position.y
	return INF


## Reset the target position to the raycast to the default
func reset_target_position() -> void:
	target_position = original_target_position
