# Main scene: set as the project's main scene and loads headless with the
# terrain, the obstacle blocks, the player and the camera.
#
# The runner calls the tests before its root enters the tree, so the scene is
# only loaded and instantiated here; it is never run inside a tree.
extends RefCounted

const MAIN_SCENE := "res://scenes/main.tscn"
const TERRAIN_SIZE := 100.0  # meters; 1 m per tile


func test_main_scene_is_configured() -> Variant:
	var configured := str(ProjectSettings.get_setting("application/run/main_scene"))
	if configured != MAIN_SCENE:
		return "application/run/main_scene esperado '%s', veio '%s'" % [MAIN_SCENE, configured]
	if not ResourceLoader.exists(MAIN_SCENE):
		return "a cena principal nao existe em %s" % MAIN_SCENE
	return true


func test_main_scene_loads_headless() -> Variant:
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		return "a cena principal nao carregou"
	var scene := packed.instantiate() as Node3D
	if scene == null:
		return "a cena principal nao instanciou um Node3D"
	var result: Variant = _check_structure(scene)
	scene.free()
	return result


func _check_structure(scene: Node3D) -> Variant:
	if not scene.transform.is_equal_approx(Transform3D.IDENTITY):
		return "a cena principal nao esta na origem do mundo"

	var ground := scene.get_node_or_null("Ground") as MeshInstance3D
	if ground == null or not (ground.mesh is BoxMesh):
		return "terreno Ground nao encontrado ou sem BoxMesh"
	var ground_size := (ground.mesh as BoxMesh).size
	if ground_size.x != TERRAIN_SIZE or ground_size.z != TERRAIN_SIZE:
		return "terreno esperado %s m x %s m, veio %s x %s" % [
			TERRAIN_SIZE, TERRAIN_SIZE, ground_size.x, ground_size.z
		]
	if ground.position.y + ground_size.y / 2.0 != 0.0:
		return "o topo do terreno nao esta em y = 0"

	var obstacles := scene.get_node_or_null("Obstacles")
	if obstacles == null or obstacles.get_child_count() == 0:
		return "nenhum bloco de obstaculo"
	for block in obstacles.get_children():
		if not (block is MeshInstance3D) or not ((block as MeshInstance3D).mesh is BoxMesh):
			return "bloco %s nao e uma caixa" % block.name

	var player := scene.get_node_or_null("Player")
	if player == null or not _has_script(player, "res://view/player.gd"):
		return "jogador sem o script view/player.gd"
	var capsule := player.get_node_or_null("Mesh") as MeshInstance3D
	if capsule == null or not (capsule.mesh is CapsuleMesh):
		return "jogador nao e uma capsula"

	var rig := scene.get_node_or_null("CameraRig")
	if rig == null or not _has_script(rig, "res://view/third_person_camera.gd"):
		return "rig de camera sem o script view/third_person_camera.gd"
	var camera := rig.get_node_or_null("Camera") as Camera3D
	if camera == null or not camera.current:
		return "camera principal nao encontrada"

	if not (scene.get_node_or_null("Sun") is DirectionalLight3D):
		return "luz Sun nao encontrada"
	if not (scene.get_node_or_null("WorldEnvironment") is WorldEnvironment):
		return "WorldEnvironment nao encontrado"

	for node in scene.find_children("*", "MeshInstance3D", true, false):
		if not ((node as MeshInstance3D).mesh.material is StandardMaterial3D):
			return "%s sem material de cor solida" % node.name
	return true


func _has_script(node: Node, path: String) -> bool:
	var script := node.get_script() as Script
	return script != null and script.resource_path == path
