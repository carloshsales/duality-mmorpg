# Rig de camera em terceira pessoa do spike (DM-14).
#
# Rotacao livre arrastando o mouse (yaw no plano e pitch vertical), zoom com a
# roda do mouse com limites, e a camera nunca atravessa o terreno: o raio de
# visada e testado contra os corpos estaticos do spike e a distancia e
# comprimida quando ha obstaculo.
#
# A camera e filha deste no e aponta para o alvo (o jogador), entao o rig
# expoe tambem a direcao "para frente" no plano, usada pelo movimento WASD
# relativo a camera.
extends Node3D

const MOUSE_SENSIBILIDADE := 0.004
# Pitch positivo = camera olhando para baixo (ficando acima do alvo).
const PITCH_MIN_GRAUS := 5.0
const PITCH_MAX_GRAUS := 70.0
const ZOOM_MIN := 3.0
const ZOOM_MAX := 12.0
const ZOOM_PASSO := 0.8
const ALTURA_ALVO := 1.4
const ALTURA_MIN_CAMERA := 0.6
const MARGEM_COLISAO := 0.3

@export var alvo: Node3D

var _yaw := 0.0
var _pitch := deg_to_rad(25.0)
var _distancia := 7.0
var _arrastando := false
var _camera: Camera3D


func _ready() -> void:
	construir()


# Monta a camera e resolve o alvo. E idempotente: chamar de novo nao cria
# uma segunda Camera3D. O _ready() chama este metodo e o teste headless
# tambem, para nao depender do ciclo de vida da arvore.
func construir() -> void:
	if alvo == null:
		var pai := get_parent()
		if pai != null:
			alvo = pai.get_node_or_null("Player") as Node3D

	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera"
		_camera.fov = 70.0
		_camera.near = 0.05
		_camera.far = 400.0
		add_child(_camera)

	_aplicar()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var botao := event as InputEventMouseButton
		# Arrastar com o botao direito gira a camera.
		if botao.button_index == MOUSE_BUTTON_RIGHT:
			_arrastando = botao.pressed
		elif botao.button_index == MOUSE_BUTTON_WHEEL_UP and botao.pressed:
			_ajustar_zoom(-ZOOM_PASSO)
		elif botao.button_index == MOUSE_BUTTON_WHEEL_DOWN and botao.pressed:
			_ajustar_zoom(ZOOM_PASSO)
	elif event is InputEventMouseMotion and _arrastando:
		var deslize := event as InputEventMouseMotion
		_yaw -= deslize.relative.x * MOUSE_SENSIBILIDADE
		_pitch += deslize.relative.y * MOUSE_SENSIBILIDADE
		_pitch = clampf(_pitch, deg_to_rad(PITCH_MIN_GRAUS), deg_to_rad(PITCH_MAX_GRAUS))
		_aplicar()


func _process(_delta: float) -> void:
	# O rig segue o alvo mesmo sem input (por exemplo quando o jogador anda).
	_aplicar()


# Direcao horizontal para onde a camera olha (vetor unitario no plano XZ).
# Derivada da orientacao real da camera, entao W sempre anda para o que se
# ve na tela.
func base_dir() -> Vector3:
	if _camera != null:
		var olhar := -_base_da_camera().z
		olhar.y = 0.0
		if olhar.length_squared() > 0.000001:
			return olhar.normalized()
	return _base_dir_do_yaw()


# Direcao horizontal oposta a camera (usada para "traseira").
func base_dir_reverso() -> Vector3:
	return -base_dir()


# Direita relativa a camera (no plano XZ).
func base_direita() -> Vector3:
	if _camera != null:
		var direita := _base_da_camera().x
		direita.y = 0.0
		if direita.length_squared() > 0.000001:
			return direita.normalized()
	var frente := _base_dir_do_yaw()
	return Vector3(frente.z, 0.0, -frente.x)


func distancia_atual() -> float:
	return _distancia


# Base da camera: global dentro da arvore, local fora dela (o teste headless
# nao tem arvore).
func _base_da_camera() -> Basis:
	if _camera == null:
		return Basis.IDENTITY
	if _camera.is_inside_tree():
		return _camera.global_transform.basis
	return _camera.transform.basis


# Direcao horizontal calculada so pelo yaw (usada quando ainda nao ha
# camera ou quando ela esta fora da arvore).
func _base_dir_do_yaw() -> Vector3:
	return Vector3(sin(_yaw), 0.0, cos(_yaw)).normalized()


func _ajustar_zoom(delta: float) -> void:
	_distancia = clampf(_distancia + delta, ZOOM_MIN, ZOOM_MAX)
	_aplicar()


func _aplicar() -> void:
	if alvo == null or _camera == null:
		return

	# Fora da arvore (teste headless) nao ha transform global nem mundo 3D:
	# nesse caso a camera e posicionada em relacao ao alvo, sem raycast.
	var dentro_da_arvore := is_inside_tree()

	var pos_alvo := alvo.global_position + Vector3(0.0, ALTURA_ALVO, 0.0) if dentro_da_arvore \
		else alvo.position + Vector3(0.0, ALTURA_ALVO, 0.0)

	# Offset da camera: para tras do alvo (yaw), para cima (sin do pitch) e
	# para tras (cos do pitch).
	var offset := Vector3(
		-sin(_yaw) * cos(_pitch),
		sin(_pitch),
		-cos(_yaw) * cos(_pitch)
	)

	var distancia := _distancia

	# Teste de visada: encurta a distancia se houver terreno ou obstaculo
	# entre o alvo e a camera.
	var ponto := _raycast(pos_alvo, pos_alvo + offset * _distancia)
	if ponto != Vector3.ZERO:
		distancia = maxf(pos_alvo.distance_to(ponto) - MARGEM_COLISAO, 0.6)

	var pos_camera := pos_alvo + offset * distancia
	# Nunca abaixo do chao: o terreno e um plano em y = 0.
	pos_camera.y = maxf(pos_camera.y, ALTURA_MIN_CAMERA)

	# A base da camera e montada a partir do offset: o -Z do modelo (a frente
	# real da camera) aponta para o alvo, e o +X fica para a direita. Usar
	# look_at com use_model_front = true viraria a camera de costas para o
	# jogador, e o W passaria a andar para longe do que se ve na tela.
	var base := Basis.looking_at(-offset, Vector3.UP)

	if dentro_da_arvore:
		_camera.global_transform = Transform3D(base, pos_camera)
	else:
		_camera.transform = Transform3D(base, pos_camera)


# Raycast contra os corpos estaticos. Devolve Vector3.ZERO quando nao ha
# mundo 3D (fora da arvore) ou quando o raio nao atinge nada.
func _raycast(de: Vector3, para: Vector3) -> Vector3:
	if not is_inside_tree():
		return Vector3.ZERO

	var mundo := get_world_3d()
	if mundo == null:
		return Vector3.ZERO

	var consulta := PhysicsRayQueryParameters3D.create(de, para)
	consulta.exclude = [alvo.get_rid()] if alvo is CollisionObject3D else []
	consulta.collide_with_areas = false
	consulta.collide_with_bodies = true

	var resultado := mundo.direct_space_state.intersect_ray(consulta)
	if resultado.is_empty():
		return Vector3.ZERO
	return resultado["position"]
