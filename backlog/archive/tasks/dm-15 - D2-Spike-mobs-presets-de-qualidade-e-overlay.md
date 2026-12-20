---
id: DM-15
title: 'D2 Spike: mobs, presets de qualidade e overlay'
status: Done
assignee: []
created_date: '2026-12-18T12:10:25Z'
updated_date: '2026-12-20T00:00:00Z'
labels:
  - view
dependencies: []
priority: high
ordinal: 3000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Adicionar N mobs configuraveis, presets Minimo e Alto e overlay de FPS tempo de frame e draw calls conforme specs/01-spike-visual.md. Arte provisoria: so formas basicas do Godot. Arquivos permitidos: client-godot/spike/mob_spawner.gd, quality_presets.gd, perf_overlay.gd, spike.tscn, spike.gd. Fora de escopo: IA dos mobs, combate, Blender.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 N de mobs selecionavel entre 50 100 e 300 por tecla
- [x] #2 Preset Minimo desliga sombras e MSAA e preset Alto liga sombras
- [x] #3 Overlay atualiza a cerca de 10 Hz
- [x] #4 [MANUAL] Exportei o build e medi FPS no PC alvo nos dois presets com 50 100 e 300 mobs
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Arquivos alterados (todos na lista permitida): client-godot/spike/mob_spawner.gd, quality_presets.gd, perf_overlay.gd, spike.tscn, spike.gd. Nenhum arquivo de teste novo: a task nao lista client-godot/tests/ como permitido, entao a validacao foi feita com scripts temporarios fora do repo (removidos depois).

mob_spawner.gd (Node3D): CONTAGENS = [50, 100, 300]. construir() e idempotente e cria 50 capsulas (CapsuleMesh 0.4/1.8, cor solida) espalhadas em grade deterministica com jitter fixo (sem RNG), area 110x110 m sobre o terreno de 120x120. Malha e material sao recursos compartilhados por todos os mobs. definir_quantidade(n) so aceita 50/100/300 e ignora outros valores; proxima_quantidade() cicla 50 -> 100 -> 300 -> 50. mobs_vivos() devolve a contagem real na arvore. A limpeza dos mobs antigos e imediata (remove_child + free, sem queue_free) porque queue_free e diferido e a contagem passaria do numero pedido ate o fim do frame. Sem IA e sem combate.

quality_presets.gd (Node): enum Preset { MINIMO, ALTO }. aplicar(preset) controla a sombra pela luz direcional (definir_luz) e o MSAA pelo viewport 3D (definir_viewport, Viewport.MSAA_DISABLED no Minimo e Viewport.MSAA_4X no Alto). Preset inicial Minimo, que e o alvo do spike (D09). alternar() troca entre os dois. Expoe nome_preset(), sombras_ativas(), msaa_atual() e msaa_aplicado() para o overlay e para o log.

perf_overlay.gd (CanvasLayer): Label no canto (12, 8) com contorno preto. Atualiza a cada 0.1 s (10 Hz) guardando o delta acumulado em _process. FPS e medido com contagem propria de frames (Performance.TIME_FPS so atualiza uma vez por segundo); tempo de frame vem de Performance.TIME_PROCESS em ms e draw calls de Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME. O overlay le o preset direto do no QualityPresets a cada atualizacao (definir_fonte_preset), em vez de receber o estado por push, para nunca mostrar dado velho.

spike.gd: acrescenta _criar_mobs(), _criar_presets() e _criar_overlay() ao construir() (que continua idempotente), passa a luz e o viewport ao no de presets e liga o overlay a ele. Teclas: N cicla a quantidade de mobs, P alterna o preset de qualidade (ambos logam no console). A luz direcional agora e buscada (e nao so criada) para o preset poder controlar a sombra.

spike.tscn: acrescenta os nos MobSpawner (Node3D), QualityPresets (Node) e PerfOverlay (CanvasLayer).

Verificacao: GODOT_BIN=/mnt/c/godot/Godot_v4.8-stable_win64_console.exe bash tools/test.sh => "6 passou 0 falhou" exit 0 (a suite existente do DM-14 continua passando, sem regressao). A cena tambem abre em janela real sem erro nem warning (--quit-after 120).

Validacao de runtime com script temporario (removido depois, nao faz parte da task), dentro da arvore: ciclo de mobs conferido passo a passo (50 -> 100 -> 300 -> 50, com a contagem na arvore batendo em cada passo); preset Minimo medido com sombra=false e msaa=0 (MSAA_DISABLED), preset Alto com sombra=true e msaa=2 (MSAA_4X), e de volta ao Minimo; overlay medido em 29 atualizacoes em 3 s de parede (9.7 Hz) com texto contendo FPS, Frame, Draw calls e Preset; teclas N e P testadas por _unhandled_input. Em render real (nao headless) o overlay reportou Draw calls 33 com 100 mobs no Minimo e 224 com 300 mobs no Alto, com FPS 60.

Limites conhecidos: project.godot nao era arquivo permitido, entao run/main_scene continua apontando para res://view/main.tscn (que nao existe, herdado do DM-14). Para o dono abrir a cena: godot --path client-godot res://spike/spike.tscn. Draw calls e 0 em modo headless (nao ha render), o que e esperado. Nao usei git nem instalei nada.

Fechamento (dono): o dono exportou o build e mediu FPS no PC alvo nos dois presets com 50, 100 e 300 mobs (criterio 4 marcado). O criterio 5, que pedia os resultados em docs/spike-resultados.md, foi removido da task por decisao do dono (o arquivo nao seria criado), entao a task ficou com os 4 criterios e passou para Done.
<!-- SECTION:NOTES:END -->
