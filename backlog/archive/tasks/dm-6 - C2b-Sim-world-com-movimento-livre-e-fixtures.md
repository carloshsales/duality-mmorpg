---
id: DM-6
title: 'C2b Sim: world com movimento livre e fixtures'
status: Done
assignee:
  - '@opencode'
created_date: '2026-12-15T22:14:54Z'
updated_date: '2026-12-16T00:03:14Z'
labels:
  - client sim
dependencies: []
priority: high
ordinal: 6000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Integrar movement.gd ao world: move_to em subunidades, eventos moved com x y dir, arrived e move_blocked. Remover a regra de uma entidade por tile. Arquivos permitidos: client-godot/sim/world.gd, client-godot/tests/test_world.gd, client-godot/fixtures/move_free.json, client-godot/fixtures/move_basic.json. Fora de escopo: adaptador, view, colisao entre entidades.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 move_to em subunidades gera moved a cada tick ate arrived
- [x] #2 Destino em parede gera command_rejected com motivo
- [x] #3 Sem progresso por 5 ticks gera move_blocked
- [x] #4 Mesma semente e mesmos comandos geram eventos identicos em duas execucoes
- [x] #5 Fixture move_free.json passa e falha se um evento esperado for alterado
- [ ] #6 [MANUAL] Fixtures antigas regeneradas por decisao minha e revisadas por mim
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
$1. Read current world/movement/tests/fixtures and spec 31 to confirm new contract (subunits, dir, arrived, move_blocked, no entity-entity collision).\n2. Rework sim/world.gd: store entity pos/speed in subunits; move_to validates subunit target (bounds/wall circle), builds A* tile path -> smoothed subunit waypoints + final target; step moves by step_toward/move_with_slide, emits moved(x,y,dir) per tick, arrived on reach, move_blocked after 5 ticks no progress; remove one-entity-per-tile rule.\n3. Update tests/test_world.gd for new contract and add coverage for AC1-4; update fixtures/move_basic.json to new contract and add fixtures/move_free.json (owner to review regenerated old fixture per AC6).\n4. Run bash tools/test.sh, fix failures, then finalize task notes/AC checks/handoff.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
$Implementado em sim/world.gd: entidades em subunidades (x,y), step_units calculado de speed_ms_per_tile/TICKS_PER_SECOND (UNITS_PER_TILE/ ticks_per_tile), radius default 300. move_to valida args/entidade/bounds/can_occupy destino; calcula caminho A* em tiles -> centros -> smooth_waypoints (raio, amostra 250) e anexa destino final; rejeita blocked_target/out_of_bounds/no_path/unknown_entity/invalid_*. step resolve movimento por id: move_with_slide por waypoint, emite moved{x,y,dir} a cada tick com progresso, arrived ao chegar no destino final, move_blocked(reason=no_progress) apos 5 ticks sem progresso; sem colisao entre entidades e sem regra 1-entidade-por-tile. test_world.gd atualizado para contrato subunidades + ACs 1-4; move_basic.json regenerado e move_free.json criado. BLOQUEIO: bash tools/test.sh nao executou (GODOT_BIN aponta para C:\caminho\Godot_v4.8-stable_win64_console.exe inexistente; nenhum Godot 4.8 encontrado). ACs nao marcados. Risco: mudanca de contrato quebra adapter/view/test_local_server que ainda usam coords de tile - fora do escopo DM-6.

Validado pelo dono: bash tools/test.sh passou no ambiente local.

Validado pelo dono: bash tools/test.sh passou no ambiente local.

Validado pelo dono: bash tools/test.sh passou.

Validado pelo dono: bash tools/test.sh passou.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
World integrada a movimento livre em subunidades (move_to, moved x/y/dir, arrived, move_blocked por 5 ticks sem progresso). Fixtures move_basic/move_free atualizadas. Testes validados pelo dono.
<!-- SECTION:FINAL_SUMMARY:END -->
