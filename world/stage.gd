extends Node3D
const Parts := preload("res://world/parts.gd")
const Cast := preload("res://world/cast.gd")
const IRON := Color("393438")
const RIM := Color("524133")
const BLACK := Color("14141c")
const RED := Color("f53616")
const VIOLET := Color("924fd6")
const DEPTH := .0136
const ALTAR := preload("res://assets/vault.png")
const QUARANTINE := preload("res://assets/infirmary.png")
var camera := Camera3D.new()
var setting := Parts.new()
var cast := Cast.new()
var lamps: Array[OmniLight3D] = []
var floor_mat := StandardMaterial3D.new()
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
	environment.ambient_light_color = Color("a5b1c8")
	environment.ambient_light_energy = .44
	camera.environment = environment
	add_child(key)
	key.rotation_degrees = Vector3(-51,-34,0)
	key.light_color = Color("fff2dd")
	key.light_energy = .85
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 32
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.shadow_bias = .07
	key.shadow_normal_bias = 1.0
	var rim := DirectionalLight3D.new()
	rim.light_color = Color("86c9ed")
	rim.light_energy = .76
	rim.rotation_degrees = Vector3(-22,152,0)
	add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(13.1,9.25)
	plane.material = floor_mat
	floor_mat.albedo_color = Color("acaaa9")
	floor_mat.roughness = .58
	floor_mat.metallic = .18
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	add_child(setting)
	add_child(cast)
	for i in 6:
		var light := OmniLight3D.new()
		light.omni_range = 3.6
		light.position = Vector3(-5.79 if i%2==0 else 5.79,1.07,-3.85+floori(i/2.0)*3.61)
		add_child(light)
		lamps.append(light)
	hero_light.omni_range = 1.82
	hero_light.light_energy = 1.05
	add_child(hero_light)
	var relief := StandardMaterial3D.new()
	relief.albedo_texture = preload("res://assets/relief.png")
	relief.metallic = .22
	relief.roughness = .62
	for i in 6:
		var gate := MeshInstance3D.new()
		var tile := QuadMesh.new()
		tile.size = Vector2(1.98,1.68)
		tile.material = relief
		gate.mesh = tile
		gate.position = Vector3((i-2.5)*1.98,.79,-4.08)
		add_child(gate)
		var rib := MeshInstance3D.new()
		var beam := CylinderMesh.new()
		beam.material = relief
		beam.bottom_radius = .135
		beam.top_radius = .075
		rib.mesh = beam
		rib.position = Vector3((i-3)*1.98,.86,-4.035)
		add_child(rib)
	for side in [-1,1]:
		for i in 5:
			var block := MeshInstance3D.new()
			var tile := BoxMesh.new()
			tile.size = Vector3(.46,.68,1.5)
			tile.material = relief
			block.mesh = tile
			block.position = Vector3(side*6.11,.27,-3.25+1.58*i)
			add_child(block)
	add_child(flash)
	flash.omni_range = 3.65
	blood.size = Vector2.ONE
	var stain := ShaderMaterial.new()
	stain.shader = preload("res://world/blood.gdshader")
	blood.material = stain
	build(false)

