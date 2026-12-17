extends Node2D

const World := preload("res://world/stage.gd")
const Campaign := preload("res://campaign.gd")
const SERIF := preload("res://assets/NotoSerif-Regular.ttf")
const Arsenal := preload("res://arsenal.gd")
const Refuge := preload("res://refuge.gd")
var rig := Arsenal.new()
var hub := Refuge.new()
var grade := ColorRect.new()
var stage := World.new()
var campaign := Campaign.new()
var shards: Array[Dictionary] = []
var shard_rng := RandomNumberGenerator.new()
var second := false
var choir_started := false
var chapter_clock := 0.0
var choir_clock := 0.0
var cast_type := 0
var graft := -1
var energy := 0.0
var frenzy := 0.0
var cysts: Array[Enemy] = []
var next_cantor := 3.0
var next_cyst := 2.0
var music_ready := false
var last_beat := -1
var nova := -1.0
var nova_center := Vector2.ZERO
var boss_kills := 0
const FIELD := Rect2(68,70,1144,580)
const CENTER := Vector2(640,360)
const Evolution := preload("res://evolution.gd")
const Waves := preload("res://waves.gd")
const MODE_RECT := Rect2(89,468,365,44)
const ARCHIVE_RECT := Rect2(89,524,365,44)
const REROLL_RECT := Rect2(510,598,260,45)
var quick := false
var evolution := Evolution.new()
var waves := Waves.new()
var elites_killed := 0
var boss_at := Waves.BOSS_TIME
var boss_health := 6000.0
const MINT := Color("9cd8cd")
const RED := Color("d8483b")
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
enum Mode { TITLE, LIVE, PICK, PAUSE, DEAD, WON, ARMORY, COCOON, ARCHIVE, HUB, SHOP }
enum Kind { CRAWLER, EYE, NURSE, REAPER, VOICE, CANTOR }
enum State { FLY, PIN, RETURN }

class Enemy:
	var pos: Vector2
	var kind: int
	var elite := false
	var max_hp: float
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
	var bounces := 0
	var boost := 1.0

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
const AMBER := Color("ecae5a")
const WINDUP := .84
const RUSH := .4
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
	add_child(stage)
	stage.visible = false
	add_child(stage.shrine)
	stage.shrine.prepare(stage.noise)
	stage.shrine.visible = false
	grade.size = Vector2(1280,720)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.show_behind_parent = true
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/grade.gdshader")
	material.set_shader_parameter("grain",stage.noise)
	grade.material = material
	grade.visible = false
	add_child(grade)
	campaign.load_progress()
	shard_rng.randomize()

func start():
	rig = Arsenal.new()
	stage.wash()
	second = false
	choir_started = false
	choir_clock = 0
	last_beat = -1
	chapter_clock = 0
	nova = -1
	graft = -1
	cysts.clear()
	next_cyst = 2
	energy = 0
	frenzy = 0
	boss_kills = 0
	campaign.rerolls = 1 + int(campaign.cleared.has(true))+int(campaign.owns(Campaign.SUPPLY))
	shards.clear()
	waves = Waves.new()
	evolution = Evolution.new()
	elites_killed = 0
	boss_at = 60.0 if quick else Waves.BOSS_TIME
	boss_health = BOSS_HP if quick else 6000.0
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
	match cast_type:
		1:
			capacity = 25
			spread = 5
			interval = .405
			damage = 7
			recall_power = 17
		2:
			capacity = 14
			interval = .145
			damage = 11
			recall_power = 19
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

func _exit_tree():
	for player in audio.score:
		if is_instance_valid(player):
			player.stop()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.LIVE:
		mode = Mode.PAUSE

func _unhandled_input(event):
	if event is InputEventKey or event is InputEventMouseButton:
		music_ready = true
	var key := 0
	var click := false
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode
	if event is InputEventMouseButton and event.pressed:
		click = event.button_index == MOUSE_BUTTON_LEFT
		if event.button_index == MOUSE_BUTTON_RIGHT and mode == Mode.LIVE:
			recall()
	if key == KEY_F11:
		var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if key == KEY_N:
		audio.music = not audio.music
	if key == KEY_V:
		shake_enabled = not shake_enabled
	if key == KEY_M:
		audio.muted = not audio.muted
	if key == KEY_F:
		auto_fire = not auto_fire
	match mode:
		Mode.TITLE:
			if key == KEY_TAB or (click and MODE_RECT.has_point(get_local_mouse_position())):
				quick = not quick
			elif key == KEY_L or (click and ARCHIVE_RECT.has_point(get_local_mouse_position())):
				mode = Mode.ARCHIVE
			elif key == KEY_ENTER or (click and button_rect().has_point(get_local_mouse_position())):
				mode = Mode.HUB
				audio.play("grow")
		Mode.HUB, Mode.SHOP:
			hub.input(self,key,click)
		Mode.ARCHIVE:
			if key in [KEY_ESCAPE,KEY_ENTER] or click:
				mode = Mode.HUB
		Mode.ARMORY, Mode.COCOON:
			if mode == Mode.ARMORY and key == KEY_ESCAPE:
				mode = Mode.HUB
				return
			if mode == Mode.COCOON and (key==KEY_4 or (click and Refuge.REFUSE.has_point(get_local_mouse_position()))):
				enter_temple(3)
				return
			for i in 3:
				if key == KEY_1+i or (click and card_rect(i).has_point(get_local_mouse_position())):
					if mode == Mode.ARMORY:
						cast_type = i
						start()
					else:
						enter_temple(i)
					break
		Mode.DEAD, Mode.WON:
			if key in [KEY_ESCAPE,KEY_ENTER,KEY_R] or (click and button_rect().has_point(get_local_mouse_position())):
				mode = Mode.HUB
		Mode.PAUSE:
			if key == KEY_T:
				settle(false)
				mode = Mode.HUB
			elif key in [KEY_ESCAPE, KEY_ENTER] or (click and button_rect().has_point(get_local_mouse_position())):
				mode = Mode.LIVE
		Mode.LIVE:
			if key == KEY_ESCAPE:
				mode = Mode.PAUSE
			if key == KEY_E:
				awaken()
			if key == KEY_SPACE:
				dash(movement())
		Mode.PICK:
			if key == KEY_R or (click and REROLL_RECT.has_point(get_local_mouse_position())):
				reroll()
				return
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
	if campaign.owns(Campaign.MINES) and rig.rank[1]:
		rig.plant(pos)
	if graft == 0:
		rings.append({"p":pos,"life":.32,"radius":175.0})
		for e in enemies.duplicate():
			if pos.distance_to(e.pos) < 175+e.radius:
				hit(e,85)

