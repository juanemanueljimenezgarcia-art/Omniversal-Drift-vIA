extends CharacterBody2D

signal lanzar_daga(origen: Vector2, objetivo: Vector2)
@export var lanzar_al_saltar := true
@export var velocidad_daga := 320.0
@export_range(1, 100) var dano_daga := 1
var objetivo_daga: Vector2
var daga_lanzada := false

signal impacto(cantidad: int)

enum Estado { PATRULLA, PERSECUCION, ACERCAMIENTO, PREPARACION, EMBESTIDA, RECUPERACION, RETIRADA, PREPARAR_SALTO, SALTO, ATERRIZAJE, AMAGO, DAGA_SUELO, ESPERA, GUARDIA }

@export var recarga_salto := 3.0
var espera_salto := 0.0
const IMPULSO_SALTO := 440.0
const DISTANCIA_SALTO := 175.0
const GRAVEDAD := 980.0

# Una sola finta por intercambio. El siguiente ataque conserva su aviso.
var ultimo_bloqueo := false
@export_range(0, 100) var peso_daga := 38
@export_range(0, 100) var peso_salto := 32
var azar := RandomNumberGenerator.new()
var decidir_en := 0.0
var espera_daga := 0.0
var ultimo_ataque := Estado.ACERCAMIENTO
var daga_en_vuelo := false
var amago_usado := false
var tiempo_ataque_mary := 0.0
var ventana_respuesta := 0.0


@export_range(0.0, 1.0, 0.05) var probabilidad_guardia := 0.60
var espera_guardia := 0.0

@export var alcance := 118.0
@export var velocidad_embestida := 420.0
@export var radio_retroceso := 85.0
@export var distancia_retroceso := 150.0
@export_range(0, 10000) var impulso_dano := 600.0
var empuje := 0.0
var retirada_pendiente := false
var pausa_retirada := 0.0
var tiempo_retroceso := 0.0
const DURACION_RETROCESO := 0.30
@export_range(1, 100) var dano_embestida := 1
var restante := 0.0

@export var modo_combate := false
@export var identificador := ""
@export_file("*.tscn") var escenario_combate: String
@export var recorrido := 100.0
@export var deteccion := 215.0
@export var velocidad_patrulla := 58.0
@export var velocidad_persecucion := 157.0
@export_range(1, 100) var vida_maxima := 3
@onready var vida := vida_maxima

@onready var origen := global_position
@onready var sprite: AnimatedSprite2D = $Animacionbandido
var jugador: CharacterBody2D
var estado := Estado.PATRULLA
var sentido := 1.0


func _ready() -> void:
	if modo_combate:
		motion_mode = MOTION_MODE_GROUNDED
		estado = Estado.ACERCAMIENTO
		restante = 1.4
		# Resolver la defensa de Mary antes de comprobar el impacto.
		process_physics_priority = 1
		sprite.play("Idle_1")
	else:
		motion_mode = MOTION_MODE_FLOATING
		if Global.derrotados.has(identificador):
			queue_free()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(jugador):
		jugador = get_tree().get_first_node_in_group("jugador") as CharacterBody2D
		if not jugador:
			return
	var diferencia := jugador.global_position - global_position
	if modo_combate:
		if vida == 0:
			velocity.y += GRAVEDAD * delta
			move_and_slide()
			if is_on_floor():
				set_physics_process(false)
			return
		_combatir(diferencia, delta)
		sprite.flip_h = (sentido > 0) if sprite.animation == &"Lanzar_daga" and estado == Estado.SALTO else (sentido < 0)
		if estado == Estado.ACERCAMIENTO:
			sprite.play("Correr" if velocity.x != 0 else "Idle_1")
		elif estado == Estado.RECUPERACION and not sprite.is_playing():
			sprite.play("Idle_1")
		move_and_slide()
		if estado == Estado.EMBESTIDA:
			var separacion := jugador.global_position - global_position
			if absf(separacion.x) <= 44 and absf(separacion.y) < 48 and separacion.x * sentido >= 0:
				_recuperar()
				retirada_pendiente = separacion.length() <= radio_retroceso
				impacto.emit(dano_embestida)
				ultimo_bloqueo = jugador.defendiendo
		return
	_explorar(diferencia)
	_animar()
	move_and_slide()
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() == jugador:
			if not escenario_combate.is_empty():
				Global.iniciar_encuentro(escenario_combate, identificador, jugador.global_position)
			return
		if estado == Estado.PATRULLA:
			sentido *= -1
			break

