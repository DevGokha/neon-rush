extends Node2D

enum Mode { MENU, RACING, PAUSED, CRASH }
const CYAN := Color("32f6ff")
const PINK := Color("ff3381")
const DARK := Color("090c27")
const WHITE := Color("f4faff")
const FONT := preload("res://fonts/Exo.ttf")
const CITY := preload("res://City.gd")
const PLAYER := preload("res://cars/cyan.png")
const RED := preload("res://cars/red.png")
const AMBER := preload("res://cars/amber.png")
const INTERVALS := [1.5,1.2,1.0,.85,.7,.6]
const BUTTON := Rect2(99,618,282,72)
const PAUSE := Rect2(387,10,64,64)
var mode := Mode.MENU
var car_x := 190.0
var tilt := 0.0
var elapsed := 0.0
var metres := 0.0
var offset := 0.0
var next_wave := 2.0
var traffic: Array[Vector2] = []
var best := 0
var held := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	var city := CITY.new()
	city.show_behind_parent = true
	add_child(city)
	get_viewport().size_changed.connect(layout)
	layout()
	var save := ConfigFile.new()
	if save.load("user://score.cfg") == OK:
		best = save.get_value("race","best",0)

func layout() -> void:
	position = (get_viewport_rect().size - Vector2(480,800))*.5
	queue_redraw()

func start() -> void:
	elapsed = 0
	metres = 0
	car_x = 190
	tilt = 0
	next_wave = 2
	traffic.clear()
	held.clear()
	mode = Mode.RACING
	queue_redraw()

func pause_run() -> void:
	held.clear()
	mode = Mode.PAUSED if mode == Mode.RACING else Mode.RACING
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.RACING:
		pause_run()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and mode in [Mode.RACING,Mode.PAUSED]:
			pause_run()
		elif event.keycode in [KEY_ENTER,KEY_SPACE,KEY_R] and mode != Mode.RACING:
			if mode == Mode.PAUSED:
				pause_run()
			else:
				start()
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var id: int = event.index if event is InputEventScreenTouch else -1
		var p: Vector2 = event.position-position
		if not event.pressed:
			held.erase(id)
		elif mode == Mode.RACING:
			if PAUSE.has_point(p):
				pause_run()
			else:
				held[id] = signf(p.x-240)
		elif BUTTON.has_point(p):
			if mode == Mode.PAUSED:
				pause_run()
			else:
				start()

func finish() -> void:
	mode = Mode.CRASH
	if int(metres)>best:
		best = int(metres)
		var save := ConfigFile.new()
		save.set_value("race","best",best)
		save.save("user://score.cfg")

func _physics_process(delta: float) -> void:
	if mode != Mode.RACING:
		return
	var axis := Input.get_axis("ui_left","ui_right")
	axis += int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
	for direction in held.values():
		axis += direction
	var previous_x := car_x
	car_x = clampf(car_x+clampf(axis,-1,1)*300*delta,64,416)
	tilt = move_toward(tilt, signf(car_x-previous_x)*.09, delta*.75)
	elapsed += delta
	var stage := mini(4,int(elapsed/30)) if elapsed<180 else 5
	var step := (250+stage*50)*delta
	offset = fmod(offset+step,80)
	metres += step*.1
	next_wave -= delta
	if next_wave <= 0:
		# Single-car waves always leave at least three lanes open.
		traffic.append(Vector2(90+100*rng.randi_range(0,3),-60))
		next_wave += INTERVALS[stage]
	for i in range(traffic.size()-1,-1,-1):
		traffic[i].y += step
		var gap := (traffic[i]-Vector2(car_x,692)).abs()
		if gap.x<40 and gap.y<76:
			finish()
			break
		if traffic[i].y>860:
			traffic.remove_at(i)
	queue_redraw()

