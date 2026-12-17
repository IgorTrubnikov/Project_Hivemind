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
	["Кровь Кормилицы","Сразу +4 к максимуму здоровья.","Пробуждение лечит на 3 ОЗ."]
]
const VOICES := ["Альт","Сопрано","Бас"]
const GLOW := [Color("ff695a"),Color("efaaff"),Color("66acff")]
var save_path := "user://hive.cfg"
var cleared := [false,false,false]
var best := 0
var wins := 0
var rerolls := 1
var enabled := true

func load_progress(path := ""):
	if not path.is_empty():
		save_path = path
	enabled = not path.is_empty() or DisplayServer.get_name() != "headless"
	if not enabled:
		return
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return
	wins = config.get_value("record","wins",0)
	best = config.get_value("record","kills",0)
	for i in 3:
		cleared[i] = config.get_value("record","seal%d"%i,false)

func record(kills: int,weapon: int,full_clear: bool):
	best = maxi(kills,best)
	if full_clear:
		wins += 1
		cleared[weapon] = true
	if not enabled:
		return
	var config := ConfigFile.new()
	config.set_value("record","wins",wins)
	config.set_value("record","kills",best)
	for i in 3:
		config.set_value("record","seal%d"%i,cleared[i])
	if config.save(save_path) != OK:
		push_warning("Не удалось сохранить летопись")
