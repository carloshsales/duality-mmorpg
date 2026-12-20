---
id: DM-16
title: 'E0 Sim base: adaptar sim restaurada ao runner novo'
status: To Do
assignee: []
created_date: '2026-12-20T21:03:19Z'
labels:
  - sim
dependencies: []
priority: high
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Revisar e adaptar os arquivos restaurados da tag em client-godot/sim/ ao runner atual conforme specs/02-sim-base.md. Os testes antigos sao re-escritos para o formato do runner novo (test_*.gd em client-godot/tests/). Remover qualquer referencia a regra de uma entidade por tile. Arquivos permitidos: client-godot/sim/*.gd, client-godot/tests/test_sim_*.gd, client-godot/fixtures/rng_seed1.json. Fora de escopo: world, combate, adaptador, view.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 tools/test.sh roda os testes da sim e imprime 0 falhas com exit code 0
- [x] #2 Valores do RNG para semente 1 batem com client-godot/fixtures/rng_seed1.json
- [x] #3 imath tem floor_div div_trunc e isqrt com testes de numeros negativos e de valores grandes
- [x] #4 Nenhum float randi randf ou Time em client-godot/sim/
- [x] #5 Nenhuma regra de uma entidade por tile permanece
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Sim restaurada adaptada ao runner novo: 50 testes novos em 4 arquivos no formato test_*.gd do runner (client-godot/tests/test_sim_imath.gd, test_sim_rng.gd, test_sim_world.gd, test_sim_guards.gd). Validado com bash tools/test.sh => "60 passou 0 falhou", exit code 0 (10 testes anteriores da spike continuam verdes).

Regra de uma entidade por tile removida (AC5): spawner.gd perdeu o parametro `occupied` de spawn_group/_pick_free_tile e o helper _tile_key; world.gd perdeu _build_occupied_tiles e o parametro `occupied` de _pick_free_tile_for_respawn. Varios mobs podem nascer e fazer respawn no mesmo tile; a unica exigencia continua sendo tile livre (sem parede) e dentro dos limites. Teste dedicado: test_world_aceita_varias_entidades_no_mesmo_tile e test_spawner_permite_varios_mobs_no_mesmo_tile.

Guardas de estilo (AC4/AC5) por leitura de fonte em test_sim_guards.gd: nenhum float/randi/randf/Time, nenhum operador / (divisao passa por IMath), nenhum termo de ocupacao por tile, nenhuma dependencia de Node/SceneTree, e TICKS_PER_SECOND definida uma unica vez. Guardas validadas por injeccao de violacao (float, occupied, operador /) e confirmadas falhando.

AC2: os 10 valores de rng_seed1.json batem com a fixture (conferidos contra a referencia mulberry32 em JS com node). AC3: imath coberto em positivos, negativos, valores grandes (ate 2^53), quadrados perfeitos e vizinhos, ms_to_ticks e conversao uint32/int32.

Correcao de bug nos arquivos restaurados: sim/spawner.gd estava com aspas escapadas (\") em todo o corpo e nao compilava. Foi corrigido na restauracao.

Escopo: nada fora de client-godot/sim/*.gd e client-godot/tests/test_sim_*.gd foi alterado. fixtures/rng_seed1.json conferida e mantida sem mudanca. Fora de escopo (world de jogo, combate, adaptador, view) nao foi tocado.
<!-- SECTION:NOTES:BEND -->
