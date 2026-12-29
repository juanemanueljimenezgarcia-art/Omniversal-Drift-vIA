
extends CharacterBody2D

signal ataque_iniciado
@export_range(0.1, 10.0, 0.1) var recarga_magia := 2.5
var espera_magia := 0.0
signal magia_lanzada(direccion: float)

@export_range(1, 100) var dano_magia := 1
@export_range(100, 1500) var velocidad_magia := 460.0

@export_range(1, 100) var vida_maxima := 5
@onready var vida := vida_maxima
var tiempo_dano := 0.0
@export_range(0, 10000) var impulso_retroceso := 600.0

@export_range(1, 100) var dano := 1
@export var alcance := 64.0

enum Modo {
	EXPLORACION,
	COMBATE
}

@export var modo_actual: Modo = Modo.EXPLORACION
@export var velocidad: float = 200.0
@export var gravedad: float = 980.0
@export var fuerza_salto: float = 400.0

@onready var sprite: AnimatedSprite2D = $AnimacionesMary

var victoria := false
var tiempo_quieta := 0.0
var atacando: bool = false
var defendiendo: bool = false


func _ready() -> void:
	if modo_actual == Modo.EXPLORACION:
		sprite.play(&"Idle_3")
	sprite.animation_finished.connect(animacion_terminada)
	sprite.frame_changed.connect(_soltar_magia)

func _soltar_magia() -> void:
	if atacando and sprite.animation == &"Magia" and sprite.frame == 3:
		espera_magia = recarga_magia
		magia_lanzada.emit(-1.0 if sprite.flip_h else 1.0)


func _physics_process(delta: float) -> void:

	match modo_actual:
		Modo.EXPLORACION:
			movimiento_exploracion()

		Modo.COMBATE:
			movimiento_combate(delta)

	move_and_slide()


# =====================================
# MODO EXPLORACION
# =====================================

func movimiento_exploracion() -> void:

	motion_mode = MOTION_MODE_FLOATING

	var direccion = Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)

	velocity = direccion * velocidad

	if direccion != Vector2.ZERO:

		if abs(direccion.x) > abs(direccion.y):
			sprite.flip_h = direccion.x < 0
			sprite.play("Caminar_lados_exploracion")

		else:
			sprite.flip_h = false

			if direccion.y < 0:
				sprite.play("Caminar_Arriba")
			else:
				sprite.play("Caminar_Abajo")

	else:
		match sprite.animation:
			&"Caminar_lados_exploracion":
				sprite.play(&"Idle_4")
			&"Caminar_Arriba":
				sprite.play(&"Idle_5")
			&"Caminar_Abajo":
				sprite.play(&"Idle_3")



# =====================================
# MODO COMBATE
# =====================================

func movimiento_combate(delta: float) -> void:

	espera_magia = maxf(0.0, espera_magia - delta)
	motion_mode = MOTION_MODE_GROUNDED

	if sprite.animation != &"Idle_1":
		tiempo_quieta = 0.0

	# Gravedad
	if not is_on_floor():
		velocity.y += gravedad * delta

	if victoria:
		velocity.x = 0
		if is_on_floor() and sprite.animation != &"Provocacion":
			sprite.play("Provocacion")
		return

	if tiempo_dano > 0 or vida == 0:
		tiempo_dano -= delta
		velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
		return

	# Mantener animacion de ataque
	if atacando:
		velocity.x = 0
		return

	# Defensa magica
	if Input.is_action_pressed("defender"):
		velocity.x = 0

		if not defendiendo:
			defendiendo = true
			sprite.play("Defensa_Mary")
			sprite.set_frame_and_progress(0, 0.0)

		return

	# Desactivar defensa al soltar la tecla
	if defendiendo:
		defendiendo = false

	# Movimiento horizontal
	var direccion = Input.get_axis(
		"ui_left",
		"ui_right"
	)

	velocity.x = direccion * velocidad

	if direccion != 0:
		sprite.flip_h = direccion < 0

	# Salto
	if Input.is_action_just_pressed("saltar") and is_on_floor():
		velocity.y = -fuerza_salto

	if espera_magia <= 0 and Input.is_action_just_pressed("magia"):
		atacando = true
		velocity.x = 0
		sprite.play(&"Magia", 2.0)
		return

	# Ataque
	if Input.is_action_just_pressed("atacar"):
		atacando = true
		velocity.x = 0
		var en_aire := not is_on_floor() or velocity.y < 0
		sprite.play("Ataque_aereo" if en_aire else "Ataque_Mary")
		ataque_iniciado.emit()
		return

	# Animaciones
	if not is_on_floor() or velocity.y < 0:
		sprite.play("Salto_Mary")

	elif direccion != 0:
		sprite.play("Caminar_lados")

	else:
		# Una acción o movimiento puede interrumpir el gesto en cualquier momento.
		if Input.is_action_just_pressed("provocar"):
			sprite.play("Provocacion")
		elif sprite.animation in [&"Provocacion", &"Inactivo"] and sprite.is_playing():
			return
		else:
			tiempo_quieta += delta
			sprite.play("Inactivo" if tiempo_quieta >= 4.0 else "Idle_1")


# =====================================
# FINALIZACION DE ANIMACIONES
# =====================================

func animacion_terminada() -> void:

	if sprite.animation in [&"Ataque_Mary", &"Ataque_aereo", &"Magia"]:
		atacando = false

	elif sprite.animation == "Defensa_Mary":
		if defendiendo:
			sprite.pause()
			sprite.frame = sprite.sprite_frames.get_frame_count("Defensa_Mary") - 1

func recibir_embestida(cantidad: int, origen_x: float) -> void:
	if modo_actual != Modo.COMBATE or vida <= 0:
		return
	var lado := signf(origen_x - global_position.x)
	var frente := -1.0 if sprite.flip_h else 1.0
	if defendiendo and lado == frente:
		sprite.modulate = Color("70eeff")
	else:
		vida = maxi(0, vida - cantidad)
		atacando = false
		defendiendo = false
		velocity.x = -lado * impulso_retroceso
		tiempo_dano = 0.35
		sprite.play("Muerte_Mary" if vida == 0 else "Daño")
		sprite.modulate = Color("ff7566")
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)
