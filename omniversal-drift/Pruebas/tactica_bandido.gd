extends SceneTree

const ARENA := "res://Escenas/Esenario_combate/Bosque.tscn"

func _initialize() -> void:
	change_scene_to_file(ARENA)
	await scene_changed
	var mary := current_scene.get_node("Mary")
	var rival := current_scene.get_node("bandido")
	mary.position.x = rival.position.x + 110
	for i in 10:
		await physics_frame
	var elecciones := {}
	# Repetir la misma apertura sin depender del azar del equipo.
	for semilla in 150:
		rival.azar.seed = semilla
		rival.estado = rival.Estado.ACERCAMIENTO
		rival.ultimo_ataque = rival.Estado.ACERCAMIENTO
		rival.amago_usado = false
		rival.decidir_en = 0
		rival.restante = 0
		rival._buscar_apertura(mary.position - rival.position)
		elecciones[rival.estado] = semilla
	for accion in [rival.Estado.PREPARACION, rival.Estado.DAGA_SUELO, rival.Estado.PREPARAR_SALTO, rival.Estado.ESPERA, rival.Estado.AMAGO]:
		if not elecciones.has(accion):
			return fallo("Falta una opción " + str(accion))
	for caso in ["golpe", "escudo", "salto", "interrupcion", "finta"]:
		change_scene_to_file(ARENA)
		await scene_changed
		mary = current_scene.get_node("Mary")
		rival = current_scene.get_node("bandido")
		mary.position.x = rival.position.x + 110
		mary.sprite.flip_h = true
		var accion: int = rival.Estado.AMAGO if caso == "finta" else rival.Estado.DAGA_SUELO
		rival.azar.seed = elecciones[accion]
		var disparos := []
		rival.lanzar_daga.connect(func(origen, _destino): disparos.append(origen))
		for i in 110:
			await physics_frame
			if rival.estado == accion:
				break
		if rival.estado != accion or not rival.is_on_floor():
			return fallo("Apertura " + caso)
		if caso == "escudo":
			Input.action_press("defender")
		elif caso == "salto":
			Input.action_press("saltar")
		elif caso == "interrupcion":
			rival.recibir_dano(1, mary.position.x)
		var inicio: float = rival.position.x
		for i in 34:
			await physics_frame
		Input.action_release("defender")
		Input.action_release("saltar")
		if caso == "finta":
			if rival.position.x >= inicio or rival.estado == rival.Estado.AMAGO:
				return fallo("Finta sin retirada o sin salida")
			continue
		var dano := 1 if caso == "golpe" else 0
		if mary.vida != mary.vida_maxima - dano or disparos.size() != (0 if caso == "interrupcion" else 1):
			return fallo("Lanzamiento terrestre " + caso)
	change_scene_to_file(ARENA)
	await scene_changed
	rival = current_scene.get_node("bandido")
	rival.azar.seed = 17
	rival.peso_daga = 0
	rival.peso_salto = 0
	rival.amago_usado = true
	for paso in 80:
		await physics_frame
	Input.action_press("ui_right")
	for paso in 12:
		await physics_frame
	Input.action_release("ui_right")
	if rival.velocity.x <= 200:
		return fallo("Persecución al alejarse Mary")
	print("Aperturas variadas, finta, daga terrestre, bloqueo, salto e interrupción correctos")
	quit()

func fallo(motivo: String) -> void:
	push_error(motivo)
	quit(1)
