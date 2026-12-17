extends "res://world/parts.gd"

const SHELL := Color("cdbb9e")
const DARK := Color("201923")
const BRONZE := Color("a37448")
const GORE := Color("87243a")
const EYE := Color("ff2939")
const MINT := Color("63ffe6")
const GOLD := Color("ffbb51")
const VIOLET := Color("d589ff")
var time := 0.0
var walk := 0.0
var last := Vector2.ZERO
var portraits: Array[Sprite3D] = []

func _ready():
	super()
	dynamic = true
	for i in 3:
		var icon := Sprite3D.new()
		icon.texture = preload("res://assets/choir.png")
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.pixel_size = .00114
		icon.visible = false
		icon.shaded = false
		icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(icon)
		portraits.append(icon)

func origin(at: Vector2,dir: Vector2,scale_by: float):
	var angle := atan2(dir.x,dir.y)
	frame = Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*scale_by),Vector3((at.x-640)*.01,0,(at.y-360)*.0136))

func shadow(r: float):
	part(SHADE,Vector3(0,.008,0),Vector3(r,1,r*.79),Color.WHITE)

func update_actors(g):
	begin()
	time = g.elapsed
	used = 0
	for icon in portraits:
		icon.visible = false
	for e in g.enemies:
		var shell := Color(2,2,2) if e.flash>0 else SHELL
		match e.kind:
			g.Kind.EYE:
				origin(e.pos,Vector2.DOWN,1.58 if e.elite else 1.0)
				eye(e.elite,shell)
				plate(g.ATLAS,g.REGIONS[3],.64,Vector3(0,.55,.13),-.79,e.flash)
			g.Kind.CANTOR:
				origin(e.pos,Vector2.DOWN,1.0)
				shadow(.4)
				var loc := Vector3(0,.45+.05*sin(time*3),0)
				for j in 7:
					var arm := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7+time)
					link(loc+arm*.2,loc+arm*.105-Vector3.UP*.39,.154,BRONZE,SPIKE)
				part(BALL,loc,Vector3(.32,.23,.285),SHELL)
				part(LIGHT,loc+Vector3(0,.04,.13),Vector3(.138,.119,.093),VIOLET)
				part(HOOP,loc+Vector3(0,.114,-.09),Vector3.ONE*.67,BRONZE,Basis(Vector3.RIGHT,.82))
			g.Kind.VOICE:
				origin(e.pos,Vector2.DOWN,1.0)
				shadow(.78)
				var icon := portraits[e.phase]
				icon.visible = true
				icon.position = frame.origin+Vector3.UP*(.56+sin(time*3+e.phase)*.075)
				icon.modulate = Color(2,2,2) if e.flash>0 else [Color("ffc0c0"),Color.WHITE,Color("adbaff")][e.phase]
				part(HOOP,Vector3(0,.04,0),Vector3.ONE*1.02,BRONZE)
			_:
				var scale_by := 3.65 if e.kind==g.Kind.NURSE else (1.9 if e.elite else 1.0)
				origin(e.pos,e.face,scale_by)
				beast(e,shell)
				if e.kind==g.Kind.NURSE:
					plate(g.ATLAS,g.REGIONS[1],.62,Vector3(0,.446,.05),-PI/2,e.flash)
				elif e.kind==g.Kind.REAPER:
					plate(g.REAPER_TEXTURE,Rect2(Vector2.ZERO,g.REAPER_TEXTURE.get_size()),.75,Vector3(0,.42,0),-PI/2,e.flash)
				else:
					plate(g.ATLAS,g.REGIONS[2],.53,Vector3(0,.324,.01),-PI/2,e.flash)
	var traveled: Vector2 = g.pos-last
	last = g.pos
	walk += traveled.length()*.065
	origin(g.pos,g.aim,1.12)
	hero(g,traveled)
	if g.rig.bond:
		var id: int = g.evolution.form
		if id>=0:
			plate(g.FORMS,g.NEW_REGIONS[id],.83,Vector3(0,.81,-.04),-PI/2,0)
		else:
			plate(g.ATLAS,g.REGIONS[0],.76,Vector3(0,.78,-.04),-PI/2,0)
	for i in range(used,plates.size()):
		plates[i].visible = false
	for node in g.cysts:
		origin(node.pos,Vector2.DOWN,1.0)
		shadow(.43)
		part(HOOP,Vector3(0,.04,0),Vector3.ONE*.57,BRONZE)
		part(BALL,Vector3(0,.155,0),Vector3(.41,.183,.41),GORE)
		part(LIGHT,Vector3(0,.29,0),Vector3(.18,.123+.025*sin(time*6),.19),GOLD)
		for i in 7:
			var d := Vector3(cos(i*TAU/7),0,sin(i*TAU/7))
			link(d*.23,d*.116+Vector3.UP*.425,.091,SHELL,SPIKE)
	for shard in g.shards:
		frame = Transform3D(Basis(Vector3(1,0,1).normalized(),shard.spin*shard.life),shard.p)
		part(SPIKE,Vector3.ZERO,shard.size,shard.color)
	finish()