func _process(dt):
	clock += dt
	if mode == Mode.LIVE:
		var remaining := minf(dt,.1)
		if hit_stop > 0:
			remaining = maxf(0,remaining-hit_stop)
			hit_stop = maxf(0,hit_stop-dt)
		while remaining > 0 and mode == Mode.LIVE and hit_stop <= 0:
			var step := minf(remaining,1.0/90)
			tick(step, movement(), stage.ground(get_local_mouse_position()), auto_fire or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
			remaining -= step
	var combat := mode in [Mode.LIVE,Mode.PICK,Mode.PAUSE,Mode.DEAD,Mode.WON]
	stage.present(self,combat,dt)
	grade.visible = true
	grade.material.set_shader_parameter("indoor",not combat)
	grade.material.set_shader_parameter("clock",elapsed if combat else clock)
	grade.material.set_shader_parameter("bond",rig.bond*.01 if combat else 0.)
	if music_ready:
		audio.mix(self,dt)
	queue_redraw()

func tick(dt: float, dir: Vector2, mouse: Vector2, fire: bool):
	elapsed += dt
	frenzy = maxf(0,frenzy-dt)
	for i in range(shards.size()-1,-1,-1):
		var chip := shards[i]
		chip.life -= dt
		chip.v.y -= 10*dt
		chip.p += chip.v*dt
		if chip.p.y < .018:
			chip.p.y = .018
			chip.v.y = absf(chip.v.y)*.36
			chip.v *= .78
		if chip.life <= 0:
			shards.remove_at(i)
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
		audio.play("heart",-23)
	if second:
		temple(dt)
	else:
		direct_encounter(dt)
	if elapsed >= next_cyst and not choir_started and not nurse:
		if cysts.size()<3:
			var node := Enemy.new()
			var site := int(next_cyst/22)%4
			node.pos = [Vector2(360,215),Vector2(895,485),Vector2(910,185),Vector2(340,510)][site]
			if cysts.all(func(c): return c.pos.distance_to(node.pos)>80):
				node.hp = 28
				node.radius = 23
				cysts.append(node)
		next_cyst += 22
	move_enemies(dt)
	move_needles(dt)
	rig.update(self,dt)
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
	rig.rescue(self)
	if hp <= 0:
		finish(false)
	elif choir_started and not (voice_alive(0) or voice_alive(1) or voice_alive(2)):
		finish(true)
	elif nurse and nurse.hp <= 0:
		if quick:
			finish(true)
		else:
			rig.collect(self,0,true)
			mode = Mode.COCOON
			audio.play("grow")
	elif xp >= goal:
		xp -= goal
		level += 1
		goal += 4
		choices = rig.hand(self)
		mode = Mode.PICK
		audio.play("grow")

func direct_encounter(dt: float):
	spawn_cd -= dt
	if elapsed >= boss_at and not nurse:
		spawn(Kind.NURSE)
		bullets.clear()
		audio.play("roar",-3)
	if quick or nurse:
		if elapsed >= next_reaper and elapsed < boss_at-4 and enemies.size() < 55:
			spawn(Kind.REAPER)
			next_reaper += 10
		if spawn_cd <= 0 and enemies.size() < 55:
			spawn_cd = 2.8 if nurse else maxf(.37,1.15-elapsed*.014)
			spawn(Kind.EYE if elapsed>8 and randf()<.23 and not nurse else Kind.CRAWLER)
		return
	if waves.advance(elapsed):
		hp = mini(max_hp,hp+1)
		bullets.clear()
		invuln = maxf(invuln,1.25)
		next_reaper = elapsed+12
		spawn_cd = 1.5
		audio.play("grow")
	if enemies.size() >= 55:
		return
	var w := waves.index
	if waves.elite_due(elapsed):
		waves.elite_spawned = true
		spawn(Kind.EYE if w%2 else Kind.REAPER,true)
		audio.play("roar")
	elif waves.local_time(elapsed) < Waves.DURATION-3:
		if elapsed >= next_reaper:
			spawn(Kind.REAPER)
			next_reaper += Waves.REAPER_DELAY[w]
		elif spawn_cd <= 0:
			spawn_cd = Waves.INTERVAL[w]
			spawn(Kind.EYE if elapsed > 8 and randf()<Waves.EYES[w] else Kind.CRAWLER)

func pick(id: int):
	mode = Mode.LIVE
	invuln = maxf(invuln,.6)
	if id>=Arsenal.FIRST:
		rig.upgrade(self,id-Arsenal.FIRST)
		return
	rig.link_hive(self)
	var previous := evolution.form
	evolution.acquire(id)
	if evolution.form != previous:
		mark(pos,Evolution.NAMES[evolution.form].to_upper(),Evolution.COLORS[evolution.form])
		audio.play("grow")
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

func shoot():
	firing_cd = interval*(.55 if frenzy>0 else 1.0)
	kick = 1.0
	var count := mini(capacity-needles.size(),spread)
	for i in count:
		var n := Needle.new()
		n.pos = pos
		n.bounces = 2 if cast_type==2 else 0
		n.dir = aim.rotated((i-(count-1)*.5)*(.16 if cast_type==1 else .11)+randf_range(-.025,.025))
		needles.append(n)
	audio.play("scatter" if cast_type==1 else "shoot",-6 if cast_type==1 else -10)

func recall():
	var count := 0
	var wave := Recall.new()
	for n in needles:
		if n.state != State.RETURN:
			n.hits.clear()
			n.wave = wave
			trails.append({"a":n.pos,"b":pos,"life":.21})
			n.state = State.RETURN
			n.host = null
			count += 1
	if count >= 3 and graft == 1:
		var nearby := bullets.filter(func(b): return pos.distance_to(b.p)<180)
		nearby.sort_custom(func(a,b): return pos.distance_squared_to(a.p)<pos.distance_squared_to(b.p))
		for i in mini(8,nearby.size()):
			bullets.erase(nearby[i])
	if count:
		recalled = true
		shake = minf(count*.2,4)
		audio.play("recall",-9)
		if count>=5 and rig.bond==0:
			rig.laser_cd -= .55
			rig.bomb_cd -= .55
		for item in rig.loot:
			if item.p.distance_to(pos)<245:
				item.pull = true

func move_needles(dt: float):
	for n in needles.duplicate():
		n.age += dt
		match n.state:
			State.FLY:
				n.pos += n.dir*850*dt
				crack_cyst(n)
				for e in enemies.duplicate():
					if n.pos.distance_to(e.pos) <= e.radius+3:
						n.state = State.PIN
						n.host = e
						n.offset = n.pos-e.pos
						e.knock = n.dir*95 if e.kind in [Kind.CRAWLER,Kind.EYE] else Vector2.ZERO
						hit(e,damage*n.boost*(1.6 if frenzy>0 else 1.0))
						break
				if n.state == State.FLY and not FIELD.grow(12).has_point(n.pos):
					if n.bounces > 0:
						if n.pos.x < FIELD.position.x or n.pos.x > FIELD.end.x:
							n.dir.x *= -1
						if n.pos.y < FIELD.position.y or n.pos.y > FIELD.end.y:
							n.dir.y *= -1
						n.pos = n.pos.clamp(FIELD.position,FIELD.end)
						n.boost += .5
						n.bounces -= 1
						burst(n.pos,AMBER,4)
					else:
						n.state = State.PIN
			State.PIN:
				if n.host and n.host.hp>0:
					n.pos = n.host.pos+n.offset
				if n.age > 5:
					needles.erase(n)
			State.RETURN:
				n.dir = n.pos.direction_to(pos)
				n.pos = n.pos.move_toward(pos,1350*dt)
				crack_cyst(n)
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

func crack_cyst(n: Needle):
	for node in cysts:
		if n.pos.distance_to(node.pos)>node.radius or n.hits.has(node):
			continue
		n.hits[node] = true
		node.hp -= (recall_power if n.state==State.RETURN else damage)*n.boost
		if node.hp <= 0:
			cysts.erase(node)
			energy = minf(100,energy+25)
			if campaign.owns(Campaign.REPAIR):
				hp = mini(max_hp,hp+1)
			rings.append({"p":node.pos,"life":.32,"radius":172.0})
			splinter(node)
			burst(node.pos,AMBER,14)
			audio.play("break")
			mark(node.pos,"+25%",AMBER)
			for enemy in enemies.duplicate():
				if enemy.pos.distance_to(node.pos)<=172+enemy.radius:
					hit(enemy,135)
			break

func mark(point: Vector2, caption: String, tint: Color):
	for prior in marks:
		if prior.p.distance_to(point)<66 and prior.life>.5:
			prior.p.y -= 24
	marks.append({"p":point,"caption":caption,"tint":tint,"life":.75})

func return_hit(n: Needle, e: Enemy, rear: bool):
	if e.kind in [Kind.REAPER,Kind.CANTOR] and e.charge > 0:
		e.charge = 0
		e.stagger = 1.35
		e.cooldown = 2.6
		interrupts += 1
		mark(e.pos,"СРЫВ",AMBER)
		audio.play("break",-7)
		hit_stop = .05
	if not n.wave.targets.has(e):
		if frenzy <= 0:
			energy = minf(100,energy+(9 if rig.bond>=20 else 5))
		n.wave.targets[e] = true
		var count := n.wave.targets.size()
		best_chain = maxi(best_chain,count)
		if rear:
			mark(e.pos,"×2,5",MINT)
			hit_stop = .04
		if count == threshold:
			pulses += 1
			rings.append({"p":pos,"life":.32,"radius":evolution.pulse_radius()})
			mark(pos,"РЕЗОНАНС",MINT)
			for b in bullets.duplicate():
				if pos.distance_to(b.p) <= evolution.pulse_radius():
					bullets.erase(b)
			if discharge:
				for other in enemies.duplicate():
					if other.pos.distance_to(pos) <= evolution.pulse_radius()+other.radius:
						hit(other,32)
			shake = 5
			hit_stop = .055
			audio.play("pulse",-5)
		if count > threshold:
			mark(e.pos,"×%d" % count,MINT)
	if e.kind in [Kind.CRAWLER,Kind.EYE]:
		e.knock = n.dir*160
	if e.hp > 0:
		hit(e,recall_power * n.boost * (1.6 if frenzy>0 else 1.0) * evolution.return_multiplier() * (2.5 if rear else 1.0))

func hit(e: Enemy, amount: float):
	e.hp -= amount
	e.flash = .08
	burst(e.pos, MINT, 3)
	if e.hp <= 0:
		enemies.erase(e)
		kills += 1
		stage.splatter(e.pos,2.8 if e.kind in [Kind.NURSE,Kind.VOICE] else (1.72 if e.elite else .94))
		rig.drop(self,e)
		if rig.bond>=60 and kills%14==0:
			hp = mini(max_hp,hp+1)
		if e.kind in [Kind.VOICE,Kind.NURSE]:
			boss_kills += 1
			bullets.clear()
			shake = 7
			hit_stop = .085
			if e.kind == Kind.VOICE:
				mark(e.pos,Campaign.VOICES[e.phase]+" умолк",AMBER)
				if e.phase == 2:
					nova = -1
		splinter(e)
		xp += 7 if e.elite else [1,2,1,3,0,4][e.kind]
		var fed := evolution.feeds()
		if e.elite:
			elites_killed += 1
			mark(e.pos,"ЭЛИТА  +7 ОПЫТА",AMBER)
		if fed or e.elite:
			hp = mini(max_hp,hp+int(fed)+int(e.elite))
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

func spawn(kind: int, elite := false):
	var e := Enemy.new()
	e.kind = kind
	e.radius = [17,21,61,26,51,23][kind]
	e.hp = [23,36,boss_health,72,4250,58][kind]
	e.elite = elite
	if elite:
		e.radius = 38
		e.hp = 270 + waves.index*55
	elif second:
		e.hp *= 2.2+chapter_clock*.006
	elif not quick and kind != Kind.NURSE:
		e.hp *= 1+waves.index*.15
	e.max_hp = e.hp
	var side := Vector2.RIGHT.rotated(randf()*TAU)
	e.pos = CENTER+side*minf(570/maxf(.001,absf(side.x)),282/maxf(.001,absf(side.y)))
	if e.pos.distance_to(pos)<280:
		e.pos = CENTER*2-e.pos
	if elite:
		e.pos = e.pos.clamp(Vector2(138,140),Vector2(1142,580))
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
					if e.elite:
						e.cooldown = 1.65
						e.volley += 1
						for j in 14:
							pellet(e,Vector2.RIGHT.rotated(j*TAU/14+e.volley*.22),132)
					else:
						e.cooldown = 2.6
						for j in range(-1,2):
							pellet(e,e.face.rotated(j*.21),168)
			Kind.REAPER:
				reaper_ai(e,dist,dt)
			Kind.CANTOR:
				if e.cooldown <= 0:
					e.target = pos
					e.charge = 1.0
					e.cooldown = 3.75
				if e.charge>0:
					e.charge -= dt
					if e.charge<=0:
						var axis := e.pos.direction_to(e.target)
						if axis == Vector2.ZERO:
							axis = Vector2.DOWN
						for i in 7:
							pellet(e,axis,170+i*43)
						audio.play("warn",-15)
				else:
					e.pos += (e.face*clampf(dist-345,-70,92)+e.face.orthogonal()*50)*dt
			Kind.VOICE:
				var a := choir_clock*.39+TAU*e.phase/3
				e.pos = CENTER+Vector2(cos(a)*310,sin(a)*156)
			Kind.NURSE:
				boss_ai(e,dist,dt)
		if e.kind not in [Kind.NURSE,Kind.VOICE] and e.charge <= 0 and e.stagger <= 0:
			for other in enemies:
				if other != e:
					var overlap := other.radius+e.radius-e.pos.distance_to(other.pos)
					if overlap > 0:
						e.pos += other.pos.direction_to(e.pos)*overlap*dt*6
		var margin := 42 if e.kind == Kind.NURSE or e.elite else 0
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
				if e.elite:
					for j in range(-3,4):
						pellet(e,(-e.rush_dir).rotated(j*.34),180)
				e.stagger = .55
				e.cooldown = 1.75
	elif dist <= 420 and e.cooldown <= 0 and dist > 1:
		e.rush_dir = e.face
		var edge := Vector2.ONE*42 if e.elite else Vector2.ZERO
		e.target = (pos+e.face*100).clamp(FIELD.position+edge,FIELD.end-edge)
		e.charge = WINDUP+RUSH
		audio.play("warn",-9)
	else:
		e.pos += e.face*118*dt

func boss_ai(e: Enemy, dist: float, dt: float):
	if e.phase == 1 and e.hp < e.max_hp/2:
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

func tint() -> Color:
	return MINT if evolution.form < 0 else Evolution.COLORS[evolution.form]

func settle(won: bool):
	if rig.banked:
		return
	rig.banked = true
	hub.whisper = "Торговец молча пересчитывает янтарь. Шлюз снова открыт."
	if rig.bond==100:
		hub.whisper = "Из капсулы доносится твой голос. Он просит оставить дверь открытой."
	elif rig.bond>0:
		hub.whisper = "Под кожей что-то шевелится в такт гулу машин."
	elif won:
		hub.whisper = "За шлюзом тихо. Впервые за долгое время ты слышишь своё дыхание."
	if won:
		rig.collect(self,0,true)
		if rig.bond==0:
			rig.bonus = ceili(rig.amber*.5)
	campaign.record(kills,cast_type,won and second,rig.amber+rig.bonus,rig.bond)

func finish(won: bool):
	mode = Mode.WON if won else Mode.DEAD
	settle(won)
	audio.play("grow" if won else "roar")

func splinter(e: Enemy):
	for i in range(7 if e.elite or e.kind in [Kind.VOICE,Kind.NURSE] else 3):
		if shards.size() >= 80:
			break
		var v := Vector3(shard_rng.randf_range(-2,2),shard_rng.randf_range(1,3),shard_rng.randf_range(-2,2))
		shards.append({"p":World.world(e.pos,.25),"v":v,"life":1.55,
			"spin":shard_rng.randf_range(-12,12),"size":Vector3(.072,.08,.09),
			"color":BONE if i%2 else Color("91293b")})

func awaken():
	if energy<100 or frenzy>0:
		return
	energy = 0
	frenzy = 5
	bullets.clear()
	invuln = maxf(invuln,.7)
	if graft==2:
		hp = mini(max_hp,hp+3)
	rings.append({"p":pos,"life":.32,"radius":510.0})
	audio.play("pulse")
	mark(pos,"ПРОБУЖДЕНИЕ" if rig.bond else "ФОРСАЖ",MINT)

func reroll():
	if campaign.rerolls<=0:
		return
	campaign.rerolls -= 1
	choices = rig.hand(self,choices.slice(0,3))
	audio.play("grow")

func enter_temple(id: int):
	stage.wash()
	rig.bombs.clear()
	rig.beams.clear()
	rig.blast = 0
	if id==3:
		rig.upgrade(self,0)
		rig.upgrade(self,1)
	else:
		rig.link_hive(self)
	graft = id
	if id==2:
		max_hp += 4
	hp = max_hp
	campaign.rerolls += 1
	second = true
	cysts.clear()
	next_cantor = 3.0
	next_cyst = elapsed+1
	chapter_clock = 0
	choir_clock = 0
	nurse = null
	needles.clear()
	enemies.clear()
	bullets.clear()
	particles.clear()
	for fx in [marks,rings,trails,shards]:
		fx.clear()
	pos = CENTER
	dash_cd = 0
	dash_left = 0
	frenzy = 0
	invuln = 2
	shake = 0
	spawn_cd = .7
	next_reaper = 6
	mode = Mode.LIVE
	audio.play("grow")

func voice_alive(id: int) -> bool:
	for e in enemies:
		if e.kind==Kind.VOICE and e.phase==id:
			return true
	return false

func temple(dt: float):
	chapter_clock += dt
	if chapter_clock < 120:
		spawn_cd -= dt
		var round_id := int(chapter_clock/40)
		if enemies.size()<48:
			if chapter_clock>=next_cantor:
				spawn(Kind.CANTOR)
				next_cantor += 9-round_id
			if chapter_clock>=next_reaper:
				spawn(Kind.REAPER,round_id>0)
				next_reaper += 11
			if spawn_cd<=0:
				spawn_cd = .64-round_id*.105
				spawn(Kind.EYE if randf()<.28 else Kind.CRAWLER)
		return
	if not choir_started:
		choir_started = true
		cysts.clear()
		enemies.clear()
		bullets.clear()
		needles.clear()
		audio.play("roar")
		for i in 3:
			var voice := Enemy.new()
			voice.kind = Kind.VOICE
			voice.radius = 51
			voice.phase = i
			voice.hp = 4250
			voice.max_hp = voice.hp
			enemies.append(voice)
	choir_clock += dt
	var beat := int(choir_clock/.75)
	if beat != last_beat and beat>0:
		last_beat = beat
		for e in enemies:
			match e.phase:
				0:
					if beat%2:
						for i in 19:
							pellet(e,Vector2.RIGHT.rotated(i*TAU/19+beat*.2),148)
				1:
					for i in range(-2,3):
						pellet(e,e.pos.direction_to(pos).rotated(i*.19),224)
				2:
					if beat%3 == 2:
						nova_center = pos
						nova = 1.15
						audio.play("warn")
	if nova>0:
		nova -= dt
		if nova<=0:
			if pos.distance_to(nova_center)<116:
				hurt()
			burst(nova_center,RED,20)
			rings.append({"p":nova_center,"life":.32,"radius":116.0})
			audio.play("impact")

func pellet(e: Enemy, dir: Vector2, speed: float):
	bullets.append({"p":e.pos+dir*e.radius,"v":dir*speed})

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

func label_at(s: String, x: float, y: float, size: int, color := BONE, center := false):
	var point := Vector2(x,y)
	if center:
		point.x -= font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	if color.get_luminance()>.15:
		draw_string(font,point+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(0,0,0,color.a))
	draw_string(font,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func project(p: Vector2) -> Vector2:
	return stage.screen(p)

func circle_on_plane(p: Vector2,radius: float,c: Color,width: float,fill := false):
	var line := PackedVector2Array()
	for j in 49:
		line.append(project(p+Vector2.RIGHT.rotated(j*TAU/48)*radius))
	if fill:
		draw_colored_polygon(line,Color(c,.16))
	draw_polyline(line,c,width,true)

func warning(e: Enemy,width: float,c: Color):
	var side := e.pos.direction_to(e.target).orthogonal()*width
	var outline := PackedVector2Array([project(e.pos-side),project(e.target-side),
		project(e.target+side),project(e.pos+side)])
	if e.pos.distance_to(e.target)>1:
		draw_colored_polygon(outline,Color(c,.21))
		for edge in [-1,1]:
			draw_dashed_line(project(e.pos+edge*side),project(e.target+edge*side),c,1.5,11)
	circle_on_plane(e.target,width,c,2)

func _draw():
	if mode == Mode.TITLE:
		title()
		return
	if mode in [Mode.HUB,Mode.SHOP]:
		hub.draw(self)
		return
	if mode in [Mode.ARMORY, Mode.COCOON, Mode.ARCHIVE]:
		lobby()
		return
	for side in [-1,1]:
		var light := Color("ffc05f") if second else Color("ff4e1f")
		for i in 3:
			var p := stage.camera.unproject_position(Vector3(side*5.87,.26,-2.76+i*2.48))
			glow(p,107,Color(light,.29+.044*sin(i+elapsed*3)))
			glow(p,36,Color(light,.31))
		glow(stage.camera.unproject_position(Vector3(side*2.67,.64,-3.94)),87,Color("79c9df5a"))
	glow(stage.camera.unproject_position(Vector3(0,.59,-3.99)),92,Color("ff572555"))
	rig.draw(self)
	for i in 68:
		var p := Vector2(fposmod(i*237+sin(i+elapsed*.68)*28,1280),664-fmod(elapsed*(6+i%19)+i*397,630))
		glow(p,3+i%3,Color(GOLD,.15+.12*sin(i+elapsed*2)))
	for t in trails:
		draw_line(project(t.a),project(t.b),Color(MINT,t.life*1.6),1.5,true)
	for ring in rings:
		var strength: float = ring.life/.32
		circle_on_plane(ring.p,ring.radius*(1-.85*strength*strength),Color(MINT,strength),strength*5)
	if nova>0:
		circle_on_plane(nova_center,116,RED,2,true)
		circle_on_plane(nova_center,116*nova/1.15,RED,3)
	for e in enemies:
		var p := project(e.pos)
		if e.kind==Kind.NURSE:
			var crown := World.world(e.pos,2.47)-Vector3(e.face.x,0,e.face.y)*.38
			glow(stage.camera.unproject_position(crown),39,Color(1.,.11,.023,.30+.08*sin(elapsed*6)))
		if e.kind == Kind.CANTOR and e.charge>0:
			draw_dashed_line(project(e.pos),project(e.target),Campaign.GLOW[1],2,9)
			circle_on_plane(e.target,18+e.charge*13,Campaign.GLOW[1],2)
		if e.kind == Kind.VOICE:
			draw_arc(p,34,0,TAU,48,Color(Campaign.GLOW[e.phase],.72),1.5,true)
		if e.kind == Kind.REAPER and e.charge>RUSH:
			warning(e,e.radius+9,AMBER)
		if e.kind == Kind.NURSE and e.charge>.36:
			warning(e,e.radius+9,RED)
		if e.kind == Kind.REAPER and e.stagger>0:
			circle_on_plane(e.pos,e.radius+10,MINT,2)
		if e.elite or e.kind in [Kind.REAPER,Kind.VOICE]:
			var w := 74 if e.elite or e.kind==Kind.VOICE else 38
			var origin := Vector2(p.x-w*.5,maxf(68,p.y-(87 if e.kind==Kind.VOICE else 55)))
			var c: Color = Campaign.GLOW[e.phase] if e.kind==Kind.VOICE else AMBER
			draw_rect(Rect2(origin,Vector2(w,4)),Color.BLACK)
			draw_rect(Rect2(origin,Vector2(w*e.hp/e.max_hp,4)),c)
		if e.flash>0:
			glow(p,35,Color(MINT,e.flash*5))
	for node in cysts:
		glow(project(node.pos),31,Color(AMBER,.32))
	for n in needles:
		var v := project(n.pos)
		var color := MINT if n.boost==1 else AMBER
		if n.state == State.RETURN:
			draw_line(v,project(pos),Color(color,.38),1.2,true)
		glow(v,16,Color(color,.7))
		draw_line(project(n.pos-n.dir*(48 if n.state==State.RETURN else 14)),v,color,2,true)
		draw_circle(v,2,Color.WHITE)
	for p in particles:
		draw_line(project(p.p),project(p.p-p.v*.035),Color(p.color,p.life*2.6),2,true)
	var hero := project(pos)
	glow(hero,44,Color(tint(),.09))
	if kick > 0:
		var muzzle := project(pos+aim*42)
		glow(muzzle,36,Color(AMBER,kick*.82))
		var tip := project(pos+aim*(46+kick*15))
		draw_line(muzzle,tip,Color(BONE,kick),2.2,true)
	circle_on_plane(pos,24,Color(MINT,.9 if invuln>0 else .45),1.2)
	draw_circle(hero,2.5,MINT,true,-1,true)
	if frenzy>0:
		circle_on_plane(pos,39+sin(elapsed*14)*4,AMBER,2)
	for b in bullets:
		var loc := project(b.p)
		var speed: Vector2 = b.v
		draw_line(project(b.p-speed.normalized()*14),loc,Color("fa422269"),3,true)
		glow(loc,16,Color(1,.074,.02,.68))
		draw_circle(loc,5.5,Color("ff4732"),true,-1,true)
		draw_circle(loc,2.8,Color("fff0cf"),true,-1,true)
	for m in marks:
		var loc := project(m.p)
		label_at(m.caption,clampf(loc.x,80,1200),maxf(84,loc.y-42-(.75-m.life)*42),17,Color(m.tint,minf(1,m.life*3)),true)
	hud()
	if mode == Mode.LIVE:
		var mouse := get_local_mouse_position()
		for j in 4:
			var angle := j*PI/2
			draw_arc(mouse,10,angle+.23,angle+1.34,12,BONE,1.2,true)
			var d := Vector2.RIGHT.rotated(angle)
			draw_line(mouse+d*7,mouse+d*14,MINT,1.,true)
		draw_circle(mouse,2,MINT)
	else:
		overlay()

func player_sprite() -> int:
	return 5+evolution.form if evolution.form >= 0 else 0

func hud():
	draw_rect(Rect2(0,0,1280,60),Color("070a0beb"))
	rule(640,60,640,Color("856e4d"))
	rule(640,664,640,Color("856e4d"))
	var form := evolution.form
	label_at(Evolution.NAMES[form].to_upper() if form >= 0 else rig.path().to_upper(),22,25,13,Evolution.COLORS[form] if form >= 0 else BONE)
	label_at("РОЙ   %02d" % (capacity-needles.size()),25,47,13,MINT)
	for i in max_hp:
		var cell := Rect2(117+i*186.0/max_hp,16,184.0/max_hp-2,9)
		draw_rect(cell,Color("ad352e") if i<hp else Color("381c1b"))
		if i<hp:
			draw_line(cell.position,cell.position+Vector2.RIGHT*cell.size.x,Color("f48263"))
	for i in capacity:
		draw_rect(Rect2(117+i*186.0/capacity,36,184.0/capacity-2,6),MINT if i<capacity-needles.size() else Color("20332f"))
	if choir_started:
		for i in 3:
			var x := 435+i*145
			var ratio := 0.0
			for e in enemies:
				if e.phase==i:
					ratio = e.hp/e.max_hp
			label_at(Campaign.VOICES[i].to_upper() if ratio>0 else "ТИШИНА",x+60,26,14,Campaign.GLOW[i] if ratio>0 else DIM,true)
			draw_rect(Rect2(x,37,120,5),Color("3d263c"))
			draw_rect(Rect2(x,37,120*ratio,5),Campaign.GLOW[i])
	elif second:
		var part := mini(2,int(chapter_clock/40))
		label_at("СОБОР    /    "+Campaign.TEMPLE[part].to_upper()+"    %02d с" % ceili(120-chapter_clock),640,34,16,Color("e8c6ff"),true)
	elif nurse:
		serif("КОРМИЛИЦА    /    %02d" % nurse.phase,640,26,18,BONE)
		draw_rect(Rect2(432,37,416,6),Color("482228"))
		rule(640,48,208,Color("936a4d"))
		draw_rect(Rect2(432,37,416*maxf(0,nurse.hp/nurse.max_hp),6),RED)
	elif quick:
		label_at("Б Л И Ц    /    0 1",640,35,16,BONE,true)
	else:
		var w := waves.index
		label_at("ВОЛНА  %d / 5      %s      %02d с" % [w+1,Waves.NAMES[w].to_upper(),waves.remaining(elapsed)],640,29,16,BONE,true)
		for i in 5:
			var bar := Rect2(433+i*84,41,78,4)
			draw_rect(bar,MINT if i < w else Color("36393a"))
			if i == w:
				bar.size.x *= waves.local_time(elapsed)/Waves.DURATION
				draw_rect(bar,MINT)
	label_at("СВЯЗЬ    %d%%"%rig.bond,320,25,13,RED if rig.bond else GOLD)
	label_at("ЯНТАРЬ  %d"%rig.amber,320,47,14,GOLD)
	label_at("УРОВЕНЬ   %02d" % level,960,25,13)
	draw_rect(Rect2(960,37,122,5),Color("343433"))
	draw_rect(Rect2(960,37,122*minf(1,float(xp)/goal),5),MINT)
	serif("%02d:%02d"%[int(elapsed/60),int(elapsed)%60],1195,40,27)
	draw_rect(Rect2(0,664,1280,56),Color("080a0be8"))
	label_at("ПРОБЕЛ   /   РЫВОК",26,688,14,MINT if dash_cd<=0 else DIM)
	draw_rect(Rect2(26,699,150*(1-dash_cd/dash_delay),3),MINT)
	label_at("РЕЗОНАНС   ×%d" % threshold,204,699,13,MINT if discharge else DIM)
	var power := "ПРОБУЖДЕНИЕ" if rig.bond else "ФОРСАЖ"
	var hint := "E    %s     %d%%" % [power,int(energy)]
	var accent := MINT if energy>=100 else DIM
	if frenzy>0:
		hint = "%s    /    %.1f" % [power,frenzy]
		accent = AMBER
	elif not recalled and needles.size()>4:
		hint = "ПКМ    /    ПОЗОВИ ИХ ОБРАТНО"
	elif energy<100:
		if elapsed>7 and elapsed<13:
			hint = "Золотой нарост    /    Разбей, чтобы зарядить E"
		elif choir_started and choir_clock<6:
			hint = "ХОР    /    Заглуши три голоса"
		elif second and chapter_clock>5 and chapter_clock<12:
			hint = "ЗВОНАРЬ    /    Сорви очередь возвратом"
		elif second and chapter_clock < 5:
			hint = "СОБОР    /    "+Campaign.GRAFTS[graft][0].to_upper()
		elif not second:
			if elapsed<7:
				hint = "ЛКМ    Атака         ПКМ    Возврат         ESC    Пауза"
			elif elapsed>14 and elapsed<19:
				hint = "ЖНЕЦ    /    Сорви бросок возвратом"
			elif elapsed>24 and elapsed<31:
				hint = "Задень %d цели за один возврат" % threshold
			elif nurse and elapsed<boss_at+6:
				hint = "Возврат со спины наносит ×2,5 урона"
			elif not nurse and elapsed>boss_at-5:
				hint = "ВНИМАНИЕ    /    КОРМИЛИЦА"
	draw_rect(Rect2(475,706,330,3),Color("202830"))
	draw_rect(Rect2(475,706,330*(frenzy/5 if frenzy>0 else energy/100),3),AMBER if frenzy>0 else MINT)
	label_at(hint,640,694,16,accent,true)
	for i in 2:
		if rig.rank[i]:
			var x := 814+i*98
			label_at(("ЛАЗЕР" if i==0 else "БОМБА")+"  %d"%rig.rank[i],x,690,13,GOLD)
			var cd := rig.laser_cd/1.6 if i==0 else rig.bomb_cd/3.2
			draw_rect(Rect2(x,699,79*(1-clampf(cd,0,1)),2),GOLD)
	label_at("F   АВТО   "+("ВКЛ" if auto_fire else "ВЫКЛ"),1012,698,13,MINT if auto_fire else DIM)
	label_at("M   ЗВУК   "+("ВЫКЛ" if audio.muted else "ВКЛ"),1140,698,13,DIM)

func button_rect() -> Rect2:
	return Rect2(89,386,365,62) if mode==Mode.TITLE else Rect2(480,434,320,60)

func card_rect(i: int) -> Rect2:
	return Rect2(126+i*348,206,332,320)

func button(caption: String):
	var rect := button_rect()
	var hover := rect.has_point(get_local_mouse_position())
	draw_rect(rect,GOLD if hover else Color("231d15"))
	draw_rect(rect,GOLD,false,1)
	label_at(caption,rect.get_center().x,rect.position.y+36,17,Color.BLACK if hover else GOLD,true)

const GOLD := Color("cfaf7b")
func serif(s: String,x: float,y: float,size: int,c := BONE,center := true):
	var point := Vector2(x,y)
	if center:
		point.x -= SERIF.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2
	draw_string(SERIF,point+Vector2(1,3),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(0,0,0,.7))
	draw_string(SERIF,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func rule(x: float,y: float,length: float,color := GOLD):
	draw_line(Vector2(x-length,y),Vector2(x-9,y),Color(color,.58),1)
	draw_line(Vector2(x+9,y),Vector2(x+length,y),Color(color,.58),1)
	draw_polyline(PackedVector2Array([Vector2(x-5,y),Vector2(x,y-5),Vector2(x+5,y),Vector2(x,y+5),Vector2(x-5,y)]),color,1.5,true)

func backdrop():
	var camera := stage.shrine.eye
	var eclipse := camera.unproject_position(Vector3(0,2.48,0))
	var title_view := mode==Mode.TITLE
	var r := eclipse.distance_to(camera.unproject_position(Vector3(1.66,2.48,0)))
	var face := camera.unproject_position(Vector3(0,3.06,1.04))
	glow(face,r*.20,Color(1.,.19,.025,.33+.06*sin(clock*2.)))
	glow(face,r*.061,Color(1.,.48,.19,.31))
	draw_line(face-Vector2.UP*r*.067,face+Vector2.UP*r*.067,Color("ffc58d"),maxf(1.3,r*.006),true)
	for j in 38:
		var p := eclipse+Vector2.RIGHT.rotated(j*TAU/38.)*r
		glow(p,r*.52,Color(1,.116,.022,.046+.008*sin(j+clock*2.)))
	if title_view:
		for i in 120:
			draw_rect(Rect2(i*7,0,7,720),Color(.009,.013,.016,.97*(1.-smoothstep(.24,1.,i/120.))))
	else:
		for i in [-1,1]:
			var p := camera.unproject_position(Vector3(i*4.,1.67,1.16))
			glow(p,234,Color("ffa54234") if i<0 else Color("43c3cb36"))
			if i<0:
				for j in 17:
					var x := -5.28+j*.164
					if absf(x+4)>.49:
						var flame := camera.unproject_position(Vector3(x,1.354+.13*sin(j*4.44),1.34))
						glow(flame,36+4*sin(clock*6+j),Color(1.,.48,.13,.38))
			else:
				glow(p+Vector2.UP*88,167,Color(.18,.74,.86,.13))
	for i in 94:
		var point := Vector2(fmod(i*317.0+sin(clock*.45+i)*14+38,1280),720-fmod(i*151.0+clock*(8+i%15),720))
		glow(point,2+i%4,Color(1,.47,.26,.19+.13*sin(i+clock)))

func title():
	backdrop()
	label_at("P   R   O   J   E   C   T   _",98,147,18,GOLD)
	serif("HIVEMIND",85,247,84,BONE,false)
	rule(313,283,222)
	label_at("Г Л А В А    I    /    К А Р А Н Т И Н" if quick else "К А Р А Н Т И Н     /     С О Б О Р",94,333,16,DIM)
	var hot := button_rect().has_point(get_local_mouse_position())
	draw_rect(button_rect(),Color("fff0d2") if hot else GOLD)
	label_at("ENTER        В УБЕЖИЩЕ",272,424,18,Color("111012"),true)
	for rect in [MODE_RECT,ARCHIVE_RECT]:
		draw_rect(rect,Color("0b0d10dd"))
		draw_rect(rect,GOLD if rect.has_point(get_local_mouse_position()) else Color("514434"),false,1)
	label_at("TAB      "+("Блиц    /    1 босс" if quick else "Погружение    /    2 босса"),271,496,16,BONE,true)
	label_at("L      Летопись улья",271,551,16,BONE,true)
	label_at("M    Звук  "+("выкл" if audio.muted else "вкл")+"        N    Музыка  "+("вкл" if audio.music else "выкл"),90,657,14,DIM)
	label_at("F11    На весь экран",94,693,13,DIM)
	label_at("0.4    /    З А Т М Е Н И Е",1060,671,13,GOLD,true)

func lobby():
	backdrop()
	draw_rect(Rect2(0,0,1280,720),Color("08090be9"))
	if mode == Mode.ARCHIVE:
		serif("Летопись улья",640,135,53)
		rule(640,175,295)
		label_at("Победы в погружении   %d      /      Рекорд уничтожений   %d" % [campaign.wins,campaign.best],640,223,19,BONE,true)
		for i in 3:
			var x := 316+i*324
			hub.relic(self,6+i,Vector2(x,365),154)
			serif(Campaign.NAMES[i],x,490,28)
			label_at("ПЕЧАТЬ ПОЛУЧЕНА" if campaign.cleared[i] else "ПЕЧАТЬ ЗАКРЫТА",x,530,14,MINT if campaign.cleared[i] else DIM,true)
		label_at("Победи Хор каждой атакой. Первая печать даёт дополнительную замену карт.",640,603,17,GOLD,true)
		label_at("Человек   %d     /     Полное слияние   %d     /     Янтарь   %d"%[campaign.human_wins,campaign.hive_wins,campaign.balance],640,266,16,GOLD,true)
		label_at("ESC    В убежище",640,660,16,DIM,true)
		return
	var arm := mode==Mode.ARMORY
	serif("Выбери оружие" if arm else "Кокон Кормилицы",640,117,48)
	rule(640,145,264)
	label_at("Начальная атака определит поведение игл" if arm else "Орган даёт +20% связи. Любой выбор полностью восстановит здоровье.",640,179,18,DIM,true)
	for i in 3:
		var rect := card_rect(i)
		var x := rect.get_center().x
		var c: Color = Evolution.COLORS[i]
		draw_rect(rect,Color("101219f5"))
		var hot := rect.has_point(get_local_mouse_position())
		draw_rect(rect,Color(c,.13 if hot else .035))
		draw_rect(rect,c if hot else Color(c,.45),false,2 if hot else 1)
		glow(Vector2(x,300),117,Color(c,.19))
		label_at("0%d" % (i+1),x-139,243,15,c)
		if arm:
			var root := Vector2(x,349)
			for j in range(-2,3):
				var offset := j*(.41 if i==1 else .079)
				var top := root+Vector2.UP.rotated(offset)*(95 if i!=2 else 52)
				if i==2:
					top.x += 54
					draw_line(top,top+Vector2(-97,-51),c,1.7,true)
				draw_line(root,top,Color(c,.72),1.5,true)
				draw_circle(top,3,c)
				glow(top,15,c)
			draw_arc(root,8,0,TAU,24,c,2,true)
		else:
			hub.relic(self,[8,6,7][i],Vector2(x,299),135)
		var data: Array = [Campaign.NAMES[i]]+Campaign.DETAILS[i] if arm else Campaign.GRAFTS[i]
		serif(data[0],x,408,25,BONE)
		label_at(data[1],x,451,16,c,true)
		label_at(data[2],x,485,15,DIM,true)
	if not arm:
		draw_rect(Refuge.REFUSE,Color("39281e") if Refuge.REFUSE.has_point(get_local_mouse_position()) else Color("120f0c"))
		draw_rect(Refuge.REFUSE,GOLD,false,1)
		label_at("4     Отказаться от органа    /    Лазер и бомбы +1 ур.    /    Связь без изменений",640,589,17,GOLD,true)
	else:
		label_at("WASD    Движение      ЛКМ    Атака      ПКМ    Возврат      Пробел    Рывок      E    Форсаж",640,594,16,BONE,true)
	label_at("ESC    Назад        /        1    2    3    Выбор" if arm else "Далее     /     Собор голосов",640,650,15,GOLD,true)

func overlay():
	draw_rect(Rect2(0,0,1280,720),Color("040609d9"))
	if mode == Mode.PICK:
		hub.cards(self)
		draw_rect(REROLL_RECT,GOLD if campaign.rerolls else DIM,false,1)
		label_at("R     Заменить    /    %d" % campaign.rerolls,640,627,16,GOLD if campaign.rerolls else DIM,true)
	else:
		var form := evolution.form
		var tint: Color = Evolution.COLORS[form] if form >= 0 else BONE
		if rig.bond==0:
			hub.relic(self,5,Vector2(181,325),220)
		else:
			hub.relic(self,6+maxi(0,evolution.form),Vector2(181,325),182)
		label_at(Evolution.NAMES[form] if form>=0 else rig.path(),181,478,24,tint,true)
		if form>=0:
			label_at(Evolution.BONUS[form],181,510,15,tint,true)
		label_at("С Н А Р Я Ж Е Н И Е",1100,134,16,BONE,true)
		var y := 171
		for id in rig.rank.size():
			if rig.rank[id]:
				label_at("%s   ×%d" % [Arsenal.TECH[id][0],rig.rank[id]],1100,y,16,GOLD,true)
				y += 28
		for id in evolution.inventory:
			label_at("%s   ×%d" % [MUTATIONS[id][0],evolution.inventory[id]],1100,y,16,Evolution.COLORS[Evolution.BRANCH[id]],true)
			y += 28
		var caption := "ПАУЗА"
		if mode == Mode.WON and second:
			label_at("Печать улья    /    "+Campaign.NAMES[cast_type]+"    /    Побед   %d" % campaign.wins,640,181,19,GOLD,true)
			rule(640,201,221)
		if mode == Mode.WON:
			caption = "ХОР УМОЛК" if second else "КОРМИЛИЦА ПАЛА"
		if mode == Mode.DEAD:
			caption = "СВЯЗЬ ПОТЕРЯНА"
		label_at("СОБОР    /    "+Campaign.GRAFTS[graft][0].to_upper() if second else ("БЛИЦ" if quick else "ВОЛНА  %d / 5     ·     ЭЛИТА  %d" % [waves.index+1,elites_killed]),640,232,16,MINT,true)
		label_at("T    Завершить забег и забрать янтарь" if mode == Mode.PAUSE else "ESC    В убежище",640,578,15,DIM,true)
		serif(caption,640,303,42)
		label_at("%s    /    Связь  %d%%    /    Янтарь  +%d"%[rig.path(),rig.bond,rig.amber]+("   +%d за человечность"%rig.bonus if rig.bonus else ""),640,337,16,GOLD,true)
		label_at(Campaign.NAMES[cast_type]+"    /    E   "+("Пробуждение" if rig.bond else "Форсаж")+"    /    N   Музыка "+("вкл" if audio.music else "выкл"),640,620,15,GOLD,true)
		label_at("Уничтожено   %d      /      Уровень   %d      /      Время   %d с" % [kills,level,int(elapsed)],640,371,20,DIM,true)
		label_at("Целей за возврат   %d       /       Резонанс   %d       /       Срывов   %d" % [best_chain,pulses,interrupts],640,407,17,MINT,true)
		label_at("V    Тряска камеры   "+("вкл" if shake_enabled else "выкл"),640,545,15,DIM,true)
		button("ENTER    /    ПРОДОЛЖИТЬ" if mode == Mode.PAUSE else "ENTER    /    В УБЕЖИЩЕ")
