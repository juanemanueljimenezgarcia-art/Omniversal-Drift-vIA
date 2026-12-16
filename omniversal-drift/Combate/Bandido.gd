extends CharacterBody2D

const DUELO = preload("res://Combate/Bosque.tscn")
var archivo := "user://bandidos.cfg"
@export var identificador := "bosque_3_camino"
@onready var origen := position
@onready var mary := get_tree().get_first_node_in_group("jugador") as CharacterBody2D
var sentido := 1
var persigue := false
var progreso := ConfigFile.new()

func _ready() -> void:
	if get_tree().has_meta("archivo_prueba"):
		archivo = get_tree().get_meta("archivo_prueba")
	if FileAccess.file_exists(archivo):
		if progreso.load(archivo) != OK:
			push_error("No se pudo leer el progreso de bandidos")
			return
		if progreso.get_value("derrotados", identificador, false):
			queue_free()

func _physics_process(delta: float) -> void:
	var distancia := position.distance_to(mary.position)
	persigue = distancia < (320 if persigue else 215)
	var destino := origen + Vector2(100 * sentido, 0)
	if persigue:
		destino = mary.position
	elif position.distance_to(destino) < 4:
		sentido *= -1
	velocity = position.direction_to(destino) * (157 if persigue else 58)
	$Figura.avanzar(delta, velocity.x if absf(velocity.x) > 1 else velocity.y)
	move_and_slide()
	$Aviso.visible = persigue
	for i in get_slide_collision_count():
		var choque := get_slide_collision(i)
		if choque.get_collider() == mary:
			set_physics_process(false)
			_iniciar.call_deferred()
			return
		if not persigue:
			sentido *= -1

func _iniciar() -> void:
	var duelo := DUELO.instantiate()
	duelo.finalizado.connect(_terminar)
	get_tree().paused = true
	add_child(duelo)

func _terminar(victoria: bool) -> void:
	get_tree().paused = false
	if victoria:
		progreso.set_value("derrotados", identificador, true)
		if progreso.save(archivo) != OK:
			push_error("No se pudo guardar la victoria")
		queue_free()
	else:
		mary.position = get_parent().get_node("EntradaBosque3_1").position
		mary.velocity = Vector2.ZERO
		position = origen
		persigue = false
		set_physics_process(true)
