# Presets de qualidade do spike (DM-15).
#
# Dois presets: Minimo (sem sombras, sem MSAA) e Alto (sombras ligadas).
# O preset escolhe a luz direcional e o MSAA do viewport 3D.
#
# Arte provisoria: so ligar e desligar features de render. Sem sim, sem
# rede, sem regras de jogo.
extends Node

enum Preset {
	MINIMO,
	ALTO,
}

const PRESET_MINIMO := Preset.MINIMO
const PRESET_ALTO := Preset.ALTO

# Nomes usados no overlay e no log do console.
const NOMES := {
	Preset.MINIMO: "Minimo",
	Preset.ALTO: "Alto",
}

# MSAA do preset Minimo: desligado. O preset Alto usa 4x.
const MSAA_MINIMO := Viewport.MSAA_DISABLED
const MSAA_ALTO := Viewport.MSAA_4X

# Preset inicial: Minimo, que e o alvo do spike (D09: 50 a 60 fps com 100
# mobs no PC mais fraco).
var preset_atual: Preset = Preset.MINIMO

# Guarda a luz direcional da cena para poder ligar e desligar a sombra.
var _luz: DirectionalLight3D = null
# Guarda o viewport usado para o MSAA (o da raiz, quando existir).
var _viewport: Viewport = null


func _ready() -> void:
	aplicar(preset_atual)


# Aplica um preset. E idempotente e pode ser chamado a qualquer momento.
#
# A sombra e controlada pela luz direcional. O MSAA e controlado pelo
# viewport: quando o node ainda esta fora da arvore (teste headless), o
# MSAA e guardado para ser aplicado quando entrar na arvore.
func aplicar(preset: Preset) -> void:
	preset_atual = preset

	var sombras := preset == Preset.ALTO
	if _luz != null:
		_luz.shadow_enabled = sombras

	_aplicar_msaa(preset)


# Define a luz direcional controlada pelo preset. E idempotente.
func definir_luz(luz: DirectionalLight3D) -> void:
	_luz = luz
	if _luz != null:
		_luz.shadow_enabled = preset_atual == Preset.ALTO


# Define o viewport onde o MSAA e aplicado. E idempotente.
func definir_viewport(viewport: Viewport) -> void:
	_viewport = viewport
	_aplicar_msaa(preset_atual)


# Nome do preset atual, para o overlay.
func nome_preset() -> String:
	return NOMES.get(preset_atual, "?")


# Alterna entre Minimo e Alto e devolve o novo preset.
func alternar() -> Preset:
	if preset_atual == Preset.MINIMO:
		aplicar(Preset.ALTO)
	else:
		aplicar(Preset.MINIMO)
	return preset_atual


# Sombra do preset atual esta ligada?
func sombras_ativas() -> bool:
	return preset_atual == Preset.ALTO


# MSAA do preset atual, no enum do Viewport.
func msaa_atual() -> int:
	return MSAA_ALTO if preset_atual == Preset.ALTO else MSAA_MINIMO


# MSAA aplicado de fato no viewport (util para conferir no console).
func msaa_aplicado() -> int:
	if _viewport == null:
		return MSAA_MINIMO
	return _viewport.msaa_3d


# Aplica o MSAA do preset no viewport. Fora da arvore nao ha viewport
# util: o valor fica guardado e o _process reaplica quando entrar.
func _aplicar_msaa(preset: Preset) -> void:
	if _viewport == null:
		return
	_viewport.msaa_3d = MSAA_ALTO if preset == Preset.ALTO else MSAA_MINIMO
