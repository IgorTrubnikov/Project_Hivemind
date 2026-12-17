extends RefCounted
# IDs below FIRST are the original ten Hive mutations.
const FIRST := 10
const TECH := [
	["Лазер «Срез»","Пробивает строй насквозь","Автонаведение  ·  1,6 с"],
	["Бомба «Ладан»","Взрыв под группой врагов","Автонаведение  ·  3,2 с"],
	["Вольфрам","Урон попадания +40%","Все типы игл"],
	["Сервопривод","Урон возврата +35%","Все типы игл"],
	["Турбина","Темп стрельбы +20%","Магазин +3 иглы"],
	["Скафандр","Здоровье +1 и лечение на 3","Рывок готов на 10% быстрее"]
]
var rank := [0,0,0,0,0,0]
var bond := 0
var revived := false
var amber := 0
var bonus := 0
var banked := false
var loot: Array[Dictionary] = []
var bombs: Array[Dictionary] = []
var beams: Array[Dictionary] = []
var laser_cd := 0.0
var bomb_cd := 0.0
var blast := 0.0
var center := Vector2.ZERO

func hand(g,exclude := []) -> Array:
	var human := []
	var hive := []
	for i in TECH.size():
		if not exclude.has(i+FIRST):
			human.append(i+FIRST)
	for i in FIRST:
		if (i==5 and g.erase) or (i==8 and g.threshold==2) or (i==9 and g.discharge) or exclude.has(i):
			continue
		hive.append(i)
	hive.shuffle()
	if g.level==2 and exclude.is_empty():
		return [FIRST,FIRST+1,hive[0]]
	human.shuffle()
	return [human[0],hive[0],human[1] if randi()%2 else hive[1]]

func upgrade(g,id: int):
	rank[id] += 1
	match id:
		2: g.damage *= 1.4
		3: g.recall_power *= 1.35
		4:
			g.interval /= 1.2
			g.capacity += 3
		5:
			g.max_hp += 1
			g.hp = mini(g.max_hp,g.hp+3)
			g.dash_delay *= .9
	g.audio.play("harvest",-12)

func path() -> String:
	return "Человек" if bond==0 else ("Улей" if bond==100 else "Носитель")

func link_hive(g):
	bond = mini(bond+20,100)
	if g.campaign.owns(g.Campaign.BLOOD):
		g.energy = minf(100,g.energy+25)
	g.mark(g.pos,"СЛИЯНИЕ" if bond==100 else "СВЯЗЬ   %d%%"%bond,g.RED)

func rescue(g):
	if bond==100 and not revived and g.hp<=0:
		revived = true
		g.hp = ceili(g.max_hp*.5)
		g.bullets.clear()
		g.invuln = 2.4
		g.audio.play("roar")
		g.mark(g.pos,"ВОЗРОЖДЕНИЕ",g.RED)

func drop(g,e):
	var boss: bool = e.kind in [g.Kind.NURSE,g.Kind.VOICE]
	if boss or e.elite or g.kills%6==0:
		loot.append({"p":e.pos,"amount":6 if boss else (3 if e.elite else 1),"pull":boss})

func collect(g,dt: float,all := false):
	var reach := 216 if g.campaign.owns(g.Campaign.MAGNET) else 108
	var found := 0
	for item in loot.duplicate():
		if item.pull or g.pos.distance_to(item.p)<reach:
			item.pull = true
			item.p = item.p.move_toward(g.pos,650*dt)
		if all or item.p.distance_to(g.pos)<18:
			found += item.amount
			loot.erase(item)
	if found:
		amber += found
		g.audio.play("harvest",-16)
		g.mark(g.pos,"+%d  ЯНТАРЬ"%found,g.GOLD)

