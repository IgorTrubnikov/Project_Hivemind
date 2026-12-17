extends "res://world/masonry.gd"

const TEAL := Color("85e1d6")
const COAL := Color("16191c")
const INCENSE := Color("ffb66b")
var fire := ShaderMaterial.new()
var lamps: Array[OmniLight3D] = []
var eye := Camera3D.new()
var hover := -1
var glass := ShaderMaterial.new()
var target := Vector3.ZERO
var entered := false

func prepare(noise: Texture2D):
	add_child(eye)
	weather(noise)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("040608")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aabcbd")
	env.ambient_light_energy = .24
	eye.environment = env
	eye.position = Vector3(0,1.72,9.5)
	eye.fov = 42.
	var floor_mat := ShaderMaterial.new()
	for mat in [fire,floor_mat]:
		mat.shader = preload("res://world/threshold.gdshader")
		mat.set_shader_parameter("grain",noise)
	floor_mat.set_shader_parameter("ground",true)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(17,17)
	floor_mesh.material = floor_mat
	var pavement := MeshInstance3D.new()
	pavement.mesh = floor_mesh
	add_child(pavement)
	var eclipse := MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(4.12,4.12)
	disc.material = fire
	eclipse.mesh = disc
	eclipse.position = Vector3(0,2.48,-.37)
	add_child(eclipse)
	for i in 3:
		var lamp := OmniLight3D.new()
		lamp.position = [Vector3(-4.,1.7,1.31),Vector3(.1,2.28,1.37),Vector3(4.,1.86,1.26)][i]
		lamp.omni_range = [3.6,4.94,3.89][i]
		lamp.light_color = [INCENSE,FIRE,TEAL][i]
		add_child(lamp)
		lamps.append(lamp)
	var sky := DirectionalLight3D.new()
	sky.rotation_degrees = Vector3(-32,-40,0)
	sky.light_color = Color("9bb1b6")
	sky.light_energy = .46
	add_child(sky)
	begin()
	architecture()
	reliquary()
	trader()
	archive()
	var jar := CylinderMesh.new()
	jar.top_radius = .894
	jar.bottom_radius = .894
	jar.height = 2.39
	jar.cap_bottom = false
	jar.cap_top = false
	glass.shader = preload("res://world/specimen.gdshader")
	glass.set_shader_parameter("grain",noise)
	jar.material = glass
	var tank := MeshInstance3D.new()
	tank.mesh = jar
	tank.position = Vector3(4.,1.68,.2)
	add_child(tank)
	finish()

func animate(g,dt: float):
	var t: float = g.clock
	var title: bool = g.mode==g.Mode.TITLE
	var mouse: Vector2 = g.get_local_mouse_position()
	hover = -1
	if g.mode==g.Mode.HUB:
		for i in 3:
			if g.hub.spot(i).has_point(mouse):
				hover = i
	var px := clampf((mouse.x-640.)/640.,-1.,1.)
	var py := clampf((mouse.y-360.)/360.,-1.,1.)
	var point := Vector3(-1.29,2.46,5.69) if title else Vector3(0,1.78,9.96)
	var weight := 1.-exp(-dt*7.2) if entered else 1.
	entered = true
	eye.position = eye.position.lerp(point+Vector3(px*.067,py*-.038,.052*sin(t*.39)),weight)
	target = target.lerp(Vector3(point.x,2.37 if title else 2.3,0),weight)
	eye.look_at(target)
	glass.set_shader_parameter("clock",t)
	for i in 3:
		lamps[i].light_energy = [3.66,1.76,2.84][i]+(.87 if hover==i else 0.)+.106*sin(t*6.+i)+.073*sin(t*13.+i)
	fire.set_shader_parameter("clock",t)

