# Teste headless da cena do spike (DM-14).
#
# Confirma que a cena carrega sem erro e que a estrutura existe depois da
# montagem do spike.gd: rig de camera, camera 3D, jogador, terreno e
# obstaculos, com as ligacoes certas entre eles.
#
# O runner (tests/run_all.gd) considera PASS quando o metodo devolve true e
# FAIL quando devolve false; a String de detalhe nao e suportada pelo runner,
# entao o motivo da falha vai para o stdout do proprio teste.
extends RefCounted

const CAMINHO_CENA := "res://spike/spike.tscn"
const MINIMO_OBSTACULOS := 4


func test_spike_cena_carrega() -> bool:
	var raiz: Node = _cena_pronta()
	if raiz == null:
		return false

	# Estrutura montada pelo spike.gd.
	var camera_rig: Node = raiz.get_node_or_null("CameraRig")
	if camera_rig == null:
		raiz.free()
		return _falhou("CameraRig ausente na cena do spike")

	var player: Node = raiz.get_node_or_null("Player")
	if player == null:
		raiz.free()
		return _falhou("Player ausente na cena do spike")

	var camera: Camera3D = _primeira_camera(camera_rig)
	if camera == null:
		raiz.free()
		return _falhou("Camera3D ausente no CameraRig")

	raiz.free()
	return true


func test_spike_cena_tem_terreno_e_obstaculos() -> bool:
	var raiz: Node = _cena_pronta()
	if raiz == null:
		return false

	var terreno: Node3D = null
	var obstaculos := 0
	for filho in raiz.get_children():
		if filho is MeshInstance3D:
			if filho.is_in_group("terreno"):
				terreno = filho
			elif filho.is_in_group("obstaculo"):
				obstaculos += 1

	var ok := terreno != null and obstaculos >= MINIMO_OBSTACULOS
	raiz.free()
	if not ok:
		return _falhou("terreno ou obstaculos ausentes (terreno=%s obstaculos=%d)" % [terreno != null, obstaculos])
	return true


func test_spike_player_esta_ligado_a_camera() -> bool:
	var raiz: Node = _cena_pronta()
	if raiz == null:
		return false

	var player: Node = raiz.get_node_or_null("Player")
	var camera_rig: Node = raiz.get_node_or_null("CameraRig")
	if player == null or camera_rig == null:
		raiz.free()
		return _falhou("Player ou CameraRig ausente na cena do spike")

	# O movimento WASD depende do rig: sem o vinculo o jogador andaria
	# sempre no eixo do mundo.
	var ligacao: Variant = player.get("camera_rig")
	var ok: bool = ligacao == camera_rig
	raiz.free()
	if not ok:
		return _falhou("player.camera_rig nao aponta para o CameraRig (%s)" % [ligacao])
	return true


func test_spike_camera_tem_zoom_com_limites() -> bool:
	var raiz: Node = _cena_pronta()
	if raiz == null:
		return false

	var camera_rig: Node = raiz.get_node_or_null("CameraRig")
	if camera_rig == null:
		raiz.free()
		return _falhou("CameraRig ausente na cena do spike")

	# Zoom com a roda: limites entre 3 e 12 metros.
	for i in 40:
		camera_rig.call("_ajustar_zoom", 0.8)
	var maximo: float = camera_rig.distancia_atual()
	for i in 80:
		camera_rig.call("_ajustar_zoom", -0.8)
	var minimo: float = camera_rig.distancia_atual()

	var ok := maximo <= 12.0 + 0.001 and minimo >= 3.0 - 0.001
	raiz.free()
	if not ok:
		return _falhou("zoom fora dos limites (min=%f max=%f)" % [minimo, maximo])
	return true


