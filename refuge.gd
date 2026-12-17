extends RefCounted

const Seals := preload("res://seals.gd")
const REFUSE := Rect2(235,555,810,54)
const MODE := Rect2(459,625,362,46)
const BACK := Rect2(471,631,338,48)
const STATIONS := [["Торговец","1   /   МАСТЕРСКАЯ"],["Шлюз","ENTER   /   В БОЙ"],["Летопись","3   /   АРХИВ"]]
var whisper := "Подними янтарь с павших. Торговец знает ему цену."
var message := ""
var until := .0
var selected := -1

func spot(i: int) -> Rect2:
	return Rect2(51+i*429,204,320,401)

func slot(i: int) -> Rect2:
	return Rect2(68+(i%3)*387,161+floori(i/3.0)*215,369,198)

func input(g,key: int,click: bool):
	var mouse: Vector2 = g.get_local_mouse_position()
	if g.mode==g.Mode.HUB:
		if key==KEY_ESCAPE:
			g.mode = g.Mode.TITLE
		elif key==KEY_TAB or (click and MODE.has_point(mouse)):
			g.quick = not g.quick
		else:
			for i in 3:
				if key==KEY_1+i or (key==KEY_ENTER and i==1) or (click and spot(i).has_point(mouse)):
					g.mode = [g.Mode.SHOP,g.Mode.ARMORY,g.Mode.ARCHIVE][i]
					selected = -1
					until = 0
					g.audio.play("harvest")
					return
		return
	if key==KEY_ESCAPE or (click and BACK.has_point(mouse)):
		g.mode = g.Mode.HUB
		return
	for i in g.Campaign.SHOP.size():
		if key==KEY_1+i or (click and slot(i).has_point(mouse)) or (key==KEY_ENTER and selected==i):
			until = g.clock+2.6
			if g.campaign.owns(i):
				message = "Уже установлено"
			elif g.campaign.balance<g.Campaign.SHOP[i][1]:
				message = "Не хватает янтаря"
			elif selected!=i:
				selected = i
				message = "Подтверди покупку повторным нажатием или Enter"
				return
			elif g.campaign.buy(i):
				g.audio.play("grow")
				message = g.Campaign.SHOP[i][0]+"   /   Установлено навсегда"
			selected = -1
			return

func relic(g,id: int,center: Vector2,size: float):
	Seals.draw(g,id,center,size)

func draw(g):
	g.backdrop()
	var mouse: Vector2 = g.get_local_mouse_position()
	if g.mode==g.Mode.SHOP:
		g.draw_rect(Rect2(0,0,1280,720),Color("06060bec"))
		g.serif("Мастерская",640,81,46)
		g.rule(640,103,222)
		g.label_at("Постоянные улучшения для всех забегов",640,135,16,g.DIM,true)
		for i in g.Campaign.SHOP.size():
			var box := slot(i)
			var x := box.position.x
			var y := box.position.y
			var item: Array = g.Campaign.SHOP[i]
			var owned: bool = g.campaign.owns(i)
			var hot: bool = box.has_point(mouse) or selected==i
			var c: Color = g.MINT if owned else g.GOLD
			g.draw_rect(box,Color("261f1a") if hot else Color("101114ee"))
			g.draw_rect(box,Color(c,1 if hot else .42),false,2 if hot else 1)
			g.label_at("0%d"%(i+1),x+15,y+25,13,c)
			g.glow(Vector2(x+72,y+92),77,Color(c,.16))
			relic(g,item[2],Vector2(x+73,y+96),122)
			g.serif(item[0],x+145,y+55,22,g.BONE,false)
			g.label_at(item[3],x+145,y+95,15,g.BONE)
			g.label_at(item[4],x+145,y+119,15,g.BONE)
			g.label_at("УСТАНОВЛЕНО" if owned else (("КУПИТЬ    " if selected==i else "")+"Янтарь   %d"%item[1]),x+145,y+168,15,c)
		g.label_at(message if g.clock<until or selected!=-1 else "1 - 6    Выбор     /     Enter    Купить",640,614,16,g.GOLD,true)
		g.draw_rect(BACK,Color("0a0a0c"))
		g.draw_rect(BACK,g.GOLD,false,1)
		g.label_at("ESC    /    В убежище",640,662,16,g.BONE,true)
	else:
		g.serif("Убежище",640,70,42)
		g.rule(640,92,183)
		g.draw_rect(Rect2(296,104,688,38),Color("0b0909bc"))
		g.label_at(whisper,640,129,16,g.BONE,true)
		g.label_at("ESC    /    В меню",45,56,14,g.DIM)
		for i in 3:
			var rect := spot(i)
			var x := rect.get_center().x
			var hot: bool = rect.has_point(mouse)
			var c: Color = g.GOLD if i!=2 else g.MINT
			var tab := Rect2(x-127,531,254,74)
			g.draw_rect(tab,Color("312418ee") if hot else Color("040708de"))
			g.rule(x,531,127,c if hot else Color(c,.65))
			g.serif(STATIONS[i][0],x,565,27)
			g.label_at(STATIONS[i][1],x,591,13,c,true)
		g.draw_rect(MODE,Color("09090be9"))
		g.draw_rect(MODE,g.GOLD if MODE.has_point(mouse) else Color("65513e"),false,1)
		g.label_at("TAB     "+("Блиц    /    1 босс" if g.quick else "Погружение    /    2 босса"),640,654,16,g.GOLD,true)
	g.draw_rect(Rect2(1012,23,232,51),Color("0b0909da"))
	g.label_at("ЯНТАРЬ    /    %d"%g.campaign.balance,1128,55,17,g.GOLD,true)

