extends Node2D

const MAPA := "res://Escenas/Escenarios/bosque_3.tscn"
@onready var mary := $Mary
@onready var bandido := $bandido
var impacto_pendiente := false
var terminado := false

func _ready() -> void:
	bandido.impacto.connect(_impacto)
	_actualizar_vida()
	mary.ataque_iniciado.connect(func(): impacto_pendiente = true)

func _physics_process(_delta: float) -> void:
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
	bandido.recibir_dano(mary.dano)
	if bandido.vida == 0:
		_finalizar(true)

func _actualizar_vida() -> void:
	$Interfaz/Vida.text = "Mary   %d / %d" % [mary.vida, mary.vida_maxima]

func _impacto(cantidad: int) -> void:
	if terminado:
		return
	mary.recibir_embestida(cantidad, bandido.global_position.x)
	_actualizar_vida()
	if mary.defendiendo:
		bandido.sprite.play("Retroceso")
	if mary.vida == 0:
		_finalizar(false)

func _finalizar(victoria: bool) -> void:
	terminado = true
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
