extends Node2D

const FIELD := Rect2(68,70,1144,580)
const CENTER := Vector2(640,360)
const BOSS_AT := 60.0
const MINT := Color("72ffda")
const RED := Color("ff3752")
const BONE := Color("f0e5d1")
const DIM := Color("ada89e")
const MUTATIONS := [
	["Рваная нить","Урон возврата +60%"],
	["Маточная железа","Запас роя +6 игл"],
	["Двойной нерв","Темп стрельбы +35%"],
	["Сердце улья","Здоровье +2 и лечение"],
	["Расщепление","За залп +1 игла веером"],
	["Проводимость","Возврат стирает пули"],
	["Мягкий панцирь","Рывок готов на 30% быстрее"],
	["Костяное жало","Урон попадания +70%"],
	["Парный нерв","Резонанс от двух целей"],
	["Разряд","Резонанс бьёт врагов на 32"]
]
enum Mode { TITLE, LIVE, PICK, PAUSE, DEAD, WON }
enum Kind { CRAWLER, EYE, NURSE, REAPER }
enum State { FLY, PIN, RETURN }

class Enemy:
	var pos: Vector2
	var kind: int
	var hp: float
	var radius: float
	var cooldown := 1.2
	var flash := 0.0
	var phase := 1
	var volley := 0
	var face := Vector2.DOWN
	var target: Vector2
	var charge := 0.0

	var stagger := 0.0
	var rush_dir := Vector2.ZERO
	var knock := Vector2.ZERO

class Recall:
	var targets := {}

class Needle:
	var wave: Recall
	var pos: Vector2
	var dir: Vector2
	var state := State.FLY
	var host: Enemy
	var offset: Vector2
	var age := 0.0
	var hits := {}

var mode := Mode.TITLE
var audio := preload("res://sound.gd").new()
var pos := CENTER
var aim := Vector2.RIGHT
var dash_dir := Vector2.ZERO
var dash_left := 0.0
var dash_cd := 0.0
var invuln := 0.0
var hp := 8
var max_hp := 8
var capacity := 16
var spread := 1
var interval := .105
var dash_delay := 1.6
var damage := 8.0
var recall_power := 21.0
var erase := false
var firing_cd := 0.0
var elapsed := 0.0
var clock := 0.0
var kills := 0
var level := 1
var xp := 0
var goal := 6
var spawn_cd := 0.0
var next_beat := 0.0
const AMBER := Color("ffad43")
const REAPER_TEXTURE := preload("res://assets/reaper.png")
const WINDUP := .84
const RUSH := .4
const PULSE_RADIUS := 155.0
var next_reaper := 15.0
var best_chain := 0
var interrupts := 0
var pulses := 0
var threshold := 3
var discharge := false
var kick := 0.0
var hit_stop := 0.0
var marks: Array[Dictionary] = []
var trails: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var shake_enabled := true
var shake := 0.0
var needles: Array[Needle] = []
var enemies: Array[Enemy] = []
var bullets: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var nurse: Enemy
var choices := []
var auto_fire := false
var recalled := false

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(audio)
	init_art()

func start():
	pos = CENTER
	enemies.clear()
	needles.clear()
	bullets.clear()
	particles.clear()
	marks.clear()
	trails.clear()
	rings.clear()
	next_reaper = 15
	best_chain = 0
	interrupts = 0
	pulses = 0
	threshold = 3
	discharge = false
	kick = 0
	hit_stop = 0
	nurse = null
	dash_left = 0
	dash_cd = 0
	invuln = 1
	hp = 8
	max_hp = 8
	spread = 1
	capacity = 16
	interval = .105
	dash_delay = 1.6
	damage = 8
	recall_power = 21
	erase = false
	firing_cd = 0
	elapsed = 0
	kills = 0
	level = 1
	xp = 0
	goal = 6
	spawn_cd = 1
	next_beat = 0
	shake = 0
	recalled = false
	mode = Mode.LIVE
	for i in 4:
		spawn(Kind.CRAWLER)
	audio.play("grow")

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.LIVE:
		mode = Mode.PAUSE

