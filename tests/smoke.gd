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
	a.quick = true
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
	simulate(12000)
	a.quick = false
	seed(77)
	simulate(49000)
	test_evolution()
	test_waves()
	a.quick = true
	test_reaper()
	test_mutations()
	test_new_systems()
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
	check(a.pulses == 1 and a.kills == 3 and a.enemies.is_empty(),"Synapse extends paired nerve and discharge to third target")
	a.start()
	check(a.threshold == 3 and not a.discharge,"mutation reset")

func simulate(steps: int):
	a.start()
	var saw_pick := false
	var saw_cocoon := false
	for i in steps:
		if a.mode == Arena.Mode.COCOON:
			saw_cocoon = true
			a.enter_temple(2)
		if a.energy>=100:
			a.awaken()
		if a.nova>0 and a.nova<.18 and a.dash_cd<=0:
			a.dash(a.pos.direction_to(Arena.CENTER))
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
	print("Simulation t=",a.elapsed, " form=",a.evolution.form," elites=",a.elites_killed," kills=",a.kills," hp=",a.hp," mode=",a.mode)
	check(saw_pick and a.level>=2,"upgrade during simulation")
	check(a.mode == Arena.Mode.WON, "full simulation victory")
	if not a.quick:
		check(saw_cocoon and a.second and a.boss_kills==4, "two chapters and all three voices")


func test_evolution():
	a.start()
	a.pick(0)
	check(a.player_sprite() == 0,"one mutation leaves base form")
	a.pick(4)
	check(a.player_sprite() == 7 and a.evolution.return_multiplier() == 1.3,"Chimera boosts return")
	a.pick(1)
	a.pick(6)
	check(a.player_sprite() == 6 and a.evolution.return_multiplier() == 1,"latest leading branch replaces passive")
	a.hp = 2
	for i in 18:
		a.spawn(Arena.Kind.CRAWLER)
		a.hit(a.enemies.back(),100)
	check(a.hp == 3,"Symbiote heals on 18th kill")
	a.pick(2)
	a.pick(5)
	check(a.player_sprite() == 5 and a.evolution.pulse_radius() == 235,"Synapse increases pulse radius")
	a.start()
	check(a.player_sprite() == 0 and a.evolution.inventory.is_empty(),"evolution resets")

func test_waves():
	a.enemies.clear()
	a.hp = 3
	a.elapsed = 36
	a.direct_encounter(.01)
	a.direct_encounter(.01)
	check(a.waves.index == 1 and a.hp == 4,"wave heals exactly once")
	a.elapsed = 44
	a.direct_encounter(.01)
	a.direct_encounter(.01)
	check(a.enemies.size() == 1 and a.enemies[0].elite,"single elite per wave")
	var eye := a.enemies[0]
	eye.cooldown = 0
	a.move_enemies(.01)
	check(a.bullets.size() == 14,"elite eye ring")
	a.hit(eye,900)
	check(a.elites_killed == 1 and a.xp == 7 and a.hp == 5,"elite reward")
	a.elapsed = 80
	a.direct_encounter(.01)
	var elite := a.enemies[0]
	elite.pos = a.pos+Vector2(260,0)
	elite.cooldown = 0
	for i in 130:
		a.move_enemies(.01)
	check(elite.elite and elite.kind == Arena.Kind.REAPER and a.bullets.size() == 7,"cleaver counter volley")
	a.elapsed = 179.99
	a.direct_encounter(.01)
	check(a.waves.index == 4 and not a.nurse,"five waves before boss")
	a.elapsed = 180
	a.direct_encounter(.01)
	check(a.nurse and a.nurse.max_hp == 6000 and a.bullets.is_empty(),"long mode boss transition")
	a.start()
	a.enemies.clear()
	a.spawn(Arena.Kind.REAPER,true)
	var cleaver := a.enemies[0]
	cleaver.pos = a.pos+Vector2(220,0)
	cleaver.cooldown = 0
	a.move_enemies(.01)
	a.shoot()
	a.needles[0].pos = cleaver.pos
	a.recall()
	a.move_needles(.01)
	for i in 130:
		a.move_enemies(.01)
	check(a.interrupts == 1 and a.bullets.is_empty(),"interruption cancels elite counter volley")

