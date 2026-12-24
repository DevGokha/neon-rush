extends Node2D

enum Mode { MENU, RACING, PAUSED, CRASH, GARAGE, MISSIONS }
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
const GOLD := Color("ffcf58")
const SUB := Color("c1c9ef")
const SECONDARY := Rect2(98,704,284,54)
const PROFILE := preload("res://Profile.gd")
var profile := PROFILE.new()
var best: int:
	get: return profile.best
var selection := 0
var paints: Array[Texture2D] = [PLAYER]
var highway := ColorRect.new()
var asphalt := ShaderMaterial.new()
var pickups: Array[Vector2] = []
var shields: Array[Vector2] = []
var wave := 0
var coins := 0
var overtakes := 0
var close_calls := 0
var shield := 0.0
var message := ""
var notice := 0.0
var record := false
var held := {}
var rng := RandomNumberGenerator.new()

var city := CITY.new()
var hud_shift := Vector2.ZERO

const RULES := preload("res://Pursuit.gd")
const TRACKS := ["NEON CITY","CANYON","TIDAL BAY"]
const BOOST := Rect2(148,744,184,52)
var rules := RULES.new()
var district := 0
var nitro := 0.0
var charge := 100.0
var used := false
var muted := false
var soundtrack := AudioStreamPlayer.new()
var motor := AudioStreamPlayer.new()

var touch_ui := false
var steering: JavaScriptObject
var tilt_enabled := false
const STEERING_BUTTON := Rect2(120,25,240,56)
var entry := 0.0
var player_y: float:
	get: return 605.0 if rules.kind==RULES.Kind.CHASE else 692.0

func sound() -> void:
	if DisplayServer.get_name()=="headless":
		return
	if not muted and not soundtrack.playing:
		soundtrack.play()
	if not muted and mode==Mode.RACING:
		if not motor.playing:
			motor.play()
	else:
		motor.stop()
	if muted:
		soundtrack.stop()
	soundtrack.volume_db = -11 if mode==Mode.RACING else -17

func boost() -> void:
	if mode==Mode.RACING and charge>=100 and nitro<=0:
		charge = 0
		nitro = 2.5
		used = true
		feedback("NITRO")

func missions() -> void:
	profile.refresh_day()
	mode = Mode.MISSIONS
	queue_redraw()

func menu_tap(p: Vector2) -> void:
	var header := p-hud_shift*.7
	if header.y>=0 and header.y<68:
		if p.x<174:
			if OS.has_feature("web"):
				JavaScriptBridge.get_interface("window").showDriver(profile.snapshot())
			else:
				missions()
		elif p.x>390:
			muted = not muted
			sound()
		else:
			missions()
	elif p.y>542 and p.y<611:
		if p.x<240:
			district = (district+1)%TRACKS.size()
		else:
			rules.kind = (rules.kind+1)%3
	elif p.y>=700 and p.y<=766:
		if touch_ui and p.x>=172 and p.x<308:
			steering.open()
		elif p.x<240:
			garage()
		else:
			missions()
	queue_redraw()

func _ready() -> void:
	soundtrack.stream = preload("res://audio/night.ogg")
	motor.stream = preload("res://audio/engine.ogg")
	motor.volume_db = -2
	add_child(soundtrack)
	add_child(motor)
	if OS.has_feature("web"):
		touch_ui = JavaScriptBridge.get_interface("window").isRushMobile()
		steering = JavaScriptBridge.get_interface("window").rushSteering
		touch_ui = touch_ui and steering != null
		JavaScriptBridge.get_interface("window").rushReady()
	else:
		entry = 1.0
		create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_method(animate_entry,1.0,0.0,1.1)
	city.show_behind_parent = true
	add_child(city)
	asphalt.shader = preload("res://Highway.gdshader")
	highway.material = asphalt
	highway.mouse_filter = Control.MOUSE_FILTER_IGNORE
	highway.show_behind_parent = true
	highway.hide()
	add_child(highway)
	for color in PROFILE.COLORS.slice(1):
		var img := PLAYER.get_image()
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x,y)
				if c.g > c.r+.1 and c.b > c.r+.1 and c.g > .32:
					img.set_pixel(x,y,Color(color.lerp(Color.WHITE,c.r)*c.b,c.a))
		paints.append(ImageTexture.create_from_image(img))
	get_viewport().size_changed.connect(layout)
	layout()

func animate_entry(value: float) -> void:
	entry = value
	queue_redraw()