func architecture():
	block(0,3,-1.88,20,9,.58,COAL)
	for s in [-1,1]:
		for i in 17:
			var x: float = s*(2.18+.309*i)
			var height := 5.6+sin(i*.5)*1.15
			block(x,height*.5,-1.25,.286,height,.36,IRON)
			block(x,height*.5,-1.04,.034,height,.063,RIM)
			link(Vector3(x,0,-.86),Vector3(x,height,-.86),.18,BLACK)
			if i%3==1:
				block(x,3.41,-.84,.037,4.29,.064,Color("678289"),true)
		for i in 3:
			var x: float = s*(2.37+i*3.53)
			block(x,2.85,-.31,.58,6.38,.76,COAL)
			for j in 5:
				block(x+(j-2)*.095,2.72,.083,.045,5.48,.093,RIM if j%2 else IRON)
			for h in [.14,.31,.91,3.68,3.83,4.15]:
				block(x,h,-.09,.724,.104,.828,RIM if h==.31 else IRON)
			for j in 3:
				var from := Vector3(x,3.83+j*.119,.1)
				for k in 13:
					var a := (k+1)*PI/26.
					var to := Vector3(x-s*2.37*(1-cos(a)),3.83+j*.119+sin(a)*1.63,.1)
					link(from,to,.096,RIM if j==1 else IRON,BOX)
					from = to
		for j in 9:
			var a := Vector3(s*(6.23+j*.068),6.,.32+j*.128)
			var b := Vector3(s*(.74+j*.184),4.47-.114*j,.21)
			cable(a,b,1.02+.58*sin(j*4.52),.019+.012*(j%4),BLACK,20)
		for j in 5:
			var a := Vector3(s*2.38,1.9+.1*j,.16)
			var b := Vector3(s*(4.86+.23*j),.31,.84)
			cable(a,b,.95-.083*j,.073,BLACK)
	for j in 8:
		var z := j*.21
		var h := .62-j*.08
		block(0,h*.5,z,3.56+j*.18,h,.25,IRON)
		block(0,h,z+.12,3.6+j*.18,.018,.032,RIM)
		for side in [-1,1]:
			block(side*(1.66+j*.086),h+.01,z+.1,.061,.036,.114,INCENSE,true)

func reliquary():
	var center := Vector3(0,2.48,-.26)
	for i in 6:
		hoop(center+Vector3.BACK*i*.033,3.61+.162*i,IRON if i%2 else RIM)
	for i in 80:
		var d := Vector3(cos(i*TAU/80),sin(i*TAU/80),0)
		var p := center+Vector3.BACK*.232
		link(p+d*1.851,p+d*(2.36 if i%5==0 else 2.17),.075,BLACK,BOX)
		if i%5==0:
			part(BALL,p+d*1.973,Vector3(.096,.048,.087),RIM)
	# A suspended ossuary obscures the core of the aperture.
	var spine := Vector3(0,2.69,.29)
	part(VEIL,spine-Vector3.UP*.93,Vector3(1.24,.88,2.4),BLACK,Basis(Vector3.RIGHT,PI/2))
	part(PLATE,spine+Vector3(0,.32,.21),Vector3(.67,.74,1.11),IRON,Basis(Vector3.RIGHT,1.14))
	part(PLATE,spine+Vector3(0,.296,.41),Vector3(.41,.59,.85),COAL,Basis(Vector3.RIGHT,1.29))
	var brow := Vector3(0,3.06,.966)
	for s in [-1,1]:
		var p := brow+Vector3(.073*s,.23,0)
		link(p,brow+Vector3(.03*s,-.32,.071),.079,IRON,SPIKE)
		for i in 5:
			var base := brow+Vector3(s*(.079+i*.026),.17-i*.105,0)
			link(base,base+Vector3(s*.195,.105,.04),.049,RIM,SPIKE)
			link(base,base+Vector3(s*.07,-.104,.043),.023,RIM)
	part(BALL,brow,Vector3(.105,.201,.139),BLACK)
	part(LIGHT,brow+Vector3.BACK*.071,Vector3(.032,.153,.02),FIRE)
	part(LIGHT,brow+Vector3.BACK*.079,Vector3(.012,.101,.019),IVORY)
	for i in 17:
		part(PLATE,spine+Vector3(0,-.14-i*.102,.418),Vector3(.16,.157,.218),RIM,Basis(Vector3.RIGHT,1.15))
	for s in [-1,1]:
		for i in 11:
			var y := .042-i*.131
			var width := .77-.038*i+.071*sin(i*.8)
			var base := spine+Vector3(s*width,y,.01)
			var joint := spine+Vector3(s*width*.71,y-.18,.378)
			var tip := spine+Vector3(s*.078,y-.279,.452)
			link(base,joint,.09,IRON)
			link(joint,tip,.095,RIM,SPIKE)
			link(base,base+Vector3(s*.149,.15,-.15),.112,IRON,SPIKE)
		for i in 9:
			var a := spine+Vector3(s*(.26+i*.064),.12-i*.09,.018)
			var b := Vector3(s*(.12+.187*i),5.22-i*.21,.02)
			cable(a,b,.19+i*.073,.023+.016*(i%3),BLACK)
		for i in 7:
			var a := spine+Vector3(s*.63,.07-i*.057,.04)
			var b := Vector3(s*(2.15+i*.073),2.67+i*.21,-.083)
			cable(a,b,.38+.15*i,.014+i*.004,COAL)
		for j in 4:
			var p := spine+Vector3(s*(.28+.048*j),.24-j*.12,.108)
			link(p,p+Vector3(s*(.29+.18*j),1.-.15*j,-.189),.128,IRON,SPIKE)

