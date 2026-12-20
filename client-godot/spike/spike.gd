# Entrada da cena do spike de visual (DM-14 e DM-15).
#
# Monta por codigo o conteudo do spike de forma basica do Godot:
# terreno plano grande, obstaculos (caixas), luz direcional, rig de camera
# em terceira pessoa, o jogador (capsula) com movimento WASD relativo a
# camera, os mobs (capsulas), os presets de qualidade e o overlay de
# desempenho.
#
# Tudo aqui e arte provisoria: formas basicas do Godot, cor solida por
# papel, sem textura (D10). Sem sim, sem rede, sem regras de jogo.
extends Node3D

const PlayerView := preload("res://spike/player_view.gd")
const CameraRig := preload("res://spike/camera_rig.gd")
const MobSpawner := preload("res://spike/mob_spawner.gd")
const QualityPresets := preload("res://spike/quality_presets.gd")
const PerfOverlay := preload("res://spike/perf_overlay.gd")

# Cores solidas por papel (sem textura).
const COR_TERRENO := Color(0.30, 0.42, 0.26)
const COR_OBSTACULO := Color(0.55, 0.38, 0.24)
const COR_SOMBRA := Color(0.16, 0.18, 0.16)

const LADO_TERRENO := 120.0
const ALTURA_TERRENO := 1.0

# Posicoes fixas dos obstaculos (xz no plano) e tamanho (x, y, z). A base de
# cada caixa fica no chao (y = tamanho.y / 2) para que as caixas bloqueiem
# de verdade a linha de visada da camera.
const OBSTACULOS := [
	{"xz": Vector2(8.0, 6.0), "tamanho": Vector3(2.0, 4.0, 2.0)},
	{"xz": Vector2(-6.0, 10.0), "tamanho": Vector3(3.0, 3.0, 1.5)},
	{"xz": Vector2(12.0, -8.0), "tamanho": Vector3(2.0, 6.0, 2.0)},
	{"xz": Vector2(-10.0, -4.0), "tamanho": Vector3(4.0, 3.0, 1.0)},
	{"xz": Vector2(2.0, -14.0), "tamanho": Vector3(2.5, 5.0, 2.5)},
	{"xz": Vector2(-2.0, 18.0), "tamanho": Vector3(3.0, 2.5, 3.0)},
]

# Teclas do spike (DM-15).
# N: cicla a quantidade de mobs (50 -> 100 -> 300).
# P: alterna o preset de qualidade (Minimo <-> Alto).
const TECLA_MOBS := KEY_N
const TECLA_PRESET := KEY_P

# Referencias da cena, montadas em construir().
var _luz_direcional: DirectionalLight3D = null
var _spawner: Node = null
var _presets: Node = null
var _overlay: Node = null


func _ready() -> void:
	construir()


# Monta o conteudo do spike. E idempotente: chamar de novo nao duplica
# terreno, obstaculos, luz, camera, jogador, mobs, presets e overlay. O
# _ready() chama este metodo e o teste headless tambem, para nao depender
# do ciclo de vida da arvore.
func construir() -> void:
	# Movimento por frame sem acumular eventos entre frames.
	Input.set_use_accumulated_input(false)

	_criar_terreno()
	_criar_obstaculos()
	_criar_luz()
	_criar_camera()
	_criar_jogador()
	_criar_mobs()
	_criar_presets()
	_criar_overlay()


func _criar_terreno() -> void:
	if get_node_or_null("Terreno") != null:
		return

	var malha := BoxMesh.new()
	malha.size = Vector3(LADO_TERRENO, ALTURA_TERRENO, LADO_TERRENO)
	malha.material = _material(COR_TERRENO)

	var terreno := MeshInstance3D.new()
	terreno.name = "Terreno"
	terreno.mesh = malha
	terreno.position = Vector3(0.0, -ALTURA_TERRENO * 0.5, 0.0)
	terreno.add_to_group("terreno")
	add_child(terreno)

	# Corpo estatico para o raycast da camera nao atravessar o terreno.
	var colisao := StaticBody3D.new()
	colisao.name = "ColisaoTerreno"
	colisao.collision_layer = 1
	colisao.collision_mask = 1
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(LADO_TERRENO, ALTURA_TERRENO, LADO_TERRENO)
	forma.shape = caixa
	colisao.add_child(forma)
	colisao.position = Vector3(0.0, -ALTURA_TERRENO * 0.5, 0.0)
	add_child(colisao)


func _criar_obstaculos() -> void:
	for i in OBSTACULOS.size():
		if get_node_or_null("Obstaculo%d" % i) != null:
			continue
		var dados: Dictionary = OBSTACULOS[i]
		var tamanho: Vector3 = dados["tamanho"]
		var xz: Vector2 = dados["xz"]
		# Base da caixa no chao.
		var pos := Vector3(xz.x, tamanho.y * 0.5, xz.y)

		var malha := BoxMesh.new()
		malha.size = tamanho
		malha.material = _material(COR_OBSTACULO)

		var obstaculo := MeshInstance3D.new()
		obstaculo.name = "Obstaculo%d" % i
		obstaculo.mesh = malha
		obstaculo.position = pos
		obstaculo.add_to_group("obstaculo")
		add_child(obstaculo)

		# Corpo estatico: a camera encurta a distancia ao encontrar a caixa.
		var colisao := StaticBody3D.new()
		colisao.name = "ColisaoObstaculo%d" % i
		colisao.collision_layer = 1
		colisao.collision_mask = 1
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = tamanho
		forma.shape = caixa
		colisao.add_child(forma)
		colisao.position = pos
		add_child(colisao)


