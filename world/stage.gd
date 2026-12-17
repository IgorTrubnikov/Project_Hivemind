extends Node3D
const Masonry := preload("res://world/masonry.gd")
const Cast := preload("res://world/cast.gd")
const DEPTH := .0136
var noise := NoiseTexture2D.new()
var camera := Camera3D.new()
var setting := Masonry.new()
var cast := Cast.new()
var lamps: Array[OmniLight3D] = []
var floor_mat := ShaderMaterial.new()
var cathedral := false
var hero_light := OmniLight3D.new()
var key := DirectionalLight3D.new()

static func world(point: Vector2,h := .0) -> Vector3:
	return Vector3((point.x-640)*.01,h,(point.y-360)*DEPTH)

func screen(point: Vector2, height := .24) -> Vector2:
	return camera.unproject_position(world(point,height))

func ground(point: Vector2) -> Vector2:
	var ray := camera.project_ray_normal(point)
	var origin := camera.project_ray_origin(point)
	var p := origin+ray*((.24-origin.y)/ray.y)
	return Vector2(p.x*100+640,p.z/DEPTH+360)

func _ready():
	add_child(camera)
	camera.position = Vector3(0,15,15)
	camera.look_at(Vector3.ZERO)
	camera.fov = 22.6
	camera.current = true
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("06050c")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("b6c8ca")
	environment.ambient_light_energy = .37
	camera.environment = environment
	add_child(key)
	key.rotation_degrees = Vector3(-46,36,0)
	key.light_color = Color("ffedcd")
	key.light_energy = .89
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 32
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.shadow_bias = .07
	key.shadow_normal_bias = 1.0
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("a5d5ec")
	rim.light_energy = .86
	rim.rotation_degrees = Vector3(-22,152,0)
	add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(13.1,9.25)
	plane.material = floor_mat
	var basis := FastNoiseLite.new()
	basis.seed = 31
	basis.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	basis.frequency = .046
	basis.fractal_octaves = 5
	noise.width = 512
	noise.height = 512
	noise.seamless = true
	noise.noise = basis
	floor_mat.shader = preload("res://world/paving.gdshader")
	floor_mat.set_shader_parameter("grain",noise)
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	add_child(setting)
	add_child(cast)
	setting.weather(noise)
	cast.weather(noise)
	for i in 6:
		var light := OmniLight3D.new()
		light.omni_range = 2.65
		light.position = Vector3(-5.79 if i%2==0 else 5.79,.58,-2.76+floori(i/2.0)*2.48)
		add_child(light)
		lamps.append(light)
	hero_light.omni_range = 1.82
	hero_light.light_energy = 1.05
	add_child(hero_light)
	add_child(flash)
	flash.omni_range = 3.65
	blood.size = Vector2.ONE
	var stain := ShaderMaterial.new()
	stain.shader = preload("res://world/blood.gdshader")
	stain.set_shader_parameter("grain",noise)
	blood.material = stain
	build(false)

func build(second: bool):
	cathedral = second
	floor_mat.set_shader_parameter("chapel",second)
	for l in lamps:
		l.light_color = Color("ffad51") if second else Color("ff501c")
	setting.build(second)

func sync(game):
	if cathedral != game.second:
		build(game.second)
	var t: float = game.elapsed
	floor_mat.set_shader_parameter("clock",t)
	camera.h_offset = sin(t*131)*game.shake*.006 if game.shake_enabled else 0.0
	camera.v_offset = cos(t*167)*game.shake*.006 if game.shake_enabled else 0.0
	hero_light.position = world(game.pos,.8)
	hero_light.light_color = game.tint().lerp(Color.WHITE,.42)
	for i in lamps.size():
		lamps[i].light_energy = 2.10+sin(t*3+i)*.38
	flash.light_color = Color("ff8737")
	flash.light_energy = game.kick*1.55
	flash.position = world(game.pos+game.aim*37,.69)
	if game.rig.blast>0:
		flash.position = world(game.rig.center,.86)
		flash.light_energy = game.rig.blast*28
	cast.update_actors(game)

var flash := OmniLight3D.new()
var blood := PlaneMesh.new()
var pools: Array[MeshInstance3D] = []
var cursor := 0

func splatter(at: Vector2,size: float):
	if pools.size()<=cursor:
		var spot := MeshInstance3D.new()
		spot.mesh = blood
		spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(spot)
		pools.append(spot)
	var pool := pools[cursor]
	pool.position = world(at,.009+cursor*.0001)
	pool.rotation.y = cursor*2.43
	pool.scale = Vector3(size,1,size*.83)
	pool.visible = true
	cursor = (cursor+1)%52

func wash():
	for pool in pools:
		pool.visible = false
	cursor = 0

var shrine := preload("res://world/sanctum.gd").new()

func present(game,combat: bool,dt: float):
	if camera.current!=combat:
		if combat:
			camera.make_current()
		else:
			shrine.eye.make_current()
	visible = combat
	shrine.visible = not combat
	if combat:
		sync(game)
	else:
		shrine.animate(game,dt)
