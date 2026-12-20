# Spawner de mobs do spike (DM-15).
#
# Cria N capsulas (formas basicas do Godot, cor solida) espalhadas pelo
# terreno. N e selecionavel entre 50, 100 e 300.
#
# Sem IA, sem combate, sem rede: e apenas carga visual para medir o
# desempenho do renderer (specs/01-spike-visual.md).
extends Node3D

# Quantidades de mobs offercidas na tecla (ciclo de 50 -> 100 -> 300).
const CONTAGENS := [50, 100, 300]

const COR_MOB := Color(0.62, 0.28, 0.24)
const RAIO_MOB := 0.4
const ALTURA_MOB := 1.8

# Area de espalhamento (xz) em torno do centro do terreno.
const AREA_MOB := 110.0
# Altura em que o topo da capsula fica na linha do horizonte do terreno.
const Y_MOB := ALTURA_MOB * 0.5

# Quantidade atual de mobs.
var quantidade: int = CONTAGENS[0]

var _mob_root: Node3D = null
# Malha e material compartilhados por todos os mobs: um unico recurso
# para N instancias (barato de memoria e de draw call, como no jogo).
var _malha: CapsuleMesh = null
var _material: StandardMaterial3D = null


func _ready() -> void:
	construir()


# Monta o spawner e ja cria a quantidade inicial de mobs. E idempotente:
# chamar de novo nao duplica os mobs. O _ready() chama este metodo e o
# spike.gd tambem, para nao depender do ciclo de vida da arvore no teste
# headless.
func construir() -> void:
	if _mob_root == null:
		_mob_root = Node3D.new()
		_mob_root.name = "Mobs"
		add_child(_mob_root)

	_preparar_recursos()
	_spawnar(quantidade)


# Quantidade de mobs spawnados de fato (confere o que esta na arvore).
func mobs_vivos() -> int:
	if _mob_root == null:
		return 0
	return _mob_root.get_child_count()


# Troca a quantidade de mobs. Aceita 50, 100 ou 300 (outros valores sao
# ignorados) e devolve a quantidade efetivamente aplicada.
func definir_quantidade(n: int) -> int:
	if not CONTAGENS.has(n):
		return quantidade
	quantidade = n
	_spawnar(n)
	return quantidade


# Avanca no ciclo 50 -> 100 -> 300 -> 50 e devolve a nova quantidade.
func proxima_quantidade() -> int:
	var indice := CONTAGENS.find(quantidade)
	if indice < 0:
		indice = 0
	else:
		indice = (indice + 1) % CONTAGENS.size()
	return definir_quantidade(CONTAGENS[indice])


# Remove todos os mobs e cria N de novo, espalhados de forma
# deterministica (grade + jitter fixo), para a mesma N dar sempre a
# mesma cena.
func _spawnar(n: int) -> void:
	if _mob_root == null:
		return

	# queue_free e diferido: os filhos antigos ainda contariam ate o fim
	# do frame, entao a arvore e limpa na hora para o spawner nunca passar
	# do numero pedido.
	_limpar_mobs()

	_preparar_recursos()

	var lado := int(ceil(sqrt(float(n))))
	var passo := AREA_MOB / float(lado)
	var margem := passo * 0.5
	var x0 := -AREA_MOB * 0.5 + margem

	var indice := 0
	for linha in lado:
		for coluna in lado:
			if indice >= n:
				break
			var x := x0 + float(coluna) * passo
			var z := x0 + float(linha) * passo
			# Jitter fixo (sem RNG): desloca a capsula um pouco dentro da
			# celula da grade para as posicoes nao ficarem em linha reta.
			var jx := fmod(float(indice) * 0.37, 1.0) - 0.5
			var jz := fmod(float(indice) * 0.61, 1.0) - 0.5
			_criar_mob(Vector3(x + jx * passo * 0.5, Y_MOB, z + jz * passo * 0.5))
			indice += 1


# Cria uma capsula (forma basica do Godot) com cor solida.
func _criar_mob(posicao: Vector3) -> void:
	var mob := MeshInstance3D.new()
	mob.mesh = _malha
	mob.position = posicao
	mob.add_to_group("mob")
	_mob_root.add_child(mob)


# Prepara a malha e o material compartilhados.
func _preparar_recursos() -> void:
	if _malha != null:
		return
	_malha = CapsuleMesh.new()
	_malha.radius = RAIO_MOB
	_malha.height = ALTURA_MOB
	_material = StandardMaterial3D.new()
	_material.albedo_color = COR_MOB
	_material.roughness = 0.85
	_material.metallic = 0.0
	_malha.material = _material


# Remove os filhos do container de mobs imediatamente (sem esperar o
# queue_free), para a contagem bater com a quantidade pedida.
func _limpar_mobs() -> void:
	if _mob_root == null:
		return
	for filho in _mob_root.get_children():
		_mob_root.remove_child(filho)
		filho.free()