func layout() -> void:
	position = (get_viewport_rect().size - Vector2(480,800))*.5
	hud_shift.y = -minf(position.y,110)
	highway.position = -position
	highway.size = get_viewport_rect().size
	asphalt.set_shader_parameter("dimensions",highway.size)
	asphalt.set_shader_parameter("origin",position)
	queue_redraw()

func start() -> void:
	rules.reset()
	charge = 100
	nitro = 0
	used = false
	asphalt.set_shader_parameter("district",district)
	elapsed = 0
	metres = 0
	car_x = 190
	tilt = 0
	next_wave = 2
	wave = 0
	coins = 0
	overtakes = 0
	close_calls = 0
	shield = 0
	notice = 0
	offset = 0
	pickups.clear()
	shields.clear()
	city.hide()
	highway.show()
	asphalt.set_shader_parameter("travel",0.0)
	traffic.clear()
	held.clear()
	mode = Mode.RACING
	sound()
	queue_redraw()

func pause_run() -> void:
	held.clear()
	mode = Mode.PAUSED if mode == Mode.RACING else Mode.RACING
	sound()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode == Mode.RACING:
		pause_run()

func home() -> void:
	if mode == Mode.PAUSED:
		finish()
	mode = Mode.MENU
	highway.hide()
	city.show()
	queue_redraw()

func garage() -> void:
	mode = Mode.GARAGE
	selection = profile.paint
	queue_redraw()

func primary() -> void:
	match mode:
		Mode.MISSIONS: home()
		Mode.GARAGE:
			profile.equip(selection)
			queue_redraw()
		Mode.PAUSED: pause_run()
		Mode.CRASH, Mode.MENU: start()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_M:
			muted = not muted
			sound()
			queue_redraw()
			return
		if mode==Mode.RACING and event.keycode==KEY_SPACE:
			boost()
			return
		if mode==Mode.MENU:
			if event.keycode==KEY_T:
				menu_tap(Vector2(120,570))
			elif event.keycode==KEY_C:
				menu_tap(Vector2(350,570))
			elif event.keycode==KEY_L:
				missions()
		if event.keycode == KEY_ESCAPE:
			if mode in [Mode.RACING, Mode.PAUSED]:
				pause_run()
			else:
				home()
		elif event.keycode in [KEY_ENTER,KEY_SPACE,KEY_R]:
			primary()
		elif mode == Mode.MENU and event.keycode == KEY_G:
			garage()
		elif mode == Mode.GARAGE and event.keycode in [KEY_LEFT,KEY_RIGHT]:
			selection = posmod(selection + (1 if event.keycode==KEY_RIGHT else -1),paints.size())
			queue_redraw()
	if event is InputEventScreenDrag and mode==Mode.RACING and held.has(event.index):
		held[event.index] = signf(event.position.x-position.x-240)
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var id: int = event.index if event is InputEventScreenTouch else -1
		var p: Vector2 = event.position-position
		if not event.pressed:
			held.erase(id)
		elif mode == Mode.RACING:
			if BOOST.has_point(p):
				boost()
			elif PAUSE.has_point(p-hud_shift):
				pause_run()
			else:
				held[id] = signf(p.x-240)
		elif mode==Mode.PAUSED and touch_ui and STEERING_BUTTON.has_point(p):
			steering.open()
		elif BUTTON.has_point(p):
			primary()
		elif mode == Mode.MENU:
			menu_tap(p)
		elif SECONDARY.has_point(p):
			home()
		elif mode == Mode.GARAGE and Rect2(60,480,360,90).has_point(p):
			selection = int((p.x-60)/90)
			queue_redraw()

func score() -> int:
	return int(metres)+coins*50+overtakes*20+close_calls*100+int(elapsed/60)*500

func finish() -> void:
	if mode not in [Mode.RACING,Mode.PAUSED]:
		return
	mode = Mode.CRASH
	sound()
	profile.reward(int(metres),coins,overtakes,close_calls,used,rules.result=="ESCAPED",rules.result=="VICTORY")
	record = score()>best
	profile.best = maxi(best,score())
	profile.wallet += coins
	profile.store()
	queue_redraw()

func feedback(text: String) -> void:
	message = text
	notice = 1.0

func spawn_wave() -> void:
	wave += 1
	var lane := rng.randi_range(0,3)
	traffic.append(Vector2(90+100*lane,-60))
	var open := (lane+rng.randi_range(1,3))%4
	var pos := Vector2(90+100*open,-60)
	if wave%7 == 3:
		shields.append(pos)
	else:
		pickups.append(pos)