func cards(g):
	var bond: int = g.rig.bond
	g.serif("Цена связи",640,94,46)
	g.rule(640,118,212)
	g.label_at("%s     /     Связь  %d%%     /     Уровень  %d"%[g.rig.path(),bond,g.level],640,149,18,g.GOLD,true)
	g.label_at("Человек    ·    Верни 5 игл для ускорения модулей    ·    +50% янтаря за победу" if bond==0 else "Две мутации одной ветви открывают форму. При равенстве побеждает последняя.",640,181,16,g.BONE,true)
	for i in 3:
		var box: Rect2 = g.card_rect(i)
		var x := box.get_center().x
		var id: int = g.choices[i]
		var human: bool = id>=g.Arsenal.FIRST
		var index: int = id-g.Arsenal.FIRST if human else g.Evolution.BRANCH[id]
		var c: Color = g.GOLD if human else g.Evolution.COLORS[index]
		var hover := box.has_point(g.get_local_mouse_position())
		var data: Array = g.Arsenal.TECH[index] if human else g.MUTATIONS[id]
		var rank: int = g.rig.rank[index] if human else g.evolution.ranks[index]
		g.draw_rect(box,Color("0c0f10"))
		g.draw_rect(box,Color(c,.088 if hover else .014))
		g.draw_rect(box,c if hover else Color(c,.55),false,2 if hover else 1)
		g.label_at("0%d"%(i+1),x-139,237,15,c)
		g.label_at("ТЕХНИКА" if human else "УЛЕЙ    +%d%%"%mini(20,100-bond),x,239,15,c,true)
		g.glow(Vector2(x,309),90,Color(c,.09))
		relic(g,index if human else 6+index,Vector2(x,309),123)
		g.label_at(("Модуль" if human else g.Evolution.NAMES[index])+"    %d  >  %d"%[rank,rank+1],x,391,15,c,true)
		g.serif(data[0],x,431,23)
		g.label_at(data[1],x,467,16,g.BONE,true)
		var detail: String = data[2] if human else "Форма   ·   "+g.Evolution.BONUS[index]
		if human and index<2 and rank:
			detail = "+16 урона луча" if index==0 else "+26 урона и больше радиус"
		g.label_at(detail,x,502,14,c,true)
	g.label_at("Улей     /     20%   Быстрый заряд E        60%   Лечение за 14 убийств        100%   Одно возрождение",640,570,16,g.BONE,true)
