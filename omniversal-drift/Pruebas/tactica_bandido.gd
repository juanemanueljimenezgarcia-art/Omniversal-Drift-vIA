extends SceneTree

const ARENA := "res://Escenas/Esenario_combate/Bosque.tscn"

func _initialize() -> void:
	change_scene_to_file(ARENA)
	await scene_changed
	var mary := current_scene.get_node("Mary")
	var rival := current_scene.get_node("bandido")
	mary.position.x = rival.position.x + 110
	mary.sprite.flip_h = true
	Input.action_press("defender")
	var fintas := 0
	var anterior: int = rival.estado
	var inicio: float = rival.position.x
	var retrocedio := false
	for paso in 160:
		await physics_frame
		if rival.estado == rival.Estado.AMAGO and anterior != rival.estado:
			fintas += 1
		anterior = rival.estado
		if rival.position.x < inicio - 15:
			retrocedio = true
		if rival.estado == rival.Estado.PREPARACION:
			break
	Input.action_release("defender")
	if fintas != 1 or not retrocedio or rival.estado != rival.Estado.PREPARACION:
		return fallo("Debe fintar una vez y volver a entrar contra el escudo")

	change_scene_to_file(ARENA)
	await scene_changed
	rival = current_scene.get_node("bandido")
	for paso in 85:
		await physics_frame
	Input.action_press("ui_right")
	for paso in 6:
		await physics_frame
	Input.action_release("ui_right")
	if rival.velocity.x <= 200:
		return fallo("Debe recortar distancia si Mary se aleja")
	print("Finta, reentrada y persecución correctas")
	quit()

func fallo(motivo: String) -> void:
	push_error(motivo)
	quit(1)
