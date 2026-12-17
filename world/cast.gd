extends "res://world/parts.gd"

const SHELL := Color("bfb5a4")
const DARK := Color("201923")
const BRONZE := Color("856c55")
const GORE := Color("80242a")
const EYE := Color("ff4935")
const MINT := Color("63ffe6")
const GOLD := Color("ffbb51")
const VIOLET := Color("d589ff")
var time := 0.0
var walk := 0.0
var last := Vector2.ZERO
func _ready():
	super()
	dynamic = true

func talon(base: Vector3,tip: Vector3,w: float,c: Color):
	var axis := tip-base
	part(TALON,base,Vector3(w,w,axis.length()),c,Basis(Quaternion(Vector3.BACK,axis.normalized())))

func origin(at: Vector2,dir: Vector2,scale_by: float):
	var angle := atan2(dir.x,dir.y)
	frame = Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*scale_by),Vector3((at.x-640)*.01,0,(at.y-360)*.0136))

func shadow(r: float):
	part(SHADE,Vector3(0,.008,0),Vector3(r,1,r*.79),Color.WHITE)

func update_actors(g):
	begin()
	time = g.elapsed
	for e in g.enemies:
		var shell := Color(2,2,2) if e.flash>0 else SHELL
		match e.kind:
			g.Kind.EYE:
				origin(e.pos,Vector2.DOWN,1.58 if e.elite else 1.0)
				eye(e.elite,shell)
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
				verger(e)
			_:
				var scale_by := 3.65 if e.kind==g.Kind.NURSE else (1.9 if e.elite else 1.0)
				origin(e.pos,e.face,scale_by)
				beast(e,shell)
	var traveled: Vector2 = g.pos-last
	last = g.pos
	walk += traveled.length()*.065
	origin(g.pos,g.aim,1.12)
	hero(g,traveled)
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
	var armor := Color.WHITE if g.invuln>0 else Color("dcaa58")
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
		# Coat tails trail the feet, even when the weapon points backwards.
		var hem := Vector3(side*.15,.058,-.21+.035*sin(walk+side))
		talon(chest+Vector3(.08*side,0,-.077),hem,.232,Color("512026"))
		part(PLATE,chest+Vector3(.112*side,.002,-.118),Vector3(.177,.126,.477),DARK,Basis(Vector3.RIGHT,1.13))
		var shoulder := chest+Vector3(.17*side,.048,0)
		var elbow := shoulder+Vector3(.063*side,-.127,.055)
		var hand := chest+Vector3(.114*side,.012,.28)
		link(shoulder,elbow,.091,DARK)
		link(elbow,hand,.113,armor)
		part(PLATE,shoulder,Vector3(.218,.233,.274),armor,Basis(Vector3.FORWARD,.55*side))
		part(PLATE,shoulder+Vector3(.03*side,-.043,-.02),Vector3(.197,.184,.252),BRONZE,Basis(Vector3.FORWARD,.71*side))
		link(hand,hand+Vector3(0,.03,.176),.071,DARK,BOX)
		for band in 3:
			var p := hand+Vector3(0,.026,.092+.034*band)
			link(p,p+Vector3.BACK*.014,.079,BRONZE,BOX)
		part(BOX,hand+Vector3(0,.036,.076),Vector3(.018,.059,.076),BRONZE)
		part(PLATE,elbow+Vector3(side*.02,.054,0),Vector3(.141,.149,.207),DARK)
		part(PLATE,elbow+Vector3(side*.02,.086,0),Vector3(.112,.127,.143),armor)
		link(hand+Vector3(0,.036,.071),hand+Vector3(0,.036,.178),.033,BRONZE)
		part(STRIP,hand+Vector3(0,.044,.17),Vector3(.018,.029,.036),dye)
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
	# Scarf segments follow the body, with their tips trailing behind the stride.
	var knot := chest+Vector3(-.09,.146,-.13)
	for i in 5:
		var follow := knot+Vector3(-.032+.021*cos(time*3.+i),-.031+.046*sin(walk*.34-i*.81+time*3.),-.073)
		link(knot,follow,.089-i*.009,Color("972b21"),BOX)
		knot = follow
	var head := chest+Vector3(0,.22,.027)
	part(PLATE,head,Vector3(.243,.286,.289),armor)
	part(BALL,head-Vector3.UP*.054,Vector3(.207,.107,.233),DARK)
	for side in [-1,1]:
		part(BOX,head+Vector3(.112*side,-.017,0),Vector3(.048,.114,.096),BRONZE)
		link(head+Vector3(.11*side,.034,.038),chest+Vector3(.114*side,.076,-.13),.046,BRONZE)
	part(PLATE,head+Vector3(0,.06,-.044),Vector3(.233,.187,.242),Color("eee4ca"))
	part(STRIP,head+Vector3(0,.15,-.059),Vector3(.04,.021,.104),MINT)
	for side in [-1,1]:
		part(STRIP,chest+Vector3(side*.162,.15,-.082),Vector3(.027,.029,.119),MINT)
	part(BALL,head+Vector3(0,.046,.076),Vector3(.224,.078,.219),DARK)
	part(LIGHT,head+Vector3(0,.106,.179),Vector3(.174,.014,.041),dye)
	part(HOOP,Vector3(0,.014,0),Vector3.ONE*.54,dye)
	if g.rig.bond>0:
		for i in (6 if g.rig.bond==100 else 3):
			for side in [-1,1]:
				var joint := chest+Vector3(.122*side,.114-i*.044,-.172)
				part(PLATE,joint,Vector3(.12,.128,.213),SHELL if g.evolution.form==2 else GORE,Basis(Vector3.UP,.54*side))
				talon(joint,joint+Vector3(.22*side,.119,-.22),.081,BRONZE)