func _explorar(diferencia: Vector2) -> void:
	var distancia := diferencia.length()
	if distancia <= deteccion:
		estado = Estado.PERSECUCION
	elif distancia > deteccion * 1.5:
		estado = Estado.PATRULLA
	if estado == Estado.PERSECUCION:
		velocity = diferencia.normalized() * velocidad_persecucion
		return
	var destino := origen + Vector2.RIGHT * sentido * recorrido
	if global_position.distance_to(destino) < 3:
		sentido *= -1
	velocity = global_position.direction_to(destino) * velocidad_patrulla

func recibir_dano(cantidad: int, origen_x: float) -> void:
	if not modo_combate or vida <= 0 or cantidad <= 0:
		return
	if estado == Estado.GUARDIA and (origen_x - global_position.x) * sentido > 0:
		sprite.modulate = Color(2.0, 2.4, 3.0)
		create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.16)
		restante = minf(restante, 0.12)
		return
	vida = maxi(0, vida - cantidad)
	ventana_respuesta = 0.0
	tiempo_ataque_mary = 0.0
	var pausa := restante if estado == Estado.RECUPERACION else 0.0
	_recuperar()
	restante = maxf(pausa, 0.35)
	sprite.self_modulate = Color.WHITE
	if vida == 0:
		if is_on_floor():
			set_physics_process(false)
		sprite.play("Derrota")
		return
	sentido = 1.0 if origen_x >= global_position.x else -1.0
	empuje = -sentido * impulso_dano
	sprite.play("Daño_bandido")
	sprite.set_frame_and_progress(0, 0.0)
	sprite.modulate = Color("ff625e")
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.18)

func _animar() -> void:
	if absf(velocity.y) > absf(velocity.x):
		sprite.flip_h = false
		sprite.play("Caminar_arriba" if velocity.y < 0 else "Caminar_abajo")
	else:
		sprite.flip_h = velocity.x < 0
		sprite.play("Caminar_lados")

func _observar_ataque(delta: float) -> void:
	ventana_respuesta = maxf(0.0, ventana_respuesta - delta)
	if jugador.atacando:
		tiempo_ataque_mary += delta
	elif tiempo_ataque_mary > 0:
		# Mary terminó su ataque sin interrumpir al bandido.
		if empuje == 0 and jugador.tiempo_dano <= 0:
			ventana_respuesta = 0.42
		tiempo_ataque_mary = 0.0

func _buscar_apertura(diferencia: Vector2) -> void:
	sentido = 1.0 if diferencia.x >= 0 else -1.0
	if restante > 0 or not is_on_floor():
		return
	var distancia := absf(diferencia.x)
	var avance := jugador.velocity.x * sentido
	var cerca := distancia <= alcance and absf(diferencia.y) < 40
	var presion := avance < -50 or tiempo_ataque_mary > 0.12
	var guardia: bool = jugador.defendiendo or ultimo_bloqueo
	# Elegir por intercambio, sin volver a tirar los dados en cada fotograma.
	if decidir_en <= 0 and distancia <= 380:
		decidir_en = azar.randf_range(0.20, 0.34)
		var opciones := [Estado.ACERCAMIENTO, Estado.PREPARACION, Estado.DAGA_SUELO,
			Estado.PREPARAR_SALTO, Estado.ESPERA, Estado.AMAGO, Estado.RETIRADA]
		var pesos := PackedFloat32Array([
			0 if cerca else 40,
			(110 if ventana_respuesta > 0 else 48) if cerca else 0,
			peso_daga * (1.7 if avance > 50 or distancia > 180 else 1.0) if espera_daga <= 0 and not daga_en_vuelo else 0,
			peso_salto * (2.5 if guardia else 1.0) if distancia < 140 and espera_salto <= 0 and _salto_seguro() else 0,
			0 if amago_usado else (18 if guardia else 7),
			24 if not amago_usado and cerca and not _arrinconado() else 0,
			50 if presion and distancia < 155 and pausa_retirada <= 0 and not amago_usado else 0
		])
		for i in opciones.size():
			if opciones[i] == ultimo_ataque and ultimo_ataque != Estado.ACERCAMIENTO:
				pesos[i] *= 0.2
		var eleccion: Estado = opciones[azar.rand_weighted(pesos)]
		match eleccion:
			Estado.DAGA_SUELO:
				estado = eleccion
				ultimo_ataque = estado
				amago_usado = false
				daga_lanzada = false
				objetivo_daga = jugador.global_position
				objetivo_daga.x += clampf(jugador.velocity.x * 0.22, -45, 45)
				sprite.play(&"Lanzar_daga", 0.8)
				return
			Estado.PREPARAR_SALTO:
				_preparar_salto()
				return
			Estado.ESPERA, Estado.AMAGO:
				estado = eleccion
				amago_usado = true
				restante = azar.randf_range(0.18, 0.40)
				sprite.play("Retroceso" if estado == Estado.AMAGO else "Idle_1")
				return
			Estado.RETIRADA:
				amago_usado = true
				_retirarse()
				return
			Estado.PREPARACION:
				_preparar_carga()
				return
	if not cerca and distancia > alcance:
		velocity.x = sentido * (245 if avance > 50 or ventana_respuesta > 0 else 175)

