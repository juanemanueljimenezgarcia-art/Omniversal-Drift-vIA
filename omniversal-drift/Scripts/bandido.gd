extends CharacterBody2D

enum Estado { PATRULLA, PERSECUCION, ACERCAMIENTO, PREPARACION, EMBESTIDA, RECUPERACION }

@export var modo_combate := false
@export var identificador := ""
@export_file("*.tscn") var escenario_combate: String
@export var recorrido := 100.0
@export var deteccion := 215.0
@export var velocidad_patrulla := 58.0
@export var velocidad_persecucion := 157.0
@export var alcance := 118.0
@export var velocidad_embestida := 380.0

@onready var origen := global_position
@onready var sprite: AnimatedSprite2D = $Animacionbandido
var jugador: CharacterBody2D
var estado := Estado.PATRULLA
var sentido := 1.0
var restante := 0.0

func _ready() -> void:
	if modo_combate:
		motion_mode = MOTION_MODE_GROUNDED
		# Dar tiempo para orientarse al entrar en la arena.
		estado = Estado.ACERCAMIENTO
		restante = 0.8
	else:
		motion_mode = MOTION_MODE_FLOATING
		var guardado := ConfigFile.new()
		var archivo: String = get_tree().get_meta("archivo_prueba", "user://bandidos.cfg")
		if guardado.load(archivo) == OK and guardado.get_value("derrotados", identificador, false):
			queue_free()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(jugador):
		jugador = get_tree().get_first_node_in_group("jugador") as CharacterBody2D
		if not jugador:
			return
	var diferencia := jugador.global_position - global_position
	if modo_combate:
		_combatir(diferencia, delta)
	else:
		_explorar(diferencia)
	_animar()
	move_and_slide()
	if modo_combate:
		return
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() == jugador:
			if not escenario_combate.is_empty():
				Global.cambiar_escena(escenario_combate, "")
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

func _combatir(diferencia: Vector2, delta: float) -> void:
	restante -= delta
	velocity.y += 980.0 * delta
	velocity.x = 0
	# Mantener el rumbo durante la preparación y la carga para permitir esquivarla.
	match estado:
		Estado.ACERCAMIENTO:
			sentido = 1.0 if diferencia.x >= 0 else -1.0
			if restante > 0:
				return
			if absf(diferencia.x) <= alcance and absf(diferencia.y) < 40 and is_on_floor():
				estado = Estado.PREPARACION
				restante = 0.5
			elif absf(diferencia.x) > 48:
				velocity.x = sentido * 115
		Estado.PREPARACION:
			if restante <= 0:
				estado = Estado.EMBESTIDA
				restante = 0.34
		Estado.EMBESTIDA:
			velocity.x = sentido * velocidad_embestida
			if restante <= 0 or is_on_wall():
				velocity.x = 0
				estado = Estado.RECUPERACION
				restante = 0.85
		Estado.RECUPERACION:
			if restante <= 0:
				estado = Estado.ACERCAMIENTO
	# No perseguir a Mary fuera del suelo transitable.
	if velocity.x != 0 and is_on_floor():
		var pies := global_position + Vector2(signf(velocity.x) * 24, 25)
		var rayo := PhysicsRayQueryParameters2D.create(pies, pies + Vector2.DOWN * 24, collision_mask, [get_rid(), jugador.get_rid()])
		if get_world_2d().direct_space_state.intersect_ray(rayo).is_empty():
			velocity.x = 0

func _animar() -> void:
	sprite.modulate = Color("ffac76") if estado == Estado.PREPARACION else Color.WHITE
	if modo_combate:
		sprite.flip_h = sentido < 0
		sprite.speed_scale = 2.0 if estado == Estado.EMBESTIDA else 1.0
		sprite.play("Caminar_lados" if velocity.x != 0 else "Idle")
	elif absf(velocity.y) > absf(velocity.x):
		sprite.flip_h = false
		sprite.play("Caminar_arriba" if velocity.y < 0 else "Caminar_abajo")
	else:
		sprite.flip_h = velocity.x < 0
		sprite.play("Caminar_lados")