func beast(e,shell: Color):
	var nurse: bool = e.kind==2
	var hunter: bool = e.kind==3
	var phase: float = time*(4 if nurse else 15)+e.pos.y*.015
	var spine := Vector3(0,.175+sin(phase*2)*.012,0)
	var accent := GOLD if hunter else EYE
	shadow(.4)
	if hunter:
		spine.y += .064
	part(BALL,spine,Vector3(.348,.129,.438),DARK)
	if not nurse:
		for i in 4:
			var joint := spine+Vector3(0,.207,-.177+i*.083)
			part(PLATE,joint,Vector3(.09,.07,.122),DARK if i%2 else BRONZE)
			talon(joint,joint+Vector3(0,.064,-.083),.036,SHELL)
	part(PLATE,spine+Vector3(0,.092,0),Vector3(.312,.246,.482),GORE)
	for side in [-1,1]:
		var socket := spine+Vector3(.096*side,.114,.08)
		if hunter:
			for i in 4:
				var spur := socket+Vector3(.071*side,.032,-.147+i*.064)
				talon(spur,spur+Vector3(side*(.195-i*.028),.156,-.221),.064,SHELL)
		part(PLATE,socket,Vector3(.196,.16,.30),shell,Basis(Vector3.FORWARD,.58*side))
		part(PLATE,socket+Vector3(0,-.016,-.142),Vector3(.212,.15,.242),BRONZE if hunter else shell,Basis(Vector3.FORWARD,.71*side))
		var fang := spine+Vector3(side*.112,.036,.17)
		talon(fang,fang+Vector3(-.077*side,-.096,.17),.066,shell)
		part(LIGHT,spine+Vector3(side*.049,.172,.226),Vector3(.038,.018,.044),accent)
		for j in 3:
			var root := spine+Vector3(.102*side,0,(j-1)*.085)
			var cycle: float = phase+PI*j+side*PI/2
			var elbow := root+Vector3(.147*side,.052,(j-1)*.047)
			var tip := Vector3(.351*side,.02+maxf(0,sin(cycle))*.082,(j-1)*.208+cos(cycle)*.06)
			if nurse:
				var joint := root.lerp(elbow,.6)+Vector3(.04*side,.11,.04)
				link(root,joint,.062,BRONZE)
				link(joint,elbow,.043,SHELL,SPIKE)
				part(BALL,joint,Vector3(.067,.041,.067),DARK)
				part(LIGHT,joint+Vector3(0,.038,0),Vector3(.022,.012,.02),EYE)
			else:
				link(root,elbow,.083,SHELL if not hunter else DARK)
			talon(elbow,tip,.073,shell if nurse or hunter else BRONZE)
			if nurse:
				part(PLATE,elbow+Vector3.UP*.014,Vector3(.103,.124,.171),BRONZE,Basis(Vector3.UP,1.17*side))
				link(root,elbow,.089,GORE)
			part(BALL,elbow,Vector3(.087,.049,.088),DARK)
		if hunter or nurse:
			var claw := spine+Vector3(.195*side,.06,.041)
			var joint := claw+Vector3(.12*side,.11,.185)
			link(claw,joint,.108,BRONZE)
			talon(joint,spine+Vector3(.16*side,.036,.47),.101,shell)
			talon(joint,spine+Vector3(.255*side,.026,.44),.053,shell)
			part(BALL,spine+Vector3(side*.141,.122,-.11),Vector3(.176,.118,.19),GORE)
			part(LIGHT,spine+Vector3(side*.155,.216,-.11),Vector3(.044,.017,.048),accent)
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
		# Articulated ribs arch from the flanks towards the exposed heart.
		for side in [-1,1]:
			for j in 7:
				var root := spine+Vector3(.194*side,.192,-.242+j*.057)
				var peak := root+Vector3(-.058*side,.16+.024*sin(j*.71+time*1.2),-.02)
				link(root,peak,.056,BRONZE)
				talon(peak,peak+Vector3(-.08*side,.056,-.071),.041,SHELL)
				talon(root,root+Vector3(.185*side,.14-.053*sin(j*.58),-.144),.031,BRONZE)
			var mask := spine+Vector3(.044*side,.193,.181)
			part(PLATE,mask,Vector3(.114,.227,.267),SHELL,Basis(Vector3.FORWARD,.3*side))
			for i in 5:
				var fang := mask+Vector3(.034*side,-.037,.121-.022*i)
				talon(fang,fang+Vector3(-.03*side,-.095,.044),.022,SHELL)
		# Crown with a beating, unarmoured slit between the ribs.
		var valve := spine+Vector3(0,.389,-.104)
		part(BALL,valve,Vector3(.21,.087,.294),Color("751019"))
		part(BALL,valve+Vector3.UP*.049,Vector3(.143,.064,.207),DARK)
		part(LIGHT,valve+Vector3.UP*.106,Vector3(pulse*1.27,.025,.141),Color("ef351c"))
		for j in 5:
			var offset := Vector3(.055,.094,-.078+j*.039)
			for s in [-1,1]:
				part(LIGHT,valve+offset*Vector3(s,1,1),Vector3(.019,.011,.022),EYE)
		part(LIGHT,valve+Vector3.UP*.121,Vector3(.018,.012,.089),Color("ffda77"))
		for i in 14:
			var v := Vector3(cos(i*TAU/14),0,sin(i*TAU/14)*1.23)
			talon(valve+v*.091,valve+v*.162+Vector3.UP*.113,.033,SHELL)
		for j in 5:
			part(PLATE,spine+Vector3(0,.35,.03+j*.042),Vector3(.083,.066,.066),BRONZE)
	if e.flash>0:
		part(LIGHT,spine+Vector3(0,.18,.035),Vector3(.208,.059,.18),Color.WHITE)

