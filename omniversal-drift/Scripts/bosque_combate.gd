extends Node2D

const MAPA := "res://Escenas/Escenarios/bosque_3.tscn"
@onready var mary := $Mary
@onready var bandido := $bandido
var disparos: Array[AnimatedSprite2D] = []
var impacto_pendiente := false
var terminado := false
var daga := AnimatedSprite2D.new()
var movimiento_daga: Vector2
var origen_daga: float
var tiempo_daga := 0.0

const ANCHO_CUERPO := 42.0
const ALTO_CUERPO := 64.0
var cruce_aereo := false

func _ready() -> void:
	_configurar_cuerpo(mary.get_node("CollisionMary"))
	_configurar_cuerpo(bandido.get_node("CollisionBandido"))
	bandido.impacto.connect(_impacto)
	bandido.lanzar_daga.connect(_lanzar_daga)
	daga.sprite_frames = bandido.sprite.sprite_frames
	daga.scale = Vector2.ONE * 0.17
	daga.hide()
	add_child(daga)

	_actualizar_vida()
	mary.magia_lanzada.connect(_lanzar_magia)
	mary.ataque_iniciado.connect(_aviso_ataque)

func _aviso_ataque() -> void:
	impacto_pendiente = true
	var frente := -1 if mary.sprite.flip_h else 1
	var distancia: float = (bandido.global_position.x - mary.global_position.x) * frente
	if distancia > 0 and distancia <= mary.alcance:
		bandido.intentar_guardia(mary.global_position.x)

# Solo las instancias de esta arena usan la caja de combate.
func _configurar_cuerpo(colision: CollisionShape2D) -> void:
	var pies := colision.position.y + colision.shape.get_rect().end.y
	var cuerpo := RectangleShape2D.new()
	cuerpo.size = Vector2(ANCHO_CUERPO, ALTO_CUERPO)
	colision.shape = cuerpo
	colision.position = Vector2(0, pies - ALTO_CUERPO * 0.5)

func _resolver_cruce(delta: float) -> void:
	var altura: float = absf(mary.global_position.y - bandido.global_position.y)
	# Durante un salto ninguno debe convertirse en plataforma para el otro.
	if altura >= 48:
		if not cruce_aereo:
			mary.add_collision_exception_with(bandido)
			bandido.add_collision_exception_with(mary)
			cruce_aereo = true
		return
	if not cruce_aereo:
		return
	var arriba: CharacterBody2D = mary if mary.global_position.y < bandido.global_position.y else bandido
	var abajo: CharacterBody2D = bandido if arriba == mary else mary
	var dx := arriba.global_position.x - abajo.global_position.x
	var falta := ANCHO_CUERPO + 0.2 - absf(dx)
	if falta > 0:
		# Deslizar al que cae. Si hay pared, el otro cede el espacio restante.
		var lado := signf(dx) if dx != 0 else (1.0 if arriba.velocity.x >= 0 else -1.0)
		var paso := lado * minf(falta, 520.0 * delta)
		var choque := arriba.move_and_collide(Vector2(paso, 0))
		if choque:
			abajo.move_and_collide(Vector2(-choque.get_remainder().x, 0))
		if absf(arriba.global_position.x - abajo.global_position.x) < ANCHO_CUERPO + 0.1:
			return
	mary.remove_collision_exception_with(bandido)
	bandido.remove_collision_exception_with(mary)
	cruce_aereo = false

func _physics_process(delta: float) -> void:
	if not terminado:
		$Interfaz/Recarga.value = 1.0 - mary.espera_magia / mary.recarga_magia
		$Interfaz/Magia.text = "Magia  [V]" if mary.espera_magia <= 0 else "Magia  %.1f s" % mary.espera_magia
		_resolver_cruce(delta)
		_avanzar_magia(delta)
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

func _lanzar_magia(direccion: float) -> void:
	if terminado:
		return
	var bola := AnimatedSprite2D.new()
	bola.sprite_frames = mary.sprite.sprite_frames
	bola.scale = Vector2.ONE * 0.18
	bola.flip_h = direccion < 0
	add_child(bola)
	bola.global_position = mary.global_position + Vector2(0, -5)
	bola.play(&"Proyectil")
	disparos.append(bola)
	# Comprobar también el trayecto hasta la mano al disparar a quemarropa.
	_mover_magia(bola, 25.0)

func _avanzar_magia(delta: float) -> void:
	for i in range(disparos.size() - 1, -1, -1):
		_mover_magia(disparos[i], mary.velocidad_magia * delta)
		if terminado:
			return

func _mover_magia(bola: AnimatedSprite2D, paso: float) -> void:
	var inicio := bola.global_position
	if bola.get_meta("recorrido", 0.0) > 1200.0:
		disparos.erase(bola)
		bola.queue_free()
		return
	bola.set_meta("recorrido", bola.get_meta("recorrido", 0.0) + paso)
	var direccion := -1.0 if bola.flip_h else 1.0
	var distancia: Vector2 = bandido.global_position - inicio
	var margen := distancia.x * direccion
	if not bola.has_meta("advertido") and absf(distancia.y) < 30 and margen > 45 and margen <= mary.velocidad_magia * 0.38:
		bola.set_meta("advertido", true)
		bandido.intentar_guardia(inicio.x)
	var fin := inicio + Vector2(direccion * paso, 0)
	var rayo := PhysicsRayQueryParameters2D.create(inicio, fin, mary.collision_mask, [mary.get_rid()])
	rayo.hit_from_inside = true
	var golpe := get_world_2d().direct_space_state.intersect_ray(rayo)
	if golpe.is_empty():
		bola.global_position = fin
		return
	disparos.erase(bola)
	bola.global_position = golpe.position
	bola.play(&"Impacto")
	bola.animation_finished.connect(bola.queue_free, CONNECT_ONE_SHOT)
	if golpe.collider == bandido:
		bandido.recibir_dano(mary.dano_magia, inicio.x)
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
	bandido.daga_en_vuelo = true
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
		bandido.daga_en_vuelo = false
		daga.hide()
		_aplicar_impacto(bandido.dano_daga, origen_daga)
	elif tiempo_daga <= 0 or not pared.is_empty():
		bandido.daga_en_vuelo = false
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
	for bola in disparos:
		bola.queue_free()
	disparos.clear()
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