func _retirarse() -> void:
	retirada_pendiente = false
	estado = Estado.RETIRADA
	tiempo_retroceso = DURACION_RETROCESO
	sprite.play("Retroceso")

func _preparar_salto() -> void:
	estado = Estado.PREPARAR_SALTO
	ultimo_ataque = estado
	amago_usado = false
	restante = 0.18
	sprite.animation = &"Salto"
	sprite.stop()

func _preparar_carga() -> void:
	estado = Estado.PREPARACION
	ultimo_ataque = estado
	restante = azar.randf_range(0.44, 0.56)
	amago_usado = false
	ultimo_bloqueo = false
	sprite.animation = &"Embestida"
	sprite.stop()
	sprite.self_modulate = Color("ffad60")

func _combatir(diferencia: Vector2, delta: float) -> void:
	restante -= delta
	velocity.y += GRAVEDAD * delta
	espera_salto -= delta
	espera_daga -= delta
	espera_guardia -= delta
	decidir_en -= delta
	velocity.x = 0
	pausa_retirada -= delta
	_observar_ataque(delta)
	var libre := estado == Estado.ACERCAMIENTO or estado == Estado.RECUPERACION
	var reaccion := sprite.animation in [&"Embestida", &"Daño_bandido"] and sprite.is_playing()
	if libre and not reaccion and empuje == 0 and pausa_retirada <= 0 and is_on_floor():
		if (retirada_pendiente or diferencia.length() <= radio_retroceso) and distancia_retroceso > 0:
			_retirarse()
	if estado == Estado.RETIRADA and espera_salto <= 0 and diferencia.length() <= radio_retroceso:
		sentido = 1.0 if diferencia.x >= 0 else -1.0
		if is_on_floor() and _arrinconado():
			_preparar_salto()
	# Mantener el rumbo durante la preparación y la carga para permitir esquivarla.
	match estado:
		Estado.GUARDIA:
			if restante <= 0:
				_recuperar()
				restante = 0.30
				pausa_retirada = restante
				sprite.play("Idle_1")
		Estado.ACERCAMIENTO:
			_buscar_apertura(diferencia)
		Estado.DAGA_SUELO:
			_soltar_daga(sentido)
			if not sprite.is_playing():
				_recuperar()
				restante = 0.22
		Estado.ESPERA, Estado.AMAGO:
			if restante <= 0 or ventana_respuesta > 0 or diferencia.x * sentido < 0:
				estado = Estado.ACERCAMIENTO
				restante = 0.0
			elif estado == Estado.AMAGO and restante > 0.14:
				velocity.x = -sentido * 125
			else:
				sprite.play("Idle_1")
		Estado.PREPARACION:
			if restante <= 0:
				sprite.self_modulate = Color.WHITE
				estado = Estado.EMBESTIDA
				restante = 0.31
				sprite.play("Embestida", 1.12)
		Estado.EMBESTIDA:
			velocity.x = sentido * velocidad_embestida
			if restante <= 0 or is_on_wall():
				_recuperar()
		Estado.RECUPERACION:
			empuje = move_toward(empuje, 0.0, 1400.0 * delta)
			velocity.x = empuje
			if restante <= 0 and is_on_floor():
				empuje = 0.0
				estado = Estado.ACERCAMIENTO
		Estado.PREPARAR_SALTO:
			if restante <= 0:
				estado = Estado.SALTO
				daga_lanzada = false
				espera_salto = recarga_salto
				velocity.y = -IMPULSO_SALTO
				sprite.frame = 1
		Estado.SALTO:
			if is_on_floor() and velocity.y >= 0:
				estado = Estado.ATERRIZAJE
				restante = 0.30
				sentido = 1.0 if diferencia.x >= 0 else -1.0
				sprite.animation = &"Salto"
				sprite.stop()
			else:
				velocity.x = sentido * DISTANCIA_SALTO * GRAVEDAD / (2.0 * IMPULSO_SALTO)
				if lanzar_al_saltar and velocity.y >= 0:
					_lanzamiento_aereo()
				elif velocity.y < -260:
					sprite.frame = 1
				elif velocity.y < -90:
					sprite.frame = 2
				elif velocity.y < 90:
					sprite.frame = 3
				else:
					sprite.frame = 4
		Estado.ATERRIZAJE:
			if restante <= 0:
				estado = Estado.ACERCAMIENTO
		Estado.RETIRADA:
			sentido = 1.0 if diferencia.x >= 0 else -1.0
			var paso := minf(delta, tiempo_retroceso)
			velocity.x = -sentido * distancia_retroceso / DURACION_RETROCESO * paso / delta
			tiempo_retroceso -= paso
			if tiempo_retroceso <= 0:
				# Darle tiempo para atacar si queda acorralado.
				pausa_retirada = 0.45
				estado = Estado.RECUPERACION
	# No perseguir a Mary fuera del suelo transitable.
	if velocity.x != 0 and is_on_floor():
		if not _hay_suelo(signf(velocity.x) * 24):
			velocity.x = 0