func hero(g,delta: Vector2):
	shadow(.43)
	var stride := 1.0 if delta.length()>.01 else .0
	var bob := .03*absf(sin(walk))*stride
	var chest := Vector3(0,.48+bob,.035-g.kick*.042)
	var dye: Color = g.tint()
	var armor := Color.WHITE if g.invuln>0 else Color("f8efd8")
	var leg_dir := Vector3(delta.x,0,delta.y).normalized()
	leg_dir = frame.basis.inverse()*leg_dir
	for side in [-1,1]:
		var hip := Vector3(.075*side,.32,0)
		var foot: Vector3 = Vector3(.103*side,.045,.02)+leg_dir*.16*cos(walk)*side
		foot.y += maxf(0,sin(walk)*side)*.103*stride
		var knee := hip.lerp(foot,.52)+Vector3(.025*side,.018,.085)
		link(hip,knee,.119,DARK)
		link(knee,foot,.103,armor)
		part(BALL,knee,Vector3(.115,.066,.12),BRONZE)
		part(BOX,foot,Vector3(.108,.087,.164),DARK)
		var shoulder := chest+Vector3(.17*side,.048,0)
		var elbow := shoulder+Vector3(.063*side,-.127,.055)
		var hand := chest+Vector3(.114*side,.012,.28)
		link(shoulder,elbow,.091,DARK)
		link(elbow,hand,.113,armor)
		part(BALL,shoulder,Vector3(.17,.091,.164),armor)
		part(BALL,hand,Vector3(.09,.052,.123),DARK)
		part(LIGHT,hand+Vector3(0,0,.075),Vector3(.045,.022,.09),dye)
		if g.rig.rank[0 if side==1 else 1]:
			var mount := shoulder+Vector3(.055*side,.094,-.023)
			link(mount,mount+Vector3(0,.03,.36),.075,BRONZE)
			link(mount,mount+Vector3(0,.035,.26),.088,DARK)
			part(LIGHT,mount+Vector3(0,.03,.18),Vector3(.021,.077,.072),GOLD)
		for i in (4 if g.rig.bond==100 else (3 if g.rig.bond>0 else 0)):
			var v := chest+Vector3(.08*side,-.02,-.076)
			for j in (7 if g.rig.bond==100 else 4):
				var next := v+Vector3(side*(.081-i*.012),.035*(i-.6)+sin(time*5+i+j)*.022,-.063-j*.011)
				link(v,next,.064-j*.008,DARK if g.evolution.form!=2 else armor)
				v = next
			part(LIGHT,v,Vector3(.044,.019,.053),dye)
			if g.evolution.form==2:
				link(v,v+Vector3(.12*side,.17,-.08),.088,armor,SPIKE)
			if g.evolution.form==1:
				part(BALL,chest+Vector3(.216*side,i*.087,-.119),Vector3(.19,.099,.19),GORE)
	part(BALL,chest,Vector3(.323,.204,.24),armor)
	part(BOX,chest+Vector3(0,-.018,-.071),Vector3(.15,.235,.161),DARK)
	part(STRIP,chest+Vector3(0,.01,-.157),Vector3(.035,.162,.022),dye)
	for j in 4:
		part(BALL,chest+Vector3(0,j*.074-.14,-.103),Vector3(.091,.044,.06),BRONZE)
	var head := chest+Vector3(0,.22,.027)
	part(BALL,head,Vector3(.267,.159,.28),armor)
	part(BALL,head+Vector3(0,.046,.076),Vector3(.277,.112,.266),DARK)
	part(LIGHT,head+Vector3(0,.106,.179),Vector3(.205,.017,.056),dye)
	part(HOOP,Vector3(0,.014,0),Vector3.ONE*.56,dye)

