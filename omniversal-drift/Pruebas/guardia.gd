extends SceneTree

func _initialize() -> void:
	change_scene_to_file("res://Escenas/Esenario_combate/Bosque.tscn")
	await scene_changed
	var mary := current_scene.get_node("Mary")
	var rival := current_scene.get_node("bandido")
	var barra := current_scene.get_node("Interfaz/Recarga")
	rival.probabilidad_guardia = 1.0
	mary.sprite.flip_h = true
	await pasos(8)
	await disparar()
	await pasos(33)
	if rival.estado != rival.Estado.GUARDIA or rival.vida != rival.vida_maxima:
		return fallo("Bloqueo frontal de magia")
	if barra.value <= 0 or barra.value >= 1:
		return fallo("Progreso de recarga")
	rival.recibir_dano(1, rival.position.x - 50)
	if rival.vida != rival.vida_maxima - 1:
		return fallo("Golpe por la espalda")
	rival.set_physics_process(false)
	await disparar()
	if mary.atacando:
		return fallo("Disparo durante recarga")
	await pasos(145)
	if barra.value != 1:
		return fallo("Fin de recarga")
	await disparar()
	if not mary.atacando:
		return fallo("Segundo lanzamiento")
	change_scene_to_file("res://Escenas/Esenario_combate/Bosque.tscn")
	await scene_changed
	mary = current_scene.get_node("Mary")
	rival = current_scene.get_node("bandido")
	rival.probabilidad_guardia = 1.0
	await pasos(8)
	rival.pausa_retirada = 0.2
	mary.position.x = rival.position.x + 54
	mary.sprite.flip_h = true
	Input.action_press("atacar")
	await pasos(2)
	Input.action_release("atacar")
	if rival.estado != rival.Estado.GUARDIA:
		return fallo("Guardia ante ataque cuerpo a cuerpo")
	await pasos(32)
	if rival.vida != rival.vida_maxima or rival.estado != rival.Estado.RECUPERACION:
		return fallo("Bloqueo o recuperación")
	print("Guardia ante magia y daga, daño trasero y recarga correctos")
	quit()

func disparar() -> void:
	Input.action_press("magia")
	await pasos(2)
	Input.action_release("magia")

func pasos(n: int) -> void:
	for i in n:
		await physics_frame

func fallo(motivo: String) -> void:
	push_error(motivo)
	quit(1)
