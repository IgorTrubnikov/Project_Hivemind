extends Node3D
# Batch rigid parts of the moving skeletons by geometry, with one draw per batch.
enum { BALL, BOX, SPIKE, LIGHT, STRIP, HOOP, SHADE }
var batches: Array[MultiMesh] = []
var counts: Array[int] = []
var dynamic := false
var fx_pool := {LIGHT:[], SHADE:[]}
var materials := {}
var frame := Transform3D.IDENTITY

func _ready():
	for shape in 7:
		var mesh: PrimitiveMesh
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		if shape in [BALL,SPIKE]:
			mat.albedo_texture = preload("res://assets/relief.png")
			mat.albedo_color = Color(2.7,2.55,2.35)
		mat.metallic = .23
		mat.roughness = .42
		match shape:
			BALL,LIGHT:
				var ball := SphereMesh.new()
				ball.height = 2.0
				ball.radial_segments = 10
				ball.rings = 6
				mesh = ball
			BOX,STRIP:
				mesh = BoxMesh.new()
			SPIKE:
				var spike := CylinderMesh.new()
				spike.top_radius = .015
				spike.bottom_radius = .5
				spike.radial_segments = 7
				spike.rings = 1
				mesh = spike
			HOOP:
				var hoop := TorusMesh.new()
				hoop.inner_radius = .47
				hoop.outer_radius = .5
				hoop.rings = 32
				hoop.ring_segments = 5
				mesh = hoop
			SHADE:
				mesh = PlaneMesh.new()
				var shadow := GradientTexture2D.new()
				shadow.fill = GradientTexture2D.FILL_RADIAL
				shadow.fill_from = Vector2(.5,.5)
				shadow.fill_to = Vector2(1,.5)
				shadow.gradient = Gradient.new()
				shadow.gradient.colors = PackedColorArray([Color(0,0,0,.96),Color(0,0,0,0)])
				mat.albedo_texture = shadow
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if shape in [LIGHT,STRIP,SHADE]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = mat
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = mesh
		batch.instance_count = [1560,600,1280,620,300,170,180][shape]
		batch.visible_instance_count = 0
		batch.custom_aabb = AABB(Vector3(-15,-4,-10),Vector3(30,12,20))
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		if shape in [LIGHT,STRIP,SHADE]:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		batches.append(batch)
		counts.append(0)

func begin():
	counts.fill(0)
	frame = Transform3D.IDENTITY

func finish():
	for i in batches.size():
		if dynamic and i in fx_pool:
			for j in range(counts[i],fx_pool[i].size()):
				fx_pool[i][j].visible = false
		else:
			batches[i].visible_instance_count = counts[i]

func part(id: int, at: Vector3, size: Vector3, color: Color, basis := Basis.IDENTITY):
	var b := batches[id]
	var index := counts[id]
	if index >= b.instance_count:
		return
	var pose := frame*Transform3D(basis.scaled_local(size),at)
	# The WebGL backend can leave non-shadow-casting instance transforms stale.
	if dynamic and id in fx_pool:
		var pool: Array = fx_pool[id]
		if index == pool.size():
			var new_part := MeshInstance3D.new()
			new_part.mesh = b.mesh
			new_part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(new_part)
			pool.append(new_part)
		var fx: MeshInstance3D = pool[index]
		fx.visible = true
		fx.transform = pose
		if id == LIGHT:
			if not materials.has(color):
				var mat := StandardMaterial3D.new()
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.albedo_color = color
				materials[color] = mat
			fx.material_override = materials[color]
		counts[id] += 1
		return
	b.set_instance_transform(index,pose)
	b.set_instance_color(index,color)
	counts[id] += 1

func link(a: Vector3,b: Vector3,width: float,color: Color,shape := BALL):
	var d := b-a
	if d.length_squared() < .000001:
		return
	var stretch := 1.0 if shape in [BOX,STRIP] else .53
	part(shape,(a+b)*.5,Vector3(width,d.length()*stretch,width),color,Basis(Quaternion(Vector3.UP,d.normalized())))
