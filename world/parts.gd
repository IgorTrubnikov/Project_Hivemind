extends Node3D
# Batch rigid parts of the moving skeletons by geometry, with one draw per batch.
enum { BALL, BOX, SPIKE, LIGHT, STRIP, HOOP, SHADE, PLATE, TALON, VEIL }
var batches: Array[MultiMesh] = []
var counts: Array[int] = []
var dynamic := false
var fx_pool := {LIGHT:[], SHADE:[]}
var materials := {}
var frame := Transform3D.IDENTITY

func _ready():
	for shape in 10:
		var mesh: Mesh
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.metallic = .18
		mat.roughness = .52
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
			PLATE,TALON,VEIL:
				mesh = sculpt(shape)
		if shape in [LIGHT,STRIP,SHADE]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if mesh is PrimitiveMesh:
			mesh.material = mat
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = mesh
		batch.instance_count = [2800,1100,1800,660,340,210,200,980,1600,20][shape]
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

func weather(noise: Texture2D):
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://world/surface.gdshader")
	surface.set_shader_parameter("grain",noise)
	surface.set_shader_parameter("moving",dynamic)
	for index in [BALL,BOX,SPIKE,HOOP,PLATE,TALON,VEIL]:
		var mesh := batches[index].mesh
		if mesh is ArrayMesh:
			mesh.surface_set_material(0,surface)
		else:
			mesh.material = surface

# Longitudinal cross-sections of a keeled shell, a recurved barb and pleated mantle.
# All point along +Z. Ring tuple is height, half width, half depth and arch.
func sculpt(shape: int) -> ArrayMesh:
	var rings: Array
	match shape:
		PLATE:
			rings = [[-.52,.01,.01,-.07],[-.32,.39,.26,.06],[-.02,.49,.31,.13],[.21,.40,.25,.08],[.39,.29,.19,.03],[.54,.005,.01,-.1]]
		TALON:
			rings = [[0.,.39,.36,.0],[.18,.52,.44,.06],[.34,.49,.42,.1],[.64,.33,.33,.11],[.83,.21,.2,.072],[1.,.006,.01,-.05]]
		_:
			rings = [[-.45,.09,.09,.0],[-.35,.32,.28,.0],[-.22,.34,.27,.0],[.13,.37,.31,.01],[.38,.47,.36,.02],[.5,.54,.45,.03]]
	var count := 48 if shape==VEIL else 12
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rings.size():
		var ring: Array = rings[i]
		for j in count:
			var a := j*TAU/count
			var r := 1.0
			if shape==VEIL:
				r += .077*cos(a*16.)+.062*sin(a*7.+i*.2)
			var h: float = sin(a)*ring[2]*r+ring[3]
			if shape==PLATE:
				h += .118*pow(maxf(0.,sin(a)),14)
			var z: float = ring[0]
			if i==rings.size()-1 and shape==VEIL:
				z += .08*sin(a*7.)
			mesh.add_vertex(Vector3(cos(a)*ring[1]*r,h,z))
			if i>0:
				var v := i*count+j
				var u := i*count+(j+1)%count
				for idx in [v-count,v,u,u,u-count,v-count]:
					mesh.add_index(idx)
	mesh.generate_normals()
	return mesh.commit()
