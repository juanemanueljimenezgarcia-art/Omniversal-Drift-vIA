# Ejecutar con godot --headless --fixed-fps 60 -s res://Pruebas/combate.gd
extends SceneTree

func _initialize() -> void:
	# No tocar la partida real. La prueba redirige el guardado del bandido.
	set_meta("archivo_prueba", "user://prueba_%d.cfg" % Time.get_ticks_usec())
	change_scene_to_file("res://Escenas/Escenarios/bosque_3.tscn")
	await scene_changed
	var mary := current_scene.get_node("Mary")
	var bandido := current_scene.get_node("Bandido")
	for paso in 35:
		await physics_frame
	if bandido.position.x <= 320:
		quit(1)
		return
	for intento in 2:
		mary.position = Vector2(260, 464)
		for paso in 160:
			await physics_frame
			if paused:
				break
		if not paused:
			quit(1)
			return
		var duelo := bandido.get_node("Duelo")
		var inicio: Vector2 = mary.position
		for paso in 24:
			await physics_frame
		if intento == 0:
			pulsar(duelo, KEY_SPACE)
			pulsar(duelo, KEY_SHIFT)
			for paso in 6:
				await physics_frame
			if duelo.mary.position.y >= duelo.PISO or duelo.mary.position.x <= 170:
				quit(1)
				return
		for paso in 1200:
			if intento == 1 and paso % 25 == 0:
				pulsar(duelo, KEY_K if paso == 0 else KEY_J)
			await physics_frame
			if not paused:
				break
		var esperado: Vector2 = inicio if intento else current_scene.get_node("EntradaBosque3_1").position
		if paused or mary.position != esperado:
			quit(1)
			return
		await physics_frame
	reload_current_scene()
	await scene_changed
	await process_frame
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(get_meta("archivo_prueba")))
	quit(int(current_scene.has_node("Bandido")))

func pulsar(duelo: Node, tecla: Key) -> void:
	var evento := InputEventKey.new()
	evento.keycode = tecla
	evento.pressed = true
	duelo._input(evento)
