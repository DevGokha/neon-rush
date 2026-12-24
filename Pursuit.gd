extends RefCounted

enum Kind { ENDLESS, CHASE, RIVAL }
const NAMES := ["ENDLESS","CHASE","RIVAL"]
const HINT := ["DODGE TRAFFIC","EVADE POLICE FOR 35 S","BEAT THE AI TO 600 M"]
var kind := Kind.ENDLESS
var police_x := 290.0
var heat := 0.0
var rival_x := 290.0
var target := 290.0
var distance := 0.0
var think := 0.0
var result := ""

func reset() -> void:
	police_x = 290
	heat = 0
	rival_x = 290
	target = 290
	distance = 0
	think = 0
	result = ""

func rival_y(metres: float) -> float:
	return 692+(metres-distance)*10

func update(delta: float, elapsed: float, metres: float, x: float, boost: bool, cars: Array[Vector2]) -> bool:
	if kind == Kind.CHASE:
		police_x = move_toward(police_x,x,delta*(98+elapsed*1.4))
		var change := -42 if boost else (28 if absf(police_x-x)<50 else -16)
		heat = clampf(heat+change*delta,0,100)
		if heat>=100:
			result = "BUSTED"
		elif elapsed>=35:
			result = "ESCAPED"
	elif kind == Kind.RIVAL:
		# The rival is a non-contact ghost. Replan with a cost for crossing lanes.
		think -= delta
		var y := rival_y(metres)
		if think<=0:
			think = .18
			var best := INF
			for lane in [90,190,290,390]:
				var cost := absf(lane-rival_x)
				for car in cars:
					if car.x==lane and car.y>y-265 and car.y<y+74:
						cost += 500
				if cost<best:
					best = cost
					target = lane
		rival_x = move_toward(rival_x,target,215*delta)
		var speed := 27.0
		for car in cars:
			if absf(car.x-rival_x)<46 and car.y>y-130 and car.y<y+60:
				speed = 14.0
		distance += speed*delta
		if metres>=600 or distance>=600:
			result = "VICTORY" if metres>=distance else "OUTRUN"
	return not result.is_empty()
