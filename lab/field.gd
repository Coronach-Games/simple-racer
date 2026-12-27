extends Node3D

const CHALK: Color = Color("ebe6ce")
const CITRUS: Color = Color("ff692e")
const SEA: Color = Color("27dcca")
const INK: Color = Color("1a2433")

func _ready() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("92c5dd")
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("cddaf9")
	sky.environment.ambient_light_energy = 0.55
	add_child(sky)
	_box(self, Vector3(30,-0.5,0), Vector3(200,1,360), Color("374052"), true)
	for side: int in [-1,1]:
		_box(self, Vector3(30 + side*100,0.6,0), Vector3(1,1.2,360), CITRUS, true)
		_box(self, Vector3(30,0.6,side*180), Vector3(200,1.2,1), CHALK, true)
	# Start straight on the left, slalom on the return. Markings are not walls.
	for x: int in [-7,7,53,67]:
		_box(self, Vector3(x,0,0), Vector3(0.24,0.03,220), CHALK)
	for z: int in range(-100,110,10):
		_box(self, Vector3(0,0,z), Vector3(0.18,0.03,4), CHALK)
		_box(self, Vector3(-8,0.5,z), Vector3(0.6,1,0.6), CITRUS if z <= -50 else SEA)
	for z: int in range(-90,100,30):
		var offset: int = 3 if z % 60 == 0 else -3
		_box(self, Vector3(60+offset,0.75,z), Vector3(1,1.5,1), CITRUS, true)
	for end: int in [-1,1]:
		for radius: int in [23,37]:
			for i: int in 36:
				var angle: float = PI * (i+0.5) / 36.0
				_box(self, Vector3(30+radius*cos(angle),0, end*(110+radius*sin(angle))), Vector3(0.7,0.04,radius*PI/36.0), CHALK if i%2 else CITRUS, false, -end*angle)
	for i: int in 14:
		_box(self, Vector3(i-6.5,0,94), Vector3(1,0.05,1), CHALK if i%2 else INK)
	_jump_lane()
	# A flat, unobstructed skid circle east of the slalom.
	for i: int in 48:
		var angle: float = TAU*i/48.0
		_box(self, Vector3(98+22*cos(angle),0,22*sin(angle)), Vector3(0.4,0.04,2.5), SEA, false, -angle)
	var body: MeshInstance3D = $Car/Body
	_box(body, Vector3(0,0.61,-0.25), Vector3(1.7,0.55,1.95), INK)
	for side: int in [-1,1]:
		_box(body, Vector3(0.68*side,0.13,-2.02), Vector3(0.5,0.22,0.06), Color("ff3419"))
		for axle: float in [-1.2,1.2]:
			_box(body, Vector3(0.94*side,-0.15,axle), Vector3(0.24,0.54,0.73), INK)

func _jump_lane() -> void:
	# Separate from the main straight: 20 m run, 5 m rise, heading toward -Z.
	var ramp: Node3D = Node3D.new()
	ramp.position = Vector3(24, 2.47, 20)
	ramp.rotation.x = atan2(5.0, 20.0)
	add_child(ramp)
	var ramp_length: float = Vector2(20,5).length()
	_box(ramp, Vector3(0,-0.5,0), Vector3(14,1,ramp_length), INK, true)
	for side: int in [-1, 1]:
		_box(ramp, Vector3(side*6.5,0,0), Vector3(0.7,0.06,ramp_length), CITRUS)
		_box(self, Vector3(24+side*6.5,0,51), Vector3(0.25,0.03,42), CITRUS)
		for i: int in 4:
			_box(ramp, Vector3(2*side,0,7-i*4), Vector3(4.7,0.07,0.75), CHALK, false, -side*0.45)
	var signpost: Label3D = Label3D.new()
	signpost.text = "JUMP"
	signpost.position = Vector3(24,8,10)
	signpost.font_size = 96
	signpost.pixel_size = 0.024
	add_child(signpost)

func _box(parent: Node3D, pos: Vector3, size: Vector3, tint: Color, solid: bool = false, yaw: float = 0.0) -> void:
	var block: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = tint
	mesh.material = material
	block.mesh = mesh
	block.position = pos
	block.rotation.y = yaw
	parent.add_child(block)
	if solid:
		var wall: StaticBody3D = StaticBody3D.new()
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = size
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		wall.add_child(collider)
		block.add_child(wall)
