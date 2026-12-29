# Smoke test: the project loads and runs in headless mode.
extends RefCounted


func test_project_loads_headless() -> Variant:
	var display := DisplayServer.get_name()
	if display != "headless":
		return "DisplayServer esperado 'headless', veio '%s'" % display

	if not FileAccess.file_exists("res://project.godot"):
		return "res://project.godot nao encontrado"

	var project_name := str(ProjectSettings.get_setting("application/config/name"))
	if project_name != "Duality":
		return "application/config/name esperado 'Duality', veio '%s'" % project_name

	var renderer := str(ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	if renderer != "gl_compatibility":
		return "rendering_method esperado 'gl_compatibility', veio '%s'" % renderer

	var version := Engine.get_version_info()
	var major := int(version.get("major", 0))
	var minor := int(version.get("minor", 0))
	if major != 4 or minor < 8:
		return "Godot 4.8 ou superior esperado, veio %d.%d" % [major, minor]

	return true
