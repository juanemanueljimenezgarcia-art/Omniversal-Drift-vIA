extends SceneTree

func _initialize() -> void:
	for x in [-624.0, -210.0, 277.0]:
		change_scene_to_file("res://Escenas/Esenario_combate/Bosque.tscn")
		await scene_changed
		var mary := current_scene.get_node("Mary")
		var rival := current_scene.get_node("bandido")
		rival.position.x = x
		rival.set_physics_process(false)
		mary.position = rival.position + Vector2(0, -100)
		for paso in 55:
			await physics_frame
		if current_scene.cruce_aereo or not mary.is_on_floor() or absf(mary.position.y - rival.position.y) > 12:
			return fallo("Aterrizaje " + str([x, mary.position, rival.position]))
		var lado := signf(mary.position.x - rival.position.x)
		var accion := "ui_left" if lado > 0 else "ui_right"
		Input.action_press(accion)
		for paso in 30:
			await physics_frame
		Input.action_release(accion)
		if (mary.position.x - rival.position.x) * lado < 41.9:
			return fallo("Cruce en el suelo")
	change_scene_to_file("res://Escenas/Escenarios/bosque_3.tscn")
	await scene_changed
	var jugador := get_first_node_in_group("jugador")
	if jugador.get_node("CollisionMary").shape.size.y != 10 or current_scene.get_node("Bandido/CollisionBandido").shape.size.y != 10.5:
		return fallo("Colisiones de exploración")
	print("Aterrizaje, separación lateral y regreso a exploración correctos")
	quit()

func fallo(motivo: String) -> void:
	push_error(motivo)
	quit(1)
