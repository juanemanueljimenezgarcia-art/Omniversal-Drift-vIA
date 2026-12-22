# godot --headless --fixed-fps 60 -s res://Pruebas/animaciones_mary.gd
extends SceneTree

func _initialize() -> void:
	var exploradora := preload("res://Personajes/Mary.tscn").instantiate()
	root.add_child(exploradora)
	await pasos(2)
	var sprite: AnimatedSprite2D = exploradora.sprite
	var caminatas := {
		"ui_left": "Caminar_lados_exploracion", "ui_right": "Caminar_lados_exploracion",
		"ui_up": "Caminar_Arriba", "ui_down": "Caminar_Abajo"
	}
	var reposo := {
		"ui_left": "Idle_4", "ui_right": "Idle_4",
		"ui_up": "Idle_5", "ui_down": "Idle_3"
	}
	if sprite.animation != &"Idle_3":
		return fallo("Reposo inicial")
	for accion in caminatas:
		Input.action_press(accion)
		await pasos(20)
		Input.action_release(accion)
		if sprite.animation != caminatas[accion] or sprite.frame == 0 or not sprite.is_playing():
			return fallo("Caminata " + accion)
		await pasos(20)
		if sprite.animation != reposo[accion] or sprite.flip_h != (accion == "ui_left"):
			return fallo("Orientación " + accion)
		if sprite.frame != 0 or exploradora.velocity != Vector2.ZERO:
			return fallo("Primer fotograma " + accion)
	exploradora.queue_free()
	await process_frame
	print("Exploración correcta en las cuatro direcciones")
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