func _hay_suelo(desplazamiento: float) -> bool:
	var pies := global_position + Vector2(desplazamiento, 25)
	var rayo := PhysicsRayQueryParameters2D.create(pies, pies + Vector2.DOWN * 24, collision_mask, [get_rid(), jugador.get_rid()])
	return not get_world_2d().direct_space_state.intersect_ray(rayo).is_empty()

func _arrinconado() -> bool:
	var atras := Vector2(-sentido * 32, 0)
	if not test_move(global_transform, atras) and _hay_suelo(atras.x):
		return false
	return _salto_seguro()

func _salto_seguro() -> bool:
	return _hay_suelo(sentido * DISTANCIA_SALTO) and not test_move(global_transform, Vector2.UP * 100)

func _recuperar() -> void:
	retirada_pendiente = false
	empuje = 0.0
	tiempo_retroceso = 0.0
	velocity.x = 0
	estado = Estado.RECUPERACION
	restante = 0.75

func _lanzamiento_aereo() -> void:
	if sprite.animation != &"Lanzar_daga":
		objetivo_daga = jugador.global_position
		sprite.play(&"Lanzar_daga")
	_soltar_daga(-sentido)

func _soltar_daga(direccion: float) -> void:
	# El brazo se extiende en el cuarto fotograma.
	if sprite.frame >= 3 and not daga_lanzada:
		daga_lanzada = true
		if daga_en_vuelo:
			return
		espera_daga = 1.0
		var mano := global_position + Vector2(direccion * 24, -4)
		lanzar_daga.emit(mano, objetivo_daga)

# Una sola decisión por amenaza. No puede cancelar ataques para defenderse.
func intentar_guardia(origen_x: float) -> void:
	if vida <= 0 or espera_guardia > 0 or not is_on_floor():
		return
	if estado not in [Estado.ACERCAMIENTO, Estado.ESPERA, Estado.AMAGO]:
		return
	if (origen_x - global_position.x) * sentido <= 0 or azar.randf() >= probabilidad_guardia:
		return
	estado = Estado.GUARDIA
	restante = 0.48
	espera_guardia = 1.6
	velocity.x = 0
	sprite.animation = &"Retroceso"
	sprite.pause()
	sprite.frame = 1