func _unhandled_input(event):
	var key := 0
	var click := false
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode
	if event is InputEventMouseButton and event.pressed:
		click = event.button_index == MOUSE_BUTTON_LEFT
		if event.button_index == MOUSE_BUTTON_RIGHT and mode == Mode.LIVE:
			recall()
	if key == KEY_V:
		shake_enabled = not shake_enabled
	if key == KEY_M:
		audio.muted = not audio.muted
	if key == KEY_F:
		auto_fire = not auto_fire
	match mode:
		Mode.TITLE, Mode.DEAD, Mode.WON:
			if key in [KEY_ENTER, KEY_R] or (click and button_rect().has_point(get_local_mouse_position())):
				start()
		Mode.PAUSE:
			if key in [KEY_ESCAPE, KEY_ENTER] or (click and button_rect().has_point(get_local_mouse_position())):
				mode = Mode.LIVE
		Mode.LIVE:
			if key == KEY_ESCAPE:
				mode = Mode.PAUSE
			if key == KEY_SPACE:
				dash(movement())
		Mode.PICK:
			for i in 3:
				if key == KEY_1+i or (click and card_rect(i).has_point(get_local_mouse_position())):
					pick(choices[i])
					break

func movement() -> Vector2:
	return Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).normalized()

func dash(dir: Vector2):
	if dash_cd > 0:
		return
	dash_dir = dir if dir != Vector2.ZERO else aim
	dash_cd = dash_delay
	dash_left = .145
	invuln = maxf(invuln,.27)
	audio.play("dash")

