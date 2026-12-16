extends CanvasLayer

signal finalizado(victoria: bool)

const PISO = 371.0
var vida := 5
var salud_rival := 8
var vertical := 0.0
var frente := 1
var disparo := 0.0
var especial := 0.0
var esquiva := 0.0
var inmune := 0.0
var espera := 0.0
var aviso := 0.0
var embestida := 0.0
var rumbo := -1
var magia: Array[Dictionary] = []
var terminado := false
var tiempo := 0.0
var edad := 0.0
var mary: AnimatedSprite2D
@onready var rival = $Mundo/Rival

func _ready() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador")
	mary = jugador.get_node("AnimacionesMary").duplicate()
	$Mundo.add_child(mary)
	mary.animation = "Caminar_lados"
	mary.position = Vector2(170, PISO)
	rival.position = Vector2(790, PISO)
	_ajustar()
	get_viewport().size_changed.connect(_ajustar)

func _ajustar() -> void:
	var tam := get_viewport().get_visible_rect().size
	var factor := minf(tam.x / 960, tam.y / 540)
	$Mundo.scale = Vector2.ONE * factor
	$Mundo.position = (tam - Vector2(960, 540)*factor)/2

func _input(event: InputEvent) -> void:
	if terminado or edad < 0.15 or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE, KEY_UP:
			if mary.position.y >= PISO:
				vertical = -610
		KEY_SHIFT:
			if esquiva <= 0:
				esquiva = 1.0
				inmune = maxf(inmune, 0.23)
		KEY_J, KEY_K:
			var fuerte: bool = event.keycode == KEY_K
			if disparo <= 0 and (not fuerte or especial <= 0):
				disparo = 0.35
				if fuerte:
					especial = 3
				magia.append({"pos": mary.position + Vector2(18*frente, 0), "dir": frente, "fuerte": fuerte})

func _physics_process(delta: float) -> void:
	edad += delta
	$Mundo.queue_redraw()
	if terminado:
		return
	tiempo += delta
	disparo -= delta
	especial -= delta
	esquiva -= delta
	inmune -= delta
	var eje := Input.get_axis("ui_left", "ui_right")
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D):
		eje = float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	if esquiva > 0.84:
		eje = frente * 3.3
	elif eje != 0:
		frente = int(signf(eje))
	mary.flip_h = frente < 0
	if eje != 0 and mary.position.y == PISO:
		mary.play()
	else:
		mary.pause()
	vertical += 1550 * delta
	mary.position.x = clampf(mary.position.x + eje * 270 * delta, 34, 926)
	mary.position.y = minf(PISO, mary.position.y + vertical * delta)
	if mary.position.y == PISO:
		vertical = 0
	mary.modulate.a = 0.45 if inmune > 0 and sin(tiempo * 36) > 0 else 1
	_mover_rival(delta)
	_actualizar_magia(delta)
	if vida <= 0 or salud_rival <= 0:
		terminado = true
		mary.pause()
		await get_tree().create_timer(1.35).timeout
		finalizado.emit(vida > 0)
		queue_free()

func _mover_rival(delta: float) -> void:
	var distancia: float = mary.position.x - rival.position.x
	var velocidad := 0.0
	espera -= delta
	if aviso > 0:
		aviso -= delta
		if aviso <= 0:
			embestida = 0.32
	elif embestida > 0:
		embestida -= delta
		velocidad = rumbo * 670
		if absf(distancia) < 52 and mary.position.y > PISO - 63 and inmune <= 0:
			vida -= 1
			inmune = 1
		if embestida <= 0:
			espera = 0.7
	elif espera <= 0:
		rumbo = 1 if distancia > 0 else -1
		if absf(distancia) < 160:
			aviso = 0.48
		else:
			velocidad = rumbo * 185
	rival.position.x = clampf(rival.position.x + velocidad * delta, 34, 926)
	rival.avanzar(delta, velocidad)
	rival.modulate = Color("ff9966") if aviso > 0 else Color.WHITE

func _actualizar_magia(delta: float) -> void:
	for i in range(magia.size()-1, -1, -1):
		var bola := magia[i]
		bola.pos.x += bola.dir * 620 * delta
		if bola.pos.distance_to(rival.position) < (63 if bola.fuerte else 40):
			salud_rival = maxi(0, salud_rival - (3 if bola.fuerte else 1))
			rival.position.x = clampf(rival.position.x + bola.dir * 16, 34, 926)
			magia.remove_at(i)
		elif bola.pos.x < 0 or bola.pos.x > 960:
			magia.remove_at(i)
