# godot --headless --fixed-fps 60 -s res://Pruebas/animaciones_mary.gd
extends SceneTree

func _initialize() -> void:
	change_scene_to_file("res://Escenas/Esenario_combate/Bosque.tscn")
	await scene_changed
	var mary := current_scene.get_node("Mary")
	var rival := current_scene.get_node("bandido")
	rival.set_physics_process(false)
	await pasos(260)
	if mary.sprite.animation != &"Inactivo":
		return fallo("Inactividad")
	await pulsar("provocar")
	if mary.sprite.animation != &"Provocacion":
		return fallo("Provocación")
	Input.action_press("defender")
	await pasos(3)
	if mary.sprite.animation != &"Defensa_Mary":
		return fallo("Cancelación con defensa")
	Input.action_release("defender")
	await pasos(2)
	mary.position.x = rival.position.x + 54
	mary.sprite.flip_h = true
	await pulsar("saltar")
	await pasos(26)
	await pulsar("atacar")
	if mary.sprite.animation != &"Ataque_aereo":
		return fallo("Ataque durante el salto")
	await pasos(36)
	if rival.vida != rival.vida_maxima - 1 or mary.atacando:
		return fallo("Impacto aéreo o fin de ataque")
	rival.impacto.emit(mary.vida)
	await pasos(56)
	if mary.sprite.animation != &"Muerte_Mary" or mary.sprite.frame != 4 or mary.sprite.is_playing():
		return fallo("Último fotograma de la derrota")
	print("Inactividad, provocación, defensa, ataque aéreo y muerte correctos")
	quit()

func pasos(cantidad: int) -> void:
	for i in cantidad:
		await physics_frame

func pulsar(accion: String) -> void:
	Input.action_press(accion)
	await physics_frame
	Input.action_release(accion)
	await physics_frame

func fallo(motivo: String) -> void:
	push_error(motivo)
	quit(1)