func collect(items: Array[Vector2], step: float, is_shield: bool) -> void:
	for i in range(items.size()-1,-1,-1):
		items[i].y += step
		var gap := (items[i]-Vector2(car_x,player_y)).abs()
		if gap.x<35 and gap.y<52:
			items.remove_at(i)
			if is_shield:
				shield = 10.0
				feedback("SHIELD ON")
			else:
				coins += 1
				feedback("COIN  +50")
		elif items[i].y>860+position.y:
			items.remove_at(i)

func _physics_process(delta: float) -> void:
	if touch_ui and mode in [Mode.MENU, Mode.PAUSED]:
		var enabled: bool = steering.enabled()
		if enabled!=tilt_enabled:
			tilt_enabled=enabled
			queue_redraw()
	if mode != Mode.RACING:
		return
	var axis := Input.get_axis("ui_left","ui_right")
	axis += int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
	for direction in held.values():
		axis += direction
	if tilt_enabled and held.is_empty() and is_zero_approx(axis):
		axis = steering.value()
	var previous_x := car_x
	car_x = clampf(car_x+clampf(axis,-1,1)*300*delta,64,416)
	var lean := clampf(axis,-1,1) if car_x!=previous_x else 0.0
	tilt = move_toward(tilt,lean*.09,delta*.75)
	elapsed += delta
	var stage := stage_index()
	var step := (250+stage*50)*(1.5 if nitro>0 else 1.0)*delta
	nitro = maxf(0,nitro-delta)
	if nitro<=0:
		charge = minf(100,charge+delta*12.5)
	motor.pitch_scale = .9+.12*stage+(.44 if nitro>0 else 0.0)
	offset = fmod(offset+step,19200)
	asphalt.set_shader_parameter("travel",offset)
	shield = maxf(0,shield-delta)
	notice = maxf(0,notice-delta)
	metres += step*.1
	next_wave -= delta
	if next_wave <= 0:
		spawn_wave()
		next_wave += INTERVALS[stage]
	collect(pickups,step,false)
	collect(shields,step,true)
	for i in range(traffic.size()-1,-1,-1):
		var previous_y := traffic[i].y
		traffic[i].y += step
		var gap := (traffic[i]-Vector2(car_x,player_y)).abs()
		if gap.x<40 and gap.y<76:
			if shield > 0:
				shield = 0
				traffic.remove_at(i)
				feedback("BLOCKED")
				continue
			finish()
			break
		if traffic[i].y >= player_y+76 and previous_y < player_y+76:
			if gap.x < 65:
				close_calls += 1
				feedback("CLOSE  +100")
			else:
				overtakes += 1
				if notice <= 0:
					feedback("PASS  +20")
		if traffic[i].y>860+position.y:
			traffic.remove_at(i)
	if mode==Mode.RACING and rules.update(delta,elapsed,metres,car_x,nitro>0,traffic):
		finish()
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

func hero(paint: Color) -> void:
	var center := Vector2(240+entry*500,480)
	for i in 16:
		draw_set_transform(center+Vector2(0,39),0,Vector2(1,.14))
		draw_circle(Vector2.ZERO,180-i*6,Color(paint,.07))
	draw_set_transform(center)
	for side in [-1,1]:
		draw_set_transform(center,0,Vector2(side,1))
		box(90,0,44,42,Color.BLACK)
		poly([0,-79,68,-76,84,-69,111,-31,132,-24,142,-7,136,26,92,34,0,34],paint)
		poly([0,-74,67,-71,78,-66,103,-32,0,-32],DARK)
		poly([0,-69,64,-66,88,-39,0,-39],Color("1c3763"))
		poly([24,-68,57,-66,78,-40,64,-40],Color("38658e"))
		poly([104,-37,122,-50,141,-48,137,-39],paint)
		poly([0,-30,102,-30,135,-19,0,-19],paint.darkened(.42))
		poly([0,-15,140,-15,136,12,0,14],DARK)
		poly([0,19,132,13,131,23,89,33,0,33],paint.darkened(.74))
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
	label("RUSH",501,10,DARK,center.x)