func test_spike_player_tem_capsula() -> bool:
	var raiz: Node = _cena_pronta()
	if raiz == null:
		return false

	var player: Node = raiz.get_node_or_null("Player")
	if player == null:
		raiz.free()
		return _falhou("Player ausente na cena do spike")

	# O jogador e uma capsula (forma basica do Godot) com cor solida.
	var malha: MeshInstance3D = null
	for filho in player.get_children():
		if filho is MeshInstance3D:
			malha = filho
			break

	var ok := malha != null and malha.mesh is CapsuleMesh
	raiz.free()
	if not ok:
		return _falhou("jogador sem CapsuleMesh (%s)" % [malha])
	return true


func test_spike_movimento_usa_wasd() -> bool:
	var raiz: Node = _cena_pronta()
	if raiz == null:
		return false

	var player: Node = raiz.get_node_or_null("Player")
	if player == null:
		raiz.free()
		return _falhou("Player ausente na cena do spike")

	# As teclas sao lidas por codigo fisico: injeta eventos de teclado e
	# confere a direcao resultante. W anda para a frente da camera, D para a
	# direita, S para tras e A para a esquerda.
	var camera_rig: Node = raiz.get_node_or_null("CameraRig")
	var frente: Vector3 = camera_rig.call("base_dir")
	var direita: Vector3 = camera_rig.call("base_direita")

	var casos := [
		{"tecla": KEY_W, "esperado": frente},
		{"tecla": KEY_S, "esperado": -frente},
		{"tecla": KEY_D, "esperado": direita},
		{"tecla": KEY_A, "esperado": -direita},
	]

	var ok := true
	for caso in casos:
		_pressiona(caso["tecla"])
		var obtida: Vector3 = player.call("_direcao_de_entrada")
		_solta(caso["tecla"])

		if obtida.distance_to(caso["esperado"]) > 0.001:
			ok = false
			_falhou("tecla %d: obtida %s, esperado %s" % [caso["tecla"], obtida, caso["esperado"]])

	# Sem tecla nenhuma o jogador nao anda.
	var parado: Vector3 = player.call("_direcao_de_entrada")
	if parado.length_squared() > 0.0001:
		ok = false
		_falhou("sem tecla pressionada o jogador ainda anda (%s)" % [parado])

	raiz.free()
	return ok


func test_spike_arrasto_usa_botao_direito() -> bool:
	var raiz: Node = _cena_pronta()
	if raiz == null:
		return false

	var camera_rig: Node = raiz.get_node_or_null("CameraRig")
	if camera_rig == null:
		raiz.free()
		return _falhou("CameraRig ausente na cena do spike")

	var deslize := InputEventMouseMotion.new()
	deslize.relative = Vector2(100.0, 0.0)

	# Botao esquerdo nao gira a camera.
	var yaw_inicial: float = camera_rig.get("_yaw")
	var esquerdo := InputEventMouseButton.new()
	esquerdo.button_index = MOUSE_BUTTON_LEFT
	esquerdo.pressed = true
	camera_rig.call("_unhandled_input", esquerdo)
	camera_rig.call("_unhandled_input", deslize)

	var ok := is_equal_approx(camera_rig.get("_yaw"), yaw_inicial)
	if not ok:
		_falhou("botao esquerdo girou a camera (yaw %f -> %f)" % [yaw_inicial, camera_rig.get("_yaw")])

	# Botao direito gira a camera.
	var direito := InputEventMouseButton.new()
	direito.button_index = MOUSE_BUTTON_RIGHT
	direito.pressed = true
	camera_rig.call("_unhandled_input", direito)
	camera_rig.call("_unhandled_input", deslize)

	if absf(camera_rig.get("_yaw") - yaw_inicial) <= 0.1:
		ok = false
		_falhou("botao direito nao girou a camera (yaw %f)" % [camera_rig.get("_yaw")])

	# Soltar o botao direito para o arrasto.
	var soltar := InputEventMouseButton.new()
	soltar.button_index = MOUSE_BUTTON_RIGHT
	soltar.pressed = false
	camera_rig.call("_unhandled_input", soltar)
	var yaw_solto: float = camera_rig.get("_yaw")
	camera_rig.call("_unhandled_input", deslize)
	if not is_equal_approx(camera_rig.get("_yaw"), yaw_solto):
		ok = false
		_falhou("arrasto continuou depois de soltar o botao")

	raiz.free()
	return ok


