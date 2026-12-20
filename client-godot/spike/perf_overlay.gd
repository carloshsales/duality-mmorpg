# Overlay de desempenho do spike (DM-15).
#
# Mostra FPS, tempo de frame e draw calls num Label no canto da tela.
# Atualiza a cerca de 10 Hz (10 vezes por segundo), nao a cada frame.
#
# O FPS e medido aqui com uma contagem propria de frames (o monitor
# TIME_FPS do Godot so atualiza uma vez por segundo). O tempo de frame e
# lido de Performance.TIME_PROCESS e os draw calls de
# Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME.
extends CanvasLayer

const INTERVALO_ATUALIZACAO := 0.1  # 10 Hz

var _rotulo: Label
var _acumulado := 0.0
var _frames := 0
var _fps := 0.0
var _atualizacoes := 0
# Fonte do estado do preset: o overlay le o preset na hora da atualizacao
# em vez de depender de quem notifica, para nunca mostrar dado velho.
var _fonte_preset: Object = null


func _ready() -> void:
	construir()


# Monta o overlay. E idempotente: chamar de novo nao cria um segundo
# Label. O _ready() chama este metodo e o spike.gd tambem, para nao
# depender do ciclo de vida da arvore no teste headless.
func construir() -> void:
	if _rotulo != null:
		return

	_rotulo = Label.new()
	_rotulo.name = "Rotulo"
	_rotulo.position = Vector2(12.0, 8.0)
	# Contorno preto: o texto precisa ser legivel sobre qualquer cenario.
	_rotulo.add_theme_constant_override("outline_size", 4)
	_rotulo.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	add_child(_rotulo)

	_atualizar_texto()


# Texto atual do overlay.
func texto_atual() -> String:
	return _rotulo.text if _rotulo != null else ""


# FPS medido na ultima atualizacao.
func fps_atual() -> float:
	return _fps


# Quantas vezes o overlay foi atualizado desde a construcao.
func atualizacoes() -> int:
	return _atualizacoes


# Intervalo de atualizacao configurado, em segundos (0.1 = 10 Hz).
func intervalo_atualizacao() -> float:
	return INTERVALO_ATUALIZACAO


# Define o no de presets de qualidade que o overlay consulta a cada
# atualizacao. E idempotente.
func definir_fonte_preset(fonte: Object) -> void:
	_fonte_preset = fonte
	_atualizar_texto()


func _process(delta: float) -> void:
	# Contagem de frames para o FPS proprio (o monitor do Godot so muda
	# uma vez por segundo).
	_frames += 1
	_acumulado += delta

	if _acumulado < INTERVALO_ATUALIZACAO:
		return

	_fps = float(_frames) / _acumulado if _acumulado > 0.0 else 0.0
	_frames = 0
	_acumulado = 0.0
	_atualizacoes += 1
	_atualizar_texto()


# Le o estado do preset direto da fonte (QualityPresets).
func _ler_preset() -> Dictionary:
	var vazio := {"nome": "", "sombras": false, "msaa": -1}
	if _fonte_preset == null:
		return vazio
	if not _fonte_preset.has_method("nome_preset"):
		return vazio
	return {
		"nome": str(_fonte_preset.call("nome_preset")),
		"sombras": bool(_fonte_preset.call("sombras_ativas")),
		"msaa": int(_fonte_preset.call("msaa_atual")),
	}


# Reescreve o texto do overlay com as metricas e o preset ativo.
func _atualizar_texto() -> void:
	if _rotulo == null:
		return

	var fps := _fps
	if fps <= 0.0:
		# Antes da primeira janela de medicao, usa o monitor do Godot como
		# valor provisorio.
		fps = Performance.get_monitor(Performance.TIME_FPS)

	# Tempo de frame em milissegundos: TIME_PROCESS vem em segundos.
	var ms_frame := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

	var preset := _ler_preset()

	var linhas := PackedStringArray()
	if preset["nome"] != "":
		linhas.append("Preset: %s (sombras %s, MSAA %s)" % [
			preset["nome"],
			"on" if preset["sombras"] else "off",
			_nome_msaa(int(preset["msaa"])),
		])
	linhas.append("FPS: %.1f" % fps)
	linhas.append("Frame: %.2f ms" % ms_frame)
	linhas.append("Draw calls: %d" % draw_calls)
	_rotulo.text = "\n".join(linhas)


func _nome_msaa(msaa: int) -> String:
	match msaa:
		Viewport.MSAA_DISABLED:
			return "off"
		Viewport.MSAA_2X:
			return "2x"
		Viewport.MSAA_4X:
			return "4x"
		Viewport.MSAA_8X:
			return "8x"
		_:
			return "max"