func build(second: bool):
	cathedral = second
	var accent := VIOLET if second else RED
	floor_mat.albedo_texture = ALTAR if second else QUARANTINE
	for l in lamps:
		l.light_color = accent
	for prop in props:
		prop.queue_free()
	props.clear()
	for side in [-1,1]:
		for i in 5:
			var type: int = [2,0,3,0,2][i] if second else [0,1,0,1,0][i]
			decorate(type,side*6.19,-3.25+i*1.76,[2.62,1.72,1.91,1.06][type])
		for i in 3:
			decorate([3,2,0][i] if second else [3,1,0][i],side*(1.04+i*1.965),-4.01,1.06 if i==0 else 1.79)
	decorate(2 if second else 0,0,-3.99,1.9)
	setting.begin()
	# Deep plinth with a narrow illuminated lip and separate brass inlay.
	box(Vector3(0,-.65,0),Vector3(12.48,1.27,8.85),BLACK)
	for sign_x in [-1,1]:
		var x: float = sign_x*6.08
		box(Vector3(x,.08,0),Vector3(.42,.26,8.68),IRON)
		box(Vector3(x*.972,.2,0),Vector3(.04,.06,8.68),RIM)
		for i in 23:
			var z := -4.2+i*.38
			box(Vector3(x,.23,z),Vector3(.33,.105,.29),BLACK)
			box(Vector3(x,.287,z),Vector3(.18,.018,.032),accent,true)
		for i in 63:
			for j in 2:
				var a := Vector3(x+sign_x*(.13+.17*j+.083*sin(i*.39+j)),.63+.135*sin(i*.55+j*2),-4.25+i*.134)
				var b := Vector3(x+sign_x*(.13+.17*j+.083*sin((i+1)*.39+j)),.63+.135*sin((i+1)*.55+j*2),-4.25+(i+1)*.134)
				setting.link(a,b,.139 if j else .11,BLACK)
				setting.link(a,a.lerp(b,.7),.142 if j else .114,RIM if i%7==0 else IRON)
		for i in 6:
			var base := Vector3(x*1.075,0,-4.16+i*1.58)
			tower(base,accent,.78-i*.09)
			if i < 5:
				for j in 4:
					var a := base+Vector3(sign_x*(.3+j*.14),.7,0)
					var b := a+Vector3(sign_x*.34,-.63,.78)
					setting.link(a,b,.14,IRON)
					setting.link(b,a+Vector3(0,0,1.58),.14,IRON)
		for i in 16:
			var h := .23 if sign_x==1 else 1.18
			box(Vector3(-6+i*.8,h*.5,sign_x*4.42),Vector3(.78,h,.46),IRON)
			box(Vector3(-6+i*.8,h+.01,sign_x*4.42),Vector3(.72,.06,.42),RIM)
			box(Vector3(-6+i*.8,h+.05,sign_x*4.42),Vector3(.65,.062,.36),BLACK)
	for i in 51:
		var x := (i-25)*.33
		var h := 1.6+absf(sin(x*1.32))*.79
		box(Vector3(x,1,-4.94),Vector3(.324,4,.48),BLACK)
		box(Vector3(x,h*.5,-4.66),Vector3(.24,h,.21),RIM if second else IRON)
		box(Vector3(x,h*.5,-4.53),Vector3(.054,h*.87,.03),accent,true)
	for i in 7:
		var x := (i-3)*1.98
		tower(Vector3(x,0,-4.57),accent,2.4)
		if i < 6:
			for side in [-1,1]:
				for j in 5:
					var a := (j/5.0)*PI*.5
					var b := ((j+1)/5.0)*PI*.5
					var mid := Vector3(x+.99,.76,-4.19)
					setting.link(mid+Vector3(cos(a)*side,1.32*sin(a),0),mid+Vector3(cos(b)*side,1.32*sin(b),0),.115,RIM,Parts.BOX)
	for i in 3:
		setting.part(Parts.HOOP,Vector3(0,1.7,-4.05),Vector3.ONE*(1.55+i*.18),RIM,Basis(Vector3.RIGHT,PI/2))
	setting.part(Parts.BALL,Vector3(0,1.7,-4.05),Vector3(1.5,.75,.46),BLACK)
	setting.part(Parts.LIGHT,Vector3(0,1.65,-3.8),Vector3(.15,.45,.13),accent)
	setting.finish()

func box(p: Vector3, size: Vector3, color: Color, lit := false):
	setting.part(Parts.STRIP if lit else Parts.BOX,p,size,color)

func tower(p: Vector3, color: Color,h: float):
	box(p+Vector3.UP*h*.5,Vector3(.56,h,.56),BLACK)
	for j in 4:
		var x := .25 if j%2 else -.25
		var z := .25 if j>1 else -.25
		var base := p+Vector3(x,0,z)
		setting.link(base,base+Vector3.UP*(h+.55),.22,RIM if cathedral else IRON,Parts.SPIKE)
		if j>=2:
			box(base+Vector3(0,h*.54,.07),Vector3(.04,h*.66,.04),color,true)
	for f in [.1,.23,.78,1.0]:
		box(p+Vector3.UP*h*f,Vector3(.71,.09,.68),RIM if f==.78 else IRON)
	setting.part(Parts.BALL,p+Vector3.UP*h,Vector3(.53,.38,.53),IRON)
	setting.part(Parts.LIGHT,p+Vector3.UP*(h+.19),Vector3(.18,.18,.18),color)
	if cathedral:
		setting.link(p+Vector3.UP*h,p+Vector3.UP*(h+1),.41,RIM,Parts.SPIKE)

func sync(game):
	if cathedral != game.second:
		build(game.second)
	var t: float = game.elapsed
	camera.h_offset = sin(t*131)*game.shake*.006 if game.shake_enabled else 0.0
	camera.v_offset = cos(t*167)*game.shake*.006 if game.shake_enabled else 0.0
	hero_light.position = world(game.pos,.8)
	hero_light.light_color = game.tint()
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
var props: Array[Sprite3D] = []
var blood := PlaneMesh.new()
var pools: Array[MeshInstance3D] = []
var cursor := 0

func decorate(id: int,x: float,z: float,height: float):
	var icon := Sprite3D.new()
	icon.texture = preload("res://assets/props.png")
	icon.region_enabled = true
	icon.region_rect = Rect2(627*(id%2),627*(id>>1),627,627)
	icon.pixel_size = height/627
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.position = Vector3(x,height*.56,z)
	icon.no_depth_test = true
	icon.render_priority = -2
	icon.modulate = Color("ccc4c1") if id!=3 else Color.WHITE
	icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(icon)
	props.append(icon)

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