func car(p: Vector2, sprite: Texture2D, angle: float = 0.0) -> void:
	# Only the artwork turns. Collision checks stay in road coordinates.
	draw_set_transform(p,angle)
	var rect := Rect2(-28,-48,56,96)
	draw_texture_rect(sprite,Rect2(-26,-43,56,96),false,Color(0,0,.05,.72))
	if sprite == paints[profile.paint]:
		for i in range(6):
			draw_set_transform(p,angle,Vector2(1,1.65))
			draw_circle(Vector2.ZERO,34-i*2,Color(PROFILE.COLORS[profile.paint],.055))
		draw_set_transform(p,angle)
		for side in [-1,1]:
			for i in range(5):
				var w := 19-i*3
				var x: int = side*13
				poly([x-5,-36,x-w,-109,x+w,-109,x+5,-36],Color(.45,.92,1,.032))
	draw_texture_rect(sprite,rect,false)
	draw_set_transform(Vector2.ZERO)

func token(p: Vector2, blue: bool = false, base := Vector2.ZERO) -> void:
	var tint := CYAN if blue else GOLD
	for i in 4:
		draw_circle(p,26-i*3,Color(tint,.09))
	draw_circle(p,15,DARK)
	draw_arc(p,14,0,TAU,32,tint,2,true)
	draw_set_transform(p+base)
	if blue:
		poly([-9,-6,0,-10,9,-6,7,4,0,11,-7,4],CYAN)
		poly([0,-7,6,-4,4,3,0,7],Color("0784bd"))
	else:
		poly([0,-10,8,0,0,10,-8,0],GOLD)
		poly([0,-5,4,0,0,5,-4,0],Color("e8811a"))
	draw_set_transform(base)

func button(title: String, second: String, enabled := true) -> void:
	var accent := CYAN if enabled else SUB
	for i in 5:
		draw_rect(BUTTON.grow(i*3),Color(accent,.04))
	poly([110,625,381,625,370,697,99,697],accent.darkened(.55))
	poly([110,618,381,618,370,690,99,690],accent)
	for x in [122,131,340,349]:
		poly([x,665,x+6,643,x+11,643,x+5,665],accent.darkened(.26))
	label(title,664,28 if title.length()<10 else 21,DARK)
	poly([107,704,381,704,372,758,99,758],Color("67558c"))
	poly([109,706,379,706,370,756,101,756],Color("141330"))
	label(second,739,21)
	if not profile.saved:
		label("STORAGE UNAVAILABLE",789,14,PINK)

func menu() -> void:
	var editing := mode == Mode.GARAGE
	var tint: Color = PROFILE.COLORS[selection if editing else profile.paint]
	var top := hud_shift*.7
	draw_set_transform(top)
	box(0,0,480,59,Color("090c27d4"))
	if editing:
		label("BEST  %06d"%best,38,19,WHITE,100)
	else:
		label("SIGN IN" if profile.driver.is_empty() else profile.driver.left(11),37,17,CYAN,82)
		label("LV %02d"%profile.level(),37,18,WHITE,203)
		label("MUTED" if muted else "AUDIO",37,14,SUB,433)
	token(Vector2(288,30),false,top)
	label("%03d"%profile.wallet,38,20,GOLD,343)
	draw_set_transform(Vector2.ZERO)
	if editing:
		box(-position.x,-position.y,get_viewport_rect().size.x,get_viewport_rect().size.y,Color("08082088"))
		label("G A R A G E",115,32)
		label(PROFILE.PAINTS[selection],179,44,tint)
		for i in 8:
			draw_arc(Vector2(240,309),107+i*4,-2.7,2.7,72,Color(tint,.17-i*.02),2,true)
		draw_texture_rect(paints[selection],Rect2(184,213,112,192),false)
		label("SELECT PAINT",461,17,SUB)
		for i in paints.size():
			var center := Vector2(105+i*90,521)
			draw_circle(center,34,DARK)
			draw_circle(center,25,PROFILE.COLORS[i])
			if i==selection:
				draw_arc(center,33,0,TAU,48,WHITE,3,true)
			if i==profile.paint:
				label("ON",527,15,DARK,center.x)
		var cost: int = PROFILE.COST[selection]
		var can_buy := profile.wallet >= cost
		var owned := profile.owns(selection)
		label("OWNED" if owned else "%d COINS"%cost,593,20,GOLD)
		var action := "EQUIPPED" if selection==profile.paint else "EQUIP"
		if not owned:
			action = "UNLOCK" if can_buy else "NEED %d MORE"%(cost-profile.wallet)
		button(action,"BACK",owned or can_buy)
		return
	for i in range(7,-1,-1):
		label("NEON",155+i,106,WHITE if i==0 else Color("5844a3"))
		label("RUSH",237+i,113,CYAN if i==0 else Color("006393"))
	for side in [-1,1]:
		for i in 3:
			var x: int = 240+side*(169+i*12)
			draw_line(Vector2(x,206),Vector2(x+8,180),PINK,5)
	hero(tint)
	for i in 2:
		var x := 44+i*200
		box(x,548,192,55,Color("0b102cf5"))
		box(x,548,192,2,CYAN if i==0 else PINK)
		label("TRACK   >" if i==0 else "MODE   >",566,12,SUB,x+96)
		label(TRACKS[district] if i==0 else RULES.NAMES[rules.kind],591,19,WHITE,x+96)
	button("PLAY","")
	box(91,702,298,60,Color("0a0924"))
	if touch_ui:
		for i in 3:
			var x := 38+i*136
			box(x,704,132,54,Color("201d43"))
			var names := ["GARAGE","TILT ON" if tilt_enabled else "STEERING","MISSIONS"]
			label(names[i],738,17,CYAN if i==1 else WHITE,x+66)
	else:
		for i in 2:
			var x := 44+i*200
			box(x,704,192,54,Color("201d43"))
			label("GARAGE" if i==0 else "MISSIONS",738,18,WHITE,x+96)
	if profile.saved:
		var hint := "HOLD LEFT OR RIGHT   ·   TAP NITRO" if touch_ui else "A / D   OR HOLD SIDES    ·    SPACE TO BOOST"
		if tilt_enabled:
			hint = "TILT TO STEER    ·    TAP NITRO"
		label(hint if rules.kind==0 else RULES.HINT[rules.kind],787,14,SUB)

