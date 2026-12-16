extends RefCounted

# Each wave has a distinct spawn mix. Elite encounters start eight seconds in.
const DURATION := 36.0
const NAMES := ["Пробуждение", "Наблюдатели", "Охота", "Затмение", "Прорыв"]
const INTERVAL := [.98,.86,.67,.61,.47]
const EYES := [.10,.34,.09,.28,.16]
const REAPER_DELAY := [16,19,8,15,10]
const BOSS_TIME := DURATION * 5
var index := 0
var elite_spawned := false

func advance(time: float) -> bool:
	var current := mini(int(time/DURATION),NAMES.size()-1)
	if current == index:
		return false
	index = current
	elite_spawned = false
	return true

func local_time(time: float) -> float:
	return time - index*DURATION

func elite_due(time: float) -> bool:
	return index > 0 and not elite_spawned and local_time(time) >= 8

func remaining(time: float) -> int:
	return maxi(0,ceili(DURATION-local_time(time)))