func beast(e,shell: Color):
	var nurse: bool = e.kind==2
	var hunter: bool = e.kind==3
	var phase: float = time*(4 if nurse else 15)+e.pos.y*.015
	var spine := Vector3(0,.175+sin(phase*2)*.012,0)
	var accent := GOLD if hunter else EYE
	shadow(.4)
	if hunter:
		spine.y += .064
	part(BALL,spine,Vector3(.36,.136,.42),DARK)
	part(BALL,spine+Vector3(0,.063,.057),Vector3(.298,.118,.34),shell)
	part(BALL,spine+Vector3(0,.025,.189),Vector3(.195,.067,.114),DARK)
	for i in 4:
		var p := spine+Vector3(0,.168,.14-i*.078)
		part(BALL,p,Vector3(.047,.023,.062),DARK)
		link(p,p+Vector3(0,.055,-.094),.04,BRONZE,SPIKE)
	for side in [-1,1]:
		part(BALL,spine+Vector3(side*.083,.136,.132),Vector3(.086,.038,.091),DARK)
		part(LIGHT,spine+Vector3(side*.084,.155,.147),Vector3(.042,.022,.054),accent)
		part(LIGHT,spine+Vector3(side*.059,.057,.234),Vector3(.061,.025,.061),accent)
		for j in 3:
			var root := spine+Vector3(.102*side,0,(j-1)*.085)
			var cycle: float = phase+PI*j+side*PI/2
			var elbow := root+Vector3(.124*side,.052,(j-1)*.047)
			var tip := Vector3(.283*side,.02+maxf(0,sin(cycle))*.082,(j-1)*.208+cos(cycle)*.06)
			if nurse:
				var joint := root.lerp(elbow,.6)+Vector3(.04*side,.11,.04)
				link(root,joint,.062,BRONZE)
				link(joint,elbow,.043,SHELL,SPIKE)
				part(BALL,joint,Vector3(.067,.041,.067),DARK)
				part(LIGHT,joint+Vector3(0,.038,0),Vector3(.022,.012,.02),EYE)
			else:
				link(root,elbow,.083,SHELL if not hunter else DARK)
			link(elbow,tip,.076,shell if nurse or hunter else BRONZE,SPIKE)
			part(BALL,elbow,Vector3(.087,.049,.088),DARK)
		if hunter or nurse:
			link(spine+Vector3(.18*side,0,.05),spine+Vector3(.11*side,.043,.45),.105,shell,SPIKE)
			part(BALL,spine+Vector3(side*.141,.122,-.11),Vector3(.176,.118,.19),GORE)
			part(LIGHT,spine+Vector3(side*.155,.216,-.11),Vector3(.092,.042,.11),accent)
		if nurse:
			for i in 3:
				var root := spine+Vector3(side*.103,.138,-.22+i*.099)
				var knee := root+Vector3(side*.172,.139,.026)
				link(root,knee,.07,BRONZE)
				link(knee,knee+Vector3(side*.092,-.13,.15+sin(i+time)*.08),.053,shell,SPIKE)
			for i in 5:
				link(spine+Vector3(.17*side,.17,-.19+i*.052),spine+Vector3(.04*side,.32,-.17+i*.052),.042,shell)
	if nurse:
		part(BALL,spine+Vector3(0,.207,-.103),Vector3(.271,.154,.3),GORE)
		var pulse := .05+.01*sin(time*6)
		part(LIGHT,spine+Vector3(0,.35,-.095),Vector3(.052,pulse,.084),EYE)
		for j in 9:
			var v := Vector3(cos(j*TAU/9),0,sin(j*TAU/9))
			var crown := spine+Vector3(0,.322,-.103)
			link(crown+v*.038,crown+v*.14+Vector3.UP*.078,.041,SHELL,SPIKE)
			link(crown+v*.068,crown+v*.122-Vector3.UP*.145,.022,BRONZE)
	if e.flash>0:
		part(LIGHT,spine+Vector3(0,.18,.035),Vector3(.208,.059,.18),Color.WHITE)

func eye(elite: bool,shell: Color):
	var core := Vector3(0,.405+.047*sin(time*4+frame.origin.x),.0)
	var hue := GOLD if elite else EYE
	shadow(.28)
	part(BALL,core,Vector3(.454,.223,.443),BRONZE if elite else DARK)
	part(BALL,core+Vector3(0,.1,.1),Vector3(.34,.166,.302),Color("b96c13") if elite else GORE)
	part(LIGHT,core+Vector3(0,.189,.187),Vector3(.2,.092,.154),hue)
	part(BALL,core+Vector3(0,.231,.219),Vector3(.048,.096,.12),DARK)
	for i in 8:
		var angle := TAU*i/8+time*.42
		var ray := Vector3(cos(angle),sin(angle)*.68,-sin(angle)*.68)
		link(core+ray*.182,core+ray*(.399 if elite else .268),.083,BRONZE if elite else shell,SPIKE)
	if elite:
		part(HOOP,core,Vector3.ONE*.69,BRONZE,Basis(Vector3.RIGHT,.78))
	for i in range(-2,3):
		var root := core+Vector3(.073*i,-.114,-.07)
		link(root,root+Vector3(.052*cos(time*6+i),-.23,-.048),.055,DARK,SPIKE)

# Detailed dorsal plates follow the pose of the articulated body in world space.
var plates: Array[Sprite3D] = []
var used := 0

func plate(sheet: Texture2D,rect: Rect2,height: float,pivot: Vector3,angle: float,flash: float):
	if plates.size()==used:
		var item := Sprite3D.new()
		item.region_enabled = true
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(item)
		plates.append(item)
	var item := plates[used]
	used += 1
	item.visible = true
	item.texture = sheet
	item.region_rect = rect
	item.transform = frame*Transform3D(Basis(Vector3.RIGHT,angle),pivot)
	item.pixel_size = height/rect.size.y
	item.modulate = Color(1.85,1.64,1.51) if flash>0 else Color.WHITE