func mission_panel() -> void:
	box(-position.x,-position.y,get_viewport_rect().size.x,get_viewport_rect().size.y,Color("070920ed"))
	label("DRIVER   /   LV %02d"%profile.level(),82,35)
	box(52,110,376,8,Color("39315f"))
	box(52,110,376*(profile.xp%500)/500.0,8,CYAN)
	label("%d / 500 XP     ·     BEST  %06d"%[profile.xp%500,best],150,17,SUB)
	var id := profile.day%3
	label("DAILY    /    +200 XP",212,22,GOLD)
	label(PROFILE.GOALS[id],253,29)
	label("%d / %d    ·    RESETS AT 00:00 UTC"%[profile.daily,PROFILE.TARGETS[id]],286,16,SUB)
	label("ACHIEVEMENTS    /    +50 XP",346,19,CYAN)
	for i in PROFILE.BADGES.size():
		var earned := bool(profile.awards & (1<<i))
		var y := 366+i*45
		box(44,y,392,42,Color("171837"))
		label(PROFILE.BADGES[i],y+28,17,WHITE,176)
		label("DONE" if earned else "OPEN",y+28,15,GOLD if earned else SUB,370)
	button("BACK","")
	label("1 M = 1 XP    /    500 XP PER LEVEL",737,14,SUB)

func opponents(player: Vector2) -> void:
	if rules.kind==RULES.Kind.RIVAL:
		var y := rules.rival_y(metres)
		if y>-60 and y<880+position.y:
			var p := Vector2(rules.rival_x,y)
			draw_texture_rect(paints[1],Rect2(p-Vector2(28,48),Vector2(56,96)),false,Color(1,1,1,.67))
			label("AI",y-52,15,WHITE,p.x)
	elif rules.kind==RULES.Kind.CHASE:
		var pos := Vector2(rules.police_x,728-rules.heat*.34)
		draw_texture_rect(PLAYER,Rect2(pos-Vector2(28,48),Vector2(56,96)),false,Color(.5,.54,.76))
		for i in 2:
			var c := PINK if i==0 else CYAN
			var light := pos+Vector2(i*18-9,-14)
			draw_circle(light,25,Color(c,.18+.1*sin(elapsed*9+i*PI)))
			box(light.x-8,light.y-4,16,8,c)
	if nitro>0:
		for i in 14:
			var x := 45+posmod(i*67,390)
			var y := fmod(elapsed*970+i*43,800)
			box(x,y,2,60,Color(CYAN,.27))
		for side in [-1,1]:
			var x: float = player.x+side*13
			poly([x-7,player.y+38,x+7,player.y+38,x,player.y+98+12*sin(elapsed*41)],CYAN)
			poly([x-4,player.y+38,x+4,player.y+38,x,player.y+71],WHITE)

