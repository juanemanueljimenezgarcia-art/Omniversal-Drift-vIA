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
	var salto := false
	var carga := false
	var recuperacion := false
	for paso in 200:
		await physics_frame
		if bandido.estado == bandido.Estado.PREPARACION and bandido.restante < 0.18 and not salto:
			Input.action_press("saltar")
			salto = true
		elif salto:
			Input.action_release("saltar")
		if bandido.estado == bandido.Estado.EMBESTIDA and bandido.velocity.x > 0:
			carga = true
		if bandido.estado == bandido.Estado.RECUPERACION:
			recuperacion = true
			break
	if not (salto and carga and recuperacion and bandido.position.x > mary.position.x):
		fallar("Esquiva por salto y recuperación")
		return
	var inicio: float = bandido.position.x
	mary.position.x = 110
	for paso in 90:
		await physics_frame
	if bandido.position.x <= inicio + 30:
		fallar("Acercamiento lateral")
		return
	var evento := InputEventKey.new()
	evento.keycode = KEY_ESCAPE
	evento.pressed = true
	Input.parse_input_event(evento)
	if not await llegar(MAPA) or not current_scene.has_node("Bandido"):
		fallar("Regreso al bosque")
		return
	var archivo: String = get_meta("archivo_prueba")
	var progreso := ConfigFile.new()
	progreso.set_value("derrotados", "bosque_3_camino", true)
	if progreso.save(archivo) != OK:
		fallar("Guardado de prueba")
		return
	reload_current_scene()
	await scene_changed
	await physics_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(archivo))
	if current_scene.has_node("Bandido"):
		fallar("Persistencia anterior")
		return
	print("Encuentro y regreso correctos")
	quit()

func llegar(ruta: String) -> bool:
	for paso in 130:
		await physics_frame
		if current_scene and current_scene.scene_file_path == ruta:
			return true
	return false

func fallar(motivo: String) -> void:
	push_error(motivo)
	quit(1)
