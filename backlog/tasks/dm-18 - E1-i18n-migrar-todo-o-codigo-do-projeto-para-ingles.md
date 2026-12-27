---
id: DM-18
title: 'E1 i18n: migrar todo o codigo do projeto para ingles'
status: To Do
assignee: []
created_date: '2026-12-20T21:30:00Z'
labels:
  - infra
dependencies: []
priority: medium
ordinal: 6000
---

## Description
<!-- SECTION:DESCRIPTION:BEGIN -->
Migrar para ingles todo o conteudo de codigo ainda em portugues: comentarios, docstrings, strings de log e erro, identificadores (variaveis, funcoes, classes, constantes), chaves de dicionario e rotulos de UI. Regra do projeto: codigo em ingles, documentacao e comunicacao em portugues do Brasil. A documentacao (docs/, specs/, backlog/, README.md, AGENTS.md) permanece em portugues. Traduzir apenas o texto, sem alterar logica, algoritmo, assinatura, ordem de execucao ou comportamento observavel. Nomes de API do Godot e da linguagem (_ready, queue_free, randi, Time.get_ticks_msec, Performance.TIME_FPS, MSAA etc.) permanecem intactos. Identificadores referenciados por string (get_node, connect, NodePath em .tscn, chaves de fixture JSON) devem ser renomeados em todos os pontos de uso. ATENCAO: client-godot/tests/test_sim_guards.gd le o texto-fonte dos arquivos de client-godot/sim/ para garantir ausencia de float, randi, randf, Time, operador / e Node/SceneTree: traduzir ou renomear identificadores na sim pode quebrar esse teste mesmo com o codigo correto. Arquivos permitidos: client-godot/sim/*.gd, client-godot/adapters/*.gd, client-godot/spike/*.gd, client-godot/spike/spike.tscn, client-godot/tests/*.gd, client-godot/project.godot, client-godot/fixtures/*.json, client-godot/data/*.json, docs/handoff.md, docs/decisions.md (apenas acrescentar). Fora de escopo: docs/visao.md, specs/, backlog/, README.md, AGENTS.md, tools/test.sh, nova logica de jogo, arte, Blender, addons.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Nenhum comentario, docstring, string de log/erro ou rotulo em portugues em client-godot/
- [ ] #2 Nenhum identificador em portugues em client-godot/ (verificado por leitura do fonte)
- [ ] #3 tools/test.sh roda e imprime "60 passou 0 falhou" com exit code 0, sem regressao de numero de testes
- [ ] #4 Nenhum float randi randf Time Node ou SceneTree em client-godot/sim/ e a sim continua GDScript puro com entidades por ordem de id
- [ ] #5 client-godot/sim/ passa nas guardas de test_sim_guards.gd que leem o texto-fonte dos arquivos
- [ ] #6 client-godot/project.godot, client-godot/spike/spike.tscn e os fixtures JSON continuam validos e coerentes com o codigo
- [ ] #7 docs/, specs/, backlog/, README.md e AGENTS.md permanecem inalterados e em portugues
- [ ] #8 Nenhum git executado, nenhum addon instalado, nada aberto no editor do Godot
- [ ] #9 [MANUAL] Revisei a leitura das strings de log e de erro do jogo e dos testes e confirmei que o texto em ingles esta correto e coerente
<!-- AC:END -->

## Implementation Notes
<!-- SECTION:NOTES:BEGIN -->
Escopo levantado no repositorio em 2026-12-20 (34 arquivos .gd + spike.tscn + project.godot + 7 fixtures JSON). Nenhum outro tipo de arquivo tem texto em portugues.

Densidade de comentarios em portugues (linhas de comentario por arquivo): tests/test_movement.gd 130, sim/world.gd 65, spike/spike.gd 52, spike/camera_rig.gd 38, tests/test_sim_world.gd 37, tests/test_c1.gd 34, tests/test_spike_load.gd 33, spike/mob_spawner.gd 33, tests/test_sim_guards.gd 29, tests/test_sim_imath.gd 28, spike/perf_overlay.gd 28, sim/movement.gd 27, spike/quality_presets.gd 27, sim/astar.gd 24, tests/test_sim_rng.gd 21, spike/player_view.gd 15, tests/test_combat.gd 13, tests/test_world.gd 13, sim/rng.gd 13, sim/imath.gd 11, tests/replay_runner.gd 10, adapters/local_server.gd 9, tests/run_all.gd 9, tests/test_mob_ai.gd 8, tests/test_spawn.gd 7, sim/spawner.gd 6, sim/mob_ai.gd 4, tests/test_local_server.gd 3, tests/test_smoke.gd 2, sim/grid.gd 2, sim/damage.gd 2, tests/test_combat_mobs.gd 1, sim/combat.gd 1.

Arquivos com acento (18 em adapters/local_server.gd, 2 em tests/test_local_server.gd, 1 em tests/test_sim_rng.gd). O restante do portugues esta sem acento (nao, posicao, simulacao, entidade, comando): a busca por texto em portugues precisa cobrir a forma nao acentuada.

Baseline de testes antes da migracao (docs/handoff.md do DM-16): "60 passou 0 falhou", exit 0, sendo 50 testes da sim + 10 da spike. Esse numero e o criterio de nao-regressao (AC3).

Glossario sugerido e consistencia obrigatoria: sim/simulacao = sim/simulation, view = view, adaptador = adapter, tick = tick, entidade = entity, subunidade = subunit, grade = grid, tile = tile, spawnar = spawn, preset = preset, overlay = overlay, mob = mob, jogador = player, melee = melee, aggro = aggro, home = home position, guia = waypoint, alcance = range, colisao = collision, latencia = latency, assercao = assert. Nao traduzir sim/view/adapter/tick/preset/overlay: sao vocabulario tecnico ja consolidado no projeto e traduzir parcialmente cria confusao.

Estilo: usar ingles tecnico natural, nao traducao literal do portugues (ex.: "nao duplica" vira "does not duplicate"; "E idempotente" vira "Is idempotent"). Preservar o porquê e as armadilhas documentadas nos comentarios (ex.: "queue_free is deferred: old children still count until the end of the frame"), que sao o ativo mais valioso do arquivo. Escrever ingles correto e acentuado, mesmo onde o portugues original omitia acento.

Diretivas de pre-processamento a preservar: #, ##, ###, @export, @onready, @tool, warning_ignore, signal, enum, const. API do Godot e da linguagem a preservar: Vector3, Node3D, _ready, _process, queue_free, randi, randf, Time.get_ticks_msec, Performance.TIME_FPS, Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME, print, preload, get_node, MSAA, etc.

Ponto de risco principal (AC5): client-godot/tests/test_sim_guards.gd le o texto-fonte de client-godot/sim/ e falha se encontrar float, randi, randf, Time, operador /, dependencia de Node/SceneTree, termo de ocupacao por tile ou TICKS_PER_SECOND duplicada. Ler esse teste antes de mexer em sim/ e rodar a suite apos cada arquivo da sim.

Ambiente: o "bash" desta maquina e o WSL2 (nao Git Bash), entao GODOT_BIN precisa ser caminho WSL, por exemplo /mnt/c/godot/Godot_v4.8-stable_win64_console.exe. Se GODOT_BIN nao estiver definido, nao instalar o Godot: registrar no handoff o comando exato que o dono deve rodar.

Prompt completo e detalhado para executar esta migracao: docs/prompt-migrar-para-ingles.md.
<!-- SECTION:NOTES:BEND -->
