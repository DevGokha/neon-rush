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

const FIELDS := ["best","wallet","owned","paint","xp","day","daily","awards","runs"]
const GOALS := ["Drive 600 m", "Collect 6 coins", "Pass 12 cars"]
const TARGETS := [600,6,12]
const BADGES := ["Finish a run","Make a close pass","Use nitro","Escape the police","Beat a rival"]
var xp := 0
var day := 0
var daily := 0
var awards := 0
var runs := 0
var driver := ""
var bonus := 0

func _init() -> void:
	var cfg := ConfigFile.new()
	var data := {}
	var import_guest := false
	if OS.has_feature("web"):
		var cloud = JSON.parse_string(JavaScriptBridge.get_interface("window").driverJSON())
		if cloud is Dictionary:
			driver = cloud.name
			data = cloud.data
			import_guest = cloud.get("importGuest",false)
	if (driver.is_empty() or import_guest) and cfg.load(path)==OK:
		for key in FIELDS:
			data[key] = cfg.get_value("race",key,get(key))
	for key in FIELDS:
		set(key,int(data.get(key,get(key))))
	paint = clampi(paint,0,COLORS.size()-1)
	refresh_day()
	if import_guest:
		store()

func refresh_day(today := int(Time.get_unix_time_from_system()/86400)) -> void:
	if day != today:
		day = today
		daily = 0

func level() -> int:
	return 1+int(xp/500)

func reward(distance: int, coins: int, passes: int, close: int, used: bool, escaped: bool, won: bool) -> void:
	refresh_day()
	runs += 1
	var id := day%3
	var target: int = TARGETS[id]
	var old := daily
	daily = mini(target,daily+int([distance,coins,passes+close][id]))
	bonus = 200 if old<target and daily==target else 0
	var flags := [true,close>0,used,escaped,won]
	for i in flags.size():
		if flags[i] and not (awards & (1<<i)):
			awards |= 1<<i
			bonus += 50
	xp += distance+bonus

func snapshot() -> String:
	var data := {}
	for key in FIELDS:
		data[key] = get(key)
	return JSON.stringify(data)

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
	if not driver.is_empty():
		JavaScriptBridge.get_interface("window").saveRace(snapshot())
		return
	var cfg := ConfigFile.new()
	for key in FIELDS:
		cfg.set_value("race",key,get(key))
	saved = cfg.save(path) == OK
