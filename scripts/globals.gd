extends Node
const MAX_MANA = 100
const MANA_REGEN_PER_SEC = 2
signal mana_changed

var mana: float = MAX_MANA:
	set(value):
		mana = clampf(value, 0.0, MAX_MANA)
		mana_changed.emit(mana, MAX_MANA)
		
	
func _spend_mana(cost:float) -> bool:
	if mana < cost:
		return false
	mana-= cost
	return true


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _reset(starting_mana: float = 100):
	mana = starting_mana

func _process(delta: float) -> void:
	if mana < MAX_MANA:
		mana += MANA_REGEN_PER_SEC * delta
