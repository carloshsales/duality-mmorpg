# Jogador do spike (DM-14).
#
# Capsula (forma basica do Godot, cor solida) movida por WASD na direcao
# relativa a camera. Sem sim, sem rede: e apenas view para medir a camera e o
# desempenho do spike.
extends Node3D

const VELOCIDADE := 6.0
const ACELERACAO := 12.0
const COR_JOGADOR := Color(0.86, 0.78, 0.35)

@export var camera_rig: Node3D

var _velocidade_atual := Vector3.ZERO
var _mesh: MeshInstance3D


func _ready() -> void:
	construir()


# Monta a capsula do jogador. E idempotente: chamar de novo nao cria uma
# segunda malha. O _ready() chama este metodo e o spike.gd tambem, para nao
# depender do ciclo de vida da arvore no teste headless.
func construir() -> void:
	if _mesh != null:
		return

	var malha := CapsuleMesh.new()
	malha.radius = 0.4
	malha.height = 1.8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COR_JOGADOR
	mat.roughness = 0.8
	malha.material = mat

	_mesh = MeshInstance3D.new()
	_mesh.name = "Mesh"
	_mesh.mesh = malha
	_mesh.position = Vector3(0.0, 0.9, 0.0)
	add_child(_mesh)


func _physics_process(delta: float) -> void:
	var direcao := _direcao_de_entrada()
	var alvo := direcao * VELOCIDADE
	_velocidade_atual = _velocidade_atual.move_toward(alvo, ACELERACAO * delta)

	if _velocidade_atual.length_squared() > 0.0001:
		global_position += _velocidade_atual * delta
		# A capsule olha para onde anda (so o eixo Y gira).
		var plano := Vector3(_velocidade_atual.x, 0.0, _velocidade_atual.z)
		if plano.length_squared() > 0.0001:
			var alvo_rot := atan2(plano.x, plano.z)
			rotation.y = lerp_angle(rotation.y, alvo_rot, minf(delta * 12.0, 1.0))


# Vetor de movimento no plano, relativo a camera (W = frente da camera).
#
# As teclas sao lidas por codigo fisico (W/A/S/D), sem depender de acoes
# de input configuradas no projeto: assim o spike funciona em qualquer
# layout de teclado e nao depende de uma secao [input] no project.godot.
func _direcao_de_entrada() -> Vector3:
	var frente_tecla := _tecla_pressionada(KEY_W) - _tecla_pressionada(KEY_S)
	var direita_tecla := _tecla_pressionada(KEY_D) - _tecla_pressionada(KEY_A)

	if frente_tecla == 0 and direita_tecla == 0:
		return Vector3.ZERO

	var frente := Vector3.FORWARD
	var direita := Vector3.RIGHT
	if camera_rig != null and camera_rig.has_method("base_dir"):
		frente = camera_rig.base_dir()
		direita = camera_rig.base_direita()

	var direcao := (frente * frente_tecla + direita * direita_tecla)
	direcao.y = 0.0
	return direcao.normalized()


# 1.0 quando a tecla esta pressionada, 0.0 caso contrario.
func _tecla_pressionada(tecla: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(tecla) else 0.0
