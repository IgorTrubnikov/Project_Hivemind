extends RefCounted
# The same engraved marks identify a module at the counter and in the field.
const PAPER := Color("e1d3b5")
const DARK := Color("111314")
const BRASS := Color("bf955e")
const LACQUER := Color("a84732")
const CYAN := Color("94beb7")

static func rod(g,a: Vector2,b: Vector2,c := PAPER,w := 1.3):
	g.draw_line(a,b,c,w,true)

static func ring(g,p: Vector2,r: float,c := PAPER,w := 1.2):
	g.draw_arc(p,r,0,TAU,64,c,w,true)

static func shape(g,pts: Array,stroke := PAPER,fill := DARK):
	var polygon := PackedVector2Array(pts)
	g.draw_colored_polygon(polygon,fill)
	polygon.append(polygon[0])
	g.draw_polyline(polygon,stroke,1.45,true)

static func draw(g,id: int,point: Vector2,size: float):
	g.draw_set_transform(point,0,Vector2.ONE*size/124)
	var zero := Vector2.ZERO
	var c := BRASS if id<6 else LACQUER
	ring(g,zero,53,Color(c,.58),.87)
	ring(g,zero,49,Color(c,.38),.7)
	for j in 36:
		var d := Vector2.RIGHT.rotated(j*PI/18)
		rod(g,d*49,d*(57 if j%3==0 else 52),Color(c,.83),1.)
	match id:
		0: # Optical train
			for i in 4:
				ring(g,zero,35-i*3,c if i%2 else PAPER)
			for i in 7:
				var v := Vector2.UP.rotated(i*TAU/7)
				rod(g,v*25,v.rotated(1.11)*11,PAPER)
			ring(g,zero,10,c,2.)
			for s in [-1,1]:
				rod(g,Vector2(0,5*s),Vector2(0,58*s),PAPER,1.8)
				rod(g,Vector2(5*s,0),Vector2(18*s,0),c)
			g.draw_circle(zero,3.,PAPER)
		1: # Incense
			for i in 3:
				ring(g,Vector2(0,7),29-i*3,c if i else PAPER)
			shape(g,[Vector2(-12,-17),Vector2(-10,-29),Vector2(10,-29),Vector2(12,-17)])
			ring(g,Vector2(0,-35),6,BRASS)
			for j in 7:
				var x := (j-3)*5.
				var r := sqrt(24*24-x*x)
				rod(g,Vector2(x,7-r),Vector2(x,7+r),BRASS)
			shape(g,[Vector2(-32,2),Vector2(32,2),Vector2(32,12),Vector2(-32,12)])
			shape(g,[Vector2(0,-1),Vector2(7,7),Vector2(0,15),Vector2(-7,7)],PAPER,LACQUER)
		2: # Shards
			for i in range(-2,3):
				var v := Vector2.UP.rotated(.346*i)
				var w := v.orthogonal()
				var root := Vector2(0,31)
				shape(g,[root+v*8,root+v*38-w*5,root+v*(75-abs(i)*7),root+v*38+w*5])
				rod(g,root+v*14,root+v*57,BRASS)
			ring(g,Vector2(0,32),6,BRASS,2.)
		3: # Capstan
			for j in 12:
				var d := Vector2.RIGHT.rotated(j*PI/6)
				rod(g,d*28,d*40,BRASS,6.)
			for r in [32,26,13,9]:
				ring(g,zero,r,PAPER)
			for j in 6:
				var d := Vector2.RIGHT.rotated(j*PI/3)
				rod(g,d*14,d*25,c,4.)
		4: # Turbine
			for j in 10:
				var d := Vector2.RIGHT.rotated(j*PI/5)
				shape(g,[d*12,d.rotated(.4)*37,d.rotated(.79)*37,d.rotated(.34)*13],CYAN)
			ring(g,zero,39,BRASS)
			ring(g,zero,9,PAPER,2.)
			ring(g,zero,5,CYAN)
		5: # Breathing mask
			g.draw_arc(zero,31,PI,TAU,40,PAPER,2.,true)
			for s in [-1,1]:
				shape(g,[Vector2(0,-29),Vector2(24*s,-16),Vector2(29*s,11),Vector2(9*s,34),Vector2(0,34)])
				shape(g,[Vector2(3*s,-7),Vector2(24*s,-13),Vector2(21*s,0),Vector2(5*s,5)],CYAN,Color("264743"))
				ring(g,Vector2(21*s,18),9,BRASS)
				ring(g,Vector2(21*s,18),5,BRASS)
				for j in 3:
					rod(g,Vector2(s*(2+j*3),14),Vector2(s*(2+j*3),27),BRASS)
		6: # Synapse
			for j in 10:
				var d := Vector2.RIGHT.rotated(j*PI/5)
				var joint := d.rotated(.22)*24
				rod(g,d*9,joint,BRASS)
				rod(g,joint,d*38,PAPER)
				ring(g,d*41,3,c)
				ring(g,joint,3,PAPER)
			ring(g,zero,14,c,2.)
			ring(g,zero,10,PAPER)
			g.draw_circle(zero,4.,LACQUER)
		7: # Ventricle
			for s in [-1,1]:
				for i in 4:
					var a := Vector2(s*(7+i*6),-14)
					rod(g,a,a+Vector2(-s*4,-14),PAPER,2.)
					rod(g,a+Vector2(-s*4,-14),a+Vector2(-s*1,-23),c,2.)
				shape(g,[Vector2(0,-11),Vector2(s*15,-21),Vector2(s*28,-14),Vector2(s*32,0),Vector2(s*24,17),Vector2(0,39)],PAPER,Color("481f1b"))
				for i in 4:
					var a := Vector2(s*(23-i*4),i*8-6)
					rod(g,a,Vector2(0,i*8+9),BRASS)
		8: # Vertebrae
			for s in [-1,1]:
				for i in 6:
					var a := Vector2(0,i*10-18)
					var b := a+Vector2(s*(24-i*2),-10)
					shape(g,[a,b,b+Vector2(s*9,-14),b+Vector2(s*4,3),a+Vector2.DOWN*6],PAPER)
			rod(g,Vector2.UP*40,Vector2.DOWN*41,LACQUER,3.)
			for i in 8:
				g.draw_circle(Vector2(0,i*9-29),2.4,BRASS)
	g.draw_set_transform(Vector2.ZERO)
