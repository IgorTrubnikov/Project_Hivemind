extends RefCounted

enum { NERVE, HEART, BONE }
const NAMES := ["Синапс", "Симбионт", "Химера"]
const COLORS := [Color("72ffda"), Color("ff7989"), Color("cd9dff")]
const BONUS := ["Радиус резонанса +80", "+1 ОЗ за 18 убийств", "Урон возврата +30%"]
const BRANCH := [BONE, HEART, NERVE, HEART, BONE, NERVE, HEART, BONE, NERVE, NERVE]

var ranks := [0,0,0]
var inventory := {}
var form := -1
var blood := 0

func acquire(id: int):
	inventory[id] = inventory.get(id,0)+1
	var branch: int = BRANCH[id]
	ranks[branch] += 1
	# Most recent pick breaks ties between branches.
	if ranks[branch] >= 2 and ranks[branch] == ranks.max():
		form = branch

func pulse_radius() -> float:
	return 235.0 if form == NERVE else 155.0

func return_multiplier() -> float:
	return 1.3 if form == BONE else 1.0

func feeds() -> bool:
	if form != HEART:
		return false
	blood = (blood+1)%18
	return blood == 0