func test_new_systems():
	a.cast_type = 1
	a.start()
	a.shoot()
	check(a.needles.size()==5 and a.capacity==25 and a.needles.front().dir != a.needles.back().dir,"fan attack")
	a.cast_type = 2
	a.start()
	a.enemies.clear()
	a.aim = Vector2.RIGHT
	a.shoot()
	var needle: Arena.Needle = a.needles.front()
	for i in 232:
		a.move_needles(.01)
	check(needle.dir.x>0 and needle.boost==2 and needle.bounces==0,"two banks double Echo damage")
	a.cast_type = 0
	a.quick = false
	a.start()
	a.elapsed = 2.1
	a.tick(.01,Vector2.ZERO,a.pos,false)
	check(a.cysts.size()==1,"cyst spawns")
	var cyst := a.cysts[0]
	a.enemies[0].pos = cyst.pos+Vector2.DOWN*70
	a.shoot()
	needle = a.needles.front()
	needle.pos = cyst.pos
	a.crack_cyst(needle)
	a.crack_cyst(needle)
	check(cyst.hp==20,"one hit per pass through cyst")
	a.recall()
	a.crack_cyst(needle)
	check(a.energy==25 and a.cysts.is_empty() and a.kills==1,"return detonates cyst and charges skill")
	a.awaken()
	check(a.frenzy==0,"insufficient charge")
	a.choices = range(10)
	var remaining := a.campaign.rerolls
	a.reroll()
	check(a.choices.slice(0,3).min()>=3 and a.campaign.rerolls==remaining-1,"reroll replaces the full hand")
	a.pick(3)
	a.pick(1)
	a.enter_temple(0)
	check(a.hp==10 and a.capacity==22 and a.evolution.form==1 and a.enemies.is_empty(),"graft preserves mutations")
	a.spawn(Arena.Kind.CRAWLER)
	a.enemies[0].pos = a.pos
	a.dash(Vector2.RIGHT)
	check(a.enemies.is_empty(),"spine graft dash")
	a.start()
	a.enter_temple(1)
	for i in 10:
		a.bullets.append({"p":a.pos+Vector2(i,0),"v":Vector2.ZERO})
	for i in 3:
		a.shoot()
	a.recall()
	check(a.bullets.size()==2,"mirror graft clears eight nearest bullets")
	a.start()
	a.enter_temple(2)
	a.hp = 2
	a.energy = 100
	a.awaken()
	check(a.hp==5 and a.max_hp==12 and a.frenzy==5 and a.energy==0,"blood graft awakening")
	a.chapter_clock = 120
	a.temple(.01)
	a.move_enemies(.01)
	check(a.enemies.size()==3 and a.voice_alive(0) and a.voice_alive(1) and a.voice_alive(2),"three choir voices")
	a.choir_clock = .75
	a.temple(.01)
	check(a.bullets.size()==24,"alto ring and soprano fan")
	a.hit(a.enemies[0],5000)
	a.choir_clock = 1.5
	a.temple(.01)
	check(a.bullets.size()==5 and a.nova>0 and not a.voice_alive(0),"fan and bass warning after alto death")
	a.hit(a.enemies.back(),5000)
	check(a.nova<0 and not a.voice_alive(2),"silence bass cancels hazard")
	a.hit(a.enemies.front(),5000)
	a.tick(.01,Vector2.ZERO,a.pos,false)
	check(a.mode==Arena.Mode.WON and a.campaign.cleared[0],"victory seal")
	a.start()
	check(a.campaign.rerolls==2 and not a.second and a.graft==-1 and a.energy==0,"new run keeps only meta progress")
	for point in [Arena.CENTER,Arena.FIELD.position,Arena.FIELD.end]:
		var projected := a.stage.screen(point)
		check(a.stage.ground(projected).distance_to(point)<.05,"camera picking "+str(point))
	var temp := FileAccess.create_temp(FileAccess.READ_WRITE,"hive","cfg",false)
	var record := Arena.Campaign.new()
	record.load_progress(temp.get_path())
	record.record(172,2,true)
	record.record(77,1,false)
	var reload := Arena.Campaign.new()
	reload.load_progress(temp.get_path())
	check(reload.wins==1 and reload.cleared==[false,false,true] and reload.best==172,"seal and record survive reload")
	a.enter_temple(0)
	a.chapter_clock = 3
	a.spawn_cd = 3.5
	a.temple(.01)
	var cantor := a.enemies[0]
	cantor.cooldown = 0
	a.move_enemies(.01)
	check(cantor.kind==Arena.Kind.CANTOR and cantor.charge>0,"cantor locks a target")
	a.shoot()
	a.needles[0].pos = cantor.pos
	a.recall()
	a.move_needles(.01)
	for i in 105:
		a.move_enemies(.01)
	check(a.bullets.is_empty(),"recall interrupts cantor")
	cantor.cooldown = 0
	for i in 105:
		a.move_enemies(.01)
	check(a.bullets.size()==7,"uninterrupted cantor fires seven shots")