func fire_beam(g,target: Vector2):
	var dir: Vector2 = g.pos.direction_to(target)
	if dir==Vector2.ZERO:
		dir = g.aim
	var end: Vector2 = g.pos+dir*1500
	for axis in 2:
		if absf(dir[axis])>.001:
			var edge: float = g.FIELD.end[axis] if dir[axis]>0 else g.FIELD.position[axis]
			end = g.pos+dir*minf(end.distance_to(g.pos),(edge-g.pos[axis])/dir[axis])
	beams.append({"a":g.pos,"b":end,"life":.23})
	for e in g.enemies.duplicate():
		if Geometry2D.get_closest_point_to_segment(e.pos,g.pos,end).distance_to(e.pos)<e.radius+7:
			g.hit(e,24+16*rank[0])
	if g.campaign.owns(g.Campaign.OPTICS):
		for b in g.bullets.duplicate():
			if Geometry2D.get_closest_point_to_segment(b.p,g.pos,end).distance_to(b.p)<22:
				g.bullets.erase(b)
	g.audio.play("laser",-10)

func plant(p: Vector2):
	bombs.append({"p":p,"fuse":.62,"radius":minf(178,106+rank[1]*12)})

func update(g,dt: float):
	collect(g,dt)
	blast = maxf(0,blast-dt)
	for line in beams.duplicate():
		line.life -= dt
		if line.life<=0:
			beams.erase(line)
	for b in bombs.duplicate():
		b.fuse -= dt
		if b.fuse<=0 and not b.has("detonated"):
			b.detonated = true
			center = b.p
			blast = .28
			g.shake = maxf(g.shake,5)
			g.burst(center,g.AMBER,36)
			g.audio.play("burst",-7)
			for e in g.enemies.duplicate():
				if center.distance_to(e.pos)<b.radius+e.radius:
					g.hit(e,42+26*rank[1])
		if b.fuse<-.32:
			bombs.erase(b)
	var step := dt*(2 if g.frenzy>0 and bond==0 else 1)
	laser_cd -= step
	bomb_cd -= step
	if g.enemies.is_empty():
		return
	if rank[0] and laser_cd<=0:
		var target = g.enemies[0]
		for e in g.enemies:
			if e.pos.distance_squared_to(g.pos)<target.pos.distance_squared_to(g.pos):
				target = e
		fire_beam(g,target.pos)
		laser_cd = 1.6
	if rank[1] and bomb_cd<=0 and not g.enemies.is_empty():
		var best := 0
		var point := Vector2.ZERO
		for e in g.enemies:
			var score := 0
			for other in g.enemies:
				if e.pos.distance_squared_to(other.pos)<12100:
					score += 1
			if score>best:
				point = e.pos
				best = score
		plant(point)
		bomb_cd = 3.2

func draw(g):
	for item in loot:
		var p: Vector2 = g.project(item.p)
		g.glow(p,19,Color(g.AMBER,.6))
		g.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*7,p+Vector2.RIGHT*4,p+Vector2.DOWN*7,p+Vector2.LEFT*4]),g.GOLD)
		g.draw_circle(p,2,g.BONE)
	for line in beams:
		var a: Vector2 = g.project(line.a)
		var b: Vector2 = g.project(line.b)
		var t: float = line.life/.23
		for i in [24,11,5]:
			g.draw_line(a,b,Color(g.AMBER,t*4/i),i*t,true)
		g.draw_line(a,b,Color(Color.WHITE,t),2,true)
		g.glow(b,64,Color(g.AMBER,t))
	for b in bombs:
		var p: Vector2 = g.project(b.p)
		if b.fuse>0:
			g.circle_on_plane(b.p,b.radius,Color(g.AMBER,.46),1)
			g.circle_on_plane(b.p,b.radius*b.fuse/.62,g.GOLD,2)
			g.draw_circle(p,10,Color("201b1a"))
			g.glow(p,22,Color(g.AMBER,.88))
			g.draw_circle(p,4,g.BONE)
		else:
			var t: float = 1+b.fuse/.32
			g.circle_on_plane(b.p,b.radius*(1-t*t),Color(g.AMBER,t),t*9)
			g.glow(p,b.radius,Color(g.AMBER,t*.86))