func _process(dt):
	clock += dt
	if mode == Mode.LIVE:
		var remaining := minf(dt,.1)
		if hit_stop > 0:
			remaining = maxf(0,remaining-hit_stop)
			hit_stop = maxf(0,hit_stop-dt)
		while remaining > 0 and mode == Mode.LIVE and hit_stop <= 0:
			var step := minf(remaining,1.0/90)
			tick(step, movement(), get_local_mouse_position(), auto_fire or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
			remaining -= step
	queue_redraw()

func tick(dt: float, dir: Vector2, mouse: Vector2, fire: bool):
	elapsed += dt
	kick = maxf(0,kick-dt*13)
	for effects in [marks,trails,rings]:
		for i in range(effects.size()-1,-1,-1):
			effects[i].life -= dt
			if effects[i].life <= 0:
				effects.remove_at(i)
	dash_cd = maxf(0,dash_cd-dt)
	dash_left -= dt
	invuln -= dt
	firing_cd -= dt
	shake = maxf(0,shake-dt*36)
	if mouse.distance_to(pos) > 1:
		aim = pos.direction_to(mouse)
	pos += (dash_dir*1180 if dash_left>0 else dir*245)*dt
	pos = pos.clamp(FIELD.position,FIELD.end)
	if dash_left > 0:
		burst(pos, MINT, 2)
	if fire and firing_cd <= 0 and needles.size() < capacity:
		shoot()
	if elapsed >= next_beat:
		next_beat = elapsed + (.68 if nurse else 1.2)
		audio.play("heart",-14)
	spawn_cd -= dt
	if elapsed >= next_reaper and elapsed < BOSS_AT-4 and enemies.size() < 55:
		spawn(Kind.REAPER)
		next_reaper += 10
	if elapsed >= BOSS_AT and not nurse:
		spawn(Kind.NURSE)
		bullets.clear()
		audio.play("roar",-3)
	if spawn_cd <= 0 and enemies.size() < 55:
		spawn_cd = 2.8 if nurse else maxf(.37,1.15-elapsed*.014)
		spawn(Kind.EYE if elapsed>8 and randf()<.23 and not nurse else Kind.CRAWLER)
	move_enemies(dt)
	move_needles(dt)
	for b in bullets.duplicate():
		b.p += b.v*dt
		if not FIELD.grow(30).has_point(b.p):
			bullets.erase(b)
		elif pos.distance_to(b.p)<13:
			hurt()
			bullets.erase(b)
	for p in particles.duplicate():
		p.p += p.v*dt
		p.life -= dt
		if p.life <= 0:
			particles.erase(p)
	if hp <= 0:
		mode = Mode.DEAD
	elif nurse and nurse.hp <= 0:
		mode = Mode.WON
		audio.play("grow")
	elif xp >= goal:
		xp -= goal
		level += 1
		goal += 4
		choices = range(MUTATIONS.size())
		if erase:
			choices.erase(5)
		if threshold == 2:
			choices.erase(8)
		if discharge:
			choices.erase(9)
		choices.shuffle()
		mode = Mode.PICK
		audio.play("grow")

func pick(id: int):
	match id:
		0: recall_power *= 1.6
		1: capacity += 6
		2: interval /= 1.35
		3:
			max_hp += 2
			hp = max_hp
		4: spread += 1
		5: erase = true
		6: dash_delay *= .7
		7: damage *= 1.7
		8: threshold = 2
		9: discharge = true
	mode = Mode.LIVE
	invuln = maxf(invuln,.6)

func shoot():
	firing_cd = interval
	kick = 1.0
	var count := mini(capacity-needles.size(),spread)
	for i in count:
		var n := Needle.new()
		n.pos = pos
		n.dir = aim.rotated((i-(count-1)*.5)*.11+randf_range(-.025,.025))
		needles.append(n)
	audio.play("shoot",-16)

func recall():
	var count := 0
	var wave := Recall.new()
	for n in needles:
		if n.state != State.RETURN:
			n.wave = wave
			trails.append({"a":n.pos,"b":pos,"life":.21})
			n.state = State.RETURN
			n.host = null
			count += 1
	if count:
		recalled = true
		shake = minf(count*.2,4)
		audio.play("recall",-4)

func move_needles(dt: float):
	for n in needles.duplicate():
		n.age += dt
		match n.state:
			State.FLY:
				n.pos += n.dir*850*dt
				for e in enemies.duplicate():
					if n.pos.distance_to(e.pos) <= e.radius+3:
						n.state = State.PIN
						n.host = e
						n.offset = n.pos-e.pos
						e.knock = n.dir*95 if e.kind in [Kind.CRAWLER,Kind.EYE] else Vector2.ZERO
						hit(e,damage)
						break
				if not FIELD.grow(12).has_point(n.pos):
					n.state = State.PIN
			State.PIN:
				if n.host and n.host.hp>0:
					n.pos = n.host.pos+n.offset
				if n.age > 5:
					needles.erase(n)
			State.RETURN:
				n.dir = n.pos.direction_to(pos)
				n.pos = n.pos.move_toward(pos,1350*dt)
				for e in enemies.duplicate():
					if e.hp > 0 and not n.hits.has(e) and n.pos.distance_to(e.pos)<e.radius+9:
						n.hits[e] = true
						var rear: bool = e.kind == Kind.NURSE and (n.pos-e.pos).dot(e.face) < -15
						return_hit(n,e,rear)
				if erase:
					for b in bullets.duplicate():
						if n.pos.distance_to(b.p)<22:
							bullets.erase(b)
				if n.pos == pos:
					needles.erase(n)

func mark(point: Vector2, caption: String, tint: Color):
	marks.append({"p":point,"caption":caption,"tint":tint,"life":.75})

func return_hit(n: Needle, e: Enemy, rear: bool):
	if e.kind == Kind.REAPER and e.charge > 0:
		e.charge = 0
		e.stagger = 1.35
		e.cooldown = 2.6
		interrupts += 1
		mark(e.pos,"СРЫВ",AMBER)
		audio.play("break",-7)
		hit_stop = .05
	if not n.wave.targets.has(e):
		n.wave.targets[e] = true
		var count := n.wave.targets.size()
		best_chain = maxi(best_chain,count)
		if rear:
			mark(e.pos,"×2,5",MINT)
			hit_stop = .04
		if count == threshold:
			pulses += 1
			rings.append({"p":pos,"life":.32})
			mark(pos,"РЕЗОНАНС",MINT)
			for b in bullets.duplicate():
				if pos.distance_to(b.p) <= PULSE_RADIUS:
					bullets.erase(b)
			if discharge:
				for other in enemies.duplicate():
					if other.pos.distance_to(pos) <= PULSE_RADIUS+other.radius:
						hit(other,32)
			shake = 5
			hit_stop = .055
			audio.play("pulse",-5)
		if count > threshold:
			mark(e.pos,"×%d" % count,MINT)
	if e.kind in [Kind.CRAWLER,Kind.EYE]:
		e.knock = n.dir*160
	if e.hp > 0:
		hit(e,recall_power * (2.5 if rear else 1.0))

func hit(e: Enemy, amount: float):
	e.hp -= amount
	e.flash = .08
	burst(e.pos, MINT, 3)
	if e.hp <= 0:
		enemies.erase(e)
		kills += 1
		xp += [1,2,1,3][e.kind]
		burst(e.pos,RED,16)
		audio.play("impact",-12)

func hurt():
	if invuln > 0:
		return
	hp -= 1
	invuln = .95
	shake = 8
	burst(pos,RED,18)
	audio.play("hurt",-4)

func burst(point: Vector2, color: Color, count: int):
	for i in count:
		particles.append({"p":point,"v":Vector2.RIGHT.rotated(randf()*TAU)*randf_range(35,240),
			"color":color,"life":randf_range(.12,.38)})

const BOSS_HP := 3400.0

func spawn(kind: int):
	var e := Enemy.new()
	e.kind = kind
	e.radius = [17,21,61,26][kind]
	e.hp = [23,36,BOSS_HP,72][kind]
	var side := Vector2.RIGHT.rotated(randf()*TAU)
	e.pos = CENTER+side*minf(570/maxf(.001,absf(side.x)),282/maxf(.001,absf(side.y)))
	if e.pos.distance_to(pos)<280:
		e.pos = CENTER*2-e.pos
	if kind == Kind.NURSE:
		nurse = e
		e.pos = Vector2(970 if pos.x<640 else 310,270)
		e.cooldown = 1.6
	enemies.append(e)
	burst(e.pos,RED,9)

func move_enemies(dt: float):
	for e in enemies:
		e.flash -= dt
		e.cooldown -= dt
		var dist := e.pos.distance_to(pos)
		e.face = e.pos.direction_to(pos)
		e.pos += e.knock*dt
		e.knock = e.knock.move_toward(Vector2.ZERO,dt*1050)
		match e.kind:
			Kind.CRAWLER:
				e.pos += e.face*(67+minf(elapsed,60)*.7)*dt
			Kind.EYE:
				e.pos += (e.face*clampf(dist-290,-65,80)+e.face.orthogonal()*48)*dt
				if e.cooldown <= 0:
					e.cooldown = 2.6
					for j in range(-1,2):
						pellet(e,e.face.rotated(j*.21),168)
			Kind.REAPER:
				reaper_ai(e,dist,dt)
			Kind.NURSE:
				boss_ai(e,dist,dt)
		if e.kind != Kind.NURSE and e.charge <= 0 and e.stagger <= 0:
			for other in enemies:
				if other != e:
					var overlap := other.radius+e.radius-e.pos.distance_to(other.pos)
					if overlap > 0:
						e.pos += other.pos.direction_to(e.pos)*overlap*dt*6
		var margin := 36 if e.kind == Kind.NURSE else 0
		e.pos = e.pos.clamp(FIELD.position+Vector2.ONE*margin,FIELD.end-Vector2.ONE*margin)
		if e.pos.distance_to(pos)<e.radius+9:
			hurt()

func reaper_ai(e: Enemy, dist: float, dt: float):
	if e.stagger > 0:
		e.stagger -= dt
	elif e.charge > 0:
		e.charge = maxf(0,e.charge-dt)
		e.face = e.rush_dir
		if e.charge < RUSH:
			e.pos = e.pos.move_toward(e.target,1350*dt)
			if e.pos == e.target or e.charge <= 0:
				e.charge = 0
				e.stagger = .55
				e.cooldown = 1.75
	elif dist <= 420 and e.cooldown <= 0 and dist > 1:
		e.rush_dir = e.face
		e.target = (pos+e.face*100).clamp(FIELD.position,FIELD.end)
		e.charge = WINDUP+RUSH
		audio.play("warn",-9)
	else:
		e.pos += e.face*118*dt

func boss_ai(e: Enemy, dist: float, dt: float):
	if e.phase == 1 and e.hp < BOSS_HP/2:
		e.phase = 2
		e.cooldown = .8
		e.volley = 0
		bullets.clear()
		audio.play("roar",-4)
	if e.charge > 0:
		e.charge -= dt
		if e.charge <= .36:
			e.pos = e.pos.move_toward(e.target,dt*1180)
	else:
		e.pos += (e.face*clampf(dist-310,-42,65)+e.face.orthogonal()*55)*dt
	if e.cooldown > 0:
		return
	e.volley += 1
	if e.phase == 2 and e.volley%6 == 1:
		e.target = pos
		e.charge = 1.12
		e.cooldown = 1.4
	elif e.volley%3 == 0:
		for i in range(-4,5):
			pellet(e,e.face.rotated(i*.15),224)
		e.cooldown = 1.25
	else:
		var count := 18 if e.phase == 1 else 24
		for i in count:
			pellet(e,Vector2.RIGHT.rotated(TAU*i/count+e.volley*.19),135 if e.phase==1 else 158)
		e.cooldown = .84 if e.phase==1 else .52
	audio.play("impact",-6)

func pellet(e: Enemy, dir: Vector2, speed: float):
	bullets.append({"p":e.pos+dir*e.radius,"v":dir*speed})

const FLOOR := preload("res://assets/block.png")
const ATLAS := preload("res://assets/actors.png")
const REGIONS := [
	Rect2(18,25,530,540), Rect2(564,0,688,626),
	Rect2(95,772,365,360), Rect2(682,628,430,624)
]
var halo := GradientTexture2D.new()
var font := ThemeDB.fallback_font

func init_art():
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0,.28,1])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.45),Color(1,1,1,0)])
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5,.5)
	halo.fill_to = Vector2(1,.5)