func race_info() -> void:
	if rules.kind!=0:
		box(40,114,400,25,Color("090c27ee"))
		if rules.kind==RULES.Kind.CHASE:
			box(40,114,4*rules.heat,25,Color("a82455"))
			label("HEAT %d%%    /    EVADE %ds"%[int(rules.heat),maxi(0,ceili(35-elapsed))],132,15)
		else:
			label("600 M     /     AI   %d M     /     YOU   %d M"%[int(rules.distance),int(metres)],132,15)
func hud() -> void:
	box(0,-position.y,480,position.y+88,DARK)
	box(0,87,480,2,Color("443968"))
	for x in [144,286,386]:
		box(x,18,1,49,Color("353456"))
	label("DISTANCE",30,14,SUB,73)
	label("%d M"%int(metres),64,25,WHITE,73)
	label("SCORE",30,14,SUB,215)
	label("%06d"%score(),64,25,CYAN,215)
	token(Vector2(336,26),false,hud_shift)
	label("%02d"%coins,65,23,GOLD,336)
	draw_rect(Rect2(402,17,54,54),Color("232044"))
	for x in [419,432]:
		box(x,33,7,23,WHITE)
	box(40,89,400,25,Color("090c27dd"))
	label("%d KM/H"%int((250+stage_index()*50)*.36*(1.5 if nitro>0 else 1.0)),107,14,WHITE,98)
	if notice>0:
		label(message,107,15,GOLD)
	if shield>0:
		label("SHIELD %ds"%ceili(shield),107,14,CYAN,373)
	else:
		label("LV   %02d"%(stage_index()+1),107,14,SUB,373)

func stage_index() -> int:
	return mini(4,int(elapsed/30)) if elapsed<180 else 5

func results() -> void:
	var paused := mode == Mode.PAUSED
	box(-position.x,-position.y,get_viewport_rect().size.x,get_viewport_rect().size.y,Color("06071ae3"))
	if paused and touch_ui:
		draw_rect(STEERING_BUTTON,Color("201d43"))
		label("STEERING  /  TILT" if tilt_enabled else "STEERING",60,20,CYAN)
	var title := "PAUSED" if paused else ("CRASH!" if rules.result.is_empty() else rules.result)
	label(title,204,68,CYAN if paused or title in ["VICTORY","ESCAPED"] else PINK)
	if not paused:
		label("LV %d   /   +%d XP"%[profile.level(),int(metres)+profile.bonus],107,19,CYAN)
	label("NEW BEST" if record and not paused else "SCORE",263,19,GOLD)
	label("%06d"%score(),335,67)
	label("BEST   %06d"%best,374,19,SUB)
	var names := ["DISTANCE", "COINS", "PASSES", "CLOSE CALLS"]
	var values := ["%d M"%int(metres),str(coins),str(overtakes),str(close_calls)]
	for i in names.size():
		var y := 403+i*44
		box(73,y,334,42,Color("1c1c42cc"))
		label(names[i],y+28,16,SUB,159)
		label(values[i],y+28,19,GOLD if i==1 else WHITE,332)
	button("RESUME" if paused else "RETRY","END RUN" if paused else "MENU")

func _draw() -> void:
	if mode==Mode.MISSIONS:
		mission_panel()
		return
	if mode in [Mode.MENU, Mode.GARAGE]:
		menu()
		return
	for p in pickups:
		token(p)
	for p in shields:
		token(p,true)
	for p in traffic:
		car(p,AMBER if p.x<240 else RED)
	var player := Vector2(car_x,player_y)
	opponents(player)
	car(player,paints[profile.paint],tilt)
	if shield>0:
		draw_circle(player,55,Color(CYAN,.12))
		draw_arc(player,55,-PI/2,TAU*shield/10-PI/2,72,CYAN,3,true)
	draw_set_transform(hud_shift)
	hud()
	race_info()
	draw_set_transform(Vector2.ZERO)
	if touch_ui:
		for side in [-1,1]:
			var x: int = 240+side*148
			box(x-38,744,76,52,Color("0b1135c9"))
			for shift in [-5,5]:
				var tip := Vector2(x+shift+side*4,770)
				draw_line(tip,tip+Vector2(-side*9,-10),CYAN,3,true)
				draw_line(tip,tip+Vector2(-side*9,10),CYAN,3,true)
	draw_rect(BOOST,Color("0b1135df"))
	box(148,791,184*(nitro/2.5 if nitro>0 else charge/100),4,CYAN)
	label("BOOST" if nitro>0 else ("NITRO" if charge>=100 else "NITRO %d%%"%int(charge)),777,18,CYAN if charge>=100 or nitro>0 else SUB)
	if mode != Mode.RACING:
		results()