func eye(elite: bool,shell: Color):
	var core := Vector3(0,.405+.047*sin(time*4+frame.origin.x),.0)
	var hue := GOLD if elite else EYE
	shadow(.28)
	part(BALL,core,Vector3(.454,.223,.443),BRONZE if elite else DARK)
	part(BALL,core+Vector3(0,.1,.1),Vector3(.34,.166,.302),Color("b96c13") if elite else GORE)
	part(LIGHT,core+Vector3(0,.189,.187),Vector3(.149,.069,.123),hue)
	part(BALL,core+Vector3(0,.231,.219),Vector3(.048,.096,.12),DARK)
	for i in 8:
		var angle := TAU*i/8+time*.42
		var ray := Vector3(cos(angle),sin(angle)*.68,-sin(angle)*.68)
		link(core+ray*.182,core+ray*(.399 if elite else .268),.083,BRONZE if elite else shell,SPIKE)
	for side in [-1,1]:
		for i in 4:
			var edge := core+Vector3((.159-.018*i)*side,.08*i-.077,.145)
			part(PLATE,edge,Vector3(.145,.113,.255),SHELL,Basis(Vector3.FORWARD,side*(i*.33+.41)))
			talon(edge,edge+Vector3(.123*side,.186,-.155),.065,BRONZE)
	if elite:
		part(HOOP,core,Vector3.ONE*.69,BRONZE,Basis(Vector3.RIGHT,.78))
	for i in range(-2,3):
		var root := core+Vector3(.073*i,-.114,-.07)
		link(root,root+Vector3(.052*cos(time*6+i),-.23,-.048),.055,DARK,SPIKE)


func verger(e):
	var id: int = e.phase
	var hue: Color = [Color("ff563e"),Color("eea1d0"),Color("82c5fb")][id]
	var ivory := Color.WHITE if e.flash>0 else SHELL
	var heart := Vector3(0,.708+sin(time*2.7+id)*.077,0)
	shadow(.74)
	part(VEIL,heart-Vector3.UP*.21,Vector3(.84,.72,.89),[Color("7a2120"),Color("5d4456"),Color("293849")][id],Basis(Vector3.RIGHT,PI/2))
	part(VEIL,heart-Vector3.UP*.17,Vector3(.64,.69,.67),DARK,Basis(Vector3.RIGHT,PI/2))
	part(PLATE,heart+Vector3(0,.077,.19),Vector3(.29,.32,.44),ivory,Basis(Vector3.RIGHT,1.27))
	part(PLATE,heart+Vector3(0,.08,.24),Vector3(.19,.31,.34),DARK,Basis(Vector3.RIGHT,1.23))
	part(LIGHT,heart+Vector3(0,.127,.379),Vector3(.026,.078,.031),hue)
	var axis := Basis(Vector3.RIGHT,.79)
	for j in 2:
		part(HOOP,heart+Vector3.UP*.14,Vector3.ONE*(.77+.072*j),BRONZE,axis)
	for j in (9+id*3):
		var v := Vector3.RIGHT.rotated(Vector3.UP,PI*j/(8+id*3))
		var dir := axis*v
		talon(heart+dir*.31,heart+dir*(.68 if j%2 else .53),.073,ivory)
	for side in [-1,1]:
		for j in 6:
			var p := heart+Vector3(.22*side,.06-.077*j,.17)
			talon(p,p+Vector3(-.21*side,-.149,.126),.065,ivory)
		for j in 3:
			var root := heart+Vector3(side*.23,.023-j*.11,0)
			var wrist := root+Vector3(side*(.31-.055*j),.067-j*.096,.11)
			link(root,wrist,.131,BRONZE)
			var tip := wrist+Vector3(-side*.13,-.31+.12*sin(j+time*2+id),.21)
			talon(wrist,tip,.097,ivory)
			part(LIGHT,tip,Vector3(.028,.026,.032),hue)