func trader():
	var p := Vector3(-4,1.91,.364)
	part(VEIL,p-Vector3.UP*.72,Vector3(1.82,1.23,1.85),OXIDE,Basis(Vector3.RIGHT,PI/2))
	part(VEIL,p,Vector3(.95,.94,1.13),COAL,Basis(Vector3.RIGHT,1.26))
	part(PLATE,p+Vector3(0,.022,.376),Vector3(.47,.571,.665),RIM,Basis(Vector3.RIGHT,1.13))
	for s in [-1,1]:
		var lens := p+Vector3(.104*s,.109,.594)
		part(BALL,lens,Vector3(.154,.083,.158),BLACK)
		hoop(lens+Vector3.BACK*.039,.146,RIM)
		part(LIGHT,lens+Vector3.BACK*.074,Vector3(.034,.018,.022),INCENSE)
		for i in 3:
			var root := p+Vector3(.18*s,-.12,.554-i*.03)
			cable(root,p+Vector3(s*.42,-.27,.13+i*.034),.235+i*.055,.028,RIM)
		for i in 4:
			var base := p+Vector3(.31*s,-.36-i*.089,.331)
			link(base,base+Vector3(-s*.29,-.167,.11),.034,RIM)
		link(p+Vector3(.43*s,-.31,.14),p+Vector3(.27*s,-.72,.82),.241,BLACK)
		for j in 4:
			link(p+Vector3(s*(.191+j*.043),-.71,.795),p+Vector3(s*(.141+j*.06),-.779,1.021),.044,BONE)
	link(p+Vector3(0,.08,.483),p+Vector3(0,-.422,.85),.237,RIM,SPIKE)
	block(-4,.52,1.31,2.85,1.04,.67,BLACK)
	block(-4,1.06,1.31,2.95,.093,.76,RIM)
	for i in 17:
		var x := -5.28+i*.164
		block(x,.531,1.67,.038,.83,.036,IRON)
		if absf(x+4)<.49:
			continue
		var h := .184+.13*sin(i*4.44)
		block(x,1.112+h*.5,1.34,.075,h,.075,BONE)
		part(LIGHT,Vector3(x,1.17+h,1.34),Vector3(.047,.077,.041),IVORY)

func archive():
	var p := Vector3(4,1.68,.2)
	for i in 24:
		var a := i*PI/12.
		var offset := Vector3(cos(a),0,sin(a))*.932
		for s in [-1,1]:
			link(p+offset+Vector3.UP*1.21*s,p+offset*.71+Vector3.UP*1.66*s,.13,RIM)
			part(BALL,p+offset+Vector3.UP*1.23*s,Vector3(.133,.067,.131),IRON)
		if i>12 or i%6==0:
			link(p+offset-Vector3.UP*1.24,p+offset+Vector3.UP*1.24,.089,IRON)
			if i%4==1:
				link(p+offset*.94-Vector3.UP*1.21,p+offset*.94+Vector3.UP*1.21,.021,Color("629f9e"),STRIP)
	for h in [-1.43,-1.31,-1.18,1.18,1.31,1.43]:
		part(HOOP,p+Vector3.UP*h,Vector3.ONE*1.98,RIM)
	part(PLATE,p+Vector3(-.08,.498,.03),Vector3(.82,.79,.85),IRON,Basis(Vector3.RIGHT,.83))
	for s in [-1,1]:
		for i in 5:
			var root := p+Vector3(-.084+.141*s,.47+i*.06,.28)
			link(root,root+Vector3(.2*s,-.086,.091),.053,BONE,SPIKE)
		part(BALL,p+Vector3(-.094+s*.108,.44,.36),Vector3(.128,.078,.108),BLACK)
		part(LIGHT,p+Vector3(-.094+s*.108,.44,.416),Vector3(.041,.027,.029),TEAL)
		cable(p+Vector3(.18*s,.48,.36),p+Vector3(.64*s,1.4,.12),.56,.037,COAL)
	for i in 13:
		var v := Vector3(sin(i*.36)*.286,.29-i*.09,0)
		part(BALL,p+v,Vector3(.38-i*.022,.114,.201),COAL)
		for side in [-1,1]:
			if i<7:
				link(p+v,p+v+Vector3(side*.29,-.146,.27),.063,BONE,SPIKE)
	for i in 6:
		cable(p+Vector3(-.21+i*.082,.51,0),p+Vector3(-.86+i*.285,1.3,-.1),.44*sin(i*.82),.036,COAL)
