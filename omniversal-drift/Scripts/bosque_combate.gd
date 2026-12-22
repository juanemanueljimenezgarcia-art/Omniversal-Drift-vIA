extends Node2D

const MAPA := "res://Escenas/Escenarios/bosque_3.tscn"
@onready var mary := $Mary
@onready var bandido := $bandido
var impacto_pendiente := false
var terminado := false

func _ready() -> void:
	mary.ataque_iniciado.connect(func(): impacto_pendiente = true)

func _physics_process(_delta: float) -> void:
	if terminado or not impacto_pendiente or not mary.atacando:
		return
	# La daga se extiende en los fotogramas 3 y 4 de los cinco del ataque.
	if mary.sprite.animation != &"Ataque_Mary" or mary.sprite.frame not in [2, 3]:
		return
	var distancia: Vector2 = bandido.global_position - mary.global_position
	var frente := -1 if mary.sprite.flip_h else 1
	if distancia.x * frente <= 0 or absf(distancia.x) > mary.alcance or absf(distancia.y) > 34:
		return
	impacto_pendiente = false
	bandido.recibir_dano(mary.dano)
	if bandido.vida == 0:
		_victoria()

func _victoria() -> void:
	terminado = true
	bandido.hide()
	bandido.process_mode = Node.PROCESS_MODE_DISABLED
	mary.set_physics_process(false)
	$Interfaz/Victoria.show()
	var practica := Global.enemigo_actual.is_empty()
	if not practica:
		Global.derrotados[Global.enemigo_actual] = true
		Global.volver_al_encuentro = true
		Global.enemigo_actual = ""
	await get_tree().create_timer(1.1).timeout
	if practica:
		# F6 permite repetir la prueba sin afectar a la partida.
		get_tree().reload_current_scene()
	else:
		Global.cambiar_escena(MAPA, "")

func _unhandled_key_input(event: InputEvent) -> void:
	if not terminado and event.is_pressed() and not event.is_echo() and event.keycode == KEY_ESCAPE:
		Global.enemigo_actual = ""
		Global.cambiar_escena(MAPA, "EntradaBosque3_1")
