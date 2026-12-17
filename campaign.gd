extends RefCounted
# The first chapter retains its five encounters. The cathedral has a faster cadence.
const TEMPLE := ["Порог","Литания","Последний обряд"]
const NAMES := ["Иглы","Расплод","Эхо"]
const DETAILS := [
	["Точный поток","16 игл   /   точная очередь"],
	["Пять игл веером","25 игл   /   ближний бой"],
	["Два рикошета","Каждый отскок даёт +50% урона"]
]
const GRAFTS := [
	["Хребет мученика","Каждый рывок наносит 85 урона","в радиусе 175 от точки старта."],
	["Зеркальный глаз","Возврат трёх игл удаляет","ближайшие 8 пуль в радиусе 180."],
	["Кровь Кормилицы","Сразу +4 к максимуму здоровья.","Пробуждение лечит на 3 ОЗ."],
	["Сдвоенная шина","По уровню лазера и бомб","Без роста связи"]
]
const VOICES := ["Альт","Сопрано","Бас"]
const GLOW := [Color("ff695a"),Color("efaaff"),Color("66acff")]
var save_path := "user://hive.cfg"
var cleared := [false,false,false]
var best := 0
var wins := 0
var rerolls := 1
var enabled := true
var balance := 0
var purchases := 0
var human_wins := 0
var hive_wins := 0

enum { MAGNET, REPAIR, SUPPLY, OPTICS, MINES, BLOOD }
const SHOP := [
	["Сборщик",12,4,"Удваивает дальность","сбора янтаря."],
	["Медблок",20,5,"Лечит на 1 ОЗ при","разрушении нароста."],
	["Чёрный ящик",28,2,"Даёт ещё одну замену","карт в каждом забеге."],
	["Призма",38,0,"Лазер выжигает пули","на пути луча."],
	["Сапёр",42,1,"Рывок с бомбами роняет","мину на месте старта."],
	["Реликварий",50,7,"Каждая мутация даёт","ещё 25 заряда E."]
]

func owns(id: int) -> bool:
	return id>=0 and id<SHOP.size() and (purchases & (1<<id))!=0

func buy(id: int) -> bool:
	if id<0 or id>=SHOP.size() or owns(id) or balance<SHOP[id][1]:
		return false
	balance -= SHOP[id][1]
	purchases |= 1<<id
	save()
	return true

func load_progress(path := ""):
	if not path.is_empty():
		save_path = path
	enabled = not path.is_empty() or DisplayServer.get_name() != "headless"
	if not enabled:
		return
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return
	balance = config.get_value("refuge","amber",0)
	purchases = config.get_value("refuge","items",0)
	human_wins = config.get_value("refuge","human",0)
	hive_wins = config.get_value("refuge","hive",0)
	wins = config.get_value("record","wins",0)
	best = config.get_value("record","kills",0)
	for i in 3:
		cleared[i] = config.get_value("record","seal%d"%i,false)

func record(kills: int,weapon: int,full_clear: bool,amber := 0,bond := -1):
	balance += amber
	best = maxi(kills,best)
	if full_clear:
		wins += 1
		cleared[weapon] = true
		human_wins += int(bond==0)
		hive_wins += int(bond==100)
	save()

func save():
	if not enabled:
		return
	var config := ConfigFile.new()
	config.set_value("refuge","amber",balance)
	config.set_value("refuge","items",purchases)
	config.set_value("refuge","human",human_wins)
	config.set_value("refuge","hive",hive_wins)
	config.set_value("record","wins",wins)
	config.set_value("record","kills",best)
	for i in 3:
		config.set_value("record","seal%d"%i,cleared[i])
	if config.save(save_path) != OK:
		push_warning("Не удалось сохранить летопись")
