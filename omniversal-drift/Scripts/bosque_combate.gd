extends Node2D

const MAPA := "res://Escenas/Escenarios/bosque_3.tscn"
@onready var mary := $Mary
@onready var bandido := $bandido
var impacto_pendiente := false
var terminado := false
var daga := AnimatedSprite2D.new()
var movimiento_daga: Vector2
var origen_daga: float
var tiempo_daga := 0.0

func _ready() -> void:
	bandido.impacto.connect(_impacto)
	bandido.lanzar_daga.connect(_lanzar_daga)
	daga.sprite_frames = bandido.sprite.sprite_frames
	daga.scale = Vector2.ONE * 0.17
	daga.hide()
	add_child(daga)

	_actualizar_vida()
	mary.ataque_iniciado.connect(func(): impacto_pendiente = true)

func _physics_process(delta: float) -> void:
	if daga.visible:
		_avanzar_daga(delta)
	if terminado or not impacto_pendiente or not mary.atacando:
		return
	# La daga se extiende en los fotogramas 3 y 4 de los cinco del ataque.
	if mary.sprite.animation not in [&"Ataque_Mary", &"Ataque_aereo"] or mary.sprite.frame not in [2, 3]:
		return
	var distancia: Vector2 = bandido.global_position - mary.global_position
	var frente := -1 if mary.sprite.flip_h else 1
	if distancia.x * frente <= 0 or absf(distancia.x) > mary.alcance or absf(distancia.y) > 34:
		return
	impacto_pendiente = false
	bandido.recibir_dano(mary.dano, mary.global_position.x)
	if bandido.vida == 0:
		_finalizar(true)

func _lanzar_daga(origen: Vector2, objetivo: Vector2) -> void:
	if terminado:
		return
	origen_daga = origen.x
	movimiento_daga = origen.direction_to(objetivo) * bandido.velocidad_daga
	daga.global_position = origen
	daga.rotation = movimiento_daga.angle()
	tiempo_daga = 2.0
	daga.show()
	daga.stop()
	daga.play(&"Daga")

# Comprobar el segmento completo para evitar atravesar objetivos.
func _avanzar_daga(delta: float) -> void:
	tiempo_daga -= delta
	var inicio := daga.global_position
	var fin := inicio + movimiento_daga * delta
	var rayo := PhysicsRayQueryParameters2D.create(inicio, fin, bandido.collision_mask, [mary.get_rid(), bandido.get_rid()])
	var pared := get_world_2d().direct_space_state.intersect_ray(rayo)
	if not pared.is_empty():
		fin = pared.position
	var cuerpo := Rect2(mary.global_position - Vector2(17, 30), Vector2(34, 64))
	if cuerpo.has_point(Geometry2D.get_closest_point_to_segment(mary.global_position, inicio, fin)):
		daga.hide()
		_aplicar_impacto(bandido.dano_daga, origen_daga)
	elif tiempo_daga <= 0 or not pared.is_empty():
		daga.hide()
	else:
		daga.global_position = fin

func _actualizar_vida() -> void:
	$Interfaz/Vida.text = "Mary   %d / %d" % [mary.vida, mary.vida_maxima]

func _impacto(cantidad: int) -> void:
	_aplicar_impacto(cantidad, bandido.global_position.x)

func _aplicar_impacto(cantidad: int, origen_x: float) -> void:
	if terminado:
		return
	mary.recibir_embestida(cantidad, origen_x)
	_actualizar_vida()
	if mary.vida == 0:
		_finalizar(false)

func _finalizar(victoria: bool) -> void:
	terminado = true
	daga.hide()
	if victoria:
		mary.victoria = true
	else:
		$Interfaz/Victoria.text = "Derrota"
		bandido.process_mode = Node.PROCESS_MODE_DISABLED
	$Interfaz/Victoria.show()
	var practica := Global.enemigo_actual.is_empty()
	if not practica:
		if victoria:
			Global.derrotados[Global.enemigo_actual] = true
		Global.volver_al_encuentro = victoria
		Global.enemigo_actual = ""
	await get_tree().create_timer(1.1).timeout
	if practica:
		# F6 permite repetir la prueba sin afectar a la partida.
		get_tree().reload_current_scene()
	else:
		Global.cambiar_escena(MAPA, "" if victoria else "EntradaBosque3_1")

func _unhandled_key_input(event: InputEvent) -> void:
	if not terminado and event.is_pressed() and not event.is_echo() and event.keycode == KEY_ESCAPE:
		Global.enemigo_actual = ""
		Global.cambiar_escena(MAPA, "EntradaBosque3_1")