func glow(point: Vector2, size: float, tint: Color):
	draw_texture_rect(halo,Rect2(point-Vector2.ONE*size,Vector2.ONE*size*2),false,tint)

func actor(id: int, point: Vector2, size: float, facing: Vector2, flash := false):
	var is_reaper := id == 4
	var rect: Rect2 = Rect2(Vector2.ZERO,REAPER_TEXTURE.get_size()) if is_reaper else REGIONS[id]
	var scale_factor := size/rect.size.y
	glow(point+Vector2(2,8),size*.63,Color(0,0,0,.95))
	draw_set_transform(point,facing.angle()-PI/2)
	var extent := rect.size*scale_factor
	var tint := Color(2.6,2.6,2.6) if flash else Color.WHITE
	draw_texture_rect_region(REAPER_TEXTURE if is_reaper else ATLAS,Rect2(-extent*.5,extent),rect,tint)
	draw_set_transform(Vector2.ZERO)

func label_at(s: String, x: float, y: float, size: int, color := BONE, center := false):
	var point := Vector2(x,y)
	if center:
		point.x -= font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	draw_string(font,point+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color.BLACK)
	draw_string(font,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw_reaper(e: Enemy):
	if e.stagger > 0:
		draw_arc(e.pos,39,0,TAU*minf(e.stagger/1.35,1),36,MINT,2,true)
	elif e.charge > RUSH:
		var progress := 1-(e.charge-RUSH)/WINDUP
		var side := e.rush_dir.orthogonal()*30
		draw_line(e.pos,e.target,Color(AMBER,.14),60)
		for sign_value in [-1,1]:
			var delta: Vector2 = side*sign_value
			draw_dashed_line(e.pos+delta,e.target+delta,Color(AMBER,.7),1.5,10)
		draw_line(e.pos,e.pos.lerp(e.target,progress),AMBER,3,true)
		draw_arc(e.target,29,0,TAU,32,AMBER,2,true)
	elif e.charge > 0:
		draw_line(e.pos,e.pos-e.rush_dir*90,Color(AMBER,.4),23,true)

func _draw():
	draw_texture_rect(FLOOR,Rect2(0,0,1280,720),false,Color(.73,.79,.81))
	if mode == Mode.TITLE:
		title()
		return
	var offset := Vector2(sin(clock*133),cos(clock*181))*shake if shake_enabled else Vector2.ZERO
	draw_set_transform(offset)
	for t in trails:
		draw_line(t.a,t.b,Color(MINT,t.life*1.6),1.5,true)
	for ring in rings:
		var strength: float = ring.life/.32
		draw_arc(ring.p,PULSE_RADIUS*(1-.85*strength*strength),0,TAU,64,Color(MINT,strength),strength*5,true)
	for e in enemies:
		if e.kind == Kind.REAPER:
			draw_reaper(e)
	if nurse and nurse.charge > .36:
		draw_line(nurse.pos,nurse.target,Color(1,.1,.18,.27),104)
		draw_dashed_line(nurse.pos,nurse.target,RED,2,10)
		draw_arc(nurse.target,55,0,TAU,48,RED,2,true)
	for e in enemies:
		var idx: int = [2,3,1,4][e.kind]
		var size: float = [48,72,208,86][e.kind]
		actor(idx,e.pos+offset,size,e.face,e.flash>0)
		if e.kind == Kind.REAPER:
			draw_rect(Rect2(e.pos+Vector2(-21,-46),Vector2(42,4)),Color.BLACK)
			draw_rect(Rect2(e.pos+Vector2(-21,-46),Vector2(42*e.hp/72,4)),AMBER)
		if e.kind == Kind.NURSE:
			glow(e.pos,54,Color(1,.04,.12,.38+sin(clock*6)*.15))
	for n in needles:
		if n.state == State.RETURN:
			draw_line(n.pos,pos,Color(.4,1,.9,.36),1.2,true)
		glow(n.pos,15,MINT*.68)
		draw_line(n.pos-n.dir*(48 if n.state==State.RETURN else 13),n.pos,MINT,2,true)
		draw_circle(n.pos,2,Color.WHITE)
	for p in particles:
		draw_line(p.p,p.p-p.v*.035,Color(p.color,p.life*2.6),2,true)
	glow(pos,50,Color(.1,1,.74,.25))
	if kick > 0:
		glow(pos+aim*29,26,Color(MINT,kick*.85))
	actor(0,pos+offset-aim*kick*4,70,aim,invuln>0 and fmod(clock,.16)<.055)
	draw_arc(pos,24,0,TAU,48,Color(.3,1,.85,.45),1,true)
	draw_circle(pos,3,MINT)
	for b in bullets:
		glow(b.p,18,Color(1,.03,.1,.76))
		draw_circle(b.p,5.5,RED)
		draw_circle(b.p,2.8,Color("ffe4d9"))
	draw_set_transform(Vector2.ZERO)
	for m in marks:
		label_at(m.caption,clampf(m.p.x,80,1200),maxf(84,m.p.y-42-(.75-m.life)*42),17,Color(m.tint,minf(1,m.life*3)),true)
	hud()
	if mode == Mode.LIVE:
		var mouse := get_local_mouse_position()
		draw_arc(mouse,10,0,TAU,32,MINT,1.5,true)
		draw_circle(mouse,2,MINT)
	else:
		overlay()

func hud():
	draw_rect(Rect2(0,0,1280,60),Color("090a0be8"))
	label_at("ОСОБЬ  01",25,25,13)
	label_at("РОЙ   %02d" % (capacity-needles.size()),25,47,13,MINT)
	for i in max_hp:
		draw_rect(Rect2(117+i*186.0/max_hp,14,184.0/max_hp-2,12),RED if i<hp else Color("45242b"))
	for i in capacity:
		draw_rect(Rect2(117+i*186.0/capacity,36,184.0/capacity-2,8),MINT if i<capacity-needles.size() else Color("20332f"))
	if nurse:
		label_at("К О Р М И Л И Ц А    /    %02d" % nurse.phase,640,26,16,BONE,true)
		draw_rect(Rect2(432,37,416,6),Color("482228"))
		draw_rect(Rect2(432,37,416*maxf(0,nurse.hp/BOSS_HP),6),RED)
	else:
		label_at("К А Р А Н Т И Н    /    0 1",640,35,16,BONE,true)
	label_at("МУТАЦИЯ   %02d" % level,960,25,13)
	draw_rect(Rect2(960,37,122,5),Color("343433"))
	draw_rect(Rect2(960,37,122*minf(1,float(xp)/goal),5),MINT)
	label_at("%02d:%02d"%[int(elapsed/60),int(elapsed)%60],1140,40,28)
	draw_rect(Rect2(0,664,1280,56),Color("080a0be8"))
	label_at("ПРОБЕЛ   /   РЫВОК",26,688,14,MINT if dash_cd<=0 else DIM)
	draw_rect(Rect2(26,699,150*(1-dash_cd/dash_delay),3),MINT)
	label_at("РЕЗОНАНС   ×%d" % threshold,204,699,13,MINT if discharge else DIM)
	var hint := "ЛКМ   Стрельба       ПКМ   Вернуть рой       ESC   Пауза"
	if not recalled and needles.size()>4:
		hint = "ПКМ    /    ПОЗОВИ ИХ ОБРАТНО"
	elif elapsed > 14 and elapsed < 20:
		hint = "ЖНЕЦ    /    Сорви бросок возвратом роя"
	elif elapsed > 24 and elapsed < 31:
		hint = "РЕЗОНАНС    /    Задень %d цели одним возвратом" % threshold
	elif nurse and elapsed < BOSS_AT+6:
		hint = "Возврат со спины наносит ×2,5 урона"
	elif not nurse and elapsed > BOSS_AT-5:
		hint = "ВНИМАНИЕ    /    КОРМИЛИЦА"
	label_at(hint,640,699,17,MINT if needles.size()==capacity else BONE,true)
	label_at("F   АВТО   "+("ВКЛ" if auto_fire else "ВЫКЛ"),1012,698,13,MINT if auto_fire else DIM)
	label_at("M   ЗВУК   "+("ВЫКЛ" if audio.muted else "ВКЛ"),1140,698,13,DIM)

func button_rect() -> Rect2:
	return Rect2(108,480,320,60) if mode==Mode.TITLE else Rect2(480,434,320,60)

func card_rect(i: int) -> Rect2:
	return Rect2(126+i*348,252,332,210)

func button(caption: String):
	var rect := button_rect()
	var hover := rect.has_point(get_local_mouse_position())
	draw_rect(rect,MINT if hover else Color("102720"))
	draw_rect(rect,MINT,false,1)
	label_at(caption,rect.get_center().x,rect.position.y+36,17,Color.BLACK if hover else MINT,true)

func title():
	draw_rect(Rect2(0,0,1280,720),Color("04080ae6"))
	glow(Vector2(930,355),430,Color(.55,.03,.06,.54))
	actor(1,Vector2(950,360),590,Vector2.DOWN)
	glow(Vector2(960,270),120,Color(1,.06,.08,.34+.14*sin(clock*4)))
	for i in 60:
		var point := Vector2(fmod(i*317.0+clock*8,1280),720-fmod(i*151.0+clock*(8+i%9),720))
		glow(point,5,Color(1,.12,.12,.55))
	label_at("К А Р А Н Т И Н    /    0 1",110,161,16,MINT)
	label_at("P R O J E C T  _",106,226,32,BONE)
	label_at("HIVEMIND",99,325,100,BONE)
	draw_line(Vector2(110,362),Vector2(555,362),Color("634942"),1)
	label_at("Собери рой. Переживи первую минуту.",110,403,20)
	label_at("Пробей сердце Кормилицы на возврате.",110,434,20,DIM)
	button("ENTER     /     ПРОБУЖДЕНИЕ")
	label_at("ПЛЕЙТЕСТ   02    /    РЕЗОНАНС",110,94,13,DIM)
	label_at("WASD    Движение        ПРОБЕЛ    Рывок",110,611,16,DIM)
	label_at("ЛКМ    Стрельба             ПКМ    Вернуть рой",110,641,16,DIM)

func overlay():
	draw_rect(Rect2(0,0,1280,720),Color("040609d9"))
	if mode == Mode.PICK:
		label_at("Э В О Л Ю Ц И Я",640,180,40,BONE,true)
		label_at("Выбери мутацию",640,218,18,DIM,true)
		for i in 3:
			var rect := card_rect(i)
			var c := MINT if rect.has_point(get_local_mouse_position()) else BONE
			draw_rect(rect,Color("101517"))
			draw_rect(rect,c,false,1)
			var x := rect.get_center().x
			label_at("[  %d  ]" % (i+1),x,313,18,MINT,true)
			label_at(MUTATIONS[choices[i]][0],x,364,23,c,true)
			label_at(MUTATIONS[choices[i]][1],x,410,16,DIM,true)
	else:
		var caption := "ПАУЗА"
		if mode == Mode.WON:
			caption = "КОРМИЛИЦА ПАЛА"
		if mode == Mode.DEAD:
			caption = "СВЯЗЬ ПОТЕРЯНА"
		label_at(caption,640,303,46,BONE,true)
		label_at("Уничтожено   %d      /      Уровень   %d      /      Время   %d с" % [kills,level,int(elapsed)],640,371,20,DIM,true)
		label_at("Целей за возврат   %d       /       Резонанс   %d       /       Срывов   %d" % [best_chain,pulses,interrupts],640,407,17,MINT,true)
		label_at("V    Тряска камеры   "+("вкл" if shake_enabled else "выкл"),640,545,15,DIM,true)
		button("ENTER    /    ПРОДОЛЖИТЬ" if mode == Mode.PAUSE else "ENTER    /    ЕЩЁ РАЗ")
