extends "res://world/parts.gd"
# Structural members, curved buttresses, conduits and recessed practical lights.
const IRON := Color("393936")
const RIM := Color("88745a")
const BONE := Color("bead8c")
const BLACK := Color("131719")
const OXIDE := Color("522929")
const FIRE := Color("ff6734")
const IVORY := Color("ffdea1")
const ICE := Color("c0e9ed")

func block(x: float,y: float,z: float,w: float,h: float,d: float,c: Color,lit := false):
	part(STRIP if lit else BOX,Vector3(x,y,z),Vector3(w,h,d),c)

func hoop(p: Vector3,d: float,c: Color):
	part(HOOP,p,Vector3.ONE*d,c,Basis(Vector3.RIGHT,PI/2))

func cable(a: Vector3,b: Vector3,sag: float,w: float,c := BLACK,segments := 12):
	var prev := a
	for i in range(1,segments+1):
		var t := float(i)/segments
		var p := a.lerp(b,t)-Vector3.UP*(4.*sag*t*(1.-t))
		link(prev,p,w,c)
		prev = p

func build(chapel: bool):
	begin()
	var c := IVORY if chapel else FIRE
	block(0,-.48,0,12.7,.92,8.71,BLACK)
	block(0,1.1,-4.97,17.,3.,.6,BLACK)
	# The round airlock and the cathedral's sunburst share a foundation.
	var hub := Vector3(0,.81,-4.25)
	part(BALL,hub,Vector3(2.21,1.04,.18),BLACK)
	for i in 4:
		hoop(hub+Vector3.BACK*(.07+.019*i),2.31-.213*i,RIM if i%2==0 else IRON)
	for i in 32:
		var dir := Vector3(cos(i*PI/16),sin(i*PI/16),0)
		var anchor := hub+Vector3.BACK*.12
		link(anchor+dir*.79,anchor+dir*(1.48 if chapel else 1.09),.07,BONE if chapel else IRON,SPIKE if chapel else BOX)
		if i%2==0:
			part(BALL,anchor+dir*.99,Vector3(.054,.026,.04),RIM)
	for s in [-1,1]:
		block(.32*s,.73,-4.15,.60,1.44,.15,IRON)
		block(.042*s,.67,-4.,.023,1.32,.02,c,true)
		for i in 5:
			block(s*(.095+i*.122),.71,-4.045,.035,1.35,.044,RIM)
		for i in 3:
			block(s*(.62+i*.064),.71,-4.02,.04,1.56,.09,BLACK)
		for i in 16:
			var x: float = s*(1.25+i*.356)
			block(x,.95,-4.52,.332,2.38,.38,IRON if i%2 else BLACK)
			block(x,.95,-4.29,.038,2.19,.09,RIM)
			if chapel:
				link(Vector3(x,.19,-4.07),Vector3(x+s*.2,1.83,-4.34),.18,BONE,SPIKE)
		for i in 4:
			var x: float = s*(1.21+i*1.46)
			block(x,.74,-4.23,.32,2.12,.43,BLACK)
			for j in [-1,1]:
				block(x+.135*j,.8,-4.,.049,2.,.11,RIM)
			for y in [.13,.23,.96,1.04]:
				block(x,y,-4.08,.43,.064,.27,IRON)
			if i==1:
				block(x,.67,-3.967,.094,1.1,.04,ICE,true)
			elif chapel:
				for j in 5:
					var h := .23+.16*sin(j*1.56)
					block(x+(j-2)*.1,h/2,-3.98,.054,h,.06,BONE)
					part(LIGHT,Vector3(x+(j-2)*.1,h+.06,-3.98),Vector3(.04,.07,.04),IVORY)
			if i>0:
				var a := Vector3(x,1.63,-3.96)
				cable(a,a-Vector3(s*1.47,.31,0),.67,.046)
				cable(a,a-Vector3(s*1.69,.49,0),.82,.026)
		# A braced rim with metal ribs reaching into the darkness on either side.
		block(s*7.16,.08,0,2.09,.33,10.6,BLACK)
		for j in 6:
			var x: float = s*(6.54+j*.185)
			for k in 14:
				var z := -4.45+k*.68
				var p := Vector3(x,.73+sin(k*.46+j)*.19,z)
				link(p,p+Vector3(0,.19*(sin((k+1)*.46+j)-sin(k*.46+j)),.68),.165,IRON)
				if k%3==j%3:
					link(p,p+Vector3(0,0,.076),.188,RIM)
		block(s*6.21,.12,0,.71,.51,8.53,BLACK)
		for j in 4:
			var x: float = s*(5.96+.107*j)
			link(Vector3(x,.37,-4.31),Vector3(x,.37,4.34),.086,IRON if j%2 else RIM,BOX)
		for i in 36:
			var z := i*.24-4.19
			block(s*6.43,.24,z,.46,.46,.201,IRON)
			block(s*5.92,.22,z,.081,.09,.171,RIM)
			block(s*6.09,.426,z,.31,.041,.062,BLACK)
		for i in 7:
			var z := -4.+1.24*i
			var p := Vector3(6.13*s,.38,z)
			for j in [-1,1]:
				var root := p+Vector3(0,0,j*.12)
				var knee := root+Vector3(s*.43,.74,.01)
				link(root,knee,.131,IRON,BOX)
				link(root+Vector3(-s*.034,0,0),knee-Vector3(s*.037,0,0),.043,RIM,BOX)
				link(knee,knee+Vector3(.8*s,.47,0),.139,IRON,BOX)
				link(knee,knee+Vector3(.09*s,.04,0),.17,RIM,BOX)
				link(knee,knee+Vector3(.31*s,.22,0),.034,RIM)
				part(BALL,knee+Vector3.UP*.077,Vector3(.084,.048,.084),RIM)
			if i%2==1:
				block(s*5.878,.207,z,.044,.147,.43,c,true)
				block(s*5.868,.22,z,.053,.041,.352,IVORY,true)
				block(s*6.02,.44,z,.14,.026,.39,c,true)
			else:
				for j in 3:
					var root := p+Vector3(j*.061*s,0,-.15)
					cable(root+Vector3(s*.66,1.41,0),root+Vector3(.04*s,.08,.98),.24+j*.072,.049)
			if chapel:
				link(p,p+Vector3(s*.39,1.46,0),.24,BONE,SPIKE)
				link(p,p+Vector3(-s*.14,.91,.31),.14,BONE,SPIKE)
	for i in 51:
		var x := (i-25)*.249
		block(x,.1,4.32,.228,.23,.39,IRON)
		block(x,.21,4.31,.173,.057,.306,BLACK)
		if i%6==1:
			block(x,.21,4.24,.046,.076,.116,c,true)
	finish()