func box(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func label(s: String,y: float,size: int,c: Color=WHITE,x: float=240) -> void:
	draw_string(FONT,Vector2(x-FONT.get_string_size(s,0,-1,size).x*.5,y),s,0,-1,size,c)

func poly(points: Array,c: Color) -> void:
	var vertices := PackedVector2Array()
	for i in range(0,points.size(),2):
		vertices.append(Vector2(points[i],points[i+1]))
	draw_colored_polygon(vertices,c)

func hero() -> void:
	draw_set_transform(Vector2(240,480))
	for i in 16:
		draw_set_transform(Vector2(240,519),0,Vector2(1,.14))
		draw_circle(Vector2.ZERO,180-i*6,Color("00faff12"))
	draw_set_transform(Vector2(240,480))
	for side in [-1,1]:
		draw_set_transform(Vector2(240,480),0,Vector2(side,1))
		box(90,0,44,42,Color.BLACK)
		poly([0,-79,68,-76,84,-69,111,-31,132,-24,142,-7,136,26,92,34,0,34],CYAN)
		poly([0,-74,67,-71,78,-66,103,-32,0,-32],DARK)
		poly([0,-69,64,-66,88,-39,0,-39],Color("1c3763"))
		poly([24,-68,57,-66,78,-40,64,-40],Color("38658e"))
		poly([104,-37,122,-50,141,-48,137,-39],CYAN)
		poly([0,-30,102,-30,135,-19,0,-19],Color("0286ae"))
		poly([0,-15,140,-15,136,12,0,14],DARK)
		poly([0,19,132,13,131,23,89,33,0,33],Color("07375d"))
		poly([0,22,85,20,76,34,0,34],DARK)
		box(25,-10,105,14,PINK)
		box(28,-8,99,4,Color("ffdbdb"))
		for x in [85,94,103]:
			box(x,-10,4,14,DARK)
		box(1,-5,12,3,CYAN)
		box(94,20,20,6,Color.BLACK)
		box(0,11,26,12,WHITE)
		box(0,-36,134,5,DARK)
		box(0,-38,134,2,WHITE)
	draw_set_transform(Vector2.ZERO)
	label("RUSH",501,10,DARK)

func menu() -> void:
	label("N E O N    C I T Y     /     0 1",51,16,CYAN)
	for i in range(9,-1,-1):
		label("NEON",150+i,110,WHITE if i==0 else Color("5141aa"))
		label("RUSH",237+i,116,CYAN if i==0 else Color("006393"))
	hero()
	label("BEST    %06d"%best,587,23)
	button("PLAY")
	label("A / D    ·    ARROW KEYS    ·    HOLD LEFT OR RIGHT",741,15,Color("b5bfed"))

func button(title: String) -> void:
	poly([110,625,381,625,370,697,99,697],Color("056b99"))
	poly([110,618,381,618,370,690,99,690],CYAN)
	poly([131,644,146,654,131,664],DARK)
	label(title,666,34,DARK)

func car(p: Vector2, sprite: Texture2D, angle: float = 0.0) -> void:
	# Only the artwork turns. Collision checks stay in road coordinates.
	draw_set_transform(p,angle)
	var rect := Rect2(-28,-48,56,96)
	draw_texture_rect(sprite,Rect2(-26,-43,56,96),false,Color(0,0,.05,.72))
	if sprite == PLAYER:
		for i in range(6):
			draw_set_transform(p,angle,Vector2(1,1.65))
			draw_circle(Vector2.ZERO,34-i*2,Color(0,.88,1,.055))
		draw_set_transform(p,angle)
		for side in [-1,1]:
			for i in range(5):
				var w := 19-i*3
				var x: int = side*13
				poly([x-5,-36,x-w,-109,x+w,-109,x+5,-36],Color(.45,.92,1,.032))
	draw_texture_rect(sprite,rect,false)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if mode == Mode.MENU:
		menu()
		return
	box(-5,-1000,490,2800,Color("08091f"))
	box(40,-1000,400,2800,Color("171b39"))
	for x in [140,240,340]:
		for i in range(-12,22):
			box(x-2,i*80+offset,4,36,Color("737da2"))
	for x in [38,438]:
		box(x,-1000,4,2800,CYAN)
		for i in range(-12,22):
			box(x-7,i*80+offset,18,32,PINK)
	for p in traffic:
		car(p,AMBER if p.x<240 else RED)
	car(Vector2(car_x,692),PLAYER,tilt)
	box(0,0,480,82,DARK)
	label("DISTANCE",29,14,CYAN,105)
	label("%d M"%int(metres),62,26,WHITE,105)
	label("SCORE",29,14,CYAN,280)
	label("%06d"%int(metres),62,26,WHITE,280)
	for x in [409,422]:
		box(x,29,7,24,WHITE)
	if mode != Mode.RACING:
		box(0,0,480,800,Color("090923d5"))
		label("PAUSED" if mode==Mode.PAUSED else "CRASH!",330,82,PINK)
		label("%d M    /    %d PTS"%[int(metres),int(metres)],402,31)
		label("BEST    %06d"%best,452,24,CYAN)
		button("RESUME" if mode==Mode.PAUSED else "RETRY")
