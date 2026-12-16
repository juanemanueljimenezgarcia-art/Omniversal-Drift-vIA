extends Node2D

@onready var duelo = get_parent()

func caja(x, y, ancho, alto, color):
	draw_rect(Rect2(x, y, ancho, alto), Color(color))

func texto(x, y, mensaje, tam = 17, color = "fff2cd"):
	draw_string(ThemeDB.fallback_font, Vector2(x,y), mensaje, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(color))

func _draw():
	caja(-4000,-4000,9000,9000,"091521")
	for i in 18:
		draw_rect(Rect2(0,i*23,960,23), Color("193756").lerp(Color("91c69b"),i/18.0))
	draw_circle(Vector2(536,156),74,Color("edf9c43a"))
	draw_circle(Vector2(536,156),51,Color("fff6ca"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 217
	for grupo in 3:
		var tono = ["477879","25555b","12343f"][grupo]
		for i in 17 - grupo*4:
			var x = rng.randi_range(-30,990)
			var w = rng.randi_range(9,19) * (grupo+1)
			caja(x,0,w,415,tono)
			caja(x,0,4,415,"ffffff14")
			for j in 4:
				var y = rng.randi_range(30,205)
				var lado = rng.randi_range(-1,1)
				for k in 7:
					caja(x+lado*k*9,y-k*8,w,15,tono)
				draw_circle(Vector2(x+lado*65,y-60),rng.randi_range(34,83),Color(tono))
		for i in 45:
			draw_circle(Vector2(rng.randi_range(0,960),410),rng.randi_range(18,98-grupo*23),Color(tono))
	for i in 60:
		var luz := Vector2(rng.randf_range(12,948),rng.randf_range(108,398)+sin(duelo.tiempo+i)*7)
		draw_circle(luz,6,Color("eaff8630"))
		draw_circle(luz,1.6,Color("fffba3"))
	caja(0,408,960,132,"10202a")
	for i in 120:
		caja(i*8,407,8,rng.randi_range(13,36),"284044")
		caja(i*8,404,8,rng.randi_range(6,13),"559063")
		caja(i*8,403,8,4,"9ac976")
	for actor in [duelo.mary, duelo.rival]:
		caja(actor.position.x-26,401,52,6,"07152990")
	if duelo.aviso > 0:
		var x = duelo.rival.position.x
		caja(x,398,duelo.rumbo*210,5,"ff7248")
		texto(x-5,318,"!",30,"ffbd57")
	for bola in duelo.magia:
		var color := Color("ffbc52") if bola.fuerte else Color("5bfaff")
		var radio := 23 if bola.fuerte else 10
		for i in range(6,0,-1):
			draw_circle(bola.pos-Vector2(bola.dir*i*7,0),radio*(1-i/7.0),color.darkened(i*0.1))
		draw_circle(bola.pos,radio*1.5,Color(color,0.32))
		draw_circle(bola.pos,radio,color)
		draw_circle(bola.pos,radio*0.55,Color.WHITE)
	caja(0,0,960,77,"091521df")
	texto(36,35,"MARY")
	texto(837,35,"BANDIDO")
	texto(427,44,"BOSQUE III",18,"cfe4b2")
	for i in 5:
		caja(36+i*46,46,43,11,"63ebdc" if i < duelo.vida else "394450")
	for i in 8:
		caja(896-i*29,46,26,11,"f58162" if i < duelo.salud_rival else "394450")
	caja(36,63,228*(1-clampf(duelo.especial/3,0,1)),3,"ffd678")
	texto(76,500,"A / D   Mover      Espacio   Saltar      Shift   Esquivar      J   Magia      K   Especial",18)
	if duelo.terminado:
		caja(0,190,960,88,"081529ea")
		texto(398,246,"VICTORIA" if duelo.vida > 0 else "DERROTA",32)
	if duelo.edad < 0.28:
		draw_rect(Rect2(0,0,960,540),Color(0,0,0,1-duelo.edad/0.28))
