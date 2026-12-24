extends Node2D

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 82
	draw_rect(Rect2(-2500,-1500,5000,1500),Color("070921"))
	for y in range(0, 420, 3):
		draw_rect(Rect2(-2500,y,5000,3), Color("070921").lerp(Color("862784"),pow(y/420.0,2.5)))
	for i in 380:
		draw_circle(Vector2(rng.randf_range(-900,1380),rng.randf_range(0,340)),rng.randf_range(.3,1.4),Color("888ad9"))
	var stars := RandomNumberGenerator.new()
	stars.seed = 123
	for i in 390:
		draw_circle(Vector2(stars.randf_range(-900,1380),stars.randf_range(-340,0)),stars.randf_range(.3,1.4),Color("888ad9"))
	for r in range(245,85,-5):
		draw_circle(Vector2(240,352),r,Color("ff366d08"))
	for y in range(-92,85):
		var w := sqrt(92*92-y*y)
		if y < -48 or posmod(y,14)>2+int((y+48)/26.0):
			draw_rect(Rect2(240-w,352+y,w*2,1),Color("ffdb75").lerp(Color("ff2086"),(y+92)/160.0))
	for layer in 3:
		var x := -1550
		while x < 2100:
			var w := rng.randi_range(18,58)
			var height := int(rng.randf_range(55,310)*clampf(absf(x+w*.5-240)/220,.15,1.0)/(1+.36*layer))
			var y := 420-height
			var ink: Color = [Color("41205b"),Color("21164b"),Color("0c0c2b")][layer]
			draw_rect(Rect2(x,y,w,height),ink)
			draw_rect(Rect2(x+6,y-10,w*.5,10),ink)
			var light := Color("fe4599") if rng.randf()<.45 else Color("5288fa")
			if height>85:
				draw_rect(Rect2(x+8,y-29,2,25),ink)
				draw_circle(Vector2(x+9,y-29),1.6,light)
				draw_rect(Rect2(x,y,2,height*.67),light.darkened(.3))
			for row in range(y+5,416,9):
				for col in range(x+5,x+w-4,8):
					if rng.randf()<.31:
						draw_rect(Rect2(col,row,4,3),light.darkened(rng.randf()*.72))
			x += w+2
	draw_rect(Rect2(-2500,418,5000,5000),Color("080a21"))
	for i in range(-48,49):
		draw_line(Vector2(240+i*20,418),Vector2(240+i*250,900),Color("341955"),1.5)
	for i in 20:
		draw_rect(Rect2(-2500,418+i*i*2,5000,2),Color("341955"))
	draw_rect(Rect2(-2500,418,5000,3),Color("fb448c"))
