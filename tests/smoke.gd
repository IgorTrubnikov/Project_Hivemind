extends SceneTree

const Arena := preload("res://arena.gd")
var a: Arena
var failed := false

func _initialize():
	run.call_deferred()

func check(ok: bool, name: String):
	print("PASS " if ok else "FAIL ", name)
	if not ok:
		failed = true

func run():
	a = Arena.new()
	root.add_child(a)
	a.set_process(false)
	a.audio.muted = true
	seed(77)
	a.start()
	a.enemies.clear()
	a.shoot()
	for i in 90:
		a.move_needles(.01)
	check(a.needles[0].state == Arena.State.PIN,"wall pin")
	for x in [750,850,990]:
		a.spawn(Arena.Kind.CRAWLER)
		a.enemies.back().pos = Vector2(x,360)
	for x in [700,1000]:
		a.bullets.append({"p":Vector2(x,360),"v":Vector2.ZERO})
	a.recall()
	for i in 90:
		a.move_needles(.01)
	check(a.needles.is_empty() and a.enemies.all(func(e): return e.hp == 2),"one hit per enemy on return")
	check(a.best_chain == 3 and a.pulses == 1,"three targets pulse once")
	check(a.bullets.size() == 1 and a.bullets[0].p.x == 1000,"pulse clears nearby bullets only")
	a.bullets.clear()
	a.shoot()
	for i in 15:
		a.move_needles(.01)
	check(a.kills == 1,"direct hit kills")
	a.pick(5)
	a.bullets.append({"p":Vector2(700,360),"v":Vector2.ZERO})
	a.recall()
	for i in 15:
		a.move_needles(.01)
	check(a.bullets.is_empty(),"conductive recall")
	a.invuln = 0
	a.dash(Vector2.RIGHT)
	a.hurt()
	check(a.hp == 8 and a.dash_cd > 0,"dash immunity")
	a.hp = 0
	a.tick(.01,Vector2.ZERO,Vector2.ZERO,false)
	check(a.mode == Arena.Mode.DEAD,"death")
	a.start()
	check(not a.erase and a.hp == 8 and a.level == 1 and a.kills == 0,"restart")
	a.elapsed = 59.999
	a.tick(.01,Vector2.ZERO,Vector2.ZERO,false)
	check(a.nurse != null and a.nurse.phase == 1,"boss spawn")
	a.enemies.assign([a.nurse])
	a.pos = a.nurse.pos + Vector2.RIGHT*200
	a.nurse.face = Vector2.RIGHT
	a.shoot()
	a.needles[0].pos = a.nurse.pos - Vector2.RIGHT*72
	a.recall()
	a.move_needles(.01)
	check(a.nurse.hp == Arena.BOSS_HP - 2.5*a.recall_power,"rear hit bonus")
	a.nurse.cooldown = 0
	a.tick(.01,Vector2.ZERO,Vector2.ZERO,false)
	check(a.bullets.size() == 18,"ring")
	a.hit(a.nurse,1800)
	for i in 85:
		a.tick(.01,Vector2.ZERO,Vector2.ZERO,false)
	check(a.nurse.phase == 2 and a.nurse.charge > 0,"second phase charge")
	a.hit(a.nurse,1900)
	a.tick(.01,Vector2.ZERO,Vector2.ZERO,false)
	check(a.mode == Arena.Mode.WON,"victory")
	# Unmodified encounter, moving in a circle, aiming at nearest threat.
	a.start()
	var saw_pick := false
	for i in 12000:
		if a.mode == Arena.Mode.PICK:
			saw_pick = true
			a.pick(3 if a.hp <= 5 and 3 in a.choices else a.choices[0])
		if a.mode != Arena.Mode.LIVE:
			break
		var target := a.pos + Vector2.RIGHT
		var nearest := INF
		for e in a.enemies:
			if e.pos.distance_to(a.pos)<nearest:
				nearest = e.pos.distance_to(a.pos)
				target = e.pos
		if a.nurse and a.nurse.charge > .36 and a.nurse.charge < .45:
			a.dash(a.nurse.face.orthogonal())
		if a.nurse and nearest > 125:
			target = a.nurse.pos
		if i%80 == 0:
			a.recall()
		var path := Arena.CENTER+Vector2(410*cos(i*.006),200*sin(i*.006))
		a.tick(.01,a.pos.direction_to(path),target,true)
	print("Simulation t=",a.elapsed," kills=",a.kills," hp=",a.hp," mode=",a.mode)
	check(saw_pick and a.level>=2,"upgrade during simulation")
	check(a.mode == Arena.Mode.WON, "full simulation victory")
	test_reaper()
	test_mutations()
	root.remove_child(a)
	a.free()
	quit(1 if failed else 0)

func test_reaper():
	a.start()
	a.enemies.clear()
	a.spawn(Arena.Kind.REAPER)
	var e := a.enemies[0]
	e.pos = a.pos+Vector2(280,0)
	e.cooldown = 0
	a.move_enemies(.01)
	check(e.charge > Arena.RUSH and e.pos.x == 920,"reaper telegraphs")
	a.pos.y += 130
	for i in 110:
		a.move_enemies(.01)
	check(e.pos.x < 640 and e.pos.y == 360,"reaper commits to original line")
	e.stagger = 0
	e.cooldown = 0
	a.move_enemies(.01)
	for i in 3:
		a.shoot()
		a.needles.back().pos = e.pos
	a.recall()
	a.move_needles(.01)
	check(e.stagger > 1 and e.charge == 0 and a.interrupts == 1,"interrupt counted once")
	check(a.pulses == 0 and a.best_chain == 1,"three needles on one enemy do not trigger pulse")
	a.start()
	check(a.best_chain == 0 and a.interrupts == 0 and a.marks.is_empty(),"reset combat effects")

func test_mutations():
	a.enemies.clear()
	a.pick(8)
	a.pick(9)
	for x in [710,770,830]:
		a.spawn(Arena.Kind.CRAWLER)
		a.enemies.back().pos = Vector2(x,360)
	a.shoot()
	a.needles[0].pos = Vector2(900,360)
	a.recall()
	for i in 30:
		a.move_needles(.01)
	check(a.pulses == 1 and a.kills == 2 and a.enemies.size() == 1,"paired nerve and discharge combo")
	a.start()
	check(a.threshold == 3 and not a.discharge,"mutation reset")
