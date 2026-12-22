# godot --headless --fixed-fps 60 -s res://Pruebas/combate.gd
extends SceneTree

const MAPA = "res://Escenas/Escenarios/bosque_3.tscn"
const ARENA = "res://Escenas/Esenario_combate/Bosque.tscn"

func _initialize() -> void:
	set_meta("archivo_prueba", "user://prueba_%d.cfg" % Time.get_ticks_usec())
	change_scene_to_file(MAPA)
	await scene_changed
	var mary := get_first_node_in_group("jugador") as CharacterBody2D
	var bandido := current_scene.get_node("Bandido")
	for paso in 35:
		await physics_frame
	if not mary or bandido.position.x <= 320:
		fallar("Grupo o patrulla")
		return
	mary.position = Vector2(260, 464)
	for paso in 6:
		await physics_frame
	if bandido.velocity.x >= -100:
		fallar("Persecución")
		return
	if not await llegar(ARENA):
		fallar("Contacto")
		return
	mary = get_first_node_in_group("jugador")
	bandido = current_scene.get_node("bandido")
	if mary.modo_actual != mary.Modo.COMBATE or not bandido.modo_combate:
		fallar("Modos de combate")
		return
	var origen: float = bandido.position.x
	await atacar()
	if bandido.vida != 3 or bandido.position.x != origen:
		fallar("Ataque lejano o movimiento del muñeco")
		return
	mary.position.x = origen + 54
	mary.sprite.flip_h = false
	await atacar()
	if bandido.vida != 3:
		fallar("Ataque de espaldas")
		return
	mary.sprite.flip_h = true
	for vida in [2, 1]:
		await atacar()
		if bandido.vida != vida:
			fallar("Daño por ataque")
			return
	await atacar()
	if not current_scene.terminado or bandido.vida != 0:
		fallar("Victoria")
		return
	if not await llegar(MAPA):
		fallar("Regreso al bosque")
		return
	await physics_frame
	mary = get_first_node_in_group("jugador")
	if current_scene.has_node("Bandido") or mary.position.distance_to(Vector2(260,464)) > 1:
		fallar("Punto de retorno o persistencia")
		return
	reload_current_scene()
	await scene_changed
	await physics_frame
	var archivo: String = get_meta("archivo_prueba")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))
	if current_scene.has_node("Bandido"):
		fallar("Reaparición tras recargar")
		return
	# Abrir el combate directamente equivale a una prueba desde el editor.
	change_scene_to_file(ARENA)
	await scene_changed
	var arena := current_scene
	mary = get_first_node_in_group("jugador")
	mary.position.x = -347
	mary.sprite.flip_h = false
	for paso in 3:
		await atacar()
	for paso in 100:
		await physics_frame
	if current_scene == arena or current_scene.scene_file_path != ARENA or FileAccess.file_exists(archivo):
		fallar("Reinicio de práctica")
		return
	print("Daño, victoria, retorno, persistencia y práctica correctos")
	quit()

func atacar() -> void:
	Input.action_press("atacar")
	await physics_frame
	Input.action_release("atacar")
	for paso in 36:
		await physics_frame

func llegar(ruta: String) -> bool:
	for paso in 130:
		await physics_frame
		if current_scene and current_scene.scene_file_path == ruta:
			return true
	return false

func fallar(motivo: String) -> void:
	push_error(motivo)
	quit(1)