func _criar_luz() -> void:
	var luz: DirectionalLight3D = get_node_or_null("LuzDirecional")
	if luz == null:
		luz = DirectionalLight3D.new()
		luz.name = "LuzDirecional"
		luz.rotation_degrees = Vector3(-55.0, -40.0, 0.0)
		luz.light_energy = 1.1
		luz.shadow_enabled = true
		add_child(luz)

	# O preset de qualidade controla a sombra desta luz.
	_luz_direcional = luz

	if get_node_or_null("Ambiente") != null:
		return

	var ambiente := WorldEnvironment.new()
	ambiente.name = "Ambiente"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = COR_SOMBRA
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.48, 0.55)
	env.ambient_light_energy = 0.6
	ambiente.environment = env
	add_child(ambiente)


func _criar_camera() -> void:
	var rig: Node = get_node_or_null("CameraRig")
	if rig == null:
		rig = CameraRig.new()
		rig.name = "CameraRig"
		add_child(rig)

	# _ready() pode nao rodar no modo headless do runner, entao a camera e
	# construida de forma explicita aqui.
	if rig.has_method("construir"):
		rig.call("construir")


func _criar_jogador() -> void:
	var jogador: Node = get_node_or_null("Player")
	if jogador == null:
		jogador = PlayerView.new()
		jogador.name = "Player"
		jogador.position = Vector3(0.0, 0.0, 0.0)
		add_child(jogador)

	# O vinculo com o rig e feito por codigo: o NodePath do .tscn nao e
	# convertido sozinho para a propriedade tipada.
	var rig: Node = get_node_or_null("CameraRig")
	if rig != null:
		jogador.set("camera_rig", rig)

	# A capsula e criada de forma explicita: o _ready() do jogador pode nao
	# rodar no modo headless do runner.
	if jogador.has_method("construir"):
		jogador.call("construir")


func _material(cor: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.9
	mat.metallic = 0.0
	return mat


# Cria o spawner de mobs (DM-15). Idempotente.
func _criar_mobs() -> void:
	var spawner: Node = get_node_or_null("MobSpawner")
	if spawner == null:
		spawner = MobSpawner.new()
		spawner.name = "MobSpawner"
		add_child(spawner)
	_spawner = spawner

	# _ready() pode nao rodar no modo headless do runner, entao o spawner e
	# construido de forma explicita aqui.
	if spawner.has_method("construir"):
		spawner.call("construir")


# Cria o no de presets de qualidade (DM-15). Idempotente.
func _criar_presets() -> void:
	var presets: Node = get_node_or_null("QualityPresets")
	if presets == null:
		presets = QualityPresets.new()
		presets.name = "QualityPresets"
		add_child(presets)
	_presets = presets

	# A luz e o viewport sao entregues ao preset: a sombra e controlada
	# pela luz direcional e o MSAA pelo viewport da raiz.
	if presets.has_method("definir_luz"):
		presets.call("definir_luz", _luz_direcional)

	if is_inside_tree():
		var viewport := get_viewport()
		if viewport != null and presets.has_method("definir_viewport"):
			presets.call("definir_viewport", viewport)

	# _ready() pode nao rodar no modo headless do runner, entao o preset e
	# aplicado de forma explicita aqui.
	if presets.has_method("aplicar"):
		presets.call("aplicar", presets.get("preset_atual"))


# Cria o overlay de desempenho (DM-15). Idempotente.
func _criar_overlay() -> void:
	var overlay: Node = get_node_or_null("PerfOverlay")
	if overlay == null:
		overlay = PerfOverlay.new()
		overlay.name = "PerfOverlay"
		add_child(overlay)
	_overlay = overlay

	# _ready() pode nao rodar no modo headless do runner, entao o overlay e
	# construido de forma explicita aqui.
	if overlay.has_method("construir"):
		overlay.call("construir")

	# O overlay le o preset direto do no de presets a cada atualizacao,
	# entao o texto nunca mostra estado velho.
	if overlay.has_method("definir_fonte_preset"):
		overlay.call("definir_fonte_preset", _presets)


# Manda o estado do preset para o overlay.
func _atualizar_overlay() -> void:
	if _overlay == null or _presets == null:
		return
	if not _overlay.has_method("definir_fonte_preset"):
		return
	_overlay.call("definir_fonte_preset", _presets)


# Teclas do spike: N troca a quantidade de mobs, P alterna o preset.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var tecla := event as InputEventKey
	if not tecla.pressed or tecla.echo:
		return

	match tecla.keycode:
		TECLA_MOBS:
			trocar_quantidade_mobs()
		TECLA_PRESET:
			alternar_preset()


# Troca a quantidade de mobs (50 -> 100 -> 300 -> 50).
func trocar_quantidade_mobs() -> int:
	if _spawner == null or not _spawner.has_method("proxima_quantidade"):
		return 0
	var n: int = int(_spawner.call("proxima_quantidade"))
	print("Spike: %d mobs" % n)
	return n


# Alterna o preset de qualidade (Minimo <-> Alto).
func alternar_preset() -> String:
	if _presets == null or not _presets.has_method("alternar"):
		return ""
	_presets.call("alternar")
	var nome := str(_presets.call("nome_preset"))
	print("Spike: preset %s" % nome)
	_atualizar_overlay()
	return nome


# Quantidade de mobs spawnados.
func quantidade_mobs() -> int:
	if _spawner == null or not _spawner.has_method("mobs_vivos"):
		return 0
	return int(_spawner.call("mobs_vivos"))


# Nome do preset de qualidade ativo.
func preset_atual() -> String:
	if _presets == null or not _presets.has_method("nome_preset"):
		return ""
	return str(_presets.call("nome_preset"))