func test_spike_camera_olha_para_o_jogador() -> bool:
	# A camera de terceira pessoa precisa olhar PARA o jogador, e nao de
	# costas. O -Z do modelo e a frente real da camera: se o look_at usar a
	# frente do modelo invertida, o W anda para longe do que se ve.
	var raiz: Node = _cena_pronta()
	if raiz == null:
		return false

	var camera_rig: Node = raiz.get_node_or_null("CameraRig")
	var player: Node = raiz.get_node_or_null("Player")
	if camera_rig == null or player == null:
		raiz.free()
		return _falhou("CameraRig ou Player ausente na cena do spike")

	var camera: Camera3D = _primeira_camera(camera_rig)
	if camera == null:
		raiz.free()
		return _falhou("Camera3D ausente no CameraRig")

	# Fora da arvore a base e local; a camera e filha do rig na origem, entao
	# local e global coincidem.
	var base := camera.transform.basis
	var olhar := -base.z
	var para_jogador: Vector3 = (player.position + Vector3(0.0, 1.4, 0.0) - camera.position).normalized()

	var ok := olhar.dot(para_jogador) > 0.9
	raiz.free()
	if not ok:
		return _falhou("a camera nao olha para o jogador (olhar %s, para o jogador %s)" % [olhar, para_jogador])
	return true


func test_spike_base_dir_e_a_frente_da_camera() -> bool:
	# O W anda para onde a camera olha: base_dir tem de ser o mesmo
	# vetor do olhar da camera, projetado no plano.
	var raiz: Node = _cena_pronta()
	if raiz == null:
		return false

	var camera_rig: Node = raiz.get_node_or_null("CameraRig")
	if camera_rig == null:
		raiz.free()
		return _falhou("CameraRig ausente na cena do spike")

	var camera: Camera3D = _primeira_camera(camera_rig)
	if camera == null:
		raiz.free()
		return _falhou("Camera3D ausente no CameraRig")

	var olhar := -camera.transform.basis.z
	olhar.y = 0.0
	olhar = olhar.normalized()

	var base_dir: Vector3 = camera_rig.base_dir()
	var ok := base_dir.distance_to(olhar) < 0.001
	raiz.free()
	if not ok:
		return _falhou("base_dir %s difere do olhar da camera %s" % [base_dir, olhar])
	return true


# Instancia a cena e monta o conteudo do spike de forma explicita.
# O _ready() nao roda no modo --script do runner, por isso o teste chama
# construir() (que e idempotente) em vez de depender do ciclo de vida.
func _cena_pronta() -> Node:
	var cena: PackedScene = load(CAMINHO_CENA)
	if cena == null:
		_falhou("falha ao carregar %s" % CAMINHO_CENA)
		return null

	var raiz: Node = cena.instantiate()
	if raiz == null:
		_falhou("falha ao instanciar a cena do spike")
		return null

	if not raiz.has_method("construir"):
		raiz.free()
		_falhou("a raiz da cena do spike nao expoe construir()")
		return null

	raiz.name = "SpikeTeste"
	raiz.call("construir")
	return raiz


func _primeira_camera(no: Node) -> Camera3D:
	for filho in no.get_children():
		if filho is Camera3D:
			return filho
	return null


func _falhou(motivo: String) -> bool:
	print("DETALHE %s: %s" % [CAMINHO_CENA, motivo])
	return false


# Injeta um evento de teclado para simular a tecla pressionada.
func _pressiona(tecla: Key) -> void:
	var evento := InputEventKey.new()
	evento.keycode = tecla
	evento.physical_keycode = tecla
	evento.pressed = true
	Input.parse_input_event(evento)


# Injeta um evento de teclado para simular a tecla solta.
func _solta(tecla: Key) -> void:
	var evento := InputEventKey.new()
	evento.keycode = tecla
	evento.physical_keycode = tecla
	evento.pressed = false
	Input.parse_input_event(evento)
