extends RefCounted

static var path := "user://score.cfg"
const COLORS := [Color("32f6ff"), Color("bd83ff"), Color("baff52"), Color("ff78bb")]
const PAINTS := ["ARCTIC", "ULTRAVIOLET", "VOLT", "BUBBLEGUM"]
const COST := [0, 5, 12, 20]

var best := 0
var wallet := 0
var owned := 1
var paint := 0
var saved := true

func _init() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) == OK:
		best = cfg.get_value("race","best",0)
		wallet = cfg.get_value("race","wallet",0)
		owned = cfg.get_value("race","owned",1)
		paint = clampi(cfg.get_value("race","paint",0),0,COLORS.size()-1)

func owns(index: int) -> bool:
	return bool(owned & (1 << index))

func equip(index: int) -> void:
	if not owns(index):
		if wallet < COST[index]:
			return
		wallet -= COST[index]
		owned |= 1 << index
	paint = index
	store()

func store() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("race","best",best)
	cfg.set_value("race","wallet",wallet)
	cfg.set_value("race","owned",owned)
	cfg.set_value("race","paint",paint)
	saved = cfg.save(path) == OK
