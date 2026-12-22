extends CharacterBody2D

enum Estado { PATRULLA, PERSECUCION }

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
		sprite.play("Idle")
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
		velocity = Vector2(0, velocity.y + 980.0 * delta)
		move_and_slide()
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

func recibir_dano(cantidad: int) -> void:
	if not modo_combate or vida <= 0 or cantidad <= 0:
		return
	vida = maxi(0, vida - cantidad)
	sprite.modulate = Color("ff625e")
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.18)

func _animar() -> void:
	if absf(velocity.y) > absf(velocity.x):
		sprite.flip_h = false
		sprite.play("Caminar_arriba" if velocity.y < 0 else "Caminar_abajo")
	else:
		sprite.flip_h = velocity.x < 0
		sprite.play("Caminar_lados")
